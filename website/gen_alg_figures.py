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
            "Both assignments cost 14. On the left both planes visit cities 2 and 3 and can transfer "
            "a passenger at city 2. Both fly for 16 time units. On the right one plane visits only city 2 "
            "and the other only city 3. They fly for 12 and 20 time units. Neither can transfer a "
            "passenger to the other, so these groups cannot be flown as assigned.")
    s.line(360, 10, 360, 462, "af-rule")
    cols: list[dict[str, Any]] = [
        dict(x=0, ok=True, title="Admissible", X="X = {2, 2, 3, 3}", groups=[[2, 3], [2, 3]],
             rows=[["0", "1", "0", "1 odd"], ["0", "1", "0", "1 odd"]], col=["0", "2", "0", "all even"],
             marks=[(0, 1), (1, 1)], col_ok=True, row_ok=[True, True],
             edges=[(0, 2), (0, 3), (1, 2), (1, 3)], hnote="Both planes visit city 2",
             result="Cost 14    ·    Flying times 16 and 16"),
        dict(x=370, ok=False, title="Inadmissible", X="X = {2, 2, 3, 3}", groups=[[2, 2], [3, 3]],
             rows=[["0", "1", "0", "1 odd"], ["0", "0", "1", "1 odd"]], col=["0", "1", "1", "two odd"],
             marks=[(0, 1), (1, 2)], col_ok=False, row_ok=[True, True],
             edges=[(0, 2), (1, 3)], hnote="No shared city",
             result="Cost 14    ·    Flying times 12 and 20"),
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
            s.text(bx + 75, 154, "2 landings", "af-muted af-small")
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
                    s.rect(xs[j] - 11, y - 15, 22, 20, f"af-chip {CITY[j + 1]}", rx=3)
                ok = c["row_ok"][r] if j == 3 else None
                s.text(xs[j], y, v + (" ✓" if ok else ""), "af-small" if j == 3 else "af-strong")
        s.line(x0 + 20, 270, x0 + 340, 270, "af-rule")
        s.text(x0 + 50, 288, "column", "af-muted af-small")
        for j, v in enumerate(c["col"]):
            mark = (" ✓" if c["col_ok"] else " ✗") if j == 3 else ""
            cls = "af-small " + ("af-ok" if c["col_ok"] else "af-bad") if j == 3 else "af-strong"
            s.text(xs[j], 288, v + mark, cls)
        s.text(x0 + 10, 318, "Planes and the cities they visit", "af-label", "start")
        planes = {0: (x0 + 110, 344), 1: (x0 + 240, 344)}
        cities = ({2: (x0 + 140, 398), 3: (x0 + 210, 398)} if c["ok"]
                  else {2: (x0 + 110, 398), 3: (x0 + 240, 398)})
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
    s.text(360, 490, "Each plane needs a transfer. A transfer needs two landings at the same city.", "af-strong")
    s.write()


def link_tree() -> None:
    s = Svg("fig-link-tree", 720, 320,
            "Plane 1 carries passenger 1 to city 2 at time 3, returns empty, then takes passenger 2 "
            "through city 3. Plane 2 takes passenger 3 through city 3, flies empty to city 2 and "
            "collects passenger 1 at time 13. Both planes finish at time 16.")
    # A tick marks each transfer. Short bars show the empty parts of each return trip.
    s.text(15, 23, "Two planes, three passengers", "af-strong", "start")
    s.text(700, 23, "Cost 14    ·    Makespan 16", "af-muted", "end")
    x = lambda time: 110 + 36 * time
    bars = [(44, 0, 3, "Passenger 1", "CI → 2", "af-c2"),
            (44, 3, 6, "Empty", "2 → CI", "af-box"),
            (44, 6, 16, "Passenger 2", "CI → 3 → CG", "af-c3"),
            (160, 0, 10, "Passenger 3", "CI → 3 → CG", "af-c3"),
            (160, 10, 13, "Empty", "CG → 2", "af-box"),
            (160, 13, 16, "Passenger 1", "2 → CG", "af-c2")]
    for k, y in enumerate([44, 160], 1):
        s.text(14, y + 22, f"Plane {k}", "af-strong", "start")
        s.text(14, y + 42, "16 units", "af-muted", "start")
    for y, a, b, label, route, cls in bars:
        s.rect(x(a) + 1, y, x(b) - x(a) - 2, 54, f"af-bar {cls}", rx=3)
        cx = (x(a) + x(b)) / 2
        s.text(cx, y + 22, label, "af-strong")
        s.text(cx, y + 41, route, "af-muted")
    s.arrow(f"M{x(3)},98 V136 H{x(13)} V158", "af-edge af-dash")
    s.text(x(8), 126, "Passenger 1 waits in city 2 from time 3 to 13", "af-strong")
    s.line(x(0), 238, x(16), 238, "af-axis")
    s.text(14, 257, "Time", "af-muted", "start")
    for t in (0, 3, 6, 10, 13, 16):
        s.line(x(t), 238, x(t), 244, "af-axis")
        s.text(x(t), 260, str(t), "af-strong")
    s.text(14, 300, "Transfer", "af-muted", "start")
    s.rect(142, 279, 104, 32, "af-box")
    s.rect(550, 279, 104, 32, "af-box")
    s.text(194, 300, "Plane 1", "af-strong")
    s.text(602, 300, "Plane 2", "af-strong")
    s.arrow("M246,295 H374")
    s.chip(398, 295, 2)
    s.arrow("M422,295 H548")
    s.write()


def return_route() -> None:
    s = Svg("return-route", 600, 228,
            "Solid arrows group three empty flights from CG to city 2 to city 1 to CI. "
            "Plane 1 flies the first at time 6 and the last at time 1. Plane 2 flies the "
            "middle leg at time 3. The timelines show the same flights in execution order.")
    s.text(10, 17, "Empty flights in route order", "af-strong", "start")
    for i, label in enumerate(["CG", "2", "1", "CI"]):
        cx = 39 + i * 174
        s.rect(cx - 22, 34, 44, 33, "af-box")
        s.text(cx, 55, label, "af-strong")
        if i < 3:
            s.arrow(f"M{cx + 22},51 h128")
            s.text(cx + 86, 43, ["Plane 1 at 6", "Plane 2 at 3", "Plane 1 at 1"][i], "af-small")
    s.text(10, 96, "The same flights in time order", "af-strong", "start")
    for i, (y, legs) in enumerate([
            (111, [(0, 1, "CI→1", 1), (1, 2, "1→CI", 0), (2, 6, "CI → 2 → CG", 2),
                   (6, 7, "CG→2", 0), (7, 8, "2→CG", 3)]),
            (155, [(0, 3, "CI → 2", 3), (3, 5, "2 → 1", 0), (5, 8, "1 → CG", 1)])], 1):
        s.text(10, y + 23, f"Plane {i}", "af-strong", "start")
        for a, b, route, passenger in legs:
            cx = 80 + (a + b)*31
            s.rect(81 + a*62, y, (b-a)*62-2, 38, "af-box" if passenger else "af-bar af-c2")
            s.text(cx, y + 15, route, "af-small")
            s.text(cx, y + 31, f"P{passenger}" if passenger else "Empty", "af-small af-muted" if passenger else "af-small af-strong")
    for t in range(9):
        s.text(80 + 62*t, 214, str(t), "af-muted")
    s.text(10, 214, "Time", "af-muted", "start")
    s.write()


def pipeline() -> None:
    s = Svg("fig-pipeline", 720, 620,
            "Flowchart. An asymmetric instance yields a certified front or bounds with open gaps. Otherwise: reduce (gcd, "
            "dominated cities), levels and one-plane table, settle every level, breakpoints, plans, "
            "certificate. Settling one level: compute L and U; if L equals U the level is settled; else if "
            "q_max is at most 2, zeno takes U as E; else compute U3; if L equals U3 or q_max is at most 3, "
            "zeno takes U3 as E; else run the transfer-forest DP.")
    cx, w = 124, 228

    def step(y, title, sub, cls="af-box", x=cx, width=w):
        s.rect(x - width / 2, y, width, 50 if sub else 34, cls, rx=6)
        s.text(x, y + 21, title, "af-strong")
        if sub:
            s.text(x, y + 39, sub, "af-muted af-small")

    step(10, "Instance", "d, d̄, c, t, p, flights")
    s.arrow(f"M{cx},60 L{cx},84")
    step(84, "Symmetric (S)?", "", "af-box af-decision")
    s.arrow(f"M{cx + w / 2},101 L{300},101")
    s.text(cx + w / 2 + 14, 95, "no", "af-muted af-small", "start")
    step(76, "Non-symmetric search", "Certified front or bounds with open gaps", x=478, width=344)
    s.arrow(f"M{cx},118 L{cx},146")
    s.text(cx + 8, 136, "yes", "af-muted af-small", "start")
    left = [("Reduce", "scale times and remove cities"),
            ("Levels and table", "G[m][τ] for the required levels"),
            ("Find the minimum cost", "E(T) by sweep or search"),
            ("Breakpoints", "(E(T), 2gT) where E drops"),
            ("Plans", "transfer forest to plan, checkPlan"),
            ("Certificate", "plans and lower bounds")]
    y = 146
    for i, (t, sub) in enumerate(left):
        step(y, t, sub, "af-box af-hl" if t == "Find the minimum cost" else "af-box")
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
                 (360, "qₘₐₓ ≤ 2?", "E = U", "check front"),
                 (444, "Add chains to get U₃(T)", None, None),
                 (504, "L = U₃ or qₘₐₓ ≤ 3?", "E = U₃", "check front")]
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
            step(y + 58, "Transfer forest DP", "", "af-box af-hl", x=rx, width=rw)
        else:
            s.arrow(f"M{rx},{y + 34} L{rx},{nxt}")
            s.text(rx + 8, y + 54, "no", "af-muted af-small", "start")
    s.write()


if __name__ == "__main__":
    admissible()
    link_tree()
    pipeline()
    return_route()
