#!/usr/bin/env python3
"""Add the hand-over annotation of a family to a built suite.

    python3 annotate_handover.py SUITE --family FAMILY --zeno ZENO --front ZENO_FRONT [--workers W]

Fails, writing nothing past the hand-over run, if a run fails or the Lean checker disagrees. Prints counts.
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE / "pool"))
import build  # noqa: E402
from handover import REGIMES  # noqa: E402


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("suite", type=Path)
    ap.add_argument("--family", required=True, choices=REGIMES)
    ap.add_argument("--zeno", required=True, type=Path)
    ap.add_argument("--front", required=True, type=Path)
    ap.add_argument("--workers", type=int, default=6)
    a = ap.parse_args()
    suite = a.suite.resolve()
    binaries = {"zeno": build.sha256_file(a.zeno), "zeno-front": build.sha256_file(a.front)}
    if a.family == "asymmetric-between-hubs":
        solver = json.loads((HERE / "pool" / "second-pass.json").read_text(encoding="utf-8"))["solver"]
        if (binaries["zeno"], binaries["zeno-front"]) != (solver["zeno_sha256"], solver["zeno_front_sha256"]):
            sys.exit("annotate_handover: ZENO or ZENO_FRONT is not the second pass's (pool/second-pass.json)")
    limits = json.loads((suite / "limits.json").read_text(encoding="utf-8"))
    shim = suite / ".bin" / "zeno-front-handover"
    shim.write_text(f'#!/bin/sh\nexec "{sys.executable}" -I "{HERE / "pool" / "memwrap.py"}" "{a.front.resolve()}" "$@"\n',
                    encoding="utf-8")
    shim.chmod(0o755)
    with tempfile.TemporaryDirectory() as tmp:
        env = dict(os.environ, MEMWRAP_GIB=str(limits["memory_gib"]), MEMWRAP_LOG=str(Path(tmp) / "memwrap.log"))
        run = subprocess.run([sys.executable, str(HERE / "pool" / "handover.py"), str(suite), "--zeno", str(a.zeno),
                              "--front", str(shim), "--workers", str(a.workers), "--lean-sample", "100000",
                              "--only", a.family], env=env)
    shim.unlink()
    nh = [r for r in build.bp.read_tsv(suite / "nh.tsv")]
    index = {r["id"]: r for r in build.bp.read_tsv(suite / "index.tsv")}
    mine = [r for r in nh if index[r["id"]]["regime"] == a.family]
    status, lean = Counter(r["nh_status"] for r in mine), Counter(r["nh_lean"] for r in mine)
    if run.returncode or set(status) != {"ok"} or set(lean) != {"match"}:
        sys.exit(f"annotate_handover: handover.py exit {run.returncode}; status {dict(status)}, Lean {dict(lean)}")
    subprocess.run([sys.executable, str(HERE / "pool" / "extra.py"), str(suite), "--zeno", str(a.zeno),
                    "--greedy", "-", "--nh-only"], check=True)
    b = json.loads((suite / "build.json").read_text(encoding="utf-8"))
    b[f"handover_{a.family}"] = {
        "comment": f"the front without hand-over of {a.family}'s certified instances, added after the release "
                   "(decision, 8 Dec 2026): Theorem 5.17(b) needs p <= t and (H), checked on each instance, and no "
                   "alignment; nh.tsv, nh/, nh-check.json (its `parts`) and extra.tsv's hand-over columns; no "
                   "instance, front or other descriptor changed",
        "binaries_sha256": binaries,
        "tools_sha256": {p: build.sha256_file(HERE / p) for p in
                         ("annotate_handover.py", "pool/handover.py", "pool/extra.py", "pool/memwrap.py")},
        "limits": limits, "instances": len(mine), "lean": dict(lean),
        "needs_handover": dict(Counter(r["needs_handover"] for r in mine)),
        "date": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")}
    (suite / "build.json").write_text(json.dumps(b, indent=1) + "\n", encoding="utf-8")
    files = build.listed_files(suite)
    leaks = [p for p in files if any(f.search(p.read_bytes().decode("utf-8", "replace")) for f in build.FORBIDDEN)]
    if leaks:
        sys.exit(f"annotate_handover: {len(leaks)} files would identify the authors, e.g. "
                 f"{[str(p.relative_to(suite)) for p in leaks[:3]]}")
    (suite / "MANIFEST.sha256").write_text("".join(f"{build.sha256_file(p)}  {p.relative_to(suite)}\n" for p in files),
                                           encoding="utf-8")
    print(f"annotate_handover: {a.family}: {len(mine)} instances, Lean {dict(lean)}, needs a hand-over "
          f"{dict(Counter(r['needs_handover'] for r in mine))}; manifest {len(files)} files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
