"""What New Nibbling eats, and what stands before its shops: cafes, stalls, carts, displays. Blender -b --factory-startup -P tools/city_dress/pieces_food.py [-- name name* ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_street import S, C, bag, carton, crumbs, cone, wheelie, pallet, POSTERS
ALL.clear()
GREEN__, IRON_ = (0.12, 0.30, 0.22), (0.35, 0.36, 0.37)
CHALKS = [n for n in __import__('bench')._prints if n.startswith('chalk_')]


def box_of(p, at, yaw=0, pitch=0, size_=(0.60, 0.17, 0.40), tint=(0.95, 0.82, 0.62), page='slats', low=0.02):
	"""A flat box of slats, open above."""
	w, h, d = size_; M = p.M; p.M = M @ mat(at, yaw, pitch); p.box((w, 0.012, d), (0, low, 0), page, np.array(tint) * 0.8, soft=0.0, k=1.0)
	for y in (h * 0.25, h * 0.78): [p.box((w, h * 0.40, 0.012), (0, y, s * d / 2), page, tint, soft=0.002, k=1.0, shift=(at[0] + y, y * 3)) for s in (-1, 1)]; [p.box((0.012, h * 0.40, d), (s * w / 2, y, 0), page, tint, soft=0.002, k=1.0, turn=True, shift=(at[2] + y, y * 2)) for s in (-1, 1)]
	for x in (-1, 1): [p.box((0.03, h * 1.08, 0.03), (x * (w / 2 - 0.02), h * 0.54, z * (d / 2 - 0.02)), page, np.array(tint) * 0.85, soft=0.002) for z in (-1, 1)]
	p.M = M
def full(p, names, at, yaw=0, pitch=0, n=20, layers=2, k=1.0, card=None, size_=(0.60, 0.17, 0.40), up=None, lift=None, tint=(0.95, 0.82, 0.62)):
	"""Such a box with something in it, and a card that says what."""
	w, h, d = size_; box_of(p, at, yaw, pitch, size_, tint); M = p.M; p.M = M @ mat(at, yaw, pitch); p.pile(names, (0, h * 0.45, 0), w * 0.90, d * 0.88, n, layers, k, up=up, lift=lift)
	if card: p.board(card, (0, h + 0.11, -d * 0.36), 0.24, 0.145, pitch=-12, thick=0.004); p.tube([(0, h * 0.5, -d * 0.36), (0, h + 0.05, -d * 0.36)], 0.005, 'slats', (0.9, 0.8, 0.6), 4)
	p.M = M
def awning(p, w, d, y=2.45, drop=0.35, over=0.55, stripes=True, posts=True, code=CLOTH):
	"""Over a stall: poles, a striped cloth that slopes to the street, and a valance that swings."""
	z0, z1 = -d / 2, d / 2 + over; c = [(-w / 2, y - drop, z1), (w / 2, y - drop, z1), (w / 2, y, z0), (-w / 2, y, z0)]; n = max(int(round(w / 0.32)), 4); p.cloth(c, 'canvas', (0.96, 0.96, 0.96), code, (0.12, 0.12, 0, 0), 0.05, n * 2 if stripes else n, 4, stripes=(n, (0.95, 0.93, 0.86)) if stripes else None); g = [(-w / 2, y - drop - 0.24, z1), (w / 2, y - drop - 0.24, z1), (w / 2, y - drop, z1), (-w / 2, y - drop, z1)]; p.cloth(g, 'canvas', (0.96, 0.96, 0.96), code, (0.8, 0.8, 0.12, 0.12), 0, n * 2 if stripes else n, 2, stripes=(n, (0.95, 0.93, 0.86)) if stripes else None)
	for x in (-1, 1): p.cloth([(x * w / 2, y - drop - 0.22, z1), (x * w / 2, y - 0.22, z0), (x * w / 2, y, z0), (x * w / 2, y - drop, z1)], 'canvas', (0.96, 0.96, 0.96), code, (0.7, 0.4, 0, 0.12), 0, 4, 2)
	if posts:
		for x in (-1, 1): p.tube([(x * w / 2, 0, z0), (x * w / 2, y, z0)], 0.024, 'slats', (0.7, 0.5, 0.32), 8, solid=True); p.tube([(x * w / 2, 0, d / 2), (x * w / 2, y - drop * (d / (d + over)), d / 2)], 0.024, 'slats', (0.7, 0.5, 0.32), 8, solid=True); p.tube([(x * w / 2, y, z0), (x * w / 2, y - drop, z1)], 0.018, 'slats', (0.7, 0.5, 0.32), 6)
	p.tube([(-w / 2, y - drop, z1), (w / 2, y - drop, z1)], 0.016, 'slats', (0.7, 0.5, 0.32), 6); p.tube([(-w / 2, y, z0), (w / 2, y, z0)], 0.018, 'slats', (0.7, 0.5, 0.32), 6)
def counter(p, w, d, h=0.86, page='planks_paint', tint=(0.75, 0.86, 0.80), cloth=True, code=CLOTH):
	p.box((w, 0.04, d), (0, h, 0), 'slats', (0.85, 0.66, 0.46), soft=0.008, k=1.0); p.wall((w, h + 0.02, d), (0, (h + 0.02) / 2, 0))
	for x in (-1, 1): [p.box((0.06, h, 0.06), (x * (w / 2 - 0.08), h / 2, z * (d / 2 - 0.06)), 'slats', (0.7, 0.52, 0.36), soft=0.006) for z in (-1, 1)]
	if cloth: p.cloth([(-w / 2, 0.14, d / 2 + 0.012), (w / 2, 0.14, d / 2 + 0.012), (w / 2, h - 0.02, d / 2 + 0.012), (-w / 2, h - 0.02, d / 2 + 0.012)], 'cloth', (0.9, 0.9, 0.9), code, (0.45, 0.45, 0, 0), 0, 8, 2)
	else: p.box((w - 0.04, h - 0.12, 0.03), (0, h / 2, d / 2 - 0.04), page, tint, soft=0.004)
def fascia(p, name, w, y, z): p.board(name, (0, y, z), w, w * 0.25 if w < 2.0 else 0.46, thick=0.03, frame=('slats', (0.55, 0.36, 0.22)), k=0.03)


# ---- tables on the pavement -----------------------------------------------------------------------------------------------------------------------------
def cloth_round(p, r, y, at=(0, 0, 0), page='gingham', tint=(1.0, 0.45, 0.42), n=16):
	a = np.linspace(0, 2 * np.pi, n + 1); c, s = np.cos(a), np.sin(a); d = r * 1.04; x0, y0, z0 = at; top = np.vstack([[x0, y0 + y, z0], np.stack([x0 + c * r, np.full(n + 1, y0 + y), z0 + s * r], 1)]); g = Geo(); g.put(top, np.tile([0, 1.0, 0], (n + 2, 1)), top[:, [0, 2]] * 1.4, [[0, i + 2, i + 1] for i in range(n)], P[page], tint, FLAG); low = y - 0.24 - 0.05 * np.cos(a * 4); q = np.vstack([np.stack([x0 + c * r, np.full(n + 1, y0 + y), z0 + s * r], 1), np.stack([x0 + c * d, y0 + low, z0 + s * d], 1)]); nn = np.vstack([np.stack([c, c * 0, s], 1)] * 2); u = a * r * 1.4; uv = np.vstack([np.stack([u, u * 0], 1), np.stack([u, u * 0 + 0.33], 1)]); i = np.arange(n); w = n + 1; t = np.vstack([np.stack([i, i + 1, i + w], 1), np.stack([i + 1, i + w + 1, i + w], 1)])
	g.put(q, nn, uv, t, P[page], tint, np.concatenate([np.full(n + 1, FLAG), np.full(n + 1, FLAG + 0.45)])); b = g.copy(); b.n = -b.n; b.t = b.t[:, ::-1]; g.add(b); p.add(g)
def cafe(name, table, chairs, r, top, things, cloth=None, chair='cafe_chair', far=0.72):
	@piece(100, 45, name)
	def f(p):
		p.thing(table, (0, 0, 0)); p.drum((0, 0.4, 0), 0.33 if r < 0.45 else 0.55, 0.8)
		if cloth: cloth_round(p, r, top + 0.006, tint=cloth)
		for a in chairs: x, z = far * S(a), far * C(a); p.thing(chair, (x, 0, z), a + 180 + p.dice.uniform(-8, 8)); p.wall((0.46, 0.50, 0.46), (x, 0.25, z), a); p.seat((x, 0, z), a + 180, -0.75)
		for i, (n, a, d, k) in enumerate(things): p.thing(n, (d * S(a), top + 0.008, d * C(a)), a * 1.7, k=k)
cafe('cafe_a', 'cafe_table', (80, 260), 0.36, 0.735, [('teacup', 80, 0.20, 0.55), ('teacup', 260, 0.20, 0.55), ('cake_slice', 10, 0.18, 1.3), ('vase_c', 180, 0.10, 0.5)])
cafe('cafe_b', 'cafe_table', (20, 140, 260), 0.36, 0.735, [('teapot', 200, 0.08, 0.8), ('teacup', 30, 0.22, 0.5), ('teacup', 150, 0.22, 0.5), ('croissant', 265, 0.22, 1.0)], (1.0, 0.42, 0.40))
cafe('cafe_c', 'round_table_b', (60, 180, 300), 0.41, 0.75, [('choc_cake', 0, 0.0, 1.0), ('teacup', 60, 0.28, 0.5), ('teacup', 180, 0.28, 0.5), ('teacup', 300, 0.28, 0.5)], None, 'iron_chair', 0.82)
cafe('cafe_d', 'round_table_b', (100, 280), 0.41, 0.75, [('chess_board', 45, 0.0, 0.85), ('chess_white', 100, 0.18, 0.8), ('chess_black', 280, 0.18, 0.8), ('jug', 10, 0.32, 0.8)], None, 'chair_school', 0.80)
cafe('cafe_e', 'cafe_table', (270,), 0.36, 0.735, [('books_a', 40, 0.18, 0.7), ('teacup', 260, 0.20, 0.55), ('spectacles', 130, 0.18, 1.0), ('cookie_a', 200, 0.14, 1.2)], (0.45, 0.62, 0.95))
@piece(110, 60)
def cafe_umbrella(p):		# a parasol with a table under it
	p.thing('round_table_b', (0, 0, 0)); p.drum((0, 0.4, 0), 0.40, 0.8); p.tube([(0, 0, 0), (0, 2.62, 0)], 0.022, 'slats', (0.8, 0.6, 0.4), 8); p.lathe([(0.26, 0), (0.26, 0.06), (0.05, 0.12)], (0, 0, 0), 'iron', IRON_, 14); p.canopy((0, 0, 0), 1.45, 2.18, 2.60, 8, 0.17); [p.tube([(0, 2.28, 0), (0.95 * math.cos(math.pi * i / 4), 2.36, 0.95 * math.sin(math.pi * i / 4))], 0.007, 'slats', (0.8, 0.6, 0.4), 4) for i in range(8)]
	p.ball((0, 2.66, 0), 0.04, 'slats', (0.8, 0.6, 0.4), 8, 6)
	for a in (45, 165, 285): x, z = 0.80 * S(a), 0.80 * C(a); p.thing('cafe_chair', (x, 0, z), a + 180); p.wall((0.46, 0.50, 0.46), (x, 0.25, z), a); p.seat((x, 0, z), a + 180, -0.75)
	p.thing('jug_metal', (0.1, 0.755, 0.05), 20, k=0.8); p.thing('teacup', (-0.2, 0.755, 0.16), 60, k=0.5); p.thing('cake_slice', (0.18, 0.755, -0.18), 100, k=1.2); p.thing('goblet', (-0.12, 0.755, -0.2), 0, k=0.6)
@piece(100, 45)
def cafe_long(p):		# where one always sits beside somebody
	p.thing('long_table', (0, 0, 0)); p.wall((2.4, 0.94, 0.9), (0, 0.47, 0))
	for x in (-0.65, 0.65): [p.thing('long_bench', (x, 0, z * 0.92), 0 if z < 0 else 180) for z in (-1, 1)]; [p.wall((1.1, 0.48, 0.45), (x, 0.24, z * 0.92)) for z in (-1, 1)]; [p.seat((x, 0, z * 0.92), 180 if z > 0 else 0, -0.7) for z in (-1, 1)]
	for i, (n, k) in enumerate((('brass_pot_a', 1.0), ('bowl', 0.8), ('loaf_b', 1.0), ('bowl', 0.8), ('jug', 1.0), ('cheese_box', 1.2), ('candles_a', 0.7), ('goblet', 0.7), ('goblet', 0.7), ('bowl', 0.8), ('onion', 1.2))): p.thing(n, (-1.0 + i * 0.20, 0.965, (i * 7 % 5 - 2) * 0.13), i * 40, k=k)
@piece(95, 40)
def cafe_barrel(p): p.thing('wine_barrel', (0, 0, 0), k=1.18, solid=True); [p.thing('stool_a', (0.78 * S(a), 0, 0.78 * C(a)), a, solid=True) for a in (30, 150, 270)]; [p.thing(n, (0.2 * S(a), 1.03, 0.2 * C(a)), a, k=k) for n, a, k in (('goblet', 20, 0.75), ('goblet', 160, 0.75), ('cheese_box', 270, 1.1), ('candle_b', 90, 0.6))]
for _i, _n in enumerate(CHALKS):
	@piece(75, 35, 'aboard_' + _n[6:])
	def _f(p, n=_n):		# leans against itself
		for s in (1, -1): p.board(n, (0, 0.50, s * 0.155), 0.58, 0.82, 0 if s > 0 else 180, -15, thick=0.018, frame=('slats', (0.62, 0.38, 0.22)), k=0.035)
		p.wall((0.66, 0.95, 0.42), (0, 0.47, 0))
@piece(95, 40)
def chalk_stand(p): p.thing('chalkboard', (0, 0, 0), solid=True); p.board('menu', (0, 0.98, 0.215), 0.60, 0.72, pitch=-12.5, thick=0.004)


# ---- carts ----------------------------------------------------------------------------------------------------------------------------------------------
def wheel(p, at, r=0.30, w=0.05, tint=(0.75, 0.15, 0.10), spokes=10):
	"""Of a cart: looks to the side."""
	x, y, z = at; p.lathe([(r - 0.035, -w / 2), (r, -w / 2), (r, w / 2), (r - 0.035, w / 2), (r - 0.035, -w / 2)], at, 'iron', (0.25, 0.25, 0.25), 22, roll=90); p.lathe([(r - 0.07, -w * 0.4), (r - 0.034, -w * 0.4), (r - 0.034, w * 0.4), (r - 0.07, w * 0.4), (r - 0.07, -w * 0.4)], at, 'slats', tint, 22, roll=90); p.lathe([(0, -w * 0.8), (0.05, -w * 0.8), (0.05, w * 0.8), (0, w * 0.8)], at, 'slats', tint, 12, roll=90)
	for i in range(spokes): a = 2 * math.pi * i / spokes; p.tube([(x, y + 0.04 * math.cos(a), z + 0.04 * math.sin(a)), (x, y + (r - 0.05) * math.cos(a), z + (r - 0.05) * math.sin(a))], 0.011, 'slats', tint, 5)
def cart(name, sign, body, trim, goods, light=True):
	@piece(120, 60, name)
	def f(p):
		w, d, h = 1.7, 0.85, 0.92; p.box((w, 0.62, d), (0, 0.62, 0), 'planks_paint', lin(*body), soft=0.02, k=0.8); p.box((w + 0.16, 0.05, d + 0.20), (0, h + 0.03, 0), 'slats', (0.8, 0.6, 0.42), soft=0.012, k=1.0); [p.box((w + 0.02, 0.05, 0.02), (0, y, d / 2 + 0.008), 'paint', trim, soft=0.005) for y in (0.36, 0.88)]; p.print_(sign, (-0.72, 0.42, d / 2 + 0.012), (1.44, 0, 0), (0, 0.40, 0)); [wheel(p, (s * (w / 2 + 0.05), 0.34, 0.12), 0.34) for s in (-1, 1)]; [p.tube([(s * 0.5, 0.35, -d / 2 + 0.05), (s * 0.5, 0.0, -d / 2 - 0.02)], 0.022, 'iron', IRON_, 6) for s in (-1, 1)]
		for s in (-1, 1): p.tube([(s * 0.74, h, -d / 2 + 0.05), (s * 0.74, 2.28, -d / 2 + 0.05)], 0.018, 'brass', (1, 1, 1), 8); p.tube([(s * 0.74, h, d / 2 - 0.05), (s * 0.74, 2.12, d / 2 - 0.05)], 0.018, 'brass', (1, 1, 1), 8); p.tube([(s * 0.62, 0.80, -d / 2), (s * 0.62, 0.86, -d / 2 - 0.42)], 0.018, 'slats', (0.8, 0.6, 0.42), 7)
		p.tube([(-0.62, 0.86, -d / 2 - 0.42), (0.62, 0.86, -d / 2 - 0.42)], 0.018, 'slats', (0.8, 0.6, 0.42), 7); M = p.M; awning(p, w + 0.5, d + 0.1, 2.34, 0.24, 0.35, posts=False); p.wall((w + 0.2, h + 0.05, d + 0.15), (0, (h + 0.05) / 2, 0)); goods(p, h + 0.055)
		if light: p.string((-0.9, 2.18, d / 2 + 0.02), (0.9, 2.18, d / 2 + 0.02), 0.05, 8, bulbs=7, size_=0.028, drop=0.03)
def _coffee(p, y): p.thing('till', (-0.5, y, -0.08), 0, k=0.72); p.thing('brass_pot_a', (0.05, y, -0.1), 30); p.thing('jug_metal', (0.32, y, -0.12), 70); [p.lathe([(0.030, 0), (0.042, 0.105), (0.040, 0.107), (0.0, 0.10)], (0.55 + 0.09 * (i % 2), y + 0.03 * (i // 2), 0.10 - 0.10 * (i % 3)), 'plain', (0.92, 0.90, 0.84), 10) for i in range(6)]; [p.thing(['croissant', 'cookie_b', 'pastry_a', 'cookie_a'][i % 4], (0.05 + 0.13 * (i % 4), y, 0.24 + 0.09 * (i // 4)), i * 40) for i in range(8)]
def _ice(p, y):
	for i in range(6): x, z = -0.55 + (i % 3) * 0.36, -0.12 + (i // 3) * 0.32; c = lin(*[(0.98, 0.62, 0.72), (0.97, 0.90, 0.66), (0.42, 0.26, 0.17), (0.55, 0.88, 0.64), (0.66, 0.50, 0.88), (0.99, 0.70, 0.32)][i]); p.lathe([(0.12, 0), (0.13, 0.10), (0.12, 0.10)], (x, y, z), 'chrome', (0.9, 0.9, 0.9), 14); p.ball((x, y + 0.09, z), 0.115, 'ice', c, 12, 7, 0.75)
	for i in range(5): x = 0.62; z = -0.25 + i * 0.12; p.lathe([(0.008, 0), (0.042, 0.13), (0.038, 0.13)], (x, y + 0.02, z), 'wicker', (0.95, 0.70, 0.40), 10, k=3.0); p.ball((x, y + 0.17, z), 0.048, 'ice', [(0.96, 0.72, 0.78), (0.66, 0.88, 0.70), (0.95, 0.90, 0.70)][i % 3], 10, 7)
	p.lathe([(0.02, 0.0), (0.20, 0.60), (0.18, 0.60)], (0, 2.52, 0.1), 'wicker', (0.95, 0.70, 0.40), 14, k=2.0); p.ball((0, 3.20, 0.1), 0.235, 'ice', lin(0.98, 0.58, 0.70), 16, 10); p.ball((0.02, 3.47, 0.1), 0.185, 'ice', lin(0.55, 0.88, 0.64), 16, 10); p.ball((0, 3.68, 0.1), 0.05, 'candy', (0.85, 0.08, 0.08), 10, 7)
def _dogs(p, y):
	p.box((0.62, 0.16, 0.42), (-0.40, y + 0.08, -0.05), 'chrome', (0.8, 0.8, 0.8), soft=0.02)
	for i in range(7): z = -0.20 + i * 0.052; p.tube([(-0.64, y + 0.19, z), (-0.16, y + 0.19, z)], 0.021, 'sausage', (1, 1, 1), 8)
	for i in range(4): x, z = 0.22 + (i % 2) * 0.30, -0.12 + (i // 2) * 0.24; p.tube([(x - 0.10, y + 0.035, z - 0.022), (x + 0.10, y + 0.035, z - 0.022)], 0.030, 'dough', (1, 0.8, 0.55), 8); p.tube([(x - 0.10, y + 0.035, z + 0.022), (x + 0.10, y + 0.035, z + 0.022)], 0.030, 'dough', (1, 0.8, 0.55), 8); p.tube([(x - 0.12, y + 0.062, z), (x + 0.12, y + 0.062, z)], 0.022, 'sausage', (1, 1, 1), 8); p.tube([(x - 0.10 + 0.03 * j, y + 0.086, z + 0.012 * (-1) ** j) for j in range(8)], 0.005, 'plain', (0.95, 0.75, 0.10), 5)
	for x, c in ((0.70, (0.85, 0.10, 0.08)), (0.78, (0.95, 0.75, 0.10))): p.lathe([(0.03, 0), (0.032, 0.14), (0.012, 0.17), (0.004, 0.23)], (x, y, 0.22), 'plain', c, 10)
def _pretzel(p, y):
	H = [(-0.52, -0.56), (-0.26, -0.20), (0.03, 0.08), (0.34, 0.50), (0.66, 0.70), (0.93, 0.50), (0.92, 0.02), (0.62, -0.52), (0.0, -0.78)]; L = H + [(-x, y) for x, y in H[-2::-1]]; Z = [0.0, 0.14, 0.20, 0.10] + [0.0] * (len(L) - 8) + [-0.02, -0.04, 0.02, 0.0]; K = np.array([(x, z, -y) for (x, y), z in zip(L, Z)]) * 0.14
	def pretz(at, k, yaw=0, tilt=0): n = len(K) - 1; t = np.linspace(0, n, 46); i = np.clip(t.astype(int), 0, n - 1); f = (t - i)[:, None]; a, b, c, d = K[np.maximum(i - 1, 0)], K[i], K[i + 1], K[np.minimum(i + 2, n)]; q = 0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f ** 2 + (3 * b - a - 3 * c + d) * f ** 3); u = np.abs(t / n - 0.5) * 2; p.add(tube(q, 0.024 - 0.011 * u ** 2, 8, P['dough'], lin(0.78, 0.46, 0.20), 0.55, 2.0), mat(at, yaw, tilt, 0, k))
	for i in range(6): pretz((-0.55 + 0.22 * (i % 3), y + 0.02, -0.08 + 0.26 * (i // 3)), 0.95, i * 25)
	p.tube([(0.35, y, 0), (0.35, y + 0.62, 0)], 0.012, 'slats', (0.8, 0.6, 0.4), 6)
	for i in range(3): p.tube([(0.35, y + 0.18 + i * 0.18, 0), (0.35 + 0.16 * (-1) ** i, y + 0.21 + i * 0.18, 0)], 0.008, 'slats', (0.8, 0.6, 0.4), 5); pretz((0.35 + 0.13 * (-1) ** i, y + 0.10 + i * 0.18, 0.0), 1.0, 0, 90)
	[p.thing(['loaf_b', 'loaf_d', 'loaf_f', 'loaf_a'][i % 4], (0.60 + 0.12 * (i % 2), y + 0.06 * (i // 2), -0.10 + 0.12 * (i % 3)), i * 37) for i in range(6)]; pretz((0, 2.72, 0.15), 3.4, 0, 90)
def _juice(p, y): p.pile(['lemon', 'lime', 'mango'], (-0.52, y, 0.02), 0.42, 0.42, 16, 3); p.pile(['apple', 'apple_b', 'melon'], (0.02, y, 0.0), 0.42, 0.40, 9, 2); [(p.lathe([(0.036, 0), (0.044, 0.15), (0.042, 0.15), (0.0, 0.135)], (0.42 + 0.12 * (i % 3), y, -0.12 + 0.14 * (i // 3)), 'glass', c, 10, gloss=0.3), p.tube([(0.42 + 0.12 * (i % 3), y + 0.10, -0.12 + 0.14 * (i // 3)), (0.45 + 0.12 * (i % 3), y + 0.22, -0.12 + 0.14 * (i // 3))], 0.005, 'plain', (0.9, 0.3, 0.3), 5)) for i, c in enumerate(((0.98, 0.62, 0.12), (0.92, 0.30, 0.28), (0.56, 0.80, 0.22), (0.98, 0.80, 0.25), (0.72, 0.30, 0.60), (0.98, 0.62, 0.12)))]; p.ball((0, 2.72, 0.1), 0.30, 'fur', lin(1.0, 0.56, 0.08), 18, 12, 0.94, 0.7); p.tube([(0.0, 2.96, 0.1), (0.05, 3.08, 0.1)], 0.02, 'bark', (0.6, 0.8, 0.4), 6); p.sheet((0.03, 3.02, 0.1), (0.20, 0.05, 0.02), (-0.02, 0.10, 0.09), 'cabbage', (0.5, 0.8, 0.3))
cart('cart_coffee', 'cart_coffee', (0.42, 0.62, 0.60), (0.85, 0.65, 0.30), _coffee); cart('cart_ice', 'cart_ice', (0.98, 0.78, 0.82), (0.95, 0.95, 0.9), _ice); cart('cart_dogs', 'cart_dogs', (0.92, 0.36, 0.28), (0.98, 0.82, 0.30), _dogs); cart('cart_pretzel', 'cart_pretzel', (0.80, 0.62, 0.36), (0.35, 0.20, 0.10), _pretzel); cart('cart_juice', 'cart_juice', (0.56, 0.80, 0.44), (0.98, 0.80, 0.25), _juice)
@piece(110, 50)
def coffee_van(p): p.thing('coffee_cart', (0, 0, 0), k=1.1, solid=True); p.thing('stool_b', (1.6, 0, 0.5), 30, solid=True); p.thing('stool_b', (-1.55, 0, 0.6), 80, solid=True)


# ---- the market -----------------------------------------------------------------------------------------------------------------------------------------
def stall(name, sign, goods, w=2.6, d=1.1, cloth=True):
	@piece(110, 60, name)
	def f(p):
		counter(p, w, d, 0.80, cloth=cloth); awning(p, w + 0.5, d + 0.5, 2.62, 0.36, 0.45); [p.tube([(x, 2.60, -d / 2 - 0.22), (x, 3.16, -d / 2 - 0.22)], 0.016, 'slats', (0.7, 0.5, 0.32), 6) for x in (-0.8, 0.8)]; p.board(sign, (0, 2.95, -d / 2 - 0.20), 1.85, 0.46, thick=0.03, frame=('slats', (0.40, 0.22, 0.12)), both=True); goods(p, 0.82); p.string((-w / 2 - 0.2, 2.24, d / 2 + 0.15), (w / 2 + 0.2, 2.24, d / 2 + 0.15), 0.10, 10, bulbs=6, size_=0.034)
		crumbs(p, 3, w * 0.4, 0.1, 0, d / 2 + 0.35, (1, 3, 5))
def _steps(p, y, d=1.1, w=2.5):
	"""Three steps behind each other, each a little higher."""
	for i in range(2): p.box((w, 0.14 + 0.14 * i, 0.03), (0, y + 0.07 + 0.07 * i, 0.12 - 0.36 * i), 'slats', (0.75, 0.56, 0.38), soft=0.004, k=1.0)
def _fruit(p, y):
	L = [(['apple'], 'card_apple', 18, 2, 1.0), (['lemon'], 'card_lemon', 22, 2, 1.0), (['mango'], None, 10, 1, 1.0), (['pear', 'lime'], None, 26, 2, 1.0), (['bananas'], 'card_banana', 5, 2, 1.0), (['onion', 'sweet_potato'], 'card_onion', 22, 2, 1.0), (['kiwi', 'lychee'], None, 30, 2, 1.1), (['pomegranate'], None, 10, 1, 1.0), (['melon'], None, 3, 1, 1.0), (['apple_b', 'apple_c'], None, 18, 2, 1.0), (['cucumber', 'avocado'], None, 9, 2, 1.0), (['nashi', 'ginger'], None, 9, 1, 1.0)]
	p.plain = 1
	for i, (n, c, q, l, k) in enumerate(L): full(p, n, (-0.96 + (i % 4) * 0.64, y + 0.05 + 0.15 * (i // 4), 0.36 - 0.38 * (i // 4)), 0, 14, q, l, k, c, (0.60, 0.15, 0.36))
	full(p, ['melon'], (-0.8, 0.0, 0.98), 0, 0, 3, 1, 1.0, None, (0.72, 0.20, 0.42)); full(p, ['bananas'], (0.7, 0.0, 1.0), 6, 0, 5, 2, 1.2, None, (0.72, 0.20, 0.42)); p.thing('basket_b', (0.0, 0, 1.0), 20, plain=0); p.wall((2.3, 0.22, 0.45), (0, 0.11, 1.0))
def wheel_of(p, at, r, h, page='cheese', tint=(1, 1, 1), cut=0, yaw=0, tilt=0): p.lathe([(r * 0.94, 0), (r, h * 0.12), (r, h * 0.88), (r * 0.94, h), (0, h)], at, 'wax', tint, 22, k=1.5, arc=360 - cut, yaw=yaw, pitch=tilt)
def cheese(p, at, r, h, tint, cut=60, yaw=0):
	"""A round of cheese with a piece gone, so that one sees the holes."""
	M = p.M; p.M = M @ mat(at, yaw); p.lathe([(r * 0.95, 0), (r, h * 0.10), (r, h * 0.90), (r * 0.95, h), (0, h)], (0, 0, 0), 'wax', tint, 22, k=1.5, arc=360 - cut)
	for a in (0, 360 - cut): c, s = C(a), S(a); q = [(0, 0, 0), (r * c * 0.97, 0, r * s * 0.97), (r * c * 0.97, h, r * s * 0.97), (0, h, 0)]; n = np.array([s, 0, -c]) * (1 if a == 0 else -1); g = Geo(); t = [[0, 1, 2], [0, 2, 3]] if np.cross(np.subtract(q[1], q[0]), np.subtract(q[3], q[0])) @ n > 0 else [[0, 2, 1], [0, 3, 2]]; g.put(q, np.tile(n, (4, 1)), [(0, h * 2), (r * 2, h * 2), (r * 2, 0), (0, 0)], t, P['cheese'], (1, 0.95, 0.75), 0.8); p.add(g)
	p.M = M
def _cheese(p, y):
	_steps(p, y); T = [(0.92, 0.66, 0.20), (0.78, 0.14, 0.10), (0.95, 0.88, 0.62), (0.55, 0.36, 0.18), (0.90, 0.80, 0.42)]
	for i in range(5): cheese(p, (-1.0 + i * 0.50, y + 0.14, -0.02), 0.20, 0.12 + 0.02 * (i % 2), T[i], 70 if i % 2 == 0 else 45, 200 + i * 30)
	for i in range(4): x = -0.80 + i * 0.54; [cheese(p, (x, y + 0.28 + j * 0.10, -0.38), 0.21, 0.10, T[(i + j) % 5], 0.01, i * 40) for j in range(1 + (i % 2))]
	for i in range(6): p.thing('cheese_box', (-1.05 + i * 0.30, y, 0.40), i * 47); p.board('card_cheese', (0.98, y + 0.16, 0.42), 0.30, 0.18, pitch=-14, thick=0.004); cheese(p, (0.72, 0.0, 0.92), 0.40, 0.34, T[0], 80, 230); p.drum((0.72, 0.17, 0.92), 0.38, 0.34); p.thing('rat', (0.12, 0, 1.0), 70, k=1.5); p.box((0.10, 0.012, 0.30), (0.42, y + 0.006, 0.40), 'chrome', (0.9, 0.9, 0.9), 30, soft=0.0)
def fish(p, at, l, tint, yaw=0, roll=90):
	"""Lies on ice and looks surprised."""
	t = np.linspace(0, 1, 9); r = l * 0.15 * np.sin(np.pi * np.clip(t * 0.93 + 0.06, 0, 1)) ** 0.75 + 0.004; q = np.stack([(t - 0.5) * l, t * 0, t * 0], 1); g = tube(q, r, 9, P['scales'], tint, 0.35, 2.0); g.p[:, 2] *= 0.50; M = mat(at, yaw, 0, 0); M = M @ np.block([[np.array([[1, 0, 0], [0, C(roll), -S(roll)], [0, S(roll), C(roll)]]), np.zeros((3, 1))], [np.zeros((1, 3)), np.ones((1, 1))]]); p.add(g, M); e = Geo(); w = l * 0.17
	for s in (1, -1): e.put([(l * 0.46, 0, 0.002 * s), (l * 0.66, w, 0.002 * s), (l * 0.60, 0, 0.002 * s), (l * 0.66, -w, 0.002 * s)], np.tile([0, 0, 1.0 * s], (4, 1)), [(0, 0), (0.2, 0.1), (0.1, 0), (0.2, -0.1)], [[0, 2, 1], [0, 3, 2]] if s > 0 else [[0, 1, 2], [0, 2, 3]], P['scales'], np.array(tint) * 0.8, 0.5)
	p.add(e, M); p.add(ball(l * 0.022, P['plain'], (0.95, 0.95, 0.9), 0.3, 1, 5, 7), M @ mat((-l * 0.36, l * 0.045, l * 0.055))); p.add(ball(l * 0.012, P['plain'], (0.02, 0.02, 0.02), 0.2, 1, 4, 6), M @ mat((-l * 0.365, l * 0.048, l * 0.072)))
def _fish(p, y):
	p.box((2.5, 0.10, 0.98), (0, y + 0.07, 0.02), 'plate', (0.85, 0.88, 0.9), pitch=8, soft=0.01); p.box((2.42, 0.06, 0.90), (0, y + 0.13, 0.02), 'ice', (0.92, 0.97, 1.0), pitch=8, soft=0.02, k=2.0); d = p.dice; T = [(0.62, 0.70, 0.78), (0.95, 0.50, 0.40), (0.50, 0.62, 0.52), (0.85, 0.80, 0.60)]
	for i in range(14): z = -0.26 + (i // 7) * 0.42; fish(p, (-1.02 + (i % 7) * 0.33, y + 0.19 - z * 0.14, z), d.uniform(0.34, 0.46), T[(i // 3) % 4], 80 + d.uniform(-14, 14))
	fish(p, (0.0, y + 0.20, 0.40), 1.05, (0.55, 0.62, 0.74), 4); p.board('card_fish', (0.95, y + 0.32, -0.32), 0.30, 0.18, pitch=-12, thick=0.004); box_of(p, (-0.75, 0, 1.0), 5, 0, (0.75, 0.22, 0.42), (0.55, 0.75, 0.90)); [fish(p, (-0.98 + i * 0.12, 0.17, 1.0), 0.36, T[i % 4], 86 + i * 5) for i in range(5)]; p.wall((0.75, 0.22, 0.42), (-0.75, 0.11, 1.0)); p.thing('bucket', (0.45, 0, 1.0), 30, solid=True); fish(p, (0.45, 0.50, 1.0), 0.40, T[1], 20, 0); p.thing('cat_stone', (1.1, 0, 1.05), 200, k=1.3)
def bunch(p, what, at, n, k=1.0, r=0.10, lean=16): [p.thing(what, (at[0] + r * 0.5 * S(i * 137), at[1], at[2] + r * 0.5 * C(i * 137)), i * 137, 0, lean * (0.3 + 0.7 * (i % 3) / 2), k) for i in range(n)]
def zinc(p, at, r=0.13, h=0.28, tint=(0.8, 0.84, 0.86)): p.lathe([(r * 0.78, 0), (r, h), (r * 0.93, h), (r * 0.88, h * 0.86), (0, h * 0.86)], at, 'plate', tint, 14, k=1.0)
FLOWERS = ['gazania_a', 'heather_a', 'periwinkle_a', 'dandelion_a', 'gazania_b', 'heather_b', 'periwinkle_b', 'anthurium_a']
def _flowers(p, y):
	p.plain = 1; _steps(p, y)
	for i in range(12): x, r = -1.05 + (i % 6) * 0.42, i // 6; at = (x, y + 0.14 * r + (0.0 if r == 0 else 0.0), 0.34 - 0.40 * r); zinc(p, at, 0.12, 0.26); bunch(p, FLOWERS[(i * 3) % 8], (x, at[1] + 0.20, at[2]), 4, 1.35 if FLOWERS[(i * 3) % 8] != 'anthurium_a' else 0.62)
	for i in range(5): at = (-0.95 + i * 0.46, 0, 0.95 + 0.12 * (i % 2)); zinc(p, at, 0.16, 0.34, (0.75, 0.85, 0.80)); bunch(p, FLOWERS[(i * 5 + 1) % 8] if i != 2 else 'calathea_b', (at[0], 0.27, at[2]), 4 if i != 2 else 2, 1.7 if i != 2 else 1.0)
	p.wall((2.3, 0.4, 0.42), (0, 0.2, 1.0)); p.board('card_flower', (0.9, y + 0.52, -0.40), 0.32, 0.19, thick=0.004)
def _odds(p, y):
	_steps(p, y); L = [('brass_vase_a', 1), ('vase_a', 1), ('clock_mantel', 1), ('camera_old', 1.3), ('teapot', 1), ('elephant', 1.8), ('brass_vase_b', 1), ('horse', 1.4)]; [p.thing(n, (-1.05 + i * 0.30, y + 0.28, -0.38), i * 40 - 20, k=k) for i, (n, k) in enumerate(L)]; L = [('radio', 0.6), ('lantern_oil', 1), ('cassette', 1), ('jug', 1), ('candles_a', 0.5), ('chess_knight', 3.0), ('microscope', 0.8), ('spectacles', 1.4)]; [p.thing(n, (-1.05 + i * 0.30, y + 0.14, -0.05), i * 57 - 30, k=k) for i, (n, k) in enumerate(L)]; L = ['brass_vase_d', 'magnifier', 'lantern_diya', 'baseball', 'toolbox', 'camera_film', 'teacup', 'clock_alarm', 'binoculars']; [p.thing(n, (-1.08 + i * 0.27, y, 0.34), i * 33, k=0.8 if n in ('toolbox', 'teacup') else 1.2) for i, n in enumerate(L)]
	p.thing('chest', (-0.7, 0, 1.0), 4, solid=True); p.thing('bust', (0.25, 0, 1.0), -12, solid=True); p.thing('gnome', (0.62, 0, 1.02), 20); p.thing('suitcase', (1.0, 0, 0.95), 12, solid=True); p.thing('frame_b', (1.15, 0.30, 0.68), -20, -14)
stall('stall_fruit', 'stall_fruit', _fruit); stall('stall_cheese', 'stall_cheese', _cheese); stall('stall_fish', 'stall_fish', _fish, cloth=False); stall('stall_flowers', 'stall_flowers', _flowers); stall('stall_odds', 'stall_odds', _odds)
def _bread(p, y): _steps(p, y); p.pile(['loaf_b', 'loaf_a'], (-0.7, y + 0.28, -0.38), 0.9, 0.26, 7, 2, 1.25, up=10); p.pile(['loaf_c', 'loaf_e', 'bun'], (0.55, y + 0.28, -0.38), 1.2, 0.26, 13, 2, 1.3, up=10); [p.thing(['croissant', 'pastry_a', 'pastry_c', 'pastry_b'][i % 4], (-1.1 + (i % 11) * 0.22, y + 0.14, -0.10 + 0.12 * (i // 11)), i * 31) for i in range(22)]; [p.thing(n, (-0.95 + i * 0.40, y, 0.36), i * 40) for i, n in enumerate(('carrot_cake', 'cookie_a', 'choc_cake', 'cookie_b', 'carrot_cake', 'cake_slice'))]; p.thing('wicker_a', (0.0, 0, 1.0), 10, k=1.7); [p.tube([(-0.12 + 0.05 * i, 0.10, 1.05), (-0.18 + 0.07 * i, 0.72, 0.92 + 0.02 * i)], [0.030, 0.034], 'dough', (0.82, 0.52, 0.26), 8) for i in range(6)]; p.board('card_bread', (0.98, y + 0.16, 0.42), 0.30, 0.18, pitch=-14, thick=0.004)
stall('stall_bread', 'cart_pretzel', _bread)
@piece(110, 55)
def stall_closed(p):		# Mondays
	counter(p, 2.4, 1.0, 0.80); awning(p, 2.9, 1.5, 2.62, 0.36, 0.45); p.cloth([(-1.25, 0.72, 0.56), (1.25, 0.72, 0.56), (1.25, 1.12, -0.45), (-1.25, 1.12, -0.45)], 'tarp', (0.30, 0.45, 0.62), FLAG, (0.2, 0.2, 0, 0), 0.10, 8, 5); p.board('sign_moon', (0.2, 0.98, 0.22), 0.62, 0.43, pitch=-70, roll=4); p.thing('cat_stone', (-0.6, 1.0, 0.0), 30, k=1.2); p.thing('stool_b', (1.7, 0, 0.1), 0, 0, 0, solid=True)


# ---- before the shops -----------------------------------------------------------------------------------------------------------------------------------
def shop(name, **k):
	def w(f): piece(85, 40, 'show_' + name, **k)(f); return f
	return w
@shop('books')
def _f(p):		# two boxes on wheels: one coin each, or a good excuse
	for x in (-0.62, 0.62):
		p.box((1.05, 0.05, 0.52), (x, 0.62, 0), 'slats', (0.42, 0.26, 0.16), soft=0.01, k=1.0); [p.box((0.05, 0.62, 0.05), (x + s * 0.47, 0.31, z * 0.2), 'slats', (0.42, 0.26, 0.16), soft=0.006) for s in (-1, 1) for z in (-1, 1)]; [p.box((1.05, 0.20, 0.02), (x, 0.74, s * 0.26), 'slats', (0.42, 0.26, 0.16), soft=0.004, k=1.0) for s in (-1, 1)]; [p.box((0.02, 0.20, 0.52), (x + s * 0.52, 0.74, 0), 'slats', (0.42, 0.26, 0.16), soft=0.004) for s in (-1, 1)]
		for z in (-0.12, 0.12): p.sheet((x - 0.50, 0.88, z + 0.10), (1.0, 0, 0), (0, 0.0, -0.20), 'spines', hi=(1.0, 0.45), gloss=0.9); p.sheet((x - 0.50, 0.66, z + 0.10), (1.0, 0, 0), (0, 0.22, 0), 'spines', lo=(0, 0.04), hi=(1.0, 0.49))
	p.wall((2.35, 0.88, 0.56), (0, 0.44, 0)); [p.thing(n, (x, 0.885, 0.02), y) for n, x, y in (('books_a', -0.9, 20), ('books_b', 0.2, -30), ('notebook', 0.85, 60))]; p.board('crate_three', (1.32, 0.42, 0.05), 0.42, 0.60, -14, -8, frame=('slats', (0.6, 0.38, 0.22))); p.thing('spectacles', (-0.45, 0.89, 0.10), 30, k=1.2)
@shop('flowers')
def _f(p):
	p.plain = 1
	for i in range(3): p.box((2.3 - 0.0 * i, 0.03, 0.30), (0, 0.18 + i * 0.24, 0.28 - i * 0.30), 'slats', (0.62, 0.78, 0.66), soft=0.005, k=1.0); [p.box((0.03, 0.18 + i * 0.24, 0.28), (s * 1.10, (0.18 + i * 0.24) / 2, 0.28 - i * 0.30), 'slats', (0.62, 0.78, 0.66), soft=0.004) for s in (-1, 1)]
	for i in range(18): r = i // 6; x = -0.96 + (i % 6) * 0.385; y, z = 0.195 + r * 0.24, 0.28 - r * 0.30; w = FLOWERS[(i * 5 + r) % 8]; zinc(p, (x, y, z), 0.105, 0.22, [(0.8, 0.84, 0.86), (0.80, 0.50, 0.36), (0.55, 0.72, 0.62)][i % 3]); bunch(p, w, (x, y + 0.17, z), 3, 1.3 if w != 'anthurium_a' else 0.6)
	p.wall((2.3, 0.75, 0.95), (0, 0.37, 0)); zinc(p, (1.42, 0, 0.12), 0.18, 0.42); bunch(p, 'heather_a', (1.42, 0.34, 0.12), 5, 1.8); p.thing('can_water', (-1.42, 0, 0.2), 70, plain=0)
@shop('fruit')
def _f(p):
	p.plain = 1
	for i, (n, c, q, l) in enumerate(((['apple'], 'card_apple', 18, 2), (['lemon', 'lime'], 'card_lemon', 24, 2), (['bananas'], 'card_banana', 5, 2), (['pear', 'nashi'], None, 24, 2), (['onion'], 'card_onion', 20, 2), (['mango'], None, 8, 1))): full(p, n, (-0.66 + (i % 3) * 0.66, 0.32 + 0.30 * (i // 3), 0.24 - 0.44 * (i // 3)), 0, 18, q, l, 1.0, c, (0.62, 0.17, 0.42)); 
	[p.thing('crate', (x, 0, 0.12), 0, plain=1) for x in (-0.6, 0.6)]; [p.thing('crate', (x, 0.0, -0.28), 0, plain=1) for x in (-0.6, 0.6)]; [p.thing('crate', (x, 0.34, -0.30), 0, plain=1) for x in (-0.6, 0.6)]; p.wall((2.0, 0.75, 0.95), (0, 0.37, 0)); full(p, ['melon'], (1.42, 0, 0.1), 8, 0, 3, 1, 1.0, None, (0.70, 0.24, 0.45))
@shop('antique')
def _f(p): p.thing('armchair', (-0.95, 0, 0.0), 22, solid=True); p.thing('clock_tall', (0.0, 0, -0.18), 0, solid=True); p.thing('mirror', (0.62, 0.0, -0.05), -10, -12); p.thing('drawers', (1.55, 0, 0.0), -8, k=0.72, solid=True); p.thing('candles_a', (1.35, 0.79, 0), 0, k=0.7); p.thing('brass_vase_a', (1.75, 0.79, 0.05), 30); p.thing('bull_head', (1.55, 0.79, 0.1), 0, k=0.6); p.thing('rocking', (-1.95, 0, 0.1), 40, solid=True); p.thing('griffin', (0.66, 0, 0.45), 30, k=0.30)
@shop('sofa')
def _f(p): p.thing('sofa', (0, 0, 0), solid=True); p.thing('cushion', (-0.7, 0.52, 0.1), 20, -30, k=0.6); p.thing('stool_c', (1.75, 0, 0.1), 200, solid=True); p.thing('lantern_wood', (-1.65, 0, 0.1), 10); p.board('sign_moon', (0.55, 0.78, 0.18), 0.44, 0.31, pitch=-20)
@shop('music')
def _f(p):		# a piano, out for some air
	p.box((1.45, 1.12, 0.42), (-0.35, 0.60, -0.16), 'slats', (0.40, 0.20, 0.11), soft=0.02, k=1.0, solid=True); p.box((1.50, 0.05, 0.50), (-0.35, 1.18, -0.16), 'slats', (0.36, 0.18, 0.10), soft=0.012); p.box((1.45, 0.10, 0.30), (-0.35, 0.68, 0.18), 'slats', (0.40, 0.20, 0.11), soft=0.012, solid=True); p.sheet((-0.35 - 0.61, 0.735, 0.32), (1.22, 0, 0), (0, 0.0, -0.16), 'keys', hi=(3.0, 1.0), gloss=0.6); [p.box((0.07, 0.64, 0.07), (-0.35 + s * 0.66, 0.32, 0.27), 'slats', (0.36, 0.18, 0.10), soft=0.02) for s in (-1, 1)]; p.sheet((-0.65, 0.84, 0.07), (0.60, 0, 0), (0, 0.30, -0.05), 'notes', hi=(0.7, 0.35)); p.thing('stool_round', (-0.35, 0, 0.72), 20, k=0.72, solid=True); p.thing('ukulele', (0.75, 0.0, 0.0), -14, -16); p.thing('ukulele', (1.02, 0.0, 0.02), 10, -16); p.thing('candles_a', (0.12, 1.21, -0.16), 0, k=0.5); p.thing('cat_stone', (-0.85, 1.21, -0.16), 40)
@shop('records')
def _f(p):
	for x in (-0.55, 0.55): p.thing('crate', (x, 0.36, 0), 0, k=1.05); p.thing('crate', (x, 0.0, 0), 0, k=1.05); p.sheet((x - 0.36, 0.76, 0.16), (0.72, 0, 0), (0, 0.0, -0.32), 'sleeves', hi=(1, 0.44)); [p.box((0.31, 0.31, 0.012), (x - 0.22 + j * 0.22, 0.88, 0.05 - 0.05 * j), ['confetti', 'velvet', 'stars'][j], [(1, 1, 1), (0.8, 0.3, 0.2), (1, 1, 1)][j], pitch=-8, roll=4 - 4 * j, soft=0.0, k=2.0) for j in range(3)]
	p.wall((1.95, 0.75, 0.46), (0, 0.37, 0)); p.thing('boombox', (1.42, 0, 0.05), -12, solid=True); p.board('robot_disco', (-1.32, 0.5, 0.0), 0.5, 0.71, 12, -10)
@shop('tools')
def _f(p): p.thing('tool_cart', (-0.75, 0, 0), 6, solid=True); p.thing('ladder_b', (0.35, 0, -0.05), -12, solid=True); p.thing('broom', (1.02, 0, -0.16), 0, -9); p.thing('broom', (1.30, 0, -0.16), 10, -9); p.thing('hose', (1.72, 0, 0.0), 20); p.thing('bucket', (0.98, 0, 0.32), 0); p.thing('bucket', (0.98, 0.10, 0.32), 40); p.thing('tool_chest', (1.62, 0, 0.42), -20, k=0.7)
@shop('bikes')
def _f(p):
	for i, c in enumerate((lin(0.80, 0.14, 0.10), lin(0.10, 0.42, 0.60), lin(0.95, 0.66, 0.10))):
		M = p.M; p.M = M @ mat((-0.9 + i * 0.72, 0, 0), 78, 0, 0); r = 0.33
		for x in (-0.52, 0.52): p.lathe([(r - 0.03, -0.02), (r, -0.012), (r, 0.012), (r - 0.03, 0.02), (r - 0.03, -0.02)], (x, r, 0), 'plain', BLACK, 24, pitch=90); [p.tube([(x, r, 0), (x + 0.31 * C(a), r + 0.31 * S(a), 0)], 0.003, 'chrome', (0.8, 0.8, 0.8), 3) for a in range(0, 360, 30)]
		F = lambda a, b, q=0.015: p.tube([a, b], q, 'paint', c, 7, gloss=0.6); F((-0.52, r, 0), (-0.18, 0.80, 0)); F((-0.18, 0.80, 0), (0.40, 0.78, 0)); F((-0.10, 0.30, 0), (-0.18, 0.88, 0)); F((-0.10, 0.30, 0), (0.42, 0.72, 0)); F((-0.52, r, 0), (-0.10, 0.30, 0)); F((0.38, 0.92, 0), (0.52, r, 0)); p.tube([(0.30, 0.98, -0.24), (0.38, 0.98, -0.1), (0.38, 0.95, 0), (0.38, 0.98, 0.1), (0.30, 0.98, 0.24)], 0.011, 'chrome', (0.8, 0.8, 0.8), 6); p.box((0.24, 0.05, 0.13), (-0.20, 0.91, 0), 'leather', (0.5, 0.3, 0.2), soft=0.02); p.box((0.34, 0.20, 0.24), (0.62, 0.84, 0), 'wicker', (1, 1, 1), soft=0.01, k=2.0) if i % 2 == 0 else None; p.M = M
	p.wall((2.1, 0.95, 1.3), (-0.2, 0.47, 0)); p.board('round_park', (1.35, 0.45, 0), 0.5, 0.5, -10, -10)
@shop('toys')
def _f(p):
	p.lathe([(0.52, 0), (0.55, 0.06), (0.40, 0.10)], (0, 0, 0), 'paint', (0.85, 0.20, 0.16), 20); p.drum((0, 0.5, 0), 0.5, 1.0); p.ball((0, 0.52, 0), 0.40, 'fur', (0.46, 0.21, 0.075), 18, 12, 1.08, k=1.5); p.ball((0, 1.12, 0.02), 0.27, 'fur', (0.46, 0.21, 0.075), 16, 11, k=1.5)
	for s in (-1, 1): p.ball((s * 0.21, 1.34, -0.02), 0.10, 'fur', (0.46, 0.21, 0.075), 12, 8, k=1.5); p.ball((s * 0.36, 0.72, 0.12), 0.13, 'fur', (0.46, 0.21, 0.075), 12, 8, 1.5, k=1.5); p.ball((s * 0.24, 0.14, 0.34), 0.15, 'fur', (0.46, 0.21, 0.075), 12, 8, 1.2, k=1.5); p.ball((s * 0.09, 1.17, 0.255), 0.028, 'plain', (0.02, 0.02, 0.02), 8, 6, gloss=0.2)
	p.ball((0, 1.05, 0.25), 0.11, 'fur', (0.95, 0.80, 0.60), 12, 8, k=1.5); p.ball((0, 1.09, 0.35), 0.035, 'plain', (0.05, 0.03, 0.03), 8, 6, gloss=0.2); p.box((0.30, 0.10, 0.06), (0, 0.87, 0.30), 'velvet', (0.8, 0.1, 0.1), soft=0.02); p.thing('horse', (0.95, 0, 0.12), -20, k=3.2); p.thing('duck', (-0.88, 0, 0.18), 20, k=1.8); p.thing('football', (0.62, 0, 0.48), 0, k=1.2); p.pile(['baseball', 'football'], (-0.55, 0, 0.55), 0.4, 0.2, 3, 1, 1.0)
@shop('clocks')
def _f(p): p.thing('clock_tall', (-0.55, 0, 0), 4, solid=True); p.thing('clock_tall', (0.12, 0, -0.03), -3, k=0.92, solid=True); p.thing('cabinet_low', (1.35, 0, 0), 0, k=0.62, solid=True); [p.thing(n, (0.85 + i * 0.32, 0.42, 0.02), i * 12 - 15, k=1.1) for i, n in enumerate(('clock_mantel', 'clock_alarm', 'clock_mantel', 'clock_alarm'))]
@shop('hats')
def _f(p):
	p.lathe([(0.30, 0), (0.30, 0.03), (0.04, 0.06), (0.03, 0.10)], (0, 0, 0), 'iron', IRON_, 16); p.tube([(0, 0, 0), (0, 1.95, 0)], 0.02, 'brass', (1, 1, 1), 8); p.drum((0, 0.95, 0), 0.10, 1.9); H = [(0.12, 0.10, 0.14), (0.42, 0.14, 0.20), (0.75, 0.60, 0.38), (0.16, 0.30, 0.42), (0.86, 0.80, 0.70), (0.22, 0.34, 0.20)]
	for i in range(9): a, y = i * 80, 0.55 + 0.45 * (i // 3) + 0.10 * (i % 3); x, z = 0.34 * S(a), 0.34 * C(a); p.tube([(0, y - 0.06, 0), (x, y, z)], 0.008, 'brass', (1, 1, 1), 5); h = 0.20 if i % 3 == 0 else 0.11; p.lathe([(0.17, 0.0), (0.175, 0.012), (0.098, 0.018), (0.095 if h > 0.15 else 0.10, h), (0.0, h + 0.012)], (x, y, z), 'velvet', H[i % 6], 18, k=2.0); p.lathe([(0.101, 0.022), (0.101, 0.05)], (x, y, z), 'cloth', H[(i + 2) % 6], 18)
	p.thing('hat_fisher', (0, 1.94, 0), 30, k=1.1); p.thing('mirror', (0.80, 0.0, -0.1), -14, -12)
@shop('shoes')
def _f(p): p.thing('shelf_worn', (0, 0, -0.10), 0, k=0.62, solid=True); [p.thing('boots', (-0.22 + 0.44 * (i % 2), 0.10 + 0.40 * (i // 2), 0.02), 90 + i * 3, k=0.42) for i in range(6)]; p.thing('boots', (0.95, 0, 0.1), 90, k=0.9); p.thing('stool_b', (-0.95, 0, 0.2), 0, solid=True)
@shop('fish')
def _f(p):
	for x, z in ((-0.6, 0), (0.15, 0.08)): p.thing('wine_barrel', (x, 0, z), 30, k=0.86, solid=True); p.lathe([(0.0, 0.0), (0.27, 0.0)][::-1], (x, 0.765, z), 'ice', (0.92, 0.97, 1.0), 16, k=2.0); [fish(p, (x - 0.10 + 0.10 * i, 0.80, z + 0.02 * i), 0.36, [(0.62, 0.70, 0.78), (0.95, 0.50, 0.40), (0.85, 0.80, 0.60)][i], 70 + i * 20) for i in range(3)]
	p.thing('lifebuoy', (0.95, 0.42, -0.14), 0, -10); p.thing('cat_stone', (0.80, 0, 0.32), -60, k=1.3); p.thing('hat_fisher', (0.95, 0.0, 0.4), 0)
@shop('sails')
def _f(p): p.thing('barrel_a', (-0.95, 0, 0), 20, solid=True); p.thing('life_jacket', (0.05, 0.02, -0.1), 0, -10); p.thing('lifebuoy', (0.85, 0, -0.08), 0, -12); p.lathe([(0.0, 0.0), (0.30, 0.0), (0.34, 0.05), (0.30, 0.10), (0.34, 0.15), (0.29, 0.20), (0.32, 0.25), (0.12, 0.28), (0.12, 0.05)], (-0.25, 0, 0.45), 'rope', (1, 1, 1), 20, k=3.0); p.thing('lantern_oil', (-0.95, 0.92, 0), 0, k=1.3); p.tube([(1.5, 0, 0), (1.5, 1.55, -0.15)], 0.02, 'slats', (0.8, 0.6, 0.4), 6); p.box((0.16, 0.55, 0.02), (1.5, 1.60, -0.16), 'slats', (0.8, 0.6, 0.4), pitch=-6, soft=0.008)
@shop('plants')
def _f(p): p.thing('pachira', (-1.05, 0, 0), 0, k=0.8, plain=1); [(pot(p, x, z, r), p.thing(n, (x, r * 1.35, z), i * 50, k=k, plain=1)) for i, (n, x, z, r, k) in enumerate((('plant_tall', -0.45, -0.1, 0.18, 1.0), ('calathea_a', 0.05, 0.2, 0.20, 1.0), ('plant_bush', 0.55, -0.1, 0.22, 1.0), ('anthurium_b', 1.0, 0.22, 0.17, 1.0), ('calathea_b', -0.55, 0.42, 0.16, 1.0), ('anthurium_a', 1.35, -0.1, 0.20, 1.0), ('empodium_a', 0.35, 0.52, 0.12, 1.2)))]; p.thing('can_water', (0.75, 0, 0.5), 30)
def pot(p, x, z, r, tint=(0.86, 0.42, 0.26)): p.lathe([(r * 0.70, 0), (r, r * 1.3), (r * 1.10, r * 1.32), (r * 1.10, r * 1.6), (r * 0.98, r * 1.6), (r * 0.94, r * 1.36), (0, r * 1.36)], (x, 0, z), 'plaster_worn', tint, 16, k=1.0)
@shop('barber')
def _f(p): p.thing('barber', (0, 0, 0), 20, solid=True); p.thing('stool_c', (1.05, 0, 0.1), -30, solid=True); p.board('hats', (-0.95, 0.42, 0.05), 0.5, 0.71, 14, -10)
@shop('sweets')
def _f(p):
	for x, c in ((-0.7, lin(0.95, 0.30, 0.45)), (0.0, lin(0.40, 0.75, 0.85)), (0.7, lin(0.98, 0.72, 0.20))): p.tube([(x, 0, 0), (x, 1.05, 0)], 0.028, 'plain', (0.95, 0.95, 0.92), 8); p.lathe([(0.24, 0), (0.24, 0.05), (0.04, 0.09)], (x, 0, 0), 'plain', c, 16); t = np.linspace(0, 6.5 * math.pi, 80); r = 0.30 * t / t.max(); q = np.stack([x + r * np.cos(t), 1.35 + r * np.sin(t), 0 * t], 1); p.add(tube(q, 0.045, 8, P['candy'], c, 0.25, 2.0)); p.lathe([(0, -0.03), (0.30, -0.03), (0.30, 0.03), (0, 0.03)], (x, 1.35, 0), 'candy', (0.97, 0.95, 0.90), 24, pitch=90, gloss=0.3); p.drum((x, 0.8, 0), 0.10, 1.6)
@shop('magic')
def _f(p): p.thing('chest', (0, 0, 0), 5, solid=True); p.lathe([(0.24, 0.0), (0.25, 0.015), (0.15, 0.022), (0.165, 0.30), (0.150, 0.30), (0.14, 0.05), (0, 0.05)], (0, 0.62, 0), 'velvet', (0.10, 0.08, 0.13), 22, k=2.0); p.lathe([(0.153, 0.03), (0.158, 0.09)], (0, 0.62, 0), 'velvet', (0.8, 0.1, 0.15), 22); [p.ball((s * 0.05, 1.10, 0.0), 0.035, 'fur', (0.95, 0.94, 0.92), 8, 7, 3.4, k=2.0) for s in (-1, 1)]; p.ball((0, 0.95, 0.0), 0.09, 'fur', (0.95, 0.94, 0.92), 10, 8, k=2.0); [p.ball((s * 0.035, 0.97, 0.082), 0.011, 'plain', (0.03, 0.02, 0.02), 6, 4) for s in (-1, 1)]; p.thing('candle_b', (0.62, 0, 0.1), 0, k=1.2); p.thing('chess_king', (-0.75, 0, 0.12), 0, k=9.0); p.light((0.62, 0.47, 0.1), 0.02)
@shop('cinema')
def _f(p): p.board('burp', (0, 1.0, 0.0), 0.95, 1.36, pitch=-5, thick=0.05, frame=('gold', (1, 0.85, 0.5)), k=0.07); p.wall((1.1, 1.75, 0.35), (0, 0.87, 0)); [p.box((0.05, 0.9, 0.05), (s * 0.45, 0.42, -0.18), 'iron', IRON_, pitch=14) for s in (-1, 1)]; [p.lathe([(0.17, 0), (0.17, 0.03), (0.03, 0.06), (0.025, 0.92), (0.05, 0.95), (0.0, 1.0)], (x, 0, 0.45), 'brass', (1, 1, 1), 14) for x in (-1.1, -0.1, 0.9)]; [p.tube([(x + t, 0.86 - 0.16 * 4 * (t) * (1 - t), 0.45) for t in np.linspace(0, 1, 9)], 0.022, 'velvet', (0.7, 0.08, 0.10), 8) for x in (-1.1, -0.1)]; [p.drum((x, 0.5, 0.45), 0.08, 1.0) for x in (-1.1, -0.1, 0.9)]
@shop('camera')
def _f(p): p.thing('projector', (0.0, 0.92, 0), 200, k=1.5); [p.tube([(0, 0.95, 0), (0.42 * S(a), 0, 0.42 * C(a))], 0.018, 'slats', (0.7, 0.5, 0.32), 6) for a in (20, 140, 260)]; p.drum((0, 0.5, 0), 0.30, 1.0); p.board('hats', (0.95, 0.44, -0.02), 0.5, 0.71, -14, -10); p.thing('frame_a', (-0.85, 0.0, 0.0), 14, -14); p.thing('frame_c', (-1.4, 0.0, 0.05), 24, -14)
@shop('skate')
def _f(p):		# three boards and a small ramp nobody admits to have built
	for i, c in enumerate(((0.95, 0.40, 0.20), (0.25, 0.65, 0.55), (0.95, 0.80, 0.25))): M = p.M; p.M = M @ mat((-0.75 + i * 0.34, 0.42, -0.05), 0, -14, 0); t = np.linspace(-1, 1, 11); g = np.array([[(0.10 * u * (1 - 0.3 * abs(v) ** 6), v * 0.40, 0.05 * max(abs(v) - 0.72, 0) * 4 * 0.5) for v in t] for u in (-1, -0.5, 0, 0.5, 1)]); p.add(sheet(g, P['confetti'] if i == 0 else P['stars'] if i == 1 else P['stripes'], c if i else (1, 1, 1), 0.7, k=2.0, both=True, thick=0.012)); [p.lathe([(0, -0.018), (0.027, -0.018), (0.027, 0.018), (0, 0.018)], (sx * 0.075, sy * 0.26, 0.065), 'plain', (0.95, 0.9, 0.8), 10, roll=90) for sx in (-1, 1) for sy in (-1, 1)]; p.M = M
	g = np.array([[(x, 0.42 * (1 - math.cos(u * 1.2)) / (1 - math.cos(1.2)), 0.55 - u * 0.95) for u in np.linspace(0, 1, 7)] for x in np.linspace(0.45, 1.55, 3)]); p.add(sheet(g, P['slats'], (0.85, 0.66, 0.46), 0.8, k=1.0, both=True, thick=0.02)); [p.box((0.03, 0.42, 0.08), (x, 0.21, -0.36), 'slats', (0.7, 0.5, 0.35)) for x in (0.47, 1.53)]; p.wall((1.1, 0.10, 1.05), (1.0, 0.20, 0.05), 0, 24)
@shop('ice')
def _f(p):		# taller than whoever orders it
	p.lathe([(0.30, 0), (0.30, 0.05), (0.06, 0.10)], (0, 0, 0), 'iron', IRON_, 16); p.lathe([(0.05, 0.08), (0.30, 1.00), (0.33, 1.02), (0.33, 1.10), (0.28, 1.10)], (0, 0, 0), 'wicker', (0.95, 0.70, 0.40), 20, k=1.6); [p.ball((x, y, z), r, 'ice', c, 18, 12) for x, y, z, r, c in ((0, 1.24, 0, 0.33, lin(0.98, 0.58, 0.70)), (0.04, 1.62, 0.02, 0.27, lin(0.97, 0.90, 0.64)), (-0.02, 1.92, 0.0, 0.21, lin(0.42, 0.26, 0.17)))]; p.ball((0, 2.15, 0), 0.06, 'candy', (0.85, 0.08, 0.08), 10, 7); p.drum((0, 1.0, 0), 0.30, 2.0)


if __name__ == '__main__': make()
