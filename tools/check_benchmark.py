#!/usr/bin/env python3
"""Check a built suite: its files against the manifest, then both checkers again on every certificate.

    check.py SUITE --zeno ZENO --check ZENO_CHECK [--workers W]

Prints one line per failure and a summary; exit 0 iff everything holds.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
MEMWRAP = HERE.parent / "construction" / "pool" / "memwrap.py"
NOT_LISTED = (".draw", ".bin", "memwrap.log", "MANIFEST.sha256")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def read_tsv(path: Path) -> list[dict[str, str]]:
    lines = path.read_text(encoding="utf-8").splitlines()
    header = lines[0].split("\t")
    return [dict(zip(header, line.split("\t"))) for line in lines[1:] if line]


def data_instance(text: str, n: str, t: str, p: str) -> dict[str, object]:
    rows: list[list[int]] = []
    for line in text.splitlines():
        if line.strip() == "central":
            break
        if line.strip():
            rows.append([int(x) for x in line.split()])
    return {"instance": [int(n), int(t), int(p)], "d": rows[0], "dbar": rows[1] if len(rows) == 3 else rows[0],
            "c": rows[-1]}


def certificate(text: str) -> tuple[dict[str, object], list[tuple[int, int]]]:
    """The instance written in a certificate and its front (doc/certificate-format.md)."""
    lines = text.splitlines()
    inst: dict[str, object] = {}
    front: list[tuple[int, int]] = []
    for i, line in enumerate(lines):
        head, _, rest = line.partition(" ")
        if head == "instance":
            inst["instance"] = [int(x) for x in rest.split()]
        elif head in ("d", "dbar", "c") and head not in inst:
            inst[head] = [int(x) for x in rest.split()]
        elif head == "front":
            front = [(int(a), int(b)) for a, b in (lines[i + 1 + j].split() for j in range(int(rest)))]
            break
    _ = inst.setdefault("dbar", inst.get("d"))
    return inst, sorted(front)


def plan_front(text: str) -> list[tuple[int, int]]:
    out: list[tuple[int, int]] = []
    for line in text.splitlines():
        if not line.strip() or line.startswith("#"):
            break
        a, b = line.split()
        out.append((int(a), int(b)))
    return sorted(out)


def verdict(cmd: list[str], timeout: float, env: dict[str, str]) -> dict[str, str]:
    """As tools/pool.py's verdict_of: accepted iff exit 0, and the first line of output."""
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, env=env)
    except subprocess.TimeoutExpired:
        return {"verdict": "timeout", "output": ""}
    first = (out.stdout.strip() or out.stderr.strip()).splitlines()
    return {"verdict": "accepted" if out.returncode == 0 else "rejected", "output": first[0] if first else ""}


def check_manifest(suite: Path) -> list[str]:
    errors: list[str] = []
    listed: set[str] = set()
    for line in (suite / "MANIFEST.sha256").read_text(encoding="utf-8").splitlines():
        h, _, rel = line.partition("  ")
        listed.add(rel)
        path = suite / rel
        if not path.is_file():
            errors.append(f"manifest: {rel} is missing")
        elif sha256_file(path) != h:
            errors.append(f"manifest: {rel} has another sha256")
    for path in suite.rglob("*"):
        rel = path.relative_to(suite)
        if path.is_file() and not any(part in NOT_LISTED for part in rel.parts) and str(rel) not in listed:
            errors.append(f"manifest: {rel} is not listed")
    return errors


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("suite", type=Path)
    ap.add_argument("--zeno", required=True)
    ap.add_argument("--check", required=True)
    ap.add_argument("--workers", type=int, default=8)
    a = ap.parse_args()
    suite = a.suite.resolve()
    limits = json.loads((suite / "limits.json").read_text(encoding="utf-8"))
    env = dict(os.environ, MEMWRAP_GIB=str(limits["memory_gib"]))
    env.pop("MEMWRAP_LOG", None)
    env.pop("MEMWRAP_STATSJSON", None)
    errors = check_manifest(suite)
    index = read_tsv(suite / "index.tsv")
    records = json.loads((suite / "records.json").read_text(encoding="utf-8"))
    relabelled = {i for i, r in records.get("second_pass", {}).items() if r.get("second_pass") == "exact"}
    second = json.loads((suite / "build.json").read_text(encoding="utf-8")).get("second_pass", {})
    ids = {r["id"] for r in index}
    trees = {i: h for i, h in second.get("splits_sha256", {}).items() if i in ids}  # an instance can leave the suite
    for i, h in trees.items():
        args = json.loads((suite / "describe" / f"{i}.json").read_text(encoding="utf-8")).get("zeno_args", [])
        if not (suite / "splits" / f"{i}.splits").is_file() or sha256_file(suite / "splits" / f"{i}.splits") != h:
            errors.append(f"{i}: splits/{i}.splits is missing or has not build.json's sha256")
        elif "--splits" not in args or args[args.index("--splits") + 1:][:1] != [f"splits/{i}.splits"]:
            errors.append(f"{i}: describe/{i}.json's zeno_args does not read splits/{i}.splits")

    def one(r: dict[str, str]) -> tuple[list[str], str]:
        i, errs = r["id"], list[str]()
        data = suite / r["path"]
        if sha256_file(data) != r["sha256"]:
            return [f"{i}: data file differs from index.tsv"], "error"
        desc = json.loads((suite / "describe" / f"{i}.json").read_text(encoding="utf-8"))
        if (desc.get("sha256"), desc.get("path")) != (r["sha256"], r["path"]) or "descriptors" not in desc:
            return [f"{i}: describe/{i}.json is not this instance's record"], "error"
        points = sorted((int(c), int(m)) for c, m in desc["descriptors"]["front"]["points"])
        if plan_front((suite / "plans" / f"{i}.txt").read_text(encoding="utf-8")) != points:
            errs.append(f"{i}: plans/{i}.txt has another front")
        if "open" in r["part"] and i not in relabelled:  # certified by the second pass: checked below
            if desc.get("verdict") != "bracket":
                errs.append(f"{i}: open instance with verdict {desc.get('verdict')}")
            old = desc.get("replaced_by_plans", {}).get("describe_points", [])
            if not all(any(c <= int(oc) and m <= int(om) for c, m in points) for oc, om in old):
                errs.append(f"{i}: the points taken from the plans do not match or beat describe's")
            return errs, "open"
        rec = desc.get("certificate", {})
        cert = suite / str(rec.get("path", ""))
        if desc.get("verdict") != "exact" or not cert.is_file() or sha256_file(cert) != rec.get("sha256"):
            return errs + [f"{i}: no certificate with the recorded sha256"], "error"
        inst, front = certificate(cert.read_text(encoding="utf-8"))
        if inst != data_instance(data.read_text(encoding="utf-8"), r["n"], r["t"], r["p"]):
            errs.append(f"{i}: the certificate's instance is not the data file's")
        if front != points:
            errs.append(f"{i}: the certificate's front is not describe's")
        cpp = verdict([a.zeno, "check", str(cert)], limits["timeout_s"], env)
        capped = [sys.executable, "-I", str(MEMWRAP)] if platform.system() == "Darwin" else []
        lean = verdict([*capped, str(Path(a.check).resolve()), str(cert)], limits["timeout_s"], env)
        for name, got in (("cpp_check", cpp), ("lean_check", lean)):
            if got != rec.get(name) or got["verdict"] != "accepted":
                errs.append(f"{i}: {name} {got}, recorded {rec.get(name)}")
        return errs, "certified"

    with ThreadPoolExecutor(a.workers) as ex:
        results = list(ex.map(one, index))
    kinds: dict[str, int] = {}
    for errs, kind in results:
        errors += errs
        kinds[kind] = kinds.get(kind, 0) + 1
    for e in errors:
        print(f"check: {e}", file=sys.stderr)
    print(f"check: {len(index)} instances ({', '.join(f'{v} {k}' for k, v in sorted(kinds.items()))}); "
          f"{len(errors)} failures", file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
