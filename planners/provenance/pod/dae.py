#!/usr/bin/env python3
"""MO-DaE_YAHSP (the public code of descarwin cf58125e) on a pod, with the protocol of suite/design.md §8.

    python3 dae.py run    --bundle B --out O [--jobs P] [--budget 1200] [--seeds 1,2,3]
    python3 dae.py status --bundle B --out O

Per instance, three runs (seeds 1, 2, 3), each one `daemo` run with the budget of another planner's 20 runs:
--max-seconds 1200, which daemo counts in user CPU seconds and checks between evaluations, its process group
killed at 1200 + 120 s of wall time if it does not stop; 4 GiB of address space, as run.py. Parameters: daemo's
defaults (population 100, 700 offspring, IBEA with the hypervolume indicator, strategy flip-decomposition);
the tuned values of the original experiments are not published in full. The binary: the
Debug -O2 build (only a build without NDEBUG prints the archive), for x86-64 (../dae-build.sh, setup-extra.sh), with
the guard against an empty population (patch-dualibea.sh): without it daemo aborts on "Assertion
`_feasible_init' failed" when its feasible or infeasible sub-population empties.

Domain: the bundle's with `(:requirements :typing :durative-actions :action-costs)`, the only change: with
:fluents daemo treats total-cost as a resource and reports cost 0. Problem: the bundle's without its
trailing tables, its two-objective metric unchanged.

The archive: daemo prints its final Pareto archive as JSON on standard output, and the archive is unbounded, so it
holds every non-dominated plan of the run. Each member's plan (plan_global.plan_rep) is read as
images/dae/extract.py reads it: a start printed T carries 0.01 per action listed before it, so its instant is
round(T - 0.01 k); fly takes its duration from the problem, board and debark 0. daemo lists an instant's actions in
no meaningful order and its plans may hold no-op pairs (board and debark at once), so each instant is put in an
executable order by a depth-first search that tries the listed order first (instant_order.py), and decided exactly where that search gives up (instant_order.py's docstring). Then retime_plan.py's rule (solver bench/tools/retime_plan.py, copied here unchanged), which
keeps that order, adds the 0.001 separations VAL needs. Plans are written re-timed (as
Panino's), daemo's own makespan and cost in each header; members without a plan (infeasible) are counted in the
log. The per-generation archive files (--out-dir) hold objective vectors only, no plan, and are deleted after the
run. A run out of its 4 GiB prints the archive of its last checkpoint (the archive-on-memory-exhaustion patch of
../dae-build.sh; exit 100 when YAHSP's malloc failed, 101 when operator new did, 102 at an uncaught exception,
such as Plan's when a malloc in open_memstream failed), read as any other. Any other abnormal end leaves no plan; the exit status
is in the RUNNER line and in the note this script prints.

O: dae/domain.pddl, problems/dae/<id>-moo.pddl (the problem VAL checks), raw/dae/<id>/<id>-moo-s<seed>.log
(standard output and error, then the RUNNER line), raw/dae/<id>/plans/<id>-moo-s<seed>.<k>.plan, as run.py, so that
`run.py val --planners dae` and collect.py read them. Python 3.10 or later (retime_plan.py).
"""
import argparse
import csv
import datetime as dt
import json
import os
import re
import shutil
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from decimal import Decimal
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import mzt  # noqa: E402
import run  # noqa: E402
from instant_order import ordered  # noqa: E402
from retime_plan import retime  # noqa: E402

DAEMO = os.environ.get("DAEMO", "/opt/planners/bin/daemo")
GRACE = 120
STEP = re.compile(r"\s*([\d.]+)\s*:\s*\(([^)]*)\)")
DUR = re.compile(r"\(=\s*\(timeterre\s+(\S+)\s+(\S+)\s*\)\s*([\d.]+)\s*\)", re.I)


def action_costs_domain(domain: str) -> str:
    out, n = re.subn(r"\(:requirements[^)]*\)", "(:requirements :typing :durative-actions :action-costs)", domain,
                     count=1)
    assert n == 1, "no :requirements"
    return out


def archive_of(log_text: str) -> list[dict]:
    """The JSON array daemo prints last; per-generation lines may come before it, the RUNNER line after."""
    start = log_text.rfind("[\n{")
    if start < 0:
        return []
    return json.JSONDecoder().raw_decode(log_text[start:])[0]


def instants(plan_rep: str, durations: dict, problem: str) -> tuple[str, bool]:
    """The plan at its integer instants, each instant's actions in an executable order (instant_order.py)."""
    rows = []
    for line in plan_rep.splitlines():
        m = STEP.match(line)
        if not m:
            continue
        w = m.group(2).lower().split()
        t = int(round(Decimal(m.group(1)) - Decimal("0.01") * len(rows)))
        rows.append((t, w, durations[(w[2], w[3])] if w[0] == "fly" else 0))
    rows, changed = ordered(sorted(rows, key=lambda r: r[0]), problem)
    return "\n".join(f"{t}: ({' '.join(w)}) [{d}]" for t, w, d in rows), changed


def one_run(a, iid: str, temporal: str, durations: dict, seed: int) -> str:
    variant = f"{iid}-moo"
    d = a.out / "raw" / "dae" / iid
    (d / "plans").mkdir(parents=True, exist_ok=True)
    log = d / f"{variant}-s{seed}.log"
    if not run.finished(log):
        work = d / f".work-s{seed}"
        shutil.rmtree(work, ignore_errors=True)
        work.mkdir()
        cmd = [DAEMO, f"--domain={a.out / 'dae' / 'domain.pddl'}", f"--instance={a.out / 'problems' / 'dae' / f'{variant}.pddl'}",
               f"--seed={seed}", f"--max-seconds={a.budget}", f"--plan-file={work / 'plan.soln'}",
               f"--out-dir={work / 'arch'}", f"--status={d / f'{variant}-s{seed}.status'}"]
        start = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        rc, wall, ru = run.limited_run(cmd, work, log, a.budget + GRACE)
        shutil.rmtree(work, ignore_errors=True)
        with open(log, "a") as f:
            f.write(f"\n; RUNNER exit={rc} wall={wall:.3f} user={ru.ru_utime:.3f} sys={ru.ru_stime:.3f} "
                    f"maxrss_kb={ru.ru_maxrss} limit={a.budget + GRACE} start={start} "
                    f"cmd='daemo --seed={seed} --max-seconds={a.budget}'\n")
    try:
        members = archive_of(log.read_text(errors="replace"))
    except json.JSONDecodeError as e:
        return f"s{seed}: archive unreadable ({e.msg})"
    feasible = [m for m in members if "plan_global" in m]
    for k, m in enumerate(feasible, 1):
        pg = m["plan_global"]
        target = d / "plans" / f"{variant}-s{seed}.{k}.plan"
        head = (f"; MO-DaE_YAHSP {variant}-s{seed} archive member {k}: daemo makespan {float(pg['makespan']) / 100:g}, "
                f"cost {pg.get('cost_add')}")
        try:
            text, searched = instants(pg["plan_rep"], durations, temporal)
            lines, shift, reordered = retime(text, temporal)
        except (ValueError, KeyError, IndexError) as e:  # VAL rejects the empty plan
            target.write_text(f"{head}; cannot be re-timed: {type(e).__name__} {e}\n")
            continue
        target.write_text(f"{head}; instants round(T - 0.01 k), order searched within an instant ({int(searched)}); "
                          f"re-timed: shift {shift}, reordered {int(reordered)}\n"
                          + "\n".join(lines) + "\n")
    m = re.search(r"; RUNNER exit=(-?\d+)", log.read_text(errors="replace"))
    ended = "" if m and m.group(1) == "0" else f", exit {m.group(1) if m else '?'}"
    return f"s{seed}: {len(feasible)} plans, {len(members) - len(feasible)} infeasible members{ended}"


def instance(a, iid: str):
    temporal = mzt.strip_front((a.bundle / "problems" / f"{iid}.pddl").read_text())
    (a.out / "problems" / "dae" / f"{iid}-moo.pddl").write_text(temporal)
    durations = {(x.lower(), y.lower()): int(Decimal(v)) for x, y, v in DUR.findall(temporal)}
    notes = [one_run(a, iid, temporal, durations, s) for s in a.seeds]
    return iid, "; ".join(notes)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=["run", "status"])
    ap.add_argument("--bundle", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) // 2))
    ap.add_argument("--budget", type=int, default=1200, help="daemo's --max-seconds: 20 runs x 60 s")
    ap.add_argument("--seeds", default="1,2,3")
    a = ap.parse_args()
    a.bundle, a.out = a.bundle.resolve(), a.out.resolve()
    a.seeds = [int(s) for s in a.seeds.split(",")]
    with open(a.bundle / "instances.tsv", encoding="utf-8") as f:
        ids = [r["id"] for r in csv.DictReader(f, delimiter="\t")]
    if a.command == "status":
        logs = list((a.out / "raw" / "dae").glob("*/*.log"))
        plans = sum(1 for _ in (a.out / "raw" / "dae").glob("*/plans/*.plan"))
        print(f"dae: {sum(run.finished(l) for l in logs)} runs finished, {plans} plans, "
              f"{len({l.parent.name for l in logs})} of {len(ids)} instances started")
        return
    for sub in ("dae", "problems/dae"):
        (a.out / sub).mkdir(parents=True, exist_ok=True)
    (a.out / "dae" / "domain.pddl").write_text(action_costs_domain((a.bundle / "domain.pddl").read_text()))
    t0, n = time.time(), 0
    print(f"dae: {len(ids)} instances, seeds {a.seeds}, {a.jobs} runs at a time, {a.budget} CPU s each", flush=True)
    with ThreadPoolExecutor(max_workers=a.jobs) as pool:
        for iid, note in pool.map(lambda i: instance(a, i), ids):
            n += 1
            print(f"dae: {n}/{len(ids)} {iid}: {note} ({time.time() - t0:.0f} s)", flush=True)


if __name__ == "__main__":
    main()
