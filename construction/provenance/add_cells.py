#!/usr/bin/env python3
"""Put the cells of asymmetric-between-hubs into a built suite, in place of its between-hubs part.

    add_cells.py SUITE BUILT FROZEN

Every check runs before the first file changes. Prints counts only.
"""

from __future__ import annotations

import argparse
import json
import shutil
import sys
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import remove_pairs as rp  # noqa: E402

PARTS = ("between-hubs", "open")  # the public suite's part after its second pass; the hidden set's


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("suite", type=Path)
    ap.add_argument("built", type=Path)
    ap.add_argument("frozen", type=Path)
    a = ap.parse_args()
    suite, built = a.suite.resolve(), a.built.resolve()
    picks = [r["id"] for r in rp.read_tsv(a.frozen)[1]]
    cols, index = rp.read_tsv(suite / "index.tsv")
    bcols, bindex = rp.read_tsv(built / "index.tsv")
    certified = {r["id"] for r in rp.read_tsv(suite / "extra.tsv")[1] if r["certified"] == "yes"}
    old_part = [r for r in index if r["part"] in PARTS]
    kept = [r["id"] for r in old_part if r["id"] in picks and r["id"] in certified]
    gone = [r for r in old_part if r["id"] not in kept]  # an open instance the cells chose comes back from BUILT
    new = [i for i in picks if i not in kept]
    gone_ids = {r["id"] for r in gone}

    bx = {r["id"]: r for r in rp.read_tsv(built / "extra.tsv")[1]}
    bd = {r["id"]: r for r in rp.read_tsv(built / "descriptors.tsv")[1]}
    problems = []
    if [r["id"] for r in bindex] != picks:
        problems.append("BUILT's index.tsv is not FROZEN's list")
    if bcols != cols:
        problems.append("BUILT's index.tsv has other columns")
    if json.loads((built / "limits.json").read_text()) != json.loads((suite / "limits.json").read_text()):
        problems.append("BUILT's limits are not SUITE's")
    for i in picks:
        if bx.get(i, {}).get("certified") != "yes" or (bd[i]["cpp_check"], bd[i]["lean_check"]) != ("accepted",) * 2:
            problems.append("an instance of BUILT is not certified by both checkers")
            break
    if any(r["part"] not in ("core", *PARTS) for r in index):
        problems.append("SUITE has a part other than core, between-hubs and open")
    if {i for i in picks if i not in kept} & ({r["id"] for r in index} - gone_ids):
        problems.append("a pick is in SUITE outside its between-hubs or open part")
    nh = json.loads((suite / "nh-check.json").read_text(encoding="utf-8"))
    nh_rows = rp.read_tsv(suite / "nh.tsv")[1]
    full = Counter(r["nh_status"] for r in nh_rows), Counter(r["nh_lean"] for r in nh_rows if r["nh_lean"])
    if (len(nh_rows), dict(full[0]), sum(full[1].values()), dict(full[1])) != (
            nh["instances"], nh["status"], nh["lean_sample"], nh["lean"]):
        problems.append("SUITE's nh.tsv does not give nh-check.json's counts")
    for name in rp.ROWS:
        if rp.read_tsv(built / name)[0] != rp.read_tsv(suite / name)[0]:
            problems.append(f"BUILT's {name} has other columns")
    if problems:
        sys.exit("add_cells: " + "; ".join(problems) + "; nothing changed")

    for r in gone:  # every file of the instance
        for col in ("path", "coords"):
            if r.get(col):
                (suite / r[col]).unlink()
        for d in rp.PER_INSTANCE:
            for p in (suite / d).glob(f"{r['id']}.*") if (suite / d).is_dir() else []:
                p.unlink()
    brow = {r["id"]: r for r in bindex}
    for i in new:
        r = brow[i]
        for col in ("path", "coords"):
            if r.get(col):
                (suite / r[col]).parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(built / r[col], suite / r[col])
        for d in rp.PER_INSTANCE:
            for p in (built / d).glob(f"{i}.*") if (built / d).is_dir() else []:
                (suite / d).mkdir(exist_ok=True)
                shutil.copy2(p, suite / d / p.name)
    for d in sorted((suite / "instances").iterdir()):
        if d.is_dir() and not any(d.iterdir()):
            d.rmdir()
    for name in rp.ROWS:
        c, rows = rp.read_tsv(suite / name)
        rows = [r for r in rows if r["id"] not in gone_ids]
        for r in rows:
            if r.get("part") in PARTS:
                r["part"] = "core"
        rows += [r for r in rp.read_tsv(built / name)[1] if r["id"] in new]
        rp.write_tsv(suite / name, c, rows)

    left = rp.read_tsv(suite / "nh.tsv")[1]
    lean = Counter(r["nh_lean"] for r in left if r["nh_lean"])
    nh |= {"instances": len(left), "status": dict(Counter(r["nh_status"] for r in left)),
           "lean_sample": sum(lean.values()), "lean": dict(lean)}
    (suite / "nh-check.json").write_text(json.dumps(nh, indent=1) + "\n", encoding="utf-8")
    total = len(rp.read_tsv(suite / "index.tsv")[1])
    rec = json.loads((suite / "records.json").read_text(encoding="utf-8"))
    rec["instances"] = total
    rec["between_hubs_cells"] = json.loads((built / "records.json").read_text(encoding="utf-8"))
    (suite / "records.json").write_text(json.dumps(rec, indent=1) + "\n", encoding="utf-8")
    b = json.loads((suite / "build.json").read_text(encoding="utf-8"))
    bb = json.loads((built / "build.json").read_text(encoding="utf-8"))
    b["between_hubs_cells"] = {
        "comment": "asymmetric-between-hubs selected by the grid's cells like the core (decision, 6 Dec 2026), in place "
                   "of the between-hubs (or open) part; built by build.py with the second pass's solver "
                   "(pool/second-pass.json) from its records (pool/between-hubs-2nd); kept: the certified "
                   "instances of that part the cells chose, with their files; removed: the others (an open one the "
                   "cells chose is in both removed and added: BUILT's files replace its bracket)",
        "frozen_sha256": build_sha(a.frozen), "binaries_sha256": bb["binaries_sha256"],
        "tools_sha256": bb["tools_sha256"] | {"add_cells.py": build_sha(Path(__file__)),
                                              "select_cells.py": build_sha(HERE / "select_cells.py")},
        "machine": bb["machine"], "built": bb["date"],
        "date": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "added": sorted(new), "kept": sorted(kept), "removed": sorted(gone_ids)}
    (suite / "build.json").write_text(json.dumps(b, indent=1) + "\n", encoding="utf-8")
    files = rp.build.listed_files(suite)
    leaks = [p for p in files if any(f.search(p.read_bytes().decode("utf-8", "replace")) for f in rp.build.FORBIDDEN)]
    if leaks:
        sys.exit(f"add_cells: {len(leaks)} files would identify the authors")
    (suite / "MANIFEST.sha256").write_text("".join(f"{rp.build.sha256_file(p)}  {p.relative_to(suite)}\n"
                                                   for p in files), encoding="utf-8")
    print(f"add_cells: {len(picks)} cell instances: {len(new)} added, {len(kept)} already in the suite; "
          f"{len(gone)} between-hubs instances removed; {total} in all; manifest {len(files)} files")
    return 0


def build_sha(p: Path) -> str:
    return rp.build.sha256_file(p)


if __name__ == "__main__":
    sys.exit(main())
