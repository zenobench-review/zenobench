#!/usr/bin/env python3
"""Descriptors of the pool that pool.py does not compute, each with its exact meaning.

    extra.py ROOT --zeno ZENO --greedy GREEDY [--workers W] [--ppp-limit N] [--greedy-timeout S]

ROOT is a pool built by build_pool.py: index.tsv, describe/ID.json (pool.py describe) and
statsjson/ID.json (zeno --stats-json, written by memwrap.py during the --stats run of describe; when
one is missing, extra.py runs `ZENO ... --stats-json` itself, timed out like describe). GREEDY is
tools/greedy.cpp, compiled with `c++ -std=c++17 -O2`: a
simple greedy scheduler for symmetric instances. For every multiset of t outbound and t - p return
landings (a PPP) and every choice of the landings flown as a drop-off and pick-up pair, it deals the
remaining crossings longest first to the least-loaded plane, then the pairs to the two least-loaded
planes, and keeps the Pareto set of (cost, resulting makespan).

Writes ROOT/extra/ID.json and ROOT/extra.tsv, one row per instance of index.tsv, never dropping one.
Columns (empty = not defined or not computed):

  id, stratum, regime, seed, association
  status            pool.py's status of the --stats run: ok, timeout, error.
  verdict           zeno's verdict: exact, bracket, unproved (pool.py).
  certified         yes iff status ok, verdict exact, pool.py confirmed the regime, and both
                    `zeno check` and the Lean `zeno-check` accepted the certificate. Only then are
                    the front and the descriptors below established.
  why_not           for certified = no: timeout (the --stats run hit the per-run timeout), memory
                    (memwrap killed zeno at the ceiling), error, bracket (non-symmetric gaps or the
                    fastest point not all certified within --refine-seconds), unproved,
                    not_confirmed, certificate_timeout, certificate_failed (memory ceiling or error), cpp_rejected,
                    lean_rejected, lean_timeout, lean_memory, inconsistent (stats-json disagrees).
  route             stats-json flights.route: A1, AD (symmetric, only (AΔ)), A1-NS, T+AL, none.
  lean_theorem      the soundness declaration the Lean checker printed (ZenoFront.Cert.check_sound_hub,
                    ZenoFront.Cert2.check_sound, ..._aligned, ..._work).
  assumption        what the accepted certificate needs of the central flights, from the Lean checker's
                    output: none (every table: only lemma R gaps, and for non-symmetric instances a
                    fastest point certified without assumption), A1|AD, A1-NS, T+AL, or T.
  covered_by        the results of doc/theory/exact-front.md (revision 3) that make the certified list
                    the Pareto front of all feasible plans, from (lean_theorem, assumption): Thm 8.2
                    (every table, or under (H), which (A1) and (AΔ) imply by Lemma 1.5; front Thm 4.5),
                    Thm 8.7 (every table, or under (A1-NS); front Cor 5.6), Thm 8.8 (under (T),
                    aligned; front Thm 5.12, Cor 5.13), Thm 8.9 (under (T), with the work bound of
                    Prop 3.7). The table satisfies the assumption by its regime (pool.py's test).
  k                 front cardinality (certified fronts; achieved points otherwise, from pool.py).
  gaps              k - 1.
  levels, cities, q_max
                    stats-json: number of levels, cities left after the dominance reduction,
                    min(p, t - p + 1).
  parity_gaps       symmetric: relaxation_below_front.gaps, the number of gaps where lemma R's
                    relaxation L (partitions into p groups with no admissibility) lies below the front:
                    L(level) < C_k. Exact for every instance (doc/stats-json.md). It equals the
                    number of `forest` gaps of the certificate (checked here).
  parity_levels     symmetric: relaxation_below_front.levels, the number of levels T in those gaps
                    with L(T) < C_k.
  gap_levels        symmetric: the sum over gaps of their levels (T_{k+1} - T_k).
  kinds             non-symmetric: the gap kinds, as kind:count separated by commas.
  search_gaps       non-symmetric: gaps of kind `search`.
  waiting_gaps      non-symmetric: certified gaps of kind `search` with balanced_below_front true:
                    a balanced role configuration cheaper than the front fits the level by its
                    loads, yet no configuration of that cost has a schedule finishing before the next
                    point (doc/stats-json.md, "What can be concluded"; Prop 5.7). The sign of harmful
                    waiting. Established only when certified = yes.
  waiting_unknown   non-symmetric: certified gaps of kind `search` with balanced_below_front null
                    (nothing known about waiting there).
  bbf_true          non-symmetric: gaps (any kind) with balanced_below_front true.
  open_gaps         non-symmetric: gaps of kind `open`.
  fastest_kind      stats-json fastest.kind; fastest_work_only: only the work bound W (Prop 3.7)
                    certifies the first point (fastest.work_bound.needed).
  deadline_possible non-symmetric: some gap is open with open_reason `incomplete` and the bracket ran
                    at least 90% of --refine-seconds: the verdict may depend on the machine's speed.
  greedy_status     symmetric only: ok, timeout, size (PPP count above --ppp-limit: not run),
                    uncertified (front not certified: not run).
  greedy_ppps       the number of PPPs the greedy enumerates: C(n+t-1, t) * C(n+t-p-1, t-p).
  greedy_points     points of the greedy front.
  greedy_missed     points of the exact front that the greedy front does not contain.
  greedy_unsound    greedy points that no front point weakly dominates (must be 0: each is a plan).
  worker_seconds    wall seconds of every zeno and checker run on the instance during describe (from
                    ROOT/memwrap.log; the runs of one instance are sequential): the instance's cost.
                    Empty when a run overlaps a window given by --exclude-window (a system sleep:
                    the log of the suite pool's run measured durations on the Unix clock, which
                    counts sleep; the timeouts of pool.py and zeno's refinement deadline do not).
  lean_seconds      wall seconds of the Lean checker on its certificate; peak_gib: the largest
                    physical footprint of those runs, in GiB. Timings are contended (12 workers).
  cities_sha256     sha256 of the reduced city multiset: the (d, dbar, c) of the cities that no other city
                    dominates (no slower to either hub and no dearer, or identical with a smaller index; the
                    dominance of describe_front.py), sorted, as `d dbar c` lines. With t and p it fixes the
                    front (the near-duplicate check of the selection rule).
  front_sha256      sha256 of the front as `cost makespan` lines by increasing cost (an identity for the
                    near-duplicate check; certified fronts only).
  nh_status, nh_k, handover_points, needs_handover, nh_lean
                    copied from ROOT/nh.tsv when present (handover.py, run with zeno at solver
                    solver@example-running; every other column comes from solver@stats): the status of `zeno --no-handover`,
                    the size of the front F_nh of the plans without hand-over (Theorem 5.17, Theorem 6.11),
                    the number of points of the certified front F that are not in F_nh, whether F != F_nh
                    (the instance needs a hand-over), and the verdict of the Lean cross-check (match,
                    mismatch, or empty when the instance was not in its sample). Certified instances of
                    the four certified regimes only.
  statsjson_match   the stats-json front equals pool.py's front and its `certified` equals the
                    verdict (yes/no).

Python 3.11 or later, standard library only.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import re
import subprocess
import sys
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

Json = dict[str, object]
SYMMETRIC = ("sym-metric", "symmetric-line", "symmetric-clusters")  # d = dbar by construction

COLUMNS = ("id", "stratum", "regime", "seed", "association", "status", "verdict", "certified", "why_not", "route",
           "lean_theorem", "assumption", "covered_by", "k", "gaps", "levels", "cities", "q_max", "parity_gaps", "parity_levels",
           "gap_levels", "kinds", "search_gaps", "waiting_gaps", "waiting_unknown", "bbf_true", "open_gaps",
           "fastest_kind", "fastest_work_only", "deadline_possible", "greedy_status", "greedy_ppps",
           "greedy_points", "greedy_missed", "greedy_unsound", "worker_seconds", "lean_seconds", "peak_gib",
           "cities_sha256", "front_sha256", "statsjson_match", "nh_status", "nh_k", "handover_points",
           "needs_handover", "nh_lean")

ASSUMPTION = {  # the clause the Lean checker prints, shortened
    "for every central flight table": "none",
    "for every central flight table satisfying A1 or AΔ": "A1|AD",
    "for every central flight table satisfying A1-NS": "A1-NS",
    "for every central flight table satisfying the hub triangles (T) (T+AL: the durations are aligned)": "T+AL",
    "for every central flight table satisfying the hub triangles (T)": "T",
}
COVERED = {  # (Lean declaration, assumption) -> the results of doc/theory/exact-front.md (revision 3)
    ("ZenoFront.Cert.check_sound_hub", "none"): "Thm 8.2: all gaps relaxed, every central table",
    ("ZenoFront.Cert.check_sound_hub", "A1|AD"): "Thm 8.2 under (H), from (A1) or (AΔ) by Lemma 1.5; front Thm 4.5",
    ("ZenoFront.Cert2.check_sound", "none"): "Thm 8.7: lemma R gaps only, every central table",
    ("ZenoFront.Cert2.check_sound", "A1-NS"): "Thm 8.7 under (A1-NS); front Cor 5.6",
    ("ZenoFront.Cert2.check_sound_aligned", "T+AL"): "Thm 8.8 under (T), aligned; front Thm 5.12, Cor 5.13",
    ("ZenoFront.Cert2.check_sound_work", "T"): "Thm 8.9 under (T): lemma R gaps and the work bound (Prop 3.7)",
}


def read_tsv(path: Path) -> list[dict[str, str]]:
    lines = path.read_text(encoding="utf-8").splitlines()
    header = lines[0].split("\t")
    return [dict(zip(header, line.split("\t"))) for line in lines[1:] if line]


def load(path: Path) -> Json | None:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return None


def get(obj: object, *keys: str) -> object:
    for key in keys:
        if not isinstance(obj, dict):
            return None
        obj = obj.get(key)
    return obj


def parse_data(text: str) -> tuple[list[int], list[int], list[int]]:
    rows: list[list[int]] = []
    for line in text.splitlines():
        if line.strip() == "central":
            break
        if line.strip():
            rows.append([int(x) for x in line.split()])
    d, c = rows[0], rows[-1]
    return d, rows[1] if len(rows) == 3 else d, c


def ppps(n: int, t: int, p: int) -> int:
    return math.comb(n + t - 1, t) * math.comb(n + t - p - 1, t - p)


def why_not(desc: Json) -> str:
    status = desc.get("status")
    if status == "timeout":
        return "timeout"
    if status != "ok":
        return "memory" if "memwrap: killed" in str(desc.get("error", "")) else "error"
    if desc.get("verdict") != "exact":
        return str(desc.get("verdict"))
    if desc.get("regime_confirmed") is not True:
        return "not_confirmed"
    cert = desc.get("certificate")
    if not isinstance(cert, dict) or cert.get("status") != "ok":
        if isinstance(cert, dict) and cert.get("status") == "timeout":
            return "certificate_timeout"
        return "certificate_failed"
    for key, name in (("cpp_check", "cpp"), ("lean_check", "lean")):
        verdict = get(cert, key, "verdict")
        output = str(get(cert, key, "output") or "")
        if verdict == "timeout":
            return f"{name}_timeout"
        if verdict != "accepted":
            return f"{name}_memory" if output.startswith("memwrap:") else f"{name}_rejected"
    return ""


def describe_points(desc: Json) -> list[tuple[int, int]]:
    pts = get(desc, "descriptors", "front", "points")
    if not isinstance(pts, list):
        return []
    return sorted((int(a), int(b)) for a, b in pts)


def run_statsjson(root: Path, row: dict[str, str], zeno: str, limits: Json, target: Path) -> Json | None:
    cmd = [zeno, "-n", row["n"], "-t", row["t"], "-p", row["p"], "-d", str(root / row["path"]), "--threads",
           str(limits["threads"]), "--refine-seconds", str(limits["refine_seconds"]), "--stats-json", str(target)]
    try:
        subprocess.run(cmd, capture_output=True, text=True, timeout=float(limits["timeout_s"]))
    except subprocess.TimeoutExpired:
        return None
    return load(target)


def greedy(root: Path, row: dict[str, str], exe: str, timeout: float) -> tuple[str, list[tuple[int, int]]]:
    d, _, c = parse_data((root / row["path"]).read_text(encoding="utf-8"))
    cmd = [exe, ",".join(map(str, d)), ",".join(map(str, c)), row["t"], row["p"]]
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, check=True)
    except subprocess.TimeoutExpired:
        return "timeout", []
    pts = sorted((int(a), int(b)) for a, b in (line.split() for line in out.stdout.splitlines() if line.strip()))
    return "ok", pts


def read_log(root: Path, windows: list[tuple[float, float]]) -> dict[str, dict[str, float]]:
    """Per instance id: total wall seconds, Lean checker seconds, peak footprint (memwrap.log); the
    seconds are NaN when a run overlaps one of `windows`."""
    out: dict[str, dict[str, float]] = {}
    path = root / "memwrap.log"
    if not path.exists():
        return out
    for line in path.read_text(encoding="utf-8").splitlines():
        f = line.split("\t")
        if len(f) < 7:
            continue
        gid = Path(f[6]).stem
        rec = out.setdefault(gid, {"wall": 0.0, "lean": 0.0, "peak": 0.0})
        if any(float(f[0]) < b and float(f[1]) > a for a, b in windows):
            rec["wall"] = rec["lean"] = float("nan")
        rec["wall"] += float(f[2])
        rec["peak"] = max(rec["peak"], float(f[3]))
        if f[5].startswith("zeno-check"):
            rec["lean"] += float(f[2])
    return out


def cities_sha256(d: list[int], db: list[int], c: list[int]) -> str:
    cities = list(zip(d, db, c))
    kept = sorted({cx for x, cx in enumerate(cities)
                   if not any(cities[y] == cx for y in range(x))
                   and not any(cy != cx and all(a <= b for a, b in zip(cy, cx)) for cy in cities)})
    return hashlib.sha256("".join(f"{a} {b} {e}\n" for a, b, e in kept).encode()).hexdigest()


def one(root: Path, row: dict[str, str], args: argparse.Namespace, limits: Json,
        log: dict[str, dict[str, float]]) -> dict[str, str]:
    gid = row["id"]
    desc = load(root / "describe" / f"{gid}.json") or {"status": "missing"}
    out: dict[str, object] = {"id": gid, "stratum": row["stratum"], "regime": row["regime"], "seed": row["seed"],
                              "association": json.loads(row["parameters"])["association"],
                              "status": desc.get("status"), "verdict": desc.get("verdict")}
    reason = why_not(desc)
    symmetric = row["regime"] in SYMMETRIC
    out["cities_sha256"] = cities_sha256(*parse_data((root / row["path"]).read_text(encoding="utf-8")))
    sj_path = root / "statsjson" / f"{gid}.json"
    sj = load(sj_path)
    if sj is None and desc.get("status") == "ok":
        sj = run_statsjson(root, row, args.zeno, limits, sj_path)
    points = describe_points(desc)
    if sj is not None and desc.get("status") == "ok":
        sj_points = sorted((int(p["cost"]), int(p["makespan"])) for p in sj["front"])
        match = sj_points == points and bool(sj["certified"]) == (desc.get("verdict") == "exact")
        out["statsjson_match"] = match
        if not match and not reason:
            reason = "inconsistent"
    out["certified"] = reason == ""
    out["why_not"] = reason
    lean_out = str(get(desc, "certificate", "lean_check", "output") or "")
    m = re.search(r"(for every central flight table[^;]*); (ZenoFront\.[\w.]+)\)", lean_out)
    if reason == "" and m:
        out["lean_theorem"] = m.group(2)
        out["assumption"] = ASSUMPTION.get(m.group(1), m.group(1))
        out["covered_by"] = COVERED.get((m.group(2), out["assumption"]), "")
    if points and reason == "":
        out["front_sha256"] = hashlib.sha256("".join(f"{a} {b}\n" for a, b in points).encode()).hexdigest()
    if points:
        out["k"] = len(points)
        out["gaps"] = len(points) - 1
    if sj is not None:
        out["route"] = get(sj, "flights", "route")
        out["levels"] = get(sj, "levels", "count")
        out["cities"] = sj.get("cities")
        out["q_max"] = sj.get("q_max")
        out["fastest_kind"] = get(sj, "fastest", "kind")
        gaps = sj.get("gaps") or []
        assert isinstance(gaps, list)
        if symmetric:
            rbf = sj.get("relaxation_below_front") or {}
            out["parity_gaps"] = get(rbf, "gaps")
            out["parity_levels"] = get(rbf, "levels")
            out["gap_levels"] = sum(int(g.get("levels") or 0) for g in gaps)
            forest = int(get(sj, "gap_proofs", "forest") or 0)
            if out["parity_gaps"] is not None and int(out["parity_gaps"]) != forest:
                out["statsjson_match"] = False
        else:
            kinds = Counter(str(g.get("kind")) for g in gaps)
            out["kinds"] = ",".join(f"{k}:{v}" for k, v in sorted(kinds.items()))
            out["search_gaps"] = kinds.get("search", 0)
            out["open_gaps"] = kinds.get("open", 0)
            out["waiting_gaps"] = sum(1 for g in gaps if g.get("kind") == "search" and g.get("certified") is True
                                      and g.get("balanced_below_front") is True)
            out["waiting_unknown"] = sum(1 for g in gaps if g.get("kind") == "search" and g.get("certified") is True
                                         and g.get("balanced_below_front") is None)
            out["bbf_true"] = sum(1 for g in gaps if g.get("balanced_below_front") is True)
            out["fastest_work_only"] = get(sj, "fastest", "work_bound", "needed")
            exact_s = float(get(sj, "seconds", "exact") or 0)
            incomplete = any(g.get("kind") == "open" and g.get("open_reason") == "incomplete" for g in gaps)
            out["deadline_possible"] = incomplete and exact_s >= 0.9 * float(limits["refine_seconds"])
    if symmetric:
        n, t, p = int(row["n"]), int(row["t"]), int(row["p"])
        count = ppps(n, t, p)
        out["greedy_ppps"] = count
        if reason != "":
            out["greedy_status"] = "uncertified"
        elif count > args.ppp_limit:
            out["greedy_status"] = "size"
        else:
            status, g = greedy(root, row, args.greedy, args.greedy_timeout)
            out["greedy_status"] = status
            if status == "ok":
                front = set(points)
                out["greedy_points"] = len(g)
                out["greedy_missed"] = len(front - set(g))
                out["greedy_unsound"] = sum(1 for a in g if not any(c <= a[0] and m <= a[1] for c, m in front))
    if gid in log:
        if not math.isnan(log[gid]["wall"]):
            out["worker_seconds"] = round(log[gid]["wall"], 3)
            out["lean_seconds"] = round(log[gid]["lean"], 3)
        out["peak_gib"] = round(log[gid]["peak"], 4)
    (root / "extra").mkdir(exist_ok=True)
    (root / "extra" / f"{gid}.json").write_text(json.dumps(out, indent=1) + "\n", encoding="utf-8")
    return {k: cell(out.get(k)) for k in COLUMNS}


def cell(value: object) -> str:
    if value is None:
        return ""
    if isinstance(value, bool):
        return "yes" if value else "no"
    return str(value)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("root", type=Path)
    ap.add_argument("--zeno", required=True)
    ap.add_argument("--greedy", required=True)
    ap.add_argument("--workers", type=int, default=12)
    ap.add_argument("--ppp-limit", type=int, default=10**8)
    ap.add_argument("--greedy-timeout", type=float, default=60.0)
    ap.add_argument("--nh-only", action="store_true",
                    help="copy nh.tsv's columns into the existing extra.tsv and change nothing else (an "
                         "annotation added after the build, whose timings extra.py could not recompute)")
    ap.add_argument("--exclude-window", action="append", default=[],
                    help="START,END (Unix seconds): drop the timings of runs that overlap it (repeatable)")
    args = ap.parse_args()
    root: Path = args.root
    limits = json.loads((root / "limits.json").read_text(encoding="utf-8"))
    rows = read_tsv(root / "index.tsv")
    windows = [tuple(float(x) for x in w.split(",")) for w in args.exclude_window]
    log = read_log(root, windows)
    nh = {r["id"]: r for r in read_tsv(root / "nh.tsv")} if (root / "nh.tsv").exists() else {}
    if args.nh_only:
        old = read_tsv(root / "extra.tsv")
        for r in old:
            r.update({k: v for k, v in nh.get(r["id"], {}).items() if k != "id"})
        lines = ["\t".join(COLUMNS)] + ["\t".join(r.get(c, "") for c in COLUMNS) for r in old]
        (root / "extra.tsv").write_text("\n".join(lines) + "\n", encoding="utf-8")
        print(f"extra: nh.tsv's columns copied into {len(old)} rows ({len(nh)} in nh.tsv)", file=sys.stderr)
        return 0
    with ThreadPoolExecutor(args.workers) as ex:
        out = list(ex.map(lambda r: one(root, r, args, limits, log), rows))
    for r in out:
        r.update({k: v for k, v in nh.get(r["id"], {}).items() if k != "id"})
    out.sort(key=lambda r: r["id"])
    lines = ["\t".join(COLUMNS)] + ["\t".join(r.get(c, "") for c in COLUMNS) for r in out]
    (root / "extra.tsv").write_text("\n".join(lines) + "\n", encoding="utf-8")
    unsound = [r["id"] for r in out if r["greedy_unsound"] not in ("", "0")]
    bad = [r["id"] for r in out if r["statsjson_match"] == "no"]
    print(f"extra: {len(out)} instances, {sum(r['certified'] == 'yes' for r in out)} certified; "
          f"greedy unsound on {len(unsound)}, stats-json mismatch on {len(bad)}", file=sys.stderr)
    return 1 if unsound else 0


if __name__ == "__main__":
    sys.exit(main())
