#!/usr/bin/env python3
"""What the dressers have put where nothing may stand, from the files alone, in a second: solid things that reach over the
kerb on to the asphalt (the cars wait behind them for ever), on the landings of the four jetties (no helicopter gets down,
or none gets away again), before the boards of the city missions, on the paths of the park and in the lifts; and what the
pond has swallowed.
After every run of the dressers:

    python3 -I tests/city_v24/in_the_way.py [commit]          without one: the files as they lie here

The game itself is asked by lanes.tscn --only clear, pads.tscn, city_life.tscn --only ways and v21_city.tscn (view)."""
import json, math, os, struct, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); KERB, WALL, SHORE = range(3)
OVER = 0.35         # metres over the kerb that nobody minds
LANDING = 6.0       # round the middle of a jetty, as v21_city.tscn (pads) wants it. The round plate with the H on it is wider still: 7.0
BOARDS = (-488.0, -431.4, -476.0, -428.0)       # before them, where one stands to read
SHAFT = (1.75, 1.7, 3.6)        # half of a lift's shaft: across, along, and as far as its landing reaches out to the street
PATH = 0.6          # to both sides of the middle of a path in the park: whatever stands farther out one walks past
AFLOAT = ('duck_big', 'boat_row', 'park_bridge')        # belongs in the pond, or over it


def read(p): return subprocess.run(['git', '-C', ROOT, 'show', sys.argv[1] + ':' + p], capture_output=True, check=True).stdout if len(sys.argv) > 1 else open(os.path.join(ROOT, p), 'rb').read()
things = json.loads(read('data/city_dress/things.json'))['sets']; pieces = json.loads(read('assets/city_dress/pieces.json')); plan = json.loads(read('data/city_dress/plan.json')); piers = plan['piers']; park = json.loads(read('data/city_dress/park.json'))
paths = [(w['name'], a, b) for w in park['ways'] for a, b in zip(w['line'], w['line'][1:] + (w['line'][:1] if w['closed'] else []))]; GREEN = [q[:2] for q in plan['places']['park']]; POND = [(q[0], q[-1]) for q in park['shore']]
lifts = [(p['at'], p['yaw'], g['at'][0], g['at'][1] - 2.0, p['tower']) for p in plan['plots'] for g in p['gaps'] if g['kind'] == 'lift' and p.get('tower', {}).get('lift')]        # as in MuseBuildingFactory.court()
raw = read('data/city_dress/fields.i16'); wide, high = struct.unpack_from('<ii', raw); cells = struct.unpack_from('<%dh' % ((len(raw) - 8) // 2), raw, 8)


def field(which, x, z):         # as in city_config.gd
    u = x + 820.0; v = z + 752.0
    if u < 0.0 or v < 0.0 or u >= wide - 1.001 or v >= high - 1.001: return -300.0
    i = int(u); j = int(v); u -= i; v -= j; a = (which * high + j) * wide + i
    return ((cells[a] * (1 - u) + cells[a + 1] * u) * (1 - v) + (cells[a + wide] * (1 - u) + cells[a + wide + 1] * u) * v) * 0.01


def corners(b):                 # of what one bumps into: ["box", nine for the way it is turned, middle, size] or ["pole", middle, axis, length, radius]
    if b[0] == 'box': t = b[1:10]; m = b[10:13]; e = [q * 0.5 for q in b[13:16]]
    else: t = [1, 0, 0, 0, 1, 0, 0, 0, 1]; m = b[1:4]; e = [b[8] * (1, 0, 1)[q] + abs(b[4 + q]) * b[7] * 0.5 for q in range(3)]
    for a in (-1, 0, 1):
        for c in (-1, 1):
            for d in (-1, 0, 1): l = (a * e[0], c * e[1], d * e[2]); yield [t[3 * q] * l[0] + t[3 * q + 1] * l[1] + t[3 * q + 2] * l[2] + m[q] for q in range(3)]


def within(P, x, z):
    c = False
    for a, b in zip(P, P[1:] + P[:1]):
        if (a[1] > z) != (b[1] > z) and x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) + a[0]: c = not c
    return c


def path(x, z):                 # metres to the middle of the nearest path of the park, how high it is there, and its name
    best = (9e9, 0.0, '')
    for name, a, b in paths:
        dx = b[0] - a[0]; dz = b[2] - a[2]; t = max(0.0, min(1.0, ((x - a[0]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz or 1e-9))); d = math.hypot(x - a[0] - t * dx, z - a[2] - t * dz)
        if d < best[0]: best = (d, a[1] + t * (b[1] - a[1]), name)
    return best


def lift(x, y, z, slack=0.0):   # which lift this place is in: in its shaft, on its landing in the street, or before its bridge on the roof
    for at, yaw, u, v, t in lifts:
        dx = x - at[0]; dz = z - at[1]
        if dx * dx + dz * dz > 500.0: continue
        a = dx * math.cos(yaw) - dz * math.sin(yaw) - u; b = dx * math.sin(yaw) + dz * math.cos(yaw) - v; top = 3.55 + t['h']
        if abs(a) < SHAFT[0] - slack and -SHAFT[1] + slack < b < SHAFT[1] - slack and 3.0 < y < top + 3.5: return 'Tower%d, its shaft' % t['idx']
        if abs(a) < 1.5 - slack and SHAFT[1] - slack <= b < SHAFT[2] - slack and 3.6 < y < 5.6: return 'Tower%d, before its gate' % t['idx']
        if abs(a) < 1.2 - slack and t['deep'] * 0.5 - v - 3.6 < b < t['deep'] * 0.5 - v and top + 0.15 < y < top + 2.0: return 'Tower%d, on its roof' % t['idx']
    return ''


road = []; landing = []; boards = []; walks = []; sunk = []; shafts = []
for kind, q in things.items():
    for j in range(0, len(q), 5):
        x, y, z, yaw, s = q[j:j + 5]; co = math.cos(yaw) * s; si = math.sin(yaw) * s; name = (kind, round(x, 2), round(z, 2)); least = 9.9; green = within(GREEN, x, z)
        if green and not kind.startswith('nature/') and y < park['water'] - (0.3 if within(POND, x, z) else 0.0) and not (kind in AFLOAT and within(POND, x, z)): sunk.append(('in the pond' if within(POND, x, z) else 'in the ground',) + name)
        if lift(x, max(y, 3.7) if y > 3.0 else y, z, 0.1): shafts.append((lift(x, max(y, 3.7) if y > 3.0 else y, z, 0.1),) + name)
        for b in pieces.get(kind, {}).get('solid', []):
            P = list(corners(b))
            for p in P: at = lift(x + co * p[0] + si * p[2], p[1] * s + y, z - si * p[0] + co * p[2]); shafts += [(at,) + name] if at else []
            for p in P if green and kind != 'park_bridge' else []:
                d, top, way = path(x + co * p[0] + si * p[2], z - si * p[0] + co * p[2])
                if d < PATH and min(q[1] for q in P) * s + y < top + 1.7 and max(q[1] for q in P) * s + y > top + 0.2: walks.append((way,) + name)
            if min(p[1] for p in P) * s + y > 5.2 or max(p[1] for p in P) * s + y < 3.55: continue      # overhead, or no more than a kerb
            for p in P:
                X = x + co * p[0] + si * p[2]; Z = z - si * p[0] + co * p[2]
                if field(SHORE, X, Z) > 0.0: least = min(least, field(KERB, X, Z))
                landing += [(w['name'],) + name for w in piers if math.hypot(X - w['at'][0], Z - w['at'][1]) < LANDING]
                if BOARDS[0] < X < BOARDS[2] and BOARDS[1] < Z < BOARDS[3]: boards.append(name)
        if kind.split('/')[0] in ('trees', 'town', 'kit', 'farm', 'nature'): landing += [(w['name'],) + name for w in piers if math.hypot(x - w['at'][0], z - w['at'][1]) < LANDING]       # their solids are written down elsewhere, and what grows does not grow through a plate
        if least < -OVER: road.append((round(-least, 2),) + name)
print('over the kerb, by so many metres: %d' % len(road)); [print('   %.2f  %s  %.2f %.2f' % r) for r in sorted(road, reverse=True)]
print('on a landing: %d' % len(set(landing))); [print('   %s  %s  %.2f %.2f' % r) for r in sorted(set(landing)) if not r[1].startswith(('farm/', 'nature/'))]
for pier in sorted(set(r[0] for r in landing)): print('   %s  and %d plants' % (pier, sum(r[0] == pier and r[1].startswith(('farm/', 'nature/')) for r in set(landing))))
print('before the boards: %d' % len(set(boards))); [print('   %s  %.2f %.2f' % r) for r in sorted(set(boards))]
print('on a path of the park: %d' % len(set(walks))); [print('   %s  %s  %.2f %.2f' % r) for r in sorted(set(walks))]
print('in a lift: %d' % len(set(shafts))); [print('   %s  %s  %.2f %.2f' % r) for r in sorted(set(shafts))]
print('sunk: %d' % len(set(sunk))); [print('   %s  %s  %.2f %.2f' % r) for r in sorted(set(sunk))]
sys.exit(1 if road or landing or boards or walks or shafts or sunk else 0)
