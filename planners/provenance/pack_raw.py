#!/usr/bin/env python3
"""Pack the planner runs scored in planners/results into one archive that collect.py, handover_points.py and
planner_points.py read as they read the pods' output folders.

    python3 pack_raw.py OUT [OUT ...] --pack PACK.tar.xz      (OUT: the folders of runs/eval-slow/outs.sh, in order)

What each run.py output folder becomes (folder K of the list, renamed part-KK so that no pod name is kept):
  raw/<planner>/<id>/plans/*.plan          every plan, unchanged
  raw/<planner>/<id>/<run>.log             the run's last line only, `; RUNNER exit= wall= user= sys= maxrss_kb=
                                           limit= start= cmd=` (exit status, times, memory, command); the planner's
                                           own output above it is dropped (it is 7 GB, and nothing is scored from it)
  val/, val-printed/, val-retimed/         VAL's verdicts, unchanged
  retimed/<planner>/<id>/*                 retime.py's plans, unchanged
  bench.tsv                                the seeded LPG-td bench of the pod, unchanged
Dropped: env.txt and pod-logs.txt (host names, CPU listings; pods.md, committed, has what the paper uses), fused/,
problems/ (the bundle's, rebuilt by eval_bundle.py). The list order is kept (collect.py takes the first folder that
holds an instance and planner), so scoring the unpacked parts in order gives planners/results again: check with
`verify_raw.sh`. Writes PACK and PACK.sha256; prints counts. Committed in parts under 15 MB:
`split -b 12000000 -a 2 -d PACK PACK.part-` (verify_raw.sh joins them).
"""

from __future__ import annotations

import argparse
import hashlib
import io
import tarfile
import time
from pathlib import Path

KEEP_DIRS = ("val", "val-printed", "val-retimed", "retimed")


def add_bytes(tar: tarfile.TarFile, name: str, data: bytes) -> None:
    info = tarfile.TarInfo(name)
    info.size = len(data)
    info.mtime = 0
    info.mode = 0o644
    tar.addfile(info, io.BytesIO(data))


def add_file(tar: tarfile.TarFile, path: Path, name: str) -> None:
    add_bytes(tar, name, path.read_bytes())


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("outs", nargs="+", type=Path)
    ap.add_argument("--pack", required=True, type=Path)
    a = ap.parse_args()
    counts = {"parts": 0, "plans": 0, "logs": 0, "verdict files": 0, "retimed": 0}
    with tarfile.open(a.pack, "w:xz", preset=6) as tar:
        order = []
        for k, out in enumerate(a.outs):
            part = f"raw-v1/part-{k:02d}"
            order.append(f"part-{k:02d}")
            counts["parts"] += 1
            for f in sorted((out / "raw").rglob("*")):
                if not f.is_file():
                    continue
                rel = f.relative_to(out)
                if f.suffix == ".plan" and f.parent.name == "plans":
                    add_file(tar, f, f"{part}/{rel}")
                    counts["plans"] += 1
                elif f.suffix == ".log":
                    lines = f.read_bytes().rstrip(b"\n").split(b"\n")
                    runner = [ln for ln in lines if ln.startswith(b"; RUNNER ")]
                    add_bytes(tar, f"{part}/{rel}", (runner[-1] + b"\n") if runner else b"")
                    counts["logs"] += 1
            for d in KEEP_DIRS:
                for f in sorted((out / d).rglob("*")) if (out / d).is_dir() else []:
                    if f.is_file():
                        add_file(tar, f, f"{part}/{f.relative_to(out)}")
                        counts["retimed" if d == "retimed" else "verdict files"] += 1
            if (out / "bench.tsv").exists():
                add_file(tar, out / "bench.tsv", f"{part}/bench.tsv")
        add_bytes(tar, "raw-v1/ORDER", ("\n".join(order) + "\n").encode())
    h = hashlib.sha256(a.pack.read_bytes()).hexdigest()
    a.pack.with_suffix(a.pack.suffix + ".sha256").write_text(f"{h}  {a.pack.name}\n")
    print(f"pack: {a.pack.stat().st_size / 2**20:.1f} MiB, " + ", ".join(f"{v} {k}" for k, v in counts.items()))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
