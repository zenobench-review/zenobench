#!/usr/bin/env python3
"""Extract the final Pareto archive of a daemo run and re-check every plan.

usage: extract.py <run-dir> <instance.pddl> [front.txt]

Reads <run-dir>/stdout.log (the JSON array daemo prints at the end of a Debug
build), writes one plan file per archive member in <run-dir>/plans/, and
<run-dir>/points.tsv. Every plan is re-simulated independently of the planner:
start times are read from the plan (without the epsilon offsets), simultaneous
actions may be reordered, preconditions and the goal are checked, and makespan
and cost are recomputed from the instance data.

front.txt (optional): lines "makespan cost" of the exact front, to count hits.
"""
import json
import pathlib
import re
import sys


def parse_instance(path):
    txt = re.sub(r";[^\n]*", "", pathlib.Path(path).read_text().lower())
    dur = {(a, b): float(v) for a, b, v in re.findall(r"\(=\s*\(timeterre\s+([^\s()]+)\s+([^\s()]+)\s*\)\s*([\d.]+)\s*\)", txt)}
    threat = {c: float(v) for c, v in re.findall(r"\(=\s*\(citythreat\s+([^\s()]+)\s*\)\s*([\d.]+)\s*\)", txt)}
    init = txt[txt.index("(:init"):txt.index("(:goal")]
    goal = txt[txt.index("(:goal"):txt.index("(:metric")] if "(:metric" in txt else txt[txt.index("(:goal"):]
    at0 = dict(re.findall(r"\(at\s+([^\s()]+)\s+([^\s()]+)\s*\)", init))
    goals = re.findall(r"\(at\s+([^\s()]+)\s+([^\s()]+)\s*\)", goal)
    return dur, threat, at0, goals


def apply(action, t, st, inst):
    """Apply one action starting at time t to state st (in place). Return an error string or None."""
    dur, threat, _, _ = inst
    loc, avail, onboard = st["loc"], st["avail"], st["onboard"]
    name, args = action[0], action[1:]
    eps = 1e-6

    def ready(obj, where):
        return loc.get(obj) == where and avail[obj] <= t + eps

    if name in ("fly", "flyvide"):
        plane, c1, c2 = args[0], args[1], args[2]
        pers = args[3] if len(args) > 3 else None           # fused 2013 action: fly plane from to person
        if (c1, c2) not in dur:
            return f"no flight {c1}->{c2}"
        if not ready(plane, c1):
            return f"{plane} not available at {c1} (is at {loc.get(plane)} from t={avail[plane]:g})"
        if pers is not None and not ready(pers, c1):
            return f"{pers} not available at {c1} (is at {loc.get(pers)} from t={avail[pers]:g})"
        end = t + dur[(c1, c2)]
        loc[plane] = c2
        avail[plane] = end
        if pers is not None:
            loc[pers] = c2
            avail[pers] = end
        st["cost"] += threat.get(c2, 0.0)
        st["makespan"] = max(st["makespan"], end)
    elif name == "board":
        pers, plane, c = args
        if plane in onboard or not ready(pers, c) or not ready(plane, c):
            return "board precondition violated"
        onboard[plane] = pers
        loc[pers] = plane
    elif name == "debark":
        pers, plane, c = args
        if onboard.get(plane) != pers or not ready(plane, c):
            return "debark precondition violated"
        del onboard[plane]
        loc[pers] = c
        avail[pers] = t
    else:
        return f"unknown action {name}"
    st["makespan"] = max(st["makespan"], t)
    return None


def copy_state(st):
    return {"loc": dict(st["loc"]), "avail": dict(st["avail"]), "onboard": dict(st["onboard"]),
            "cost": st["cost"], "makespan": st["makespan"]}


def order_group(group, t, st, inst):
    """Actions that start at the same instant may be listed in any order by the planner:
    search for an executable order (depth-first). Return the resulting state or None."""
    if not group:
        return st
    for i, act in enumerate(group):
        nxt = copy_state(st)
        if apply(act, t, nxt, inst) is None:
            res = order_group(group[:i] + group[i + 1:], t, nxt, inst)
            if res is not None:
                return res
    return None


def simulate(plan_rep, inst):
    """Return (ok, message, makespan, cost, n_actions).

    The planner prints 'T.xx: (action)', where xx is a running index used as an
    epsilon offset; the start time proper is T - 0.01 * index, rounded to the nearest
    integer (all durations in these instances are integers). Start times are
    taken from the plan; preconditions, resource availability (a plane or a
    person cannot be used before its previous action has ended) and the goal
    are checked; makespan and cost are recomputed from the instance data.
    """
    _, _, at0, goals = inst
    st = {"loc": dict(at0), "avail": {o: 0.0 for o in at0}, "onboard": {}, "cost": 0.0, "makespan": 0.0}
    acts = []
    for line in plan_rep.splitlines():
        m = re.match(r"\s*([\d.]+):\s*\(([^)]*)\)", line)
        if m:
            acts.append((float(round(float(m.group(1)) - 0.01 * len(acts))), m.group(2).lower().split()))
    i = 0
    while i < len(acts):
        j = i
        while j < len(acts) and abs(acts[j][0] - acts[i][0]) < 1e-6:
            j += 1
        t = acts[i][0]
        res = order_group([a for _, a in acts[i:j]], t, st, inst)
        if res is None:
            # report the first action that fails in the printed order
            for _, a in acts[i:j]:
                err = apply(a, t, st, inst)
                if err:
                    return False, f"t={t:g} ({' '.join(a)}): {err}", None, None, len(acts)
            return False, f"t={t:g}: no executable order", None, None, len(acts)
        st = res
        i = j
    for obj, city in goals:
        if st["loc"].get(obj) != city:
            return False, f"goal (at {obj} {city}) not reached ({obj} at {st['loc'].get(obj)})", None, None, len(acts)
    return True, "ok", st["makespan"], st["cost"], len(acts)


def main():
    run = pathlib.Path(sys.argv[1])
    inst = parse_instance(sys.argv[2])
    front = None
    if len(sys.argv) > 3:
        front = {tuple(float(x) for x in l.split()) for l in pathlib.Path(sys.argv[3]).read_text().splitlines() if l.strip()}
    raw = (run / "stdout.log").read_text()
    start = raw.find("[\n{")
    if start < 0:
        print(f"{run.name}: no JSON archive on stdout")
        return 1
    archive = json.loads(raw[start:])
    plans = run / "plans"
    plans.mkdir(exist_ok=True)
    rows = []
    infeasible = [d for d in archive if "plan_global" not in d]
    archive = [d for d in archive if "plan_global" in d]
    if infeasible and not archive:
        print(f"{run.name}: archive={len(infeasible)} member(s), all infeasible (no plan; b_max={infeasible[0].get('b_max')})")
        return 0
    for i, d in enumerate(archive):
        pg = d["plan_global"]
        ok, msg, ms, cost, n = simulate(pg["plan_rep"], inst)
        (plans / f"plan-{i:02d}.txt").write_text(
            f"; DaE objective vector: {d['objective_makespan']} {d['objective_cost']}\n"
            f"; planner makespan {float(pg['makespan']) / 100:g}, planner cost_add {pg['cost_add']}\n"
            f"; re-simulated: {msg}, makespan {ms}, cost {cost}\n" + pg["plan_rep"] + "\n")
        rows.append((float(d["objective_makespan"]), float(d["objective_cost"]), float(pg["makespan"]) / 100,
                     float(pg["cost_add"]), ok, ms, cost, n, msg))
    rows.sort()
    with open(run / "points.tsv", "w") as f:
        f.write("dae_obj1\tdae_obj2\tplanner_makespan\tplanner_cost\tvalid\tsim_makespan\tsim_cost\tactions\tnote\n")
        for r in rows:
            f.write("\t".join(str(x) for x in r) + "\n")
    valid = sorted({(r[5], r[6]) for r in rows if r[4]})
    nd = [p for p in valid if not any(q != p and q[0] <= p[0] and q[1] <= p[1] for q in valid)]
    line = f"{run.name}: archive={len(rows)} valid={sum(r[4] for r in rows)} points(sim makespan,cost)={[(int(a) if a == int(a) else a, int(b)) for a, b in nd]}"
    if front is not None:
        hits = [p for p in nd if p in front]
        line += f" hits={len(hits)}/{len(front)}"
    print(line)
    for r in rows:
        if not r[4]:
            print(f"   INVALID: {r[8]}")
        elif (r[2], r[3]) != (r[5], r[6]):
            print(f"   note: planner says ({r[2]:g},{r[3]:g}), re-simulation says ({r[5]:g},{r[6]:g})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
