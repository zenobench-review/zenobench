#!/usr/bin/env python3
"""Panino (IPC 2026 numeric track, satisficing winner; ipc2026-numeric/team-3) on the clock encoding, with
the protocol of suite/design.md §8, on a pod.

    python3 panino.py run    --bundle B --out O [--jobs P] [--seconds 60] [--jar JAR]
    python3 panino.py status --bundle B --out O

Per instance, 20 runs of `--seconds` each (the 20 x 60 s of the other planners), in this order:
  1. cheap: horizon 10^7, far above any makespan (the calibration's largest is about 2 * 10^5): the least
     cost Panino finds, and the makespan M_hi of its cheapest plan;
  2. 19 horizons on a blind grid, M_j = LB + round(j (M_hi - LB) / 19) for j = 0..18, where LB is
     clock.lower_bound (computed from the instance; nothing comes from the certified front). Equal
     horizons run once. Without a plan in step 1 there is no grid, as for the temporal planners.
Every run: `java -Xmx3g ... -jar jpddlplus.jar -o domain-clock.pddl -f P -s novbfs_lg -anytime`, through
run.py's limited_run, the process group killed at --seconds. Memory: a 3 GiB Java heap; the address space is
capped at 8 GiB, not 4 as for the temporal planners, because the JVM reserves address space it does not use
and under 4 GiB it cannot start its threads; the peak resident memory is recorded. CPU: each job is pinned
(taskset) to one physical core, both of its hardware threads, since the JVM's compiler threads run beside
the search (one run per physical core, design §8). Panino prints each plan it
finds and keeps only the last in its -sp file, so the plans are read from its output: every complete plan
of the anytime stream is kept. Each is replayed with its clocks into a timed plan of the temporal domain and
re-timed with retime_plan.py's rule, the form VAL checks. Python 3.10 or later (retime_plan.py): the
system python3 of the Ubuntu 22.04 Panino pods (setup-panino.sh).

O: clock/<variant>.pddl (the numeric problems), problems/panino/<variant>.pddl (the temporal problem, for
VAL), raw/panino/<id>/<variant>-s1.log, raw/panino/<id>/plans/<variant>-s1.<k>.plan, as run.py, so that
`run.py val --planners panino` and collect.py read them. <variant> is <id>-cheap or <id>-h<M>.
"""
import argparse
import csv
import datetime as dt
import os
import queue
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE / "clock"))
import clock  # noqa: E402
import mzt  # noqa: E402
import run  # noqa: E402
from retime_plan import retime  # noqa: E402  (solver bench/tools/retime_plan.py, copied unchanged)

DOMAIN = HERE / "clock" / "domain-clock.pddl"
CHEAP = 10 ** 7
GRID = 19
JAVA_AS = 8 * 1024 ** 3
JVM = ["-Xmx3g", "-XX:+UseSerialGC", "-XX:ActiveProcessorCount=1", "-XX:CompressedClassSpaceSize=128m",
       "-XX:ReservedCodeCacheSize=64m", "-XX:MaxMetaspaceSize=256m"]


def plans_of(log_text):
    """The complete plans Panino printed: each block after 'Found Plan:' that reaches 'Plan-Length:'."""
    out, cur = [], None
    for line in log_text.splitlines():
        if line.startswith("Found Plan:"):
            cur = []
        elif cur is not None and line.startswith("Plan-Length:"):
            out.append("\n".join(cur))
            cur = None
        elif cur is not None and line.strip():
            cur.append(line)
    return out


def cores():
    """One CPU list per physical core among the CPUs this process may use (a pod's container shows the
    host's CPUs in /sys, but its affinity holds only its own): the hardware threads that share a core."""
    allowed, out, seen = sorted(os.sched_getaffinity(0)), [], set()
    for c in allowed:
        if c in seen:
            continue
        sib = Path(f"/sys/devices/system/cpu/cpu{c}/topology/thread_siblings_list")
        group = [c]
        if sib.exists():
            for part in sib.read_text().strip().split(","):
                lo, _, hi = part.partition("-")
                group += [x for x in range(int(lo), int(hi or lo) + 1) if x in allowed and x != c]
        seen.update(group)
        out.append(",".join(str(x) for x in sorted(set(group))))
    return out


def one_run(a, iid, temporal, horizon, kind, cpus):
    variant = f"{iid}-{kind}"
    prob = a.out / "clock" / f"{variant}.pddl"
    prob.write_text(clock.encode(temporal, horizon))
    tp = a.out / "problems" / "panino" / f"{variant}.pddl"
    tp.write_text(mzt.with_metric(mzt.strip_front(temporal), "minimize (total-cost)"))
    d = a.out / "raw" / "panino" / iid
    (d / "plans").mkdir(parents=True, exist_ok=True)
    log = d / f"{variant}-s1.log"
    if not run.finished(log):
        cmd = ["taskset", "-c", cpus, "java", *JVM, "-jar", str(a.jar), "-o", str(DOMAIN), "-f", str(prob),
               "-s", "novbfs_lg", "-anytime"]
        start = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        rc, wall, ru = run.limited_run(cmd, d, log, a.seconds, mem=JAVA_AS)
        with open(log, "a") as f:
            f.write(f"\n; RUNNER exit={rc} wall={wall:.3f} user={ru.ru_utime:.3f} sys={ru.ru_stime:.3f} "
                    f"maxrss_kb={ru.ru_maxrss} limit={a.seconds} start={start} horizon={horizon} cpus={cpus} "
                    f"cmd='java ... jpddlplus.jar -s novbfs_lg -anytime'\n")
    best = None
    for k, text in enumerate(plans_of(log.read_text(errors="replace")), 1):
        target = d / "plans" / f"{variant}-s1.{k}.plan"
        try:
            cost, makespan, timed = clock.replay(text, temporal)
            lines, _, _ = retime("\n".join(timed), temporal)
        except (AssertionError, KeyError, ValueError) as e:  # not a plan of the encoding: VAL rejects the empty plan
            target.write_text(f"; panino plan {k} does not replay: {type(e).__name__} {e}\n")
            continue
        target.write_text(f"; panino clock plan replayed: cost {cost} makespan {makespan} horizon {horizon}\n"
                          + "\n".join(lines) + "\n")
        if best is None or (cost, makespan) < best:
            best = (cost, makespan)
    return best


def instance(a, iid):
    cpus = a.free.get()
    try:
        temporal = (a.bundle / "problems" / f"{iid}.pddl").read_text()
        best = one_run(a, iid, temporal, CHEAP, "cheap", cpus)
        if best is None:
            return iid, "no plan at the cheap run", 0
        lb, hi = clock.lower_bound(temporal), best[1]
        horizons = sorted({lb + round(j * (hi - lb) / GRID) for j in range(GRID)}) if hi > lb else [lb]
        for m in horizons:
            one_run(a, iid, temporal, m, f"h{m}", cpus)
        return iid, f"lb {lb} hi {hi}, {len(horizons)} horizons", len(horizons) + 1
    finally:
        a.free.put(cpus)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=["run", "status"])
    ap.add_argument("--bundle", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--jobs", type=int, default=2)
    ap.add_argument("--seconds", type=float, default=60)
    ap.add_argument("--jar", type=Path, default=Path("/opt/src/team-3/src/jpddlplus-private/jpddlplus.jar"))
    a = ap.parse_args()
    a.bundle, a.out = a.bundle.resolve(), a.out.resolve()
    with open(a.bundle / "instances.tsv", encoding="utf-8") as f:
        ids = [r["id"] for r in csv.DictReader(f, delimiter="\t")]
    if a.command == "status":
        logs = list((a.out / "raw" / "panino").glob("*/*.log"))
        done = sum(run.finished(l) for l in logs)
        print(f"panino: {done} runs finished, {len({l.parent.name for l in logs})} of {len(ids)} instances started")
        return
    for sub in ("clock", "problems/panino"):
        (a.out / sub).mkdir(parents=True, exist_ok=True)
    a.free = queue.Queue()
    for c in cores()[:a.jobs]:
        a.free.put(c)
    a.jobs = min(a.jobs, a.free.qsize())
    t0, n = time.time(), 0
    print(f"panino: {len(ids)} instances, {a.jobs} at a time, {a.seconds} s per run", flush=True)
    with ThreadPoolExecutor(max_workers=a.jobs) as pool:
        for iid, note, runs in pool.map(lambda i: instance(a, i), ids):
            n += 1
            print(f"panino: {n}/{len(ids)} {iid}: {note} ({time.time() - t0:.0f} s)", flush=True)


if __name__ == "__main__":
    main()
