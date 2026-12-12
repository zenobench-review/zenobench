#!/usr/bin/env python3
"""Audit the shipped suite certificates against their intended instances.

This is an executable input-matching audit, not a certificate checker or a Lean
proof. It never runs a solver, edits an input, or substitutes regenerated
certificates. Python 3.11+, standard library only.

  python3 paper/scripts/check_binding.py          # audit, no outputs changed
  python3 paper/scripts/check_binding.py --write  # save report and inventory macros
  python3 paper/scripts/check_binding.py --check  # compare with saved evidence
"""
from __future__ import annotations

import argparse
from collections import Counter
import csv
import hashlib
import json
from pathlib import Path
import re
import sys

sys.dont_write_bytecode = True
import certificate_binding as binding

ROOT = Path(__file__).resolve().parents[2]
REPORT = ROOT / 'paper/inputs/certificate-binding/report.json'
TEX = ROOT / 'paper/generated/certificate-inventory.tex'
KINDS = {'closed', 'relaxed', 'forest', 'roles', 'balanced', 'work', 'odd',
         'price', 'price-central', 'split', 'lagrangian'}


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def require(ok: bool, message: str) -> None:
    if not ok:
        raise ValueError(message)


def inventory(text: str, front_size: int) -> tuple[int, str, Counter]:
    lines = text.splitlines()
    require(lines[0] in ('zeno-certificate 1', 'zeno-certificate 2'), 'unknown format')
    version = int(lines[0].split()[1])
    fastest_lines = [s.split()[1] for s in lines if s.startswith('fastest ')]
    require(len(fastest_lines) == (version == 2), 'wrong number of fastest records')
    fastest = fastest_lines[0] if fastest_lines else 'closed'
    require(fastest in KINDS, 'unknown fastest-bound kind')
    starts = [i for i, s in enumerate(lines) if s.startswith('lower-bounds ')]
    require(len(starts) == 1, 'wrong number of lower-bounds sections')
    start = starts[0]
    require(int(lines[start].split()[1]) == front_size - 1, 'wrong gap count')
    gaps = [s.split()[:2] for s in lines[start + 1:]
            if re.match(r'^\d+ [a-z][a-z-]*(?: |$)', s)]
    require([int(a) for a, _ in gaps] == list(range(1, front_size)),
            'gap records do not cover exactly the front gaps')
    require(all(k in KINDS for _, k in gaps), 'unknown gap-bound kind')
    return version, fastest, Counter(k for _, k in gaps)


def data_shape(text: str, n: int) -> None:
    d = binding.read_data(text)
    require(all(len(d[k]) == n for k in ('d', 'dbar', 'c')), 'data dimensions')
    require(all(x > 0 for k in ('d', 'dbar') for x in d[k]), 'nonpositive duration')
    require(all(x >= 0 for x in d['c']), 'negative landing cost')
    dc = binding.table(d)
    require(len(dc) == n and all(len(row) == n for row in dc), 'central dimensions')
    require(all(dc[i][i] == 0 for i in range(n)), 'central diagonal')
    require(all(dc[i][j] == dc[j][i] and dc[i][j] > 0
                for i in range(n) for j in range(i + 1, n)), 'central symmetry/positivity')


def mutation_checks(cases: list[dict]) -> list[dict]:
    """Negative controls alter copies in memory, never the released inputs."""
    c = cases[0]
    tests = [('wrong passenger count', binding.bind(c['cert'], c['data'],
              (c['ntp'][0], c['ntp'][1] + 1, c['ntp'][2]), c['front']))]
    altered_front = list(c['front'])
    altered_front[0] = (altered_front[0][0] + 1, altered_front[0][1])
    tests.append(('wrong reference front', binding.bind(c['cert'], c['data'], c['ntp'], altered_front)))
    unknown = re.sub(r'^assume .+$', 'assume UNKNOWN', c['cert'], count=1, flags=re.M)
    tests.append(('unknown assumption', binding.bind(unknown, c['data'], c['ntp'], c['front'])))
    c = next(x for x in cases if binding.read_certificate(x['cert'])['central'])
    lines = c['cert'].splitlines()
    pos = next(i for i, s in enumerate(lines) if s.startswith('central ')) + 1
    a, b, duration = map(int, lines[pos].split())
    lines[pos] = f'{a} {b} {duration + 1}'
    tests.append(('changed listed central entry', binding.bind('\n'.join(lines), c['data'], c['ntp'], c['front'])))
    c = next(x for x in cases if 'T+AL' in binding.read_certificate(x['cert'])['assume'])
    d = binding.read_data(c['data'])
    dc = binding.table(d)
    i, j = next((i, j) for i in range(c['ntp'][0]) for j in range(i + 1, c['ntp'][0])
                if max(abs(d['d'][i] - d['d'][j]), abs(d['dbar'][i] - d['dbar'][j])) > 1)
    dc[i][j] = dc[j][i] = 1
    altered_data = '\n'.join(' '.join(map(str, d[k])) for k in ('d', 'dbar', 'c'))
    altered_data += '\ncentral\n' + '\n'.join(' '.join(map(str, row)) for row in dc) + '\n'
    failed = binding.bind(c['cert'], altered_data, c['ntp'], c['front'])
    require('assumption T+AL fails on the intended table' in failed, 'triangle mutation not detected')
    tests.append(('assumption violated by intended central table', failed))
    require(all(failures for _, failures in tests), 'a negative control was accepted')
    return [{'case': name, 'rejected': True, 'failures': failures} for name, failures in tests]


def audit(suite: Path) -> dict:
    with (suite / 'index.tsv').open() as f:
        index = list(csv.DictReader(f, delimiter='\t'))
    require(len(index) == 222, 'expected the frozen 222-instance suite')
    ids = {r['id'] for r in index}
    require(len(ids) == len(index), 'duplicate instance identifier')
    require({p.stem for p in (suite / 'certificates').glob('*.cert')} == ids,
            'certificate files differ from the indexed instances')
    formats, fastest, gaps, assumptions, families = (Counter() for _ in range(5))
    rows, cases = [], []
    for row in sorted(index, key=lambda r: r['id']):
        iid = row['id']
        dp, cp, fp = suite / row['path'], suite / 'certificates' / f'{iid}.cert', suite / 'describe' / f'{iid}.json'
        data, cert = dp.read_text(), cp.read_text()
        desc = json.loads(fp.read_text())
        require(sha(dp) == row['sha256'] == desc['sha256'], f'{iid}: data hash mismatch')
        require(sha(cp) == desc['certificate']['sha256'], f'{iid}: certificate hash mismatch')
        ntp = tuple(int(row[k]) for k in ('n', 't', 'p'))
        require(1 <= ntp[2] <= ntp[1], f'{iid}: transport dimensions')
        data_shape(data, ntp[0])
        front = sorted(tuple(map(int, p)) for p in desc['descriptors']['front']['points'])
        failures = binding.bind(cert, data, ntp, front)
        require(not failures, f'{iid}: {failures}')
        try:
            version, fast, gap = inventory(cert, len(front))
        except ValueError as e:
            raise ValueError(f'{iid}: {e}') from e
        parsed = binding.read_certificate(cert)
        formats[str(version)] += 1
        fastest[fast] += 1
        gaps.update(gap)
        assumptions.update(parsed['assume'])
        families[row['regime']] += 1
        rows.append({'id': iid, 'bound': True, 'certificate_format': version,
                     'fastest': fast, 'gaps': dict(sorted(gap.items())),
                     'assumptions': parsed['assume'], 'listed_central_entries': len(parsed['central']),
                     'sha256': {str(p.relative_to(suite)): sha(p) for p in (dp, cp, fp)}})
        cases.append({'cert': cert, 'data': data, 'ntp': ntp, 'front': front})
    return {'schema': 1, 'scope': 'Binding of shipped certificates to intended suite inputs; no certificate or PDDL checker is run.',
            'command': 'python3 paper/scripts/check_binding.py --check',
            'sources_sha256': {str(p.relative_to(ROOT)): sha(p) for p in
                               (Path(__file__).resolve(), Path(binding.__file__).resolve())},
            'suite_index_sha256': sha(suite / 'index.tsv'),
            'instances': len(rows), 'bound': len(rows), 'failures': 0,
            'formats': dict(sorted(formats.items())), 'fastest_bounds': dict(sorted(fastest.items())),
            'gap_bounds': dict(sorted(gaps.items())), 'assumptions': dict(sorted(assumptions.items())),
            'families': dict(sorted(families.items())),
            'central_certificates': sum(r['listed_central_entries'] > 0 for r in rows),
            'listed_central_entries': sum(r['listed_central_entries'] for r in rows),
            'negative_controls': mutation_checks(cases), 'records': rows}


def macros(r: dict) -> str:
    names = {'certTotalCount': r['instances'], 'certVersionOneCount': r['formats'].get('1', 0),
             'certVersionTwoCount': r['formats'].get('2', 0),
             'certOddFastestCount': r['fastest_bounds'].get('odd', 0),
             'certCentralCount': r['central_certificates'], 'certGapCount': sum(r['gap_bounds'].values())}
    for prefix, counts in (('certFastest', r['fastest_bounds']), ('certGap', r['gap_bounds'])):
        for kind in sorted(KINDS):
            names[prefix + ''.join(s.title() for s in kind.split('-')) + 'Count'] = counts.get(kind, 0)
    return '% Generated by paper/scripts/check_binding.py from the shipped certificates.\n' + ''.join(
        f'\\newcommand{{\\{name}}}{{{value}}}\n' for name, value in names.items())


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--suite', type=Path, default=ROOT / 'benchmark')
    modes = ap.add_mutually_exclusive_group()
    modes.add_argument('--write', action='store_true')
    modes.add_argument('--check', action='store_true')
    args = ap.parse_args()
    report = audit(args.suite.resolve())
    outputs = {REPORT: json.dumps(report, indent=2, sort_keys=True) + '\n', TEX: macros(report)}
    for path, content in outputs.items():
        if args.write:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(content)
        elif args.check:
            require(path.exists() and path.read_text() == content, f'{path.relative_to(ROOT)} is stale')
    print(f"binding: {report['bound']}/{report['instances']} shipped certificates match their inputs; "
          f"{len(report['negative_controls'])} negative controls rejected" +
          ('; evidence up to date' if args.check else ''))
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (ValueError, KeyError, IndexError, OSError) as error:
        print(f'binding: FAIL: {error}', file=sys.stderr)
        raise SystemExit(1)
