#!/usr/bin/env python3
"""Draw and describe the suite's candidate pool (or the development pool) with the public pool.py.

    build_pool.py draw SPEC ROOT --zeno ZENO [--jobs J] [--only STRATUM...]
    build_pool.py describe ROOT --zeno ZENO --check ZENO_CHECK [--workers W]
    build_pool.py verify SPEC ROOT --zeno ZENO [--jobs J]
    build_pool.py disjoint SUITE_ROOT DEV_ROOT

SPEC is construction/pool/spec.json or dev-spec.json: {"strata": {NAME: STRATUM}, "limits": {...}}. A
STRATUM is one regime or map-family object of pool.py's spec (docstring of bench/tools/pool.py) plus
"regime" and, optionally, "purpose": core (the default), open (published as brackets) or trap (used
for trap pairs only, never for the core cells). NAME is FAMILY.SIZE.DSCALE.CSCALE. The strata are sampling strata, chosen to span the space; they
are not the size bands of the suite.

draw. For each stratum, writes ROOT/specs/NAME.json, the pool.py spec {"regimes": {REGIME: ...}},
and runs `pool.py draw` on it into ROOT/strata/NAME/ (J strata at a time, as separate processes:
the drawing is Python). Then merges: every instance gets the global id NAME-iiii, its data file
moves to ROOT/instances/NAME/NAME-iiii.dat (same bytes, same sha256), with its coordinates file
NAME-iiii.coords for a map family, and ROOT/index.tsv lists
all instances (pool.py's columns, with the global id and the new path), followed by
ROOT/index-lean.tsv (the committed form: no `parameters` blob). The order of index.tsv is a
scheduling order only (expected cost, decreasing); the selection uses the seed order, the 64-bit
`seed` column.

describe. Runs `pool.py describe ROOT` once over all instances with W workers, `--threads 1`,
`--refine-seconds` and `--timeout` from SPEC's limits (copied to ROOT/limits.json at draw), and
the Lean checker. zeno and the Lean checker run through memwrap.py: unchanged binaries under the
memory ceiling `limits.memory_gib`; the --stats run also writes ROOT/statsjson/ID.json, and every run
appends its wall time and peak footprint to ROOT/memwrap.log.

verify. Draws SPEC again into a temporary directory and checks that every (stratum, index) has the
same seed, n, t, p, data-file and coordinates-file sha256 as ROOT/index.tsv: the pool regenerates from the spec.

disjoint. Checks the development pool against the suite pool: no 64-bit seed in common, and lists
the development instances whose content (regime, n, t, p and data-file sha256) equals a suite
instance's; those are excluded from the calibration. Exit 1 if a seed is shared.

Python 3.11 or later, standard library only.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
MEMWRAP = HERE / "memwrap.py"
SIZE_RANK = {"L": 0, "M": 1, "S": 2, "W": 3}  # scheduling order only; TP<t> strata rank by t below
SCALE_RANK = {"d3": 0, "d2": 1, "d60": 2, "d1": 3}
LEAN_COLUMNS = ("id", "stratum", "purpose", "regime", "index", "seed", "n", "t", "p", "association", "attempts",
                "path", "sha256", "coords", "coords_sha256")


def size_rank(size: str) -> float:
    return 1.5 - int(size[2:]) / 100 if size.startswith("TP") else SIZE_RANK[size]


def pool_py(zeno: str) -> Path:
    """bench/tools/pool.py of the tree that built zeno (build/release/zeno -> tree root)."""
    root = Path(zeno).resolve().parents[2]
    path = root / "bench" / "tools" / "pool.py"
    if not path.exists():
        sys.exit(f"build_pool: no {path}")
    return path


def read_tsv(path: Path) -> list[dict[str, str]]:
    lines = path.read_text(encoding="utf-8").splitlines()
    header = lines[0].split("\t")
    return [dict(zip(header, line.split("\t"))) for line in lines[1:] if line]


def write_tsv(path: Path, columns: tuple[str, ...] | list[str], rows: list[dict[str, str]]) -> None:
    out = ["\t".join(columns)] + ["\t".join(row.get(c, "") for c in columns) for row in rows]
    path.write_text("\n".join(out) + "\n", encoding="utf-8")


def load_spec(spec: Path) -> tuple[dict[str, dict[str, object]], dict[str, object]]:
    data = json.loads(spec.read_text(encoding="utf-8"))
    return data["strata"], data["limits"]


def pool_spec(name: str, stratum: dict[str, object]) -> dict[str, object]:
    body = {k: v for k, v in stratum.items() if k not in ("regime", "comment", "purpose")}
    return {"comment": f"stratum {name} of the suite pool", "regimes": {str(stratum["regime"]): body}}


def draw_strata(spec: Path, root: Path, zeno: str, jobs: int, only: list[str] | None) -> None:
    strata, limits = load_spec(spec)
    names = [n for n in strata if not only or n in only]
    (root / "specs").mkdir(parents=True, exist_ok=True)
    (root / "strata").mkdir(exist_ok=True)
    tool = pool_py(zeno)

    def one(name: str) -> tuple[str, int, str]:
        path = root / "specs" / f"{name}.json"
        path.write_text(json.dumps(pool_spec(name, strata[name]), indent=1) + "\n", encoding="utf-8")
        out = root / "strata" / name
        if out.exists():
            shutil.rmtree(out)
        cmd = [sys.executable, str(tool), "draw", "--spec", str(path), "--out", str(out), "--zeno", zeno,
               "--timeout", "600"]
        run = subprocess.run(cmd, capture_output=True, text=True)
        return name, run.returncode, run.stderr.strip()

    # the costliest strata first (XL sym-metric draws are O(n^3) in Python)
    names.sort(key=lambda n: (size_rank(n.split(".")[1]), n))
    with ThreadPoolExecutor(jobs) as ex:
        for name, code, err in ex.map(one, names):
            print(f"build_pool: draw {name}: exit {code}: {err.splitlines()[-1] if err else ''}", file=sys.stderr,
                  flush=True)
            if code != 0:
                sys.exit(f"build_pool: pool.py draw failed on {name}:\n{err}")
    (root / "limits.json").write_text(json.dumps(limits, indent=1) + "\n", encoding="utf-8")
    merge(spec, root)


def merge(spec: Path, root: Path) -> None:
    strata, _ = load_spec(spec)
    rows: list[dict[str, str]] = []
    for name in strata:
        sdir = root / "strata" / name
        if not (sdir / "index.tsv").exists():
            continue
        for row in read_tsv(sdir / "index.tsv"):
            gid = f"{name}-{int(row['index']):04d}"
            src, dst = sdir / row["path"], root / "instances" / name / f"{gid}.dat"
            dst.parent.mkdir(parents=True, exist_ok=True)
            if src.exists():
                shutil.move(src, dst)
            coords = ""
            if row.get("coords"):  # a map family's coordinates file moves with its data file
                csrc, cdst = sdir / row["coords"], root / "instances" / name / f"{gid}.coords"
                if csrc.exists():
                    shutil.move(csrc, cdst)
                coords = str(cdst.relative_to(root))
            params = json.loads(row["parameters"])
            rows.append({**row, "id": gid, "path": str(dst.relative_to(root)), "stratum": name, "coords": coords,
                         "purpose": str(strata[name].get("purpose", "core")),
                         "association": params["association"], "attempts": str(params["attempts"]),
                         "tight": "" if "tight" not in params else ("yes" if params["tight"] else "no")})
    rows.sort(key=lambda r: (size_rank(r["stratum"].split(".")[1]), SCALE_RANK[r["stratum"].split(".")[2]],
                             r["stratum"], int(r["index"])))
    columns = ["id", "regime", "index", "seed", "n", "t", "p", "parameters", "check", "path", "sha256", "coords",
               "coords_sha256", "stratum", "purpose"]
    write_tsv(root / "index.tsv", columns, rows)
    write_tsv(root / "index-lean.tsv", LEAN_COLUMNS, rows)
    seeds = [r["seed"] for r in rows]
    if len(set(seeds)) != len(seeds):
        sys.exit("build_pool: two instances share a seed")
    print(f"build_pool: merged {len(rows)} instances from {len(strata)} strata into {root / 'index.tsv'}",
          file=sys.stderr)


def shim(root: Path, name: str, real: str) -> str:
    path = root / ".bin" / name
    path.parent.mkdir(exist_ok=True)
    path.write_text(f'#!/bin/sh\nexec "{sys.executable}" -I "{MEMWRAP}" "{Path(real).resolve()}" "$@"\n',
                    encoding="utf-8")
    path.chmod(0o755)
    return str(path)


def describe(root: Path, zeno: str, check: str, workers: int) -> int:
    limits = json.loads((root / "limits.json").read_text(encoding="utf-8"))
    env = dict(os.environ, MEMWRAP_GIB=str(limits["memory_gib"]), MEMWRAP_STATSJSON=str(root / "statsjson"),
               MEMWRAP_LOG=str(root / "memwrap.log"))
    cmd = [sys.executable, str(pool_py(zeno)), "describe", str(root), "--zeno", shim(root, "zeno", zeno),
           "--check", shim(root, "zeno-check", check), "--workers", str(workers),
           "--threads", str(limits["threads"]), "--refine-seconds", str(limits["refine_seconds"]),
           "--timeout", str(limits["timeout_s"])]
    print("build_pool: " + " ".join(cmd), file=sys.stderr, flush=True)
    return subprocess.run(cmd, env=env).returncode


def verify(spec: Path, root: Path, zeno: str, jobs: int) -> int:
    with tempfile.TemporaryDirectory(dir=os.environ.get("TMPDIR")) as tmp:
        draw_strata(spec, Path(tmp), zeno, jobs, None)
        again = {(r["stratum"], r["index"]): r for r in read_tsv(Path(tmp) / "index.tsv")}
    ours = {(r["stratum"], r["index"]): r for r in read_tsv(root / "index.tsv")}
    bad = [k for k in ours.keys() | again.keys()
           if k not in ours or k not in again
           or any(ours[k].get(c, "") != again[k].get(c, "") for c in ("seed", "n", "t", "p", "sha256", "coords_sha256"))]
    print(f"build_pool: verify: {len(ours)} instances, {len(bad)} differ", file=sys.stderr)
    return 1 if bad else 0


def disjoint(suite: Path, dev: Path) -> int:
    a, b = read_tsv(suite / "index.tsv"), read_tsv(dev / "index.tsv")
    seeds = {r["seed"] for r in a} & {r["seed"] for r in b}
    key = lambda r: (r["regime"], r["n"], r["t"], r["p"], r["sha256"])  # noqa: E731
    same = {key(r) for r in a}
    shared = [r["id"] for r in b if key(r) in same]
    (dev / "shared-with-suite.txt").write_text("".join(f"{x}\n" for x in shared), encoding="utf-8")
    print(f"build_pool: disjoint: {len(a)} suite and {len(b)} development instances; {len(seeds)} seeds in common; "
          f"{len(shared)} development instances equal a suite instance (listed in shared-with-suite.txt, excluded "
          "from the calibration)", file=sys.stderr)
    return 1 if seeds else 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="command", required=True)
    a = sub.add_parser("draw")
    a.add_argument("spec", type=Path)
    a.add_argument("root", type=Path)
    a.add_argument("--zeno", required=True)
    a.add_argument("--jobs", type=int, default=12)
    a.add_argument("--only", nargs="*")
    b = sub.add_parser("describe")
    b.add_argument("root", type=Path)
    b.add_argument("--zeno", required=True)
    b.add_argument("--check", required=True)
    b.add_argument("--workers", type=int, default=12)
    c = sub.add_parser("verify")
    c.add_argument("spec", type=Path)
    c.add_argument("root", type=Path)
    c.add_argument("--zeno", required=True)
    c.add_argument("--jobs", type=int, default=12)
    e = sub.add_parser("disjoint")
    e.add_argument("suite", type=Path)
    e.add_argument("dev", type=Path)
    args = ap.parse_args()
    if args.command == "disjoint":
        return disjoint(args.suite, args.dev)
    if args.command == "draw":
        draw_strata(args.spec, args.root, args.zeno, args.jobs, args.only)
        return 0
    if args.command == "describe":
        return describe(args.root, args.zeno, args.check, args.workers)
    return verify(args.spec, args.root, args.zeno, args.jobs)


if __name__ == "__main__":
    sys.exit(main())
