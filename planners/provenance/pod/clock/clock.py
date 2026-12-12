#!/usr/bin/env python3
"""The clock encoding of MultiZenoTravel (suite/clock-encoding.md) for numeric planners.

    encode(problem_text, M)       the numeric problem: horizon M, clocks at 0, every plane's clock <= M in
                                  the goal, metric minimize (total-cost)
    replay(plan_text, problem)    (cost, makespan, timed plan of the temporal domain): each action at its
                                  clock time, exactly; retime.py then adds the 0.001 separations VAL needs
    lower_bound(problem_text)     a makespan no plan can beat, from the instance alone
"""
import heapq
import math
import re

ACTION = re.compile(r"^\s*(?:\d+(?:\.\d+)?\s*:\s*)?(\([^)]*\))\s*$")


def objects(text, kind):
    m = re.search(r"\(:objects(.*?)\(:init", text, re.S)
    for part in re.findall(r"([^()]*?)\s-\s*(\w+)", m.group(1)):
        if part[1] == kind:
            return part[0].split()
    return []


def encode(text, bound):
    text = text.split("\n; Durations")[0]
    planes, people = objects(text, "aircraft"), objects(text, "person")
    assert planes and people, "objects not found"
    text = re.sub(r"\(:domain\s+multi-zeno-travel\)", "(:domain multi-zeno-clock)", text)
    clocks = f"\n         (= (horizon) {bound})" + "".join(f"\n         (= (clock {a}) 0)" for a in planes) \
        + "".join(f"\n         (= (pclock {p}) 0)" for p in people)
    text, n = re.subn(r"\(:init", "(:init" + clocks, text, count=1)
    assert n == 1
    bounds = "".join(f"\n         (<= (clock {a}) {bound})" for a in planes)
    text, n = re.subn(r"(\(:goal\s*\(and)", r"\1" + bounds, text, count=1)
    assert n == 1
    text, n = re.subn(r"\(:metric .*\)\)\)\s*$", "(:metric minimize (total-cost)))", text.rstrip() + "\n", flags=re.M)
    if n == 0:  # a problem without a metric line
        text, n = re.subn(r"\)\s*$", "(:metric minimize (total-cost)))\n", text.rstrip(), count=1)
    assert n == 1, "metric line not found"
    return text


def tables(problem):
    tt = {(a, b): int(float(v)) for a, b, v in re.findall(r"\(=\s*\(timeTerre\s+(\S+)\s+(\S+)\)\s*([\d.]+)\)", problem)}
    th = {c: int(float(v)) for c, v in re.findall(r"\(=\s*\(citythreat\s+(\S+)\)\s*([\d.]+)\)", problem)}
    return tt, th


def actions(plan_text):
    """The actions of a clock plan, as word lists, from a saved plan or from Panino's printed plan."""
    out = []
    for line in plan_text.splitlines():
        m = ACTION.match(line)
        if m:
            out.append(m[1].strip("() ").lower().split())
    return out


def replay(plan_text, problem):
    """(cost, makespan, timed lines): the clocks of the encoding give every action its exact start."""
    tt, th = tables(problem)
    clock, pclock, cost, timed = {}, {}, 0, []
    for w in actions(plan_text):
        name, args = w[0], w[1:]
        if name in ("board-now", "board-wait"):
            p, a, c = args
            t0 = clock.get(a, 0)
            if name == "board-wait":
                assert pclock.get(p, 0) > t0, w
                t0 = pclock[p]
            else:
                assert t0 >= pclock.get(p, 0), w
            clock[a] = t0
            timed.append(f"{t0}.0000: (board {p} {a} {c}) [0.0000]")
        elif name == "debark":
            p, a, c = args
            pclock[p] = clock.get(a, 0)
            timed.append(f"{pclock[p]}.0000: (debark {p} {a} {c}) [0.0000]")
        elif name == "fly":
            a, x, y = args
            d = tt[(x, y)]
            timed.append(f"{clock.get(a, 0)}.0000: (fly {a} {x} {y}) [{d}.0000]")
            clock[a] = clock.get(a, 0) + d
            cost += th[y]
        else:
            raise ValueError(f"unknown action {w}")
    return cost, max(clock.values(), default=0), timed


def lower_bound(problem):
    """A makespan below every plan's. Every person leaves the start city on a plane, one person per
    departure; t planes make p departures, so some plane leaves ceil(p/t) times, and between two
    departures it flies a cycle through the start city. The person of that last departure then needs
    the shortest route to the goal city. So makespan >= (ceil(p/t) - 1) * shortest cycle + shortest route."""
    tt, _ = tables(problem)
    planes, people = objects(problem, "aircraft"), objects(problem, "person")
    init = problem.split(":init", 1)[1].split(":goal", 1)[0]
    start = re.search(r"\(\s*at\s+" + re.escape(planes[0]) + r"\s+(\S+?)\s*\)", init)[1]
    goal_part = problem.split(":goal", 1)[1]
    goal = re.search(r"\(\s*at\s+" + re.escape(people[0]) + r"\s+(\S+?)\s*\)", goal_part)[1]
    adj = {}
    for (a, b), d in tt.items():
        adj.setdefault(a, []).append((b, d))

    def dist_from(src):
        best, heap = {src: 0}, [(0, src)]
        while heap:
            d, u = heapq.heappop(heap)
            if d > best.get(u, math.inf):
                continue
            for v, w in adj.get(u, []):
                if d + w < best.get(v, math.inf):
                    best[v] = d + w
                    heapq.heappush(heap, (d + w, v))
        return best

    from_start = dist_from(start)
    route = from_start[goal]
    cycle = min(d + dist_from(c).get(start, math.inf) for c, d in adj[start])
    waves = math.ceil(len(people) / len(planes))
    return (waves - 1) * cycle + route
