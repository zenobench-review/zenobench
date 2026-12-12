# Worked examples

`running` is the symmetric introduction example. `crossed` is the paper's certificate example, the crossed instance that needs a flight between its two cities; its certificate lists that flight. Its `front.cert` is the solver's accepted test certificate `lean/test/certificates/accepted/v2-central-ex510.cert`, without that file's comment lines. Each directory contains the input, complete-front certificate, solver output, checker outputs and provenance manifest.

The examples were reproduced with the clean binary revision recorded in each manifest. The reproduction adds no new general claim and is not a performance measurement.

Build the C++ solver and Lean checker at the recorded revision, then run the three commands in each manifest from that example's directory. Both checker outputs are saved. A certificate's assumptions must hold for the supplied central table, which is not part of the certificate format, apart from the central flights a certificate lists.

`make examples` regenerates all worked-example number macros from these records, and the formalization map from `proof-map.json`. `make check-examples` verifies the saved record hashes, that the crossed certificate, instance and solver summary agree, the price bound recomputed from that certificate, that every declaration of the proof map is declared in the Lean sources (`LEAN=<folder>`, default `lean/`), and the generated files. The figure generators need Python with ReportLab and Pillow: set `FIGURE_PYTHON` to a suitable interpreter if needed.
