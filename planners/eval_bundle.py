#!/usr/bin/env python3
"""Write the evaluation bundles the pods run, from a built suite.

    python3 eval_bundle.py SUITE OUT --domain DOMAIN [--shards N] [--ids FILE]

Prints counts only, never an instance id, since it also writes the hidden set's bundles.
"""
import argparse
import csv
import hashlib
import json
import sys
from collections import Counter
from pathlib import Path

BANDS = ((7, "small"), (18, "medium"), (10 ** 9, "large"))  # s <= 7, 8-18, >= 19
# Core-minutes per instance; only the balance between shards depends on them.
COST = {"small": 147, "medium": 144, "large": 124}
COLS = ["id", "family", "s", "scale", "band", "n", "t", "p", "k", "part", "pair", "seed", "stratum", "bench"]


def band(s: int) -> str:
    return next(name for top, name in BANDS if s <= top)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("suite", type=Path)
    ap.add_argument("out", type=Path)
    ap.add_argument("--domain", type=Path, required=True)
    ap.add_argument("--shards", type=int, default=1)
    ap.add_argument("--ids", type=Path)
    a = ap.parse_args()
    only = set(a.ids.read_text().split()) if a.ids else None
    if a.out.exists() and any(a.out.iterdir()):
        sys.exit(f"eval_bundle: {a.out} is not empty")

    manifest = {}
    for line in (a.suite / "MANIFEST.sha256").read_text().splitlines():
        digest, name = line.split(maxsplit=1)
        manifest[name.lstrip("*").removeprefix("./")] = digest

    def read(rel: str) -> bytes:
        data = (a.suite / rel).read_bytes()
        if manifest.get(rel) != hashlib.sha256(data).hexdigest():
            sys.exit(f"eval_bundle: a file does not match MANIFEST.sha256 ({rel.split('/')[0]}/)")
        return data

    index = list(csv.DictReader(read("index.tsv").decode().splitlines(), delimiter="\t"))
    relabelled = {i for i, r in json.loads(read("records.json")).get("second_pass", {}).items()
                  if r.get("second_pass") == "exact"}  # open instances the second pass certified
    rows, problems, fronts = [], {}, {}
    if only is not None and not only <= {r["id"] for r in index}:
        sys.exit("eval_bundle: an id of --ids is not in SUITE")
    for r in index:
        iid = r["id"]
        if only is not None and iid not in only:
            continue
        stats = json.loads(read(f"statsjson/{iid}.json"))
        desc = json.loads(read(f"describe/{iid}.json"))
        cert = desc.get("certificate") or {}
        certified = (stats.get("certified") is True and desc.get("verdict") == "exact"
                     and (cert.get("cpp_check") or {}).get("verdict") == "accepted"
                     and (cert.get("lean_check") or {}).get("verdict") == "accepted")
        if certified != (r["part"] != "open" or iid in relabelled):
            sys.exit("eval_bundle: an instance's certification does not match its part")
        problems[iid] = read(f"pddl/{iid}.pddl")
        if certified:
            fronts[iid] = sorted((p["cost"], p["makespan"]) for p in stats["front"])
        s = 2 * int(r["t"]) - int(r["p"])
        rows.append(dict(id=iid, family=r["regime"], s=s, scale=r["stratum"].split(".")[2], band=band(s), n=r["n"],
                         t=r["t"], p=r["p"], k=len(fronts[iid]) if certified else "", part=r["part"],
                         pair=r.get("pair", ""), seed=r["seed"], stratum=r["stratum"], bench=0))

    load = [0] * a.shards
    shard = {}
    for r in sorted(rows, key=lambda r: (-COST[r["band"]], int(r["seed"]))):
        k = min(range(a.shards), key=lambda i: (load[i], i))
        shard[r["id"]], load[k] = k, load[k] + COST[r["band"]]

    domain = a.domain.read_bytes()

    def write(b: Path, mine: list, cols: list):
        for sub in ("problems", "fronts"):
            (b / sub).mkdir(parents=True)
        (b / "domain.pddl").write_bytes(domain)
        for r in mine:
            (b / "problems" / f"{r['id']}.pddl").write_bytes(problems[r["id"]])
            if r["id"] in fronts:
                (b / "fronts" / f"{r['id']}.front").write_text("".join(f"{c} {m}\n" for c, m in fronts[r["id"]]))
        (b / "instances.tsv").write_text("\t".join(cols) + "\n"
                                         + "".join("\t".join(str(r[c]) for c in cols) + "\n" for r in mine))

    for r in rows:
        r["shard"] = shard[r["id"]]
    write(a.out, rows, COLS + ["shard"])
    for k in range(a.shards):
        write(a.out / "shards" / str(k), [r for r in rows if r["shard"] == k], COLS)

    print(f"eval_bundle: {len(rows)} instances, {len(fronts)} with a certified front;",
          "parts", dict(sorted(Counter(r["part"] for r in rows).items())),
          "bands", dict(sorted(Counter(r["band"] for r in rows).items())))
    print(f"eval_bundle: {a.shards} shards, estimated core-minutes per shard {min(load)}-{max(load)}, "
          f"{sum(load) / 60:.0f} core-hours in all")


if __name__ == "__main__":
    main()
