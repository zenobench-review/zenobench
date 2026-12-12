"""Draw five family schematics, or use --check to verify saved outputs."""
from __future__ import annotations

import argparse
import json
import math
import tempfile
from itertools import combinations
from pathlib import Path

from reportlab.graphics import renderPDF, renderSVG
from reportlab.graphics.shapes import Circle, Drawing, Line, Rect, String
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfgen.canvas import Canvas

ROOT = Path(__file__).resolve().parents[2]
MANIFEST = ROOT / 'paper/inputs/map-families/manifest.json'
OUT = ROOT / 'paper/generated'
W, H = 504, 88
INK, EDGE, WHITE = map(HexColor, ['#1D2B34', '#BFC7CE', '#FFFFFF'])


def load_maps() -> list[dict]:
    maps = json.loads(MANIFEST.read_text())['maps']
    assert len(maps) == 5 and len({m['family'] for m in maps}) == 5
    for item in maps:
        assert item['hubs'] == [[0, 0], [1, 0]]
        city = item['cities']
        distances = [(math.hypot(x, y), math.hypot(x-1, y)) for x, y in city]
        crossed = any((a-c)*(b-d) < -1e-9 for (a,b),(c,d) in combinations(distances, 2))
        if item['family'].startswith('symmetric-'):
            assert all(abs(x-.5) < 1e-9 for x, _ in city)
        elif item['family'] == 'asymmetric-off-centre-line':
            assert len({x for x, _ in city}) == 1 and 0 < city[0][0] < .5
            assert not crossed
        elif item['family'] == 'asymmetric-beyond-goal':
            assert all(x > 1 for x, _ in city) and not crossed
        else:
            assert all(0 < x < 1 for x, _ in city) and crossed
    return maps


def draw(maps: list[dict]) -> Drawing:
    font_dir = ROOT / 'paper/inputs/benchmark-figures/fonts'
    for name, basename in [('MapFigure', 'qhvr'), ('MapFigure-Bold', 'qhvb')]:
        face = pdfmetrics.EmbeddedType1Face(str(font_dir / (basename + '.afm')),
                                          str(font_dir / (basename + '.pfb')))
        pdfmetrics.registerTypeFace(face)
        pdfmetrics.registerFont(pdfmetrics.Font(name, face.name, 'WinAnsiEncoding'))
    d = Drawing(W, H)
    d.initialFontName = 'MapFigure'
    d.initialFontSize = 9
    d.add(Rect(0, 0, W, H, fillColor=WHITE, strokeColor=None))

    def text(x, y, value, size=9, bold=False, color=INK):
        font = 'MapFigure-Bold' if bold else 'MapFigure'
        width = pdfmetrics.stringWidth(value, font, size)
        assert 0 <= x-width/2 and x+width/2 <= W
        assert 0 <= y-size*.2 and y+size*.8 <= H
        d.add(String(x, y, value, fontName=font, fontSize=size,
                     fillColor=color, textAnchor='middle'))

    panel = W/5
    for number, item in enumerate(maps):
        center = panel*(number+.5)
        text(center, 77, item['title'], bold=True)
        xmax = max(1, *(x for x, _ in item['cities']))
        scale = 76/xmax
        def project(point):
            x, y = point
            return center-38+x*scale, 36+y*scale
        hubs = [project(p) for p in item['hubs']]
        city = [project(p) for p in item['cities']]
        for x, y in city:
            for hx, hy in hubs:
                d.add(Line(hx, hy, x, y, strokeColor=EDGE, strokeWidth=.45))
        for (x,y),(xx,yy) in combinations(city, 2):
            assert math.hypot(x-xx,y-yy) > 4.6, 'Overlapping city markers'
        for x, y in city:
            assert number*panel+6 < x < (number+1)*panel-6
            assert 6 < y < 67
            assert all(math.hypot(x-hx,y-hy) > 9 for hx,hy in hubs)
            d.add(Circle(x, y, 2.15, fillColor=HexColor(item['color']),
                         strokeColor=WHITE, strokeWidth=.35))
        for label, (x,y) in zip(('I', 'G'), hubs):
            d.add(Circle(x, y, 5.4, fillColor=INK, strokeColor=None))
            text(x, y-2.8, label, 8, bold=True, color=WHITE)
    return d


def render(destination: Path) -> None:
    destination.mkdir(parents=True, exist_ok=True)
    drawing = draw(load_maps())
    renderSVG.drawToFile(drawing, str(destination/'map-families.svg'))
    canvas = Canvas(str(destination/'map-families.pdf'), pagesize=(W, H), invariant=1,
                    initialFontName='MapFigure', initialFontSize=9)
    canvas.setAuthor('')
    canvas.setTitle('The five ZenoBench map families')
    renderPDF.draw(drawing, canvas, 0, 0)
    canvas.showPage()
    canvas.save()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    if args.check:
        with tempfile.TemporaryDirectory() as directory:
            temporary = Path(directory)
            render(temporary)
            for name in ('map-families.pdf', 'map-families.svg'):
                assert (OUT/name).read_bytes() == (temporary/name).read_bytes(), f'Stale {name}'
        print('map families: schematic geometry, marker spacing and generated files checked')
    else:
        render(OUT)
        print('map families: generated five illustrative family schematics')


if __name__ == '__main__':
    main()
