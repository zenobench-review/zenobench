# Proofs

`proofs.pdf` proves, in prose, every result the paper and its supplement use. Each result names the
Lean declarations whose kernel proof establishes it.

Rebuild (any TeX Live 2023 or later; packages: amsmath, amssymb, amsthm, enumitem, booktabs,
longtable, geometry, lmodern, hyperref):

    pdflatex proofs.tex && pdflatex proofs.tex && pdflatex proofs.tex
