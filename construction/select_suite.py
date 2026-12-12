#!/usr/bin/env python3
"""Apply the selection rule and write the list to freeze.

    python3 construction/select_suite.py ROOT GRID OUT --spec SPEC --work WORK --zeno ZENO --check ZENO_CHECK --greedy GREEDY
        [--jobs N] [--verify] [--max-trap-instances K] [--exclude ROOT...]

OUT receives frozen.tsv, controls/LABEL/ and selection.md. With --verify the run must reproduce OUT/frozen.tsv
byte for byte, and nothing is written.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import shutil
import subprocess
import sys
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / "pool"))
from dryrun import (band, certify, clean, control_seed, dist, eq8, evaluate, isolated, read_tsv,  # noqa: E402
                    status, traps_of, vectors)
from extra import cities_sha256, parse_data  # noqa: E402

COLUMNS = ["part", "id", "family", "band", "shape", "rank", "pair", "n", "t", "p", "s", "k", "seed", "stratum",
           "path", "sha256", "source"]


def sha256_file(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def exclusion(roots: list[Path]) -> set[tuple[str, ...]]:
    """Content and near-duplicate keys of every instance of ROOTS; a ROOT without extra.tsv has no front key."""
    keys: set[tuple[str, ...]] = set()
    for root in roots:
        extra = {r["id"]: r for r in read_tsv(root / "extra.tsv")} if (root / "extra.tsv").exists() else {}
        for r in read_tsv(root / "index.tsv"):
            e = dict(extra.get(r["id"], {}))
            if not e.get("cities_sha256") and r.get("path"):
                e["cities_sha256"] = cities_sha256(*parse_data((root / r["path"]).read_text(encoding="utf-8")))
            keys.add(("content", r["regime"], r["n"], r["t"], r["p"], r["sha256"]))
            for kind in ("cities_sha256", "front_sha256"):
                if e.get(kind):
                    keys.add((kind, r["regime"], r["t"], r["p"], e[kind]))
    return keys


def excluded(keys: set[tuple[str, ...]], regime: str, n: str, t: str, p: str, sha256: str, cities: str,
             front: str) -> bool:
    return (("content", regime, n, t, p, sha256) in keys or ("cities_sha256", regime, t, p, cities) in keys
            or ("front_sha256", regime, t, p, front) in keys)


def load(root: Path, grid: dict) -> list[dict]:
    desc = {r["id"]: r for r in read_tsv(root / "descriptors.tsv")}
    extra = {r["id"]: r for r in read_tsv(root / "extra.tsv")}
    rows = []
    for r in read_tsv(root / "index.tsv"):
        m = {**r, **{f"d_{k}": v for k, v in desc.get(r["id"], {}).items()}, **extra.get(r["id"], {})}
        m["s"] = 2 * int(r["t"]) - int(r["p"])
        m["band"] = band(grid, m["s"])
        rows.append(m)
    rows.sort(key=lambda r: (int(r["seed"]), r["id"]))
    return rows


def core_picks(core: list[dict], vec: dict, grid: dict) -> tuple[list[tuple[dict, str, int]], dict, int]:
    """Per cell, the first candidate in seed order, then the farthest from those taken (maximin)."""
    table = grid["shape_options"][grid["shape_option"]]
    cells: dict[tuple, list[dict]] = defaultdict(list)
    for r in core:
        cells[(r["regime"], r["band"], table[r["d_shape_class"]])].append(r)
    seen: set = set()
    picks, per_cell, dups = [], {}, 0
    for cell, members in sorted(cells.items()):
        chosen: list[dict] = []
        pool = list(members)
        while pool and len(chosen) < grid["per_cell"]:
            if not chosen:
                r = pool.pop(0)
            else:
                best = max(range(len(pool)), key=lambda i: (min(dist(vec[pool[i]["id"]], vec[c["id"]]) for c in chosen), -i))
                r = pool.pop(best)
            keys = (("cities", r["regime"], r["t"], r["p"], r["cities_sha256"]),
                    ("front", r["regime"], r["t"], r["p"], r["front_sha256"]))
            if any(k in seen for k in keys):
                dups += 1
                continue
            seen.update(keys)
            chosen.append(r)
        picks += [(r, cell[2], i + 1) for i, r in enumerate(chosen)]
        per_cell[cell] = (len(chosen), len(members))
    return picks, per_cell, dups


def scales(r: dict) -> list[str]:
    return r["stratum"].split(".")[2:]


def tolerance(r: dict) -> int:
    return max(1, math.ceil(int(r["k"]) / 10))


def pool_control(cert: list[dict], r: dict) -> dict | None:
    key = (r["regime"], r["n"], r["t"], r["p"], r["association"], scales(r))
    for c in cert:
        if c["id"] != r["id"] and (c["regime"], c["n"], c["t"], c["p"], c["association"], scales(c)) == key \
                and abs(int(c["k"]) - int(r["k"])) <= tolerance(r) and clean(c):
            return c
    return None


def relaxed_control(cert: list[dict], r: dict, relaxed: dict) -> dict | None:
    """The first certified clean instance with the same values of relaxed["keys"] and, when
    relaxed["front_size_tolerance"], a front size within max(1, ceil(k / 10)) of r's."""
    def key(c: dict) -> tuple:
        return tuple(".".join(scales(c)) if k == "scales" else c[k] for k in relaxed["keys"])
    for c in cert:
        if c["id"] != r["id"] and key(c) == key(r) and clean(c) and \
                (not relaxed.get("front_size_tolerance") or abs(int(c["k"]) - int(r["k"])) <= tolerance(r)):
            return c
    return None


def draw_control(r: dict, label: str, spec: dict, grid: dict, args) -> tuple[dict | None, Path | None, int]:
    """The first draw of the trap instance's control search that matches, is clean and certifies."""
    work, cd, limits = Path(args.work), grid["control_draws"], spec["limits"]
    pool_py = Path(args.zeno).resolve().parents[3] / "tools" / "pool.py"
    body = {k: v for k, v in spec["strata"][r["stratum"]].items() if k not in ("regime", "purpose")}
    family = spec["strata"][r["stratum"]]["regime"]
    done = 0
    for prefix in cd["prefixes"]:
        body.update(n=[int(r["n"])] * 2, t=[int(r["t"])] * 2, p=[int(r["p"])] * 2, associations=[r["association"]],
                    draws=prefix, seed=control_seed(r["id"], str(spec.get("control_salt", ""))))
        d = work / f"{label}-{r['id']}-{prefix}"
        if not (d / "index.tsv").exists():
            (work / f"{d.name}.json").write_text(json.dumps({"regimes": {family: body}}))
            subprocess.run([sys.executable, str(pool_py), "draw", "--spec", str(work / f"{d.name}.json"), "--out", str(d),
                            "--zeno", args.zeno], check=True, capture_output=True)
        new = read_tsv(d / "index.tsv")[done:]
        with ThreadPoolExecutor(args.jobs) as ex:
            evs = list(ex.map(lambda c: evaluate(d, c, family, args, limits), new))
        for c, ev in zip(new, evs):
            done += 1
            if ev is None or abs(ev["k"] - int(r["k"])) > tolerance(r) or any(ev[t] != "no" for t in traps_of(family)):
                continue
            if args.excluded and excluded(args.excluded, family, c["n"], c["t"], c["p"], c["sha256"],
                                          cities_sha256(*parse_data((d / c["path"]).read_text(encoding="utf-8"))),
                                          ev["front_sha256"]):
                continue
            if certify(d, c, args, limits):
                c["k"] = str(ev["k"])
                return c, d, done
    return None, None, done


def pairs(cert: list[dict], spec: dict, grid: dict, args) -> list[dict]:
    clean_tp = {(r["regime"], r["t"], r["p"]) for r in cert if clean(r)}
    limit = args.max_trap_instances if args.max_trap_instances is not None else grid["control_draws"]["max_trap_instances"]
    relaxed = grid.get("relaxed_match", {"pairs": [], "keys": []})

    def one(trap_fam: list[str]) -> dict:
        trap, fam = trap_fam
        pr: dict = {"trap": trap, "family": fam, "label": f"{trap}-{fam}", "band": None}
        mine = [r for r in cert if r["regime"] == fam]
        for b in grid["band_preference"]:
            hits = [r for r in mine if r["band"] == b and status(r, trap) == "yes"]
            if hits:
                order = [r for r in hits if isolated(r, trap)] + [r for r in hits if not isolated(r, trap)]
                tryable = [r for r in order if (r["regime"], r["t"], r["p"]) in clean_tp]
                pr.update(band=b, hits=len(hits), tryable=len(tryable), tried=0, draws=0)
                for i, r in enumerate(tryable[:limit], 1):
                    pr["tried"] = i
                    c = pool_control(cert, r)
                    if c is not None:
                        pr.update(trap_row=r, control=c, route=f"pool, trap instance {i}")
                        return pr
                    c, d, n = draw_control(r, pr["label"], spec, grid, args)
                    pr["draws"] += n
                    if c is not None:
                        pr.update(trap_row=r, control=c, control_dir=d, route=f"draw {n} of trap instance {i}")
                        return pr
                if [trap, fam] in relaxed["pairs"]:
                    for i, r in enumerate(tryable, 1):
                        c = relaxed_control(cert, r, relaxed)
                        if c is not None:
                            diff = [f"{k} {r[k]} -> {c[k]}" for k in ("n", "association", "k") if r[k] != c[k]]
                            diff += [f"scales {'.'.join(scales(r))} -> {'.'.join(scales(c))}"] if scales(r) != scales(c) else []
                            pr.update(trap_row=r, control=c, route=f"relaxed match (decision 3), trap instance {i}"
                                      + (": " + ", ".join(diff) if diff else ""))
                            break
                return pr
        return pr

    with ThreadPoolExecutor(max(1, len(grid["pairs"]))) as ex:
        return list(ex.map(one, grid["pairs"]))


def row(part: str, r: dict, shape: str = "", rank: int | str = "", pair: str = "", path: str = "", source: str = "pool") -> dict:
    return {"part": part, "id": r["id"], "family": r["regime"], "band": r["band"], "shape": shape, "rank": str(rank),
            "pair": pair, "n": r["n"], "t": r["t"], "p": r["p"], "s": str(r["s"]), "k": r.get("k", ""),
            "seed": r["seed"], "stratum": r["stratum"], "path": path or r.get("path") or f"instances/{r['stratum']}/{r['id']}.dat",
            "sha256": r["sha256"], "source": source}


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("root", type=Path)
    ap.add_argument("grid", type=Path)
    ap.add_argument("out", type=Path)
    ap.add_argument("--spec", type=Path, required=True)
    ap.add_argument("--work", type=Path, required=True)
    ap.add_argument("--zeno", required=True)
    ap.add_argument("--check", required=True)
    ap.add_argument("--greedy", required=True)
    ap.add_argument("--jobs", type=int, default=6)
    ap.add_argument("--verify", action="store_true")
    ap.add_argument("--max-trap-instances", type=int)
    ap.add_argument("--exclude", type=Path, nargs="+", default=[])
    args = ap.parse_args()
    grid = json.loads(args.grid.read_text(encoding="utf-8"))
    for key in ("ceiling", "shape_option"):
        if key not in grid:
            sys.exit(f"select: {args.grid} has no `{key}`: the bands are not calibrated yet (design section 8)")
    spec = json.loads(args.spec.read_text(encoding="utf-8"))
    args.work.mkdir(parents=True, exist_ok=True)

    args.excluded = exclusion(args.exclude)
    loaded = load(args.root, grid)
    rows = [r for r in loaded if r["s"] <= grid["ceiling"] and not (args.excluded and excluded(
        args.excluded, r["regime"], r["n"], r["t"], r["p"], r["sha256"], r.get("cities_sha256", ""), r.get("front_sha256", "")))]
    n_excluded = sum(1 for r in loaded if r["s"] <= grid["ceiling"]) - len(rows)
    fams = grid["families"]
    cert = [r for r in rows if r.get("certified") == "yes" and r["regime"] in fams]
    core = [r for r in cert if r.get("purpose") == "core"]
    vec = vectors(core, fams)
    picks, per_cell, dups = core_picks(core, vec, grid)
    prs = pairs(cert, spec, grid, args)
    opened: dict[str, list[dict]] = defaultdict(list)
    for r in rows:
        if r["regime"] == grid["open_family"] and r.get("verdict") == "bracket" and len(opened[r["band"]]) < grid["open_per_band"]:
            opened[r["band"]].append(r)

    out = [row("core", r, shape, rank) for r, shape, rank in picks]
    copies = []
    for pr in prs:
        if "control" not in pr:
            continue
        out.append(row("trap", pr["trap_row"], pair=pr["label"]))
        c = pr["control"]
        if "control_dir" in pr:
            d = pr["control_dir"]
            c = {**c, "id": f"{pr['trap_row']['id']}.control", "regime": pr["family"], "band": pr["band"],
                 "stratum": pr["trap_row"]["stratum"], "s": 2 * int(c["t"]) - int(c["p"])}
            dest = f"controls/{pr['label']}/{Path(c['path']).name}"
            copies.append((d, c, pr["label"]))
            out.append(row("control", c, pair=pr["label"], path=dest, source=f"draw {d.name}.json, index {c['index']}"))
        else:
            out.append(row("control", c, pair=pr["label"]))
    for b in sorted(opened):
        out += [row("open", r, rank=i + 1) for i, r in enumerate(opened[b])]
    tsv = "\t".join(COLUMNS) + "\n" + "".join("\t".join(r[c] for c in COLUMNS) + "\n" for r in out)

    if args.verify:
        old = (args.out / "frozen.tsv").read_text(encoding="utf-8")
        same = old == tsv
        print(f"select: {'reproduced' if same else 'DIFFERS from'} {args.out / 'frozen.tsv'} ({len(out)} rows)")
        return 0 if same else 1

    args.out.mkdir(parents=True, exist_ok=True)
    (args.out / "frozen.tsv").write_text(tsv, encoding="utf-8")
    for d, c, label in copies:
        dest = args.out / "controls" / label
        dest.mkdir(parents=True, exist_ok=True)
        shutil.copy(d / c["path"], dest)
        if c.get("coords"):
            shutil.copy(d / c["coords"], dest)
        shutil.copy(d.parent / f"{d.name}.json", dest / "draw-spec.json")

    inputs = [args.root / "index.tsv", args.root / "descriptors.tsv", args.root / "extra.tsv", args.grid, args.spec,
              Path(__file__).resolve(), HERE / "pool" / "dryrun.py", Path(args.zeno).resolve().parents[3] / "tools" / "pool.py",
              Path(args.zeno), Path(args.check), Path(args.greedy)]
    inputs += [root / name for root in args.exclude for name in ("index.tsv", "extra.tsv")
               if (root / name).exists()]  # a pool drawn but not described has no extra.tsv
    parts = defaultdict(int)
    for r in out:
        parts[r["part"]] += 1
    distinct = len({r["id"] for r in out})
    md = ["# Selection (step 8)", ""]
    if args.max_trap_instances is not None:
        md += [f"**Not the rule's list:** control draws limited to {args.max_trap_instances} trap instances per pair "
               f"(the rule's limit is {grid['control_draws']['max_trap_instances']}).", ""]
    md += ["Bands on s = 2t - p: " + ", ".join(f"{n} <= {h}" if h else f"{n} above" for n, h in grid["bands"])
           + f"; ceiling s <= {grid['ceiling']}; shape option {grid['shape_option']}; {grid['per_cell']} per cell by maximin.", "",
           "| part | rows |", "|---|---|", *[f"| {p} | {n} |" for p, n in parts.items()],
           f"| **all** | **{len(out)}** ({distinct} distinct instances) |", "",
           *([f"Excluded as equal or near-duplicate to an instance of the {len(args.exclude)} --exclude sets: "
              f"{n_excluded} candidates.", ""] if args.exclude else []),
           f"Near-duplicates skipped: {dups}. Cells: {len(per_cell)}, "
           f"{sum(1 for v in per_cell.values() if v[0] < grid['per_cell'])} with fewer than {grid['per_cell']} candidates.", "",
           "| family | band | shape | taken | candidates |", "|---|---|---|---|---|",
           *[f"| {f} | {b} | {s} | {got} | {cand} |" for (f, b, s), (got, cand) in sorted(per_cell.items())], "",
           "Diversity, STEP's Eq. (8) of the core per family: "
           + ", ".join(f"{f} {eq8([vec[r['id']] for r, _, _ in picks if r['regime'] == f]) or 0:.3f}" for f in fams) + ".", "",
           "## Pairs", "", "| trap | family | band | trap instances with the trap | tryable | tried | draws | control |",
           "|---|---|---|---|---|---|---|---|"]
    for pr in prs:
        if pr["band"] is None:
            md.append(f"| {pr['trap']} | {pr['family']} | — | 0 | — | — | — | empty |")
        else:
            md.append(f"| {pr['trap']} | {pr['family']} | {pr['band']} | {pr['hits']} | {pr['tryable']} | {pr['tried']} | "
                      f"{pr['draws']} | {pr.get('route', 'none found')} |")
    md += ["", "## Inputs", "", "| file | sha256 |", "|---|---|",
           *[f"| {p.name} | `{sha256_file(p)}` |" for p in inputs],
           f"| **frozen.tsv** | `{hashlib.sha256(tsv.encode()).hexdigest()}` |", ""]
    (args.out / "selection.md").write_text("\n".join(md), encoding="utf-8")
    print(f"select: {len(out)} rows ({distinct} distinct instances) in {args.out / 'frozen.tsv'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
