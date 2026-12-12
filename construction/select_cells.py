#!/usr/bin/env python3
"""Select the grid cells of asymmetric-between-hubs with the core rule.

    python3 construction/select_cells.py RECORDS GRID OUT [--exclude ROOT...] [--verify]

Writes OUT/frozen.tsv and OUT/selection.md; with --verify the run must reproduce OUT/frozen.tsv. Prints counts only.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import select_suite as ss  # noqa: E402

FAMILY = "asymmetric-between-hubs"


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("records", type=Path)
    ap.add_argument("grid", type=Path)
    ap.add_argument("out", type=Path)
    ap.add_argument("--exclude", type=Path, nargs="+", default=[])
    ap.add_argument("--verify", action="store_true")
    a = ap.parse_args()
    grid = json.loads(a.grid.read_text(encoding="utf-8"))
    keys = ss.exclusion(a.exclude)
    loaded = [r for r in ss.load(a.records, grid) if r["regime"] == FAMILY and r["s"] <= grid["ceiling"]]
    rows = [r for r in loaded if not (keys and ss.excluded(keys, r["regime"], r["n"], r["t"], r["p"], r["sha256"],
                                                           r.get("cities_sha256", ""), r.get("front_sha256", "")))]
    cert = [r for r in rows if r.get("certified") == "yes"]
    vec = ss.vectors(cert, [FAMILY])
    picks, per_cell, dups = ss.core_picks(cert, vec, grid)
    out = [ss.row("core", r, shape, rank) for r, shape, rank in picks]
    tsv = "\t".join(ss.COLUMNS) + "\n" + "".join("\t".join(r[c] for c in ss.COLUMNS) + "\n" for r in out)
    if a.verify:
        same = (a.out / "frozen.tsv").read_text(encoding="utf-8") == tsv
        print(f"select_cells: {'reproduced' if same else 'DIFFERS from'} frozen.tsv ({len(out)} rows)")
        return 0 if same else 1

    a.out.mkdir(parents=True, exist_ok=True)
    (a.out / "frozen.tsv").write_text(tsv, encoding="utf-8")
    table = grid["shape_options"][grid["shape_option"]]
    shapes = list(dict.fromkeys(table.values()))
    bands = [b for b, _ in grid["bands"]]
    eligible = Counter(r["band"] for r in loaded)
    certified = Counter(r["band"] for r in cert)
    inputs = [a.records / "index.tsv", a.records / "descriptors.tsv", a.records / "extra.tsv", a.grid,
              Path(__file__).resolve(), HERE / "select_suite.py", HERE / "pool" / "dryrun.py"]
    inputs += [root / name for root in a.exclude for name in ("index.tsv", "extra.tsv") if (root / name).exists()]
    md = ["# Selection of asymmetric-between-hubs by the grid's cells (6 Dec 2026)", "",
          f"The core rule (design.md section 7, rules 1-4) on the family described whole by solver solver@suite-checkers. Bands on "
          f"s = 2t - p, ceiling s <= {grid['ceiling']}, shape option {grid['shape_option']}, {grid['per_cell']} per "
          f"cell by maximin. Near-duplicates skipped: {dups}.", "",
          *([f"Excluded as equal or near-duplicate to an instance of the {len(a.exclude)} --exclude sets: "
             f"{len(loaded) - len(rows)} candidates.", ""] if a.exclude else []),
          "Eligible only when certified; the share of the family's pool instances (s <= ceiling) that solver@suite-checkers "
          "certifies:", "", "| band | certified | pool |", "|---|---|---|",
          *[f"| {b} | {certified[b]} | {eligible[b]} |" for b in bands], "",
          "Taken / candidates per cell:", "", "| band | " + " | ".join(shapes) + " |",
          "|---|" + "---|" * len(shapes),
          *["| " + b + " | " + " | ".join(
              "{}/{}".format(*per_cell.get((FAMILY, b, s), (0, 0))) for s in shapes) + " |" for b in bands], "",
          f"**{len(out)} instances** in {sum(1 for v in per_cell.values() if v[0])} cells.", "",
          "## Inputs", "", "| file | sha256 |", "|---|---|",
          *[f"| {p.name} | `{ss.sha256_file(p)}` |" for p in inputs],
          f"| **frozen.tsv** | `{hashlib.sha256(tsv.encode()).hexdigest()}` |", ""]
    (a.out / "selection.md").write_text("\n".join(md), encoding="utf-8")
    print(f"select_cells: {len(out)} instances in {sum(1 for v in per_cell.values() if v[0])} cells; "
          f"{dups} near-duplicates skipped")
    return 0


if __name__ == "__main__":
    sys.exit(main())
