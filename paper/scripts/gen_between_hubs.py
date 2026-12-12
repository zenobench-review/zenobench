"""Draw the between-hubs figure from the data snapshot (PDF with embedded fonts, needs ReportLab)."""
from pathlib import Path
import hashlib
import json
import reportlab
from reportlab.graphics.shapes import Drawing, String, Line, Circle, Rect, Polygon, Group
from reportlab.graphics import renderSVG, renderPDF
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen.canvas import Canvas
from reportlab.lib.colors import HexColor

import argparse
import csv
import tempfile
from fractions import Fraction

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--check', action='store_true', help='verify sources and generated outputs without writing')
args = parser.parse_args()
ROOT = Path(__file__).resolve().parents[2]
temporary = tempfile.TemporaryDirectory() if args.check else None
OUT = Path(temporary.name) if temporary else ROOT / 'paper/generated'
OUT.mkdir(parents=True, exist_ok=True)
record_path = ROOT / 'paper/inputs/between-hubs/validated-points.json'
data = json.loads(record_path.read_text())
for name, source in data['source_files'].items():
    actual = hashlib.sha256((ROOT / source['path']).read_bytes()).hexdigest()
    assert actual == source['sha256'], f'Changed source: {name}'
front = [tuple(p) for p in data['exact_front']]
description = json.loads((ROOT / data['source_files']['description']['path']).read_text())['descriptors']['front']
assert front == [tuple(p) for p in description['points']]
assert data['point_classes'] == description['classes']
nh_path = ROOT / data['source_files']['no_transfer_front']['path']
without_transfers = {tuple(map(int, line.split())) for line in nh_path.read_text().splitlines() if line.strip()}
assert without_transfers == {tuple(p) for p in data['no_transfer_front']}
assert len(front) == 8 and set(front) - without_transfers == {(1434, 10453)}

def hypervolume(points):
    # The same normalized reference as the evaluation, calculated exactly.
    c0, c1 = min(c for c, _ in front), max(c for c, _ in front)
    t0, t1 = min(t for _, t in front), max(t for _, t in front)
    r = Fraction(len(front), len(front) - 1)
    normalized = sorted({(Fraction(c-c0, c1-c0), Fraction(t-t0, t1-t0)) for c, t in points})
    area, lowest = Fraction(0), r
    for c, t in normalized:
        if c < r and t < lowest:
            area += (r-c) * (lowest-t)
            lowest = t
    return area

def table(name):
    with (ROOT / data['source_files'][name]['path']).open() as stream:
        return list(csv.DictReader(stream, delimiter='\t'))

scores = {'seed1': table('seed1_scores'), 'pooled': table('pooled_scores')}
for who, row in data['planners'].items():
    reached = set(front) & {tuple(p) for p in row['all_valid_objective_points']}
    assert reached == {tuple(p) for p in row['recovered']}
    assert len(reached) == row['reached_exact_count']
    entries = scores['seed1' if who in ('lpg', 'dae') else 'pooled']
    score = next(r for r in entries if r['id'] == data['instance_id'] and r['planner'] == who)
    assert int(score['reached']) == len(reached)
    hv = float(hypervolume(row['all_valid_objective_points']) / hypervolume(front))
    assert round(hv, 4) == float(score['hv']) == row['hv'], who

font_dir = Path(reportlab.__file__).parent / 'fonts'
pdfmetrics.registerFont(TTFont('Figure', font_dir / 'Vera.ttf'))
pdfmetrics.registerFont(TTFont('Figure-Bold', font_dir / 'VeraBd.ttf'))

W, H = 504, 188  # exactly 7 inches, matching the manuscript text width
d = Drawing(W, H)
d.initialFontName = 'Figure'
d.initialFontSize = 8.5
ink, muted, grid = '#1D2B34', '#52606B', '#E1E6E9'
blue, accent = '#245A7D', '#B44021'
text_boxes = []

def text(x, y, value, size=8.5, color=ink, anchor='start', bold=False):
    font = 'Figure-Bold' if bold else 'Figure'
    value = str(value)
    width = pdfmetrics.stringWidth(value, font, size)
    left = x - (width if anchor == 'end' else width/2 if anchor == 'middle' else 0)
    text_boxes.append((left, y-size*0.2, left+width, y+size*0.8, value))
    d.add(String(x, y, value, fontName=font, fontSize=size,
                 fillColor=HexColor(color), textAnchor=anchor))

def line(x1, y1, x2, y2, color=grid, width=0.5):
    d.add(Line(x1, y1, x2, y2, strokeColor=HexColor(color), strokeWidth=width))

def dot(x, y, radius=2.1, color=ink):
    d.add(Circle(x, y, radius, fillColor=HexColor(color), strokeColor=None))

d.add(Rect(0, 0, W, H, fillColor=HexColor('#FFFFFF'), strokeColor=None))
text(2, 176, '(a) Map', 9, bold=True)
text(147, 176, '(b) Exact front', 9, bold=True)
text(343, 176, '(c) Recovery', 9, bold=True)

# Equal scales preserve the stored map geometry. Labels are landing costs.
def mapxy(p):
    return 9+p[0]*0.037, 104+p[1]*0.037

ci, cg = mapxy(data['coordinates']['CI']), mapxy(data['coordinates']['CG'])
cities = [mapxy(p) for p in data['coordinates']['cities']]
for city in cities:
    line(*ci, *city, color='#CBD6DE', width=0.55)
    line(*cg, *city, color='#CBD6DE', width=0.55)
for x, y in cities:
    dot(x, y, 2.2)
label_positions = [(66, 134, 'start'), (25, 148, 'end'), (64, 107, 'start'),
                   (85, 60, 'start'), (43, 153, 'start')]
for (x, y), tax, (lx, ly, anchor) in zip(cities, data['costs'], label_positions):
    if tax == 534:
        line(x+1, y+3, lx+2, ly-3, muted, 0.4)
    if tax == 895:
        line(x+2, y-3, lx-3, ly+4, muted, 0.4)
    text(lx, ly, tax, 8.5, anchor=anchor)
for label, (x, y) in [('I', ci), ('G', cg)]:
    d.add(Rect(x-3, y-3, 6, 6, fillColor=HexColor(blue), strokeColor=None))
    text(x, y-15, label, 9, blue, 'middle')

# Discrete Pareto points: no interpolating line suggesting extra feasible points.
px, py, pw, ph = 173, 37, 146, 125
def frontxy(p):
    return px+(p[0]-1000)/4800*pw, py+(p[1]-9300)/1850*ph

for value in [9500, 10000, 10500, 11000]:
    y = frontxy((1000, value))[1]
    line(px, y, px+pw, y, grid, 0.4)
    text(px-6, y-2.7, f'{value/1000:g}', 8, muted, 'end')
for value in [1000, 3000, 5000]:
    x = frontxy((value, 9300))[0]
    line(x, py, x, py-3, muted, 0.5)
    text(x, py-13, f'{value/1000:g}', 8, muted, 'middle')
line(px, py, px+pw, py, muted, 0.65)
line(px, py, px, py+ph, muted, 0.65)
text(px+pw/2, 8, 'Cost (×10³)', 8.5, anchor='middle')
g = Group()
g.add(String(0, 0, 'Makespan (×10³)', fontName='Figure', fontSize=8.5,
             fillColor=HexColor(ink), textAnchor='middle'))
g.transform = (0, 1, -1, 0, 143, py+ph/2)
d.add(g)

offsets = [(5, 3), (6, 4), (6, -5), (6, -1), (5, 6), (4, 6), (4, 6), (4, 6)]
for i, (p, (dx, dy)) in enumerate(zip(front, offsets)):
    x, y = frontxy(p)
    is_transfer = p not in without_transfers
    if is_transfer:
        r = 3.1
        d.add(Polygon([x,y+r,x+r,y,x,y-r,x-r,y],
                      fillColor=HexColor(accent),strokeColor=None))
    else:
        dot(x, y, 2.1)
    text(x+dx, y+dy, chr(65+i), 8.5, accent if is_transfer else ink,
         bold=is_transfer)

names = [('lpg', 'LPG-td'), ('kairos', 'Kairos'), ('dae', 'MO-DaE'),
         ('panino', 'Panino'), ('optic', 'OPTIC')]
gx, step, first_y, row_step = 402, 13.25, 135, 21
for j in range(8):
    text(gx+j*step, 154, chr(65+j), 8.5,
         accent if j == 2 else ink, 'middle', j == 2)
for r, (key, label) in enumerate(names):
    y = first_y-r*row_step
    text(390, y-2.8, label, 8.5, anchor='end')
    reached = {tuple(p) for p in data['planners'][key]['recovered']}
    for j, point in enumerate(front):
        filled = point in reached
        d.add(Rect(gx+j*step-2.7, y-2.7, 5.4, 5.4,
                   fillColor=HexColor(blue) if filled else None,
                   strokeColor=HexColor(blue if filled else '#A2ADB5'),
                   strokeWidth=0.55))

for x0, y0, x1, y1, label in text_boxes:
    assert 0 <= x0 < x1 <= W and 0 <= y0 < y1 <= H, (label, (x0,y0,x1,y1))
for i, a in enumerate(text_boxes):
    for b in text_boxes[i+1:]:
        overlap = min(a[2], b[2])-max(a[0], b[0])
        height = min(a[3], b[3])-max(a[1], b[1])
        assert overlap <= 0 or height <= 0, f'Text overlap: {a[4]} / {b[4]}'

renderSVG.drawToFile(d, str(OUT/'between-hubs-final.svg'))
canvas = Canvas(str(OUT/'between-hubs-final.pdf'), pagesize=(W, H), invariant=1,
                initialFontName='Figure', initialFontSize=8.5)
canvas.setTitle('Between-hubs instance and planner recovery')
canvas.setAuthor('')
renderPDF.draw(d, canvas, 0, 0)
canvas.showPage()
canvas.save()
summary = {
    'experiment': 'BH_between_hubs_example',
    'description': 'The illustrated crossed instance, scored using archived validated plans.',
    'command': 'python paper/scripts/gen_between_hubs.py && python paper/scripts/gen_numbers.py',
    'metrics': {
        'instance': data['instance_id'], 'n': data['properties']['n'],
        'passengers': data['properties']['passengers_t'], 'planes': data['properties']['planes_p'],
        'points': len(front), 'seed': 1,
        'transfer_points': len(set(front) - without_transfers),
        'planners': {who: {'reached': row['reached_exact_count'], 'hv': row['hv']}
                     for who, row in data['planners'].items()},
    },
}
evaluation_manifest = json.loads((ROOT / 'paper/results/S1_suite_eval/manifest.json').read_text())
manifest = {
    'experiment': 'BH_between_hubs_example',
    'source': str(record_path.relative_to(ROOT)),
    'source_sha256': hashlib.sha256(record_path.read_bytes()).hexdigest(),
    'sources_sha256': {item['path']: item['sha256'] for item in data['source_files'].values()},
    'git_sha': evaluation_manifest['git_sha'],
    'git_dirty': evaluation_manifest.get('git_dirty', False),
    'git_sha_note': 'Inherited evaluation provenance; source hashes identify the exact inputs.',
    'cpus': evaluation_manifest['cpus'], 'runtime_s': 0,
    'runtime_note': 'No new planner runs for this illustration.',
    'created_at': data['created_at'],
    'evaluation_manifest': 'paper/results/S1_suite_eval/manifest.json',
    'evaluation_manifest_sha256': hashlib.sha256((ROOT / 'paper/results/S1_suite_eval/manifest.json').read_bytes()).hexdigest(),
    'platform': evaluation_manifest['platform'], 'versions': evaluation_manifest['versions'],
    'seed': 1, 'width_pt': W, 'height_pt': H, 'minimum_font_pt': 8,
    'limits': 'Same evaluation protocol as S1; archived VAL-accepted plans, no new planner runs.',
    'assertions': 'source hashes, front and no-transfer data, recovery sets, score rows, rational hypervolume, text bounds and overlaps',
}
result_dir = ROOT / 'paper/results/BH_between_hubs_example'
for name, obj in [('summary.json', summary), ('manifest.json', manifest)]:
    rendered = json.dumps(obj, indent=2) + '\n'
    if args.check:
        assert (result_dir / name).read_text() == rendered, f'Stale {name}'
    else:
        result_dir.mkdir(parents=True, exist_ok=True)
        (result_dir / name).write_text(rendered)
if args.check:
    for name in ('between-hubs-final.svg', 'between-hubs-final.pdf'):
        assert (ROOT / 'paper/generated' / name).read_bytes() == (OUT / name).read_bytes(), f'Stale {name}'
    temporary.cleanup()
print('between-hubs figure: sources, recovery, HV and outputs ' + ('checked' if args.check else 'generated'))
