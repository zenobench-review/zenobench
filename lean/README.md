# ZenoFront

Lean 4 / Mathlib proofs of the exact MultiZenoTravel front, with two executables: a certificate
checker (`zeno-check`) and a solver for the symmetric front (`zeno-front`). The proofs in prose are
in `proofs/`, one LaTeX file per section.

## Build

Lean and Mathlib `v4.36.0`, pinned in `lakefile.toml` and `lake-manifest.json`.

```sh
lake exe cache get
lake build --wfail                       # warnings, including `sorry`, are errors
lake env lean scripts/CheckAxioms.lean   # axiom audit
lake exe zeno-check FILE                 # check a certificate
lake exe zeno-front FILE                 # front of the instance in a certificate's header
lake exe zeno-front --no-handover FILE   # front of the plans without hand-over
```

## Main results

All names are in the namespace `ZenoFront`.

| Result | Declaration |
|---|---|
| Symmetric front | `minimal_achievable_iff_admissiblePoints_hub`, `minimal_achievable_iff_anywhere_hub` |
| Aligned front | `minimal_achievable_iff_schedPoints_aligned` |
| Front without hand-over | `minimal_achievableNH_iff_oddPoints_hub` |
| Thread front | `isParetoFront_achievable_threadFront` |
| Solvers | `solveFront_isParetoFront_hub`, `solveFrontNH_isParetoFront_hub` |
| Checker, format 1 | `Cert.check_sound_hub` |
| Checker, format 2 | `Cert2.check_sound`, `Cert2.check_sound_aligned`, `Cert2.check_sound_work`, `Cert2.check_sound_price`, `Cert2.checkOdd_sound` |
| Checker, listed central flights | `CentralCert.check_sound_listed`, `CentralCert.checkPrice_sound_listed`, `CentralCert.checkSplit_sound_listed` |

## Trusted base

- Every theorem depends only on `propext`, `Classical.choice` and `Quot.sound`; `native_decide` is
  not used.
- The definitions `Feasible`, `planCost`, `planMakespan`, `achievable` and `IsParetoFront` must
  match the intended model.
- The parser (`parseAnyCert`) and `ZenoCheck.lean` are outside the verified statements, which are
  about the parsed values.
- `zeno-check` runs the checker as compiled code, so its verdict also trusts the Lean compiler.
