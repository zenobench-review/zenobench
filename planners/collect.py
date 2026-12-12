#!/usr/bin/env python3
"""Score the calibration runs and write the calibration table (step 7).

    python3 collect.py BUNDLE OUT [OUT ...] --score SCORE_FRONT_PY --results DIR [--retimed]
                       [--planners lpg,dae] [--seed S]

OUT: the run.py output folders brought back from the pods (each holds raw/, val/, env.txt, bench.tsv).
For each instance and planner, the plans VAL accepts, from every variant and seed, are pooled into
one run: their points (floor(makespan), cost) are scored by score_front.py against the certified
front. An instance is *solved* by a planner when the pooled plans reach every exact point (design
decision 5). Plans VAL rejects are counted and left out. With --retimed the plans and verdicts are
those of retime.py (OUT/retimed, OUT/val-retimed): the same actions, with exact times. Panino's plans are
re-timed when pod/panino.py writes them, and so are Kairos's (pod/kairos.py) and MO-DaE_YAHSP's (pod/dae.py): for
those three, raw/ and val/ are read in both modes. --planners scores only those planners; --seed S pools only the
runs and plans of seed S (a plan's file name ends in -sS.K.plan), for the spread across seeds of the planners run
with several (LPG-td and MO-DaE_YAHSP, seeds 1 to 3); the others have seed 1 only.

DIR/runs.tsv        one row per planner run (exit status, wall and CPU seconds, peak memory, plans)
DIR/instances.tsv   one row per instance and planner (plans, valid, reached, solved, hv, eps, igd+,
                    impossible: points better than the exact front, which no valid plan can have); an instance
                    without a front in BUNDLE/fronts (the open part of an eval_bundle.py bundle) has its plans
                    counted and its score columns empty, and stays out of summary.md
DIR/summary.md      per family and size s: instances solved by each planner and by both, mean hv
DIR/pods.md         each pod's CPU and its seeded LPG-td bench
"""
import argparse
import csv
import json
import re
import statistics
import subprocess
import sys
import tempfile
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mzt  # noqa: E402

RUNNER = re.compile(r"; RUNNER exit=(\S+) wall=(\S+) user=(\S+) sys=(\S+) maxrss_kb=(\S+) limit=(\S+) start=(\S+)")
PLANNERS = ("lpg", "optic", "panino", "kairos", "dae")
NAMES = {"lpg": "LPG-td", "optic": "OPTIC", "panino": "Panino", "kairos": "Kairos", "dae": "MO-DaE_YAHSP"}
# pod/panino.py, kairos.py and dae.py write their plans already re-timed: raw/ and val/ are the re-timed ones
BORN_RETIMED = {"panino", "kairos", "dae"}


def read_tsv(path):
    with open(path, encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def write_tsv(path, rows):
    cols = list(rows[0]) if rows else []
    path.write_text("\t".join(cols) + "\n" + "".join("\t".join(str(r[c]) for c in cols) + "\n" for r in rows))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("bundle", type=Path)
    ap.add_argument("outs", type=Path, nargs="+")
    ap.add_argument("--score", required=True)
    ap.add_argument("--results", type=Path, required=True)
    ap.add_argument("--retimed", action="store_true", help="score the plans re-timed by retime.py")
    ap.add_argument("--planners", default=",".join(PLANNERS), help="comma-separated, of " + ", ".join(PLANNERS))
    ap.add_argument("--seed", help="pool only this seed's runs and plans")
    a = ap.parse_args()
    planners = a.planners.split(",")
    if set(planners) - set(PLANNERS):
        sys.exit(f"collect: unknown planners {sorted(set(planners) - set(PLANNERS))}")
    a.results.mkdir(parents=True, exist_ok=True)
    inst = {r["id"]: r for r in read_tsv(a.bundle / "instances.tsv")}

    runs, rows = [], []
    for iid, meta in inst.items():
        threat = mzt.threat((a.bundle / "problems" / f"{iid}.pddl").read_text())
        front = a.bundle / "fronts" / f"{iid}.front"
        for planner in planners:
            homes = [o for o in a.outs if (o / "raw" / planner / iid).is_dir()]
            if not homes:
                continue
            o = homes[0]
            raw = o / "raw" / planner / iid
            first = len(runs)
            for log in sorted(raw.glob("*.log")):
                m = RUNNER.search(log.read_text(errors="replace")[-600:])
                if not m or (a.seed and log.stem.rsplit("-s", 1)[1] != a.seed):
                    continue
                variant = log.stem.rsplit("-s", 1)[0]
                kind = variant[len(iid) + 1:]
                nplans = len(list((raw / "plans").glob(f"{log.stem}.*.plan")))
                runs.append(dict(id=iid, planner=planner, variant=kind, seed=log.stem.rsplit("-s", 1)[1],
                                 phase=1 if kind in ("time", "cost", "cheap") else 2, exit=m[1], wall=m[2], cpu=round(float(m[3]) + float(m[4]), 3),
                                 maxrss_mib=round(int(m[5]) / 1024, 1), plans=nplans))
            retimed = a.retimed and planner not in BORN_RETIMED
            vt = o / ("val-retimed" if retimed else "val") / planner / f"{iid}.tsv"
            val = {r["plan"]: r["val"] for r in read_tsv(vt)} if vt.exists() else {}
            plans = (o / "retimed" / planner / iid) if retimed else (raw / "plans")
            pts, valid, invalid, unchecked = set(), 0, 0, 0
            for p in sorted(plans.glob("*.plan")):
                if a.seed and p.name.rsplit("-s", 1)[1].split(".")[0] != a.seed:
                    continue
                v = val.get(p.name)
                if v is None:
                    unchecked += 1
                    continue
                if v != "valid":
                    invalid += 1
                    continue
                valid += 1
                q = mzt.plan_point(p, threat)
                if q:
                    pts.add((q[2], q[1]))
            score = dict(found=0, hv=0.0, eps="", igd_plus="", impossible=[])
            if not front.exists():  # an open instance (eval_bundle.py): its plans are counted, never scored
                score = dict(found="", hv="", eps="", igd_plus="", impossible=[])
            elif pts:
                with tempfile.NamedTemporaryFile("w", suffix=".run", delete=False) as f:
                    f.write("".join(f"{c} {m}\n" for c, m in sorted(pts)))
                r = subprocess.run([sys.executable, a.score, str(front), f.name, "--json"], capture_output=True, text=True)
                Path(f.name).unlink()
                score = json.loads(r.stdout.strip().splitlines()[-1])
            k = int(meta["k"]) if meta["k"] != "" else ""
            rows.append(dict(id=iid, family=meta["family"], s=meta["s"], scale=meta["scale"], k=k, planner=planner,
                             part=meta.get("part", ""), band=meta.get("band", ""),
                             plans=valid + invalid + unchecked, valid=valid, invalid=invalid, unchecked=unchecked,
                             points=len(pts), reached=score["found"], solved=int(score["found"] == k) if k != "" else "",
                             hv=score["hv"] if score["hv"] == "" else round(score["hv"], 4),
                             eps=score["eps"] if score["eps"] == "" else round(score["eps"], 4),
                             igd_plus=score["igd_plus"] if score["igd_plus"] == "" else round(score["igd_plus"], 4),
                             impossible=len(score.get("impossible", [])),
                             phase2=int(any(x["phase"] == 2 for x in runs[first:]))))
    write_tsv(a.results / "runs.tsv", runs)
    write_tsv(a.results / "instances.tsv", rows)

    by = defaultdict(lambda: defaultdict(list))
    for r in rows:
        if r["k"] != "":  # the summary scores certified instances only
            by[(r["family"], int(r["s"]))][r["planner"]].append(r)
    present = [p for p in planners if any(r["planner"] == p for r in rows)]
    lines = ["| family | s | instances | " + " | ".join(f"{NAMES[p]} solved" for p in present) + " | any solved | all solved | "
             + " | ".join(f"{NAMES[p]} hv" for p in present) + " |", "|---" * (5 + 2 * len(present)) + "|"]
    for (fam, s), d in sorted(by.items()):
        ids = {r["id"] for rs in d.values() for r in rs}
        sol = {p: {r["id"] for r in d.get(p, []) if r["solved"]} for p in present}
        hv = {p: (f"{statistics.mean(r['hv'] for r in d[p]):.3f}" if d.get(p) else "–") for p in present}
        anyp, allp = set().union(*sol.values()), set.intersection(*sol.values()) if sol else set()
        lines.append(f"| {fam} | {s} | {len(ids)} | " + " | ".join(str(len(sol[p])) for p in present)
                     + f" | {len(anyp)} | {len(allp)} | " + " | ".join(hv[p] for p in present) + " |")
    (a.results / "summary.md").write_text("\n".join(lines) + "\n")

    pods = []
    for o in a.outs:
        if (o / "pods.tsv").exists():  # a merged folder (runs/eval-dae2/merge.py) lists the pods its runs come from
            pods += [f"| {r['pod']} | {r['cpu']} | {r['bench'] or '–'} |" for r in read_tsv(o / "pods.tsv")]
            continue
        # A folder pulled as runs/NAME/out is named by its pod; Panino pods keep their CPU line in pod-logs.txt.
        name = o.parent.name if o.name == "out" else o.name
        env = "".join(p.read_text(errors="replace") for p in (o / "env.txt", o.parent / "pod-logs.txt") if p.exists())
        cpu = next((l.split(":", 1)[1].strip() for l in env.splitlines() if l.strip().startswith("Model name")), "?")
        bench = read_tsv(o / "bench.tsv") if (o / "bench.tsv").exists() else []
        med = statistics.median(float(b["cpu_s"]) for b in bench) if bench else None
        pods.append(f"| {name} | {cpu} | {med if med is not None else '–'} |")
    (a.results / "pods.md").write_text("| pod | CPU | bench median CPU s |\n|---|---|---|\n" + "\n".join(pods) + "\n")
    print(f"{len(runs)} runs, {len(rows)} instance-planner rows; {sum(r['invalid'] for r in rows)} plans rejected by VAL; "
          f"{sum(int(r['impossible']) for r in rows)} impossible points")


if __name__ == "__main__":
    main()
