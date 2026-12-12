#!/usr/bin/env python3
"""Count the points of each transfer-required front that the planners reach: those that need a hand-over, and the others.

    python3 handover_points.py BUNDLE OUTS... --results DIR

Writes DIR/handover_points.tsv and prints counts by band.
"""
import argparse
import csv
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import mzt  # noqa: E402

SUITE = HERE.parent / "benchmark"
PLANNERS = ("lpg", "optic", "kairos", "dae", "panino")
BORN_RETIMED = {"kairos", "panino", "dae"}  # their pod scripts write re-timed plans (collect.py)
BANDS = ("small", "medium", "large")


def read_tsv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def front(path: Path) -> set[tuple[int, int]]:
    return {(int(a), int(b)) for a, b in (line.split() for line in path.read_text().splitlines() if line.strip())}


def reached(outs: list[Path], iid: str, threat) -> set[tuple[int, int]]:
    pts = set()
    for planner in PLANNERS:
        home = next((o for o in outs if (o / "raw" / planner / iid).is_dir()), None)
        if home is None:
            continue
        retimed = planner not in BORN_RETIMED
        vt = home / ("val-retimed" if retimed else "val") / planner / f"{iid}.tsv"
        val = {r["plan"]: r["val"] for r in read_tsv(vt)} if vt.exists() else {}
        plans = (home / "retimed" / planner / iid) if retimed else (home / "raw" / planner / iid / "plans")
        for p in plans.glob("*.plan"):
            if val.get(p.name) == "valid" and (q := mzt.plan_point(p, threat)):
                pts.add((q[2], q[1]))
    return pts


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("bundle", type=Path)
    ap.add_argument("outs", type=Path, nargs="+")
    ap.add_argument("--results", type=Path, required=True)
    a = ap.parse_args()
    needs = {r["id"]: r["needs_handover"] for r in read_tsv(SUITE / "extra.tsv")}
    rows = []
    for meta in read_tsv(a.bundle / "instances.tsv"):
        iid = meta["id"]
        if needs.get(iid) != "yes":
            continue
        f, f_nh = front(a.bundle / "fronts" / f"{iid}.front"), front(SUITE / "nh" / f"{iid}.front")
        handover, other = f - f_nh, f & f_nh
        if not handover:
            sys.exit("handover_points: an instance labelled yes has no point outside F_nh")
        got = reached(a.outs, iid, mzt.threat((a.bundle / "problems" / f"{iid}.pddl").read_text()))
        rows.append({"id": iid, "family": meta["family"], "band": meta["band"],
                     "handover_total": len(handover), "handover_reached": len(handover & got),
                     "other_total": len(other), "other_reached": len(other & got)})
    a.results.mkdir(parents=True, exist_ok=True)
    with (a.results / "handover_points.tsv").open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, list(rows[0]), delimiter="\t", lineterminator="\n")
        w.writeheader()
        w.writerows(sorted(rows, key=lambda r: r["id"]))
    for band in BANDS:
        rs = [r for r in rows if r["band"] == band]
        print(f"{band}: {len(rs)} instances; hand-over points {sum(r['handover_reached'] for r in rs)}/"
              f"{sum(r['handover_total'] for r in rs)}, other {sum(r['other_reached'] for r in rs)}/"
              f"{sum(r['other_total'] for r in rs)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
