#!/usr/bin/env python3
"""Regenerate the five approved benchmark figures and their BF result record.

Three figures are included by the paper and go to paper/generated (PDF and SVG). The other
two are shown by the companion and go to website/companion/assets (SVG).

    python paper/scripts/gen_benchmark_figures.py
    python paper/scripts/gen_benchmark_figures.py --check

Requires reportlab==4.4.9. All inputs are under paper/inputs/benchmark-figures;
no source checkout, archived planner runs, network access or planner execution
is needed. The original plotting code is reused without modification.
"""
from __future__ import annotations

import argparse
import contextlib
import csv
import hashlib
import importlib.util
import io
import json
import os
import statistics
import sys
import tempfile
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
INPUTS = ROOT / "paper/inputs/benchmark-figures"
FIGURES = ("union", "complement", "positions", "classes", "coordination")
PAPER_FIGURES = ("union", "complement", "coordination")
BANDS = ("small", "medium", "large")
PLANNERS = ("lpg", "optic", "kairos", "dae", "panino")
RESULT = Path("paper/results/BF_benchmark_figures")
COMMAND = "python paper/scripts/gen_benchmark_figures.py"


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def read_tsv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8") as stream:
        return list(csv.DictReader(stream, delimiter="\t"))


def json_bytes(value: object) -> bytes:
    return (json.dumps(value, indent=2, sort_keys=True) + "\n").encode()


def load_module(name: str, path: Path):
    spec = importlib.util.spec_from_file_location(name, path)
    if spec is None or spec.loader is None:
        raise RuntimeError(f"Cannot load {path}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def fraction(numerator: int, denominator: int) -> float:
    return round(numerator / denominator, 4)


def percent(share: float) -> int:
    return int((Decimal(str(share)) * 100).quantize(Decimal(1), rounding=ROUND_HALF_UP))


def materialize_inputs(destination: Path) -> None:
    """Adapt the compact snapshot to the unchanged plotter's input layout."""
    records = json.loads((INPUTS / "instances.json").read_text())
    ids = [r["meta"]["id"] for r in records]
    if len(ids) != len(set(ids)):
        raise ValueError("Duplicate instance in the input snapshot")
    for directory in ("suite/statsjson", "suite/describe", "suite/nh", "results/points", "results/retimed", "figures"):
        (destination / directory).mkdir(parents=True)
    # The plotter reads family, s, band and k of each instance from the per-planner results table; one row
    # per instance carries the same fields.
    with (destination / "results/retimed/instances.tsv").open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, list(records[0]["meta"]), delimiter="\t", lineterminator="\n")
        writer.writeheader()
        writer.writerows(r["meta"] for r in records)
    for record in records:
        iid = record["meta"]["id"]
        f = record["front"]
        if f != sorted(f) or len(f) != len(record["classes"]):
            raise ValueError(f"Invalid front/classes snapshot: {iid}")
        (destination / "suite/statsjson" / f"{iid}.json").write_bytes(json_bytes(
            {"front": [{"cost": cost, "makespan": makespan} for cost, makespan in f]}))
        (destination / "suite/nh" / f"{iid}.front").write_text(
            "".join(f"{cost} {makespan}\n" for cost, makespan in record["no_transfer_front"]))
        (destination / "suite/describe" / f"{iid}.json").write_bytes(json_bytes(
            {"descriptors": {"front": {"points": f, "classes": record["classes"]}}}))
    (destination / "results/points/points.tsv").write_bytes((INPUTS / "points.tsv").read_bytes())


def metrics(directory: Path) -> dict:
    union = read_tsv(directory / "union.tsv")
    complement = read_tsv(directory / "complement.tsv")
    positions = read_tsv(directory / "positions.tsv")
    classes = read_tsv(directory / "classes.tsv")
    coordination = read_tsv(directory / "coordination.tsv")
    result = {"seed": 1, "bins": 5, "instances": len(union), "union": {},
              "union_seed1": {}, "complement": {}, "positions": {}, "classes": {},
              "coordination": {"instances": len(coordination)}}
    for band in (*BANDS, "all"):
        selected = [r for r in union if band == "all" or r["band"] == band]
        for target, suffix in (("union", ""), ("union_seed1", "_s1")):
            values = {"exact": sum(int(r["k"]) for r in selected),
                      "reached": sum(int(r[f"reached{suffix}"]) for r in selected),
                      "pooled": sum(int(r[f"union{suffix}"]) for r in selected),
                      "nonoptimal": sum(int(r[f"not_optimal{suffix}"]) for r in selected),
                      "complete": sum(int(r[f"missed{suffix}"]) == 0 for r in selected),
                      "instances": len(selected)}
            values["reached_share"] = fraction(values["reached"], values["exact"])
            values["nonoptimal_share"] = fraction(values["nonoptimal"], values["pooled"])
            result[target][band] = values
    for planner in PLANNERS:
        row = next(r for r in complement if r["band"] == "all" and r["planner"] == planner
                   and r["versus"] == "others")
        result["complement"][planner] = {"unique_points": int(row["points"]),
                                          "unique_instances": int(row["instances"])}
    for band in BANDS:
        pos = sorted((r for r in positions if r["band"] == band and r["planner"] == "any"),
                     key=lambda r: int(r["bin"]))
        if len(pos) != 5 or len({r["fronts"] for r in pos}) != 1:
            raise ValueError(f"Inconsistent position bins: {band}")
        shares = [float(r["mean_share"]) for r in pos]
        result["positions"][band] = {"fronts": int(pos[0]["fronts"]), "mean_shares": shares,
                                      "cheap_share": shares[0], "middle_share": shares[2],
                                      "fast_share": shares[4]}
        result["classes"][band] = {}
        for label in ("supported", "unsupported", "transfer"):
            row = next(r for r in classes if r["band"] == band and r["planner"] == "any"
                       and r["class"] == label)
            reached, total = int(row["reached"]), int(row["total"])
            share = fraction(reached, total)
            result["classes"][band].update({f"{label}_reached": reached, f"{label}_total": total,
                                              f"{label}_share": share, f"{label}_percent": percent(share)})
        selected = [r for r in coordination if r["band"] == band]
        median = statistics.median(float(r["max_reduction_same_cost_limit"]) for r in selected)
        result["coordination"][band] = {"instances": len(selected),
                                         "median_reduction_share": round(median, 4),
                                         "median_reduction_percent": percent(median)}
    result["positions"]["fronts"] = sum(result["positions"][b]["fronts"] for b in BANDS)
    result["positions"]["planners"] = {
        p: {b: [float(r["mean_share"]) for r in positions if r["planner"] == p and r["band"] == b]
            for b in BANDS} for p in PLANNERS}
    result["coordination"]["min_cost_without_transfers"] = sum(
        int(r["min_cost_without_transfers"]) for r in coordination)
    result["coordination"]["cheapest_point_needs_transfer"] = sum(
        int(r["cheapest_point_needs_transfer"]) for r in coordination)
    result["coordination"]["max_reduction_share"] = max(
        float(r["max_reduction_same_cost_limit"]) for r in coordination)
    return result


def build() -> dict[Path, bytes]:
    provenance_path = INPUTS / "provenance.json"
    provenance = json.loads(provenance_path.read_text())
    for name, expected in provenance["inputs_sha256"].items():
        if digest((INPUTS / name).read_bytes()) != expected:
            raise ValueError(f"Changed frozen input: {name}")
    # Stable PDF metadata and identifiers; the vector drawing is unchanged.
    os.environ["SOURCE_DATE_EPOCH"] = "0"
    import reportlab
    from reportlab import rl_config
    if reportlab.Version != "4.4.9":
        raise RuntimeError(f"Use reportlab==4.4.9, found {reportlab.Version}")
    rl_config.invariant = 1
    sys.dont_write_bytecode = True
    original = load_module("benchmark_figure_source", INPUTS / "front_figures.py")
    scorer = load_module("benchmark_figure_scorer", INPUTS / "score_front.py")
    output = {}
    with tempfile.TemporaryDirectory(prefix="benchmark-figures-") as temporary:
        temp = Path(temporary)
        materialize_inputs(temp)
        original.SUITE = temp / "suite"
        original.RESULTS = temp / "results"
        original.OUT = temp / "figures"
        original.register_fonts()
        with contextlib.redirect_stdout(io.StringIO()):
            rows, _ = original.union_rows(scorer)
            original.union(rows)
            original.complement()
            points = original.point_records()
            original.positions(points)
            original.classes(points)
            original.coordination()
        for name in FIGURES:
            actual = (original.OUT / f"{name}.tsv").read_bytes()
            if actual != (INPUTS / "expected" / f"{name}.tsv").read_bytes():
                raise ValueError(f"Regenerated {name} table differs from the approved source")
            svg = (original.OUT / f"{name}.svg").read_bytes()
            if digest(svg) != provenance["original_assets_sha256"][f"{name}.svg"]:
                raise ValueError(f"Regenerated {name} SVG differs from the approved source")
            if name in PAPER_FIGURES:
                for extension in ("pdf", "svg"):
                    output[Path(f"paper/generated/benchmark-{name}.{extension}")] = (
                        original.OUT / f"{name}.{extension}").read_bytes()
            else:
                output[Path(f"website/companion/assets/benchmark-{name}.svg")] = svg
        result_metrics = metrics(original.OUT)
    evaluation = json.loads((INPUTS / "evaluation-manifest.json").read_text())
    summary = {"experiment": "BF_benchmark_figures",
               "description": "Five benchmark figures regenerated from the frozen audited evaluation records.",
               "command": COMMAND, "metrics": result_metrics}
    sources = {str((INPUTS / name).relative_to(ROOT)): value
               for name, value in provenance["inputs_sha256"].items()}
    sources[str(provenance_path.relative_to(ROOT))] = digest(provenance_path.read_bytes())
    sources["paper/scripts/gen_benchmark_figures.py"] = digest(Path(__file__).read_bytes())
    manifest = {"experiment": "BF_benchmark_figures", "command": COMMAND,
                "git_sha": provenance["source_commit"], "git_dirty": evaluation.get("git_dirty", True),
                "git_sha_note": "Plotting code and scientific input data match the source commit. "
                                "Evaluation metadata were generated in the source working tree; their snapshot "
                                "hash is pinned. git_dirty preserves that evaluation provenance.",
                "seed": 1,
                "seed_note": "Seed 1 for planner comparisons; union pools every recorded seed; "
                             "coordination uses exact fronts only.",
                "created_at": provenance["source_commit_date"], "sources_sha256": sources,
                "outputs_sha256": {str(p): digest(b) for p, b in output.items()},
                "source_assets_sha256": provenance["original_assets_sha256"],
                "scorer_commit": provenance["scorer_commit"], "reportlab": reportlab.Version,
                "cpus": evaluation.get("cpus", 1), "platform": evaluation.get("platform", "See evaluation snapshot"),
                "versions": evaluation.get("versions", {}), "runtime_s": 0,
                "runtime_note": "No new planner runs. Only aggregation and vector rendering.",
                "limits": "Frozen original evaluation protocol; union pools all planners and recorded seeds. "
                          "Complement, positions and classes use seed 1. Coordination uses exact fronts only.",
                "figures": list(FIGURES), "svg_identity": "Byte-identical to the approved source SVG files.",
                "pdf_identity": "Same drawing and embedded fonts; deterministic PDF timestamps and identifiers.",
                "assertions": "Input hashes, approved TSV byte equality, approved SVG byte equality, fixed cohorts."}
    output[RESULT / "summary.json"] = json_bytes(summary)
    output[RESULT / "manifest.json"] = json_bytes(manifest)
    return output


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="regenerate in a temporary directory and check every output")
    args = parser.parse_args()
    try:
        generated = build()
        changed = []
        for relative, content in generated.items():
            destination = ROOT / relative
            if args.check:
                if not destination.exists() or destination.read_bytes() != content:
                    changed.append(str(relative))
            else:
                destination.parent.mkdir(parents=True, exist_ok=True)
                destination.write_bytes(content)
        if changed:
            print("Stale or missing benchmark outputs:\n" + "\n".join(changed), file=sys.stderr)
            return 1
        print(f"Benchmark figures: {'checked' if args.check else 'generated'} {len(FIGURES)} figures and BF evidence.")
        return 0
    except (OSError, ValueError, RuntimeError, ImportError) as exc:
        print(f"Benchmark figures: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
