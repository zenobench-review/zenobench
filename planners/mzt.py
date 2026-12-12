"""Helpers shared by the calibration runner (on the pod) and the collector (local).

Copied, with their behaviour unchanged, from experiments/b3b-lpg-calibration (blind_variants.py,
mztlib.py) and experiments/b3-planner-spike/docker/plan_eval.py (the two plan normalisers), so that
the pod needs only this folder and Python 3's standard library. Changes: OPTIC plans are named
<variant>-s1.<k>.plan (OPTIC has no seed), like LPG-td's <variant>-s<seed>.<k>.plan, so that both
planners' phase-1 plans are read the same way.
"""
import json
import math
import re
from pathlib import Path

METRIC = re.compile(r"\(:metric .*\)\)\)\s*$", re.M)
GOAL_END = re.compile(r"(\(:goal \(and\s)")
ACTION = re.compile(r"^\s*([\d.]+)\s*:\s*\(([^)]*)\)\s*(?:\[\s*([\d.]+)\s*\])?")
THREAT = re.compile(r"\(=\s*\(citythreat\s+(\S+)\)\s*([\d.]+)\)", re.I)
LINE = re.compile(r"^\s*(\d+(?:\.\d+)?)\s*:\s*\(([^)]*)\)\s*\[\s*(\d+(?:\.\d+)?)\s*\]")


def with_metric(text, metric):
    out, n = METRIC.subn(f"(:metric {metric}))", text)
    assert n == 1, "metric line not found"
    return out


def strip_front(text):
    """Drop the trailing comments (the instance's tables, and for symmetric instances the exact
    front): the planner's input does not carry them."""
    return text.split("\n; Durations")[0].rstrip() + "\n"


def threat(problem_text):
    return {c.lower(): int(float(v)) for c, v in THREAT.findall(problem_text)}


def plan_point(path, threat_of):
    """(makespan, floor(makespan), cost) of an IPC plan file, None without actions.
    cost = sum of (citythreat ?to) over the fly actions; floor removes the k * epsilon separations."""
    end, cost, n = 0.0, 0, 0
    for line in Path(path).read_text(errors="replace").splitlines():
        m = ACTION.match(line)
        if not m:
            continue
        n += 1
        start, words, d = float(m.group(1)), m.group(2).lower().split(), float(m.group(3) or 0)
        end = max(end, start + d)
        if words[0] == "fly":
            cost += threat_of[words[-1]]
    return (end, math.floor(end + 1e-9), cost) if n else None


def phase1_variants(problem, out):
    """<name>-time.pddl and <name>-cost.pddl: the two extremes."""
    out.mkdir(parents=True, exist_ok=True)
    name, text = problem.stem, strip_front(problem.read_text())
    (out / f"{name}-time.pddl").write_text(with_metric(text, "minimize (total-time)"))
    (out / f"{name}-cost.pddl").write_text(with_metric(text, "minimize (total-cost)"))
    return [f"{name}-time", f"{name}-cost"]


def phase2_variants(problem, plans, out):
    """The blind grid of blind_variants.py, placed from the planner's own phase-1 plans:
    9 weighted sums w01..w09 and up to 9 cost caps capB. Returns the variant names, [] without
    any phase-1 plan (no grid)."""
    name, text = problem.stem, strip_front(problem.read_text())
    th = threat(text)

    def pts(kind):
        ps = [plan_point(f, th) for f in plans.glob(f"{name}-{kind}-s*.plan")]
        return [(p[1], p[2]) for p in ps if p]

    pt, pc = pts("time"), pts("cost")
    if not pt and not pc:
        return []
    pt, pc = pt or pc, pc or pt
    mT, cT = min(pt)
    cC, mC = min((c, m) for m, c in pc)
    dT, dC = max(mC - mT, 0) or 1, max(cT - cC, 0) or 1
    grid = dict(instance=name, time_best=[mT, cT], cost_best=[mC, cC], dT=dT, dC=dC, weights={}, caps=[])
    out.mkdir(parents=True, exist_ok=True)
    names = []
    for k in range(1, 10):
        a, b = k * dC, (10 - k) * dT
        g = math.gcd(a, b)
        a, b = a // g, b // g
        grid["weights"][f"w{k:02d}"] = [a, b]
        (out / f"{name}-w{k:02d}.pddl").write_text(
            with_metric(text, f"minimize (+ (* {a} (total-time)) (* {b} (total-cost)))"))
        names.append(f"{name}-w{k:02d}")
    for B in sorted({cC + (k * (cT - cC)) // 10 for k in range(1, 10)}) if cT > cC else []:
        t = with_metric(text, "minimize (total-time)")
        t, n = GOAL_END.subn(rf"\1\n         (<= (total-cost) {B})", t)
        assert n == 1
        grid["caps"].append(B)
        (out / f"{name}-cap{B}.pddl").write_text(t)
        names.append(f"{name}-cap{B}")
    (out / f"{name}.grid.json").write_text(json.dumps(grid, indent=1) + "\n")
    return names


def optic_plans(log, plans):
    """Split OPTIC's anytime stream (one log per run) into plans/<variant>-s1.<k>.plan."""
    plans.mkdir(parents=True, exist_ok=True)
    stem = log.stem  # <variant>-s1
    out, k, cur = [], 0, None

    def flush():
        nonlocal cur
        if cur and cur["lines"]:
            p = plans / f"{stem}.{cur['k']}.plan"
            p.write_text(f"; OPTIC {stem} plan {cur['k']}\n; Metric {cur['metric']}\n; Time {cur.get('time', '')}\n"
                         + "\n".join(cur["lines"]) + "\n")
            out.append(p)
        cur = None

    for line in log.read_text(errors="replace").splitlines():
        m = re.match(r"^; Plan found with metric ([-\d.]+)", line)
        if m:
            flush()
            k += 1
            cur = dict(k=k, metric=m.group(1), lines=[])
            continue
        if cur is None:
            continue
        m = re.match(r"^; Time ([\d.]+)", line)
        if m:
            cur["time"] = m.group(1)
        elif LINE.match(line):
            t, a, d = LINE.match(line).groups()
            cur["lines"].append(f"{t}: ({a.strip()}) [{d}]")
        elif cur["lines"] and not line.startswith(";"):
            flush()
    flush()
    return out


def lpg_plans(raw, plans):
    """Rewrite LPG-td's <variant>-s<seed>_<k>.SOL files as plans/<variant>-s<seed>.<k>.plan (IPC)."""
    plans.mkdir(parents=True, exist_ok=True)
    out = []
    for sol in sorted(raw.glob("*.SOL")):
        m = re.match(r"^(.*)-s(\d+)_(\d+)$", sol.stem)
        if not m:
            continue
        v, seed, k = m.group(1), m.group(2), int(m.group(3))
        text = sol.read_text(errors="replace")
        hdr = [l for l in text.splitlines() if l.startswith(";")]
        lines = sorted(((float(t), f"{float(t):.4f}: ({a.lower().strip()}) [{float(d):.4f}]")
                        for t, a, d in (LINE.match(l).groups() for l in text.splitlines() if LINE.match(l))),
                       key=lambda x: x[0])
        p = plans / f"{v}-s{seed}.{k}.plan"
        p.write_text("\n".join(hdr) + "\n" + "\n".join(l for _, l in lines) + "\n")
        out.append(p)
    return out
