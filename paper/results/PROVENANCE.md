# Provenance of the values written by hand in the paper

Most numbers in the paper are generated: `\result{EXP}{key}` reads `paper/results/<EXP>/summary.json`.
This file covers the rest:
- the planner configuration tables (Table 3 in the main text and its fuller version in Appendix B);
- the protocol constants and the execution setup written as text.

Each value points to the line or manifest key it comes from. Line numbers refer to this repository at the commit that adds or
last changes this file.

## Planner versions

| Value | Source |
|---|---|
| LPG-td 1.4, OPTIC `770a60c` | `planners/results/README.md:26` |
| Kairos 1.0.7 | `planners/results/README.md:27`; `planners/pod/kairos.py:2` |
| Panino `67c8c08` | `planners/results/README.md:27` |
| MO-DaE_YAHSP `cf58125e`, with an empty-population guard and the archive printed on running out of memory | `planners/results/README.md:28-30`; `planners/pod/dae.py:30`; build: `planners/dae-build.sh` |

## Budgets per instance and seed

| Value | Source |
|---|---|
| 60 s of wall time per search (all but MO-DaE_YAHSP) | `planners/pod/run.py:237` (`--seconds` default); `kairos.py:258`; `panino.py:143` |
| LPG-td also `-cputime 60`, `-n 100` | `planners/pod/run.py:55-56` |
| LPG-td and OPTIC: two initial searches, 9 weighted sums, up to 9 cost limits (at most 20 searches) | `planners/pod/run.py:4`; `planners/mzt.py:62-64`, `:83` (weights), `:91` (cost limits) |
| Kairos: up to 9 deadlines and 9 cost limits, one thread | `planners/pod/kairos.py:14`, `:152` (`--threads 1`) |
| Panino: one initial horizon, up to 19 tighter horizons (20 searches) | `planners/pod/panino.py:8`, `:11`, `:49` (`GRID = 19`) |
| MO-DaE_YAHSP: one run of 1,200 user-CPU seconds, killed at 1,200 + 120 s of wall time | `planners/pod/dae.py:4`, `:8-9`, `:61` (`GRACE = 120`), `:152` |
| Seeds 1–3 for LPG-td; OPTIC once | `planners/pod/run.py:44` (`SEEDS`) |
| Seeds 1–3 for MO-DaE_YAHSP | `planners/pod/dae.py:4`, `:7` |

## Memory limits per search

| Value | Source |
|---|---|
| 4 GiB of address space (LPG-td, OPTIC, Kairos, MO-DaE_YAHSP) | `planners/pod/run.py:45` (`MEM`), `:86-91`; `dae.py:9`; `kairos.py:26-27` |
| Kairos's own limit, 3,072 MiB | `planners/pod/kairos.py:259` |
| Panino: 3 GiB Java heap, 8 GiB of address space, one physical core (`taskset`), `ActiveProcessorCount=1` | `planners/pod/panino.py:14-18`, `:50` (`JAVA_AS`), `:51` (`JVM`), `:97` |

## Execution setup

| Value | Source |
|---|---|
| Linux x86-64 containers, 4 vCPUs and 8 GB each, AMD EPYC 4565P and 9575F | `paper/results/S1_suite_eval/manifest.json`, key `platform` |
| Ubuntu 20.04 for the temporal planners, Ubuntu 22.04 for Panino | `planners/results/README.md:31-32`; `planners/pod/setup-extra.sh:6-8`; `planners/pod/setup-panino.sh:2`, `:19` |
| One search per two vCPUs by default | `planners/pod/run.py:236` (`--jobs`) |
| Host-speed check: a fixed single-core Python workload; hosts above 1.2 CPU s were replaced | `planners/pod/run.py:213-214`; `planners/results/README.md:75`; `planners/results/slow-hosts.tsv` |

## Benchmark construction and checking

| Value | Source |
|---|---|
| Five minutes and 1.5 GiB per solver or checker run in the candidate pool | `construction/pool/spec.json:3679-3681` (`limits.timeout_s`, `limits.memory_gib`) |
| Checking times measured one check at a time on an Apple M4 Max under macOS | `paper/results/S3_suite_coverage/manifest.json`, keys `platform`, `runtime_note` |
