#!/usr/bin/env python3
"""Count exact front points present in ANY generation's archive of a run.

usage: anygen.py <run-dir> <front.txt>
Reads <run-dir>/arch.tar.gz (files arch.N: 'obj1 feasible obj2 feasible' per line).
These are the planner's own objective values, not replayed plans. obj1 is the makespan
plus a tie-break term smaller than 1, so it is floored (durations are integers here).
"""
import math, pathlib, sys, tarfile

run = pathlib.Path(sys.argv[1])
front = {tuple(float(x) for x in l.split()) for l in pathlib.Path(sys.argv[2]).read_text().splitlines() if l.strip()}
seen, first, ngen = set(), {}, 0
with tarfile.open(run / "arch.tar.gz") as tar:
    for m in tar.getmembers():
        if not m.isfile() or not pathlib.Path(m.name).name.startswith("arch."):
            continue
        gen = int(m.name.rsplit(".", 1)[1])
        ngen = max(ngen, gen)
        for line in tar.extractfile(m).read().decode().splitlines():
            p = line.split()
            if len(p) >= 4 and p[1] == "1" and p[3] == "1":
                pt = (float(math.floor(float(p[0]))), float(p[2]))
                seen.add(pt)
                if pt in front:
                    first[pt] = min(first.get(pt, gen), gen)
hits = sorted(front & seen)
print(f"{run.name}: any-generation hits={len(hits)}/{len(front)} {[(int(a), int(b)) for a, b in hits]} "
      f"(first seen at archive file index {[first[h] for h in hits]}, {ngen + 1} archive files)")
