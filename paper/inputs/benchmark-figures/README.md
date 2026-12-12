# Benchmark figure inputs

Regenerate the five approved figures and the BF number record with:

```sh
python paper/scripts/gen_benchmark_figures.py
python paper/scripts/gen_benchmark_figures.py --check
```

The Python environment must contain `reportlab==4.4.9`. The script has no network,
source-checkout, solver, planner-run or ignored-directory dependency.

`front_figures.py` is an unchanged snapshot of the approved plotting code at
`paper@BF`. Its font files and licence are in
`fonts/`. `score_front.py` is pinned to solver commit
`solver@scorer`; its full commit and hash are in `provenance.json`.

`instances.json` contains the 222 instance metadata records, exact fronts,
no-transfer fronts and point classes. At import, every exact front was checked
against both the committed suite descriptors and certified statistics and the
original evaluation bundle. Metadata were checked against the committed suite
index. `points.tsv` contains the 56,328 distinct validated objective points,
with their planner and seed. The script reconstructs the plotting code's file
layout only in a temporary directory.

`expected/` contains the approved plotted tables. Regeneration requires exact
agreement with all five tables and byte-identical SVGs. PDF metadata and file
identifiers are deterministic, so `--check` also compares PDF bytes. The PDF
drawings and embedded fonts match the originals, while their metadata differ.
`provenance.json` records the frozen input hashes, original source-file hashes,
original figure hashes and import checks. `evaluation-manifest.json` preserves
the evaluation's generated provenance snapshot; no planner experiments are run.

The pooled-front figure includes all planners and recorded seeds. Complementarity,
positions and point classes use seed 1. Positions averages within-front bin
fractions over the same 106 fronts with at least five points. Classes aggregates
individual points over all 222 instances. Coordination compares exact fronts
with and without transfers on the 72 instances where they differ.

Only `union`, `complement`, `positions`, `classes` and `coordination` are generated.
The separate illustrative `union_example` is deliberately excluded.
