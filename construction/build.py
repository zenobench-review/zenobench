#!/usr/bin/env python3
"""Build the suite's instances from the frozen list.

    build.py OUT --zeno ZENO --check ZENO_CHECK --front ZENO_FRONT --greedy GREEDY [--workers W] [--jobs J]
             [--frozen selection/frozen.tsv] [--spec pool/spec.json] [--records pool]

The binaries must have the sha256 of pool/pools.json. Steps: draw, index, describe, extra, plans, records,
manifest; each is skipped when its output exists, so a stopped build resumes.
"""

from __future__ import annotations

import argparse
import hashlib
import importlib.util
import json
import os
import platform
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from fractions import Fraction
from pathlib import Path
from types import ModuleType
from typing import Any

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / "pool"))
import build_pool as bp  # noqa: E402
from handover import REGIMES as NH_REGIMES  # noqa: E402

TIMING = {"seconds", "cpu_seconds", "peak_rss_mib", "certificate_seconds", "worker_seconds", "lean_seconds",
          "peak_gib", "nh_lean"}
BRACKET_STRICT = {"regime", "status", "verdict", "certified", "route", "k", "cardinality", "front_sha256",
                  "cities_sha256", "crossed_pairs", "levels", "cities"}
BRACKET_SIZE = {"k", "cardinality"}  # may differ when the build's achieved points match or beat the record's
GAP_FACTOR = Fraction(2)  # pool.py's default (Options.gap_factor); build_pool.py's describe keeps it
RECHECK_GIB = 8  # second ceiling of the Lean zeno-front --no-handover check
EXCLUDED = (".draw", ".bin", "memwrap.log", "MANIFEST.sha256")  # memwrap.log names this machine's paths
COMMIT = re.compile(r'("commit": ")[0-9a-f]{40}(")')
# Text no public file may hold: the home folder, full commit ids, and the regexes of SUITE_FORBIDDEN (comma-separated).
FORBIDDEN = (re.compile(re.escape(str(Path.home()))), re.compile(r"\b[0-9a-f]{40}\b"),
             *(re.compile(t, re.I) for t in os.environ.get("SUITE_FORBIDDEN", "").split(",") if t))


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def log(msg: str) -> None:
    print(f"build: {msg}", file=sys.stderr, flush=True)


def check_binaries(a: argparse.Namespace) -> dict[str, str]:
    solver = json.loads(a.pin.read_text(encoding="utf-8"))["solver"]
    want = {"zeno": solver["zeno_sha256"], "zeno-check": solver["zeno_check_sha256"],
            "zeno-front": solver["zeno_front_sha256"]}
    got = {"zeno": sha256_file(Path(a.zeno)), "zeno-check": sha256_file(Path(a.check)),
           "zeno-front": sha256_file(Path(a.front)), "greedy": sha256_file(Path(a.greedy))}
    for name, h in want.items():
        if got[name] != h:
            sys.exit(f"build: {name} has sha256 {got[name]}, not {a.pin.name}'s {h}")
    return got


def unique_rows(frozen: list[dict[str, str]]) -> list[dict[str, str]]:
    """One row per instance, in frozen.tsv's order; parts joined (a core pick can also be a trap instance)."""
    seen: dict[str, dict[str, str]] = {}
    for r in frozen:
        if r["id"] in seen:
            prev = seen[r["id"]]
            prev["part"] = "+".join(dict.fromkeys(prev["part"].split("+") + [r["part"]]))
            prev["pair"] = prev["pair"] or r["pair"]
        else:
            seen[r["id"]] = dict(r)
    return list(seen.values())


def control_source(r: dict[str, str], selection: Path) -> tuple[Path, int]:
    """'draw LABEL-TRAP-PREFIX.json, index N' -> (the draw spec committed next to frozen.tsv, N)."""
    _, idx = r["source"].split(", index ")
    return selection / "controls" / r["pair"] / "draw-spec.json", int(idx)


def draw(out: Path, rows: list[dict[str, str]], a: argparse.Namespace) -> dict[str, dict[str, str]]:
    """Return id -> pool.py index row, with `src` and `coords_src` absolute."""
    tmp = out / ".draw"
    strata = sorted({r["stratum"] for r in rows if r["source"] == "pool"})
    if not (tmp / "index.tsv").exists():
        log(f"draw: {len(strata)} strata")
        bp.draw_strata(a.spec, tmp, a.zeno, a.jobs, strata)
    drawn = {r["id"]: r for r in bp.read_tsv(tmp / "index.tsv")}
    found: dict[str, dict[str, str]] = {}
    for r in rows:
        if r["source"] == "pool":
            d = dict(drawn[r["id"]])
            d["src"], d["coords_src"] = str(tmp / d["path"]), str(tmp / d["coords"]) if d["coords"] else ""
        else:
            spec, idx = control_source(r, a.frozen.parent)
            cdir = tmp / "controls" / r["pair"]
            if not (cdir / "index.tsv").exists():
                log(f"draw: control {r['pair']}")
                subprocess.run([sys.executable, str(bp.pool_py(a.zeno)), "draw", "--spec", str(spec), "--out",
                                str(cdir), "--zeno", a.zeno, "--timeout", "600"], check=True, capture_output=True)
            d = dict(next(x for x in bp.read_tsv(cdir / "index.tsv") if int(x["index"]) == idx))
            d["src"], d["coords_src"] = str(cdir / d["path"]), str(cdir / d["coords"]) if d["coords"] else ""
            committed = a.frozen.parent / r["path"]
            if sha256_file(committed) != d["sha256"]:
                sys.exit(f"build: {r['id']}: the control's draw differs from the committed {committed.name}")
        if d["sha256"] != r["sha256"] or sha256_file(Path(d["src"])) != r["sha256"]:
            sys.exit(f"build: {r['id']}: the drawn data file differs from frozen.tsv")
        found[r["id"]] = d
    pool_coords = {x["id"]: x["coords_sha256"] for x in bp.read_tsv(a.records / "index.tsv")}
    for r in rows:
        d = found[r["id"]]
        if r["source"] == "pool" and d["coords_sha256"] != pool_coords[r["id"]]:
            sys.exit(f"build: {r['id']}: the drawn coordinates differ from pool/index.tsv")
        if d["coords_src"] and sha256_file(Path(d["coords_src"])) != d["coords_sha256"]:
            sys.exit(f"build: {r['id']}: coordinates file and index disagree")
    log(f"draw: {len(found)} instances, every data file as frozen.tsv")
    return found


def write_index(out: Path, rows: list[dict[str, str]], found: dict[str, dict[str, str]]) -> list[dict[str, str]]:
    index = []
    for r in rows:
        d = found[r["id"]]
        dat = out / "instances" / r["stratum"] / f"{r['id']}.dat"
        dat.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(d["src"], dat)
        coords = ""
        if d["coords_src"]:
            cfile = dat.with_suffix(".coords")
            shutil.copyfile(d["coords_src"], cfile)
            coords = str(cfile.relative_to(out))
        purpose = "control" if r["part"] == "control" else d.get("purpose", "") or r["part"]
        index.append({**d, "id": r["id"], "stratum": r["stratum"], "purpose": purpose, "part": r["part"],
                      "pair": r["pair"], "path": str(dat.relative_to(out)), "coords": coords})
    columns = ["id", "regime", "index", "seed", "n", "t", "p", "parameters", "check", "path", "sha256", "coords",
               "coords_sha256", "stratum", "purpose", "part", "pair"]
    bp.write_tsv(out / "index.tsv", columns, index)
    shutil.copyfile(out / ".draw" / "limits.json", out / "limits.json")
    return index


def shim_env(out: Path) -> dict[str, str]:
    limits = json.loads((out / "limits.json").read_text(encoding="utf-8"))
    return dict(os.environ, MEMWRAP_GIB=str(limits["memory_gib"]), MEMWRAP_LOG=str(out / "memwrap.log"))


def extra_and_handover(out: Path, a: argparse.Namespace) -> None:
    extra = [sys.executable, str(HERE / "pool" / "extra.py"), str(out), "--zeno", a.zeno, "--greedy", a.greedy,
             "--workers", str(a.workers), "--ppp-limit", "100000000", "--greedy-timeout", "60"]
    if not (out / "extra.tsv").exists():
        subprocess.run(extra, check=True)
    if not (out / "nh-check.json").exists():
        front = bp.shim(out, "zeno-front", a.front)
        subprocess.run([sys.executable, str(HERE / "pool" / "handover.py"), str(out), "--zeno", a.zeno, "--front",
                        front, "--workers", str(a.workers), "--lean-sample", "100000"], check=True, env=shim_env(out))
    if (out / "nh.tsv").stat().st_mtime > (out / "extra.tsv").stat().st_mtime:
        subprocess.run(extra, check=True)  # extra.py copies nh.tsv's columns


def front_lines(text: str) -> list[str]:
    lines = []
    for line in text.splitlines():
        if not line.strip() or line.startswith("#"):
            break
        lines.append(line.strip())
    return lines


Points = list[tuple[int, int]]


def points_of(desc: dict[str, Any]) -> Points:
    return sorted((int(c), int(m)) for c, m in desc["descriptors"]["front"]["points"])


def covers(better: Points, worse: Points) -> bool:
    """Every point of `worse` is matched or beaten (no higher cost, no longer makespan) by a point of `better`."""
    return all(any(c <= wc and m <= wm for c, m in better) for wc, wm in worse)


def pool_module(zeno: str) -> ModuleType:
    """bench/tools/pool.py of zeno's tree, imported; its describe_front.py is the module's `df`."""
    path = bp.pool_py(zeno)
    sys.path.insert(0, str(path.parent))
    spec = importlib.util.spec_from_file_location("zeno_pool", path)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    sys.modules["zeno_pool"] = module  # its dataclasses look their module up
    spec.loader.exec_module(module)
    return module


def take_plans_front(out: Path, r: dict[str, str], pm: ModuleType) -> None:
    """The plans' achieved points replace describe's. extra.tsv goes first, so a stopped build recomputes it."""
    i = r["id"]
    target = out / "describe" / f"{i}.json"
    desc = json.loads(target.read_text(encoding="utf-8"))
    inst = pm.df.parse_data((out / r["path"]).read_text(encoding="utf-8"), int(r["t"]), int(r["p"]), r["path"],
                            int(r["n"]))
    source = {"front": "zeno", "verdict": desc["verdict"]}
    old = desc["descriptors"]["front"]["points"]
    again = pm.df.describe(inst, pm.df.read_pairs([f"{c} {m}" for c, m in old], f"describe/{i}.json"), GAP_FACTOR,
                           source)
    if json.loads(json.dumps(again)) != desc["descriptors"]:
        sys.exit(f"build: plans: {i}: pool.py's code does not give describe's descriptors back; nothing replaced")
    plans = (out / "plans" / f"{i}.txt").read_text(encoding="utf-8")
    desc["descriptors"] = pm.df.describe(inst, pm.df.read_pairs(front_lines(plans), f"plans/{i}.txt"), GAP_FACTOR,
                                         source)
    desc["replaced_by_plans"] = {
        "describe_points": old,
        "why": "an open instance's achieved points are the best found before the refinement deadline; the build's "
               "plans run found points that match or beat every one of these, and the published points are the "
               "ones with plans. The descriptors are computed from them; statsjson/ and report keep describe's run."}
    (out / "extra.tsv").unlink(missing_ok=True)
    rows = [pm.descriptor_row(desc) if x["id"] == i else x for x in bp.read_tsv(out / "descriptors.tsv")]
    pm.write_tsv(out / "descriptors.tsv", pm.DESCRIPTOR_COLUMNS, rows)
    target.write_text(json.dumps(desc, indent=2) + "\n", encoding="utf-8")


def plans_and_pddl(out: Path, index: list[dict[str, str]], a: argparse.Namespace) -> list[str]:
    """Returns the open instances whose achieved points were taken from their plans."""
    limits = json.loads((out / "limits.json").read_text(encoding="utf-8"))
    extra = {r["id"]: r for r in bp.read_tsv(out / "extra.tsv")}
    env = shim_env(out)
    wrap = [sys.executable, "-I", str(bp.MEMWRAP), str(Path(a.zeno).resolve())]
    (out / "plans").mkdir(exist_ok=True)
    (out / "pddl").mkdir(exist_ok=True)

    def one(r: dict[str, str]) -> str:
        """"" when the plans hold describe's front, "replace" when their points replace describe's, else the error."""
        inst = ["-n", r["n"], "-t", r["t"], "-p", r["p"], "-d", str(out / r["path"])]
        pddl = out / "pddl" / f"{r['id']}.pddl"
        if not pddl.exists():
            subprocess.run([a.zeno, "pddl", *inst, "--no-front", "-O", str(pddl)], check=True, capture_output=True)
        target = out / "plans" / f"{r['id']}.txt"
        if not target.exists():
            try:
                run = subprocess.run([*wrap, *inst, "--plans", "--threads", str(limits["threads"]),
                                      "--refine-seconds", str(limits["refine_seconds"])],
                                     capture_output=True, text=True, timeout=limits["timeout_s"], env=env)
            except subprocess.TimeoutExpired:
                return f"{r['id']}: plans timed out"
            if run.returncode != 0:
                return f"{r['id']}: plans exit {run.returncode}: {run.stderr.strip()[-200:]}"
            target.write_text(run.stdout, encoding="utf-8")
        desc = json.loads((out / "describe" / f"{r['id']}.json").read_text(encoding="utf-8"))
        if "descriptors" not in desc:
            return f"{r['id']}: describe failed ({desc.get('status')})"
        want = [f"{c} {m}" for c, m in desc["descriptors"]["front"]["points"]]
        got = front_lines(target.read_text(encoding="utf-8"))
        blocks = target.read_text(encoding="utf-8").count("\n# cost ")
        if blocks != len(got):
            return f"{r['id']}: {blocks} plans for {len(got)} points"
        if extra[r["id"]]["certified"] != "yes" and "open" not in r["part"]:
            return f"{r['id']}: not certified"
        if got == want:
            return ""
        if "open" in r["part"] and desc.get("verdict") == "bracket" and \
                covers(sorted((int(c), int(m)) for c, m in (x.split() for x in got)), points_of(desc)):
            return "replace"
        return f"{r['id']}: the plans' front differs from describe's"

    with ThreadPoolExecutor(a.workers) as ex:
        results = list(ex.map(one, index))
    errors = [e for e in results if e not in ("", "replace")]
    if errors:
        sys.exit("build: plans:\n" + "\n".join(errors))
    replaced = [r for r, e in zip(index, results) if e == "replace"]
    if replaced:
        pm = pool_module(a.zeno)
        for r in replaced:
            take_plans_front(out, r, pm)
    log(f"plans and pddl: {len(index)} instances, every plan file's front equal to describe's"
        + (f" once the achieved points of {len(replaced)} open instance(s) were taken from their plans, which match "
           "or beat describe's" if replaced else ""))
    return [r["id"] for r in replaced]


def recheck_lean(out: Path, a: argparse.Namespace) -> dict[str, dict[str, object]]:
    """Rerun under RECHECK_GIB each Lean no-hand-over check that stopped at the ceiling; kept in OUT/nh-recheck.json."""
    from handover import parse_data  # the instance file handover.py writes for the Lean checker
    path = out / "nh-recheck.json"
    done: dict[str, dict[str, object]] = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    todo = [r["id"] for r in bp.read_tsv(out / "extra.tsv")
            if r["certified"] == "yes" and r.get("nh_lean") == "memory" and r["id"] not in done]
    if not todo:
        return done
    limits = json.loads((out / "limits.json").read_text(encoding="utf-8"))
    index = {r["id"]: r for r in bp.read_tsv(out / "index.tsv")}
    front = bp.shim(out, "zeno-front", a.front)
    env = dict(shim_env(out), MEMWRAP_GIB=str(RECHECK_GIB))
    for i in todo:
        r = index[i]
        d, db, c = parse_data((out / r["path"]).read_text(encoding="utf-8"))
        inst = out / ".bin" / "recheck.inst"
        inst.write_text(f"instance {len(d)} {r['t']} {r['p']}\nd {' '.join(map(str, d))}\n"
                        f"dbar {' '.join(map(str, db))}\nc {' '.join(map(str, c))}\n", encoding="utf-8")
        try:
            run = subprocess.run([front, "--no-handover", str(inst)], capture_output=True, text=True,
                                 timeout=limits["timeout_s"], env=env)
            if run.returncode != 0:
                verdict = "memory" if "memwrap: killed" in run.stderr else "error"
            else:
                same = run.stdout == (out / "nh" / f"{i}.front").read_text(encoding="utf-8")
                verdict = "match" if same else "mismatch"
        except subprocess.TimeoutExpired:
            verdict = "timeout"
        done[i] = {"ceiling_gib": RECHECK_GIB, "timeout_s": limits["timeout_s"], "verdict": verdict}
        path.write_text(json.dumps(done, indent=1) + "\n", encoding="utf-8")
    inst.unlink(missing_ok=True)
    log(f"Lean no-handover re-check under {RECHECK_GIB} GiB: {len(todo)} instance(s), "
        f"{sum(done[i]['verdict'] == 'match' for i in todo)} match")
    return done


def compare_records(out: Path, index: list[dict[str, str]], frozen: list[dict[str, str]],
                    records: Path, recheck: dict[str, dict[str, object]] | None = None) -> dict[str, object]:
    ours_x = {r["id"]: r for r in bp.read_tsv(out / "extra.tsv")}
    ours_d = {r["id"]: r for r in bp.read_tsv(out / "descriptors.tsv")}
    rec_x = {r["id"]: r for r in bp.read_tsv(records / "extra.tsv")}
    rec_d = {r["id"]: r for r in bp.read_tsv(records / "descriptors.tsv")}
    fz = {r["id"]: r for r in frozen}
    fatal: list[str] = []
    listed: dict[str, dict[str, list[str]]] = {}
    replaced: list[str] = []
    for r in index:
        i, is_open = r["id"], "open" in r["part"]
        bigger_ok = False  # exception for k and cardinality
        if is_open:
            ours = json.loads((out / "describe" / f"{i}.json").read_text(encoding="utf-8"))
            if "replaced_by_plans" in ours:
                replaced.append(i)
            rec_path = records / "describe" / f"{i}.json"
            if rec_path.exists():
                bigger_ok = covers(points_of(ours), points_of(json.loads(rec_path.read_text(encoding="utf-8"))))
        if r["purpose"] == "control":
            want = (fz[i]["n"], fz[i]["t"], fz[i]["p"], fz[i]["k"], "yes", "match")
            got = (r["n"], r["t"], r["p"], ours_x[i]["k"], ours_x[i]["certified"], ours_x[i].get("nh_lean", ""))
            if got != want:
                fatal.append(f"{i}: (n, t, p, k, certified, nh_lean) {got}, frozen.tsv {want}")
            continue
        for ours, rec in ((ours_x[i], rec_x[i]), (ours_d[i], rec_d[i])):
            for col in rec:
                if col in TIMING or ours.get(col, "") == rec[col]:
                    continue
                if is_open and (col not in BRACKET_STRICT or (col in BRACKET_SIZE and bigger_ok)):
                    listed.setdefault(i, {})[col] = [rec[col], ours.get(col, "")]
                else:
                    fatal.append(f"{i}: {col}: record {rec[col]!r}, build {ours.get(col, '')!r}")
        nh_lean = ours_x[i].get("nh_lean")
        if nh_lean == "memory" and (recheck or {}).get(i, {}).get("verdict") == "match":
            nh_lean = "match"  # under RECHECK_GIB
        if ours_x[i]["certified"] == "yes" and ours_x[i]["regime"] in NH_REGIMES and nh_lean != "match":
            fatal.append(f"{i}: Lean zeno-front --no-handover: {ours_x[i].get('nh_lean')!r}"
                         + (f", then {recheck[i]['verdict']!r} under {RECHECK_GIB} GiB" if recheck and i in recheck else ""))
    report: dict[str, object] = {"instances": len(index), "fatal": fatal, "open_differences": listed,
                                 "open_points_from_plans": replaced, "nh_lean_rechecked": recheck or {}}
    (out / "records.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")
    if fatal:
        sys.exit("build: records:\n" + "\n".join(fatal[:50]))
    log(f"records: {len(index)} instances match their records; {len(listed)} open instances with bracket "
        f"differences listed in records.json, {len(replaced)} with achieved points taken from their plans")
    return report


def machine() -> dict[str, str]:
    def sysctl(key: str) -> str:
        try:
            return subprocess.run(["sysctl", "-n", key], capture_output=True, text=True).stdout.strip()
        except OSError:
            return ""
    return {"system": platform.system(), "release": platform.release(), "machine": platform.machine(),
            "cpu": sysctl("machdep.cpu.brand_string"), "cores": sysctl("hw.ncpu"), "memory_bytes": sysctl("hw.memsize"),
            "python": platform.python_version()}


def listed_files(out: Path) -> list[Path]:
    return sorted(p for p in out.rglob("*") if p.is_file()
                  and not any(part in EXCLUDED for part in p.relative_to(out).parts))


def anonymise(out: Path, a: argparse.Namespace) -> None:
    """Names for paths, "anonymised" for the solver's commit; the originals go to provenance."""
    provenance = out.parent / f"{out.name}-provenance.json"
    commits = sorted({m.group(0) for p in (out / "statsjson").glob("*.json")
                      for m in re.finditer(r"\b[0-9a-f]{40}\b", p.read_text(encoding="utf-8"))})
    if not provenance.exists() or commits:
        solver = json.loads(a.pin.read_text(encoding="utf-8"))["solver"]
        old = json.loads(provenance.read_text(encoding="utf-8")) if provenance.exists() else {}
        record = {"comment": f"What {out.name}/ leaves out so that it can ship in an anonymous supplement.",
                  "repository": solver["repository"], "commit_in_stats_json": commits or old.get("commit_in_stats_json"),
                  "pool_py_tree": solver.get("pool_py_source", solver["commit"]), "paper_pin": "solver@ledger",
                  "solver_commit": solver["commit"],
                  "binaries": {"zeno": a.zeno, "zeno-check": a.check, "zeno-front": a.front, "greedy": a.greedy}}
        provenance.write_text(json.dumps(record, indent=1) + "\n", encoding="utf-8")
    names = {str(out / ".bin") + "/": ".bin/", str(out) + "/": ""}
    for given, name in ((a.zeno, "zeno"), (a.check, "zeno-check"), (a.front, "zeno-front"), (a.greedy, "greedy")):
        names[str(Path(given).resolve())] = name
        names[str(given)] = name
    changed = 0
    for p in listed_files(out):
        if p.suffix not in (".json", ".tsv", ".txt"):
            continue
        text = p.read_text(encoding="utf-8")
        new = COMMIT.sub(r"\1anonymised\2", text)
        for old_text in sorted(names, key=len, reverse=True):
            new = new.replace(old_text, names[old_text])
        if new != text:
            p.write_text(new, encoding="utf-8")
            changed += 1
    log(f"anonymise: {changed} files rewritten; {provenance.name} keeps the originals")


def manifest(out: Path, a: argparse.Namespace, binaries: dict[str, str], title: str = "ZenoBench v1.0",
             inputs: dict[str, Path] | None = None) -> None:
    """INPUTS (default: frozen.tsv and the spec) are recorded by their sha256."""
    tools = {p: sha256_file(HERE / p) for p in ("build.py", "check.py", "sets/build_sets.py", "pool/build_pool.py",
                                                 "pool/extra.py", "pool/handover.py", "pool/memwrap.py")
             if (HERE / p).exists()}
    tree = bp.pool_py(a.zeno).parents[2]
    tools["bench/tools/pool.py of zeno's tree"] = sha256_file(tree / "bench" / "tools" / "pool.py")
    tools["bench/tools/describe_front.py of zeno's tree"] = sha256_file(tree / "bench" / "tools" / "describe_front.py")
    solver = json.loads((HERE / "pool" / "pools.json").read_text(encoding="utf-8"))["solver"]
    recorded = inputs if inputs is not None else {"frozen": a.frozen, "spec": a.spec}
    build = {"suite": title, **{f"{k}_sha256": sha256_file(v) for k, v in recorded.items()},
             "binaries_sha256": binaries,
             "greedy_source_sha256": solver["greedy_source_sha256"], "tools_sha256": tools,
             "limits": json.loads((out / "limits.json").read_text(encoding="utf-8")), "workers": a.workers,
             "machine": machine(), "date": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")}
    (out / "build.json").write_text(json.dumps(build, indent=1) + "\n", encoding="utf-8")
    files = listed_files(out)
    leaks: list[str] = []
    for p in files:
        text = p.read_bytes().decode("utf-8", "replace")
        hit = next((m for f in FORBIDDEN if (m := f.search(text))), None)
        if hit:
            leaks.append(f"{p.relative_to(out)} ({hit.group(0)[:12]})")
    if leaks:
        sys.exit(f"build: {len(leaks)} files would identify the authors, e.g. {leaks[:5]}")
    lines = [f"{sha256_file(p)}  {p.relative_to(out)}\n" for p in files]
    (out / "MANIFEST.sha256").write_text("".join(lines), encoding="utf-8")
    log(f"manifest: {len(lines)} files, none naming the repository, a commit or a local path")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("out", type=Path)
    for name in ("--zeno", "--check", "--front", "--greedy"):
        ap.add_argument(name, required=True)
    ap.add_argument("--workers", type=int, default=8)
    ap.add_argument("--jobs", type=int, default=8)
    ap.add_argument("--frozen", type=Path, default=HERE / "selection" / "frozen.tsv")
    ap.add_argument("--spec", type=Path, default=HERE / "pool" / "spec.json")
    ap.add_argument("--title", default="ZenoBench v1.0", help="the set's name in build.json")
    ap.add_argument("--records", type=Path, default=HERE / "pool",
                    help="the pool whose index.tsv, extra.tsv and descriptors.tsv the selection read")
    ap.add_argument("--pin", type=Path, default=HERE / "pool" / "pools.json",
                    help="the solver's pin (its `solver`: commit and binaries' sha256); pool/second-pass.json "
                         "for asymmetric-between-hubs, whose records solver@suite-checkers described (decision, 6 Dec)")
    a = ap.parse_args()
    out = a.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    binaries = check_binaries(a)
    frozen = bp.read_tsv(a.frozen)
    rows = unique_rows(frozen)
    found = draw(out, rows, a)
    index = write_index(out, rows, found)
    if not (out / "descriptors.tsv").exists():
        if bp.describe(out, a.zeno, a.check, a.workers) != 0:
            sys.exit("build: describe failed")
    extra_and_handover(out, a)
    if plans_and_pddl(out, index, a):
        extra_and_handover(out, a)  # k and gaps of the replaced points
    compare_records(out, index, frozen, a.records, recheck_lean(out, a))
    anonymise(out, a)
    manifest(out, a, binaries, a.title)
    return 0


if __name__ == "__main__":
    sys.exit(main())
