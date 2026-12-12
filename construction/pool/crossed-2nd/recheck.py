#!/usr/bin/env python3
"""The pool's 296 asymmetric-between-hubs brackets described again with the second pass's solver (decision, 5 Dec).

    recheck.py ROOT --zeno ZENO --check ZENO_CHECK --old-zeno OLD_ZENO --old-check OLD_ZENO_CHECK [--workers W]

ZENO and ZENO_CHECK are the binaries of ../second-pass.json (solver@suite-checkers), OLD_ZENO and OLD_ZENO_CHECK
those of ../pools.json (solver@suite-build), each checked against its sha256. OLD_ZENO must sit in a tree whose
bench/tools/pool.py knows the family names: build_pool.py takes pool.py
from zeno's tree. ROOT is a scratch folder; each step is skipped when its output exists, so a stopped run resumes.

 1. ROOT/new: the 12 asymmetric-between-hubs strata of ../spec.json drawn again (build_pool.py draw --only); every
    data and coordinates file must have ../index.tsv's sha256 (and seed, n, t, p); index.tsv then keeps the 296
    instances whose committed verdict (../descriptors.tsv) is bracket.
 2. build_pool.py describe ROOT/new with ZENO, under the pool's limits (ROOT/new/limits.json, from the spec:
    300 s, 1.5 GiB, one thread, 30 s of refinement), zeno-check included.
 3. ROOT/old: the same 296 files described with OLD_ZENO, the pool's own run again: its verdicts must be the
    committed ones (bracket, all 296).
 4. Each instance certified in step 2 against its bracket of step 3, by relabel.py's rule: every bracket point
    matched or beaten by an exact point, every new point where the bracket left the front open, none below its lower
    bound on the makespan, and both checkers' "accepted". Any failure stops the script.

Writes descriptors.tsv next to this script (step 2's rows) and prints the tables of README.md.
Python 3.11 or later, standard library only.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import shutil
import subprocess
import sys
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
POOL = HERE.parent
FAMILY = "asymmetric-between-hubs"


def read_tsv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def sha256(path: str) -> str:
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def build_pool(*args: str) -> None:
    subprocess.run([sys.executable, str(POOL / "build_pool.py"), *args], check=True)


def points(path: Path) -> list[tuple[int, int]]:
    return sorted((p["cost"], p["makespan"]) for p in json.loads(path.read_text(encoding="utf-8"))["front"])


def against_bracket(old_json: Path, new_json: Path) -> tuple[list[str], int]:
    """relabel.py's step 3 for one instance: (problems, points the bracket lacked)."""
    old = json.loads(old_json.read_text(encoding="utf-8"))
    old_pts, new_pts = points(old_json), points(new_json)
    problems = [f"bracket point {p} neither matched nor beaten" for p in old_pts
                if not any(c <= p[0] and m <= p[1] for c, m in new_pts)]
    fastest, added = old["fastest"], 0
    for c, m in new_pts:
        if m < fastest["lower_bound"]:
            problems.append(f"point ({c}, {m}) below the bracket's lower bound {fastest['lower_bound']}")
        if (c, m) in old_pts:
            continue
        added += 1
        where = "uncertified fastest point" if m < fastest["makespan"] and not fastest["certified"] else None
        for g in old["gaps"]:
            lo, hi = g["makespan_interval"]
            if lo < m < hi or (m == lo and c < g["cost_to_beat"]):
                where = None if g["certified"] else "uncertified gap"
        if where is None:
            problems.append(f"new point ({c}, {m}) where the bracket certified the front")
    return problems, added


def band(s: str) -> str:
    return "small" if int(s) <= 7 else "medium" if int(s) <= 18 else "large"


def size(k: str) -> str:
    k_ = int(k)
    return "1" if k_ == 1 else "2" if k_ == 2 else "3-5" if k_ <= 5 else "6-10" if k_ <= 10 else ">10"


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("root", type=Path)
    for o in ("--zeno", "--check", "--old-zeno", "--old-check"):
        ap.add_argument(o, required=True)
    ap.add_argument("--workers", type=int, default=8)
    a = ap.parse_args()
    second = json.loads((POOL / "second-pass.json").read_text(encoding="utf-8"))["solver"]
    first = json.loads((POOL / "pools.json").read_text(encoding="utf-8"))["solver"]
    for path, want in ((a.zeno, second["zeno_sha256"]), (a.check, second["zeno_check_sha256"]),
                       (a.old_zeno, first["zeno_sha256"]), (a.old_check, first["zeno_check_sha256"])):
        if sha256(path) != want:
            sys.exit(f"recheck: {path} has not the pinned sha256 {want[:12]}")
    committed = {r["id"]: r for r in read_tsv(POOL / "descriptors.tsv") if r["regime"] == FAMILY}
    brackets = {i for i, r in committed.items() if r["verdict"] == "bracket"}
    new, old = a.root / "new", a.root / "old"

    if not (new / "index-all.tsv").exists():  # step 1
        spec = json.loads((POOL / "spec.json").read_text(encoding="utf-8"))
        build_pool("draw", str(POOL / "spec.json"), str(new), "--zeno", a.zeno, "--jobs", "4", "--only",
                   *[n for n in spec["strata"] if n.startswith(FAMILY)])
        ref = {r["id"]: r for r in read_tsv(POOL / "index.tsv")}
        rows = read_tsv(new / "index.tsv")
        bad = [r["id"] for r in rows if r["id"] not in ref or any(
            r[c] != ref[r["id"]][c] for c in ("seed", "n", "t", "p", "sha256", "coords_sha256"))]
        if bad or {r["id"] for r in rows} != set(committed):
            sys.exit(f"recheck: the draw differs from ../index.tsv ({len(bad)} rows)")
        (new / "index.tsv").rename(new / "index-all.tsv")
        head, *lines = (new / "index-all.tsv").read_text(encoding="utf-8").splitlines(keepends=True)
        (new / "index.tsv").write_text(head + "".join(x for x in lines if x.split("\t", 1)[0] in brackets),
                                       encoding="utf-8")
        print(f"recheck: {len(rows)} drawn, as ../index.tsv; {len(brackets)} brackets kept", file=sys.stderr)
    if not (new / "descriptors.tsv").exists():  # step 2
        build_pool("describe", str(new), "--zeno", a.zeno, "--check", a.check, "--workers", str(a.workers))
    if not (old / "descriptors.tsv").exists():  # step 3
        old.mkdir(parents=True, exist_ok=True)
        for name in ("index.tsv", "limits.json"):
            shutil.copy2(new / name, old / name)
        if not (old / "instances").exists():
            shutil.copytree(new / "instances", old / "instances")
        build_pool("describe", str(old), "--zeno", a.old_zeno, "--check", a.old_check, "--workers", str(a.workers))

    now = {r["id"]: r for r in read_tsv(new / "descriptors.tsv")}
    again = {r["id"]: r for r in read_tsv(old / "descriptors.tsv")}
    if set(now) != brackets or any(r["verdict"] != "bracket" for r in again.values()) or set(again) != brackets:
        sys.exit("recheck: the pool's solver does not give the committed brackets again")
    problems, added, with_added = [], 0, 0
    for i, r in now.items():  # step 4
        if r["verdict"] != "exact":
            continue
        p, n = against_bracket(old / "statsjson" / f"{i}.json", new / "statsjson" / f"{i}.json")
        if r["cpp_check"] != "accepted" or r["lean_check"] != "accepted":
            p.append(f"checkers {r['cpp_check']!r}, {r['lean_check']!r}")
        problems += [f"{i}: {x}" for x in p]
        added, with_added = added + n, with_added + (n > 0)
    if problems:
        sys.exit("recheck: " + "; ".join(problems[:10]))
    shutil.copy2(new / "descriptors.tsv", HERE / "descriptors.tsv")

    certified = {i for i, r in committed.items() if r["verdict"] == "exact"} | {
        i for i, r in now.items() if r["verdict"] == "exact"}
    print(f"recheck: {len(certified & brackets)} of {len(brackets)} brackets certified, both checkers accepting; "
          f"{added} points the brackets lacked, on {with_added} instances; {FAMILY}: {len(certified)} of "
          f"{len(committed)} certified")
    for name, key in (("band", lambda r: band(r["s"])), ("points of the committed front or bracket",
                                                         lambda r: size(r["cardinality"]))):
        tot, then = Counter(key(r) for r in committed.values()), Counter(
            key(r) for r in committed.values() if r["verdict"] == "exact")
        nowc = Counter(key(r) for i, r in committed.items() if i in certified)
        print(f"  by {name}: " + "; ".join(f"{k} {then[k]} -> {nowc[k]} of {tot[k]}" for k in tot))
    kinds = Counter(g["kind"] for i, r in now.items() if r["verdict"] == "exact"
                    for g in json.loads((new / "statsjson" / f"{i}.json").read_text(encoding="utf-8"))["gaps"])
    print("  gap certificates of the newly certified: " + ", ".join(f"{k} {n}" for k, n in kinds.most_common()))
    return 0


if __name__ == "__main__":
    sys.exit(main())
