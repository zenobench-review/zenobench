# Map-family illustration

The five panels are illustrative schematics, not released instances or experimental
results. They follow the website overview's map design: a common hub baseline,
labelled hub circles, family-coloured cities and light hub-city flight edges.
Explicit coordinates and rendering choices are recorded in `manifest.json`.

Coordinates were selected to show the defining layouts without overlapping markers.
The renderer uses one isotropic scale per panel. It checks symmetry for the first
two panels, alignment for beyond-goal and off-centre-line, and crossing for the
between-hubs example. No direct hub-hub edge is drawn. Central-city flights are
omitted, as stated in the caption.

Regenerate with `python paper/scripts/gen_map_families.py` (ReportLab 4.4.9).
Use `--check` to verify geometry and deterministic PDF/SVG output.
Both commands are included in `make examples` and `make check-examples`.
