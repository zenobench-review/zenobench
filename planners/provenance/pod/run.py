#!/usr/bin/env python3
"""Run the calibration's planner jobs on a pod: phase 1 asks each planner for the fastest and the cheapest plan,
phase 2 asks the blind grid placed from the planner's own phase-1 plans (9 weighted sums, up to 9
cost caps), and VAL checks every plan. An instance without any phase-1 plan has no phase 2.

    python3 run.py env    --out O
    python3 run.py bench  --bundle B --out O
    python3 run.py phase1 --bundle B --out O [--jobs P] [--seconds 60] [--planners lpg,optic]
    python3 run.py phase2 --bundle B --out O [...]
    python3 run.py val    --bundle B --out O [--jobs P]
    python3 run.py all    --bundle B --out O [...]          env, bench, phase1, phase2, val
    python3 run.py status --bundle B --out O

B (the bundle, built by ../bundle.py): domain.pddl, instances.tsv, problems/<id>.pddl.
O: problems/<planner>/<variant>.pddl, raw/<planner>/<id>/<variant>-s<seed>.log (and LPG-td's .SOL
files), raw/<planner>/<id>/plans/*.plan, val/<planner>/<id>.tsv, env.txt, bench.tsv.

Every job: the planner in its own session under an address-space limit of 4 GiB, its process group
killed after T s of wall time, its CPU time and peak memory read from wait4; P jobs at a time
(default: one per two vCPUs, about one per physical core). LPG-td also gets -cputime T, -n 100 and
seeds 1..3; OPTIC (deterministic) runs once. The last line of each log records the exit status,
wall and CPU seconds, peak memory and start time; a job whose log has that line is skipped, so a
phase can be resumed. Planner binaries: $PLANNERS (default /opt/planners/bin).
"""
import argparse
import csv
import datetime as dt
import hashlib
import os
import resource
import signal
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mzt  # noqa: E402

BIN = Path(os.environ.get("PLANNERS", "/opt/planners/bin"))
SEEDS = {"lpg": (1, 2, 3), "optic": (1,)}
MEM = 4 * 1024 ** 3


def instances(bundle):
    with open(bundle / "instances.tsv", encoding="utf-8") as f:
        return [r["id"] for r in csv.DictReader(f, delimiter="\t")]


def command(planner, domain, problem, variant, seed, seconds):
    if planner == "lpg":
        return [str(BIN / "lpg"), "-o", str(domain), "-f", str(problem), "-n", "100", "-seed", str(seed),
                "-cputime", str(seconds), "-out", f"{variant}-s{seed}"]
    return [str(BIN / "optic-clp"), str(domain), str(problem)]


def finished(log):
    if not log.exists():
        return False
    with open(log, "rb") as f:
        f.seek(max(0, log.stat().st_size - 4096))
        return b"; RUNNER " in f.read()


def run_job(out, domain, planner, iid, variant, seed, seconds):
    d = out / "raw" / planner / iid
    d.mkdir(parents=True, exist_ok=True)
    log = d / f"{variant}-s{seed}.log"
    if finished(log):
        return "skip"
    problem = out / "problems" / planner / f"{variant}.pddl"
    cmd = command(planner, domain, problem, variant, seed, seconds)
    start = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    rc, wall, ru = limited_run(cmd, d, log, seconds)
    with open(log, "a") as f:
        f.write(f"\n; RUNNER exit={rc} wall={wall:.3f} user={ru.ru_utime:.3f} sys={ru.ru_stime:.3f} "
                f"maxrss_kb={ru.ru_maxrss} limit={seconds} start={start} "
                f"cmd='{' '.join(Path(c).name if c.startswith('/') else c for c in cmd)}'\n")
    return "done"


def limited_run(cmd, cwd, log, seconds, mem=MEM):
    """Run cmd in its own session under RLIMIT_AS = mem (default MEM); SIGKILL its process group after `seconds`
    of wall time. Returns (exit status, 128 + signal when killed; wall seconds; the rusage of the
    planner itself from wait4). timeout(1) is not used: with -s KILL it kills its own process
    group, itself included, before reaping the planner, and the planner's usage is lost."""
    def limits():
        resource.setrlimit(resource.RLIMIT_AS, (mem, mem))

    with open(log, "w") as f:
        t0 = time.monotonic()
        p = subprocess.Popen(cmd, cwd=cwd, stdout=f, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                             preexec_fn=limits, start_new_session=True)
        def kill():
            try:
                os.killpg(p.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass

        timer = threading.Timer(seconds, kill)
        timer.start()
        _, status, ru = os.wait4(p.pid, 0)
        timer.cancel()
        wall = time.monotonic() - t0
        code = -os.WTERMSIG(status) if os.WIFSIGNALED(status) else os.WEXITSTATUS(status)  # Python 3.8
        p.returncode = code  # reaped here, not by Popen
    try:
        os.killpg(p.pid, signal.SIGKILL)  # any child the planner left behind
    except ProcessLookupError:
        pass
    return (128 - code if code < 0 else code), wall, ru


def normalise(out, planner, iid):
    raw = out / "raw" / planner / iid
    plans = raw / "plans"
    if planner == "lpg":
        return len(mzt.lpg_plans(raw, plans))
    return sum(len(mzt.optic_plans(log, plans)) for log in sorted(raw.glob("*.log")))


def run_all(jobs, out, domain, seconds, workers, label):
    t0, n, done = time.time(), len(jobs), 0
    print(f"{label}: {n} jobs, {workers} at a time, {seconds} s each", flush=True)
    with ThreadPoolExecutor(max_workers=workers) as pool:
        for r in pool.map(lambda j: run_job(out, domain, *j, seconds), jobs):
            done += 1
            if done % 50 == 0 or done == n:
                print(f"{label}: {done}/{n} ({time.time() - t0:.0f} s)", flush=True)


def phase1(a):
    jobs = []
    for planner in a.planners:
        for iid in a.ids:
            for v in mzt.phase1_variants(a.bundle / "problems" / f"{iid}.pddl", a.out / "problems" / planner):
                jobs += [(planner, iid, v, s) for s in SEEDS[planner]]
    run_all(jobs, a.out, a.domain, a.seconds, a.jobs, "phase 1")
    for planner in a.planners:
        for iid in a.ids:
            normalise(a.out, planner, iid)


def phase2(a):
    jobs, grids = [], 0
    for planner in a.planners:
        for iid in a.ids:
            plans = a.out / "raw" / planner / iid / "plans"
            names = mzt.phase2_variants(a.bundle / "problems" / f"{iid}.pddl", plans, a.out / "problems" / planner)
            grids += bool(names)
            jobs += [(planner, iid, v, s) for v in names for s in SEEDS[planner]]
    print(f"phase 2: {grids} grids", flush=True)
    run_all(jobs, a.out, a.domain, a.seconds, a.jobs, "phase 2")
    for planner in a.planners:
        for iid in a.ids:
            normalise(a.out, planner, iid)


def validate(job):
    domain, problem, plan = job
    r = subprocess.run([str(BIN / "Validate"), "-t", "0.001", str(domain), str(problem), str(plan)],
                       capture_output=True, text=True, timeout=600)
    return "valid" if "Plan valid" in r.stdout else "invalid"


def val(a):
    for planner in a.planners:
        (a.out / "val" / planner).mkdir(parents=True, exist_ok=True)
        for iid in a.ids:
            target = a.out / "val" / planner / f"{iid}.tsv"
            plans = sorted((a.out / "raw" / planner / iid / "plans").glob("*.plan"))
            if target.exists() and len(target.read_text().splitlines()) == len(plans) + 1:
                continue
            jobs = []
            for p in plans:
                variant = p.name.rsplit(".", 2)[0].rsplit("-s", 1)[0]
                jobs.append((a.domain, a.out / "problems" / planner / f"{variant}.pddl", p))
            with ThreadPoolExecutor(max_workers=a.jobs) as pool:
                verdicts = list(pool.map(validate, jobs))
            target.write_text("plan\tval\n" + "".join(f"{p.name}\t{v}\n" for p, v in zip(plans, verdicts)))
        print(f"val {planner}: done", flush=True)


def sha(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def env(a):
    a.out.mkdir(parents=True, exist_ok=True)
    lines = [f"date {dt.datetime.now(dt.timezone.utc).isoformat()}", f"nproc {os.cpu_count()}"]
    for b in ("optic-clp", "lpg", "Validate"):
        lines.append(f"sha256 {b} {sha(BIN / b)}")
    for c in (["lscpu"], ["uname", "-a"], ["cat", "/sys/fs/cgroup/cpu.max"], ["free", "-g"]):
        r = subprocess.run(c, capture_output=True, text=True)
        lines.append(f"$ {' '.join(c)}\n{r.stdout.strip()}")
    (a.out / "env.txt").write_text("\n".join(lines) + "\n")
    print("\n".join(lines[:5]))


BENCH = """
import time
t = time.process_time(); n = 0
for i in range(2, 600000):
    if all(i % p for p in range(2, int(i ** 0.5) + 1)): n += 1
print(round(time.process_time() - t, 3))
"""


def bench(a):
    """A fixed single-core workload (trial division up to 600,000 in Python), five times, one at a time,
    before the jobs: its CPU seconds compare the pods' cores. A seeded LPG-td run cannot: its first plan
    comes within the timer's resolution and a fixed number of plans is not fixed work."""
    a.out.mkdir(parents=True, exist_ok=True)
    rows = [subprocess.run([sys.executable, "-c", BENCH], capture_output=True, text=True).stdout.strip() for _ in range(5)]
    (a.out / "bench.tsv").write_text("rep\tcpu_s\n" + "".join(f"{k}\t{c}\n" for k, c in enumerate(rows)))
    print("bench", *rows)


def status(a):
    for planner in a.planners:
        logs = list((a.out / "raw" / planner).rglob("*.log"))
        fin = sum(finished(l) for l in logs)
        plans = sum(1 for _ in (a.out / "raw" / planner).rglob("plans/*.plan"))
        vals = list((a.out / "val" / planner).glob("*.tsv")) if (a.out / "val" / planner).exists() else []
        print(f"{planner}: {fin}/{len(logs)} runs finished, {plans} plans, {len(vals)} instances validated")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("cmd", choices=["env", "bench", "phase1", "phase2", "val", "all", "status"])
    ap.add_argument("--bundle", type=Path, default=Path("bundle"))
    ap.add_argument("--out", type=Path, default=Path("out"))
    ap.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) // 2))
    ap.add_argument("--seconds", type=int, default=60)
    ap.add_argument("--planners", default="lpg,optic")
    a = ap.parse_args()
    a.planners = a.planners.split(",")
    a.bundle, a.out = a.bundle.resolve(), a.out.resolve()
    a.domain = a.bundle / "domain.pddl"
    a.ids = instances(a.bundle) if (a.bundle / "instances.tsv").exists() else []
    steps = ["env", "bench", "phase1", "phase2", "val"] if a.cmd == "all" else [a.cmd]
    for s in steps:
        {"env": env, "bench": bench, "phase1": phase1, "phase2": phase2, "val": val, "status": status}[s](a)


if __name__ == "__main__":
    main()
