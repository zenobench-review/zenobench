#!/usr/bin/env python3
"""Dry run of the selection rule on the pool: counts only, never a list of instances.

    python3 construction/pool/dryrun.py ROOT GRID OUT.md [--option a|b ...]
        [--draw-controls WORKDIR --zeno ZENO --check ZENO_CHECK --greedy GREEDY --spec SPEC]
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import subprocess
import sys
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from fractions import Fraction
from pathlib import Path

MEMWRAP = Path(__file__).resolve().parent / "memwrap.py"


def capped(cmd: list[str], limits: dict) -> dict:
    """Arguments to run zeno or the Lean checker under memwrap.py with limits.memory_gib, as the pool ran."""
    return {"args": [sys.executable, "-I", str(MEMWRAP), str(Path(cmd[0]).resolve()), *cmd[1:]],
            "env": dict(os.environ, MEMWRAP_GIB=str(limits["memory_gib"]))}


VECTOR = [  # (column, log10): the established descriptors of the maximin distance
    ("n", True), ("t", True), ("p", True), ("s", True), ("levels", True), ("cities", True), ("k", True),
    ("d_unsupported_share", False), ("d_hull_convexity_index", False), ("d_convexity_index", False),
    ("d_knee_strength", False), ("d_largest_gap", False), ("d_kendall_tau_b", False), ("dominated_share", False)]
SYMMETRIC = ("symmetric-line", "symmetric-clusters")


def read_tsv(path: Path) -> list[dict[str, str]]:
    lines = path.read_text(encoding="utf-8").splitlines()
    header = lines[0].split("\t")
    return [dict(zip(header, line.split("\t"))) for line in lines[1:] if line]


def fmt(x: float | None) -> str:
    return "—" if x is None else f"{x:.3f}"


def band(grid: dict, s: int) -> str:
    return next(name for name, hi in grid["bands"] if hi is None or s <= hi)


def traps_of(family: str) -> tuple[str, ...]:
    return ("handover", "relaxation", "greedy") if family in SYMMETRIC else ("handover", "waiting")


def status(r: dict[str, str], trap: str) -> str:
    """yes, no or unknown: whether the instance has the trap, as established."""
    if trap == "relaxation":
        return "yes" if int(r["parity_gaps"] or 0) > 0 else "no"
    if trap == "greedy":
        if r["greedy_status"] != "ok":
            return "unknown"
        return "yes" if int(r["greedy_missed"] or 0) > 0 else "no"
    if trap == "handover":
        return {"yes": "yes", "no": "no"}.get(r.get("needs_handover", ""), "unknown")
    if int(r["waiting_gaps"] or 0) > 0:
        return "yes"
    return "unknown" if int(r["waiting_unknown"] or 0) > 0 else "no"


def isolated(r: dict[str, str], trap: str) -> bool:
    return status(r, trap) == "yes" and all(status(r, t) == "no" for t in traps_of(r["regime"]) if t != trap)


def clean(r: dict[str, str]) -> bool:
    return all(status(r, t) == "no" for t in traps_of(r["regime"]))


def matched(trap_inst: dict[str, str], c: dict[str, str], trap: str) -> bool:
    return status(c, trap) == "no" and all(status(c, t) == status(trap_inst, t)
                                           for t in traps_of(c["regime"]) if t != trap)


def vectors(rows: list[dict], families: list[str]) -> dict[str, list[float]]:
    raw: dict[str, list[float]] = {}
    for r in rows:
        r["dominated_share"] = str(Fraction(int(r["d_dominated_cities"] or 0), int(r["n"])))
        v = []
        for col, log in VECTOR:
            x = r.get(col, "")
            val = float(Fraction(x)) if x not in ("", None) else 0.0
            v.append(math.log10(val) if log and val > 0 else val)
        raw[r["id"]] = v
    out: dict[str, list[float]] = {}
    for fam in families:
        ids = [r["id"] for r in rows if r["regime"] == fam]
        if not ids:
            continue
        lo = [min(raw[i][j] for i in ids) for j in range(len(VECTOR))]
        hi = [max(raw[i][j] for i in ids) for j in range(len(VECTOR))]
        for i in ids:
            out[i] = [(raw[i][j] - lo[j]) / (hi[j] - lo[j]) if hi[j] > lo[j] else 0.0 for j in range(len(VECTOR))]
    return out


def dist(a: list[float], b: list[float]) -> float:
    return math.sqrt(sum((x - y) ** 2 for x, y in zip(a, b)))


def eq8(vs: list[list[float]]) -> float | None:
    """STEP's diversity: the mean over the instances of the distance to the nearest other one."""
    if len(vs) < 2:
        return None
    return sum(min(dist(v, w) for j, w in enumerate(vs) if j != i) for i, v in enumerate(vs)) / len(vs)


def control_seed(gid: str, salt: str = "") -> int:
    """sha256("control/" + gid); the hidden selection mixes in its secret control_salt so its draws never
    repeat the suite's."""
    key = f"control/{salt}/{gid}" if salt else f"control/{gid}"
    return int.from_bytes(hashlib.sha256(key.encode()).digest()[:8], "big")


def evaluate(d: Path, c: dict[str, str], family: str, args, limits) -> dict | None:
    data = d / c["path"]
    base = ["-n", c["n"], "-t", c["t"], "-p", c["p"], "-d", str(data), "--threads", str(limits["threads"])]
    sj = d / f"{c['id']}.stats.json"
    try:
        if not sj.exists():
            subprocess.run(**capped([args.zeno, *base, "--refine-seconds", str(limits["refine_seconds"]), "--stats-json",
                                     str(sj)], limits), capture_output=True, timeout=limits["timeout_s"], check=True)
        nh = subprocess.run(**capped([args.zeno, *base, "--no-handover"], limits), capture_output=True, text=True,
                            timeout=limits["timeout_s"], check=True).stdout
    except (subprocess.TimeoutExpired, subprocess.CalledProcessError):
        return None
    j = json.loads(sj.read_text())
    if not j["certified"]:
        return None
    front = {(int(p["cost"]), int(p["makespan"])) for p in j["front"]}
    nh_points = {tuple(map(int, line.split())) for line in nh.splitlines() if line.strip()}
    ev = {"k": len(front), "handover": "yes" if front - nh_points else "no",
          "front_sha256": hashlib.sha256("".join(f"{a} {b}\n" for a, b in sorted(front)).encode()).hexdigest()}
    if family in SYMMETRIC:
        ev["relaxation"] = "yes" if j["relaxation_below_front"]["gaps"] > 0 else "no"
        ev["greedy"] = "unknown"
        n, t, p = int(c["n"]), int(c["t"]), int(c["p"])
        if math.comb(n + t - 1, t) * math.comb(n + t - p - 1, t - p) <= 10**8:
            rows = [[int(x) for x in line.split()] for line in data.read_text().splitlines()
                    if line.strip() and line.strip() != "central"][:2]
            try:
                g = subprocess.run([args.greedy, ",".join(map(str, rows[0])), ",".join(map(str, rows[1])), c["t"],
                                    c["p"]], capture_output=True, text=True, timeout=60, check=True).stdout
                gp = {tuple(map(int, line.split())) for line in g.splitlines() if line.strip()}
                ev["greedy"] = "yes" if front - gp else "no"
            except subprocess.TimeoutExpired:
                pass
    else:
        gaps = j["gaps"]
        if any(g["kind"] == "search" and g["certified"] and g["balanced_below_front"] is True for g in gaps):
            ev["waiting"] = "yes"
        elif any(g["kind"] == "search" and g["balanced_below_front"] is None for g in gaps):
            ev["waiting"] = "unknown"
        else:
            ev["waiting"] = "no"
    return ev


def certify(d: Path, c: dict[str, str], args, limits) -> bool:
    cert = d / f"{c['id']}.cert"
    base = ["-n", c["n"], "-t", c["t"], "-p", c["p"], "-d", str(d / c["path"]), "--threads", str(limits["threads"]),
            "--refine-seconds", str(limits["refine_seconds"])]
    try:
        subprocess.run(**capped([args.zeno, *base, "--certificate", str(cert)], limits), capture_output=True,
                       timeout=limits["timeout_s"], check=True)
        a = subprocess.run(**capped([args.zeno, "check", str(cert)], limits), capture_output=True, timeout=limits["timeout_s"])
        b = subprocess.run(**capped([args.check, str(cert)], limits), capture_output=True, timeout=limits["timeout_s"])
    except (subprocess.TimeoutExpired, subprocess.CalledProcessError):
        return False
    return a.returncode == 0 and b.returncode == 0


def draw_controls(pairs: list[dict], spec: dict, args: argparse.Namespace, grid: dict) -> dict[str, dict]:
    work = Path(args.draw_controls)
    work.mkdir(parents=True, exist_ok=True)
    pool_py = Path(args.zeno).resolve().parents[3] / "tools" / "pool.py"
    limits, cd = spec["limits"], grid["control_draws"]

    def one_pair(pr: dict) -> tuple[str, dict]:
        res = {"trap_instances": 0, "tried": 0, "clean": None, "matched": None, "certified": None}
        for r in pr["candidates"][:args.max_trap_instances or cd["max_trap_instances"]]:
            res["trap_instances"] += 1
            body = {k: v for k, v in spec["strata"][r["stratum"]].items() if k not in ("regime", "purpose")}
            family = spec["strata"][r["stratum"]]["regime"]
            tol = max(1, math.ceil(int(r["k"]) / 10))
            done = 0
            for prefix in cd["prefixes"]:
                body.update(n=[int(r["n"])] * 2, t=[int(r["t"])] * 2, p=[int(r["p"])] * 2,
                            associations=[r["association"]], draws=prefix, seed=control_seed(r["id"]))
                label = f"{pr['label']}-{res['trap_instances']}-{prefix}"
                d = work / label
                if not (d / "index.tsv").exists():
                    (work / f"{label}.json").write_text(json.dumps({"regimes": {family: body}}))
                    subprocess.run([sys.executable, str(pool_py), "draw", "--spec", str(work / f"{label}.json"),
                                    "--out", str(d), "--zeno", args.zeno], check=True, capture_output=True)
                for c in read_tsv(d / "index.tsv")[done:]:
                    done += 1
                    res["tried"] += 1
                    ev = evaluate(d, c, family, args, limits)
                    if ev is None or abs(ev["k"] - int(r["k"])) > tol:
                        continue
                    stat = {t: ev[t] for t in traps_of(family)}
                    if stat[pr["trap"]] == "no" and all(stat[t] == status(r, t) for t in stat if t != pr["trap"]) \
                            and res["matched"] is None:
                        res["matched"] = (res["trap_instances"], done)
                    if all(v == "no" for v in stat.values()) and res["clean"] is None:
                        res["clean"] = (res["trap_instances"], done)
                        res["certified"] = certify(d, c, args, limits)
                    if res["clean"] is not None and res["matched"] is not None:
                        return pr["label"], res
        return pr["label"], res

    todo = [p for p in pairs if p["candidates"]]
    with ThreadPoolExecutor(max(1, len(todo))) as ex:
        out = dict(ex.map(one_pair, todo))
    (work / "results.json").write_text(json.dumps(out, indent=1) + "\n")
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("root", type=Path)
    ap.add_argument("grid", type=Path)
    ap.add_argument("out", type=Path)
    ap.add_argument("--draw-controls")
    ap.add_argument("--zeno")
    ap.add_argument("--check")
    ap.add_argument("--greedy")
    ap.add_argument("--spec", type=Path)
    ap.add_argument("--max-trap-instances", type=int, help="override GRID.control_draws.max_trap_instances "
                    "(to bound a dry run's time; the rule's value stays in GRID)")
    args = ap.parse_args()
    root, grid = args.root, json.loads(args.grid.read_text(encoding="utf-8"))
    index = {r["id"]: r for r in read_tsv(root / "index.tsv")}
    desc = {r["id"]: r for r in read_tsv(root / "descriptors.tsv")}
    extra = {r["id"]: r for r in read_tsv(root / "extra.tsv")}
    rows = []
    for gid, r in index.items():
        m = {**r, **{f"d_{k}": v for k, v in desc.get(gid, {}).items()}, **extra.get(gid, {})}
        m["s"] = 2 * int(r["t"]) - int(r["p"])
        m["band"] = band(grid, m["s"])
        rows.append(m)
    rows.sort(key=lambda r: int(r["seed"]))
    fams = grid["families"]
    cert = [r for r in rows if r.get("certified") == "yes" and r["regime"] in fams]
    core = [r for r in cert if r.get("purpose") == "core"]
    vec = vectors(core, fams)

    def select(option: str, rule: str):
        table = grid["shape_options"][option]
        cells: dict[tuple, list[dict]] = defaultdict(list)
        for r in core:
            cells[(r["regime"], r["band"], table[r["d_shape_class"]])].append(r)
        seen: set = set()
        taken, per_cell, dups = [], {}, 0
        for cell, members in sorted(cells.items()):
            chosen: list[dict] = []
            pool = list(members)
            while pool and len(chosen) < grid["per_cell"]:
                if rule == "seed" or not chosen:
                    r = pool.pop(0)
                else:
                    best = max(range(len(pool)), key=lambda i: (min(dist(vec[pool[i]["id"]], vec[c["id"]])
                                                                    for c in chosen), -i))
                    r = pool.pop(best)
                keys = (("cities", r["regime"], r["t"], r["p"], r["cities_sha256"]),
                        ("front", r["regime"], r["t"], r["p"], r["front_sha256"]))
                if any(k in seen for k in keys):
                    dups += 1
                    continue
                seen.update(keys)
                chosen.append(r)
            taken += chosen
            per_cell[cell] = (len(chosen), len(members), sum(c.get("d_gapped") == "yes" for c in chosen))
        return taken, per_cell, dups

    clean_tp = {(r["regime"], r["t"], r["p"]) for r in cert if clean(r)}
    pairs = []
    for trap, fam in grid["pairs"]:
        mine = [r for r in cert if r["regime"] == fam]
        pr = {"trap": trap, "family": fam, "label": f"{trap}-{fam}", "band": None, "candidates": []}
        for b in grid["band_preference"]:
            inb = [r for r in mine if r["band"] == b and status(r, trap) != "unknown"]
            hits = [r for r in inb if status(r, trap) == "yes"]
            if hits:
                iso = [r for r in hits if isolated(r, trap)]
                order = iso + [r for r in hits if not isolated(r, trap)]
                tryable = [r for r in order if (r["regime"], r["t"], r["p"]) in clean_tp]
                first = (tryable or order)[0]
                same = [c for c in cert if c["id"] != first["id"] and (c["regime"], c["n"], c["t"], c["p"], c["association"],
                        c["stratum"].split(".")[2:]) == (first["regime"], first["n"], first["t"], first["p"],
                                                         first["association"], first["stratum"].split(".")[2:])
                        and abs(int(c["k"]) - int(first["k"])) <= max(1, math.ceil(int(first["k"]) / 10))]
                pr.update(band=b, known=len(inb), hits=len(hits), isolated=len(iso), tryable=len(tryable),
                          candidates=tryable, first_isolated=isolated(first, trap),
                          pool_clean=sum(clean(c) for c in same), pool_matched=sum(matched(first, c, trap) for c in same),
                          from_trap_stratum=sum(r.get("purpose") == "trap" for r in hits))
                break
        pairs.append(pr)
    drawn = {}
    if args.draw_controls:
        drawn = draw_controls(pairs, json.loads(args.spec.read_text(encoding="utf-8")), args, grid)

    open_part = Counter()
    for r in rows:
        if r["regime"] == grid["open_family"] and r.get("verdict") == "bracket" and open_part[r["band"]] < grid["open_per_band"]:
            open_part[r["band"]] += 1
    n_open = sum(open_part.values())
    n_pairs = sum(1 for p in pairs if p["band"] is not None)

    md = ["# Dry run of the selection rule (counts only)", "",
          f"Grid: `{args.grid.name}`. Cells: family x band on s = 2t - p ("
          + ", ".join(f"{n} <= {h}" if h else f"{n} above" for n, h in grid["bands"])
          + f") x front shape class. {grid['per_cell']} per cell, by maximin. Core: certified instances of the "
          "core strata of " + ", ".join(fams) + ".", ""]
    results = {}
    for option in grid["shape_options"]:
        taken, per_cell, dups = select(option, "maximin")
        taken_seed, _, _ = select(option, "seed")
        div = {(rule, f): eq8([vec[r["id"]] for r in chosen if r["regime"] == f])
               for rule, chosen in (("seed", taken_seed), ("maximin", taken)) for f in fams}
        results[option] = (taken, per_cell, dups, div)
        short = sum(1 for v in per_cell.values() if v[0] < grid["per_cell"])
        md += [f"## Option {option}: {grid['shape_options_note'][option]}", "",
               "| part | instances |", "|---|---|",
               f"| core ({len(per_cell)} non-empty cells, {short} with fewer than {grid['per_cell']} candidates) | {len(taken)} |",
               f"| trap/control pairs ({n_pairs}) | {2 * n_pairs} |", f"| open ({grid['open_family']} brackets) | {n_open} |",
               f"| **total** | **{len(taken) + 2 * n_pairs + n_open}** |", "",
               f"Near-duplicates skipped: {dups}.", "",
               "| family | band | shape | taken | candidates | taken gapped |", "|---|---|---|---|---|---|"]
        for (fam, b, shp), (got, cand, gap) in sorted(per_cell.items()):
            md.append(f"| {fam} | {b} | {shp} | {got} | {cand} | {gap} |")
        md += ["", "Diversity, STEP's Eq. (8) of the core per family (mean distance from each pick to its nearest "
               "other pick, on the normalised VECTOR):", "", "| family | seed order | maximin |", "|---|---|---|",
               *[f"| {f} | {fmt(div[('seed', f)])} | {fmt(div[('maximin', f)])} |" for f in fams], ""]
    md += ["## Trap/control pairs (the same under both options)", "",
           "Band: the first of " + ", ".join(grid["band_preference"]) + " where the trap occurs. Rate: instances with "
           "the trap / certified instances of the band where it is established. Isolated: with no other trap of the "
           "family. Tryable: trap instances whose (family, t, p) has a clean certified instance in the pool. Pool "
           "controls for the first tryable trap instance: same family, n, t, p, association and scales, front size "
           "within max(1, ceil(k/10)); clean = every trap absent; matched = the pair's trap absent, the others as in "
           "the trap instance.", "",
           "| trap | family | band | rate | from the trap stratum | isolated | tryable | first isolated | pool controls clean / matched |"
           + (" trap instances tried | draws | clean control (trap instance, draw) | matched (trap instance, draw) | clean certified |"
              if drawn else ""),
           "|---|---|---|---|---|---|---|---|---|" + ("---|---|---|---|---|" if drawn else "")]
    for p in pairs:
        if p["band"] is None:
            md.append(f"| {p['trap']} | {p['family']} | — | 0 | — | — | — | — | — |" + (" — | — | — | — | — |" if drawn else ""))
            continue
        line = (f"| {p['trap']} | {p['family']} | {p['band']} | {p['hits']} / {p['known']} ({p['hits'] / p['known']:.2%}) | "
                f"{p['from_trap_stratum']} | {p['isolated']} | {p['tryable']} | {'yes' if p['first_isolated'] else 'no'} | "
                f"{p['pool_clean']} / {p['pool_matched']} |")
        if drawn:
            dres = drawn.get(p["label"], {})
            pos = lambda x: "none" if x is None else f"{x[0]}, {x[1]}"  # noqa: E731
            line += (f" {dres.get('trap_instances', 0)} | {dres.get('tried', 0)} | {pos(dres.get('clean'))} | "
                     f"{pos(dres.get('matched'))} | {'yes' if dres.get('certified') else 'no'} |")
        md.append(line)
    md += ["", f"Open part: {', '.join(f'{b} {v}' for b, v in sorted(open_part.items())) or 'none'}."]
    args.out.write_text("\n".join(md) + "\n", encoding="utf-8")
    print("\n".join(md[:4]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
