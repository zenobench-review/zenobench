#!/usr/bin/env python3
"""Split a calibration bundle into N shards, one per pod, with about the same expected work each.

    python3 shard.py BUNDLE N

Writes BUNDLE-0 ... BUNDLE-(N-1): each has the domain, its instances' problems and fronts, its rows
of instances.tsv, and bench.txt with the bench instances (whose problems every shard carries, so
that every pod times the same runs). Instances are dealt in order of decreasing size s, each to the
shard with the least total s so far: larger instances keep their planners busy longer.
"""
import csv
import shutil
import sys
from pathlib import Path

bundle, n = Path(sys.argv[1]), int(sys.argv[2])
with open(bundle / "instances.tsv", encoding="utf-8") as f:
    rows = list(csv.DictReader(f, delimiter="\t"))
cols = list(rows[0])
bench = [r["id"] for r in rows if r.get("bench") == "1"]
load, shards = [0] * n, [[] for _ in range(n)]
for r in sorted(rows, key=lambda r: -int(r["s"])):
    k = load.index(min(load))
    shards[k].append(r)
    load[k] += int(r["s"])
for k, part in enumerate(shards):
    out = Path(f"{bundle}-{k}")
    if out.exists():
        shutil.rmtree(out)
    (out / "problems").mkdir(parents=True)
    (out / "fronts").mkdir()
    shutil.copy(bundle / "domain.pddl", out / "domain.pddl")
    for iid in {r["id"] for r in part} | set(bench):
        shutil.copy(bundle / "problems" / f"{iid}.pddl", out / "problems")
    for r in part:
        shutil.copy(bundle / "fronts" / f"{r['id']}.front", out / "fronts")
    (out / "instances.tsv").write_text("\t".join(cols) + "\n" + "".join("\t".join(r[c] for c in cols) + "\n" for r in part))
    (out / "bench.txt").write_text("\n".join(bench) + "\n")
    print(f"{out.name}: {len(part)} instances, total s {load[k]}")
