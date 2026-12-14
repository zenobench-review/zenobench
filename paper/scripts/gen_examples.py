#!/usr/bin/env python3
"""Regenerate the TeX values of the worked examples and check the proof map.

Usage: paper/scripts/gen_examples.py [--check] [--lean DIR]
"""
import argparse
import hashlib
import json
import re
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'paper/generated'
DECLARATION = re.compile(
    r'\s*(?:@\[[^\]]*\]\s*)*(?:(?:private|protected|noncomputable|unsafe|partial|nonrec)\s+)*'
    r'(?:theorem|lemma|def|abbrev|structure|inductive|class|instance|opaque|axiom)\s+([^\s:({\[]+)')


def load_case(name):
    directory = ROOT / 'paper/inputs' / name
    manifest = json.loads((directory / 'manifest.json').read_text())
    for filename, expected in manifest['sha256'].items():
        actual = hashlib.sha256((directory / filename).read_bytes()).hexdigest()
        if actual != expected:
            raise ValueError(f'{name}/{filename}: differs from the checked record')
    if any(result['exit_code'] != 0 for result in manifest['checks'].values()):
        raise ValueError(f'{name}: a checker did not accept')
    data = json.loads((directory / 'instance.json').read_text())
    stats = json.loads((directory / 'stats.json').read_text())
    if not stats['certified']:
        raise ValueError(f'{name}: front is not certified')
    return data, stats


def parse_certificate(path):
    lines = [line.split() for line in path.read_text().splitlines() if line.strip() and not line.startswith('#')]
    cert: dict[str, Any] = {'central': {}}
    i = 0
    while i < len(lines):
        key, rest = lines[i][0], lines[i][1:]
        if key == 'instance':
            cert['n'], cert['t'], cert['p'] = map(int, rest)
        elif key in ('d', 'dbar', 'c'):
            cert[key] = list(map(int, rest))
        elif key in ('central', 'front', 'lower-bounds'):
            block = lines[i+1:i+1+int(rest[0])]
            i += int(rest[0])
            if key == 'central':
                cert['central'] = {(int(a), int(b)): int(duration) for a, b, duration in block}
            elif key == 'front':
                cert['front'] = [tuple(map(int, point)) for point in block]
            else:
                cert['gaps'] = block
        i += 1
    return cert


def price_arithmetic(cert, gap):
    """Recompute a price gap as the checkers do: walk and route bounds on the least table (T) allows."""
    n, t, p, d, db, c = cert['n'], cert['t'], cert['p'], cert['d'], cert['dbar'], cert['c']
    _, kind, level, q, count, *triples = gap
    if kind != 'price':
        raise ValueError(f'expected a price gap, found {kind}')
    level, q, count, triples = int(level), int(q), int(count), list(map(int, triples))
    mu = {(triples[3*k], triples[3*k+1]): triples[3*k+2] for k in range(count)}
    start, goal = 0, n + 1
    duration = {}
    for i in range(1, n + 1):
        duration[start, i] = duration[i, start] = d[i-1]
        duration[goal, i] = duration[i, goal] = db[i-1]
        for j in range(1, n + 1):
            duration[i, j] = max(abs(d[i-1] - d[j-1]), abs(db[i-1] - db[j-1]))
    weight = {(a, b): q * (c[b-1] if 1 <= b <= n else 0) - mu.get((a, b), 0) for a, b in duration}
    inf = float('inf')
    walk = [[inf] * (n + 2) for _ in range(level + 1)]
    walk[0][start] = 0
    for tau in range(level + 1):
        if tau:
            walk[tau] = walk[tau-1][:]
        for (a, b), delta in duration.items():
            if 0 < delta <= tau:
                walk[tau][b] = min(walk[tau][b], walk[tau-delta][a] + weight[a, b])
        for _ in range(n + 2):
            for (a, b), delta in duration.items():
                if delta == 0:
                    walk[tau][b] = min(walk[tau][b], walk[tau][a] + weight[a, b])
    route = [inf] * (n + 2)
    route[start] = 0
    for _ in range(n + 2):
        for a, b in duration:
            route[b] = min(route[b], route[a] + mu.get((a, b), 0))
    total = p * walk[level][goal] + t * route[goal]
    names = lambda x: '\\CI' if x == start else '\\CG' if x == goal else str(x)
    listed = [f'{price} on ${names(a)}\\to{names(b)}$' for (a, b), price in mu.items()]
    return {'level': level, 'q': q, 'walk': walk[level][goal], 'route': route[goal], 'total': total,
            'bound': -(-total // q), 'prices': ', '.join(listed[:-1]) + ' and ' + listed[-1]}


def aligned_bound_values():
    instance, stats = load_case('aligned-bounds')
    fastest, following = stats['front'][:2]
    gap = stats['gaps'][0]
    bounds = gap['bounds']
    if (gap['kind'] != 'balanced' or gap['level'] != following['makespan'] - 1
            or bounds['balanced']['value'] != fastest['cost'] or not stats['flights']['aligned']):
        raise ValueError('aligned-bounds: expected a balanced certificate for the first gap')
    values = {
        'abFastTime': fastest['makespan'], 'abFastCost': fastest['cost'],
        'abNextTime': following['makespan'], 'abNextCost': following['cost'],
        'abDeadline': gap['level'], 'abFleetLimit': instance['p'] * gap['level'],
        'abRoleBound': bounds['roles'], 'abChargeBound': bounds['lagrangian']['value'],
        'abBalancedBound': bounds['balanced']['value'],
        'abCharge': instance['c'][0] - instance['c'][1],
    }
    for i, city in enumerate(('A', 'B')):
        initial, goal = instance['d'][i], instance['db'][i]
        values.update({f'abCost{city}': instance['c'][i], f'abCross{city}': initial + goal,
                       f'abDrop{city}': 2 * initial, f'abPick{city}': 2 * goal})
    return values


def outputs():
    running, rs = load_case('running')
    crossed, cs = load_case('crossed')
    cert = parse_certificate(ROOT/'paper/inputs/crossed/front.cert')
    for key, field in [('n','n'),('t','t'),('p','p'),('d','d'),('db','dbar'),('c','c')]:
        if crossed[key] != cert[field]:
            raise ValueError(f'crossed example: {key} differs between instance and certificate')
    if cert['front'] != [(point['cost'], point['makespan']) for point in cs['front']]:
        raise ValueError('crossed example: certificate and solver report different fronts')
    if not cert['central'] or any(crossed['D'][i-1][j-1] != v or crossed['D'][j-1][i-1] != v for (i, j), v in cert['central'].items()):
        raise ValueError('crossed example: the listed central flights differ from the instance table')
    (gap,) = cert['gaps']
    price = price_arithmetic(cert, gap)
    fast, cheap = cs['front']
    if price['level'] != cs['gaps'][0]['level'] or price['bound'] != cs['gaps'][0]['price']['bound'] or price['bound'] < fast['cost']:
        raise ValueError('crossed example: recomputed price bound differs from the solver or misses the gap')
    (central,) = cert['central'].values()
    least = max(abs(crossed['d'][0]-crossed['d'][1]), abs(crossed['db'][0]-crossed['db'][1]))
    if central != least or any(crossed['D'][i][i] for i in range(crossed['n'])):
        raise ValueError('crossed example: Appendix D says the instance table is the least that (T) allows')
    vals = {'certExampleFastCost':fast['cost'], 'certExampleFastTime':fast['makespan'], 'certExampleCheapCost':cheap['cost'], 'certExampleCheapTime':cheap['makespan'], 'certExamplePriceLevel':price['level'], 'certExampleDenominator':price['q'], 'certExampleWalkBound':price['walk'], 'certExampleRouteBound':price['route'], 'certExamplePriceSum':price['total'], 'certExamplePrices':price['prices'], 'certExampleWorkBound':cs['fastest']['work_bound']['bound'], 'certExampleMinWeight':min(a+b for a,b in zip(crossed['d'],crossed['db'])), 'certExamplePlanes':crossed['p'], 'certExamplePassengers':crossed['t'], 'certExampleLandings':2*crossed['t']-crossed['p'], 'certExampleDOne':crossed['d'][0], 'certExampleDTwo':crossed['d'][1], 'certExampleDBOne':crossed['db'][0], 'certExampleDBTwo':crossed['db'][1], 'certExampleCOne':crossed['c'][0], 'certExampleCTwo':crossed['c'][1], 'certExampleCentral':central, 'examplePlanes':running['p'], 'examplePassengers':running['t'], 'exampleCities':running['n'], 'exampleCentral':running['D'][0][1], 'exampleLandings':2*running['t']-running['p']}
    vals.update(aligned_bound_values())
    for index, word in enumerate(['One','Two']):
        vals[f'exampleD{word}'] = running['d'][index]
        vals[f'exampleC{word}'] = running['c'][index]
    for word, point in zip(['Fast','Middle','Cheap'],rs['front']):
        vals[f'example{word}Cost'] = point['cost']
        vals[f'example{word}Time'] = point['makespan']
    tex = '% Generated by paper/scripts/gen_examples.py from checked example records.\n'
    tex += ''.join(f'\\newcommand{{\\{key}}}{{{value}}}\n' for key,value in vals.items())
    protocol = json.loads((ROOT/'paper/inputs/evaluation-protocol.json').read_text())
    protocol_tex = '% Generated from the recorded E14 protocol.\n'
    for key,value in protocol.items():
        if isinstance(value,int):
            value = str(value)
        elif isinstance(value,list):
            value = ','.join(map(str,value))
        else:
            continue
        protocol_tex += f'\\protocoldef{{{key}}}{{{value}}}\n'
    return {OUT/'examples.tex': tex.encode(), OUT/'protocol.tex': protocol_tex.encode()}


def lean_declarations(root):
    names = set()
    for path in sorted(root.rglob('*.lean')):
        if '.lake' in path.parts:
            continue
        open_namespaces = []
        for line in path.read_text().splitlines():
            if match := re.match(r'\s*namespace\s+(\S+)', line):
                open_namespaces.append(match[1])
            elif (match := re.match(r'\s*end\s+(\S+)\s*$', line)) and open_namespaces[-1:] == [match[1]]:
                open_namespaces.pop()
            elif match := DECLARATION.match(line):
                names.add('.'.join(open_namespaces + [match[1]]).removeprefix('_root_.'))
    return names


def check_proof_map(lean):
    """Every declaration of the proof map is declared in the Lean sources; returns their count."""
    proof_map = json.loads((ROOT/'paper/inputs/proof-map.json').read_text())
    if not lean.is_dir():
        raise ValueError(f'proof map: no Lean sources at {lean}; pass --lean DIR')
    declared = lean_declarations(lean)
    missing = [row['declaration'] for row in proof_map['rows'] if row['declaration'] not in declared]
    if missing:
        raise ValueError(f'proof map: not declared under {lean}: ' + ', '.join(missing))
    return len(proof_map['rows'])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    parser.add_argument('--lean', type=Path, default=ROOT/'lean',
                        help='folder of the Lean sources (default: lean/ at the root)')
    args = parser.parse_args()
    try:
        files = outputs()
        declarations = check_proof_map(args.lean.resolve())
    except ValueError as error:
        raise SystemExit(f'examples: FAIL: {error}')
    for path, data in files.items():
        if args.check:
            if not path.exists() or path.read_bytes() != data:
                raise SystemExit(f'{path.relative_to(ROOT)} is stale: run make examples')
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
    print('examples: records verified, crossed certificate and price bound matched, macros '
          + ('up to date' if args.check else 'generated'))
    print(f'proof map: {declarations} declarations found in the Lean sources')


if __name__ == '__main__':
    main()
