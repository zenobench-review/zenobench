#!/usr/bin/env python3
"""Compute the front without hand-over of every certified instance, and check it.

    handover.py ROOT --zeno ZENO --front ZENO_FRONT [--old-zeno ZENO_OLD] [--workers W]
                     [--lean-sample N] [--identity-sample N] [--only FAMILY ...]

Writes ROOT/nh.tsv and ROOT/nh-check.json.
"""

from __future__ import annotations

import argparse
import json
import os
import random
import subprocess
import sys
import tempfile
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
# Every map satisfies (H); `applies` checks it, and p <= t, per instance.
REGIMES = ("symmetric-line", "symmetric-clusters", "asymmetric-beyond-goal", "asymmetric-off-centre-line",
           "asymmetric-between-hubs")


def read_tsv(path: Path) -> list[dict[str, str]]:
    lines = path.read_text(encoding="utf-8").splitlines()
    header = lines[0].split("\t")
    return [dict(zip(header, line.split("\t"))) for line in lines[1:] if line]


def parse_data(text: str) -> tuple[list[int], list[int], list[int]]:
    rows = []
    for line in text.splitlines():
        if line.strip() == "central":
            break
        if line.strip():
            rows.append([int(x) for x in line.split()])
    return rows[0], (rows[1] if len(rows) == 3 else rows[0]), rows[-1]


def applies(text: str, t: int, p: int) -> bool:
    """p <= t and the hub triangles (H) through C_I: d_c(i, j) >= |d_i - d_j|. The default central table satisfies (H)."""
    if p > t:
        return False
    d = parse_data(text)[0]
    lines = [line.strip() for line in text.splitlines()]
    if "central" not in lines:
        return True
    central = [[int(x) for x in line.split()] for line in lines[lines.index("central") + 1:] if line]
    return all(central[i][j] >= abs(d[i] - d[j]) for i in range(len(d)) for j in range(len(d)) if i != j)


def points(text: str) -> list[tuple[int, int]]:
    return sorted((int(a), int(b)) for a, b in (line.split() for line in text.splitlines() if line.strip()))


def run(cmd: list[str], timeout: float, env: dict[str, str] | None = None) -> tuple[str, str]:
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, env=env)
    except subprocess.TimeoutExpired:
        return "timeout", ""
    if out.returncode != 0:
        return ("memory" if "memwrap: killed" in out.stderr else "error"), ""
    return "ok", out.stdout


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("root", type=Path)
    ap.add_argument("--zeno", required=True)
    ap.add_argument("--front", required=True)
    ap.add_argument("--old-zeno", help="an earlier zeno, for the byte-identity check of the default front")
    ap.add_argument("--workers", type=int, default=12)
    ap.add_argument("--lean-sample", type=int, default=400)
    ap.add_argument("--identity-sample", type=int, default=200)
    ap.add_argument("--only", action="append", choices=REGIMES, help="run these families only; merge into nh.tsv")
    args = ap.parse_args()
    root: Path = args.root
    limits = json.loads((root / "limits.json").read_text(encoding="utf-8"))
    timeout = float(limits["timeout_s"])
    index = {r["id"]: r for r in read_tsv(root / "index.tsv")}
    extra = {r["id"]: r for r in read_tsv(root / "extra.tsv")}
    families = tuple(args.only) if args.only else REGIMES
    todo = [index[i] for i in sorted(index) if extra[i]["certified"] == "yes" and extra[i]["regime"] in families]
    (root / "nh").mkdir(exist_ok=True)
    env = dict(os.environ, MEMWRAP_GIB=str(limits["memory_gib"]))
    wrap = [sys.executable, "-I", str(HERE / "memwrap.py"), str(Path(args.zeno).resolve())]

    def nh(row: dict[str, str]) -> tuple[str, str]:
        target = root / "nh" / f"{row['id']}.front"
        if not applies((root / row["path"]).read_text(encoding="utf-8"), int(row["t"]), int(row["p"])):
            return "not_applicable", ""
        if target.exists():
            return "ok", target.read_text(encoding="utf-8")
        status, out = run([*wrap, "-n", row["n"], "-t", row["t"], "-p", row["p"], "-d", str(root / row["path"]),
                           "--no-handover", "--threads", str(limits["threads"])], timeout, env)
        if status == "ok":
            target.write_text(out, encoding="utf-8")
        return status, out

    with ThreadPoolExecutor(args.workers) as ex:
        results = dict(zip((r["id"] for r in todo), ex.map(nh, todo)))

    rng = random.Random(20261201)
    sample: list[dict[str, str]] = []
    present = [g for g in families if any(r["regime"] == g for r in todo)]
    for regime in present:
        ok = [r for r in todo if r["regime"] == regime and results[r["id"]][0] == "ok"]
        sample += rng.sample(ok, min(len(ok), args.lean_sample // len(present)))

    def lean(row: dict[str, str]) -> tuple[str, str]:
        d, db, c = parse_data((root / row["path"]).read_text(encoding="utf-8"))
        with tempfile.NamedTemporaryFile("w", suffix=".inst", delete=False, dir=os.environ.get("TMPDIR")) as f:
            f.write(f"instance {len(d)} {row['t']} {row['p']}\nd {' '.join(map(str, d))}\n"
                    f"dbar {' '.join(map(str, db))}\nc {' '.join(map(str, c))}\n")
        status, out = run([args.front, "--no-handover", f.name], timeout)
        os.unlink(f.name)
        if status != "ok":
            return row["id"], status
        return row["id"], "match" if out == results[row["id"]][1] else "mismatch"

    with ThreadPoolExecutor(args.workers) as ex:
        lean_res = dict(ex.map(lean, sample))

    cheap = [r for r in todo if float(json.loads((root / "describe" / f"{r['id']}.json").read_text())["seconds"]) <= 5]
    ident = random.Random(20261202).sample(cheap, min(len(cheap), args.identity_sample)) if args.old_zeno else []

    def same(row: dict[str, str]) -> str:
        base = ["-n", row["n"], "-t", row["t"], "-p", row["p"], "-d", str(root / row["path"]), "--threads",
                str(limits["threads"]), "--refine-seconds", str(limits["refine_seconds"])]
        a = run([args.old_zeno, *base], timeout)
        b = run([args.zeno, *base], timeout)
        if a[0] != "ok" or b[0] != "ok":
            return f"{a[0]}/{b[0]}"
        return "identical" if a[1] == b[1] else "different"

    with ThreadPoolExecutor(args.workers) as ex:
        ident_res = list(ex.map(same, ident))

    header = ("id", "nh_status", "nh_k", "handover_points", "needs_handover", "nh_lean")
    rows = ["\t".join(header)]
    if args.only and (root / "nh.tsv").exists():  # keep every other family's rows as they are
        done = {r["id"] for r in todo}
        rows += ["\t".join(r[c] for c in header) for r in read_tsv(root / "nh.tsv") if r["id"] not in done]
    for r in todo:
        status, out = results[r["id"]]
        cells = [r["id"], status, "", "", "", lean_res.get(r["id"], "")]
        if status == "ok":
            nh_points = points(out)
            front = {tuple(map(int, p)) for p in json.loads(
                (root / "describe" / f"{r['id']}.json").read_text())["descriptors"]["front"]["points"]}
            missing = len(front - set(nh_points))
            cells[2], cells[3], cells[4] = str(len(nh_points)), str(missing), "yes" if missing else "no"
        rows.append("\t".join(cells))
    rows = rows[:1] + sorted(rows[1:])
    (root / "nh.tsv").write_text("\n".join(rows) + "\n", encoding="utf-8")
    def named(path: str | None) -> str | None:  # a path inside ROOT stays relative; any other path, its file name only
        if path is None:
            return None
        p = Path(path).resolve()
        return str(p.relative_to(root.resolve())) if p.is_relative_to(root.resolve()) else p.name

    check = {"only": list(args.only)} if args.only else {}
    check |= {"zeno": named(args.zeno), "front": named(args.front), "old_zeno": named(args.old_zeno),
             "instances": len(todo), "status": dict(Counter(s for s, _ in results.values())),
             "lean_sample": len(sample), "lean": dict(Counter(lean_res.values())),
             "identity_sample": len(ident), "identity": dict(Counter(ident_res))}
    report = check
    if args.only and (root / "nh-check.json").exists():
        report = json.loads((root / "nh-check.json").read_text(encoding="utf-8"))
        report["parts"] = [p for p in report.get("parts", []) if p.get("only") != check["only"]] + [check]
    (root / "nh-check.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")
    print(json.dumps(check, indent=1), file=sys.stderr)
    bad = check["lean"].get("mismatch", 0) + check["identity"].get("different", 0)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
