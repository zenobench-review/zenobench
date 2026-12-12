# ZenoBench companion

Builds the companion pages from the TeX excerpts in `source/`.

## Build

Requires Python 3.11 or later and Pandoc 3.9. From the repository root:

```sh
python3 website/companion/build.py [--output DIR]
```

The default output is `docs/companion/`. Numbers come from `paper/generated/` and reference numbers from `paper/inputs/companion-refs/*.labels` (refresh with `make companion-refs` after compiling the paper).

The build fails on unresolved references or values, unrendered math, and missing files or anchors. `data/build-manifest.json` records source hashes and checks; `data/resolved-values.json` lists the values used.

Preview:

```sh
python3 -m http.server 8874 --bind 127.0.0.1 --directory docs/companion
```
