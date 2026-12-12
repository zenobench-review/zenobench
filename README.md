# ZenoBench

Code, proofs and data behind the paper: the exact solver `zeno`, its Lean formalization and verified checker,
the 222-instance benchmark with certified Pareto fronts, the planner evaluation, and the scripts that produce
every number, table and figure of the paper.

| Folder | Contents |
|---|---|
| `solver/` | `zeno` (C++): generates instances, computes exact fronts and certificates, writes PDDL |
| `lean/` | Lean 4 formalization and the verified checker `zeno-check`; `lean/proofs/proofs.pdf` |
| `benchmark/` | the benchmark: instances, PDDL, fronts, plans, certificates, descriptors, `MANIFEST.sha256` |
| `tools/` | `check_benchmark.py`, `score_front.py`, `describe_front.py`, `pool.py`, `greedy.cpp` |
| `construction/` | the candidate pool and the selection rule that produced the benchmark |
| `planners/` | raw planner outputs, scored results and their rescoring; `provenance/` holds the code that ran the planners |
| `paper/` | result records, inputs, generators and the generated figures, tables and numbers |
| `website/`, `docs/` | website and companion sources, and the built site |

Records keep the paths of the trees they were made in; `PATHS.md` maps them to this layout.

## Requirements

- CMake 3.21 or later and a C++23 compiler.
- Lean through `elan`; the toolchain is in `lean/lean-toolchain`.
- Python 3.12 or later with `pip install -r requirements.txt`. The price-bound experiment needs Python 3.12 or
  3.13 (OR-Tools).
- For `make paper` and `make examples`: the FriBiDi library, so that Pillow has Raqm (`brew install fribidi` or
  `apt install libfribidi0`). `make examples` also needs Node.js with `sharp`. For `make website`: Quarto and Pandoc.

## Reproduce

Run `make build` first. Each other target is independent.

| Paper item | Command | Expected |
|---|---|---|
| Formalization | `make lean` | build succeeds; axioms `propext`, `Classical.choice`, `Quot.sound` |
| 222 certificates, both checkers | `make certificates` | `222 instances (222 certified); 0 failures` |
| Every number, table and figure | `make paper` | every generator reports its outputs up to date |
| Planner results (S1) | `make planners` | every result reproduced from the pack; `S1: identical` |
| Benchmark coverage (S3) | `make coverage` | same counts as `paper/results/S3_suite_coverage`; times depend on the machine |
| Selection | `make selection` | 205 and 42 rows reproduced (about 30 min) |
| Price-bound experiment (E14) | `make e14` | `[PASS]` on a small sample; the recorded run used 300 instances |
| Website and companion | `make website` | `docs/` rebuilt |

`make all` runs build, lean, certificates, paper, planners and coverage.

## Licence

Code under Apache-2.0 (`LICENSE`); data, documentation and website under CC-BY-4.0 (`LICENSES/`). See `NOTICE`.
