#!/usr/bin/env python3
"""Write the diagrams of solver/algorithm.qmd as inline SVG: algorithm/_fig-*.md.

Colours are classes of styles/algorithm.css (.af-*), so the diagrams follow the light and dark themes.
"""
from __future__ import annotations

from html import escape
from pathlib import Path
from typing import Any

OUT = Path(__file__).resolve().parent / "algorithm"
CITY = {1: "af-c1", 2: "af-c2", 3: "af-c3"}


class Svg:
    def __init__(self, name: str, w: int, h: int, alt: str):
        self.name, self.w, self.h, self.alt, self.parts = name, w, h, alt, []

    def add(self, s: str) -> None:
        self.parts.append(s)

    def text(self, x, y, s, cls="", anchor="middle") -> None:
        self.add(f'<text x="{x}" y="{y}" text-anchor="{anchor}" class="{cls}">{escape(s)}</text>')

    def rect(self, x, y, w, h, cls, rx=4) -> None:
        self.add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" class="{cls}"/>')

    def line(self, x1, y1, x2, y2, cls="af-edge") -> None:
        self.add(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" class="{cls}"/>')

    def arrow(self, d: str, cls="af-edge") -> None:
        self.add(f'<path d="{d}" class="{cls}" marker-end="url(#{self.name}-arrow)"/>')

    def chip(self, x, y, city, size=26) -> None:
        self.rect(x - size / 2, y - size / 2, size, size, f"af-chip {CITY[city]}", rx=3)
        self.text(x, y + 4.5, str(city), "af-strong")

    def write(self) -> None:
        marker = (f'<defs><marker id="{self.name}-arrow" viewBox="0 0 10 10" refX="9" refY="5" '
                  'markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
                  '<path d="M0,0 L10,5 L0,10 z" class="af-head"/></marker></defs>')
        svg = (f'<svg class="af" viewBox="0 0 {self.w} {self.h}" role="img" aria-label="{escape(self.alt)}">'
               + marker + "".join(self.parts) + "</svg>")
        (OUT / f"_{self.name}.md").write_text("```{=html}\n" + svg + "\n```\n", encoding="utf-8")


def admissible() -> None:
    s = Svg("fig-admissible", 720, 500,
            "Two splits of four landings between two planes. Left, groups {2, 3} and {2, 3}: the parity "
            "matrix marks city 2 in both rows, every column is even, and the graph H is connected with two "
            "even planes. Right, groups {1, 3} and {2, 2}: column 2 is forced to hold a single one, and in H "
            "plane 2 and city 2 form a component with one even plane.")
    s.line(360, 10, 360, 462, "af-rule")
    cols: list[dict[str, Any]] = [
        dict(x=0, ok=True, title="Admissible", X="X = {2, 2, 3, 3}", groups=[[2, 3], [2, 3]],
             rows=[["0", "1", "0", "1: odd"], ["0", "1", "0", "1: odd"]], col=["0", "2", "0", "all even"],
             marks=[(0, 1), (1, 1)], col_ok=True, row_ok=[True, True],
             edges=[(0, 2), (0, 3), (1, 2), (1, 3)], hnote="one component, two even planes",
             result="cost 14, δ = 8 and 8: the point (14, 16)"),
        dict(x=370, ok=False, title="Not admissible", X="X = {1, 2, 2, 3}", groups=[[1, 3], [2, 2]],
             rows=[["a", "0", "b", "a + b = 1"], ["0", "1", "0", "1: odd"]], col=["a", "1", "b", "city 2 odd"],
             marks=[(1, 1)], col_ok=False, row_ok=[None, True],
             edges=[(0, 1), (0, 3), (1, 2)], hnote="{plane 2, city 2}: one even plane",
             result="cost 22, δ = 7 and 6: not a candidate"),
    ]
    for c in cols:
        x0 = c["x"]
        s.text(x0 + 175, 26, c["title"], "af-strong " + ("af-ok" if c["ok"] else "af-bad"))
        s.text(x0 + 175, 46, c["X"], "af-muted")
        s.text(x0 + 10, 76, "Groups", "af-label", "start")
        for k, g in enumerate(c["groups"]):
            bx = x0 + 20 + k * 170
            s.rect(bx, 86, 150, 74, "af-box")
            s.text(bx + 75, 106, f"Plane {k + 1}", "af-strong")
            for j, city in enumerate(g):
                s.chip(bx + 58 + j * 34, 127, city)
            s.text(bx + 75, 154, "size 2: even", "af-muted af-small")
        s.text(x0 + 10, 186, "Parity matrix h", "af-label", "start")
        xs = [x0 + 110, x0 + 160, x0 + 210, x0 + 290]
        for j, head in enumerate(["city 1", "city 2", "city 3", "row sum"]):
            s.text(xs[j], 204, head, "af-muted af-small")
        s.line(x0 + 20, 212, x0 + 340, 212, "af-rule")
        for r, row in enumerate(c["rows"]):
            y = 232 + r * 24
            s.text(x0 + 50, y, f"plane {r + 1}", "af-muted af-small")
            for j, v in enumerate(row):
                if (r, j) in c["marks"]:
                    s.rect(xs[j] - 11, y - 15, 22, 20, "af-chip af-c2", rx=3)
                ok = c["row_ok"][r] if j == 3 else None
                s.text(xs[j], y, v + (" ✓" if ok else ""), "af-small" if j == 3 else "af-strong")
        s.line(x0 + 20, 270, x0 + 340, 270, "af-rule")
        s.text(x0 + 50, 288, "column", "af-muted af-small")
        for j, v in enumerate(c["col"]):
            mark = (" ✓" if c["col_ok"] else " ✗") if j == 3 else ""
            cls = "af-small " + ("af-ok" if c["col_ok"] else "af-bad") if j == 3 else "af-strong"
            s.text(xs[j], 288, v + mark, cls)
        s.text(x0 + 10, 318, "Graph H", "af-label", "start")
        planes = {0: (x0 + 110, 344), 1: (x0 + 240, 344)}
        cities = ({2: (x0 + 140, 398), 3: (x0 + 210, 398)} if c["ok"]
                  else {1: (x0 + 80, 398), 3: (x0 + 140, 398), 2: (x0 + 240, 398)})
        for k, city in c["edges"]:
            (px, py), (cx, cy) = planes[k], cities[city]
            s.line(px, py + 13, cx, cy - 13)
        for k, (px, py) in planes.items():
            s.add(f'<circle cx="{px}" cy="{py}" r="14" class="af-box"/>')
            s.text(px, py + 4.5, f"P{k + 1}", "af-strong af-small")
        for city, (cx, cy) in cities.items():
            s.chip(cx, cy, city)
        s.text(x0 + 175, 432, c["hnote"] + (" ✓" if c["ok"] else " ✗"), "af-small " + ("af-ok" if c["ok"] else "af-bad"))
        s.text(x0 + 175, 454, c["result"], "af-muted")
    s.text(360, 490, "h exists iff every component of H holds an even number of even planes", "af-strong")
    s.write()


def link_tree() -> None:
    s = Svg("fig-link-tree", 720, 352,
            "Left: a tree with plane 1 as root and plane 2 as its child, joined by an edge labelled city 2; "
            "each plane holds a landing in city 2 for the link and a free landing in city 3. Right: the plan "
            "on a time axis from 0 to 16. Plane 1 drops passenger 1 in city 2 from 0 to 6, then crosses "
            "through city 3 with passenger 2 until 16. Plane 2 crosses through city 3 with passenger 3 from "
            "0 to 10, then picks up passenger 1 in city 2 from 10 to 16. Passenger 1 waits in city 2 from "
            "time 3 to time 13.")
    s.text(10, 18, "Link tree of (14, 16)", "af-label", "start")
    for k, y in enumerate([34, 174]):
        s.rect(40, y, 150, 80, "af-box")
        s.text(115, y + 20, "Plane 1 (root)" if k == 0 else "Plane 2", "af-strong")
        s.chip(90, y + 44, 2)
        s.chip(140, y + 44, 3)
        s.text(90, y + 72, "link", "af-muted af-small")
        s.text(140, y + 72, "free", "af-muted af-small")
    s.line(115, 114, 115, 174)
    s.text(124, 148, "city 2", "af-small", "start")
    s.text(115, 282, "(F1) one landing in city 2 at each end", "af-muted af-small")
    s.text(115, 300, "(F2) free landings: 2 − 1 = 1, odd", "af-muted af-small")

    s.line(250, 10, 250, 310, "af-rule")
    x0, unit = 290, 25
    tx = lambda t: x0 + t * unit  # noqa: E731
    s.text(270, 18, "Plan built from it", "af-label", "start")
    bars = [  # row y, start, end, label, route, passenger class
        (46, 0, 6, "drop-off", "CI → 2 → CI, p1", "af-c2"),
        (46, 6, 16, "crossing", "CI → 3 → CG, p2", "af-c3"),
        (166, 0, 10, "crossing", "CI → 3 → CG, p3", "af-c3"),
        (166, 10, 16, "pick-up", "CG → 2 → CG, p1", "af-c2"),
    ]
    s.text(x0, 38, "Plane 1", "af-muted af-small", "start")
    s.text(x0, 158, "Plane 2", "af-muted af-small", "start")
    for y, a, b, label, route, cls in bars:
        s.rect(tx(a) + 1, y, tx(b) - tx(a) - 2, 44, f"af-bar {cls}", rx=3)
        s.text((tx(a) + tx(b)) / 2, y + 18, label, "af-strong af-small")
        s.text((tx(a) + tx(b)) / 2, y + 35, route, "af-muted af-small")
    s.arrow(f"M{tx(3)},92 C{tx(3)},130 {tx(13)},120 {tx(13)},164", "af-edge af-dash")
    s.text(tx(3), 150, "p1 waits in city 2, t = 3 to 13", "af-small", "start")
    s.line(x0, 240, tx(16), 240, "af-axis")
    for t in range(0, 17, 2):
        s.line(tx(t), 240, tx(t), 245, "af-axis")
        s.text(tx(t), 259, str(t), "af-muted af-small")
    s.text(tx(8), 280, "time", "af-muted af-small")
    s.line(tx(16), 34, tx(16), 240, "af-edge af-dash")
    s.text(tx(16) - 4, 230, "M = 16", "af-small", "end")
    s.text(360, 342, "drop-offs first, one pick-up last: the makespan is the largest load, 2 · 8 = 16", "af-strong")
    s.write()


def pipeline() -> None:
    s = Svg("fig-pipeline", 720, 620,
            "Flowchart. Instance; if not symmetric, the non-symmetric bracket. Otherwise: reduce (gcd, "
            "dominated cities), levels and one-plane table, settle every level, breakpoints, plans, "
            "certificate. Settling one level: compute L and U; if L equals U the level is settled; else if "
            "q_max is at most 2, zeno takes U as E; else compute U3; if L equals U3 or q_max is at most 3, "
            "zeno takes U3 as E; else run the link-forest DP.")
    cx, w = 124, 228

    def step(y, title, sub, cls="af-box", x=cx, width=w):
        s.rect(x - width / 2, y, width, 50 if sub else 34, cls, rx=6)
        s.text(x, y + 21, title, "af-strong")
        if sub:
            s.text(x, y + 39, sub, "af-muted af-small")

    step(10, "Instance", "d, c, t, p, flights")
    s.arrow(f"M{cx},60 L{cx},84")
    step(84, "Symmetric (S)?", "", "af-box af-decision")
    s.arrow(f"M{cx + w / 2},101 L{300},101")
    s.text(cx + w / 2 + 14, 95, "no", "af-muted af-small", "start")
    step(76, "Non-symmetric bracket", "solveBracket", x=420, width=230)
    s.arrow(f"M{cx},118 L{cx},146")
    s.text(cx + 8, 136, "yes", "af-muted af-small", "start")
    left = [("Reduce", "divide by the gcd, drop dominated cities"),
            ("Levels and table", "T_lo .. T_hi, G[m][τ]"),
            ("Settle every level", "E(T), by sweep or search"),
            ("Breakpoints", "(E(T), 2gT) where E drops"),
            ("Plans", "link forest to plan, checkPlan"),
            ("Certificate", "gap kinds")]
    y = 146
    for i, (t, sub) in enumerate(left):
        step(y, t, sub, "af-box af-hl" if t == "Settle every level" else "af-box")
        if i < len(left) - 1:
            s.arrow(f"M{cx},{y + 50} L{cx},{y + 72}")
        y += 72

    # one level
    s.rect(270, 182, 440, 420, "af-panel", rx=8)
    s.text(286, 204, "One level T", "af-label", "start")
    s.arrow(f"M{cx + w / 2},{146 + 2 * 72 + 25} L270,{146 + 2 * 72 + 25}", "af-edge af-dash")
    rx, rw = 420, 200
    step(218, "L(T) and U(T)", "", x=rx, width=rw)
    s.arrow(f"M{rx},252 L{rx},276")
    decisions = [(276, "L = U?", "Settled", "L = U"),
                 (360, "q_max ≤ 2?", "E = U", "per-run check"),
                 (444, "U3(T): add chains", None, None),
                 (504, "L = U3, or q_max ≤ 3?", "E = U3", "per-run check")]
    for y, q, res, sub in decisions:
        if res is None:
            step(y, q, "", x=rx, width=rw)
            s.arrow(f"M{rx},{y + 34} L{rx},{y + 60}")
            continue
        step(y, q, "", "af-box af-decision", x=rx, width=rw)
        s.arrow(f"M{rx + rw / 2},{y + 17} L{596},{y + 17}")
        s.text(rx + rw / 2 + 12, y + 11, "yes", "af-muted af-small", "start")
        step(y, res, sub, "af-box af-done", x=650, width=100)
        nxt = y + 84 if y != 360 else 444
        if y == 504:
            s.arrow(f"M{rx},{y + 34} L{rx},{y + 58}")
            s.text(rx + 8, y + 50, "no", "af-muted af-small", "start")
            step(y + 58, "Link-forest DP", "", "af-box af-hl", x=rx, width=rw)
        else:
            s.arrow(f"M{rx},{y + 34} L{rx},{nxt}")
            s.text(rx + 8, y + 54, "no", "af-muted af-small", "start")
    s.write()


if __name__ == "__main__":
    admissible()
    link_tree()
    pipeline()
