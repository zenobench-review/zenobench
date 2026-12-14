#!/usr/bin/env python3
"""Score the greedy scheduler on the suite, as collect.py scores the planners: a reference row for the evaluation.

    python3 greedy_eval.py SUITE BUNDLE --greedy GREEDY --score SCORE_FRONT_PY --results DIR [--workers W]

SUITE is the benchmark (benchmark/), BUNDLE its eval_bundle.py bundle (fronts/ID.front), GREEDY the binary of
SUITE/build.json's `greedy` sha256. The greedy runs on the instances where the build ran it (SUITE/extra.tsv's greedy_status "ok": symmetric,
at most 10^8 multisets), with the build's 60 s timeout and pool/extra.py's own call, so its front is the one the
descriptors count: greedy_points and greedy_missed must come out equal, and every greedy point must be weakly
dominated by the certified front (it is a plan), or the script stops. Its front is scored by score_front.py against
the certified front, as collect.py scores a planner's pooled plans: solved when it reaches every exact point.

DIR/instances.tsv   one row per instance: collect.py's columns (planner "greedy"), then the greedy's seconds
Python 3.11 or later, standard library only.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import importlib.util
import json
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("suite_extra", HERE.parent / "pool" / "extra.py")
assert _spec and _spec.loader
extra = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(extra)
TIMEOUT = 60.0  # build.py's --greedy-timeout


def read_tsv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("suite", type=Path)
    ap.add_argument("bundle", type=Path)
    ap.add_argument("--greedy", required=True)
    ap.add_argument("--score", required=True)
    ap.add_argument("--results", type=Path, required=True)
    ap.add_argument("--workers", type=int, default=4)
    a = ap.parse_args()
    want = json.loads((a.suite / "build.json").read_text(encoding="utf-8"))["binaries_sha256"]["greedy"]
    if (got := hashlib.sha256(Path(a.greedy).read_bytes()).hexdigest()) != want:
        sys.exit(f"greedy_eval: {a.greedy} has sha256 {got}, not the build's {want}")
    index = {r["id"]: r for r in read_tsv(a.suite / "index.tsv")}
    ext = {r["id"]: r for r in read_tsv(a.suite / "extra.tsv")}
    meta = {r["id"]: r for r in read_tsv(a.bundle / "instances.tsv")}
    ids = [i for i in meta if ext[i]["greedy_status"] == "ok"]

    def one(iid: str) -> dict[str, Any]:
        start = time.monotonic()
        status, pts = extra.greedy(a.suite, index[iid], a.greedy, TIMEOUT)
        seconds = round(time.monotonic() - start, 3)
        front_file = a.bundle / "fronts" / f"{iid}.front"
        front = {tuple(int(x) for x in line.split()) for line in front_file.read_text().splitlines() if line.strip()}
        e = ext[iid]
        unsound = sum(1 for c, m in pts if not any(fc <= c and fm <= m for fc, fm in front))
        if status != "ok" or (len(pts), len(front - set(pts)), unsound) != (
                int(e["greedy_points"]), int(e["greedy_missed"]), 0):
            sys.exit(f"greedy_eval: {iid}: {status}, {len(pts)} points, {len(front - set(pts))} missed, {unsound} "
                     f"unsound; extra.tsv says {e['greedy_points']}, {e['greedy_missed']}, {e['greedy_unsound']}")
        with tempfile.NamedTemporaryFile("w", suffix=".run", delete=False) as f:
            f.write("".join(f"{c} {m}\n" for c, m in pts))
        r = subprocess.run([sys.executable, a.score, str(front_file), f.name, "--json"], capture_output=True, text=True,
                           check=True)
        Path(f.name).unlink()
        s = json.loads(r.stdout.strip().splitlines()[-1])
        m, k = meta[iid], int(meta[iid]["k"])
        return dict(id=iid, family=m["family"], s=m["s"], scale=m["scale"], k=k, planner="greedy", part=m["part"],
                    band=m["band"], plans=len(pts), valid=len(pts), invalid=0, unchecked=0, points=len(pts),
                    reached=s["found"], solved=int(s["found"] == k), hv=round(s["hv"], 4), eps=round(s["eps"], 4),
                    igd_plus=round(s["igd_plus"], 4), impossible=len(s.get("impossible", [])), phase2=0,
                    seconds=seconds)

    with ThreadPoolExecutor(a.workers) as ex:
        rows = list(ex.map(one, ids))
    a.results.mkdir(parents=True, exist_ok=True)
    cols = list(rows[0])
    (a.results / "instances.tsv").write_text("\t".join(cols) + "\n" + "".join(
        "\t".join(str(r[c]) for c in cols) + "\n" for r in rows), encoding="utf-8")
    print(f"greedy_eval: {len(rows)} instances, {sum(r['solved'] for r in rows)} solved, "
          f"{sum(r['impossible'] for r in rows)} impossible points; every count equals extra.tsv's")
    return 0


if __name__ == "__main__":
    sys.exit(main())
