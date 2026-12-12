#!/usr/bin/env python3
"""Select the calibration instances from the development pool and write the bundle the pods run.

    python3 bundle.py DEV_ROOT BUNDLE --zeno ZENO --domain DOMAIN [--ladder STEP ...]

Selection (nothing here reads a suite instance):
  * eligible: a certified instance of a core stratum of the four exact families (exact verdict,
    family confirmed, zeno check and the Lean zeno-check accept), not listed in
    DEV_ROOT/shared-with-suite.txt (equal in content to a suite instance, build_pool.py disjoint);
  * ladder: s = 2t - p in LADDER, or the steps given with --ladder: an integer s, or a range LO-HI
    (used above s = 40, where the draws are too sparse for every s to occur at every scale);
  * per (family, s, duration scale d1, d2, d3): the first eligible instance in seed order (the
    64-bit draw seed). A step with no eligible instance at some scale is left out.
Three instances of mid-ladder size are marked bench = 1: run.py bench times a seeded LPG-td run on
them, one at a time, on each pod before the planner runs.

Bundle: domain.pddl (the solver's domain, with its route predicate),
problems/<id>.pddl (`zeno pddl --no-front`, the instance's own arguments), fronts/<id>.front (the
certified front, `cost makespan` lines, for score_front.py), instances.tsv.
"""
import argparse
import csv
import json
import shutil
import subprocess
import sys
from pathlib import Path

FAMILIES = ("symmetric-line", "symmetric-clusters", "asymmetric-beyond-goal", "asymmetric-off-centre-line")
LADDER = (2, 3, 4, 5, 6, 7, 8, 10, 12, 14, 16, 19, 22, 26, 30, 35, 40)
SCALES = ("d1", "d2", "d3")
BENCH = {("symmetric-line", 12, "d1"), ("asymmetric-beyond-goal", 12, "d1"), ("symmetric-clusters", 16, "d2")}


def read_tsv(path):
    with open(path, encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("dev", type=Path)
    ap.add_argument("bundle", type=Path)
    ap.add_argument("--zeno", required=True)
    ap.add_argument("--domain", type=Path, required=True)
    ap.add_argument("--ladder", nargs="*", help="steps: s or LO-HI (default: LADDER)")
    a = ap.parse_args()
    steps = [tuple(int(x) for x in st.split("-")) if "-" in st else (int(st), int(st)) for st in a.ladder] if a.ladder \
        else [(s, s) for s in LADDER]
    step_of = lambda s: next((f"{lo}-{hi}" if lo != hi else str(lo) for lo, hi in steps if lo <= s <= hi), None)  # noqa: E731

    shared = set((a.dev / "shared-with-suite.txt").read_text().split())
    cells = {}
    for r in sorted(read_tsv(a.dev / "index.tsv"), key=lambda r: int(r["seed"])):
        s, scale = 2 * int(r["t"]) - int(r["p"]), r["stratum"].split(".")[2]
        if (r["regime"] in FAMILIES and r.get("purpose", "core") == "core" and r["id"] not in shared
                and step_of(s) and scale in SCALES):
            cells.setdefault((r["regime"], step_of(s), scale), []).append(r)
    # Walk each cell in seed order. The development pool need not be described in full: the first
    # certified candidate is the same whether or not the later ones are described, but every earlier
    # candidate must be. A candidate without a record stops its cell and is listed as needed.
    picks, need = {}, []
    for key, rows in cells.items():
        for r in rows:
            p = a.dev / "describe" / f"{r['id']}.json"
            if not p.exists():
                need.append(r["id"])
                break
            d = json.loads(p.read_text())
            cert = d.get("certificate") or {}
            if (d.get("verdict") == "exact" and str(d.get("regime_confirmed")).lower() in ("yes", "true")
                    and (cert.get("cpp_check") or {}).get("verdict") == "accepted"
                    and (cert.get("lean_check") or {}).get("verdict") == "accepted"):
                picks[key] = (r, d)
                break
    if need:
        (a.bundle.parent / f"{a.bundle.name}.need").write_text("\n".join(need) + "\n")
        print(f"{len(picks)} cells picked; {len(need)} candidates to describe first, listed in {a.bundle.name}.need")
        sys.exit(2)

    a.bundle.mkdir(parents=True, exist_ok=True)
    for sub in ("problems", "fronts"):
        (a.bundle / sub).mkdir(exist_ok=True)
    shutil.copy(a.domain, a.bundle / "domain.pddl")
    rows = []
    for (fam, step, scale), (r, d) in sorted(picks.items(), key=lambda kv: (FAMILIES.index(kv[0][0]), int(kv[0][1].split("-")[0]), kv[0][2])):
        s = 2 * int(r["t"]) - int(r["p"])
        iid = r["id"]
        args = d["zeno_args"]
        inst = args[:args.index("-d")] + ["-d", str(a.dev / r["path"])]
        subprocess.run([a.zeno, "pddl", *inst, "--no-front", "-O", str(a.bundle / "problems" / f"{iid}.pddl")],
                       check=True, capture_output=True)
        stats = json.loads((a.dev / "statsjson" / f"{iid}.json").read_text())
        assert stats["certified"], iid
        front = sorted((p["cost"], p["makespan"]) for p in stats["front"])
        (a.bundle / "fronts" / f"{iid}.front").write_text("".join(f"{c} {m}\n" for c, m in front))
        rows.append(dict(id=iid, family=fam, s=s, scale=scale, n=r["n"], t=r["t"], p=r["p"], k=len(front),
                         seed=r["seed"], stratum=r["stratum"], bench=int((fam, s, scale) in BENCH), step=step))
    cols = list(rows[0])
    (a.bundle / "instances.tsv").write_text("\t".join(cols) + "\n"
                                            + "".join("\t".join(str(r[c]) for c in cols) + "\n" for r in rows))
    print(f"{len(rows)} instances; per family:",
          {f: sum(r["family"] == f for r in rows) for f in FAMILIES}, "bench", sum(r["bench"] for r in rows))
    labels = [f"{lo}-{hi}" if lo != hi else str(lo) for lo, hi in steps]
    missing = [(f, st, sc) for f in FAMILIES for st in labels for sc in SCALES if (f, st, sc) not in picks]
    print(f"{len(missing)} ladder steps without an eligible instance:", missing)


if __name__ == "__main__":
    main()
