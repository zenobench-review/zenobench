#!/usr/bin/env python3
"""Figures and tables on the exact fronts: what transfers buy, what the planners miss, together and apart.

    uv run --no-project --python 3.13 --with-requirements requirements-figures.txt python front_figures.py [FIGURE ...]

FIGURE: union, union_example, coordination, complement, positions, classes, or all (the default).

Reads committed files only, all inside the repository: benchmark/statsjson (the certified fronts, the ones collect.py
scores against), benchmark/nh (the exact fronts with transfers forbidden, pool/handover.py), benchmark/describe
(supported points), planners/results/retimed/instances.tsv (family, size and band of each instance) and
planners/results/points/points.tsv (planner_points.py). Writes, per
figure, planners/results/figures/NAME.pdf and NAME.svg and NAME.tsv, the values plotted; paper_numbers.py reads the tables
for S1. ReportLab 4.4.9 and the other pins of requirements-figures.txt; the
PDFs are written in ReportLab's invariant mode, so a rerun gives the same bytes. Each figure is drawn at its printed size, one column
(238 pt) or the text width (504 pt), so its font sizes are the printed ones (7.5 pt at least, 8 pt for
labels). Explanations of method and selection belong in the captions, not in the figures. MO-DaE_YAHSP is "MO-DaE"
in the figures. The font is TeX Gyre
Heros (fonts/, GUST font licence), a Helvetica clone with Helvetica's metrics, embedded in the PDFs.

union          Main text, one column. The pooled planner front: the nondominated union U of the points of every
               planner and every recorded seed, against the exact front F. Per band, two bars: F's points that U
               reaches or misses, and U's points that are Pareto-optimal or not (F dominates them); their
               denominators differ (|F| and |U|). union.tsv per instance: the exact points U reaches, those every
               planner misses, U's members that are not optimal, U's hypervolume ratio by score_front.py (--score, the
               scorer of collect.py; score_front.py here is solver solver@scorer's, unchanged); columns *_s1: seed 1 only.
union_example  Appendix, one column. F and U of one instance, an illustrative difficult case chosen by a fixed rule:
               among the medium instances with 8 to 12 exact points, the one where U misses the most exact points
               (ties: most members of U that are not optimal, then id).
coordination   Appendix, text width. F (transfers allowed) against F_nh (transfers forbidden; both exact), on the 72
               instances where they differ. Per instance, the largest makespan reduction under the same cost limit:
               the max over F's points (c, T) of (T_nh(c) - T) / T_nh(c), T_nh(c) the least makespan of F_nh at cost
               <= c, so the transfer-free plan may cost less (F's points that F_nh cannot match at any cost are left
               out and counted). Also: whether minimum cost is attainable without transfers, whether F's cheapest
               point needs a transfer, the reduction at the fastest end, the deadlines of F out of reach without
               transfers. Panel a: one dot per instance, its largest reduction; panel b: one instance chosen for a
               large reduction: among the instances with 6 to 12 points and F_nh of at least 3, the largest (ties: id).
complement     Appendix, text width, seed 1 (the seed every planner ran, so each pair compares equal effort). Panel a:
               the exact points the row's planner finds and the column's planner misses, over all instances, and each
               planner's total; panel b: the exact points no other planner reaches, by band, and on how many
               instances. complement.tsv: band (or all), planner, versus (a planner; "total"; "others" for the points
               no other planner reaches), points, instances (those with at least one such point).
positions      Appendix, text width, seed 1. Recovery along the front: each exact point placed by its rank from the
               cheapest to the fastest, in five equal bins of rank (not of distance in cost or makespan), on the fronts
               of at least five points (every bin then holds a point of every front); per front, the share of each
               bin's points reached; averaged over the fronts, each front counting once. positions.tsv: band,
               planner (or any), bin, mean_share, fronts.
classes        Appendix, text width, seed 1. The share of exact points reached per class of point: supported and
               unsupported (describe/, classes; disjoint), and transfer-required (in F but not in F_nh), which
               overlaps both. classes.tsv: band, planner (or any), class, reached, total.
"""
from __future__ import annotations

import argparse
import csv
import importlib.util
import json
import statistics
import sys
from pathlib import Path

from reportlab import rl_config
from reportlab.graphics import renderPDF, renderSVG
from reportlab.graphics.shapes import STATE_DEFAULTS, Circle, Drawing, Group, Line, Polygon, PolyLine, Rect, String
from reportlab.lib import colors
from reportlab.pdfbase import pdfmetrics

rl_config.invariant = 1  # no creation date or random document id in the PDFs
HERE = Path(__file__).resolve().parent
SUITE = HERE.parent / "v1"
RESULTS = HERE / "results-v1"
OUT = RESULTS / "figures"
BANDS = ("small", "medium", "large")
PLANNERS = ("lpg", "optic", "kairos", "dae", "panino")
NAMES = {"lpg": "LPG-td", "optic": "OPTIC", "panino": "Panino", "kairos": "Kairos", "dae": "MO-DaE_YAHSP",
         "any": "any planner"}
SHORT = NAMES | {"dae": "MO-DaE"}  # in the figures; the captions define the abbreviation
COLUMN, TEXT = 238, 504  # printed widths in points: one column and the text width of the paper's two-column layout
BLUE, ORANGE, GREY = colors.HexColor("#25638c"), colors.HexColor("#b75b22"), colors.HexColor("#6b7280")
LIGHT = colors.HexColor("#d1d5db")
# categorical slots 1-5 of the dataviz reference palette (validated: CVD and normal-vision separation pass; contrast
# below 3:1 for four of them, hence a marker shape per planner and the values in the TSV tables)
SERIES = {"lpg": colors.HexColor("#257de0"), "optic": colors.HexColor("#f47230"), "kairos": colors.HexColor("#00b894"),
          "dae": colors.HexColor("#f2a600"), "panino": colors.HexColor("#ee7fac"), "any": colors.black}


def register_fonts() -> None:
    for name, stem in (("Heros", "qhvr"), ("Heros-Bold", "qhvb")):
        face = pdfmetrics.EmbeddedType1Face(str(HERE / "fonts" / f"{stem}.afm"), str(HERE / "fonts" / f"{stem}.pfb"))
        pdfmetrics.registerTypeFace(face)
        pdfmetrics.registerFont(pdfmetrics.Font(name, face.name, "WinAnsiEncoding"))
    # the renderer starts every drawing with the default font, Times-Roman, which the PDF would then list unembedded
    STATE_DEFAULTS["fontName"] = "Heros"


def read_tsv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def write_tsv(path: Path, rows: list[dict[str, object]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, list(rows[0]), delimiter="\t", lineterminator="\n")
        w.writeheader()
        w.writerows(rows)


def front(path: Path) -> list[tuple[int, int]]:
    """(cost, makespan) points, by increasing cost."""
    return sorted((int(a), int(b)) for a, b in (line.split() for line in path.read_text().splitlines() if line.strip()))


def instances() -> dict[str, dict[str, str]]:
    """id -> family, s, band, part, k of the 222 certified instances (one row per planner in the table)."""
    return {r["id"]: r for r in read_tsv(RESULTS / "retimed" / "instances.tsv")}


def exact_front(iid: str) -> list[tuple[int, int]]:
    """The certified front of IID, (cost, makespan) by increasing cost: the front collect.py scores against."""
    stats = json.loads((SUITE / "statsjson" / f"{iid}.json").read_text())
    return sorted((int(p["cost"]), int(p["makespan"])) for p in stats["front"])


def seed_points(seed: str | None) -> dict[tuple[str, str], set[tuple[int, int]]]:
    """(id, planner) -> the planner's points on SEED, or on every seed when SEED is None."""
    out: dict[tuple[str, str], set[tuple[int, int]]] = {}
    for r in read_tsv(RESULTS / "points" / "points.tsv"):
        if seed is None or r["seed"] == seed:
            out.setdefault((r["id"], r["planner"]), set()).add((int(r["cost"]), int(r["makespan"])))
    return out


def nondominated(pts: set[tuple[int, int]]) -> list[tuple[int, int]]:
    best: list[tuple[int, int]] = []
    for c, t in sorted(pts):
        if not best or t < best[-1][1]:
            best.append((c, t))
    return best


# ---------------------------------------------------------------- drawing helpers

def text(d: Drawing, x: float, y: float, s: str, size: float = 7, anchor: str = "start", colour=colors.black,
         bold: bool = False) -> None:
    d.add(String(x, y, s, fontName="Heros-Bold" if bold else "Heros", fontSize=size, fillColor=colour,
                 textAnchor=anchor))


def width(s: str, size: float) -> float:
    return pdfmetrics.stringWidth(s, "Heros", size)


def nice_ticks(lo: float, hi: float, n: int = 5) -> list[float]:
    span = (hi - lo) or 1.0
    raw = span / n
    mag = 10 ** len(str(int(raw))) / 10 if raw >= 1 else 10 ** -len(f"{raw:.10f}".split(".")[1].rstrip("0").lstrip("0"))
    step = min((m * mag for m in (1, 2, 2.5, 5, 10)), key=lambda s: abs(span / s - n))
    ticks, v = [], (lo // step) * step
    while v <= hi + 1e-9:
        if v >= lo - 1e-9:
            ticks.append(round(v, 10))
        v += step
    return ticks


class Axes:
    """A rectangle of the drawing mapped to [xmin, xmax] x [ymin, ymax]."""

    def __init__(self, d: Drawing, x: float, y: float, w: float, h: float,
                 xr: tuple[float, float], yr: tuple[float, float]):
        self.d, self.x, self.y, self.w, self.h = d, x, y, w, h
        self.xr, self.yr = xr, yr

    def sx(self, v: float) -> float:
        return self.x + (v - self.xr[0]) / (self.xr[1] - self.xr[0]) * self.w

    def sy(self, v: float) -> float:
        return self.y + (v - self.yr[0]) / (self.yr[1] - self.yr[0]) * self.h

    def frame(self, xticks, yticks, xfmt=str, yfmt=str, xlabel: str = "", ylabel: str = "", size: float = 7) -> None:
        d = self.d
        d.add(Line(self.x, self.y, self.x + self.w, self.y, strokeColor=GREY, strokeWidth=0.6))
        d.add(Line(self.x, self.y, self.x, self.y + self.h, strokeColor=GREY, strokeWidth=0.6))
        for v in xticks or []:
            d.add(Line(self.sx(v), self.y, self.sx(v), self.y - 2.5, strokeColor=GREY, strokeWidth=0.6))
            text(d, self.sx(v), self.y - size - 3, xfmt(v), size, "middle")
        for v in yticks or []:
            d.add(Line(self.x, self.sy(v), self.x - 2.5, self.sy(v), strokeColor=GREY, strokeWidth=0.6))
            text(d, self.x - 4, self.sy(v) - size / 3, yfmt(v), size, "end")
        if xlabel:
            text(d, self.x + self.w / 2, self.y - 2 * size - 8, xlabel, size + 0.5, "middle")
        if ylabel:
            text(d, self.x - 4, self.y + self.h + 5, ylabel, size + 0.5)


def staircase(ax: Axes, pts: list[tuple[int, int]], colour, w: float = 1.2, dash=None) -> None:
    """The attainment boundary of a front: from each point right to the next point's cost, then down."""
    path: list[float] = []
    for k, (c, t) in enumerate(pts):
        path += [ax.sx(c), ax.sy(t), ax.sx(pts[k + 1][0] if k + 1 < len(pts) else ax.xr[1]), ax.sy(t)]
    ax.d.add(PolyLine(path, strokeColor=colour, strokeWidth=w, strokeDashArray=dash))


def cross(d: Drawing, x: float, y: float, r: float = 2.3, colour=ORANGE) -> None:
    d.add(Line(x - r, y - r, x + r, y + r, strokeColor=colour, strokeWidth=1.1))
    d.add(Line(x - r, y + r, x + r, y - r, strokeColor=colour, strokeWidth=1.1))


def mix(c1, c2, w: float):
    """c1 at w = 0, c2 at w = 1."""
    return colors.Color(*(a + (b - a) * w for a, b in zip(c1.rgb(), c2.rgb())))


def marker(d: Drawing, who: str, x: float, y: float, r: float = 2.2) -> None:
    c, s = SERIES[who], dict(strokeColor=colors.white, strokeWidth=0.5)
    if who in ("lpg", "any"):
        d.add(Circle(x, y, r, fillColor=c, **s))
    elif who == "optic":
        d.add(Rect(x - r, y - r, 2 * r, 2 * r, fillColor=c, **s))
    elif who == "kairos":
        d.add(Polygon([x, y + r * 1.2, x - r * 1.1, y - r * 0.8, x + r * 1.1, y - r * 0.8], fillColor=c, **s))
    elif who == "dae":
        d.add(Polygon([x, y + r * 1.25, x + r * 1.25, y, x, y - r * 1.25, x - r * 1.25, y], fillColor=c, **s))
    else:
        d.add(Polygon([x, y - r * 1.2, x - r * 1.1, y + r * 0.8, x + r * 1.1, y + r * 0.8], fillColor=c, **s))


def legend_row(d: Drawing, x: float, y: float, items, size: float = 7, gap: float = 10) -> float:
    """items: (draw(x, y), label); each draw fills a 12 pt wide key. Returns the end x."""
    for draw, label in items:
        draw(x + 6, y + size / 3)
        text(d, x + 14, y, label, size)
        x += 14 + width(label, size) + gap
    return x


def save(d: Drawing, name: str) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    renderPDF.drawToFile(d, str(OUT / f"{name}.pdf"), initialFontName="Heros")
    renderSVG.drawToFile(d, str(OUT / f"{name}.svg"))


def pct(v: float) -> str:
    return f"{v:g}%"


def thousands(v: float) -> str:
    return f"{v:,.0f}"


# ---------------------------------------------------------------- union

def union_rows(scorer) -> tuple[list[dict[str, object]], dict[str, tuple[list, list]]]:
    meta = instances()
    every, one = seed_points(None), seed_points("1")
    rows, shown = [], {}
    for iid, m in sorted(meta.items()):
        f = exact_front(iid)
        row: dict[str, object] = {"id": iid, "family": m["family"], "band": m["band"], "s": m["s"], "k": len(f)}
        for tag, by in (("", every), ("_s1", one)):
            u = nondominated(set().union(*(by.get((iid, p), set()) for p in PLANNERS)))
            if any(not any(c <= x and t <= y for c, t in f) for x, y in u):
                sys.exit(f"front_figures: a planner point beats the exact front ({iid})")
            row |= {f"union{tag}": len(u), f"reached{tag}": len(set(u) & set(f)),
                    f"missed{tag}": len(set(f) - set(u)), f"not_optimal{tag}": len(set(u) - set(f)),
                    f"hv{tag}": round(scorer.score(f, u)["hv"], 4) if u else 0.0}
            if not tag:
                shown[iid] = (f, u)
        rows.append(row)
    return rows, shown


def union(rows: list[dict[str, object]]) -> None:
    write_tsv(OUT / "union.tsv", rows)
    d = Drawing(COLUMN, 178)
    swatch = lambda c: (lambda x, y: d.add(Rect(x - 4, y - 3.5, 8, 7, fillColor=c, strokeColor=None)))  # noqa: E731
    # a pooled point is optimal exactly when it is an exact point found, so the blue legend entry serves both bars
    legend_row(d, 0, 169, [(swatch(BLUE), "Exact point recovered"), (swatch(LIGHT), "Exact point missed")], size=8)
    legend_row(d, 0, 158, [(swatch(ORANGE), "Nonoptimal point")], size=8)
    ax = Axes(d, 86, 18, COLUMN - 102, 128, (0, 100), (0, 1))
    top = ax.y + ax.h
    for k, band in enumerate(BANDS):
        rs = [r for r in rows if r["band"] == band]
        y = top - k * 43
        exact, reached = sum(r["k"] for r in rs), sum(r["reached"] for r in rs)
        pooled, wrong = sum(r["union"] for r in rs), sum(r["not_optimal"] for r in rs)
        text(d, 0, y - 8, band, 8, bold=True)
        for j, (label, good, total, bad) in enumerate((("Exact front", reached, exact, LIGHT),
                                                       ("Pooled planner front", pooled - wrong, pooled, ORANGE))):
            yb = y - 22 - j * 14
            text(d, ax.x - 4, yb + 2.5, label, 8, "end")
            split = 100 * good / total
            d.add(Rect(ax.sx(0), yb, ax.sx(split) - ax.sx(0), 11, fillColor=BLUE, strokeColor=None))
            d.add(Rect(ax.sx(split), yb, ax.sx(100) - ax.sx(split), 11, fillColor=bad, strokeColor=None))
            text(d, ax.sx(0) + 2.5, yb + 3, f"{good:,}/{total:,}", 7.5, colour=colors.white)
    ax.frame([0, 50, 100], None, xfmt=pct, size=8)
    save(d, "union")
    print("union: written")


def union_example(rows: list[dict[str, object]], shown: dict[str, tuple[list, list]]) -> None:
    example = max((r for r in rows if r["band"] == "medium" and 8 <= r["k"] <= 12),
                  key=lambda r: (r["missed"], r["not_optimal"], [-ord(ch) for ch in r["id"]]))
    f, u = shown[example["id"]]
    write_tsv(OUT / "union_example.tsv",
              [{"id": example["id"], "front": "exact", "cost": c, "makespan": t, "reached": int((c, t) in set(u))}
               for c, t in f] +
              [{"id": example["id"], "front": "pooled", "cost": c, "makespan": t, "reached": int((c, t) in set(f))}
               for c, t in u])
    d = Drawing(COLUMN, 166)
    xs, ys = [c for c, _ in f + u], [t for _, t in f + u]
    px, py = (max(xs) - min(xs)) * 0.06 or 1, (max(ys) - min(ys)) * 0.08 or 1
    # extra room under the fronts for the legend
    ax = Axes(d, 40, 34, COLUMN - 46, 116, (min(xs) - px, max(xs) + px), (min(ys) - 4.5 * py, max(ys) + py))
    ax.frame(nice_ticks(*ax.xr, 4), nice_ticks(*ax.yr, 4), xfmt=thousands, yfmt=thousands, xlabel="Cost",
             ylabel="Makespan", size=8)
    staircase(ax, u, ORANGE, 0.9, dash=[2.5, 1.5])
    staircase(ax, f, BLUE, 1.2)
    fs, us = set(f), set(u)
    for c, t in u:
        if (c, t) not in fs:
            cross(d, ax.sx(c), ax.sy(t))
    for c, t in f:
        d.add(Circle(ax.sx(c), ax.sy(t), 2.4, fillColor=BLUE if (c, t) in us else colors.white, strokeColor=BLUE,
                     strokeWidth=0.9))
    items = []
    if us & fs:
        items.append((lambda x, y: d.add(Circle(x, y, 2.4, fillColor=BLUE, strokeColor=BLUE)), "exact point, reached"))
    if fs - us:
        items.append((lambda x, y: d.add(Circle(x, y, 2.4, fillColor=colors.white, strokeColor=BLUE, strokeWidth=0.9)),
                      "exact point, missed by all planners"))
    if us - fs:
        items.append((lambda x, y: cross(d, x, y), "pooled point, not optimal"))
    for k, item in enumerate(items):
        legend_row(d, ax.x + 4, ax.y + 5 + 11 * (len(items) - 1 - k), [item], size=8)
    save(d, "union_example")
    print(f"union_example: {example['id']}")


# ---------------------------------------------------------------- coordination

def coordination() -> None:
    meta = instances()
    rows, fronts = [], {}
    for iid, m in sorted(meta.items()):
        f, nh = exact_front(iid), front(SUITE / "nh" / f"{iid}.front")
        if not all(any(c <= x and t <= y for c, t in f) for x, y in nh):
            sys.exit(f"front_figures: a point with transfers forbidden beats the exact front ({iid})")
        if set(f) == set(nh):
            continue
        fronts[iid] = (f, nh)
        reductions, unmatched = [], 0
        for c, t in f:
            t_nh = min((y for x, y in nh if x <= c), default=None)
            if t_nh is None:
                unmatched += 1
            else:
                reductions.append((t_nh - t) / t_nh)
        fast, fast_nh = min(t for _, t in f), min(t for _, t in nh)
        rows.append({"id": iid, "family": m["family"], "band": m["band"], "s": m["s"], "k": len(f), "k_nh": len(nh),
                     "transfer_points": len(set(f) - set(nh)),
                     "max_reduction_same_cost_limit": round(max(reductions), 4) if reductions else "",
                     "points_unmatched_at_any_cost": unmatched,
                     "fastest_reduction": round((fast_nh - fast) / fast_nh, 4),
                     "deadlines_unmet_without_transfers": sum(1 for _, t in f if fast_nh > t),
                     "min_cost_without_transfers": int(f[0][0] == nh[0][0]),
                     "cheapest_point_needs_transfer": int(f[0] not in set(nh))})
    write_tsv(OUT / "coordination.tsv", rows)
    example = max((r for r in rows if 6 <= r["k"] <= 12 and r["k_nh"] >= 3),
                  key=lambda r: (r["max_reduction_same_cost_limit"], [-ord(ch) for ch in r["id"]]))

    d = Drawing(TEXT, 186)
    text(d, 0, 176, "a", 9, bold=True)
    a = Axes(d, 62, 44, 180, 124, (0, 40), (0, 3))
    a.frame([0, 10, 20, 30, 40], None, xfmt=pct, xlabel="Largest makespan reduction under the same cost limit",
            size=8)
    for k, band in enumerate(BANDS):
        rs = sorted((r for r in rows if r["band"] == band), key=lambda r: r["max_reduction_same_cost_limit"])
        yc = 2.5 - k
        text(d, a.x - 4, a.sy(yc) - 3, f"{band} ({len(rs)})", 8, "end")
        d.add(Line(a.x, a.sy(yc), a.x + a.w, a.sy(yc), strokeColor=LIGHT, strokeWidth=0.4))
        seen: dict[int, int] = {}
        for r in rs:
            v = 100 * r["max_reduction_same_cost_limit"]
            j = seen.get(int(v), 0)  # a small vertical offset per 1 % bucket, so equal values stay visible
            seen[int(v)] = j + 1
            d.add(Circle(a.sx(v), a.sy(yc) + (0, 1, -1, 2, -2, 3, -3)[j % 7] * 2.8, 1.9, fillColor=BLUE,
                         strokeColor=None, fillOpacity=0.75))
        med = 100 * statistics.median(r["max_reduction_same_cost_limit"] for r in rs)
        d.add(Line(a.sx(med), a.sy(yc) - 12, a.sx(med), a.sy(yc) + 12, strokeColor=ORANGE, strokeWidth=1.3))
    legend_row(d, a.x + a.w - 50, a.y + a.h + 2, [
        (lambda x, y: d.add(Line(x, y - 4, x, y + 4, strokeColor=ORANGE, strokeWidth=1.3)), "median")], size=8)

    f, nh = fronts[example["id"]]
    text(d, 270, 176, "b", 9, bold=True)
    xs, ys = [c for c, _ in f + nh], [t for _, t in f + nh]
    px, py = (max(xs) - min(xs)) * 0.06 or 1, (max(ys) - min(ys)) * 0.08 or 1
    b = Axes(d, 304, 44, TEXT - 310, 124, (min(xs) - px, max(xs) + px), (min(ys) - py, max(ys) + py))
    b.frame(nice_ticks(*b.xr, 4), nice_ticks(*b.yr, 5), xfmt=thousands, yfmt=thousands, xlabel="Cost",
            ylabel="Makespan", size=8)
    staircase(b, nh, ORANGE, 1.0, dash=[2.5, 1.5])
    staircase(b, f, BLUE, 1.2)
    for c, t in nh:
        d.add(Rect(b.sx(c) - 2.2, b.sy(t) - 2.2, 4.4, 4.4, fillColor=colors.white, strokeColor=ORANGE,
                   strokeWidth=0.9))
    for c, t in f:
        d.add(Circle(b.sx(c), b.sy(t), 2.4, fillColor=BLUE, strokeColor=None))
    for k, (draw, label) in enumerate((
            (lambda x, y: (d.add(Line(x - 6, y, x + 6, y, strokeColor=BLUE, strokeWidth=1.2)),
                           d.add(Circle(x, y, 2.4, fillColor=BLUE, strokeColor=None))),
             f"Transfers allowed ({len(f)} points)"),
            (lambda x, y: (d.add(Line(x - 6, y, x + 6, y, strokeColor=ORANGE, strokeWidth=1.0,
                                      strokeDashArray=[2.5, 1.5])),
                           d.add(Rect(x - 2.2, y - 2.2, 4.4, 4.4, fillColor=colors.white, strokeColor=ORANGE,
                                      strokeWidth=0.9))),
             f"Transfers forbidden ({len(nh)} points)"))):
        legend_row(d, b.x + b.w - 134, b.y + b.h - 6 - 12 * k, [(draw, label)], size=8)
    save(d, "coordination")
    print(f"coordination: {len(rows)} instances; example {example['id']}")


# ---------------------------------------------------------------- complement

def complement() -> None:
    meta, by = instances(), seed_points("1")
    reach = {}
    for iid in meta:
        f = set(exact_front(iid))
        for p in PLANNERS:
            reach[iid, p] = by.get((iid, p), set()) & f
    rows: list[dict[str, object]] = []
    table: dict[tuple[str, str, str], tuple[int, int]] = {}
    for band in BANDS + ("all",):
        ids = [i for i, m in meta.items() if band in ("all", m["band"])]
        for a in PLANNERS:
            for b in PLANNERS + ("total", "others"):
                if b == "total":
                    each = [len(reach[i, a]) for i in ids]
                elif b == "others":
                    each = [len(reach[i, a] - set().union(*(reach[i, o] for o in PLANNERS if o != a))) for i in ids]
                elif b == a:
                    continue
                else:
                    each = [len(reach[i, a] - reach[i, b]) for i in ids]
                table[band, a, b] = (sum(each), sum(1 for n in each if n))
                rows.append({"band": band, "planner": a, "versus": b, "points": sum(each),
                             "instances": sum(1 for n in each if n)})
    write_tsv(OUT / "complement.tsv", rows)

    d = Drawing(TEXT, 176)
    x0, cw, ch, top = 58, 44, 22, 136
    text(d, 0, 166, "a", 9, bold=True)
    text(d, 0, top + 16, "row finds,", 8, colour=GREY)
    text(d, 0, top + 6, "column misses", 8, colour=GREY)
    off = max(v[0] for (band, a, b), v in table.items() if band == "all" and b in PLANNERS)
    for j, b in enumerate(PLANNERS):
        text(d, x0 + cw * (j + 0.5), top + 6, SHORT[b], 8, "middle")
    tx = x0 + 5 * cw + 8
    text(d, tx + 22, top + 6, "Total found", 8, "middle")
    for i, a in enumerate(PLANNERS):
        y = top - (i + 1) * ch
        text(d, x0 - 4, y + ch / 2 - 3, SHORT[a], 8, "end")
        for j, b in enumerate(PLANNERS):
            if a == b:
                d.add(Rect(x0 + j * cw, y, cw, ch, fillColor=colors.HexColor("#f3f4f6"), strokeColor=colors.white,
                           strokeWidth=0.8))
                text(d, x0 + (j + 0.5) * cw, y + ch / 2 - 3, "–", 8, "middle", GREY)
                continue
            v = table["all", a, b][0]
            d.add(Rect(x0 + j * cw, y, cw, ch, fillColor=mix(colors.white, BLUE, v / off), strokeColor=colors.white,
                       strokeWidth=0.8))
            text(d, x0 + (j + 0.5) * cw, y + ch / 2 - 3, str(v), 8, "middle",
                 colors.white if v / off > 0.55 else colors.black)
        text(d, tx + 22, y + ch / 2 - 3, str(table["all", a, "total"][0]), 8, "middle")
    d.add(Line(tx - 3, top - 5 * ch, tx - 3, top, strokeColor=LIGHT, strokeWidth=0.6))

    bx = tx + 58
    text(d, bx - 10, 166, "b", 9, bold=True)
    shades = {"small": mix(colors.white, BLUE, 0.35), "medium": mix(colors.white, BLUE, 0.68), "large": BLUE}
    labels = {p: (lambda n, i: f"{n} on {i} instance{'s' * (i != 1)}")(*table["all", p, "others"]) for p in PLANNERS}
    bw = TEXT - 6 - max(width(s, 8) for s in labels.values()) - 4 - bx
    most = max(table["all", p, "others"][0] for p in PLANNERS)
    legend_row(d, bx + 4, 166, [(lambda x, y, c=shades[band]: d.add(Rect(x - 4, y - 3.5, 8, 7, fillColor=c,
                                                                          strokeColor=None)), band)
                                for band in BANDS], size=8, gap=8)
    text(d, bx, top + 6, "Found by no other planner", 8)
    for i, p in enumerate(PLANNERS):
        y = top - (i + 1) * ch
        left = 0
        for band in BANDS:
            v = table[band, p, "others"][0]
            d.add(Rect(bx + bw * left / most, y + 4, bw * v / most, ch - 8, fillColor=shades[band],
                       strokeColor=colors.white, strokeWidth=0.4))
            left += v
        text(d, bx + bw * left / most + 4, y + ch / 2 - 3, labels[p], 8)
    save(d, "complement")
    print("complement: written")


# ---------------------------------------------------------------- positions and classes

def point_records() -> list[dict[str, object]]:
    """One record per exact point: its instance, band, rank bin (None on fronts under five points), classes and the
    planners (seed 1) that reach it."""
    meta, by = instances(), seed_points("1")
    out = []
    for iid, m in sorted(meta.items()):
        f = exact_front(iid)
        nh = set(front(SUITE / "nh" / f"{iid}.front"))
        desc = json.loads((SUITE / "describe" / f"{iid}.json").read_text())["descriptors"]["front"]
        if [tuple(q) for q in desc["points"]] != f:
            sys.exit(f"front_figures: describe/{iid}.json does not list the certified front")
        for k, (q, cls) in enumerate(zip(f, desc["classes"])):
            hits = {p for p in PLANNERS if q in by.get((iid, p), set())}
            out.append({"id": iid, "band": m["band"], "bin": min(4, int(5 * k / (len(f) - 1))) if len(f) >= 5 else None,
                        "supported": cls != "unsupported", "transfer": q not in nh,
                        "hits": hits | ({"any"} if hits else set())})
    return out


def positions(points: list[dict[str, object]]) -> None:
    who = PLANNERS + ("any",)
    per: dict[tuple[str, int], list[dict[str, object]]] = {}
    for r in points:
        if r["bin"] is not None:
            per.setdefault((r["id"], r["bin"]), []).append(r)
    fronts = {i for i, _ in per}
    if any((i, b) not in per for i in fronts for b in range(5)):
        sys.exit("front_figures: a front of five points or more has an empty rank bin")
    band_of = {r["id"]: r["band"] for r in points}
    mean = {}
    rows = []
    for band in BANDS:
        ids = sorted(i for i in fronts if band_of[i] == band)
        for w in who:
            for b in range(5):
                v = statistics.mean(sum(w in r["hits"] for r in per[i, b]) / len(per[i, b]) for i in ids)
                mean[band, w, b] = 100 * v
                rows.append({"band": band, "planner": w, "bin": b, "mean_share": round(v, 4), "fronts": len(ids)})
    write_tsv(OUT / "positions.tsv", rows)
    counts = {band: rows[[r["band"] for r in rows].index(band)]["fronts"] for band in BANDS}

    d = Drawing(TEXT, 170)
    legend_row(d, 48, 160, [(lambda x, y, w=w: (d.add(Line(x - 6, y, x + 6, y, strokeColor=SERIES[w],
                                                           strokeWidth=1.0 if w == "any" else 1.2,
                                                           strokeDashArray=[2.5, 1.5] if w == "any" else None)),
                                                marker(d, w, x, y)), SHORT[w]) for w in who], size=8)
    for j, band in enumerate(BANDS):
        ax = Axes(d, 48 + j * 162, 36, 126, 98, (-0.3, 4.3), (0, 100))
        for v in (25, 50, 75, 100):
            d.add(Line(ax.x, ax.sy(v), ax.x + ax.w, ax.sy(v), strokeColor=LIGHT, strokeWidth=0.4))
        ax.frame([0, 4], [0, 25, 50, 75, 100], xfmt=lambda v: "cheap end" if v == 0 else "fast end",
                 yfmt=(lambda v: f"{v:g}%") if j == 0 else (lambda v: ""), size=8)
        text(d, ax.x + ax.w / 2, ax.y + ax.h + 6, f"{band} ({counts[band]} fronts)", 8, "middle")
        for w in who:
            pts = [(b, mean[band, w, b]) for b in range(5)]
            d.add(PolyLine([v for b, s in pts for v in (ax.sx(b), ax.sy(s))], strokeColor=SERIES[w],
                           strokeWidth=1.0 if w == "any" else 1.2, strokeDashArray=[2.5, 1.5] if w == "any" else None))
            for b, s in pts:
                marker(d, w, ax.sx(b), ax.sy(s), 2.1)
    text(d, 48 + 162 + 63, 4, "Rank along the exact front", 8.5, "middle")
    ylabel = Group(String(0, 0, "Mean exact-point recovery (%)", fontName="Heros", fontSize=8.5, textAnchor="middle"))
    ylabel.transform = (0, 1, -1, 0, 9, 36 + 49)  # rotated a quarter turn, centred on the first panel's axis
    d.add(ylabel)
    save(d, "positions")
    print("positions: written")

def classes(points: list[dict[str, object]]) -> None:
    who = PLANNERS + ("any",)
    groups = (("supported", "supported", ""), ("unsupported", "unsupported", ""), ("transfer", "transfer-", "required*"))
    count = {}
    for band in BANDS:
        for w in who:
            for g, *_ in groups:
                sel = [r for r in points if r["band"] == band and
                       (r["transfer"] if g == "transfer" else r["supported"] == (g == "supported"))]
                count[band, w, g] = (sum(w in r["hits"] for r in sel), len(sel))
    write_tsv(OUT / "classes.tsv", [{"band": b, "planner": w, "class": g, "reached": v[0], "total": v[1]}
                                    for (b, w, g), v in count.items()])

    d = Drawing(TEXT, 188)
    x0, cw, ch, top = 66, 46, 19, 136
    for j, band in enumerate(BANDS):
        gx = x0 + j * (3 * cw + 8)
        text(d, gx + 1.5 * cw, top + 41, band, 8.5, "middle", bold=True)
        for c, (g, l1, l2) in enumerate(groups):
            cx = gx + (c + 0.5) * cw
            text(d, cx, top + (29 if l2 else 21), l1, 8, "middle")
            if l2:
                text(d, cx, top + 20, l2, 8, "middle")
            text(d, cx, top + 6, f"n = {count[band, 'any', g][1]}", 7.5, "middle", GREY)
            for i, w in enumerate(who):
                hit, n = count[band, w, g]
                s = 100 * hit / n
                y = top - (i + 1) * ch
                d.add(Rect(gx + c * cw, y, cw, ch, fillColor=mix(colors.white, BLUE, s / 100),
                           strokeColor=colors.white, strokeWidth=0.8))
                text(d, cx, y + ch / 2 - 3, f"{s:.0f}%", 8.5, "middle", colors.white if s > 55 else colors.black)
    for i, w in enumerate(who):
        y = top - (i + 1) * ch + ch / 2
        marker(d, w, x0 - 7, y)
        text(d, x0 - 13, y - 3, SHORT[w], 8, "end", bold=w == "any")
    text(d, x0, top - 6 * ch - 13, "* also counted as supported or unsupported", 7.5, colour=GREY)
    save(d, "classes")
    print("classes: written")


# ---------------------------------------------------------------- main

FIGURES = ["union", "union_example", "coordination", "complement", "positions", "classes"]


def load_scorer(path: Path):
    spec = importlib.util.spec_from_file_location("score_front", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("figures", nargs="*", choices=FIGURES + ["all"])
    ap.add_argument("--score", type=Path, default=HERE / "score_front.py",
                    help="the scorer of collect.py (default: score_front.py next to this script)")
    a = ap.parse_args()
    names = FIGURES if not a.figures or "all" in a.figures else a.figures
    register_fonts()
    if {"union", "union_example"} & set(names):
        rows, shown = union_rows(load_scorer(a.score))
        if "union" in names:
            union(rows)
        if "union_example" in names:
            union_example(rows, shown)
    if "coordination" in names:
        coordination()
    if "complement" in names:
        complement()
    if {"positions", "classes"} & set(names):
        points = point_records()
        if "positions" in names:
            positions(points)
        if "classes" in names:
            classes(points)
    return 0


if __name__ == "__main__":
    sys.exit(main())
