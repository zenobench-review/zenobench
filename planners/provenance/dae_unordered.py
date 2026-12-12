#!/usr/bin/env python3
"""Why VAL rejects an MO-DaE_YAHSP plan: the first instant whose actions have no executable order.

    python3 dae_unordered.py OUT [OUT ...]

OUT: a dae.py output folder after `run.py val --planners dae` (raw/dae, problems/dae, val/dae). For every plan VAL
rejects, the member is read again from daemo's log as pod/dae.py reads it, and its instants are decided in turn by
pod/instant_order.py's exact search: "no order (counts)" when a count rules out every order (a plane boarding two
persons with no debark between, for one), "no order (search)" when the exhaustive search finds none, "gave up"
when it spends its node budget, "executable" when every instant has an order (VAL then rejects the plan for
another reason). One line per plan on standard output (tab-separated: id, plan, verdict), counts on standard error.
"""
import csv
import sys
from collections import Counter
from decimal import Decimal
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "pod"))
import dae  # noqa: E402
import instant_order as io  # noqa: E402


def rows_of(plan_rep: str, durations: dict) -> list:
    """The member's actions at their instants, as dae.instants reads them, before any ordering."""
    rows = []
    for line in plan_rep.splitlines():
        m = dae.STEP.match(line)
        if not m:
            continue
        w = m.group(2).lower().split()
        t = int(round(Decimal(m.group(1)) - Decimal("0.01") * len(rows)))
        rows.append((t, w, durations[(w[2], w[3])] if w[0] == "fly" else 0))
    return sorted(rows, key=lambda r: r[0])


def verdict(rows: list, problem: str) -> str:
    loc, libre = io._state(problem)
    arrivals: list = []
    i = 0
    while i < len(rows):
        t = rows[i][0]
        j = i
        while j < len(rows) and rows[j][0] == t:
            j += 1
        for arr in sorted(x for x in arrivals if x[0] <= t):
            loc = {**loc, arr[1]: arr[2]}
            arrivals.remove(arr)
        for g in io._groups(rows[i:j]):
            if not io._counts_ok(g, loc, libre):
                return f"no order (counts) at instant {t}"
            try:
                found = io._exact(g, loc, libre, t)
            except io.GaveUp:
                return f"gave up at instant {t}"
            if found is None:
                return f"no order (search) at instant {t}"
            _, loc, libre, arr = found
            arrivals += arr
        i = j
    return "executable"


def main() -> None:
    tally: Counter = Counter()
    for out in map(Path, sys.argv[1:]):
        for tsv in sorted((out / "val" / "dae").glob("*.tsv")):
            iid = tsv.stem
            with open(tsv, encoding="utf-8") as f:
                bad = [r["plan"] for r in csv.DictReader(f, delimiter="\t") if r["val"] != "valid"]
            if not bad:
                continue
            problem = (out / "problems" / "dae" / f"{iid}-moo.pddl").read_text()
            durations = {(x.lower(), y.lower()): int(Decimal(v)) for x, y, v in dae.DUR.findall(problem)}
            members: dict = {}
            for plan in bad:
                seed, k = plan.rsplit("-moo-s", 1)[1].removesuffix(".plan").split(".")
                if seed not in members:
                    log = out / "raw" / "dae" / iid / f"{iid}-moo-s{seed}.log"
                    members[seed] = [m for m in dae.archive_of(log.read_text(errors="replace")) if "plan_global" in m]
                v = verdict(rows_of(members[seed][int(k) - 1]["plan_global"]["plan_rep"], durations), problem)
                tally[v.split(" at ")[0]] += 1
                print(f"{iid}\t{plan}\t{v}", flush=True)
    print("; ".join(f"{n} {v}" for v, n in sorted(tally.items())), file=sys.stderr)


if __name__ == "__main__":
    main()
