#!/usr/bin/env python3
"""Describe the suite's open instances again with a later solver, and relabel those it certifies.

    relabel.py SUITE WORK --zeno ZENO --check ZENO_CHECK --front ZENO_FRONT --greedy GREEDY [--pin PIN] [--workers W]

SUITE is changed in place; WORK is a scratch folder kept so that a stopped run resumes.
"""

from __future__ import annotations

import argparse
import importlib.util
import json
import re
import shutil
import sys
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / "pool"))
_spec = importlib.util.spec_from_file_location("suite_build", HERE / "build.py")  # not PyPI's `build`
assert _spec and _spec.loader
build = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(build)
bp = build.bp  # pool/build_pool.py, as build.py imports it

PER_INSTANCE = (("describe", ".json"), ("statsjson", ".json"), ("certificates", ".cert"), ("plans", ".txt"),
                ("nh", ".front"), ("extra", ".json"))
ROWS = ("descriptors.tsv", "extra.tsv", "nh.tsv")
PART = "between-hubs"  # the open part's instances once all are certified
TITLE = "ZenoBench v1.0"


def check_pin(a: argparse.Namespace) -> dict[str, str]:
    pin = json.loads(a.pin.read_text(encoding="utf-8"))["solver"]
    got = {"zeno": build.sha256_file(Path(a.zeno)), "zeno-check": build.sha256_file(Path(a.check)),
           "zeno-front": build.sha256_file(Path(a.front)), "greedy": build.sha256_file(Path(a.greedy))}
    want = {"zeno": pin["zeno_sha256"], "zeno-check": pin["zeno_check_sha256"], "zeno-front": pin["zeno_front_sha256"]}
    for name, h in want.items():
        if got[name] != h:
            sys.exit(f"relabel: {name} has sha256 {got[name]}, not the pin's {h}")
    v10 = json.loads((a.suite / "build.json").read_text(encoding="utf-8"))["binaries_sha256"]["greedy"]
    if got["greedy"] != v10:
        sys.exit(f"relabel: greedy has sha256 {got['greedy']}, not the first build's {v10}")
    return got


def splits_wrapper(a: argparse.Namespace, work: Path) -> tuple[str, dict[str, str]]:
    """A zeno that adds `--splits FILE` when its data file is one of the pin's `splits` instances, each file checked
    against the pin's sha256; (its path, the files' sha256 by instance id)."""
    table = json.loads(a.pin.read_text(encoding="utf-8")).get("splits", {})
    cases, hashes, real = [], {}, Path(a.zeno).resolve()
    for iid, s in table.items():
        path = (HERE / s["path"]).resolve()
        if build.sha256_file(path) != s["sha256"]:
            sys.exit(f"relabel: {path} does not have the pin's sha256")
        cases.append(f'    */{iid}.dat) exec "{real}" "$@" --splits "{path}" ;;')
        hashes[iid] = s["sha256"]
    # build_pool.pool_py finds bench/tools/pool.py two levels above the binary: the wrapper sits in WORK/.splits as
    # build/release/zeno, next to a link to the real tree's bench/
    wrapper = work / ".splits" / "build" / "release" / "zeno"
    wrapper.parent.mkdir(parents=True, exist_ok=True)
    bench = work / ".splits" / "bench"
    if bench.is_symlink():
        bench.unlink()
    bench.symlink_to(bp.pool_py(a.zeno).parents[1])
    wrapper.write_text("#!/bin/sh\n# zeno with --splits FILE for the pin's splits instances (relabel.py);\n"
                       "# solve calls only (they start with an option): zeno pddl or check would refuse it\n"
                       f'case "$1" in -*) ;; *) exec "{real}" "$@" ;; esac\n'
                       'for arg in "$@"; do\n  case "$arg" in\n' + "\n".join(cases) + "\n  esac\ndone\n"
                       f'exec "{real}" "$@"\n', encoding="utf-8")
    wrapper.chmod(0o755)
    return str(wrapper), hashes


def prepare(suite: Path, work: Path) -> list[dict[str, str]]:
    rows = [r for r in bp.read_tsv(suite / "index.tsv") if "open" in r["part"]]
    work.mkdir(parents=True, exist_ok=True)
    for r in rows:
        for col, hcol in (("path", "sha256"), ("coords", "coords_sha256")):
            src, dst = suite / r[col], work / r[col]
            if build.sha256_file(src) != r[hcol]:
                sys.exit(f"relabel: {src} does not have the index's sha256")
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dst)
    if not (work / "index.tsv").exists():
        cols = list(bp.read_tsv(suite / "index.tsv")[0])
        (work / "index.tsv").write_text("\t".join(cols) + "\n" + "".join("\t".join(r[c] for c in cols) + "\n"
                                                                       for r in rows), encoding="utf-8")
    shutil.copy2(suite / "limits.json", work / "limits.json")
    return rows


def points(statsjson: Path) -> list[tuple[int, int]]:
    return sorted((p["cost"], p["makespan"]) for p in json.loads(statsjson.read_text(encoding="utf-8"))["front"])


def against_bracket(suite: Path, work: Path, iid: str) -> tuple[list[str], dict[str, Any]]:
    """One instance against the first build's bracket: (problems, its record for records.json)."""
    old = json.loads((suite / "statsjson" / f"{iid}.json").read_text(encoding="utf-8"))
    old_pts, new_pts = points(suite / "statsjson" / f"{iid}.json"), points(work / "statsjson" / f"{iid}.json")
    desc = {r["id"]: r for r in bp.read_tsv(work / "descriptors.tsv")}[iid]
    problems = [f"first-build point {p} neither matched nor beaten" for p in old_pts
                if not any(c <= p[0] and m <= p[1] for c, m in new_pts)]
    fastest, gaps = old["fastest"], old["gaps"]
    for c, m in new_pts:
        if m < fastest["lower_bound"]:
            problems.append(f"point ({c}, {m}) below the first build's lower bound {fastest['lower_bound']} "
                            "on the makespan")
        if (c, m) in old_pts:
            continue
        where = "uncertified fastest point" if m < fastest["makespan"] and not fastest["certified"] else None
        for g in gaps:
            lo, hi = g["makespan_interval"]
            if lo < m < hi or (m == lo and c < g["cost_to_beat"]):
                where = None if g["certified"] else f"uncertified gap [{lo}, {hi})"
        if where is None:
            problems.append(f"new point ({c}, {m}) where the first build certified the front")
    exact = desc["verdict"] == "exact"
    if exact and (desc["cpp_check"] != "accepted" or desc["lean_check"] != "accepted"):
        problems.append(f"certified, but the checkers say {desc['cpp_check']!r} and {desc['lean_check']!r}")
    if (work / "pddl" / f"{iid}.pddl").read_bytes() != (suite / "pddl" / f"{iid}.pddl").read_bytes():
        problems.append("its PDDL problem differs from the first build's")
    new = json.loads((work / "statsjson" / f"{iid}.json").read_text(encoding="utf-8"))
    record = {"first_build": "bracket", "second_pass": desc["verdict"], "points_first_build": len(old_pts),
              "points_second_pass": len(new_pts),
              "new_points": [[c, m] for c, m in new_pts if (c, m) not in old_pts],
              "open_gaps_first_build": sum(not g["certified"] for g in gaps) + (not fastest["certified"]),
              "open_gaps_second_pass": sum(not g["certified"] for g in new["gaps"]) + (not new["fastest"]["certified"])}
    return problems, record


def replace_rows(suite: Path, work: Path, name: str) -> None:
    """SUITE/NAME with WORK's rows in place of its own, in SUITE's order; a new id joins at its place by id when
    SUITE's file is sorted by id (extra.tsv, nh.tsv), at the end otherwise."""
    theirs, ours = bp.read_tsv(suite / name), {r["id"]: r for r in bp.read_tsv(work / name)}
    cols = list(theirs[0])
    if any(set(r) != set(cols) for r in ours.values()):
        sys.exit(f"relabel: {name} of WORK has other columns than SUITE's")
    order = [r["id"] for r in theirs]
    new = [i for i in ours if i not in set(order)]
    order = sorted(order + new) if order == sorted(order) else order + sorted(new)
    rows = {r["id"]: r for r in theirs} | ours
    out = [rows[i] for i in order]
    (suite / name).write_text("\t".join(cols) + "\n" + "".join("\t".join(r[c] for c in cols) + "\n" for r in out),
                              encoding="utf-8")


def merge(suite: Path, work: Path, ids: list[str], records: dict[str, dict[str, Any]],
          binaries: dict[str, str], splits: dict[str, str], a: argparse.Namespace) -> None:
    for i in ids:
        for folder, ext in PER_INSTANCE:
            src, dst = work / folder / f"{i}{ext}", suite / folder / f"{i}{ext}"
            if src.exists():
                shutil.copy2(src, dst)
            elif dst.exists():
                sys.exit(f"relabel: {dst} has no counterpart in WORK")
    table = json.loads(a.pin.read_text(encoding="utf-8")).get("splits", {})
    for i in (i for i in ids if i in table):  # the trees, and the command that reads them
        (suite / "splits").mkdir(exist_ok=True)
        shutil.copy2(HERE / table[i]["path"], suite / "splits" / f"{i}.splits")
        path = suite / "describe" / f"{i}.json"
        d = json.loads(path.read_text(encoding="utf-8"))
        d["zeno_args"] += ["--splits", f"splits/{i}.splits"]
        path.write_text(json.dumps(d, indent=2) + "\n", encoding="utf-8")  # pool.py's layout, byte for byte
    for name in ROWS:
        replace_rows(suite, work, name)
    nh_old, nh_new = (json.loads((d / "nh-check.json").read_text(encoding="utf-8")) for d in (suite, work))
    for key in ("instances", "lean_sample", "identity_sample"):
        nh_old[key] += nh_new[key]
    for key in ("status", "lean", "identity"):
        for k, v in nh_new[key].items():
            nh_old[key][k] = nh_old[key].get(k, 0) + v
    (suite / "nh-check.json").write_text(json.dumps(nh_old, indent=1) + "\n", encoding="utf-8")
    rec = json.loads((suite / "records.json").read_text(encoding="utf-8"))
    rec["second_pass"] = records
    (suite / "records.json").write_text(json.dumps(rec, indent=1) + "\n", encoding="utf-8")
    if all(r["second_pass"] == "exact" for r in records.values()):  # the open part goes
        index = bp.read_tsv(suite / "index.tsv")
        cols = list(index[0])
        for r in index:
            if r["id"] in records:
                r["part"] = PART
        (suite / "index.tsv").write_text("\t".join(cols) + "\n" + "".join("\t".join(r[c] for c in cols) + "\n"
                                                                         for r in index), encoding="utf-8")
    pin = json.loads(a.pin.read_text(encoding="utf-8"))["solver"]
    tree = bp.pool_py(a.zeno).parents[2]
    b = json.loads((suite / "build.json").read_text(encoding="utf-8"))
    b["suite"] = TITLE
    b["second_pass"] = {"comment": "the open part described again by a later solver (relabel.py), before any release; "
                                    "every other file is the first build's",
                 "instances": ids, "binaries_sha256": binaries, "splits_sha256": splits,
                 "tools_sha256": {"relabel.py": build.sha256_file(HERE / "relabel.py"),
                                  "build.py": build.sha256_file(HERE / "build.py"),
                                  "check.py": build.sha256_file(HERE / "check.py"),
                                  "pool/build_pool.py": build.sha256_file(HERE / "pool" / "build_pool.py"),
                                  "pool/extra.py": build.sha256_file(HERE / "pool" / "extra.py"),
                                  "pool/handover.py": build.sha256_file(HERE / "pool" / "handover.py"),
                                  "bench/tools/pool.py of zeno's tree": build.sha256_file(tree / "bench/tools/pool.py"),
                                  "bench/tools/describe_front.py of zeno's tree":
                                      build.sha256_file(tree / "bench/tools/describe_front.py")},
                 "limits": json.loads((suite / "limits.json").read_text(encoding="utf-8")), "workers": a.workers,
                 "machine": build.machine(), "date": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")}
    (suite / "build.json").write_text(json.dumps(b, indent=1) + "\n", encoding="utf-8")
    forbidden = (*build.FORBIDDEN, re.compile(r"\b" + re.escape(pin["commit"][:7]) + r"[0-9a-f]*\b"))
    files = build.listed_files(suite)
    leaks = [str(p.relative_to(suite)) for p in files
             if any(f.search(p.read_bytes().decode("utf-8", "replace")) for f in forbidden)]
    if leaks:
        sys.exit(f"relabel: {len(leaks)} files would identify the authors, e.g. {leaks[:5]}")
    (suite / "MANIFEST.sha256").write_text("".join(f"{build.sha256_file(p)}  {p.relative_to(suite)}\n" for p in files),
                                           encoding="utf-8")
    build.log(f"manifest: {len(files)} files, none naming the repository, a commit or a local path")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("suite", type=Path)
    ap.add_argument("work", type=Path)
    for name in ("--zeno", "--check", "--front", "--greedy"):
        ap.add_argument(name, required=True)
    ap.add_argument("--pin", type=Path, default=HERE / "pool" / "second-pass.json")
    ap.add_argument("--workers", type=int, default=4)
    a = ap.parse_args()
    suite, work = a.suite.resolve(), a.work.resolve()
    if "second_pass" in json.loads((suite / "build.json").read_text(encoding="utf-8")):
        sys.exit("relabel: SUITE already had its second pass; it compares the new run with the first build's bracket, "
                 "so start from the first build")
    binaries = check_pin(a)
    rows = prepare(suite, work)
    a.zeno, splits = splits_wrapper(a, work)  # describe and the plans run it; check_pin checked the real binary
    if not (work / "descriptors.tsv").exists() and bp.describe(work, a.zeno, a.check, a.workers) != 0:
        sys.exit("relabel: describe failed")
    build.extra_and_handover(work, a)
    if build.plans_and_pddl(work, rows, a):
        build.extra_and_handover(work, a)
    build.recheck_lean(work, a)
    ids = [r["id"] for r in rows]
    records, failed = {}, False
    for i in ids:
        problems, records[i] = against_bracket(suite, work, i)
        r = records[i]
        print(f"relabel: {i}: {r['first_build']} -> {r['second_pass']}, {r['points_first_build']} -> "
              f"{r['points_second_pass']} points, open gaps {r['open_gaps_first_build']} -> "
              f"{r['open_gaps_second_pass']}" + (f"; {'; '.join(problems)}" if problems else ""))
        failed |= bool(problems)
    if failed:
        sys.exit("relabel: the new run contradicts the first build's bracket (an error in it, not a relabelling); "
                 "SUITE unchanged")
    build.anonymise(work, a)
    merge(suite, work, ids, records, binaries, splits, a)
    certified = sum(r["second_pass"] == "exact" for r in records.values())
    print(f"relabel: {certified} of {len(ids)} open instances certified")
    return 0


if __name__ == "__main__":
    sys.exit(main())
