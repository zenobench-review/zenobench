# Selection (step 8)

Bands on s = 2t - p: small <= 7, medium <= 18, large above; ceiling s <= 144; shape option b; 3 per cell by maximin.

| part | rows |
|---|---|
| core | 180 |
| trap | 8 |
| control | 8 |
| open | 9 |
| **all** | **205** (204 distinct instances) |

Near-duplicates skipped: 0. Cells: 60, 0 with fewer than 3 candidates.

| family | band | shape | taken | candidates |
|---|---|---|---|---|
| asymmetric-beyond-goal | large | concave | 3 | 44 |
| asymmetric-beyond-goal | large | convex | 3 | 40 |
| asymmetric-beyond-goal | large | degenerate | 3 | 197 |
| asymmetric-beyond-goal | large | linear | 3 | 43 |
| asymmetric-beyond-goal | large | mixed | 3 | 360 |
| asymmetric-beyond-goal | medium | concave | 3 | 75 |
| asymmetric-beyond-goal | medium | convex | 3 | 75 |
| asymmetric-beyond-goal | medium | degenerate | 3 | 449 |
| asymmetric-beyond-goal | medium | linear | 3 | 99 |
| asymmetric-beyond-goal | medium | mixed | 3 | 869 |
| asymmetric-beyond-goal | small | concave | 3 | 66 |
| asymmetric-beyond-goal | small | convex | 3 | 88 |
| asymmetric-beyond-goal | small | degenerate | 3 | 305 |
| asymmetric-beyond-goal | small | linear | 3 | 71 |
| asymmetric-beyond-goal | small | mixed | 3 | 321 |
| asymmetric-off-centre-line | large | concave | 3 | 26 |
| asymmetric-off-centre-line | large | convex | 3 | 37 |
| asymmetric-off-centre-line | large | degenerate | 3 | 212 |
| asymmetric-off-centre-line | large | linear | 3 | 47 |
| asymmetric-off-centre-line | large | mixed | 3 | 387 |
| asymmetric-off-centre-line | medium | concave | 3 | 38 |
| asymmetric-off-centre-line | medium | convex | 3 | 68 |
| asymmetric-off-centre-line | medium | degenerate | 3 | 442 |
| asymmetric-off-centre-line | medium | linear | 3 | 62 |
| asymmetric-off-centre-line | medium | mixed | 3 | 946 |
| asymmetric-off-centre-line | small | concave | 3 | 34 |
| asymmetric-off-centre-line | small | convex | 3 | 84 |
| asymmetric-off-centre-line | small | degenerate | 3 | 347 |
| asymmetric-off-centre-line | small | linear | 3 | 56 |
| asymmetric-off-centre-line | small | mixed | 3 | 330 |
| symmetric-clusters | large | concave | 3 | 29 |
| symmetric-clusters | large | convex | 3 | 61 |
| symmetric-clusters | large | degenerate | 3 | 354 |
| symmetric-clusters | large | linear | 3 | 104 |
| symmetric-clusters | large | mixed | 3 | 914 |
| symmetric-clusters | medium | concave | 3 | 52 |
| symmetric-clusters | medium | convex | 3 | 73 |
| symmetric-clusters | medium | degenerate | 3 | 377 |
| symmetric-clusters | medium | linear | 3 | 158 |
| symmetric-clusters | medium | mixed | 3 | 757 |
| symmetric-clusters | small | concave | 3 | 41 |
| symmetric-clusters | small | convex | 3 | 51 |
| symmetric-clusters | small | degenerate | 3 | 247 |
| symmetric-clusters | small | linear | 3 | 92 |
| symmetric-clusters | small | mixed | 3 | 282 |
| symmetric-line | large | concave | 3 | 29 |
| symmetric-line | large | convex | 3 | 55 |
| symmetric-line | large | degenerate | 3 | 371 |
| symmetric-line | large | linear | 3 | 102 |
| symmetric-line | large | mixed | 3 | 948 |
| symmetric-line | medium | concave | 3 | 53 |
| symmetric-line | medium | convex | 3 | 63 |
| symmetric-line | medium | degenerate | 3 | 335 |
| symmetric-line | medium | linear | 3 | 137 |
| symmetric-line | medium | mixed | 3 | 753 |
| symmetric-line | small | concave | 3 | 42 |
| symmetric-line | small | convex | 3 | 53 |
| symmetric-line | small | degenerate | 3 | 288 |
| symmetric-line | small | linear | 3 | 73 |
| symmetric-line | small | mixed | 3 | 289 |

Diversity, STEP's Eq. (8) of the core per family: symmetric-line 0.567, symmetric-clusters 0.519, asymmetric-beyond-goal 0.553, asymmetric-off-centre-line 0.541.

## Pairs

| trap | family | band | trap instances with the trap | tryable | tried | draws | control |
|---|---|---|---|---|---|---|---|
| handover | symmetric-line | small | 180 | 24 | 3 | 4057 | draw 57 of trap instance 3 |
| handover | symmetric-clusters | small | 183 | 33 | 4 | 6003 | draw 3 of trap instance 4 |
| handover | asymmetric-beyond-goal | small | 304 | 33 | 4 | 6270 | draw 270 of trap instance 4 |
| handover | asymmetric-off-centre-line | small | 266 | 39 | 2 | 2443 | draw 443 of trap instance 2 |
| relaxation | symmetric-line | small | 9 | 9 | 1 | 66 | draw 66 of trap instance 1 |
| relaxation | symmetric-clusters | small | 6 | 6 | 1 | 2 | draw 2 of trap instance 1 |
| greedy | symmetric-line | medium | 282 | 149 | 1 | 9 | draw 9 of trap instance 1 |
| greedy | symmetric-clusters | medium | 249 | 132 | 1 | 22 | draw 22 of trap instance 1 |
| waiting | asymmetric-beyond-goal | — | 0 | — | — | — | empty |
| waiting | asymmetric-off-centre-line | — | 0 | — | — | — | empty |

## Inputs

| file | sha256 |
|---|---|
| index.tsv | `6c159f677605a96bda55425ae824560cecb3755d2077779c3002b5acebf08a6d` |
| descriptors.tsv | `f5e118fe89d915740a11777ec44915f166a643441aee33a6fba40bb27946696c` |
| extra.tsv | `7f77a6e0825715c9b4ff5e9f74f3b2aeff3162e2bec639079fadb33ea0ad4731` |
| grid.json | `b5da7d30f5eb57f711c7cb6030c2779d863e11d369b18469834035b4d6eeb11c` |
| spec.json | `a61c14207892f82bcaba3fe1fd75c5f33826a729cf4fd90cca65c5550e981c61` |
| select_suite.py | `fcfda3b44fd65177ad85cb757c52fb8090583d7b301b1ae47ead0e824dbd8a5c` |
| dryrun.py | `f58c9aba55ed600bb9bc5c3047334ffcb121aa29c47f30a4215d3a83410e2803` |
| pool.py | `16829ce205237b06d2c084cc2e6094657f9bb69a12ceb9fcf013299187d14e15` |
| zeno | `5f824395938cc9dce830f7b6ef8386e6c009ea4e520be68a7ad0ad53fb622725` |
| zeno-check | `2beecbc27f301fd49281c32a17785370ce3698c520595b7979a423960b9b8997` |
| greedy | `e716b8458d384dde02a4cbeff45abef15d514e0ba0f2dfd1898962f8404af9e3` |
| **frozen.tsv** | `7db15eab68117accc982f4254cace0b057cc6bd652ca65362b8a946f81c3d3df` |
