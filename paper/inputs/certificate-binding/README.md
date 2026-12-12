# Binding the shipped certificates to their instances

This is an executable matching audit of the exact 222 certificate files in
`benchmark/certificates/`. It does not generate replacement certificates, run
the solver, prove checker soundness, or validate a PDDL encoding.

From the repository root, with Python 3.11 or later:

```sh
python3 paper/scripts/check_binding.py --check
```

Expected: `binding: 222/222 shipped certificates match their inputs; 5 negative
controls rejected; evidence up to date`.

Without an option the script audits and prints its verdict without writing.
`--write` explicitly regenerates `report.json` and
`paper/generated/certificate-inventory.tex`. The report is deterministic: it
records hashes of the input index, every certificate/data/description file and
both audit scripts, rather than a machine name or timestamp. `--suite PATH`
selects a copied suite while retaining the same saved evidence for comparison.

## What is checked

- Exactly the 222 indexed instances have certificate files, with no duplicate IDs
  or additional certificates. Data and certificate hashes agree with the saved
  index and descriptions.
- The instance dimensions, hub durations and costs agree. Durations are positive,
  costs are nonnegative and the intended central table is symmetric with a zero
  diagonal and positive off-diagonal entries.
- Every central-flight entry listed by a certificate equals the intended table
  in both directions. Every listed assumption holds on that intended table.
- The certificate's front equals the saved reference front.
- The format and bound-kind inventory covers every fastest bound and every gap.
  Version 1 has an implicit `closed` fastest bound. Its 90 cases are counted
  separately from the 132 explicit version-2 fastest records.

The five negative controls change a passenger count, the reference front, an
assumption token, a listed central entry, and an intended central duration so
that its stated hub-triangle assumption fails. All mutations are in memory.
No shipped file is changed.

The binding predicates are an unmodified copy of the previously reviewed
`suite/perf/bind.py`, now `paper/scripts/certificate_binding.py`, SHA-256
`fcb0d2322944f5db3602c4e62e7753ba1d6b71e36fc0539ea078cb6f556140e4`.
The wrapper adds the frozen-suite inventory, input hashes, dimension checks and
negative controls. No performance measurements or performance harness are
required.

This audit targets the canonical released format-1 and format-2 files. It is
not a replacement for either certificate parser/checker. Run `tools/check_benchmark.py`
with the C++ and Lean executables separately to check certificate acceptance.
The equality with the intended instance is an additional executable check; it
is not part of the Lean proof and does not establish PDDL correspondence.
