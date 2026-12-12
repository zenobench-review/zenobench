#!/usr/bin/env python3
"""The suite evaluation's numbers for the paper: paper/results/S1_suite_eval/summary.json and manifest.json.

    python3 planners/paper_numbers.py --out paper/results/S1_suite_eval     (from the repository's root)

Reads only committed files, and stops if suite/ has uncommitted changes, since manifest.json's git_sha names the commit.
"""

from __future__ import annotations

import argparse
import csv
import json
import platform
import re
import statistics
import subprocess
import sys
from datetime import datetime, timezone
from decimal import Decimal
from fractions import Fraction
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
BENCH = ROOT / "benchmark"
POOL = ROOT / "construction" / "pool"
RESULTS = HERE / "results"
BANDS = ("small", "medium", "large")
PLANNERS = {"lpg": "LPG-td", "optic": "OPTIC", "kairos": "Kairos", "dae": "MO-DaE_YAHSP", "panino": "Panino"}
CALIBRATORS = ("lpg", "optic")  # the size bands come from their runs on the development pool
SEEDED = ("lpg", "dae")  # run with seeds 1 to 3; the others with seed 1 only
MAIN_SEED = 1  # the main table's seed: every planner gets the same budget
# MO-DaE_YAHSP exits 100, 101 or 134 when it runs out of its 4 GiB, and 102 on a failed malloc; the patched build
# prints the archive of the last checkpoint on 100, 101 and 102.
DAE_EXITS = {"0": "completed", "100": "out_of_memory", "101": "out_of_memory", "102": "out_of_memory", "134": "out_of_memory", "137": "killed", "139": "segfault"}
# Planner versions as results-v1/README.md gives them.
VERSIONS = {"lpg_td": "1.4", "optic": "770a60c", "kairos": "1.0.7", "panino": "team-3 67c8c08, clock encoding",
            "mo_dae_yahsp": "descarwin cf58125e, guarded against an empty population, archive printed on running out of memory", "val": "3c7a1f33",
            "score_front": "solver@scorer"}
COMMAND = "python3 planners/paper_numbers.py --out paper/results/S1_suite_eval"
INPUTS = [
    "python3 eval_bundle.py ../v1 runs/eval/bundle-222 --domain runs/eval/bundle/domain.pddl --shards 1",
    "python3 collect.py runs/eval/bundle-222 $(bash runs/eval-slow/outs.sh) --score SCORE_FRONT_PY "
    "--results results-v1/retimed --retimed",
    "python3 collect.py runs/eval/bundle-222 $(bash runs/eval-slow/outs.sh) --score SCORE_FRONT_PY "
    "--results results-v1/seeds/sS --retimed --planners lpg,dae --seed S   # S = 1, 2, 3",
    "python3 greedy_eval.py ../v1 runs/eval/bundle-222 --greedy runs/bin/greedy --score SCORE_FRONT_PY "
    "--results results-v1/greedy",
    "python3 handover_points.py runs/eval/bundle-222 $(bash runs/eval-slow/outs.sh) --results results-v1/handover",
    "python3 planner_points.py runs/eval/bundle-222 $(bash runs/eval-slow/outs.sh) --results results-v1/points",
    "uv run --no-project --python 3.13 --with-requirements requirements-figures.txt python front_figures.py",
]


def read_tsv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def hv(rows: list[dict[str, str]]) -> Decimal:
    return Decimal(f"{statistics.mean(float(r['hv']) for r in rows):.2f}") if rows else Decimal("0.00")


def points_share(rows: list[dict[str, str]]) -> Decimal:
    """Mean of reached / k (0 without a valid plan), four decimals so gen_numbers.py prints a percentage with one."""
    return Decimal(f"{statistics.mean(int(r['reached']) / int(r['k']) for r in rows):.4f}") if rows else Decimal("0.0000")


def seed_mean(each: dict[str, Any]) -> dict[str, Any]:
    """Mean over the seeds: solved and without_point with one decimal, points_share four, hv two."""
    places = {"solved": "0.1", "without_point": "0.1", "points_share": "0.0001", "hv": "0.01"}
    return {stat: {b: (sum(Decimal(str(e[stat][b])) for e in each.values()) / len(each)).quantize(Decimal(q))
                   for b in (*BANDS, "all")} for stat, q in places.items()}


def by_band(rows: list[dict[str, str]], f: Any) -> dict[str, Any]:
    """f over each band's rows and over all of them."""
    return {b: f([r for r in rows if r["band"] == b]) for b in BANDS} | {"all": f(rows)}


def scores(rows: list[dict[str, str]]) -> dict[str, Any]:
    return {"solved": by_band(rows, lambda rs: sum(int(r["solved"]) for r in rs)),
            "hv": by_band(rows, hv),
            "points_share": by_band(rows, points_share),
            "with_valid_plan": by_band(rows, lambda rs: sum(int(r["valid"]) > 0 for r in rs)),
            "without_point": by_band(rows, lambda rs: sum(int(r["valid"]) == 0 for r in rs))}  # no valid plan at all


def solved_ids(rows: list[dict[str, str]], planners: tuple[str, ...] | list[str]) -> set[str]:
    return {r["id"] for r in rows if r["planner"] in planners and r["solved"] == "1"}


def coverage(rows: list[dict[str, str]], instances: list[dict[str, str]]) -> dict[str, Any]:
    """Instances solved by some planner, by some test planner, by none."""
    tests = [p for p in PLANNERS if p not in CALIBRATORS]
    return {"solved_by_any": by_band(instances, lambda rs: len({r["id"] for r in rs}
                                                               & solved_ids(rows, list(PLANNERS)))),
            "solved_by_any_test_planner": by_band(instances, lambda rs: len({r["id"] for r in rs}
                                                                            & solved_ids(rows, tests))),
            "solved_by_none": by_band(instances, lambda rs: len({r["id"] for r in rs}
                                                                - solved_ids(rows, list(PLANNERS))))}


def complementarity(rows: list[dict[str, str]], instances: list[dict[str, str]], lead: str) -> dict[str, Any]:
    """Against one planner, per instance: what only the others solve, what it alone solves, and where another
    planner scores higher."""
    others = [p for p in PLANNERS if p != lead]
    mine, theirs = solved_ids(rows, [lead]), solved_ids(rows, others)
    cell = {(r["id"], r["planner"]): r for r in rows}
    value = {"points_share": lambda r: Fraction(int(r["reached"]), int(r["k"])),
             "hv": lambda r: Decimal(r["hv"] or "0")}

    def beaten(stat: str, i: str) -> bool:
        return any(value[stat](cell[i, p]) > value[stat](cell[i, lead]) for p in others)

    def count(rs: list[dict[str, str]], keep: Any) -> int:
        return sum(1 for r in rs if keep(r["id"]))

    return {f"solved_by_others_not_{lead}": by_band(instances, lambda rs: count(rs, lambda i: i in theirs - mine)),
            f"solved_by_{lead}_only": by_band(instances, lambda rs: count(rs, lambda i: i in mine - theirs)),
            f"not_{lead}_by": {p: {"all": len(solved_ids(rows, [p]) - mine)} for p in others},
            "beaten_on": {stat: {"all": count(instances, lambda i, s=stat: beaten(s, i))} for stat in value}}


def metrics() -> dict[str, Any]:
    allrows = read_tsv(RESULTS / "retimed" / "instances.tsv")  # LPG-td's and MO-DaE_YAHSP's three seeds pooled
    pooled = [r for r in allrows if r["k"] != ""]  # certified instances only
    per_seed = {s: [r for r in read_tsv(RESULTS / "seeds" / f"s{s}" / "instances.tsv") if r["k"] != ""]
                for s in (1, 2, 3)}
    rows = [r for r in pooled if r["planner"] not in SEEDED] + [r for r in per_seed[MAIN_SEED]
                                                                 if r["planner"] in SEEDED]
    ids = {r["id"]: r for r in pooled}
    if {(r["id"], r["planner"]) for r in rows} != {(r["id"], r["planner"]) for r in pooled}:
        sys.exit("paper_numbers: seed 1's table and the pooled table do not cover the same instances and planners")
    out: dict[str, Any] = {"instances": {"certified": by_band(list(ids.values()), len),
                                         "open": len({r["id"] for r in allrows if r["k"] == ""}),
                                         "total": len({r["id"] for r in allrows})}}
    out["main_seed"] = MAIN_SEED
    out["planners"] = {p: {"role": "calibrator" if p in CALIBRATORS else "test"}
                       | scores([r for r in rows if r["planner"] == p]) for p in PLANNERS}
    instances = list(ids.values())
    out |= coverage(rows, instances)
    out["complementarity"] = {"lpg": complementarity(rows, instances, "lpg")}
    out["pooled_seeds"] = {p: scores([r for r in pooled if r["planner"] == p]) for p in SEEDED} | coverage(
        pooled, instances)

    seeds: dict[str, Any] = {}
    for p in SEEDED:
        each = {f"s{s}": scores([r for r in per_seed[s] if r["planner"] == p]) for s in (1, 2, 3)}
        seeds[p] = each | {
            f"{stat}_{ext.__name__}": {b: ext(each[f"s{s}"][stat][b] for s in (1, 2, 3)) for b in (*BANDS, "all")}
            for stat in ("solved", "hv") for ext in (min, max)} | {"mean": seed_mean(each)}
    out["seeds"] = seeds

    greedy = read_tsv(RESULTS / "greedy" / "instances.tsv")
    gids = {r["id"] for r in greedy}
    out["greedy"] = {"instances": by_band(greedy, len)} | scores(greedy) | {
        "planners_on_same_instances": {p: scores([r for r in rows if r["planner"] == p and r["id"] in gids])
                                       for p in PLANNERS}}

    runs = read_tsv(RESULTS / "runs.tsv")
    out["runs"] = {p: sum(r["planner"] == p for r in runs) for p in PLANNERS} | {"all": len(runs)}
    out["valid_plans"] = {p: sum(int(r["valid"]) for r in allrows if r["planner"] == p) for p in PLANNERS}
    dae = [r for r in runs if r["planner"] == "dae" and r["id"] in ids]
    kinds = [DAE_EXITS.get(r["exit"], "other") for r in dae]
    out["dae_runs"] = {k: kinds.count(k) for k in ("completed", "out_of_memory", "killed", "segfault", "other")} | {
        "runs": len(dae),
        "instances_without_completed_run": len(set(ids) - {r["id"] for r in dae if r["exit"] == "0"}),
        "instances_without_completed_main_seed_run": len(set(ids) - {r["id"] for r in dae if r["exit"] == "0"
                                                                     and r["seed"] == str(MAIN_SEED)})}

    # Coverage at equal size: per map family, front shape and needs-a-hand-over answer.
    grid = json.loads((POOL / "grid.json").read_text(encoding="utf-8"))
    shape = {r["id"]: grid["shape_options"][grid["shape_option"]][r["shape_class"]]
             for r in read_tsv(BENCH / "descriptors.tsv")}
    handover = {r["id"]: r["needs_handover"] or "not_established" for r in read_tsv(BENCH / "extra.tsv")}
    groups = {"families": {i: r["family"] for i, r in ids.items()}, "shapes": shape, "needs_handover": handover}
    for name, key in groups.items():
        out[name] = {}
        for value in sorted({key[i] for i in ids}):
            part = [ids[i] for i in ids if key[i] == value]
            sub = [r for r in rows if key[r["id"]] == value]
            out[name][value] = {"instances": by_band(part, len)} | coverage(sub, part)
    # Within transfer-required instances: hand-over points against the other points of the same fronts.
    hp = read_tsv(RESULTS / "handover" / "handover_points.tsv")
    if {r["id"] for r in hp} != {i for i in ids if handover[i] == "yes"}:
        sys.exit("paper_numbers: handover_points.tsv does not cover the transfer-required instances")
    out["needs_handover"]["yes"]["points"] = {
        kind: {stat: by_band(hp, lambda rs, c=f"{kind}_{stat}": sum(int(r[c]) for r in rs)) for stat in ("reached", "total")}
        for kind in ("handover", "other")}
    # Restrict the comparison to fronts containing both types of point.
    paired = [r for r in hp if int(r["handover_total"]) > 0 and int(r["other_total"]) > 0]
    paired_points = {
        kind: {stat: by_band(paired, lambda rs, c=f"{kind}_{stat}": sum(int(r[c]) for r in rs))
               for stat in ("reached", "total")}
        for kind in ("handover", "other")}
    for values in paired_points.values():
        values["reached_share"] = {
            band: (Decimal(values["reached"][band]) / values["total"][band]).quantize(Decimal("0.0001"))
                  if values["total"][band] else Decimal("0.0000")
            for band in (*BANDS, "all")}
    out["needs_handover"]["yes"]["paired"] = {
        "instances": by_band(paired, len), "points": paired_points}
    example_id = "asymmetric-beyond-goal.S.d3.c10-0228"
    example, = [r for r in per_seed[1] if r["id"] == example_id and r["planner"] == "lpg"]
    out["front_recovery_example"] = {
        "id": example_id, "seed": MAIN_SEED, "points": int(example["k"]),
        "reached": int(example["reached"]), "missing": int(example["k"]) - int(example["reached"]),
        "hv": Decimal(example["hv"])}
    out["fronts"] = fronts()
    return out


def fronts() -> dict[str, Any]:
    """The numbers behind front_figures.py's figures, read from its tables (results-v1/figures)."""
    fig = RESULTS / "figures"
    union = read_tsv(fig / "union.tsv")
    total = lambda col: (lambda rs: sum(int(r[col]) for r in rs))  # noqa: E731
    out: dict[str, Any] = {"union": {}}
    for tag, name in (("", "pooled_seeds"), ("_s1", "seed1")):
        out["union"][name] = {stat: by_band(union, total(f"{stat}{tag}")) for stat in
                              ("reached", "missed", "not_optimal")} | {
            "points": by_band(union, total(f"union{tag}")), "exact": by_band(union, total("k")),
            "complete": by_band(union, lambda rs, c=f"missed{tag}": sum(1 for r in rs if r[c] == "0"))}
    co = read_tsv(fig / "coordination.tsv")
    four = lambda v: Decimal(f"{v:.4f}")  # noqa: E731
    col = "max_reduction_same_cost_limit"
    out["coordination"] = {
        "instances": by_band(co, len),
        "reduction_median": by_band(co, lambda rs: four(statistics.median(float(r[col]) for r in rs))),
        "reduction_max": by_band(co, lambda rs: four(max(float(r[col]) for r in rs))),
        "fastest_reduction_median": by_band(co, lambda rs: four(statistics.median(float(r["fastest_reduction"])
                                                                                  for r in rs))),
        "deadlines_unmet": by_band(co, lambda rs: sum(1 for r in rs if r["deadlines_unmet_without_transfers"] != "0")),
        "min_cost_without_transfers": by_band(co, total("min_cost_without_transfers")),
        "cheapest_point_needs_transfer": by_band(co, total("cheapest_point_needs_transfer"))}
    comp = {(r["band"], r["planner"], r["versus"]): r for r in read_tsv(fig / "complement.tsv")}
    out["complement"] = {
        "only": {p: {b: int(comp[b, p, "others"]["points"]) for b in (*BANDS, "all")} for p in PLANNERS},
        "only_instances": {p: {b: int(comp[b, p, "others"]["instances"]) for b in (*BANDS, "all")} for p in PLANNERS},
        "total": {p: int(comp["all", p, "total"]["points"]) for p in PLANNERS},
        "pairs": {p: {q: int(comp["all", p, q]["points"]) for q in PLANNERS if q != p} for p in PLANNERS}}
    cls = {(r["band"], r["planner"], r["class"]): r for r in read_tsv(fig / "classes.tsv")}
    out["classes"] = {w: {g: {stat: {b: int(cls[b, w, g][stat]) for b in BANDS} for stat in ("reached", "total")}
                          for g in ("supported", "unsupported", "transfer")} for w in (*PLANNERS, "any")}
    pos = read_tsv(fig / "positions.tsv")
    out["positions"] = {"fronts": {b: int(next(r["fronts"] for r in pos if r["band"] == b)) for b in BANDS}} | {
        w: {b: [Decimal(r["mean_share"]) for r in pos if r["planner"] == w and r["band"] == b] for b in BANDS}
        for w in (*PLANNERS, "any")}
    return out

def dump(value: Any, indent: str = "") -> str:
    """JSON with each Decimal written as it is (0.80 stays 0.80, which gen_numbers.py prints as is)."""
    inner = indent + "  "
    if isinstance(value, dict):
        if not value:
            return "{}"
        items = ",\n".join(f"{inner}{json.dumps(k)}: {dump(v, inner)}" for k, v in value.items())
        return "{\n" + items + f"\n{indent}}}"
    if isinstance(value, list):
        if not value:
            return "[]"
        return "[\n" + ",\n".join(f"{inner}{dump(v, inner)}" for v in value) + f"\n{indent}]"
    if isinstance(value, Decimal):
        return str(value)
    return json.dumps(value)


def short(commit: str) -> str:
    """A full commit id cut to 7 hex digits; anything else as it is."""
    return commit[:7] if re.fullmatch(r"[0-9a-f]{40}", commit) else commit


def git(*args: str) -> str:
    return subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True, check=True).stdout.strip()


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--allow-dirty", action="store_true", help="for a trial run: manifest.json then says git_dirty")
    a = ap.parse_args()
    dirty = bool(git("status", "--porcelain", "--", "benchmark"))
    if dirty and not a.allow_dirty:
        sys.exit("paper_numbers: suite/ has uncommitted changes; commit them first, so that git_sha names the "
                 "numbers' source")
    m = metrics()
    build = json.loads((BENCH / "build.json").read_text(encoding="utf-8"))
    first = json.loads((ROOT / "construction" / "benchmark-provenance.json").read_text(encoding="utf-8"))["commit_in_stats_json"][0]
    second = json.loads((POOL / "second-pass.json").read_text(encoding="utf-8"))["solver"]["commit"]
    pods = (RESULTS / "pods.md").read_text(encoding="utf-8")
    cpus = sorted(set(re.findall(r"AMD EPYC \S+", pods)))
    summary = {
        "experiment": "S1_suite_eval",
        "description": "Five planners on ZenoBench v1.0, scored against its certified fronts, each with seed 1 "
                       "and the same budget (20 x 60 s per instance); the greedy scheduler as a reference row; "
                       "LPG-td's and MO-DaE_YAHSP's three seeds pooled, and their spread across seeds. "
                       "LPG-td and OPTIC calibrated the size bands (on a disjoint development pool); Kairos, "
                       "MO-DaE_YAHSP and Panino are the independent test.",
        "command": COMMAND,
        "inputs": "suite/calibration/results-v1, made by (in suite/calibration; runs/ holds the pods' outputs, "
                  "not part of this copy): " + " ; ".join(INPUTS),
        "metrics": m,
    }
    manifest = {
        "experiment": "S1_suite_eval",
        "git_sha": git("rev-parse", "HEAD"),
        "git_dirty": dirty,
        "cpus": 4,
        "platform": f"cloud CPU instances, 4 vCPU and 8 GB each, {' and '.join(cpus)} (Zen 5), Linux x86-64",
        "runtime_s": round(sum(float(r["wall"]) for r in read_tsv(RESULTS / "runs.tsv"))),
        "runtime_note": "runtime_s: the wall seconds of the planner runs, summed; cpus: per pod",
        "seed": [1, 2, 3],
        "created_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S+00:00"),
        "versions": {"suite": build["suite"], "solver_first_build": short(first), "solver_second_pass": short(second)}
                    | VERSIONS | {"python": platform.python_version()},
    }
    a.out.mkdir(parents=True, exist_ok=True)
    (a.out / "summary.json").write_text(dump(summary) + "\n", encoding="utf-8")
    (a.out / "manifest.json").write_text(dump(manifest) + "\n", encoding="utf-8")
    p = m["planners"]
    print(f"paper_numbers: {m['instances']['certified']['all']} certified instances; solved "
          + ", ".join(f"{PLANNERS[k]} {v['solved']['all']}" for k, v in p.items())
          + f"; by any {m['solved_by_any']['all']}; greedy {m['greedy']['solved']['all']} of "
          f"{m['greedy']['instances']['all']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
