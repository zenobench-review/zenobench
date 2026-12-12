# Selection of asymmetric-between-hubs by the grid's cells (6 Dec 2026)

The core rule (design.md section 7, rules 1-4) on the family described whole by solver solver@suite-checkers. Bands on s = 2t - p, ceiling s <= 144, shape option b, 3 per cell by maximin. Near-duplicates skipped: 0.

Eligible only when certified; the share of the family's pool instances (s <= ceiling) that solver@suite-checkers certifies:

| band | certified | pool |
|---|---|---|
| small | 156 | 157 |
| medium | 140 | 213 |
| large | 35 | 70 |

Taken / candidates per cell:

| band | degenerate | linear | convex | concave | mixed |
|---|---|---|---|---|---|
| small | 3/68 | 3/19 | 3/6 | 3/10 | 3/53 |
| medium | 3/56 | 3/20 | 3/11 | 3/5 | 3/48 |
| large | 3/16 | 3/6 | 3/4 | 0/0 | 3/9 |

**42 instances** in 14 cells.

## Inputs

| file | sha256 |
|---|---|
| index.tsv | `593279ac3995a8dbc7287aa2cfb12a3d749489027ec2290cd384dc8d13bdc632` |
| descriptors.tsv | `a869410f14d42ff4e985d36fd4d8bb03134ce30503878005844bad5d6719e2b7` |
| extra.tsv | `ffabfb09b42ef2595a132b0f3f5c99e619cf0ab2277c6c2c662fc5fb88729d1e` |
| grid.json | `b5da7d30f5eb57f711c7cb6030c2779d863e11d369b18469834035b4d6eeb11c` |
| select_cells.py | `4c69a93825236dc3797f72ac43af2102db31fe4fd6934ab3cc4700c4e30b4c69` |
| select_suite.py | `f09111e7b77f00e5fc305ee06419fed741dc93a7c5a22f88de8b94b7e37f5a97` |
| dryrun.py | `227d6917b8b700af8587aeac562f1929851117f87d073630de2846e573453325` |
| **frozen.tsv** | `21c19ffaee71c91466adbaab1938d9df56e8440e323a70ccda4d5114d9ce0858` |
