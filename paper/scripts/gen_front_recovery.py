#!/usr/bin/env python3
"""Regenerate the front-recovery figure from the saved LPG-td seed-1 points.

--archive re-extracts the points from the evaluation output, using the solver checkout given by --solver.
"""
from pathlib import Path
import csv
import hashlib
import json
import math
import subprocess
import types
import argparse
import os
import shutil
import tempfile

from reportlab.graphics import renderSVG
from reportlab.graphics.charts.lineplots import LinePlot
from reportlab.graphics.shapes import Drawing, String, Line
from reportlab.graphics.widgets.markers import makeMarker
from reportlab.lib import colors

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--check', action='store_true', help='check saved data, SVG and approved PNG hash without Node.js')
parser.add_argument('--archive', type=Path, help='also verify the saved points against the archived VAL-valid plans')
parser.add_argument('--solver', type=Path, help='solver checkout for --archive verification only')
args = parser.parse_args()
root = Path(__file__).resolve().parents[2]
output = root / 'paper/generated'
temporary = tempfile.TemporaryDirectory() if args.check else None
out = Path(temporary.name) if temporary else output
record_path = root / 'paper/inputs/front-recovery/validated-points.json'
record = json.loads(record_path.read_text())
iid = record['instance']
source = root / 'benchmark/statsjson' / (iid + '.json')
problem_path = root / 'benchmark/pddl' / (iid + '.pddl')
front = sorted((p['cost'], p['makespan']) for p in json.loads(source.read_text())['front'])
recovered = [tuple(p) for p in record['recovered']]
missing = [tuple(p) for p in record['missing']]
score = record['score']
provenance = {key: value for key, value in record.items() if key != 'approved_plot'}


def require(condition, message):
    if not condition:
        raise SystemExit('front recovery: ' + message)


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


require(front == [tuple(p) for p in record['exact_front']], 'saved exact front differs from the suite')
require(len(recovered) == len(set(recovered)) and set(recovered) <= set(front), 'invalid recovered points')
require(missing == sorted(set(front) - set(recovered)), 'missing points disagree with the recovered set')
require(len(front) == score['front'] and len(recovered) == score['found'], 'saved point counts disagree')
require(missing == [(12, 15587), (39, 12486)], 'the figure annotations no longer match this example')
for name, digest in record['sources_sha256'].items():
    if name.startswith('suite/'):
        require(sha256(root / name) == digest, 'committed source changed: ' + name)
seed_scores = root / f"planners/results/seeds/s{record['seed']}/instances.tsv"
with seed_scores.open() as stream:
    rows = [row for row in csv.DictReader(stream, delimiter='\t')
            if row['id'] == iid and row['planner'] == 'lpg']
require(len(rows) == 1, 'expected one LPG-td seed score for the figure instance')
row = rows[0]
require(int(row['k']) == len(front) and int(row['reached']) == len(recovered), 'seed score counts changed')
require(f"{score['hv']:.4f}" == row['hv'], 'seed score hypervolume changed')

if args.archive:
    archive = args.archive
    if not args.solver:
        raise SystemExit('--archive needs --solver, a checkout of the solver repository')
    solver = args.solver
    verdicts = archive / 'val-retimed/lpg' / (iid + '.tsv')
    code = subprocess.check_output(['git', '-C', str(solver), 'show',
                                   record['scorer_commit'] + ':bench/tools/score_front.py'], text=True)
    scorer = types.ModuleType('archived_scorer')
    exec(compile(code, 'archived_score_front.py', 'exec'), scorer.__dict__)
    problem = scorer.Problem.__new__(scorer.Problem)
    problem._read_costs(problem_path.read_text())
    points = []
    inputs = [source, problem_path, verdicts]
    with verdicts.open() as stream:
        for row in csv.DictReader(stream, delimiter='\t'):
            if f"-s{record['seed']}." not in row['plan'] or row['val'] != 'valid':
                continue
            plan = archive / 'retimed/lpg' / iid / row['plan']
            cost, makespan = problem.plan_point(plan.read_text().splitlines(), str(plan))
            points.append((cost, math.floor(makespan + 1e-9)))
            inputs.append(plan)
    archived_recovered = sorted(set(scorer.nondominated(points)))
    require(archived_recovered == recovered, 'archived plans give different recovered points')
    require(scorer.score(front, points) == score, 'archived plans give different scores')
    hashes = {('suite/' + str(path.relative_to(root / 'suite'))
               if path.is_relative_to(root / 'suite') else 'archive/' + str(path.relative_to(archive))): sha256(path)
              for path in inputs}
    require(hashes == record['sources_sha256'], 'archived input hashes differ from the saved record')

out.mkdir(parents=True, exist_ok=True)
dwg = Drawing(480, 300)
plot = LinePlot()
plot.x, plot.y, plot.width, plot.height = 70, 48, 382, 210
plot.data = [recovered, missing]
plot.joinedLines = 0
plot.xValueAxis.valueMin, plot.xValueAxis.valueMax = 0, 65
plot.xValueAxis.valueSteps = [0, 10, 20, 30, 40, 50, 60]
plot.yValueAxis.valueMin, plot.yValueAxis.valueMax = 12000, 18000
plot.yValueAxis.valueSteps = [12000, 14000, 16000, 18000]
for axis in (plot.xValueAxis, plot.yValueAxis):
    axis.labels.fontName = 'Helvetica'
    axis.labels.fontSize = 10
    axis.strokeColor = colors.HexColor('#6b7280')
blue, orange = colors.HexColor('#25638c'), colors.HexColor('#b75b22')
for idx, (shape, color) in enumerate([('FilledCircle', blue), ('FilledDiamond', orange)]):
    plot.lines[idx].symbol = makeMarker(shape)
    plot.lines[idx].symbol.size = 7
    plot.lines[idx].symbol.fillColor = color
    plot.lines[idx].symbol.strokeColor = color
dwg.add(plot)
dwg.add(String(261, 16, 'Cost', fontName='Helvetica', fontSize=11, textAnchor='middle'))
dwg.add(String(15, 274, 'Makespan', fontName='Helvetica', fontSize=11))
dwg.add(String(452, 279, f"{score['found']} of {len(front)} points recovered     HV = {score['hv']:.4f}", fontName='Helvetica', fontSize=11, textAnchor='end'))
for x, shape, color, label in [(118, 'FilledCircle', blue, 'Recovered by LPG-td'), (297, 'FilledDiamond', orange, 'Missing exact point')]:
    marker = makeMarker(shape)
    marker.x, marker.y, marker.size = x, 244, 7
    marker.fillColor = marker.strokeColor = color
    dwg.add(marker)
    dwg.add(String(x + 11, 240.5, label, fontName='Helvetica', fontSize=10))
for cost, makespan, labelx, labely in [(12, 15587, 170, 187), (39, 12486, 317, 92)]:
    px = plot.x + cost / 65 * plot.width
    py = plot.y + (makespan - 12000) / 6000 * plot.height
    dwg.add(Line(px + 4, py + 3, labelx - 4, labely + 2, strokeColor=orange, strokeWidth=0.7))
    dwg.add(String(labelx, labely, f'({cost}, {makespan:,})', fontName='Helvetica', fontSize=9, fillColor=orange))
renderSVG.drawToFile(dwg, str(out / 'front-recovery.svg'))
if not args.check:
    # Rasterise the SVG with node and its sharp module, both taken from the PATH.
    node = shutil.which('node')
    if node is None:
        raise SystemExit('regenerating front-recovery.png needs node, with the sharp module, on the PATH')
    env = os.environ.copy()
    subprocess.run([
        node, '-e', "const sharp=require('sharp');"
        "sharp(process.argv[1],{density:180}).flatten({background:'#ffffff'}).png().toFile(process.argv[2]);",
        str(out / 'front-recovery.svg'), str(out / 'front-recovery.png')], check=True, env=env)
(out / 'front-recovery-provenance.json').write_text(json.dumps(provenance, indent=2) + '\n')
if args.check:
    for name in ('front-recovery.svg', 'front-recovery-provenance.json'):
        require((output / name).exists() and (output / name).read_bytes() == (out / name).read_bytes(),
                name + ' is stale: regenerate Figure 2')
    require(sha256(output / 'front-recovery.png') == record['approved_plot']['png_sha256'],
            'PNG differs from the approved plot')
    require(sha256(out / 'front-recovery.svg') == record['approved_plot']['svg_sha256'],
            'SVG differs from the approved plot')
    temporary.cleanup()
print('front recovery: saved validated points and figure ' + ('checked' if args.check else 'generated')
      + ('; archived plans verified' if args.archive else ''))
