#!/usr/bin/env python3
"""The benchmark's coverage numbers: paper/results/S3_suite_coverage/summary.json and manifest.json.

    python3 construction/coverage_numbers.py --out paper/results/S3_suite_coverage --zeno ZENO --check ZENO_CHECK
    python3 construction/coverage_numbers.py --refresh-counts --out paper/results/S3_suite_coverage

The first form reruns `zeno check` and the Lean zeno-check on every certificate of the benchmark and measures
their time and peak memory on this machine; ZENO and ZENO_CHECK must match the binaries recorded in
construction/pool/second-pass.json. The second recomputes the counts and the size-band calibration only, and keeps the recorded measurements.
Stops if benchmark/ has uncommitted changes.

Metrics (counts as integers; seconds and kilobytes with two decimals; shares as fractions, printed as percentages):
  suite/instances/FAMILY/BAND        instances per map family and size band (small s <= 7, medium 8-18, large >= 19)
  suite/parts/PART                   index.tsv's part column (core, between_hubs since the trap pairs' removal)
  suite/points/FAMILY/{min,median,max}, suite/points/all/...; suite/points/classes/{p1,p2,p3_5,p6_10,over10}
  suite/shapes/SHAPE                 descriptors' shape_class
  suite/shapes_by_family/FAMILY/SHAPE  linear, convex, concave, mixed, at_most_two; FAMILY also includes all
  suite/certificates/{median_kb,max_kb,total_kb}
  suite/check/{cpp,lean}/{median_s,max_s,total_s,max_mib}; suite/solve/{median_s,max_s} (descriptors' seconds, the
                                     build machine's)
  pool/FAMILY/PURPOSE/{drawn,certified,certified_share} at solver@suite-build; pool/FAMILY/core/BAND/{...}
  pool/between/recheck/{certified,certified_share} and per band: the solver@suite-checkers re-check of the 296 brackets
  calibration/{instances,largest_size}, calibration/{lpg,optic}/BAND: mean HV of the development runs
                                     (construction/calibration/) that set the size bands
FAMILY: line, clusters, beyond, offcentre, between. Certified: verdict exact and both checkers accepting.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import importlib.util
import json
import os
import platform
import shlex
import statistics
import subprocess
import sys
import threading
import time
from datetime import datetime, timezone
from decimal import Decimal
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
_spec = importlib.util.spec_from_file_location("paper_numbers", ROOT / "planners" / "paper_numbers.py")
assert _spec and _spec.loader
pn = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(pn)  # dump() and git(): the same JSON writing and commit check as S1

FAMILIES = {"symmetric-line": "line", "symmetric-clusters": "clusters", "asymmetric-beyond-goal": "beyond",
            "asymmetric-off-centre-line": "offcentre", "asymmetric-between-hubs": "between"}
BANDS = ("small", "medium", "large")
COMMAND = ("python3 construction/coverage_numbers.py --out paper/results/S3_suite_coverage --zeno ZENO "
           "--check ZENO_CHECK")


def read_tsv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def band(s: str) -> str:
    return "small" if int(s) <= 7 else "medium" if int(s) <= 18 else "large"


def two(x: float) -> Decimal:
    return Decimal(f"{x:.2f}")


def share(k: int, n: int) -> Decimal:
    return Decimal(f"{k / n:.4f}") if n else Decimal("0")


def certified(r: dict[str, str]) -> bool:
    return r["verdict"] == "exact" and r["cpp_check"] == "accepted" and r["lean_check"] == "accepted"


def size_class(k: int) -> str:
    return "p1" if k == 1 else "p2" if k == 2 else "p3_5" if k <= 5 else "p6_10" if k <= 10 else "over10"


def timed(cmd: list[str], limits: dict[str, Any]) -> tuple[bool, float, float]:
    """(accepted, wall seconds, peak resident MiB) of one checker run, capped as check.py caps it."""
    capped = [sys.executable, "-I", str(HERE / "pool" / "memwrap.py")] if sys.platform == "darwin" else []
    env = {k: v for k, v in os.environ.items() if not k.startswith("MEMWRAP_")} | {
        "MEMWRAP_GIB": str(limits["memory_gib"])}
    start = time.monotonic()
    proc = subprocess.Popen([*capped, *cmd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env=env)
    timer = threading.Timer(limits["timeout_s"], proc.kill)
    timer.start()
    _, status, usage = os.wait4(proc.pid, 0)
    timer.cancel()
    wall = time.monotonic() - start
    rss = usage.ru_maxrss / (2**20 if sys.platform == "darwin" else 2**10)  # bytes on macOS, KiB on Linux
    return os.waitstatus_to_exitcode(status) == 0, wall, rss


def shapes_by_family(suite: Path, recorded: dict[str, Any]) -> dict[str, dict[str, int]]:
    """Pure aggregation of certified release records, checked against the existing S3 counts."""
    index_rows, desc_rows = read_tsv(suite / "index.tsv"), read_tsv(suite / "descriptors.tsv")
    index, desc = ({r["id"]: r for r in rows} for rows in (index_rows, desc_rows))
    if (len(index) != len(index_rows) or len(desc) != len(desc_rows) or set(index) != set(desc)
            or not all(certified(r) for r in desc.values())):
        sys.exit("coverage_numbers: duplicate/mismatched release IDs or an uncertified descriptor")
    shapes = ("linear", "convex", "concave", "mixed", "at_most_two")
    aggregate: dict[str, int] = {}
    out = {f: dict.fromkeys(shapes, 0) for f in FAMILIES.values()}
    for iid, r in index.items():
        d = desc[iid]
        if r["regime"] not in FAMILIES or d["regime"] != r["regime"]:
            sys.exit(f"coverage_numbers: unknown or inconsistent family for {iid}")
        shape, k = d["shape_class"], int(d["cardinality"])
        if (shape not in (*shapes[:-1], "single", "pair") or k < 1
                or (shape == "single") != (k == 1) or (shape == "pair") != (k == 2)):
            sys.exit(f"coverage_numbers: inconsistent front shape/cardinality for {iid}")
        aggregate[shape] = aggregate.get(shape, 0) + 1
        out[FAMILIES[r["regime"]]]["at_most_two" if k <= 2 else shape] += 1
    for family in (*FAMILIES.values(), "all"):
        rows = [desc[i] for i, r in index.items() if family == "all" or FAMILIES[r["regime"]] == family]
        if (len(rows) != recorded["instances"][family]["all"]
                or sum(int(r["cardinality"]) for r in rows) != recorded["points"][family]["total"]):
            sys.exit(f"coverage_numbers: {family} instance/point totals disagree with existing S3")
    if aggregate != recorded["shapes"]:
        sys.exit("coverage_numbers: aggregate shape counts disagree with existing S3")
    out["all"] = {shape: sum(row[shape] for row in out.values()) for shape in shapes}
    return out


def ranges_by_band(suite: Path, recorded: dict[str, Any]) -> dict[str, Any]:
    """Derive parameter and front-size ranges without measuring or solving anything."""
    index = {r["id"]: r for r in read_tsv(suite / "index.tsv")}
    desc = {r["id"]: r for r in read_tsv(suite / "descriptors.tsv")}
    if set(index) != set(desc):
        sys.exit("coverage_numbers: ranges require matching release IDs")
    values = []
    for iid, row in index.items():
        d = desc[iid]
        n, t, p = (int(row[k]) for k in ("n", "t", "p"))
        s, k = int(d["s"]), int(d["cardinality"])
        if (any(int(d[key]) != int(row[key]) for key in ("n", "t", "p"))
                or n < 1 or not 1 <= p <= t or s != 2*t-p or k < 1):
            sys.exit(f"coverage_numbers: inconsistent parameters for {iid}")
        values.append({"band": band(str(s)), "cities": n, "passengers": t,
                       "planes": p, "landings": s, "points": k})
    out = {}
    for b in (*BANDS, "all"):
        rows = [r for r in values if b == "all" or r["band"] == b]
        if not rows or len(rows) != recorded["instances"]["all"][b]:
            sys.exit(f"coverage_numbers: {b} range count disagrees with existing S3")
        out[b] = {key: {"min": min(r[key] for r in rows), "max": max(r[key] for r in rows)}
                  for key in ("cities", "passengers", "planes", "landings", "points")}
    return out


def medium_line_convex_front_sizes(suite: Path) -> list[int]:
    """Front sizes of the three medium line instances with convex fronts."""
    sizes = sorted(int(row["cardinality"]) for row in read_tsv(suite / "descriptors.tsv")
                   if row["regime"] == "symmetric-line" and band(row["s"]) == "medium"
                   and row["shape_class"] == "convex")
    if len(sizes) != 3:
        raise ValueError("Expected three medium line instances with convex fronts")
    return sizes


def calibration_metrics() -> dict[str, Any]:
    """Mean HV per development instance for the two planners that set the size bands."""
    bundle = read_tsv(HERE / "calibration" / "bundle-instances.tsv")
    sizes = {r["id"]: int(r["s"]) for r in bundle}
    if len(sizes) != len(bundle):
        raise ValueError("Duplicate development instance")
    scores = {"lpg": {}, "optic": {}}
    for row in read_tsv(HERE / "calibration" / "retimed-instances.tsv"):
        planner, iid = row["planner"], row["id"]
        if planner not in scores:
            continue
        if iid in scores[planner] or sizes.get(iid) != int(row["s"]):
            raise ValueError(f"Unexpected calibration score: {planner}, {iid}")
        scores[planner][iid] = Decimal(row["hv"])
    if any(set(values) != set(sizes) for values in scores.values()):
        raise ValueError("Incomplete calibration scores")
    for step in {r["step"] for r in bundle}:
        ids = [r["id"] for r in bundle if r["step"] == step]
        if statistics.mean(scores["lpg"][i] for i in ids) <= statistics.mean(scores["optic"][i] for i in ids):
            raise ValueError(f"The reported LPG-td lead does not hold at calibration step {step}")
    largest = max(sizes.values())
    groups = {"small": (1, 7, 3), "size_8": (8, 8, 2), "medium": (8, 18, 2),
              "large_to_40": (19, 40, 2), "above_40": (41, largest, 2)}
    result = {"instances": len(sizes), "largest_size": largest}
    for planner, values in scores.items():
        result[planner] = {
            key: round(statistics.mean(v for i, v in values.items() if low <= sizes[i] <= high), places)
            for key, (low, high, places) in groups.items()
        }
    return result


def refresh_shapes(out: Path) -> int:
    """Augment stored counts without re-running or re-dating the measured certificate checks."""
    summary_path, manifest_path = out / "summary.json", out / "manifest.json"
    if not summary_path.is_file() or not manifest_path.is_file():
        sys.exit("coverage_numbers: --refresh-counts needs an existing summary.json and manifest.json")
    summary = json.loads(summary_path.read_text(encoding="utf-8"), parse_float=Decimal)
    if summary.get("experiment") != "S3_suite_coverage":
        sys.exit("coverage_numbers: --refresh-counts needs an S3_suite_coverage summary")
    suite = summary["metrics"]["suite"]
    counts = shapes_by_family(ROOT / "benchmark", suite)
    if "shapes_by_family" in suite and suite["shapes_by_family"] != counts:
        sys.exit("coverage_numbers: existing family shape counts disagree with the release")
    suite["shapes_by_family"] = counts
    suite["ranges"] = ranges_by_band(ROOT / "benchmark", suite)
    suite["medium_line_convex_front_sizes"] = medium_line_convex_front_sizes(ROOT / "benchmark")
    summary["metrics"]["calibration"] = calibration_metrics()
    output = out.resolve()
    output_arg = str(output.relative_to(ROOT)) if output.is_relative_to(ROOT) else str(output)
    sources = {"benchmark/index.tsv": ROOT / "benchmark" / "index.tsv",
               "benchmark/descriptors.tsv": ROOT / "benchmark" / "descriptors.tsv",
               "construction/coverage_numbers.py": Path(__file__).resolve()}
    derivation = {
        "command": shlex.join(["python3", "construction/coverage_numbers.py", "--refresh-counts", "--out", output_arg]),
        "sources_sha256": {name: hashlib.sha256(path.read_bytes()).hexdigest() for name, path in sources.items()},
        "measurements_manifest_sha256": hashlib.sha256(manifest_path.read_bytes()).hexdigest(),
        "created_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S+00:00"),
        "git_sha": pn.git("rev-parse", "HEAD"),
        "git_dirty": bool(pn.git("status", "--porcelain")),
    }
    for key in ("suite/shapes_by_family", "suite/ranges", "suite/medium_line_convex_front_sizes"):
        summary.setdefault("derivations", {})[key] = derivation
    calibration_sources = {str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest()
                           for p in (HERE / "calibration" / "bundle-instances.tsv",
                                     HERE / "calibration" / "retimed-instances.tsv",
                                     HERE / "pool" / "grid.json", Path(__file__).resolve())}
    summary["derivations"]["calibration"] = {**derivation, "sources_sha256": calibration_sources}
    summary_path.write_text(pn.dump(summary) + "\n", encoding="utf-8")
    print("coverage_numbers: refreshed family counts, ranges and calibration; existing measurements and manifest retained")
    return 0


def suite_metrics(suite: Path, zeno: str, check: str) -> dict[str, Any]:
    index = {r["id"]: r for r in read_tsv(suite / "index.tsv")}
    desc = {r["id"]: r for r in read_tsv(suite / "descriptors.tsv")}
    if set(index) != set(desc) or not all(certified(r) for r in desc.values()):
        sys.exit("coverage_numbers: benchmark/ is not 204 certified instances with descriptors")
    fam = {i: FAMILIES[r["regime"]] for i, r in index.items()}
    out: dict[str, Any] = {"instances": {
        f: {b: sum(fam[i] == f and band(desc[i]["s"]) == b for i in index) for b in BANDS}
        | {"all": sum(fam[i] == f for i in index)} for f in FAMILIES.values()}
        | {"all": {b: sum(band(d["s"]) == b for d in desc.values()) for b in BANDS} | {"all": len(index)}}}
    out["parts"] = {p.replace("+", "_").replace("-", "_"): sum(r["part"] == p for r in index.values())
                    for p in sorted({r["part"] for r in index.values()})}

    def spread(ks: list[int]) -> dict[str, Any]:
        return {"min": min(ks), "median": two(statistics.median(ks)), "max": max(ks), "total": sum(ks)}

    k = {i: int(d["cardinality"]) for i, d in desc.items()}
    out["points"] = {f: spread([k[i] for i in index if fam[i] == f]) for f in FAMILIES.values()} | {
        "all": spread(list(k.values())),
        "classes": {c: sum(size_class(v) == c for v in k.values()) for c in ("p1", "p2", "p3_5", "p6_10", "over10")}}
    out["shapes"] = {s: sum(d["shape_class"] == s for d in desc.values())
                     for s in sorted({d["shape_class"] for d in desc.values()})}
    out["shapes_by_family"] = shapes_by_family(suite, out)
    sizes = [(suite / "certificates" / f"{i}.cert").stat().st_size / 1000 for i in index]
    out["certificates"] = {"median_kb": two(statistics.median(sizes)), "max_kb": two(max(sizes)),
                           "total_kb": two(sum(sizes))}
    runs: dict[str, list[tuple[float, float]]] = {"cpp": [], "lean": []}
    limits = json.loads((suite / "limits.json").read_text(encoding="utf-8"))
    for i in sorted(index):
        cert = str(suite / "certificates" / f"{i}.cert")
        for name, cmd in (("cpp", [zeno, "check", cert]), ("lean", [check, cert])):
            ok, wall, rss = timed(cmd, limits)
            if not ok:
                sys.exit(f"coverage_numbers: the {name} checker rejects a certificate of the suite")
            runs[name].append((wall, rss))
    out["check"] = {n: {"median_s": two(statistics.median(w for w, _ in v)), "max_s": two(max(w for w, _ in v)),
                        "total_s": two(sum(w for w, _ in v)), "max_mib": two(max(m for _, m in v))}
                    for n, v in runs.items()}
    out["ranges"] = ranges_by_band(suite, out)
    out["medium_line_convex_front_sizes"] = medium_line_convex_front_sizes(suite)
    secs = [float(d["seconds"]) for d in desc.values()]
    out["solve"] = {"median_s": two(statistics.median(secs)), "max_s": two(max(secs))}
    return out


def pool_metrics(pool: Path) -> dict[str, Any]:
    index = {r["id"]: r for r in read_tsv(pool / "index.tsv")}
    desc = read_tsv(pool / "descriptors.tsv")
    out: dict[str, Any] = {}
    for regime, f in FAMILIES.items():
        rows = [d for d in desc if d["regime"] == regime]
        for purpose in sorted({index[d["id"]]["purpose"] for d in rows}):
            rs = [d for d in rows if index[d["id"]]["purpose"] == purpose]
            n, c = len(rs), sum(certified(d) for d in rs)
            out.setdefault(f, {})[purpose] = {"drawn": n, "certified": c, "certified_share": share(c, n)} | {
                b: {"drawn": len(bs), "certified": sum(certified(d) for d in bs),
                    "certified_share": share(sum(certified(d) for d in bs), len(bs))}
                for b in BANDS if (bs := [d for d in rs if band(d["s"]) == b])}
    again = {r["id"]: r for r in read_tsv(pool / "crossed-2nd" / "descriptors.tsv")}
    crossed = [d for d in desc if d["regime"] == "asymmetric-between-hubs"]
    if {d["id"] for d in crossed if d["verdict"] == "bracket"} != set(again):
        sys.exit("coverage_numbers: crossed-2nd/descriptors.tsv is not the pool's crossed brackets")

    def now(d: dict[str, str]) -> bool:
        return certified(d) or (d["id"] in again and certified(again[d["id"]]))

    out["between"]["recheck"] = {"brackets": len(again),
                                 "brackets_certified": sum(certified(r) for r in again.values()),
                                 "certified": sum(now(d) for d in crossed),
                                 "certified_share": share(sum(now(d) for d in crossed), len(crossed))} | {
        b: {"certified": sum(now(d) for d in bs), "certified_share": share(sum(now(d) for d in bs), len(bs))}
        for b in BANDS if (bs := [d for d in crossed if band(d["s"]) == b])}
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--zeno")
    ap.add_argument("--check")
    ap.add_argument("--any-zeno", action="store_true",
                    help="accept a zeno other than pool/second-pass.json's (the copy's solver); the manifest says so")
    ap.add_argument("--any-check", action="store_true",
                    help="accept a Lean zeno-check other than pool/second-pass.json's, such as one built from the "
                         "copy's Lean source (binaries differ by machine); the manifest says so")
    ap.add_argument("--refresh-counts", "--refresh-shapes", dest="refresh_shapes", action="store_true",
                    help="refresh stored family shape counts, parameter ranges and development calibration; no runs")
    ap.add_argument("--allow-dirty", action="store_true", help="for a trial run: manifest.json then says git_dirty")
    a = ap.parse_args()
    if a.refresh_shapes:
        return refresh_shapes(a.out)
    if not a.zeno or not a.check:
        ap.error("--zeno and --check are required unless --refresh-counts is set")
    dirty = bool(pn.git("status", "--porcelain", "--", "benchmark"))
    if dirty and not a.allow_dirty:
        sys.exit("coverage_numbers: suite/ has uncommitted changes; commit them first, so that git_sha names the "
                 "numbers' source")
    pin = json.loads((HERE / "pool" / "second-pass.json").read_text(encoding="utf-8"))["solver"]
    zeno_note = check_note = None
    for path, want, name in ((a.zeno, pin["zeno_sha256"], "zeno"), (a.check, pin["zeno_check_sha256"], "zeno-check")):
        got = hashlib.sha256(Path(path).read_bytes()).hexdigest()
        if got == want:
            continue
        if name == "zeno" and a.any_zeno:
            zeno_note = (f"zeno is not the second-pass binary (sha256 {got}, not {want}); its `check` command "
                         "verifies the same certificates")
            continue
        if name == "zeno-check" and a.any_check:
            check_note = (f"zeno-check is not the second-pass binary (sha256 {got}, not {want}); it is built from "
                          "the Lean source whose soundness theorems cover it")
            continue
        sys.exit(f"coverage_numbers: {path} has not the sha256 of pool/second-pass.json ({want[:12]})"
                 + ("; --any-zeno accepts another zeno" if name == "zeno" else "; --any-check accepts another zeno-check"))
    start = time.monotonic()
    m = {"suite": suite_metrics(ROOT / "benchmark", a.zeno, a.check), "pool": pool_metrics(HERE / "pool"),
         "calibration": calibration_metrics()}
    build = json.loads((ROOT / "benchmark" / "build.json").read_text(encoding="utf-8"))
    pools = json.loads((HERE / "pool" / "pools.json").read_text(encoding="utf-8"))["solver"]["commit"]
    summary = {
        "experiment": "S3_suite_coverage",
        "description": "ZenoBench v1.0's coverage (instances per family, band and part; front sizes and shapes), "
                       "the cost of its certificates (size; both checkers' time and memory, measured again), and "
                       "the candidate pool's certification rates (solver@suite-build; the crossed brackets again with solver@suite-checkers).",
        "command": COMMAND,
        "inputs": "benchmark/, construction/pool/index.tsv, descriptors.tsv, crossed-2nd/descriptors.tsv; ZENO and "
                  "ZENO_CHECK of construction/pool/second-pass.json",
        "metrics": m,
    }
    manifest = {
        "experiment": "S3_suite_coverage",
        "git_sha": pn.git("rev-parse", "HEAD"),
        "git_dirty": dirty,
        "cpus": 1,
        "platform": f"{platform.system()} {platform.machine()}, "
                    + (subprocess.run(["sysctl", "-n", "machdep.cpu.brand_string"], capture_output=True,
                                      text=True).stdout.strip() if sys.platform == "darwin" else platform.processor()),
        "runtime_s": round(time.monotonic() - start),
        "runtime_note": "runtime_s: both checkers on every certificate, one run at a time",
        "seed": [],
        "created_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S+00:00"),
        "versions": {"suite": build["suite"], "checkers": pn.short(pin["commit"]), "pool": pn.short(pools),
                     "python": platform.python_version()},
    }
    if zeno_note:
        manifest["zeno_note"] = zeno_note
    if check_note:
        manifest["check_note"] = check_note
    a.out.mkdir(parents=True, exist_ok=True)
    (a.out / "summary.json").write_text(pn.dump(summary) + "\n", encoding="utf-8")
    (a.out / "manifest.json").write_text(pn.dump(manifest) + "\n", encoding="utf-8")
    s, p = m["suite"], m["pool"]
    print(f"coverage_numbers: {s['instances']['all']['all']} instances, {s['points']['all']['total']} front points; "
          f"check median {s['check']['cpp']['median_s']} s (zeno), {s['check']['lean']['median_s']} s (Lean); "
          f"between the hubs {p['between']['recheck']['certified']} of {p['between']['open']['drawn']} certified")
    return 0


if __name__ == "__main__":
    sys.exit(main())
