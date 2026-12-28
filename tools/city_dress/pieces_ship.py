"""The Soggy Biscuit. A very high tide has left it on the pavement by the harbour, and nobody has come to fetch it: up the plank, over the rail, a turn at the wheel, and down the chute at the back.
Its bow looks to +x, its plank is on the side of +z. The wheel (toy_helm) is a piece of its own, because it turns (NibbleToys.do_helm).
Blender -b --factory-startup -P tools/city_dress/pieces_ship.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_street import S, C
from pieces_window import DARK, OAK, SUN, CREAM
from pieces_shore import hull, pot_lobster
from pieces_food import fish
ALL.clear()

L_, B_, D_, KEEL, DECK, TR = 10.4, 3.5, 1.75, 0.28, 1.22, 0.80		# its size; how high its keel lies on the blocks, and its deck over the keel
TAR, PLANK, RAIL = (0.50, 0.33, 0.21), (0.92, 0.78, 0.60), lin(0.62, 0.20, 0.15)
half = lambda u: B_ / 2 * (TR + (1 - TR) * math.sin(min(u / 0.45, 1) * math.pi / 2)) if u < 0.45 else B_ / 2 * math.cos((u - 0.45) / 0.55 * math.pi / 2) ** 0.72 + 0.01
top = lambda u: D_ * (1.0 + 0.42 * max(u - 0.4, 0) ** 1.6 * 2 + 0.10 * (1 - u) ** 2)
keel = lambda u: D_ * 0.55 * max(u - 0.72, 0) ** 2 * 7
at_x = lambda u: (u - 0.5) * L_
def timber(p, path, r, tint=(0.82, 0.62, 0.42), sides=9, k=0.9):
	"""Round wood, its grain along it."""
	g = kit.tube(path, r, sides, P['slats'], tint, 1.0, k); g.uv = g.uv[:, ::-1] * (1.0, 1.0); p.add(g); return p
def pennant(p, name, a, b, high):
	"""A printed flag between two points of its upper edge, held at the first."""
	page, lo, hi = printed(name); a, b = np.array(a, float), np.array(b, float); lo, hi = np.array(lo), np.array(hi); u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(1, 0, 4)); q = a + (b - a) * u[..., None] + np.array([0, -high, 0]) * (1 - v[..., None]); d = np.cross(b - a, (0, 1, 0)); d /= np.linalg.norm(d); q = q + d * (0.10 * np.sin(u * 7.0) * u)[..., None]
	for s in (1, -1): g = kit.sheet(q if s > 0 else q[:, ::-1], page, (1, 1, 1), 0.9, uv=np.stack([lo[0] + (hi[0] - lo[0]) * u, lo[1] + (hi[1] - lo[1]) * (1 - v)], 2)); f = u if s > 0 else u[:, ::-1]; g.gloss = FLAG + 0.6 * np.clip(f, 0, 1).ravel(); p.add(g)
def beside(u, y): v = max(min((y - keel(u)) / (top(u) - keel(u)), 1), 0) ** (1 / 2.3); return half(u) * v ** 0.62		# how far its side is from the middle, at that height over the keel


@piece(230, 130)
def ship_biscuit(p):
	p.most = 0.7; M = p.M; p.M = M @ mat((0, KEEL, 0)); d = p.dice
	g = hull(p, L_, B_, D_, TAR, 0.75, 'planks_worn', (0.70, 0.52, 0.34), transom=TR)
	for i, c, r in ((1, RAIL, 0.055), (2, SUN, 0.030)): [p.tube([tuple(q * (1.0, 1.0, 1.012)) for q in g[:, j]], r, 'paint', c, 6) for j in (i, 10 - i)]
	timber(p, [(at_x(u), keel(u) - 0.05, 0) for u in np.linspace(0.0, 1.0, 15)], 0.09, (0.42, 0.30, 0.20), 6)
	# the deck, and the inside of its rail
	U = np.linspace(0.012, 0.955, 14); w = np.array([beside(u, DECK) - 0.02 for u in U]); p.add(sheet(np.array([[(at_x(u), DECK, z * s) for u, z in zip(U, w)] for s in (-1, -0.5, 0, 0.5, 1)]), P['planks_worn'], PLANK, 0.9, k=0.62))
	p.wall((1.02, DECK + KEEL, 1.0), (4.55, (DECK - KEEL) / 2, 0))
	for a, b in zip(np.linspace(0, 0.86, 7)[:-1], np.linspace(0, 0.86, 7)[1:]): m = (a + b) / 2; p.wall((L_ * (b - a) + 0.02, DECK + KEEL, 2 * beside(m, DECK) - 0.1), (at_x(m), (DECK - KEEL) / 2, 0))
	E_ = np.linspace(0, 1, 11)
	for a, b in zip(E_[:-1], E_[1:]):
		for s in (-1, 1): x0, x1, z0, z1 = at_x(a), at_x(b), half(a), half(b); h = (top(a) + top(b)) / 2 - DECK; p.wall((math.hypot(x1 - x0, z1 - z0) + 0.06, h, 0.10), ((x0 + x1) / 2, DECK + h / 2, s * ((z0 + z1) / 2 - 0.05)), math.degrees(math.atan2(-(z1 - z0) * s, x1 - x0)))
	p.wall((0.10, top(0) - DECK, 2 * half(0)), (at_x(0) + 0.05, (top(0) + DECK) / 2, 0))
	for u in np.linspace(0.06, 0.88, 11):		# ribs
		for s in (-1, 1): p.box((0.09, top(u) - DECK, 0.07), (at_x(u), (top(u) + DECK) / 2, s * (half(u) - 0.10)), 'slats', (0.62, 0.45, 0.30), soft=0.006, turn=True)
	# the mast, a sail nobody took down, and the lookout
	X = 0.55; timber(p, [(X, DECK, 0), (X, 3.4, 0), (X, 5.8, 0), (X, 8.3, 0)], (0.145, 0.13, 0.10, 0.07), (0.82, 0.62, 0.42), 12, 1.1); p.ball((X, 8.34, 0), 0.10, 'gold', (1, 0.86, 0.5), 10, 7); [p.tube([(X, y, 0), (X, y + 0.07, 0)], r, 'iron', DARK, 12) for y, r in ((2.6, 0.142), (5.0, 0.118))]; p.drum((X, 4.6, 0), 0.13, 6.8)
	for y, r, w_ in ((3.55, 0.055, 2.15), (6.10, 0.045, 1.55)): timber(p, [(X + 0.16, y, -w_), (X + 0.16, y, 0), (X + 0.16, y, w_)], (r * 0.7, r, r * 0.7), (0.80, 0.60, 0.40), 8); [p.tube([(X + 0.16, y, s * w_ * 0.92), (X, y + 1.15, 0)], 0.011, 'rope', (0.92, 0.84, 0.66), 4) for s in (-1, 1)]
	p.cloth([(X + 0.24, 3.62, 2.02), (X + 0.24, 3.62, -2.02), (X + 0.24, 6.05, -1.46), (X + 0.24, 6.05, 1.46)], 'canvas', (0.96, 0.92, 0.82), FLAG, (0.10, 0.10, 0.03, 0.03), 0.0, 10, 6, stripes=(5, lin(0.80, 0.26, 0.20)))
	for q, r, t in (((X + 0.27, 4.35, 0.75), 14, lin(0.32, 0.56, 0.66)), ((X + 0.27, 5.25, -0.55), -20, lin(0.94, 0.74, 0.28))): p.box((0.46, 0.40, 0.012), q, 'gingham', t, yaw=90, roll=r, soft=0.0, turn=True)		# patched
	p.lathe([(0.30, 6.62), (0.42, 6.74), (0.45, 7.18), (0.47, 7.20), (0.47, 7.24), (0.41, 7.24), (0.39, 6.80)], (X, 0, 0), 'slats', (0.70, 0.50, 0.33), 18, k=1.4); p.thing('duck', (X + 0.04, 6.98, 0), 90, k=1.9, plain=1)
	for s in (-1, 1):		# rope ladders
		F = [np.array([at_x(u), top(u) - 0.02, s * (half(u) - 0.02)]) for u in (0.36, 0.43, 0.50)]; T_ = np.array([X - 0.05, 6.66, s * 0.36])
		for f in F: p.tube([f, T_], 0.017, 'rope', (0.90, 0.80, 0.62), 5)
		for t in np.linspace(0.06, 0.94, 13): p.tube([f + (T_ - f) * t for f in F], 0.011, 'rope', (0.90, 0.80, 0.62), 4)
	p.string((X, 7.9, 0), (6.7, 3.05, 0), 0.35, 12, bulbs=9, colours=((1.0, 0.80, 0.50), (1.0, 0.45, 0.35), (0.55, 0.85, 1.0), (1.0, 0.85, 0.35))); p.string((X, 7.9, 0), (-5.1, 2.9, 0), 0.4, 12, bulbs=9, colours=((1.0, 0.80, 0.50), (0.55, 0.95, 0.60), (1.0, 0.85, 0.35), (1.0, 0.55, 0.75)))
	pennant(p, 'flag_oops', (X - 0.06, 8.24, 0), (X - 2.35, 8.10, 0.10), 0.56)
	# the bow: a golden duck to show the way
	timber(p, [(4.35, 2.10, 0), (5.6, 2.55, 0), (7.0, 3.10, 0)], (0.095, 0.08, 0.055), (0.80, 0.60, 0.40), 9); p.thing('duck', (5.28, 1.60, 0), 90, pitch=-6, k=2.9, tint=(1.35, 1.0, 0.35), plain=0); p.box((0.34, 0.05, 0.34), (5.22, 1.57, 0), 'slats', (0.62, 0.45, 0.30), soft=0.01)
	# what lies on its deck
	y = DECK + 0.005; p.thing('barrel_a', (3.3, y, -0.62), 20, solid=True); p.thing('barrel_a', (2.55, y, -1.02), 75, k=0.9, solid=True); p.thing('chest', (3.25, y, 0.55), 205, solid=True); p.thing('bucket', (1.75, y, 1.05), 30, k=0.85); p.thing('broom', (1.35, y + 0.02, 1.30), 4, -9, k=1.0); p.thing('crate', (-0.35, y, -1.18), 6, solid=True); p.thing('lantern_oil', (-0.45, y + 0.35, -1.16), 30, k=1.4); p.light((-0.45, y + 0.52, -1.16), 0.035)
	p.tube([(1.9 + 0.30 * S(i * 40) * (1 - i / 70), y + 0.02 + 0.014 * (i / 9), -0.15 + 0.30 * C(i * 40) * (1 - i / 70)) for i in range(46)], 0.024, 'rope', (0.92, 0.82, 0.62), 5)
	for s in (-1, 1): p.box((0.36, 0.05, 0.62), (-4.55, y + 0.44, s * 0.87), 'slats', (0.86, 0.66, 0.44), soft=0.008, turn=True, solid=True); [p.box((0.30, 0.42, 0.05), (-4.55, y + 0.21, s * z), 'slats', (0.62, 0.45, 0.30), soft=0.004) for z in (0.62, 1.10)]; p.seat((-4.50, y + 0.47, s * 0.86), 90, 0.75)
	p.box((0.12, 0.86, 0.34), (-3.02, y + 0.43, 0), 'slats', (0.62, 0.45, 0.30), soft=0.012, turn=True, solid=True); p.tube([(-3.30, y + 0.98, 0), (-2.96, y + 0.98, 0)], 0.045, 'brass', (1, 0.86, 0.5), 8)		# where the wheel turns
	p.box((0.30, 0.10, 0.30), (-2.86, y + 0.90, 0), 'slats', (0.80, 0.60, 0.40), soft=0.01); p.lathe([(0.10, 0), (0.11, 0.05), (0.09, 0.10), (0.0, 0.11)], (-2.86, y + 0.95, 0), 'brass', (1, 0.86, 0.5), 16)
	# somebody is fishing, on the pavement
	p.tube([(3.55, 1.95, -1.05), (4.1, 2.5, -1.7), (4.45, 2.75, -2.05)], 0.016, 'wicker', (0.9, 0.7, 0.4), 6); p.tube([(4.45, 2.75, -2.05), (4.45, 0.42, -2.05)], 0.004, 'plain', (0.8, 0.8, 0.8), 3); p.thing('boots', (4.45, 0.06, -2.05), 70, 30, k=0.62, plain=1)
	[p.thing('tyre', (x, 1.12, s * (half(x / L_ + 0.5) + 0.03)), 0, 0, 0, 0.72) for x, s in ((-3.4, -1), (-1.4, -1), (2.1, -1))]; p.thing('lifebuoy', (2.15, 1.42, half(2.15 / L_ + 0.5) + 0.03), 0, k=0.85)
	p.board('boat_biscuit', (-0.25, 1.30, -1.83), 2.3, 0.50, yaw=180, pitch=4, frame=('slats', OAK)); [p.tube([(x, 1.55, -1.82), (x, 1.80, -1.74)], 0.012, 'rope', (0.9, 0.8, 0.6), 4) for x in (-1.1, 0.6)]
	# the chute at the back
	for i, (a, b, w_) in enumerate(((-4.16, -4.50, 0.98), (-4.46, -4.80, 0.98), (-4.76, -5.17, 0.80))): p.box((a - b, 0.245, w_), ((a + b) / 2, DECK + 0.245 * (i + 0.5), 0), 'slats', (0.70 + 0.05 * i, 0.50 + 0.04 * i, 0.33), soft=0.012, turn=True, solid=True); p.wall((0.62, 0.245 * i, w_), (-4.86, DECK + 0.1225 * i, 0)) if i else None
	x0, y0, x1, y1 = at_x(0) + 0.02, top(0) + 0.03, at_x(0) - 3.35, -KEEL + 0.16; n = math.hypot(x0 - x1, y0 - y1); a = math.degrees(math.atan2(y0 - y1, x0 - x1)); m = ((x0 + x1) / 2, (y0 + y1) / 2, 0)
	p.box((n, 0.035, 0.86), m, 'chrome', (0.80, 0.82, 0.84), roll=a, soft=0.0, k=0.4, gloss=0.55, solid=True); p.box((0.62, 0.03, 0.86), (x1 - 0.29, y1 - 0.012, 0), 'chrome', (0.80, 0.82, 0.84), soft=0.0, k=0.4, gloss=0.55)
	for s in (-1, 1): p.box((n + 0.1, 0.24, 0.05), (m[0], m[1] + 0.09, s * 0.45), 'slats', RAIL, roll=a, soft=0.01, solid=True); p.box((0.62, 0.20, 0.05), (x1 - 0.29, y1 + 0.06, s * 0.45), 'slats', RAIL, soft=0.01)
	for t in (0.30, 0.66): x, y_ = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t; [p.tube([(x, y_ - 0.03, s * 0.40), (x, -KEEL, s * 0.55)], 0.045, 'slats', (0.62, 0.45, 0.30), 6) for s in (-1, 1)]
	p.M = M
	# the blocks under its keel
	for x in (-3.6, -0.9, 1.9): p.box((0.42, 0.26, 1.30), (x, 0.13, 0), 'planks_rough', (0.72, 0.56, 0.38), soft=0.012, turn=True); [p.box((0.10, 1.05, 0.12), (x, 0.50, s * 1.28), 'planks_rough', (0.72, 0.56, 0.38), pitch=s * 14, soft=0.006, turn=True) for s in (-1, 1)]
	# the plank: up along its side to a landing at the rail, one step down to the deck
	h = KEEL + top(0.385) + 0.01; x0, x1 = -0.62, 4.60; n = math.hypot(x1 - x0, h - 0.03); a = -math.degrees(math.atan2(h - 0.03, x1 - x0)); z = 2.32
	p.box((n, 0.055, 1.0), ((x0 + x1) / 2, (h + 0.03) / 2 - 0.03, z), 'planks_rough', (0.86, 0.68, 0.46), roll=a, soft=0.004, k=0.7, solid=True); [p.box((0.045, 0.035, 0.92), (x0 + (x1 - x0) * t, h + (0.03 - h) * t + 0.012, z), 'slats', (0.62, 0.45, 0.30), roll=a, soft=0.004) for t in np.linspace(0.06, 0.94, 12)]
	p.box((1.16, 0.055, 1.12), (-1.19, h - 0.03, z - 0.04), 'planks_rough', (0.86, 0.68, 0.46), soft=0.004, k=0.7, solid=True)
	for x, q in ((-1.72, h), (-0.66, h), (1.15, h * 0.665), (2.95, h * 0.32)): [p.box((0.09, q - 0.05, 0.09), (x, (q - 0.05) / 2, zz), 'planks_rough', (0.72, 0.56, 0.38), soft=0.006, turn=True, solid=True) for zz in (z - 0.44, z + 0.44)]
	posts = [(-1.72, h, z - 0.40), (-1.72, h, z + 0.47), (-0.66, h, z + 0.47), (1.15, h * 0.665, z + 0.47), (2.95, h * 0.32, z + 0.47), (4.45, 0.06, z + 0.47)]; [timber(p, [q, (q[0], q[1] + 0.92, q[2])], 0.035, (0.80, 0.60, 0.40), 7) for q in posts]; [p.tube([(q[0] + (r[0] - q[0]) * t, q[1] + (r[1] - q[1]) * t + 0.86 - 0.22 * t * (1 - t), q[2] + (r[2] - q[2]) * t) for t in np.linspace(0, 1, 6)], 0.020, 'rope', (0.92, 0.82, 0.62), 5) for q, r in zip(posts[:-1], posts[1:])]
	p.wall((1.1, 0.9, 0.06), (-1.19, h + 0.45, z + 0.50)); p.wall((0.06, 0.9, 0.95), (-1.75, h + 0.45, z))
	p.box((0.92, 0.30, 0.40), (-1.19, KEEL + DECK + 0.15, 1.42), 'slats', (0.70, 0.50, 0.33), soft=0.012, turn=True, solid=True)
	p.board('boat_biscuit', (0.25, 1.05, z + 0.56), 1.7, 0.37, roll=0, frame=('slats', OAK)); p.board('no_dunk', (4.62, 1.42, z + 0.50), 0.62, 0.42, yaw=60, frame=('slats', OAK), both=True); timber(p, [(4.45, 0.9, z + 0.47), (4.45, 1.30, z + 0.47)], 0.03, (0.80, 0.60, 0.40), 7)
	# children have painted the sea that was missing
	for i, (z0, x0, x1, t) in enumerate(((-1.75, -5.0, 4.9, (0.20, 0.52, 0.66)), (-2.10, -4.2, 5.6, (0.36, 0.68, 0.78)), (-2.45, -5.4, 4.2, (0.20, 0.52, 0.66)), (1.45, -5.6, -2.0, (0.36, 0.68, 0.78)), (1.95, -5.0, -2.1, (0.20, 0.52, 0.66)), (0.75, 4.9, 7.0, (0.36, 0.68, 0.78)), (0.25, 5.2, 7.5, (0.20, 0.52, 0.66)), (-0.45, 5.0, 7.2, (0.36, 0.68, 0.78)))):
		X_ = np.arange(x0, x1, 0.14); W_ = lambda x: z0 + 0.10 * math.sin(x * 4.4 + i * 1.7) + 0.03 * math.sin(x * 11 + i); p.add(sheet(np.array([[(x, 0.013, W_(x) - 0.05) for x in X_], [(x, 0.013, W_(x) + 0.05) for x in X_]]), P['paint'], lin(*t), 0.9, k=0.5))
	for x, zz, r in ((-2.6, -2.05, 20), (3.2, -2.35, -150)): f = 0.34; q = np.array([[(x + f * (u - 0.5) * C(r) + s * f * 0.32 * math.sin(math.pi * min(u * 1.25, 1)) * S(r), 0.015, zz - f * (u - 0.5) * S(r) + s * f * 0.32 * math.sin(math.pi * min(u * 1.25, 1)) * C(r)) for u in np.linspace(0, 1, 9)] for s in (-1, 1)]); p.add(sheet(q, P['paint'], lin(0.95, 0.55, 0.20), 0.9, k=0.5))


@piece(120, 60, rays=8)
def toy_helm(p):		# its middle at 0, its face to +z
	[p.add(kit.tube([(r * S(a), r * C(a), 0) for a in range(0, 361, 15)], w, 8, P['plain'], t, 0.32, closed=True, caps=False)) for r, w, t in ((0.47, 0.032, lin(0.52, 0.30, 0.16)), (0.13, 0.035, lin(0.44, 0.25, 0.13)))]; p.ball((0, 0, 0.02), 0.065, 'brass', (1, 0.86, 0.5), 12, 8, 0.7)
	for i in range(8): a = i * 45; p.tube([(r * S(a), r * C(a), 0) for r in (0.05, 0.50)], 0.018, 'plain', lin(0.52, 0.30, 0.16), 6, gloss=0.32); p.tube([(r * S(a), r * C(a), 0) for r in (0.50, 0.56, 0.64, 0.69)], 0.026, 'plain', RAIL if i == 0 else lin(0.58, 0.35, 0.19), 8, gloss=0.32)


if __name__ == "__main__": make()
