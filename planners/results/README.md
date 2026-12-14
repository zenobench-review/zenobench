# Planner results

Five planners on the 222 instances of the [benchmark](../../benchmark/README.md), scored against the exact fronts.
`make planners` rescores every file here from the packed runs in [raw-pack/](../raw-pack/) and recomputes S1.

## Contents

| File | Content |
|---|---|
| [retimed/](retimed/) | scores per instance ([instances.tsv](retimed/instances.tsv)) and per family and size ([summary.md](retimed/summary.md)); LPG-td's and OPTIC's plans re-timed. Every number of the paper uses this scoring |
| [printed/](printed/) | the same, with the plans as the planners printed them |
| [seeds/](seeds/) | LPG-td and MO-DaE_YAHSP, each seed scored on its own |
| [handover/](handover/) | per transfer-required instance, the points that need a hand-over and those reached |
| [points/](points/) | every distinct (cost, makespan) point of every VAL-valid plan, per instance, planner and seed |
| [greedy/](greedy/) | the greedy scheduler on the 71 symmetric instances |
| [figures/](figures/) | the values plotted in the benchmark figures |
| [runs.tsv](runs.tsv) | every run: exit code, wall and CPU time, peak memory, plans written |
| [pods.md](pods.md) | the machine of each scored run and its speed check |
| [slow-hosts.tsv](slow-hosts.tsv) | the runs replaced because their machine failed the speed check |

## Planners and limits

| Planner | Version | Budget per instance and seed | Memory per search |
|---|---|---|---|
| LPG-td | 1.4 | ≤20 searches × 60 s wall | 4 GiB address space |
| OPTIC | `770a60c` | ≤20 searches × 60 s wall | 4 GiB address space |
| Kairos | 1.0.7 | ≤20 searches × 60 s wall, one thread | 3 GiB internal, 4 GiB address space |
| MO-DaE_YAHSP | descarwin `cf58125e` | one run of 1,200 user-CPU seconds | 4 GiB address space |
| Panino | team-3 `67c8c08`, clock encoding | ≤20 searches × 60 s wall, one core | 3 GiB Java heap, 8 GiB address space |

LPG-td and MO-DaE_YAHSP ran with seeds 1, 2 and 3, the others with seed 1. The wrappers that set objectives, seeds,
limits and conversions are in [../provenance/pod/](../provenance/pod/). MO-DaE_YAHSP is built with a guard against an
empty sub-population and prints its archive when it runs out of memory (exits 100–102); its runs are one at a time.
[provenance/pod/dae.py](../provenance/pod/dae.py) orders the actions of an instant
([instant_order.py](../provenance/pod/instant_order.py)).

All runs used cloud machines with 4 vCPU and 8.0 GB of memory, on AMD EPYC 9575F or 4565P processors. Each machine
timed a fixed workload before its first job; runs from two slow machines were replaced by runs on machines that passed.

## Scoring

[collect.py](../collect.py) scores each instance and planner with `tools/score_front.py`. The VAL-valid plans of all
searches are pooled; *solved* means every exact point is reached, *hv* is the hypervolume ratio. The main results use
seed 1 of every planner.

Every plan is checked by VAL `3c7a1f33` (`-t 0.001`) against the temporal domain. No point of a valid plan lies beyond
the exact front.

| | plans | valid as printed | valid re-timed |
|---|---|---|---|
| LPG-td | 66,917 | 54,192 | 66,917 |
| OPTIC | 4,605 | 4,605 | 4,605 |
| Kairos | 2,703 | 2,703 | 2,703 |
| MO-DaE_YAHSP | 8,503 | 8,431 | 8,431 |
| Panino | 1,955 | 1,955 | 1,955 |

LPG-td's rejections as printed come from single-precision times. MO-DaE_YAHSP's 72 rejections are plans with an
instant whose actions have no executable order; [dae_unordered.py](../provenance/dae_unordered.py) proves it for each.

## Results

Seed 1 of every planner, re-timed. Instances solved; mean hv over each band.

| | small (75) | medium (75) | large (72) | all (222) |
|---|---|---|---|---|
| LPG-td | 48; 0.97 | 13; 0.77 | 7; 0.66 | 68; 0.80 |
| OPTIC | 13; 0.38 | 3; 0.18 | 2; 0.18 | 18; 0.24 |
| Kairos | 45; 0.91 | 8; 0.40 | 5; 0.36 | 58; 0.56 |
| MO-DaE_YAHSP | 14; 0.62 | 9; 0.37 | 5; 0.26 | 28; 0.42 |
| Panino | 44; 0.90 | 21; 0.53 | 1; 0.13 | 66; 0.53 |
| solved by at least one | 62 | 31 | 11 | 104 |

Across seeds (range over the three seeds; the three pooled in brackets):

| | small | medium | large | all |
|---|---|---|---|---|
| LPG-td, solved | 48–49 | 11–13 | 7 | 67–69 (78) |
| LPG-td, mean hv | 0.97–0.98 | 0.76–0.77 | 0.63–0.66 | 0.79–0.80 (0.83) |
| MO-DaE_YAHSP, solved | 13–14 | 9–10 | 4–5 | 27–28 (30) |
| MO-DaE_YAHSP, mean hv | 0.60–0.62 | 0.37–0.40 | 0.25–0.26 | 0.42 (0.46) |

The greedy scheduler ([greedy_eval.py](../provenance/greedy_eval.py), `tools/greedy.cpp`) reaches the whole front on 68
of the 71 symmetric instances. It enumerates every multiset of landings, so it does not apply to the asymmetric
families.

[paper_numbers.py](../paper_numbers.py) writes all of these numbers, and those of the figures, to
`paper/results/S1_suite_eval`.

## Rescoring

`bash verify_raw.sh SOLVER`, which `make planners` runs, unpacks [raw-pack/](../raw-pack/), rebuilds the scoring
bundle, rescores the converted plans and compares the results with the committed ones (pods.md aside, as it reads
machine details the pack leaves out). The planners' full logs and
original output files are not included, so the conversion from those outputs cannot be repeated.
