# Evaluation of ZenoBench v1.0, 4–6 Dec 2026

Private. Five planners on the 222 instances of [ZenoBench v1.0](../../benchmark/README.md) (named MultiZenoTravel suite v1.0
until 5 Dec). The 35 instances that the between-hubs cells added on 6 Dec ran on a rental of their own (section "What
ran"); every other number comes from the rental of 4–5 Dec. 90 instance–planner sets first ran on
two slow hosts; they were run again on 5 Dec on pods that passed a bench gate, and every number below is from the
re-run (section "Slow hosts", [slow-hosts.tsv](slow-hosts.tsv)). Scored against v1.0 after its second pass, in
which all 9 instances of the open part are certified (5 Dec, [benchmark/README.md](../../benchmark/README.md)); the planners'
runs are the same.

## What ran

- **Instances:** the 222 of v1, all certified (75 small, 75 medium, 72 large). Until 6 Dec the scored set was 189
  (63 per band); the 35 between-hubs cell instances then joined it, and 2 of the 9 earlier between-hubs instances left
  it (their runs kept in `runs/`). The rest of this bullet is about the rental of 4–5 Dec.
- **Rental of the between-hubs cells, 6 Dec 13:50–21:50:** the 35 added instances, bundle `runs/eval-cells/bundle`
  (eval_bundle.py `--ids`, 6 shards), the same planners, budgets, seeds, payload and bench gate; 6 pods for LPG-td,
  OPTIC, Kairos then MO-DaE_YAHSP, 2 for Panino. The pods' scripts were copied without their execute bit, so every pod
  was recreated once at 14:27 before the fix at 14:50. LPG-td's and OPTIC's plans were
  re-timed after the last pull (a pull replaces the folder, re-timed plans included). The pods ran the 204 instances selected, in the bundle of
  [eval_bundle.py](../eval_bundle.py) (34 shards of 6); the 15 of the trap pairs, removed from the suite on 6 Dec
  (decision, for simplicity, not on these results), are left out of every number below unless a section says otherwise,
  their runs kept in `runs/`. Removing them changed no other instance's score. The pods ran the first build's bundle; the second pass's differs only in
  the 9 new fronts, their sizes and their part (between-hubs, formerly open); problems and shards are byte for byte
  the same.
- **Planners and budgets:** design §8's table. LPG-td 1.4 (seeds 1–3) and OPTIC `770a60c`: phase 1 and phase 2, 60 s
  per run. Kairos 1.0.7: phase 1 and up to 9 deadlines, 60 s, one thread. Panino (team-3 `67c8c08`) on the clock
  encoding: 20 horizons, 60 s each. MO-DaE_YAHSP (descarwin cf58125e with a guard against an empty population): seeds
  1–3, 1,200 user-CPU seconds each, 4 GiB of address space, two runs at a time; the runs scored are the 7 Dec re-run's,
  one run at a time, with the archive printed on running out of memory (section "MO-DaE_YAHSP").
- **Main run, 12:28–20:01:** 34 pods (Ubuntu 20.04), one shard each, LPG-td and OPTIC (`run.py all`), then Kairos,
  then MO-DaE_YAHSP; 6 Panino pods (Ubuntu 22.04), two shards at a time. Its MO-DaE_YAHSP runs are set aside (below).
- **MO-DaE_YAHSP re-run, 18:40–23:27:** 34 pods, one shard each, the guarded binary
  ([dae-build.sh](../provenance/dae-build.sh), sha256 `c51e26bd…`).
- **Slow-host re-run, 4 Dec 23:48 – 5 Dec 08:28:** 15 pods, one job each: `run.py all` and Kairos on the six shards of
  the 9× host, MO-DaE_YAHSP on the nine shards of the two slow hosts, with the code above (instant_order.py's exact
  decision included).
- **MO-DaE_YAHSP, archive on running out of memory, 7 Dec 14:09–22:38:** 37 pods, one shard each (then 30 more: the
  49 runs that ended in 134 one per pod, and the three slowest shards split by seed), one run at a time, binary
  sha256 `c834afce…` ([dae-build.sh](../provenance/dae-build.sh)); merged by `runs/eval-dae2/merge.py`, one run per instance and
  seed. Shard 7's driver was killed by its pod at the fifth of its six instances, and its job still reported done; its
  14 runs left were run on 8 Dec, 09:01–09:34, one per pod, with 2 runs of one pod that had ended in 134 on the
  binary before the uncaught-exception case (09:41–10:13).
- **Hardware:** cloud CPU instances, 4 vCPU, 8.0 GB cgroup memory; Zen 5 only. The 122 pod outputs scored ([pods.md](pods.md);
  MO-DaE_YAHSP's from the 7 Dec rental, the others as before): 106 on an EPYC 9575F, 16 on a 4565P, bench medians
  0.818–1.012 CPU s; pods on other CPUs were replaced. 21,178 runs, 19,362 of them
  on the 189; with the cells' rental, 23,002 runs on the 222 ([runs.tsv](runs.tsv)).
- **Scoring:** [collect.py](../collect.py) with `score_front.py` of solver@scorer. For each instance and
  planner, the VAL-valid plans of every variant are pooled; *solved* = every exact point reached; *hv* =
  hypervolume ratio. **The main table is seed 1 of every planner** (decision, 5 Dec): each then has the budget of design
  §8 once, 20 × 60 s per instance (MO-DaE_YAHSP 1,200 CPU s). LPG-td's and MO-DaE_YAHSP's three seeds pooled, three
  times that budget, are reported after it (section "Spread across seeds"). Two scorings: [retimed/](retimed/) (LPG-td's and OPTIC's plans re-timed by [retime.py](../provenance/retime.py),
  as in the calibration; the bands and every number below use it) and [printed/](printed/).

## Slow hosts

Each pod times a fixed single-threaded Python workload in CPU seconds before its first job (`run.py bench`, five
repetitions; [pods.md](pods.md) has the median). In the main run and the MO-DaE_YAHSP re-run, 59 pods took 0.818–0.953
s. Fifteen did not, all of them on two hosts:

| host | pods | bench (CPU s) | ran |
|---|---|---|---|
| A | 6 (main run), 4 (re-run) | 7.72–7.93 (about 9×) | LPG-td, OPTIC, Kairos on shards 20–23, 28, 29; MO-DaE_YAHSP on shards 1–4 |
| B | 5 (re-run) | 61.8–64.5 (about 70×) | MO-DaE_YAHSP on shards 0, 30–33 |

LPG-td, OPTIC, Kairos and Panino have wall-time limits, while MO-DaE_YAHSP has a user-CPU limit and a wall-time ceiling.
Host speed can affect the amount of search completed within these limits. These
90 sets (36 instances for the three temporal planners, 54 for MO-DaE_YAHSP; none for Panino) were set aside and run
again: 15 pods, one job each. Before its job, the watcher timed each pod once on the same workload
and would have recreated any pod above 1.2 CPU s and blacklisted its host, the two slow hosts and the two of 2 Dec
being blacklisted from the start. No pod was rejected by either: the 15 took 0.855–0.923 s on seven other hosts (39
pods on other CPUs were recreated, as in the earlier runs). The gate stays for the hidden set's rental.
[slow-hosts.tsv](slow-hosts.tsv) lists each set with the bench of its first pod and of its re-run's.

The same instances, slow host against re-run (re-timed, certified instances only, LPG-td's and MO-DaE_YAHSP's seeds
pooled):

On the first build's 195 certified instances (computed before the trap pairs were removed, seeds pooled):

| planner | host | instances | solved | mean hv | with a valid plan |
|---|---|---|---|---|---|
| LPG-td | 9× | 34 | 10 → 10 | 0.83 → 0.87 | 34 → 34 |
| OPTIC | 9× | 34 | 2 → 2 | 0.21 → 0.23 | 22 → 24 |
| Kairos | 9× | 34 | 3 → 8 | 0.41 → 0.56 | 34 → 34 |
| MO-DaE_YAHSP | 9× | 24 | 5 → 5 | 0.45 → 0.46 | 24 → 15 |
| MO-DaE_YAHSP | 70× | 28 | 1 → 2 | 0.37 → 0.33 | 28 → 14 |

The temporal planners lost search on the slow host (Kairos's mean hv on the large instances 0.19 → 0.31, LPG-td's
0.59 → 0.69). MO-DaE_YAHSP gained there: all 162 of its runs on the slow hosts completed, against 88 of 162 in the
re-run, where 69 exhausted their 4 GiB (its memory grows with the search, and the slow hosts stopped it on the CPU
budget first). On the 70× host's large instances its mean hv drops from 0.27 to 0.11.

## Results (re-timed)

Seed 1 of every planner. Instances solved; mean hv, over the certified instances of each band.

| | small (75) | medium (75) | large (72) | all (222) |
|---|---|---|---|---|
| LPG-td | 48; 0.97 | 13; 0.77 | 7; 0.66 | 68; 0.80 |
| OPTIC | 13; 0.38 | 3; 0.18 | 2; 0.18 | 18; 0.24 |
| Kairos | 45; 0.91 | 8; 0.40 | 5; 0.36 | 58; 0.56 |
| MO-DaE_YAHSP | 14; 0.62 | 9; 0.37 | 5; 0.26 | 28; 0.42 |
| Panino (clock encoding) | 44; 0.90 | 21; 0.53 | 1; 0.13 | 66; 0.53 |
| solved by at least one | 62 | 31 | 11 | 104 |
| a valid plan from: LPG-td, OPTIC, Kairos, MO-DaE_YAHSP, Panino | 75, 74, 75, 75, 75 | 75, 47, 75, 75, 67 | 72, 36, 72, 72, 26 | 222, 157, 222, 222, 168 |

With the same budget, LPG-td solves the most instances (68) and has the highest mean hv (0.80); Panino solves 66,
Kairos 58. LPG-td, Kairos and MO-DaE_YAHSP return a valid plan on every instance. Together the five
solve 104 of the 222 (47%): 62 of 75 small, 31 of 75 medium, 11 of 72 large, and 8 of those 11 large instances have a
degenerate front (one or two points): 3 of the 57 other large instances are solved.

**Structure at equal size** (solved by at least one, seed 1; small, medium, large):

| | small | medium | large | all |
|---|---|---|---|---|
| needs a hand-over: no | 52/55 | 29/42 | 11/53 | 92/150 |
| needs a hand-over: yes | 10/20 | 2/33 | 0/19 | 12/72 |
| front shape: mixed | 6/15 | 2/15 | 0/15 | 8/45 |
| front shape: linear, convex, concave | 42/45 | 17/45 | 3/42 | 62/132 |
| front shape: degenerate | 14/15 | 12/15 | 8/15 | 34/45 |

Every instance has the answer since 8 Dec: asymmetric-between-hubs' fronts without hand-over were then computed
(annotate_handover.py, not in this copy; Theorem 5.17(b) needs p ≤ t and (H), checked on each instance, not
alignment; 42 of 42 matched by the Lean `zeno-front`), 22 of its 42 need a hand-over; within that family, 2/5, 0/10,
0/7 against 10/10, 3/5, 1/5. The groups still differ in planes (medians: medium 4 against 8, large 5 against 22),
cities (large 14 against 4) and front size, so the counts do not isolate the hand-over. Within the same instances
they are fixed: on the 72 transfer-required ones, a valid plan of any planner and seed reaches 58 of 80 points that need
a hand-over against 29 of 29 other points (small), 26 of 251 against 38 of 83 (medium), 2 of 227 against 5 of 69
(large) ([handover_points.py](../handover_points.py), [handover/handover_points.tsv](handover/handover_points.tsv);
S1 `needs_handover.yes.points`).

Per family, per shape and per answer of "needs a hand-over", each band: `families`, `shapes`, `needs_handover` in
S1. Per family and size: [retimed/summary.md](retimed/summary.md); per instance: [retimed/instances.tsv](retimed/instances.tsv).

The between-hubs family (42): solved by at least one 12 of 15 small, 3 of 15 medium, 1 of 12 large; on its 35
instances added on 6 Dec, OPTIC returns a valid plan on 34 (on the other 187 it has none on 64).

LPG-td and OPTIC calibrated the size bands (on the development pool, which shares no instance with the suite), so
their per-band numbers are partly by construction; Kairos, MO-DaE_YAHSP and Panino are the independent test. Solved
by at least one of those three: 57, 30, 9; 96 in all. Solved by none of the five: 13, 44, 61; 118 in all (10, 42,
61; 113 with the seeds pooled).

### Spread across seeds

LPG-td and MO-DaE_YAHSP ran with seeds 1, 2 and 3 (the others with seed 1). Each seed's runs scored on their own
(`collect.py --seed`, [seeds/](seeds/)); the range over the three seeds, then the three pooled as above:

| | small | medium | large | all |
|---|---|---|---|---|
| LPG-td, solved | 48–49 | 11–13 | 7 | 67–69 (pooled 78) |
| LPG-td, mean hv | 0.97–0.98 | 0.76–0.77 | 0.63–0.66 | 0.79–0.80 (pooled 0.83) |
| MO-DaE_YAHSP, solved | 13–14 | 9–10 | 4–5 | 27–28 (pooled 30) |
| MO-DaE_YAHSP, mean hv | 0.60–0.62 | 0.37–0.40 | 0.25–0.26 | 0.42 (pooled 0.46) |

Pooling three seeds solves 9 to 11 more instances for LPG-td than any one seed does, with three times the budget of
the other planners; the main table therefore takes seed 1 of every planner. With LPG-td's and MO-DaE_YAHSP's seeds
pooled, the five planners together solve 65, 33, 11; 109 in all.

### The greedy scheduler, a reference

The greedy of the build's descriptors (experiments/E10_greedy_density/greedy.cpp: for every multiset of landings,
the crossings dealt longest first to the least-loaded plane) on the 71 symmetric instances where the build ran it
(at most 10⁸ multisets; [greedy_eval.py](../provenance/greedy_eval.py), [greedy/](greedy/)). Each run took at most 6.4 s; its
points and misses equal the descriptors' on every instance. It reaches the whole front on 68 of the 71 (small 30 of
30, medium 21 of 23, large 17 of 18; mean hv 1.00 in each band, to two decimals). It misses a point on three core
instances (s 10, 14 and 19; the first was also the greedy-miss trap instance of its family). On the same 71, the
planners solve (seed 1): LPG-td 23 (mean hv 0.91), OPTIC 4 (0.18), Kairos 20 (0.64), MO-DaE_YAHSP 8 (0.40), Panino 30
(0.64); with the seeds pooled, LPG-td 28 (0.93) and MO-DaE_YAHSP 8 (0.43). The greedy enumerates every multiset and
knows the problem; it does not apply to the three asymmetric families.

### Figures on the exact fronts

[planner_points.py](../planner_points.py) lists every distinct (cost, makespan) point of every planner's VAL-valid
plans, per instance and seed ([points/points.tsv](points/points.tsv), 56,328 rows; read as collect.py reads them,
and its reached counts equal collect.py's on all 2,442 rows of retimed/ and seeds/). [front_figures.py](../provenance/front_figures.py)
draws six figures from it, the certified fronts, benchmark/nh and benchmark/describe, with ReportLab 4.4.9 (the
manuscript's figure toolchain), into [figures/](figures/): a PDF and an SVG each, and the plotted values as TSV.
Each is drawn at its printed size, one column (238 pt) or the text width (504 pt), with TeX Gyre Heros embedded
([paper/inputs/benchmark-figures/fonts](../../paper/inputs/benchmark-figures/fonts), GUST font licence), labels at 8 pt; explanations of method and selection are left to the captions,
and MO-DaE_YAHSP is abbreviated MO-DaE in the figures. Re-running it gives the same TSV and SVG files.

- **union** (one column, for the main text): the pooled planner front, the nondominated union of the points of all
  planners and all recorded seeds. It reaches 388 of 428 exact points (small), 401 of 754 (medium), 379 of 1,276
  (large, 29.7%), and the whole front on 66, 35 and 14 instances; of its own points, 12 of 400, 243 of 644 and 479
  of 858 (large, 55.8%) are not Pareto-optimal.
- **union_example** (one column): an illustrative difficult case, chosen for the most exact points missed (medium,
  s = 14: the pooled front reaches 0 of 12).
- **coordination** (text width): transfers allowed against transfers forbidden, both exact, on the 72 instances where
  the fronts differ. The largest makespan reduction under the same cost limit (the transfer-free plan may cost
  less) has median 27% (small), 14% (medium), 10% (large), at most 38%. Minimum cost stays attainable without
  transfers on all 72, but the cheapest Pareto point itself needs a transfer on 51; on 53, some deadline of the
  exact front is out of reach without transfers. The example is chosen for a large reduction.
- **complement** (text width, seed 1): the exact points the row's planner finds and the column's misses, each
  planner's total, and the points no other planner finds: MO-DaE_YAHSP 159 on 18 instances, LPG-td 133 on 63,
  Panino 82 on 37, Kairos 38 on 14, OPTIC 8 on 3.
- **positions** (text width, seed 1): recovery by rank along the front (five equal bins of rank, not distance), on
  the 106 fronts of at least five points, averaged per front.
- **classes** (text width, seed 1): recovery of supported, unsupported and transfer-required points (the last overlap
  the first two). Any planner reaches 96% of the supported points of small instances and 35% of large ones; of the
  unsupported, 72% and 4%; of the transfer-required, 60% and 1%.

Example instances are chosen by the rules in front_figures.py's docstring, not by eye. paper_numbers.py copies these
numbers into S1's `fronts`.

### For the paper

[paper_numbers.py](../paper_numbers.py) writes these numbers in the format of the paper's `make numbers`
(paper/results/S1_suite_eval: summary.json and manifest.json, run from the repository's root). MO-DaE_YAHSP's runs
on the 222 instances: 334 completed, 332 out of memory, each with its archive printed (exits 100, 101 and 102); 107
instances without a completed run of any seed, 110 without a completed run of seed 1; a valid plan on every instance,
of seed 1 and of every seed.

## VAL

Every plan is checked by VAL (`3c7a1f33`, `-t 0.001`) against the temporal domain. **No point of a valid plan lies
beyond the exact front** (0 "impossible" points, either scoring).

| | plans | valid as printed | valid re-timed |
|---|---|---|---|
| LPG-td | 66,917 | 54,192 | **66,917** |
| OPTIC | 4,605 | 4,605 | 4,605 |
| Kairos | 2,703 | 2,703 | 2,703 (its own printed files too) |
| MO-DaE_YAHSP (7 Dec re-run, on the 222) | 8,503 | 8,431 | 8,431 |
| Panino | 1,955 | 1,955 | 1,955 |

(On the 189; on the 204 selected: LPG-td 72,910, 58,227 and 72,910; OPTIC 5,433; Kairos 3,248; MO-DaE_YAHSP's earlier runs 2,897,
2,896 and 2,896; Panino 2,303.)

LPG-td's 12,725 rejections as printed (14,683 on the 204) are the single-precision times of the calibration.
Kairos's, MO-DaE_YAHSP's and Panino's plans are written re-timed by their pod scripts. MO-DaE_YAHSP's 72 rejections
(21 instances, 71 of them from archives printed on running out of memory) are members with an instant whose actions
have no executable order: [dae_unordered.py](../provenance/dae_unordered.py) proves it by a count for 26 and by the exhaustive
search for 46.

## MO-DaE_YAHSP

**The guard.** The main run's binary aborted on "Assertion `_feasible_init' failed" whenever a sub-population
emptied, and lost its archive (daemo prints it only at a normal exit). The re-run's binary carries the B3 spike's
one-line guard (design §8):

| 612 runs (204 instances × 3 seeds) | completed | out of 4 GiB | killed (exit 137) | segfault | assertion | instances with no completed seed |
|---|---|---|---|---|---|---|
| main run, set aside | 239 | 198 | 17 | 8 | 150 | 109 |
| re-run (4 Dec), its 9 slow-host shards included | 403 | 192 | 10 | 7 | 0 | 66 |
| scored: the re-run, those 9 shards run again (5 Dec) | 329 | 261 | 14 | 8 | 0 | 90 |
| the same, on the 189 (567 runs) | 284 | 261 | 14 | 8 | 0 | 90 |

**Archive on running out of memory (7 Dec).** Of the scored runs above, 107 instances had no valid plan of seed 1
(a question of 7 Dec: the runs out of memory coincide with them, and daemo prints its archive only at a normal
exit). The binary now prints the archive of its last checkpoint when it runs out of memory
([archive-on-oom.patch](../provenance/images/dae/patches/archive-on-oom.patch); pod/dae.py's
docstring): YAHSP's allocation failure (exit 100), `operator new` failing (101,
after a 64 MiB reserve is freed for the printing), an uncaught exception (102; on these runs always "Cannot open
memstream for printing Plan", a failed malloc). Runs one at a time, so that a run has its 4 GiB without the pod's
cgroup killing it (exit 137 above):

| 666 runs (222 instances × 3 seeds) | completed | out of 4 GiB, archive printed | out of 4 GiB, no archive (134) | segfault | instances without a valid plan, seed 1 / any seed |
|---|---|---|---|---|---|
| before (the runs above with the cells' rental) | 343 | – | 293 | 13 (and 17 killed) | 107 / 103 |
| 7–8 Dec, scored | 334 | 332 | 0 | 0 | 0 / 0 |

The 51 runs that still ended in 134 on the first pods (before the uncaught-exception case was handled) were run again,
one per pod: 49 printed their archive (102), two completed. Seed 1, before → after: solved 27 → 28, mean hv 0.34 →
0.42 (small 0.60 → 0.62, medium 0.30 → 0.37, large 0.11 → 0.26); seeds pooled 27 → 30, 0.36 → 0.46. The memory
ceiling cost MO-DaE_YAHSP coverage, mostly on the large band, and few solved instances: no other planner's number
and no ranking changes.

A run out of memory counted as no plan (decision, 4 Dec), until the 7 Dec re-run below. Exit 137 is a SIGKILL: two runs of up to 4 GiB each can exceed
the pod's 8.0 GB, so these are most likely the cgroup's OOM killer. For the hidden set: one run at a time, or 3.5 GiB
each.

**Order within an instant.** daemo lists the actions of an instant in no meaningful order, and
[provenance/pod/dae.py](../provenance/pod/dae.py) orders them by a depth-first search ([provenance/pod/instant_order.py](../provenance/pod/instant_order.py)). On
the pods that search gave up (200,000 nodes) on 48 plans, which VAL then rejected. instant_order.py now decides such an
instant exactly (groups that share no plane and no person; an order built in four phases, kept only if it executes;
otherwise an exhaustive search with dead states remembered). The plans were extracted again locally from the
pods' daemo logs (`runs/eval-dae/reextract.sh`, no daemo run) and checked by the pods' own VAL binary in an x86-64
Ubuntu 20.04 container (`runs/eval-dae/val.sh`; it agrees with the pods' VAL on all 3,617 unchanged plans). 30 plans
now pass VAL. The other 18 have no executable order: [dae_unordered.py](../provenance/dae_unordered.py) proves it, by a count for
13 (a plane boarding several persons with no debark between) and by the exhaustive search for 5 (for one, person16
lands in city6 at 33 and boards plane22 in city0 at 66). No hv or solved value changed; eps and IGD+ improved on
symmetric-clusters.TP22.d1.c100-0015. All 18 were on the slow hosts' shards, since run again with this code on the
pods: there 1 of 729 plans is rejected (symmetric-line.S.d3.c1k-0151, seed 2, member 11), and dae_unordered.py finds
no order for its instant 9614 by the exhaustive search.

## Mishaps

- **One pod of the slow-host re-run** was unreachable from 23:57 to 06:03: it reused an earlier rental's endpoint,
  ssh refused the changed host key, and the watcher saw no answer and kept waiting (6 h of an idle pod). Its stale key removed, it was recreated and ran shard 33 (MO-DaE_YAHSP) from 06:11. **For the
  hidden set:** the watcher drops a pod's known host key when a new pod appears.
- **Shard 0 of the re-run** was queued as "34" (the shards are 0–33); the watcher logged a launch that had failed. It was
  launched by hand at 20:18. It ran on the 70× host.

## Reproduce

In this copy, `bash verify_raw.sh SOLVER` does the scoring below from the packed runs ([raw-pack/](../raw-pack/))
and compares every file with the committed one. The commands as run on the pods' outputs:

```
python3 provenance/retime.py runs/eval-slow/pulled/POD/out ... --domain runs/eval/bundle/domain.pddl \
  --validate VALIDATE --tool RETIME_PLAN_PY --jobs 6   # the six slow-host re-run pods' LPG-td and OPTIC plans
python3 runs/eval-dae2/merge.py      # MO-DaE_YAHSP's 7 Dec re-run, one run per instance and seed
outs=$(bash runs/eval-slow/outs.sh)   # main run and re-run, the slow-host pods replaced; MO-DaE_YAHSP's merged set first
python3 eval_bundle.py ../benchmark runs/eval/bundle-222 --domain runs/eval/bundle/domain.pddl --shards 1
python3 collect.py runs/eval/bundle-222 $outs --score SCORE_FRONT_PY --results results/retimed --retimed
python3 collect.py runs/eval/bundle-222 $outs --score SCORE_FRONT_PY --results results/printed
python3 runs/eval-slow/slow_hosts.py  # slow-hosts.tsv's re-run columns
for s in 1 2 3; do python3 collect.py runs/eval/bundle-222 $outs --score SCORE_FRONT_PY \
  --results results/seeds/s$s --retimed --planners lpg,dae --seed $s; done
python3 handover_points.py runs/eval/bundle-222 $outs --results results/handover
python3 planner_points.py runs/eval/bundle-222 $outs --results results/points
uv run --no-project --python 3.13 --with-requirements requirements-figures.txt python front_figures.py  # pins in requirements-figures.txt
python3 provenance/greedy_eval.py ../benchmark runs/eval/bundle-222 --greedy runs/bin/greedy --score SCORE_FRONT_PY \
  --results results/greedy
cd .. && python3 planners/paper_numbers.py --out paper/results/S1_suite_eval   # committed files only
```

`runs/` is git-ignored and not part of this copy (its scored files are in planners/raw-pack/). runs.tsv and pods.md are the same in both scorings and are kept once
(the seeds' runs.tsv, summary.md and pods.md are not kept: runs.tsv has a seed column).
outs.sh refuses a list in which two folders hold the same instance and planner (collect.py would read the first).
