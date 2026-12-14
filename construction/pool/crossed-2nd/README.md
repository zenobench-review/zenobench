# The pool's crossed brackets, described again with solver solver@suite-checkers (5 Dec 2026)

Private. The pool was described on 1 Dec with solver@suite-build ([../pools.json](../pools.json)), when only
144 of the 440 asymmetric-between-hubs instances (32.7%) were certified. The solver of the suite's second pass
(solver@suite-checkers, [../second-pass.json](../second-pass.json)) proves gaps of crossed maps that solver@suite-build left open. Decision
of 5 Dec: describe the pool's 296 brackets again with it, to measure how far certification reaches beyond
alignment. Nothing else changes: the pool's committed files, the selection and the suite stay as they are, and the
other families are not run again.

[recheck.py](recheck.py) draws the 12 crossed strata again from [../spec.json](../spec.json) (all 440 files have
[../index.tsv](../index.tsv)'s sha256), describes the 296 brackets with solver@suite-checkers under the pool's limits (300 s,
1.5 GiB, one thread, 30 s of refinement, zeno-check included), describes them again with the pool's own solver@suite-build, and
checks every newly certified front against its bracket by relabel.py's rule. No external split trees are given, so
the case-split kind that certified the suite's 47-point instance is not used here. On an Apple M4 Max (8
workers): 1 min 43 s for solver@suite-checkers's describe, 2 min for solver@suite-build's. [descriptors.tsv](descriptors.tsv) holds the 296
rows of the new run, in the columns of [../descriptors.tsv](../descriptors.tsv).

## Results

- **187 of the 296 brackets are certified**, and both checkers accept every certificate (zeno check and the Lean
  zeno-check). The family's certified count goes from 144 to **331 of 440 (75.2%)**.
- **Against the brackets:** every bracket point is matched or beaten by an exact point, every new point lies where
  the bracket left the front open, none lies below the bracket's lower bound on the makespan. On 149 of the 187, the
  bracket already held exactly the front's points and lacked only the proof; on 38, the exact front adds 109 points.
- **The pool's run again:** solver@suite-build gives "bracket" on all 296, as committed. On 6 of them, whose refinement hit
  its 30 s deadline on 1 Dec, the bracket differs from the committed one (2 to 15 more points, or only another
  hypervolume): how far the refinement gets depends on the machine's speed.
- **Cost:** solving took 0.04 s at the median (24 s at most), the certificate 0.04 s at the median (21 s at most),
  136 MiB at most. Certificates: 2.4 kB at the median, 103 kB at most, 1.3 MB for the 187.
- **Gap certificates of the 187**, by the kinds the solver records: odd 1,609, price 756, price-central 44,
  relaxed 2; 14 fronts have no gap.

Certified instances of the family, 1 Dec (solver@suite-build) → 5 Dec (solver@suite-checkers):

| | small (s ≤ 7) | medium (8–18) | large (≥ 19) | all |
|---|---|---|---|---|
| certified | 89 → 156 of 157 (99.4%) | 46 → 140 of 213 (65.7%) | 9 → 35 of 70 (50.0%) | 144 → 331 of 440 (75.2%) |

By the number of points of the committed front or bracket:

| points | 1 | 2 | 3–5 | 6–10 | more than 10 |
|---|---|---|---|---|---|
| certified | 96 → 116 of 117 | 16 → 26 of 29 | 23 → 65 of 77 | 9 → 64 of 75 | 0 → 60 of 142 |

By cost association: anti 115 of 176, independent 137 of 176, correlated 79 of 88.

**The 109 still open:** 73 medium, 35 large, 1 small; 10 hit the refinement deadline. 22 lack the proof that no plan
is faster than the fastest point. They have a median of 6 open items (gaps, plus the fastest point when it is
unproved); 27 have a single one.

## Reproduce

```
python3 construction/pool/crossed-2nd/recheck.py ROOT --zeno ZENO --check ZENO_CHECK \
  --old-zeno OLD_ZENO --old-check OLD_ZENO_CHECK --workers 8
```

ZENO and ZENO_CHECK: solver@suite-checkers's `build/release/zeno` and `lean/.lake/build/bin/zeno-check`.
OLD_ZENO: the `zeno` of solver@suite-build, built in a tree whose `bench/tools/pool.py` knows the family names; OLD_ZENO_CHECK: solver@suite-build's zeno-check. The script checks all four sha256 against the pins.
