#!/usr/bin/env python3
"""Every (cost, makespan) point a planner's VAL-valid plans reach, per instance, planner and seed.

    python3 planner_points.py BUNDLE OUTS... --results DIR

Writes DIR/points.tsv and prints counts.
"""
import argparse
import csv
import sys
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import mzt  # noqa: E402

PLANNERS = ("lpg", "optic", "kairos", "dae", "panino")
BORN_RETIMED = {"kairos", "panino", "dae"}  # their pod scripts write re-timed plans (collect.py)


def read_tsv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def points(outs: list[Path], iid: str, planner: str, threat) -> set[tuple[str, int, int]]:
    home = next((o for o in outs if (o / "raw" / planner / iid).is_dir()), None)
    if home is None:
        return set()
    retimed = planner not in BORN_RETIMED
    vt = home / ("val-retimed" if retimed else "val") / planner / f"{iid}.tsv"
    val = {r["plan"]: r["val"] for r in read_tsv(vt)} if vt.exists() else {}
    folder = (home / "retimed" / planner / iid) if retimed else (home / "raw" / planner / iid / "plans")
    out = set()
    for p in folder.glob("*.plan"):
        if val.get(p.name) == "valid" and (q := mzt.plan_point(p, threat)):
            out.add((p.name.rsplit("-s", 1)[1].split(".")[0], q[2], q[1]))
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("bundle", type=Path)
    ap.add_argument("outs", type=Path, nargs="+")
    ap.add_argument("--results", type=Path, required=True)
    a = ap.parse_args()
    rows = []
    for meta in read_tsv(a.bundle / "instances.tsv"):
        iid = meta["id"]
        threat = mzt.threat((a.bundle / "problems" / f"{iid}.pddl").read_text())
        for planner in PLANNERS:
            for seed, cost, makespan in points(a.outs, iid, planner, threat):
                rows.append({"id": iid, "planner": planner, "seed": seed, "cost": cost, "makespan": makespan})
    rows.sort(key=lambda r: (r["id"], PLANNERS.index(r["planner"]), r["seed"], r["cost"], r["makespan"]))
    a.results.mkdir(parents=True, exist_ok=True)
    with (a.results / "points.tsv").open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, ["id", "planner", "seed", "cost", "makespan"], delimiter="\t", lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    by = Counter((r["planner"], r["seed"]) for r in rows)
    print(f"planner_points: {len(rows)} distinct points on {len({r['id'] for r in rows})} instances; "
          + ", ".join(f"{p} s{s} {n}" for (p, s), n in sorted(by.items())))
    return 0


if __name__ == "__main__":
    sys.exit(main())
