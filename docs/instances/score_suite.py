"""Score one complete ZenoBench v1 run, from the repository root.

Validate plans first. Give each instance either accepted/ID/*.plan (one VAL-accepted
IPC plan per file) or an empty accepted/ID.NO_VALID_PLAN marker. This script checks
the input format and scores objectives. Only VAL checks plan feasibility.
"""
import csv
import json
import math
from pathlib import Path
import statistics
import sys
import tempfile

sys.path.insert(0, str(Path.cwd() / "tools"))
import score_front as scorer  # The same implementation as tools/score_front.py.


def outcome(folder, name):
    directory = folder / name
    marker = folder / f"{name}.NO_VALID_PLAN"
    if marker.exists():
        if not marker.is_file() or marker.stat().st_size or directory.exists():
            raise ValueError(f"{name}: expected only an empty NO_VALID_PLAN marker")
        return []
    files = sorted(p for p in directory.iterdir() if not p.name.startswith("."))
    if not files or any(not p.is_file() or p.suffix != ".plan" for p in files):
        raise ValueError(f"{directory}: expected one or more .plan files")
    return files


def plan_point(problem, path):
    lines = path.read_text().splitlines()
    for n, line in enumerate(lines, 1):
        action = line.partition(";")[0].strip()
        if not action:
            continue
        match = scorer.PLAN_ACTION.fullmatch(action)
        words = match[2].lower().split() if match else []
        if len(words) != 4 or words[0] not in {"fly", "board", "debark"}:
            raise ValueError(f"{path}:{n}: expected a timed benchmark action")
    pair = problem.plan_point(lines, path)
    if pair is None:
        raise ValueError(f"{path}: empty plan")
    cost, end = pair
    return cost, math.floor(end + scorer.EPS)


def run(front_path):
    base = Path("benchmark")
    with (base / "index.tsv").open(newline="") as f:
        index = list(csv.DictReader(f, delimiter="\t"))
    names = {r["id"] for r in index}
    if len(names) != len(index):
        raise ValueError("duplicate instance ID in benchmark/index.tsv")
    if len(names) != 222 or names != {p.stem for p in (base / "pddl").glob("*.pddl")}:
        raise ValueError("expected the same 222 IDs in the index and PDDL directory")
    folder = Path("accepted")
    for path in folder.iterdir():
        if not path.name.startswith(".") and path.name.removesuffix(".NO_VALID_PLAN") not in names:
            raise ValueError(f"{path}: unknown instance or unexpected file")

    rows = []
    for item in index:
        name = item["id"]
        files = outcome(folder, name)
        # Read the certified front directly from the first block of the release file.
        lines = (base / "plans" / f"{name}.txt").read_text().splitlines()
        front = scorer.read_pairs(lines[:lines.index("")], name)
        if not front or front != scorer.nondominated(front):
            raise ValueError(f"{name}: invalid reference front")
        front_path.write_text("\n".join(lines[:lines.index("")]) + "\n")
        problem = scorer.Problem(front_path, base / "pddl" / f"{name}.pddl")
        points = [plan_point(problem, file) for file in files]
        scores = scorer.score(front, points)
        if scores["impossible"]:
            raise ValueError(f"{name}: impossible points {scores['impossible']}")
        s = 2 * int(item["t"]) - int(item["p"])
        band = "small" if s <= 7 else "medium" if s <= 18 else "large"
        rows.append(dict(id=name, band=band, **scores))

    # Emit no partial evaluation if any instance above failed.
    for row in rows:
        print(json.dumps({k: None if v == math.inf else v for k, v in row.items()}, allow_nan=False))
    for band in ("small", "medium", "large", "all"):
        group = [r for r in rows if band == "all" or r["band"] == band]
        complete = sum(r["found"] == r["front"] for r in group)
        share = statistics.mean(r["found"] / r["front"] for r in group)
        hv = statistics.mean(r["hv"] for r in group)
        empty = sum(r["points"] == 0 for r in group)
        print(f"{band}: {complete}/{len(group)} complete, points {share:.4f}, HV {hv:.4f}, "
              f"no plan {empty}", file=sys.stderr)


if __name__ == "__main__":
    try:
        with tempfile.TemporaryDirectory() as directory:
            run(Path(directory) / "instance.front")
    except (OSError, ValueError, KeyError, scorer.InputError) as error:
        sys.exit(f"score_suite: {error}")
