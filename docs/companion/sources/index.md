This companion contains the material that supports the paper but is not needed to follow its central results. The supplement retains the model, core proofs, certificate guarantees, benchmark selection and experimental protocol. The pages below preserve the additional proofs and detailed records.

| To do | Start here |
|---|---|
| Build the solver, check certificates or reproduce results | [Artifacts and reproduction](reproduction.html) |
| Examine missed points and recovery across the front | [Extended experimental results](extended-results.html) |
| Study the earlier matched experiment with prices on and off | [Price-bound experiment](price-bound.html) |
| Read broader structural proofs, endpoint variants and algorithm details | [Additional mathematical results](mathematical-notes.html) |
| Inspect certificate formats and the optional split bound | [Certificate reference](certificates.html) |
| Find a mathematical result in the Lean development | [Formalization map](formalization.html) |

## Scope of the records

The benchmark results, the earlier price-bound experiment and a fresh rerun are different records. The price experiment used a separate small-instance sample and an earlier solver. Its results should not be read as certification rates for the released benchmark.

The reproduction guide also distinguishes three levels of access. The committed tables suffice to rebuild aggregate numbers. The scoring package additionally permits rescoring stored converted plans using their recorded validation verdicts. Repeating conversion from every original planner output requires files that the scoring package does not preserve. A fresh experiment produces new measurements.

Certification concerns the zero-separation mathematical transport model. PDDL validation and matching a certificate to the intended instance are separate checks. The article uses positive durations and the full triangle inequality. The additional mathematical notes retain the original converse proofs under weaker or alternative assumptions, including the hub-detour case. The certificate reference retains the work bound for general potentials. The formalization map keeps the original formal hypotheses and links to these broader proofs.

## Data and source provenance

The [build manifest](data/build-manifest.json) records hashes of the source excerpts and numerical inputs used to make these pages. [Resolved values](data/resolved-values.json) retain each result's record and key. No experiment is rerun while building the companion.

The records referenced throughout use these names in the review package:

- `S1`: planner scores and recovery counts.
- `S3`: suite descriptors and certificate-checking measurements.
- `BF` and `BH`: data used by the benchmark figures.
- `E14`: the separate price-bound experiment.

The [front-recovery example](data/front-recovery.json) includes its exact, recovered and missing objective pairs. Its plot is available as [SVG](assets/front-recovery.svg) and [PNG](assets/front-recovery.png). The other extended figures are [recovery along the front](assets/benchmark-positions.svg) and [recovery by point class](assets/benchmark-classes.svg).

These pages are prepared for the [anonymous review repository](https://github.com/zenobench-review/zenobench). The publication step is separate from the local build. Exact commands and artifact requirements are given in the [reproduction guide](reproduction.html).

## Source archive

The original excerpts preserve full moved statements, proofs, protocol details and numerical macro calls:

- [Mathematical results and implementation notes](sources/theory-extras.tex).
- [Certificate extensions and format reference](sources/certificate-extras.tex).
- [Experimental figures and operational records](sources/experimental-extras.tex).
- [Original reproduction guide](sources/reproduction-guide.tex).
- [Price-bound experiment](sources/price-bound-experiment.tex).
- [Formalization map](sources/formal-status.tex).

Each rendered page also links to its resolved TeX source. Numerical macros have been expanded there from the recorded inputs. The raw archives retain historical headings and prose for comparison; the rendered pages provide navigation and update cross-references to the accompanying supplement.
