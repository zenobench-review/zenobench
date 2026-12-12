#!/usr/bin/env python3
"""Extract the plans of the OPTIC and LPG-td runs and compute (makespan, cost) from the plan files.

    python3 docker/plan_eval.py optic|lpg [raw-dir] [out-dir]

optic: splits every results/optic/logs/<variant>.log (the anytime stream) into
       results/optic/plans/<variant>.<k>.plan
lpg:   rewrites every results/lpg/raw/<variant>-s<seed>_<k>.SOL in the IPC format
       (lower case, no stray parenthesis) as results/lpg/plans/<variant>-s<seed>.<k>.plan
Then writes <out-dir>/summary.csv (one row per plan) and <out-dir>/summary.md.

cost     = sum of (citythreat ?to) over the fly actions of the plan (values from instances/<inst>.pddl)
makespan = max(start + duration) over the actions; floor(makespan) removes the k * 0.001 separations
check    = a light replay of the plan (NOT VAL): fly durations equal timeTerre and are defined,
           board/debark/fly conditions hold in time order, goal reached.
"""
import csv
import math
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LINE = re.compile(r"^\s*(\d+(?:\.\d+)?)\s*:\s*\(([^)]*)\)\s*\[\s*(\d+(?:\.\d+)?)\s*\]")


def instance(name):
    text = (ROOT / "instances" / f"{name}.pddl").read_text()
    threat = {c: int(v) for c, v in re.findall(r"\(= \(citythreat (\w+)\) (\d+)\)", text)}
    dur = {(a, b): int(v) for a, b, v in re.findall(r"\(= \(timeTerre (\w+) (\w+)\) (\d+)\)", text)}
    front, on = [], False
    for l in text.splitlines():
        if "Pareto points" in l:
            on = True
            continue
        m = re.match(r"^\s*;\s*(\d+)\s+(\d+)\s*$", l)
        if on and m:
            front.append((int(m.group(1)), int(m.group(2))))
    persons = re.search(r"aircraft\s+(.*?) - person", text, re.S).group(1).split()
    planes = re.search(r"\(:objects (.*?) - aircraft", text, re.S).group(1).split()
    cities = sorted(threat)
    return dict(threat=threat, dur=dur, front=front, persons=persons, planes=planes,
                start=cities[0], goal=cities[-1])


def parse_plan(text):
    acts = []
    for l in text.splitlines():
        m = LINE.match(l)
        if m:
            acts.append((float(m.group(1)), m.group(2).lower().split(), float(m.group(3))))
    return acts


def evaluate(acts, inst):
    cost = sum(inst["threat"][a[3]] for _, a, _ in acts if a[0] == "fly")
    mk = max((t + d for t, _, d in acts), default=0.0)
    return mk, cost


def check(acts, inst):
    """Light replay. Returns '' if fine, else the first problem found."""
    ev = []
    for i, (t, a, d) in enumerate(acts):
        if a[0] == "fly":
            want = inst["dur"].get((a[2], a[3]))
            if want is None:
                return f"fly {a[2]}->{a[3]}: timeTerre undefined"
            if abs(d - want) > 1e-6:
                return f"fly {a[2]}->{a[3]}: duration {d} != {want}"
            ev.append((t, 1, i, "dep", a))
            ev.append((t + d, 0, i, "arr", a))
        else:
            ev.append((t, 1, i, a[0], a))
    pos = {x: inst["start"] for x in inst["persons"] + inst["planes"]}
    free = {p: True for p in inst["planes"]}
    inside = {}
    for t, _, _, kind, a in sorted(ev, key=lambda e: (round(e[0], 6), e[1], e[2])):
        if kind == "dep":
            if pos.get(a[1]) != a[2]:
                return f"{t}: fly {a[1]} from {a[2]} but plane at {pos.get(a[1])}"
            pos[a[1]] = None
        elif kind == "arr":
            pos[a[1]] = a[3]
        elif kind == "board":
            p, pl, c = a[1], a[2], a[3]
            if pos.get(p) != c or pos.get(pl) != c or not free[pl]:
                return f"{t}: board {p} {pl} {c} not applicable"
            pos[p] = None
            inside[p] = pl
            free[pl] = False
        elif kind == "debark":
            p, pl, c = a[1], a[2], a[3]
            if inside.get(p) != pl or pos.get(pl) != c:
                return f"{t}: debark {p} {pl} {c} not applicable"
            del inside[p]
            pos[p] = c
            free[pl] = True
    bad = [x for x in inst["persons"] + inst["planes"] if pos[x] != inst["goal"]]
    return f"goal not reached: {bad}" if bad else ""


def objective(variant, prob_text):
    """Returns (kind, f) where f(makespan_floor, cost) is the variant's own objective, None if infeasible."""
    kind = variant.split("-", 1)[1]
    if kind == "time":
        return kind, lambda m, c: (m, c)
    if kind == "cost":
        return kind, lambda m, c: (c, m)
    if kind.startswith("w"):
        a, b = map(int, re.search(r"\(\* (\d+) \(total-time\)\) \(\* (\d+) \(total-cost\)\)", prob_text).groups())
        return kind, lambda m, c: (a * m + b * c,)
    cap = int(kind[3:])
    return kind, lambda m, c: (m, c) if c <= cap else None


def optic_plans(raw, plans):
    """Split the anytime stream of each log; yields (variant, seed, k, planner_time, metric, path)."""
    plans.mkdir(parents=True, exist_ok=True)
    for log in sorted(raw.glob("*.log")):
        v, k, cur = log.stem, 0, None
        head = {}

        def flush():
            nonlocal cur
            if cur and cur["lines"]:
                p = plans / f"{v}.{cur['k']}.plan"
                p.write_text(f"; OPTIC {v} plan {cur['k']}\n; Metric {cur['metric']}\n; Time {cur.get('time','')}\n"
                             + "\n".join(cur["lines"]) + "\n")
                out.append((v, "", cur["k"], cur.get("time", ""), cur["metric"], p))
            cur = None

        out = []
        for l in log.read_text(errors="replace").splitlines():
            m = re.match(r"^; Plan found with metric ([-\d.]+)", l)
            if m:
                flush()
                k += 1
                cur = dict(k=k, metric=m.group(1), lines=[])
                continue
            if cur is None:
                continue
            m = re.match(r"^; Time ([\d.]+)", l)
            if m:
                cur["time"] = m.group(1)
            elif LINE.match(l):
                t, a, d = LINE.match(l).groups()
                cur["lines"].append(f"{t}: ({a.strip()}) [{d}]")
            elif cur["lines"] and not l.startswith(";"):
                flush()
        flush()
        yield from out


def lpg_plans(raw, plans):
    plans.mkdir(parents=True, exist_ok=True)
    for sol in sorted(raw.glob("*.SOL"), key=lambda p: (p.name.rsplit("_", 1)[0], int(p.stem.rsplit("_", 1)[1]))):
        m = re.match(r"^(.*)-s(\d+)_(\d+)$", sol.stem)
        v, seed, k = m.group(1), m.group(2), int(m.group(3))
        text = sol.read_text(errors="replace")
        hdr = [l for l in text.splitlines() if l.startswith(";")]
        metric = next((l.split()[-1] for l in hdr if "MetricValue" in l or "MakeSpan" in l), "")
        time = next((l.split()[-1] for l in hdr if l.startswith("; Time")), "")
        lines = sorted(((float(t), f"{float(t):.4f}: ({a.lower().strip()}) [{float(d):.4f}]")
                        for t, a, d in (LINE.match(l).groups() for l in text.splitlines() if LINE.match(l))),
                       key=lambda x: x[0])
        p = plans / f"{v}-s{seed}.{k}.plan"
        p.write_text("\n".join(hdr) + "\n" + "\n".join(l for _, l in lines) + "\n")
        yield v, seed, k, time, metric, p


def main():
    planner = sys.argv[1]
    out = Path(sys.argv[3]) if len(sys.argv) > 3 else ROOT / "results" / planner
    raw = Path(sys.argv[2]) if len(sys.argv) > 2 else out / ("logs" if planner == "optic" else "raw")
    gen = optic_plans if planner == "optic" else lpg_plans
    insts, rows = {}, []
    for v, seed, k, time, metric, path in gen(raw, out / "plans"):
        name = v.split("-")[0]
        inst = insts.setdefault(name, instance(name))
        acts = parse_plan(path.read_text())
        mk, cost = evaluate(acts, inst)
        mf = math.floor(mk + 1e-9)
        _, f = objective(v, (ROOT / "problems" / f"{v}.pddl").read_text())
        g = lambda m: (lambda r: r[0] if r is not None else m)(f(m, cost))  # value of the variant's metric
        lo, hi = sorted((g(mf), g(mk)))
        agrees = int(metric != "" and lo - 0.011 <= float(metric) <= hi + 0.011)
        rows.append(dict(instance=name, variant=v, seed=seed, k=k, planner_time=time, reported_metric=metric,
                         metric_from_plan=f"{g(mk):.3f}", metric_agrees=agrees,
                         makespan=f"{mk:.4f}", makespan_floor=mf, cost=cost,
                         on_front=int((mf, cost) in inst["front"]), check=check(acts, inst) or "ok",
                         file=str(path.relative_to(ROOT) if path.is_relative_to(ROOT) else path)))
    with open(out / "summary.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)

    md = []
    for name, inst in insts.items():
        front = inst["front"]
        mine = [r for r in rows if r["instance"] == name]
        ok = [r for r in mine if r["check"] == "ok"]
        md.append(f"## {name}\n")
        md.append(f"Exact front: {' '.join(f'({m},{c})' for m, c in front)}\n")
        md.append(f"Plans: {len(mine)}, passing the light check: {len(ok)}, "
                  f"reported metric equal to the metric recomputed from the plan: "
                  f"{sum(r['metric_agrees'] for r in mine)}/{len(mine)}\n")
        md.append("| variant | plans | last plan (makespan, cost) | best for the variant's objective (@ planner time when first found) | distinct (makespan, cost) seen | note |")
        md.append("|---|---|---|---|---|---|")
        byv = defaultdict(list)
        for r in mine:
            byv[r["variant"]].append(r)
        order = lambda v: (0 if v.endswith("time") else 1 if v.endswith("cost") else 2 if "-w" in v else 3,
                           int(re.sub(r"\D", "", v.split("-")[1]) or 0))
        variants = sorted({p.stem for p in (ROOT / "problems").glob(f"{name}-*.pddl")
                           if re.fullmatch(r"time|cost|w\d+|cap\d+", p.stem.split("-", 1)[1])}, key=order)
        for v in variants:
            rs = byv.get(v, [])
            kind, f = objective(v, (ROOT / "problems" / f"{v}.pddl").read_text())
            good = [r for r in rs if r["check"] == "ok"]
            pts = sorted({(r["makespan_floor"], r["cost"]) for r in good})
            feas = [(f(m, c), (m, c)) for m, c in pts if f(m, c) is not None]
            best = min(feas)[1] if feas else None
            note = []
            if kind.startswith("cap"):
                cap = int(kind[3:])
                viol = [p for p in pts if p[1] > cap]
                note.append(f"{len(viol)} point(s) above the cap" if viol else "cap respected" if pts else "")
            if len(good) < len(rs):
                note.append(f"{len(rs) - len(good)} plan(s) fail the check")
            last = ""
            if planner == "optic" and rs:
                last = f"({rs[-1]['makespan_floor']},{rs[-1]['cost']})"
            elif rs:
                finals = {}
                for r in rs:
                    finals[r["seed"]] = (r["makespan_floor"], r["cost"])
                last = " ".join(f"s{s}:({m},{c})" for s, (m, c) in sorted(finals.items()))
            star = lambda p: f"({p[0]},{p[1]})" + ("*" if p in front else "")
            first = min((float(r["planner_time"] or 0) for r in good
                         if (r["makespan_floor"], r["cost"]) == best), default=None)
            at = f" @{first:g}s" if first is not None else ""
            md.append(f"| {v} | {len(rs)} | {last} | {star(best) + at if best else '-'} | "
                      f"{' '.join(star(p) for p in pts)} | {'; '.join(n for n in note if n)} |")
        allpts = {(r["makespan_floor"], r["cost"]) for r in ok}
        reached = [p for p in front if p in allpts]
        nd = sorted(p for p in allpts if not any(q != p and q[0] <= p[0] and q[1] <= p[1] for q in allpts))
        below = sorted(p for p in allpts if not any(q[0] <= p[0] and q[1] <= p[1] for q in front))
        md.append(f"\n`*` = point of the exact front. Front points reached over all variants: "
                  f"{len(reached)}/{len(front)}: {' '.join(f'({m},{c})' for m, c in reached) or 'none'}\n")
        md.append(f"Non-dominated set of all checked plans: {' '.join(f'({m},{c})' for m, c in nd)}\n")
        if below:
            md.append(f"WARNING, points not dominated by the exact front (would contradict it): {below}\n")
    (out / "summary.md").write_text("\n".join(md) + "\n")
    print("\n".join(md))


if __name__ == "__main__":
    main()
