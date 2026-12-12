#!/usr/bin/env python3
"""Re-time every plan of the calibration in exact decimal arithmetic, then validate it with VAL.

    python3 retime.py OUT [OUT ...] --domain DOMAIN --validate VALIDATE --tool RETIME_PLAN_PY [--jobs 4]

The rule is the solver's bench/tools/retime_plan.py, passed as --tool. Why: LPG-td
prints its times in single precision, so above 8192 time units an action can be printed before the flight it
depends on has ended, and above 16384 one instant's actions can be printed in inverted order. The actions are
right; their printed times are not. A plane and a person are the only resources of the domain
(suite/clock-encoding.md), so the plane's and the person's 0.001 separations are the only ones a plan needs.

For OUT/raw/PLANNER/ID/plans/X.plan writes OUT/retimed/PLANNER/ID/X.plan and the verdict to
OUT/val-retimed/PLANNER/ID.tsv (plan, val; shift: the largest raise of a start, in time units;
reordered: 1 when the order differs from the printed one). Panino's, Kairos's and MO-DaE_YAHSP's plans are skipped:
pod/panino.py, kairos.py and dae.py write them already re-timed, and collect.py reads them as written (a second
re-timing can fail: their 0.001 separations add up).
"""
import argparse
import importlib.util
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

RETIME = None  # bench/tools/retime_plan.py's retime(text, problem), loaded from --tool
BORN_RETIMED = {"panino", "kairos", "dae"}  # written re-timed by pod/panino.py, kairos.py, dae.py


def load_tool(path):
    spec = importlib.util.spec_from_file_location("retime_plan", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.retime


def check(job):
    validate, domain, problem, src, dst = job
    lines, shift, reordered = RETIME(src.read_text(errors="replace"), problem.read_text())
    dst.write_text("\n".join(lines) + "\n")
    r = subprocess.run([validate, "-t", "0.001", str(domain), str(problem), str(dst)],
                       capture_output=True, text=True, timeout=600)
    return src.name, "valid" if "Plan valid" in r.stdout else "invalid", shift, int(reordered)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("outs", type=Path, nargs="+")
    ap.add_argument("--domain", type=Path, required=True)
    ap.add_argument("--validate", required=True)
    ap.add_argument("--tool", required=True, help="solver bench/tools/retime_plan.py")
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    global RETIME
    RETIME = load_tool(a.tool)
    for o in a.outs:
        o = o.resolve()
        for raw in sorted((o / "raw").glob("*/*")):
            planner, iid = raw.parent.name, raw.name
            if planner in BORN_RETIMED:
                continue
            target = o / "val-retimed" / planner / f"{iid}.tsv"
            plans = sorted((raw / "plans").glob("*.plan"))
            if target.exists() and len(target.read_text().splitlines()) == len(plans) + 1:
                continue
            dst = o / "retimed" / planner / iid
            dst.mkdir(parents=True, exist_ok=True)
            jobs = []
            for p in plans:
                variant = p.name.rsplit(".", 2)[0].rsplit("-s", 1)[0]
                jobs.append((a.validate, a.domain, o / "problems" / planner / f"{variant}.pddl", p, dst / p.name))
            with ThreadPoolExecutor(max_workers=a.jobs) as pool:
                rows = list(pool.map(check, jobs))
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text("plan\tval\tshift\treordered\n" + "".join(f"{n}\t{v}\t{s}\t{r}\n" for n, v, s, r in rows))
        print(f"{o.parent.name}: done", flush=True)


if __name__ == "__main__":
    main()
