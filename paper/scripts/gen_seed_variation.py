#!/usr/bin/env python3
"""Regenerate SV_seed_variation from the three saved per-instance score tables.

Run directly, or use --check to verify the saved summary and provenance without
writing files. No planner execution, git checkout or network access is needed.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
from collections import Counter
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RESULT = ROOT / 'paper/results/SV_seed_variation'
SEEDS = (1, 2, 3)
PLANNERS = ('lpg', 'dae')
BANDS = ('small', 'medium', 'large', 'all')
COMMAND = 'python3 paper/scripts/gen_seed_variation.py'


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def dump(value, depth=0):
    """Keep Decimal precision, including trailing zeros, as JSON numbers."""
    pad, inner = '  ' * depth, '  ' * (depth + 1)
    if isinstance(value, dict):
        return '{\n' + ',\n'.join(inner + json.dumps(k) + ': ' + dump(v, depth + 1)
                                  for k, v in value.items()) + '\n' + pad + '}'
    if isinstance(value, list):
        return '[' + ', '.join(dump(v, depth) for v in value) + ']'
    return str(value) if isinstance(value, Decimal) else json.dumps(value)


def mean(values):
    return sum(values, Decimal(0)) / len(values)


def stats(values, places):
    avg = mean(values)
    sd = (sum((x - avg) ** 2 for x in values) / (len(values) - 1)).sqrt()
    quantum = Decimal(1).scaleb(-places)
    return {name: value.quantize(quantum, rounding=ROUND_HALF_UP)
            for name, value in (('mean', avg), ('sd', sd))}


def build():
    base_path = ROOT / 'paper/results/S1_suite_eval/manifest.json'
    summary_path = ROOT / 'paper/results/S1_suite_eval/summary.json'
    base = json.loads(base_path.read_text())
    cohort_sizes = json.loads(summary_path.read_text())['metrics']['instances']['certified']
    sources = {str(p.relative_to(ROOT)): digest(p) for p in (base_path, summary_path)}
    rows_by_seed = {}
    canonical = None
    for seed in SEEDS:
        path = ROOT / f'planners/results/seeds/s{seed}/instances.tsv'
        sources[str(path.relative_to(ROOT))] = digest(path)
        with path.open(newline='') as stream:
            rows = list(csv.DictReader(stream, delimiter='\t'))
        cells = {(r['id'], r['planner']): r for r in rows}
        if len(cells) != len(rows):
            raise ValueError(f'Duplicate instance/planner in seed {seed}')
        if {r['planner'] for r in rows} != set(PLANNERS):
            raise ValueError(f'Unexpected planners in seed {seed}')
        for planner in PLANNERS:
            group = [r for r in rows if r['planner'] == planner]
            schema = {r['id']: (r['band'], int(r['k'])) for r in group}
            if canonical is None:
                canonical = schema
            if schema != canonical:
                raise ValueError(f'Cohort/front mismatch: seed {seed}, {planner}')
            for band in BANDS:
                selected = [r for r in group if band == 'all' or r['band'] == band]
                if len(selected) != cohort_sizes[band]:
                    raise ValueError(f'Wrong cohort size: seed {seed}, {planner}, {band}')
            for r in group:
                k, reached, solved = (int(r[key]) for key in ('k', 'reached', 'solved'))
                hv = Decimal(r['hv'] or '0')
                if not (k > 0 and 0 <= reached <= k and solved == int(reached == k)
                        and 0 <= hv <= 1):
                    raise ValueError(f'Invalid score: seed {seed}, {planner}, {r["id"]}')
                if int(r['valid']) == 0 and (reached or solved or hv):
                    raise ValueError(f'Nonzero score without valid plan: {r["id"]}')
        rows_by_seed[seed] = rows

    metrics = {'seed_count': len(SEEDS), 'instances': cohort_sizes, 'planners': {}, 'main': {}}
    for planner in PLANNERS:
        metrics['planners'][planner] = {}
        for band in BANDS:
            values = {key: [] for key in ('full', 'points_percent', 'hv')}
            for seed in SEEDS:
                rows = [r for r in rows_by_seed[seed] if r['planner'] == planner
                        and (band == 'all' or r['band'] == band)]
                values['full'].append(Decimal(sum(int(r['solved']) for r in rows)))
                values['points_percent'].append(mean([Decimal(r['reached']) / Decimal(r['k'])
                                                     for r in rows]) * 100)
                values['hv'].append(mean([Decimal(r['hv'] or '0') for r in rows]))
            metrics['planners'][planner][band] = {
                key: stats(scores, 4 if key == 'hv' else 2) for key, scores in values.items()}
            if band == 'all':
                metrics['main'][planner] = stats(values['full'], 1)

        completions = Counter(r['id'] for rows in rows_by_seed.values() for r in rows
                              if r['planner'] == planner and int(r['solved']))
        metrics['main'][planner]['complete_on_some_seeds_only'] = sum(
            count < len(SEEDS) for count in completions.values())

    summary = {'experiment': 'SV_seed_variation',
               'description': 'Variation in planner scores and complete-front recovery across three seeds.',
               'command': COMMAND, 'metrics': metrics}
    manifest = {key: base[key] for key in ('git_sha', 'cpus', 'platform', 'runtime_s',
                                         'created_at', 'versions')}
    manifest.update(experiment='SV_seed_variation', seed=list(SEEDS), command=COMMAND,
                    derived_from='S1_suite_eval; hardware, versions and runtime describe the original runs',
                    method={'aggregate_within_seed_first': True, 'equal_instance_weights': True,
                            'sample_sd_ddof': 1, 'pooled_results_excluded': True,
                            'lpg_shared_parameter_grid': True},
                    sources_sha256=sources, generator_sha256=digest(Path(__file__)))
    return {'summary.json': dump(summary) + '\n', 'manifest.json': dump(manifest) + '\n'}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    output = build()
    if args.check:
        stale = [name for name, text in output.items()
                 if not (RESULT / name).exists() or (RESULT / name).read_text() != text]
        if stale:
            raise SystemExit('Stale seed variation: ' + ', '.join(stale))
        print('seed variation: all cohorts, scores and saved summaries verified')
    else:
        RESULT.mkdir(parents=True, exist_ok=True)
        for name, text in output.items():
            (RESULT / name).write_text(text)
        print('wrote paper/results/SV_seed_variation')


if __name__ == '__main__':
    main()
