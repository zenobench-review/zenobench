#!/usr/bin/env python3
"""Kairos 1.0.7 on a pod, with the protocol of suite/design.md §8 (planner table): 20 runs of 60 s per instance.

    python3 kairos.py run         --bundle B --out O [--jobs P] [--seconds 60] [--memory-mb 3072]
    python3 kairos.py val-printed --bundle B --out O [--jobs P]
    python3 kairos.py status      --bundle B --out O

Per instance, one run per variant (Kairos ignores --seed):
  1. phase 1: <id>-time and <id>-cost, the problem with metric minimize (total-time) or (total-cost) on the
     unmodified domain, as run.py's phase 1;
  2. phase 2, placed from Kairos's own phase-1 plans (m_T, c_T: the fastest plan's floor(makespan) and cost; m_C,
     c_C: the cheapest one's), as run.py's blind grid, with deadlines in place of the weighted sums (with a mixed
     metric Kairos minimises the sum of durations):
     - up to 9 deadlines on a blind makespan grid, as panino.py's horizons: D_j = LB + floor(j (m_C - LB) / 9),
       j = 0..8, distinct (<id>-dl<D>), LB = clock.lower_bound (computed from the instance alone; nothing comes
       from the certified front). The grid starts below Kairos's own fastest plan and exists even when both phase-1 plans coincide (m_T = m_C). Each run:
       least cost with makespan at most D, on the fused domain below (fly, and carry = board + fly + debark, both
       on a route), a timed initial literal removing (open) at D + 0.999. Durations are integers, so a plan fits
       iff its makespan without epsilons is at most D, while its epsilon separations stay under 0.999 in all (the
       B3 spike used D + 0.5);
     - up to 9 cost caps B = c_C + floor(k (c_T - c_C) / 10), k = 1..9, distinct (<id>-cap<B>): minimise
       total-time with (<= (total-cost) B) in the goal, as mzt.phase2_variants writes them.
     No phase-1 plan: no phase 2, as for the other planners.

Every run: `kairos solve DOMAIN PROBLEM --timeout S --threads 1 --memory M -v --output RUN`, through run.py's
limited_run (4 GiB of address space; process group killed at S seconds of wall time). Kairos writes each plan of
its anytime search to RUN.<k>; those files stay as printed in raw/kairos/<id>/<variant>-s1.out.<k>.

Plans for VAL, written re-timed (as Panino's; collect.py reads raw/ and val/ in both modes): Kairos separates
every happening by a global 0.001, so on a long plan a start drifts past the 0.25 that retime_plan.py accepts.
Epsilons only delay an action, so each start is first floored to its integer instant. A fused plan is translated:
carry(a, p, x, y) [d] at t -> board(p, a, x) at t, fly(a, x, y) [d] at t, debark(p, a, y) at t + d. Then
retime_plan.py's rule (solver bench/tools/retime_plan.py, copied here unchanged) orders each instant
and adds the 0.001 separations VAL needs, raising starts and never lowering them. `val-printed` checks Kairos's
own files against the domain and problem Kairos solved (the fused ones for a deadline variant).

O: problems/kairos/<variant>.pddl (the temporal problem VAL checks; a deadline variant's has metric minimize
(total-cost)), fused/domain.pddl and fused/<variant>.pddl (what Kairos solves for a deadline),
raw/kairos/<id>/<variant>-s1.log, raw/kairos/<id>/plans/<variant>-s1.<k>.plan, raw/kairos/<id>/grid.json, and
val-printed/kairos/<id>.tsv, so that `run.py val --planners kairos` and collect.py read them.
Python 3.10 or later (retime_plan.py); Kairos needs 3.10 too: setup-extra.sh installs both in /opt/py.
"""
import argparse
import csv
import datetime as dt
import json
import os
import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from decimal import ROUND_FLOOR, Decimal
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE / "clock"))
import clock  # noqa: E402
import mzt  # noqa: E402
import run  # noqa: E402
from instant_order import ordered  # noqa: E402
from retime_plan import retime  # noqa: E402

KAIROS = os.environ.get("KAIROS", "/opt/py/bin/kairos")
LINE = re.compile(r"^\s*(\d+(?:\.\d+)?)\s*:\s*\(([^)]*)\)\s*\[\s*(\d+(?:\.\d+)?)\s*\]")
FUSED_DOMAIN = """; MultiZenoTravel, fused encoding for deadline runs (planners/provenance/pod/kairos.py): a plane flies empty (fly)
; or with one person (carry); no board or debark. The same plans as the temporal domain (solver
; pddl/multi-zeno-travel.pddl, flights on a route) up to epsilon separations (a person who stays aboard over
; several legs is carried on each). Every action needs (open), which a timed initial literal removes at the deadline.
(define (domain multi-zeno-travel)
  (:requirements :typing :durative-actions :fluents :timed-initial-literals)
  (:types city locatable - object
          aircraft person - locatable)
  (:predicates (at ?x - locatable ?c - city) (route ?from ?to - city) (open))
  (:functions
    (timeTerre ?from ?to - city)
    (citythreat ?c - city)
    (total-cost))

  (:durative-action fly
    :parameters (?a - aircraft ?from ?to - city)
    :duration (= ?duration (timeTerre ?from ?to))
    :condition (and (at start (at ?a ?from)) (at start (route ?from ?to)) (over all (open)) (at end (open)))
    :effect (and (at start (not (at ?a ?from)))
                 (at end (at ?a ?to))
                 (at end (increase (total-cost) (citythreat ?to)))))

  (:durative-action carry
    :parameters (?a - aircraft ?p - person ?from ?to - city)
    :duration (= ?duration (timeTerre ?from ?to))
    :condition (and (at start (at ?a ?from)) (at start (at ?p ?from)) (at start (route ?from ?to))
                    (over all (open)) (at end (open)))
    :effect (and (at start (not (at ?a ?from)))
                 (at start (not (at ?p ?from)))
                 (at end (at ?a ?to))
                 (at end (at ?p ?to))
                 (at end (increase (total-cost) (citythreat ?to))))))
"""


def fused_problem(temporal: str, deadline: int) -> str:
    """The temporal problem for the fused domain: no (libre ...) facts, (open) until deadline + 0.999, least cost."""
    text = re.sub(r"\s*\(\s*libre\s+[^)]*\)", "", mzt.strip_front(temporal))
    text, n = re.subn(r"\(:init", f"(:init (open)\n         (at {deadline}.999 (not (open)))", text, count=1)
    assert n == 1, "no :init"
    return mzt.with_metric(text, "minimize (total-cost)")


def instants(text: str, fused: bool, problem: str) -> tuple[str, bool]:
    """Kairos's printed plan with each start floored to its integer instant, in Kairos's own order (its exact
    times; a fused carry's debark at the carry's end), a fused plan translated to the temporal domain's actions,
    then each instant checked for an executable order (instant_order.py; unchanged when Kairos's order executes).
    Every action keeps its duration (retime_plan.py reads it from the brackets)."""
    rows = []  # (instant, exact time, rank, words, duration)
    for line in text.splitlines():
        m = LINE.match(line)
        if not m:
            continue
        x = Decimal(m.group(1))
        t = int(x.to_integral_value(rounding=ROUND_FLOOR))
        w, dd = m.group(2).lower().split(), Decimal(m.group(3))
        d = int(dd.to_integral_value())
        if w[0] == "carry" and fused:
            a, p, c1, c2 = w[1:]
            rows += [(t, x, 1, ["board", p, a, c1], 0), (t, x, 2, ["fly", a, c1, c2], d),
                     (t + d, x + dd, 0, ["debark", p, a, c2], 0)]
        else:
            rows.append((t, x, {"debark": 0, "board": 1}.get(w[0], 2), w, d))
    rows.sort(key=lambda r: (r[0], r[1], r[2]))
    seq, changed = ordered([(r[0], r[3], r[4]) for r in rows], problem)
    return "\n".join(f"{t}: ({' '.join(w)}) [{d}]" for t, w, d in seq), changed


def printed_plans(d: Path, variant: str) -> list[tuple[int, Path]]:
    found = []
    for f in d.glob(f"{variant}-s1.out*"):
        k = f.name[len(f"{variant}-s1.out"):].lstrip(".")
        if k.isdigit():
            found.append((int(k), f))
        elif k == "":
            found.append((0, f))  # a single final file, if Kairos writes one
    return sorted(found)


def one_run(a, iid: str, temporal: str, variant: str, problem: Path, domain: Path, fused: bool):
    d = a.out / "raw" / "kairos" / iid
    (d / "plans").mkdir(parents=True, exist_ok=True)
    log = d / f"{variant}-s1.log"
    if not run.finished(log):
        cmd = [KAIROS, "solve", str(domain), str(problem), "--timeout", str(a.seconds), "--threads", "1",
               "--memory", str(a.memory_mb), "-v", "--output", str(d / f"{variant}-s1.out")]
        start = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        rc, wall, ru = run.limited_run(cmd, d, log, a.seconds)
        with open(log, "a") as f:
            f.write(f"\n; RUNNER exit={rc} wall={wall:.3f} user={ru.ru_utime:.3f} sys={ru.ru_stime:.3f} "
                    f"maxrss_kb={ru.ru_maxrss} limit={a.seconds} start={start} "
                    f"cmd='kairos solve {domain.name} {problem.name} --threads 1 --memory {a.memory_mb}'\n")
    n = 0
    for k, f in printed_plans(d, variant):
        target = d / "plans" / f"{variant}-s1.{k}.plan"
        text = f.read_text(errors="replace")
        head = " ".join(l.strip("; ") for l in text.splitlines() if l.startswith(";"))
        try:
            plan, searched = instants(text, fused, temporal)
            lines, shift, reordered = retime(plan, temporal)
        except (ValueError, KeyError, IndexError) as e:  # VAL rejects the empty plan
            target.write_text(f"; kairos {variant} plan {k} cannot be re-timed: {type(e).__name__} {e}\n")
            continue
        target.write_text(f"; kairos {variant} plan {k} ({head}); starts floored to their instants"
                          f"{', translated from the fused domain' if fused else ''}; order searched within an instant "
                          f"({int(searched)}); re-timed: shift {shift}, reordered {int(reordered)}\n" + "\n".join(lines) + "\n")
        n += 1
    return n


def grid(temporal: str, plans: Path, iid: str, lb: int) -> dict | None:
    th = mzt.threat(temporal)

    def pts(kind):
        ps = [mzt.plan_point(f, th) for f in plans.glob(f"{iid}-{kind}-s1.*.plan")]
        return [(p[1], p[2]) for p in ps if p]

    pt, pc = pts("time"), pts("cost")
    if not pt and not pc:
        return None
    pt, pc = pt or pc, pc or pt
    mT, cT = min(pt)
    cC, mC = min((c, m) for m, c in pc)
    return dict(time_best=[mT, cT], cost_best=[mC, cC], lower_bound=lb,
                deadlines=sorted({lb + (j * (mC - lb)) // 9 for j in range(9)}) if mC > lb else [lb],
                caps=sorted({cC + (k * (cT - cC)) // 10 for k in range(1, 10)}) if cT > cC else [])


def instance(a, iid: str):
    temporal_full = (a.bundle / "problems" / f"{iid}.pddl").read_text()
    temporal = mzt.strip_front(temporal_full)
    probs, raw = a.out / "problems" / "kairos", a.out / "raw" / "kairos" / iid
    runs = 0
    for v in mzt.phase1_variants(a.bundle / "problems" / f"{iid}.pddl", probs):
        one_run(a, iid, temporal, v, probs / f"{v}.pddl", a.domain, False)
        runs += 1
    g = grid(temporal, raw / "plans", iid, clock.lower_bound(temporal_full))
    if g is None:
        return iid, "no phase-1 plan: no phase 2", runs
    (raw / "grid.json").write_text(json.dumps(g, indent=1) + "\n")
    for dl in g["deadlines"]:
        v = f"{iid}-dl{dl}"
        (probs / f"{v}.pddl").write_text(mzt.with_metric(temporal, "minimize (total-cost)"))
        (a.out / "fused" / f"{v}.pddl").write_text(fused_problem(temporal_full, dl))
        one_run(a, iid, temporal, v, a.out / "fused" / f"{v}.pddl", a.out / "fused" / "domain.pddl", True)
    for cap in g["caps"]:
        v = f"{iid}-cap{cap}"
        t = mzt.with_metric(temporal, "minimize (total-time)")
        t, n = mzt.GOAL_END.subn(rf"\1\n         (<= (total-cost) {cap})", t)
        assert n == 1
        (probs / f"{v}.pddl").write_text(t)
        one_run(a, iid, temporal, v, probs / f"{v}.pddl", a.domain, False)
    runs += len(g["deadlines"]) + len(g["caps"])
    return iid, f"{len(g['deadlines'])} deadlines, {len(g['caps'])} caps", runs


def validate(job):
    domain, problem, plan = job
    r = subprocess.run([str(run.BIN / "Validate"), "-t", "0.001", str(domain), str(problem), str(plan)],
                       capture_output=True, text=True, timeout=600)
    return "valid" if "Plan valid" in r.stdout else "invalid"


def val_printed(a, ids):
    """Kairos's own plan files, as printed, against the domain and problem Kairos solved."""
    (a.out / "val-printed" / "kairos").mkdir(parents=True, exist_ok=True)
    for iid in ids:
        d = a.out / "raw" / "kairos" / iid
        jobs, names = [], []
        for log in sorted(d.glob("*-s1.log")):
            variant = log.name[:-len("-s1.log")]
            fused = re.search(r"-dl\d+$", variant) is not None
            domain = a.out / "fused" / "domain.pddl" if fused else a.domain
            problem = (a.out / "fused" if fused else a.out / "problems" / "kairos") / f"{variant}.pddl"
            for k, f in printed_plans(d, variant):
                jobs.append((domain, problem, f))
                names.append(f.name)
        with ThreadPoolExecutor(max_workers=a.jobs) as pool:
            verdicts = list(pool.map(validate, jobs))
        (a.out / "val-printed" / "kairos" / f"{iid}.tsv").write_text(
            "plan\tval\n" + "".join(f"{n}\t{v}\n" for n, v in zip(names, verdicts)))
    print("val-printed kairos: done", flush=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=["run", "val-printed", "status"])
    ap.add_argument("--bundle", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) // 2))
    ap.add_argument("--seconds", type=int, default=60)
    ap.add_argument("--memory-mb", type=int, default=3072, help="Kairos's own limit, under the 4 GiB address space")
    a = ap.parse_args()
    a.bundle, a.out = a.bundle.resolve(), a.out.resolve()
    a.domain = a.bundle / "domain.pddl"
    if "(route ?from ?to - city)" not in a.domain.read_text():
        sys.exit("kairos: the bundle's domain has no route predicate; the fused domain assumes it")
    with open(a.bundle / "instances.tsv", encoding="utf-8") as f:
        ids = [r["id"] for r in csv.DictReader(f, delimiter="\t")]
    if a.command == "status":
        logs = list((a.out / "raw" / "kairos").glob("*/*.log"))
        plans = sum(1 for _ in (a.out / "raw" / "kairos").glob("*/plans/*.plan"))
        print(f"kairos: {sum(run.finished(l) for l in logs)} runs finished, {plans} plans, "
              f"{len({l.parent.name for l in logs})} of {len(ids)} instances started")
        return
    if a.command == "val-printed":
        val_printed(a, ids)
        return
    for sub in ("problems/kairos", "fused"):
        (a.out / sub).mkdir(parents=True, exist_ok=True)
    (a.out / "fused" / "domain.pddl").write_text(FUSED_DOMAIN)
    t0, n = time.time(), 0
    print(f"kairos: {len(ids)} instances, {a.jobs} at a time, {a.seconds} s per run", flush=True)
    with ThreadPoolExecutor(max_workers=a.jobs) as pool:
        for iid, note, runs in pool.map(lambda i: instance(a, i), ids):
            n += 1
            print(f"kairos: {n}/{len(ids)} {iid}: {note}, {runs} runs ({time.time() - t0:.0f} s)", flush=True)


if __name__ == "__main__":
    main()
