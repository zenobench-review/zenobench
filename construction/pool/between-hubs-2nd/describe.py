#!/usr/bin/env python3
"""The pool's asymmetric-between-hubs family described again, whole, with the second pass's solver (decision, 6 Dec).

    describe.py ROOT --zeno ZENO --check ZENO_CHECK --front ZENO_FRONT --greedy GREEDY [--workers W]
                [--pool POOL --spec SPEC --out OUT --no-ids]

Decision of 6 Dec: the family joins the grid's cells like the four core families, now that solver@suite-checkers
certifies 331 of its 440 pool instances (../crossed-2nd/). Its candidates are described by one solver: all 440,
the 144 that solver@suite-build certified on 1 Dec included, so that every row the selection reads comes from the same run.

ZENO, ZENO_CHECK and ZENO_FRONT are the binaries of ../second-pass.json (solver@suite-checkers), each checked
against its sha256; ZENO's tree must hold bench/tools/pool.py (build_pool.py takes it from there). GREEDY is the
pool's (pools.json; unused on an asymmetric family, extra.py requires it). ROOT is a scratch folder; each step is
skipped when its output exists, so a stopped run resumes.

 1. ROOT: the family's 12 strata of ../spec.json drawn again (build_pool.py draw --only); every data and
    coordinates file must have ../index.tsv's sha256 (and seed, n, t, p), all 440.
 2. build_pool.py describe under the pool's limits (ROOT/limits.json, from the spec: 300 s, 1.5 GiB, one thread,
    30 s of refinement), zeno-check included.
 3. extra.py with the pool's flags, then handover.py (every certified instance's front without hand-over, each one
    checked by the Lean zeno-front under the same ceiling), then extra.py again for the hand-over columns: what
    build.py's step 4 runs.
 4. Checks. The 144 certified on 1 Dec keep their front (extra.tsv's front_sha256 equals ../extra.tsv's); the 187 of
    ../crossed-2nd/ certified there keep that run's front (cardinality and hypervolume of its descriptors.tsv);
    every certified instance has both checkers' "accepted". Any failure stops the script.

Writes index.tsv (../index.tsv's 440 rows), descriptors.tsv, extra.tsv and nh-check.json next to this script: the
records select_cells.py reads and build.py compares a build with (--records). Prints counts.

The hidden set: --pool its pool (index.tsv, extra.tsv), --spec its spec, --out the folder for its records, and
--no-ids, which keeps every id out of what is printed (a failed check prints its kind and count). Step 4's check
against ../crossed-2nd/ is the public pool's only.
Python 3.11 or later, standard library only.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import os
import shutil
import subprocess
import sys
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
POOL = HERE.parent
FAMILY = "asymmetric-between-hubs"
sys.path.insert(0, str(POOL))
import build_pool as bp  # noqa: E402


def read_tsv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def sha256(path: str) -> str:
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def run(*args: str, env: dict[str, str] | None = None) -> None:
    subprocess.run([sys.executable, *args], check=True, env=env)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("root", type=Path)
    for o in ("--zeno", "--check", "--front", "--greedy"):
        ap.add_argument(o, required=True)
    ap.add_argument("--workers", type=int, default=8)
    ap.add_argument("--pool", type=Path, default=POOL)
    ap.add_argument("--spec", type=Path, default=POOL / "spec.json")
    ap.add_argument("--out", type=Path, default=HERE)
    ap.add_argument("--no-ids", action="store_true")
    a = ap.parse_args()
    pin = json.loads((POOL / "second-pass.json").read_text(encoding="utf-8"))["solver"]
    for path, want in ((a.zeno, pin["zeno_sha256"]), (a.check, pin["zeno_check_sha256"]),
                       (a.front, pin["zeno_front_sha256"])):
        if sha256(path) != want:
            sys.exit(f"describe: {path} has not the pinned sha256 {want[:12]}")
    root = a.root.resolve()
    ref = {r["id"]: r for r in read_tsv(a.pool / "index.tsv") if r["regime"] == FAMILY}

    if not (root / "index.tsv").exists():  # step 1
        spec = json.loads(a.spec.read_text(encoding="utf-8"))
        run(str(POOL / "build_pool.py"), "draw", str(a.spec), str(root), "--zeno", a.zeno, "--jobs", "4",
            "--only", *[n for n in spec["strata"] if n.startswith(FAMILY)])
    rows = read_tsv(root / "index.tsv")
    bad = [r["id"] for r in rows if r["id"] not in ref or any(
        r[c] != ref[r["id"]][c] for c in ("seed", "n", "t", "p", "sha256", "coords_sha256"))]
    if bad or {r["id"] for r in rows} != set(ref):
        sys.exit(f"describe: the draw differs from the pool's index.tsv ({len(bad)} rows)")
    if not (root / "descriptors.tsv").exists():  # step 2
        run(str(POOL / "build_pool.py"), "describe", str(root), "--zeno", a.zeno, "--check", a.check,
            "--workers", str(a.workers))
    extra = [str(POOL / "extra.py"), str(root), "--zeno", a.zeno, "--greedy", a.greedy, "--workers",
             str(a.workers), "--ppp-limit", "100000000", "--greedy-timeout", "60"]
    if not (root / "extra.tsv").exists():  # step 3
        run(*extra)
    if not (root / "nh-check.json").exists():
        limits = json.loads((root / "limits.json").read_text(encoding="utf-8"))
        env = dict(os.environ, MEMWRAP_GIB=str(limits["memory_gib"]), MEMWRAP_LOG=str(root / "memwrap.log"))
        run(str(POOL / "handover.py"), str(root), "--zeno", a.zeno, "--front", bp.shim(root, "zeno-front", a.front),
            "--workers", str(a.workers), "--lean-sample", "100000", env=env)
    if (root / "nh.tsv").stat().st_mtime > (root / "extra.tsv").stat().st_mtime:
        run(*extra)  # extra.py copies nh.tsv's columns

    desc = {r["id"]: r for r in read_tsv(root / "descriptors.tsv")}  # step 4
    ext = {r["id"]: r for r in read_tsv(root / "extra.tsv")}
    old = {r["id"]: r for r in read_tsv(a.pool / "extra.tsv") if r["id"] in ref}
    recheck = {r["id"]: r for r in read_tsv(POOL / "crossed-2nd" / "descriptors.tsv")} if a.pool == POOL else {}
    problems = []
    for i in ref:
        d, x = desc[i], ext[i]
        if old[i]["certified"] == "yes" and (x["certified"] != "yes" or x["front_sha256"] != old[i]["front_sha256"]):
            problems.append(f"{i}: certified on 1 Dec, now {x['certified']}, front {x['front_sha256'][:12]}")
        r = recheck.get(i)
        if r and r["verdict"] == "exact" and (x["certified"] != "yes" or any(
                d[c] != r[c] for c in ("cardinality", "hypervolume"))):
            problems.append(f"{i}: the recheck's front differs")
        if x["certified"] == "yes" and (d["cpp_check"], d["lean_check"]) != ("accepted", "accepted"):
            problems.append(f"{i}: checkers {d['cpp_check']!r}, {d['lean_check']!r}")
    if problems:
        if a.no_ids:
            kinds = Counter(x.split(": ", 1)[1].split(",")[0].split(" ")[0] for x in problems)
            sys.exit(f"describe: {len(problems)} failed checks, by first word: {dict(kinds)}")
        sys.exit("describe: " + "; ".join(problems[:10]))
    a.out.mkdir(parents=True, exist_ok=True)
    head, *lines = (a.pool / "index.tsv").read_text(encoding="utf-8").splitlines(keepends=True)
    (a.out / "index.tsv").write_text(head + "".join(x for x in lines if x.split("\t", 1)[0] in ref), encoding="utf-8")
    for name in ("descriptors.tsv", "extra.tsv", "nh-check.json"):
        shutil.copy2(root / name, a.out / name)
    cert = Counter(x["certified"] for x in ext.values())
    nh = Counter(x["needs_handover"] for x in ext.values() if x["certified"] == "yes")
    then = sum(x["certified"] == "yes" for x in old.values())
    print(f"describe: {len(ref)} instances, {cert['yes']} certified (both checkers); the {then} certified by the "
          f"pool's solver keep their fronts; needs a hand-over: {dict(nh)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
