#!/usr/bin/env python3
"""Remove the trap pairs from a built suite.

    remove_pairs.py SUITE

Every count is checked before any file is removed. Prints counts only.
"""

from __future__ import annotations

import argparse
import csv
import importlib.util
import json
import sys
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

HERE = Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("suite_build", HERE / "build.py")
assert _spec and _spec.loader
build = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(build)

PER_INSTANCE = ("describe", "statsjson", "certificates", "plans", "pddl", "nh", "extra", "splits")
ROWS = ("index.tsv", "descriptors.tsv", "extra.tsv", "nh.tsv")
GONE = ("trap", "control")


def read_tsv(path: Path) -> tuple[list[str], list[dict[str, str]]]:
    with path.open(encoding="utf-8", newline="") as f:
        r = csv.DictReader(f, delimiter="\t")
        return list(r.fieldnames or []), list(r)


def write_tsv(path: Path, cols: list[str], rows: list[dict[str, str]]) -> None:
    path.write_text("\t".join(cols) + "\n" + "".join("\t".join(r[c] for c in cols) + "\n" for r in rows),
                    encoding="utf-8")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("suite", type=Path)
    a = ap.parse_args()
    suite = a.suite.resolve()
    cols, index = read_tsv(suite / "index.tsv")
    gone = [r for r in index if r["part"] in GONE]
    ids = {r["id"] for r in gone}
    if not ids:
        sys.exit("remove_pairs: no trap or control instance in SUITE/index.tsv")
    nh = json.loads((suite / "nh-check.json").read_text(encoding="utf-8"))
    nh_rows = read_tsv(suite / "nh.tsv")[1]
    full = Counter(r["nh_status"] for r in nh_rows), Counter(r["nh_lean"] for r in nh_rows if r["nh_lean"])
    if (len(nh_rows), dict(full[0]), sum(full[1].values()), dict(full[1])) != (
            nh["instances"], nh["status"], nh["lean_sample"], nh["lean"]):
        sys.exit("remove_pairs: nh.tsv does not give nh-check.json's counts; nothing changed")
    left = [r for r in nh_rows if r["id"] not in ids]  # nh-check.json counted again from the rows kept
    lean = Counter(r["nh_lean"] for r in left if r["nh_lean"])
    nh |= {"instances": len(left), "status": dict(Counter(r["nh_status"] for r in left)),
           "lean_sample": sum(lean.values()), "lean": dict(lean)}
    if nh["identity_sample"]:
        nh["identity_note"] = "identity_sample and identity: counted before the trap pairs' removal"
    for r in gone:  # every file of the instance
        for col in ("path", "coords"):
            if r.get(col):
                (suite / r[col]).unlink()
        for d in PER_INSTANCE:
            for p in (suite / d).glob(f"{r['id']}.*") if (suite / d).is_dir() else []:
                p.unlink()
    for d in sorted((suite / "instances").iterdir()):
        if d.is_dir() and not any(d.iterdir()):
            d.rmdir()
    kept = 0
    for name in ROWS:
        c, rows = read_tsv(suite / name)
        rows = [r for r in rows if r["id"] not in ids]
        for r in rows:
            if r.get("part") == "core+trap":
                r["part"], r["pair"] = "core", ""
                kept += 1
        write_tsv(suite / name, c, rows)
    (suite / "nh-check.json").write_text(json.dumps(nh, indent=1) + "\n", encoding="utf-8")
    rec = json.loads((suite / "records.json").read_text(encoding="utf-8"))
    rec["instances"] -= len(ids)
    (suite / "records.json").write_text(json.dumps(rec, indent=1) + "\n", encoding="utf-8")
    b = json.loads((suite / "build.json").read_text(encoding="utf-8"))
    b["removed"] = {"comment": "the trap pairs removed (decision, 6 Dec 2026: for simplicity), after the evaluation of "
                               "4-5 Dec and not based on its results; the core pick that was also a trap instance "
                               "stays as a core instance; selection/frozen.tsv keeps the 204 selected",
                    "date": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"), "count": len(ids),
                    "instances": sorted(ids)}
    b["tools_sha256"]["remove_pairs.py"] = build.sha256_file(Path(__file__))
    (suite / "build.json").write_text(json.dumps(b, indent=1) + "\n", encoding="utf-8")
    files = build.listed_files(suite)
    leaks = [p for p in files if any(f.search(p.read_bytes().decode("utf-8", "replace")) for f in build.FORBIDDEN)]
    if leaks:
        sys.exit(f"remove_pairs: {len(leaks)} files would identify the authors")
    (suite / "MANIFEST.sha256").write_text("".join(f"{build.sha256_file(p)}  {p.relative_to(suite)}\n"
                                                   for p in files), encoding="utf-8")
    print(f"remove_pairs: {len(ids)} instances removed ({sum(r['part'] == 'trap' for r in gone)} trap, "
          f"{sum(r['part'] == 'control' for r in gone)} control), {kept} core+trap kept as core; "
          f"{len(index) - len(ids)} left; manifest {len(files)} files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
