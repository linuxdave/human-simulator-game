"""Set pieces for the streets: refuse, signs, lights, benches, roadworks. Blender -b --factory-startup -P tools/city_dress/pieces_street.py [-- name name* ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
S = lambda a: math.sin(math.radians(a)); C = lambda a: math.cos(math.radians(a))


# ---- refuse -------------------------------------------------------------------------------------------------------------------------------------------
BLACK_, GREEN_, WHITE_, BLUE_ = (0.10, 0.10, 0.11), (0.10, 0.26, 0.13), (0.82, 0.82, 0.80), (0.16, 0.30, 0.52)
def bag(p, x, z, k=1.0, tint=BLACK_, yaw=0, lean=0, y=0.0): p.thing('bag', (x, y, z), yaw, lean, 0, k, np.array(tint) / 0.30)
def carton(p, at, size, yaw=0, open_=True, tint=(1, 1, 1), pitch=0, roll=0):
	w, h, d = size; M = p.M; p.M = M @ mat(at, yaw, pitch, roll)
	if not open_: p.box(size, (0, h / 2, 0), 'cardboard', tint, soft=0.006, k=1.0); p.box((w * 1.002, 0.004, 0.05), (0, h + 0.001, 0), 'plain', (0.62, 0.48, 0.30), soft=0.0); p.box((w * 0.3, h * 0.22, 0.003), (w * 0.2, h * 0.3, d / 2 + 0.001), 'plain', (0.9, 0.88, 0.8), soft=0.0)
	else:
		for x in (-1, 1): p.box((0.008, h, d), (x * w / 2, h / 2, 0), 'cardboard', tint, soft=0.0, k=1.0); p.box((w * 0.42, 0.006, d * 0.98), (x * (w / 2 + w * 0.17), h - w * 0.10, 0), 'cardboard', tint, roll=-x * 38, soft=0.0, k=1.0)
		for z in (-1, 1): p.box((w, h, 0.008), (0, h / 2, z * d / 2), 'cardboard', tint, soft=0.0, k=1.0); p.box((w * 0.98, 0.006, d * 0.40), (0, h + 0.02, z * (d / 2 + d * 0.16)), 'cardboard', tint, pitch=-z * 20, soft=0.0, k=1.0)
		p.box((w, 0.008, d), (0, 0.01, 0), 'cardboard', tint, soft=0.0)
	p.M = M
def crumbs(p, n, wide, deep, x0=0.0, z0=0.0, kinds=(0, 1, 2, 3, 4, 5, 6)):
	"""Litter on the ground: cups, balls of paper, pizza boxes, newspaper, tins, buns, forks of wood."""
	d = p.dice
	for i in range(n):
		x, z = x0 + d.uniform(-wide, wide), z0 + d.uniform(-deep, deep); yaw = d.uniform(0, 360); k = kinds[int(d.integers(len(kinds)))]; c = [(0.80, 0.22, 0.18), (0.25, 0.60, 0.40), (0.92, 0.70, 0.20), (0.22, 0.42, 0.70)][int(d.integers(4))]
		if k == 0: p.lathe([(0.030, 0), (0.042, 0.105), (0.040, 0.107)], (x, 0.042, z), 'plain', c, 9, yaw=yaw, pitch=88)
		elif k == 1: p.ball((x, 0.035, z), 0.045, 'newspaper', (1, 1, 1), 7, 5, 0.8, k=2.0, yaw=yaw)
		elif k == 2: p.box((0.28, 0.035, 0.28), (x, 0.02, z), 'cardboard', (0.95, 0.92, 0.86), yaw=yaw, soft=0.004, k=2.0); p.box((0.28, 0.006, 0.28), (x - 0.16 * S(yaw), 0.15, z - 0.16 * C(yaw)), 'cardboard', (0.95, 0.92, 0.86), yaw=yaw, pitch=-72, soft=0.0, k=2.0)
		elif k == 3: p.sheet((x, 0.012, z), (0.26 * C(yaw), 0, 0.26 * S(yaw)), (0.34 * S(yaw), 0.010, -0.34 * C(yaw)), 'newspaper', hi=(0.6, 0.8))
		elif k == 4: p.tube([(x - 0.05 * C(yaw), 0.033, z - 0.05 * S(yaw)), (x + 0.05 * C(yaw), 0.033, z + 0.05 * S(yaw))], 0.032, 'chrome', c, 9)
		elif k == 5: p.thing('bun', (x, 0, z), yaw)
		else: p.box((0.14, 0.004, 0.018), (x, 0.004, z), 'planks_rough', (1, 0.9, 0.7), yaw=yaw, soft=0.0)
def bags(name, n, seed, tints, boxes=1):
	@piece(95, 40, name)
	def f(p):
		d = np.random.default_rng(seed)
		for i in range(n): row = i % 3; up = i // 3; x = (row - 1) * 0.55 + d.uniform(-0.12, 0.12); bag(p, x * (1 - 0.25 * up), d.uniform(-0.16, 0.16) - 0.05 * up, d.uniform(0.85, 1.25), tints[i % len(tints)], d.uniform(0, 360), 0, up * 0.36)
		for i in range(boxes): carton(p, (d.uniform(-0.9, 0.9), 0, 0.42 + d.uniform(0, 0.18)), (d.uniform(0.30, 0.5), d.uniform(0.2, 0.38), d.uniform(0.25, 0.4)), d.uniform(-40, 40), i % 2 == 0)
		crumbs(p, 6, 1.0, 0.3, 0, 0.55); p.wall((1.7, 0.6 if n < 4 else 0.85, 0.7), (0, 0.3 if n < 4 else 0.42, 0))
bags('bags_a', 3, 1, [BLACK_]); bags('bags_b', 5, 2, [BLACK_, GREEN_], 2); bags('bags_c', 7, 3, [BLACK_, BLACK_, WHITE_, BLUE_], 2); bags('bags_d', 2, 4, [WHITE_, GREEN_], 2)
@piece(95, 45)
def cans_row(p):
	for i, x in enumerate((-0.90, 0.0)): p.thing('cans', (x * 0.72, 0, 0), i * 70)
	p.wall((2.2, 0.85, 0.6), (-0.32, 0.42, 0)); p.thing('cans', (1.05, 0.29, 0.42), 20, 90, 0); p.wall((0.8, 0.55, 0.9), (1.05, 0.28, 0.80)); bag(p, 1.0, 1.35, 0.8, GREEN_, 40); crumbs(p, 10, 0.6, 0.45, 0.4, 1.35); p.thing('rat', (0.28, 0.0, 1.05), 150, k=1.5)
@piece(110, 50)
def recycle(p):		# three round-topped igloos, as in every old town
	for x, c, n in ((-1.35, (0.12, 0.42, 0.20), 'sign_bin'), (0, (0.14, 0.32, 0.62), 'sign_order'), (1.35, (0.86, 0.60, 0.08), 'sign_crumbs')):
		p.lathe([(0.60, 0), (0.62, 0.25), (0.60, 0.85), (0.50, 1.20), (0.30, 1.45), (0.0, 1.52)], (x, 0, 0), 'paint', c, 20, sharp=60, k=1.0); p.lathe([(0.0, -0.01), (0.13, 0.0), (0.13, 0.04), (0.10, 0.04), (0.095, -0.03), (0, -0.03)], (x, 1.10, 0.50), 'plain', BLACK, 14, pitch=66); p.tube([(x - 0.12, 1.42, 0), (x - 0.12, 1.62, 0), (x + 0.12, 1.62, 0), (x + 0.12, 1.42, 0)], 0.018, 'iron', GREY, 6); p.drum((x, 0.75, 0), 0.60, 1.5); p.board(n, (x, 0.60, 0.625), 0.42, 0.29)
	crumbs(p, 10, 1.8, 0.3, 0, 0.95); carton(p, (0.62, 0, 0.85), (0.45, 0.3, 0.35), 25); bag(p, -0.72, 0.80, 0.8, BLUE_, 30)
def wheelie(p, x, z, c, yaw=0, ajar=0.0, n=None):
	old = p.M; p.M = old @ mat((x, 0, z), yaw); p.taper((0.44, 0.50), (0.56, 0.68), 0.94, (0, 0.07, 0), 'paint', c); p.box((0.60, 0.05, 0.74), (0, 1.045 + ajar * 0.3, 0.02 - ajar * 0.06), 'paint', np.array(c) * 0.85, pitch=-ajar * 50, soft=0.02); p.tube([(-0.24, 1.0, -0.40), (0.24, 1.0, -0.40)], 0.018, 'plain', BLACK, 8)
	for s in (-1, 1): p.tube([(s * 0.24, 0.10, -0.24), (s * 0.30, 0.10, -0.24)], 0.10, 'plain', BLACK, 14)
	if n: p.board(n, (0, 0.60, 0.325), 0.24, 0.168, pitch=-5.5, thick=0.004)
	p.M = old
@piece(95, 45)
def wheelies(p):
	for i, (x, c, y, a, n) in enumerate(((-1.02, (0.20, 0.22, 0.24), 4, 0, None), (-0.34, (0.14, 0.40, 0.18), -6, 0.5, 'sign_bin'), (0.34, (0.16, 0.30, 0.60), 3, 0, None), (1.04, (0.72, 0.18, 0.12), 14, 0, 'sign_hamster'))): wheelie(p, x, 0, c, y, a, n)
	bag(p, -0.34, 0.02, 0.8, WHITE_, 20, 0, 0.84); p.wall((2.75, 1.05, 0.72), (0, 0.52, 0)); crumbs(p, 6, 1.3, 0.2, 0, 0.62); bag(p, 1.55, 0.15, 0.9, BLACK_, 60)
@piece(95, 45)
def wheelie_pair(p): wheelie(p, -0.34, 0, (0.16, 0.34, 0.20), 5, 0.0, 'sign_bin'); wheelie(p, 0.36, 0.03, (0.20, 0.22, 0.24), -9, 0.4); p.wall((1.35, 1.05, 0.72), (0, 0.52, 0)); crumbs(p, 4, 0.7, 0.2, 0, 0.6)
@piece(120, 60)
def skip(p):		# a builder's skip: a kitchen went out this morning, and something with four legs is asleep in it
	c = (0.90, 0.62, 0.08); L, W, H = 3.3, 1.7, 1.15
	for s in (-1, 1): p.box((0.05, H * 1.12, W), (s * (L / 2 - 0.30), H / 2 + 0.10, 0), 'paint', c, roll=-s * 27, soft=0.01); p.box((L - 0.6, H, 0.05), (0, H / 2 + 0.10, s * W / 2), 'paint', c, soft=0.01); p.box((L + 0.05, 0.08, 0.08), (0, H + 0.10, s * W / 2), 'paint', np.array(c) * 0.8, soft=0.01)
	for x in (-0.9, 0, 0.9): [p.box((0.08, H * 0.98, 0.05), (x, H / 2 + 0.12, s * (W / 2 + 0.045)), 'paint', np.array(c) * 0.85, soft=0.008) for s in (-1, 1)]
	p.box((L - 1.1, 0.06, W), (0, 0.10, 0), 'paint', c); u = np.linspace(-L / 2 + 0.12, L / 2 - 0.12, 15); v = np.linspace(-W / 2 + 0.03, W / 2 - 0.03, 8); g = np.array([[(x, H - 0.12 + 0.28 * math.cos(x * 0.9) * math.cos(z * 1.3) + 0.07 * math.sin(x * 7 + z * 5), z) for x in u] for z in v]); p.add(sheet(g, P['gravel'], (0.82, 0.76, 0.70), 1.0, k=0.8)); d = p.dice
	for i in range(9): p.box((d.uniform(0.7, 1.5), 0.03, 0.13), (d.uniform(-1.0, 1.0), H + 0.14 + d.uniform(0, 0.16), d.uniform(-0.6, 0.6)), 'planks_paint', [(1, 1, 1), (0.6, 0.8, 0.75), (0.9, 0.8, 0.6)][i % 3], d.uniform(0, 180), d.uniform(-10, 10), d.uniform(-18, 18))
	for i in range(12): p.box((0.21, 0.065, 0.10), (d.uniform(-1.2, 1.2), H + 0.14, d.uniform(-0.6, 0.6)), 'brick_red', (1, 1, 1), d.uniform(0, 180), d.uniform(-30, 30), 0, k=2.0)
	p.thing('chair_school', (0.55, H + 0.55, 0.1), 40, 150, 20); p.thing('tyre', (-0.8, H + 0.25, 0.25), 0, 70, 20); p.thing('tv', (-0.2, H + 0.16, -0.3), 200, 12, 8); p.thing('elephant', (1.05, H + 0.2, 0.35), 70, k=2.5); bag(p, -1.2, -0.3, 1.0, BLUE_, 0, 0, H); p.box((0.62, 0.42, 0.40), (1.15, H + 0.22, -0.35), 'plain', (0.92, 0.92, 0.90), 24, 0, 28, soft=0.03)
	p.wall((L - 0.3, H + 0.35, W + 0.1), (0, (H + 0.35) / 2, 0)); p.board('sign_order', (0.45, 0.62, W / 2 + 0.085), 0.72, 0.5)
	for x in (-1.55, 1.55): p.box((0.12, 0.35, 0.5), (x, 0.95, 0), 'iron', GREY, soft=0.02)
@piece(110, 50)
def bulky(p):		# put out on the wrong day, as every week
	old = p.M; p.M = old @ mat((-0.95, 0.96, -0.16), 0, -14); p.box((1.45, 1.92, 0.19), (0, 0, 0), 'gingham', (0.75, 0.82, 0.95), soft=0.05, k=1.6); p.box((1.47, 0.03, 0.20), (0, 0.5, 0), 'cloth', (0.8, 0.8, 0.85)); p.M = old; p.thing('armchair', (0.42, 0, 0.12), 24, solid=True); p.thing('tv', (0.42, 0.50, 0.14), 30, -6); p.thing('lantern_wood', (1.22, 0, 0.05), 10); p.thing('frame_b', (1.35, 0.36, -0.16), -8, -14); p.wall((1.5, 1.8, 0.5), (-0.95, 0.9, -0.15)); p.thing('tyre', (-0.1, 0.09, 0.62), 0, 90); p.board('swap', (-0.55, 1.22, 0.16), 0.30, 0.42, pitch=-14, roll=5, thick=0.003); crumbs(p, 6, 1.2, 0.2, 0, 0.7)
@piece(80, 40)
def cartons(p):
	for i in range(9): p.box((1.05 - 0.02 * i, 0.028, 0.78), (0.02 * (i % 3) - 0.55, 0.015 + i * 0.029, 0.01 * (i % 2)), 'cardboard', (1 - 0.04 * (i % 3), 1 - 0.05 * (i % 3), 1 - 0.06 * (i % 2)), yaw=(i * 37) % 9 - 4, soft=0.003, k=1.0)
	p.tube([(-0.55, 0.0, 0.42), (-0.55, 0.275, 0.40), (-0.55, 0.275, -0.40), (-0.55, 0, -0.42)], 0.006, 'rope', (1, 1, 1), 5); carton(p, (0.45, 0, -0.05), (0.62, 0.45, 0.5), 8, False); carton(p, (0.50, 0.45, -0.04), (0.46, 0.34, 0.40), -11, False); carton(p, (0.42, 0.79, -0.06), (0.34, 0.26, 0.30), 22, True); carton(p, (1.02, 0, 0.12), (0.40, 0.32, 0.36), 38, True); p.wall((0.7, 1.05, 0.55), (0.46, 0.52, -0.05)); crumbs(p, 3, 1.0, 0.1, 0, 0.55)
@piece(80, 40)
def pizza_tower(p):		# nobody saw who ate them
	for i in range(17): p.box((0.36, 0.042, 0.36), (0.03 * math.sin(i * 0.9), 0.022 + i * 0.043, 0.02 * math.cos(i * 1.3)), 'cardboard', (0.97, 0.94, 0.88), yaw=(i * 53) % 21 - 10, soft=0.005, k=1.6)
	p.thing('bun', (0.02, 0.76, 0), 0); p.thing('rat', (0.38, 0, 0.18), -60, k=1.6); p.thing('rat', (-0.36, 0, 0.26), 40, k=1.4); p.wall((0.4, 0.74, 0.4), (0, 0.37, 0)); crumbs(p, 3, 0.5, 0.1, 0, 0.42, (2, 5))
def litter(name, seed, n, wide, deep, kinds=(0, 1, 2, 3, 4, 5, 6)):
	@piece(42, 0, name)
	def f(p): p.dice = np.random.default_rng(seed); crumbs(p, n, wide, deep, kinds=kinds)
litter('litter_a', 11, 7, 1.1, 0.35, (0, 1, 3, 4, 6)); litter('litter_b', 12, 9, 0.8, 0.5, (1, 3, 5, 6)); litter('litter_c', 13, 5, 0.5, 0.25, (0, 4, 1)); litter('litter_d', 14, 12, 1.6, 0.4, (0, 1, 2, 3, 4, 5, 6)); litter('litter_paper', 15, 9, 1.4, 0.8, (3, 1, 3))
def leaves(name, seed, n, r):
	@piece(40, 0, name)
	def f(p):
		d = np.random.default_rng(seed)
		for i in range(n): a, q = d.uniform(0, 6.283), r * math.sqrt(d.uniform(0, 1)); yaw = d.uniform(0, 360); s = d.uniform(0.35, 0.60); p.sheet((q * math.cos(a) - s / 2 * C(yaw) + s / 2 * S(yaw) * -1, 0.010 + 0.004 * i, q * math.sin(a) - s / 2 * S(yaw) + s / 2 * C(yaw)), (s * C(yaw), 0.0, s * S(yaw)), (s * S(yaw), 0.014, -s * C(yaw)), 'leaf_fall', [(1, 1, 1), (1.0, 0.86, 0.6), (0.9, 0.7, 0.5)][i % 3])
leaves('leaves_a', 21, 5, 0.7); leaves('leaves_b', 22, 9, 1.2)
@piece(90, 45)
def crates_a(p):
	for i, (x, y, z, w) in enumerate(((-0.42, 0, 0, 4), (0.46, 0, 0.04, -5), (-0.36, 0.35, 0.02, -8), (0.50, 0.35, 0, 7), (0.02, 0.70, 0.02, 3))): p.thing('crate', (x, y, z), w)
	p.wall((1.75, 0.70, 0.45), (0, 0.35, 0)); p.wall((0.85, 0.36, 0.42), (0.02, 0.87, 0.02)); p.thing('crate', (1.28, 0.21, 0.10), 78, 90)
@piece(90, 45)
def crates_b(p):
	for i in range(3): p.thing('crate', (0, i * 0.35, 0), (i * 47) % 13 - 6)
	p.thing('sack', (0.86, 0, 0.1), 80); p.thing('sack', (0.84, 0.17, 0.06), 100); p.thing('sack', (0.88, 0.34, 0.1), 70); p.thing('broom', (-0.52, 0, -0.10), 0, -9); p.wall((0.85, 1.05, 0.44), (0, 0.52, 0)); p.wall((0.75, 0.5, 0.55), (0.86, 0.25, 0.1))
def pallet(p, at=(0, 0, 0), yaw=0, roll=0, pitch=0, tint=(0.62, 0.51, 0.39)):
	old = p.M; p.M = old @ mat(at, yaw, pitch, roll)
	for i in range(7): p.box((1.2, 0.020, 0.095), (0, 0.134, -0.35 + i * 0.1167), 'planks_rough', tint, soft=0.002, k=1.0, shift=(i * 0.21, i * 0.13))
	for z in (-0.35, 0, 0.35): p.box((1.2, 0.020, 0.095), (0, 0.010, z), 'planks_rough', tint, soft=0.002, k=1.0); [p.box((0.10, 0.10, 0.095), (x, 0.072, z), 'planks_rough', np.array(tint) * 0.9, soft=0.003, k=1.0) for x in (-0.55, 0, 0.55)]
	p.M = old
@piece(90, 45)
def pallets(p):
	for i in range(5): pallet(p, (0.02 * (i % 3), i * 0.146, 0.015 * (i % 2)), (i * 31) % 7 - 3)
	pallet(p, (-0.95, 0.60, -0.10), 8, 90 - 12); p.wall((1.25, 0.74, 0.85), (0, 0.37, 0)); p.wall((0.25, 1.2, 0.85), (-0.85, 0.6, -0.1)); p.thing('bucket', (0.2, 0.73, 0), 40)
@piece(90, 45)
def barrels(p): p.thing('barrel_a', (-0.42, 0, 0), 10); p.thing('barrel_a', (0.38, 0, 0.12), 130); p.thing('barrel_a', (-0.02, 0, -0.62), 70); p.thing('barrel_broken', (0.6, 0, 0.95), 14); [p.drum((x, 0.46, z), 0.36, 0.92) for x, z in ((-0.42, 0), (0.38, 0.12), (-0.02, -0.62))]
@piece(90, 45)
def tyres(p):
	for i in range(5): p.thing('tyre', (0.03 * (i % 2), 0.085 + i * 0.17, 0.02 * (i % 3)), i * 50, 90)
	p.thing('shrub_c', (0, 0.80, 0), 20, k=0.62); p.drum((0, 0.42, 0), 0.31, 0.85); p.thing('tyre', (0.60, 0.29, 0.05), 20, -18)


# ---- signs --------------------------------------------------------------------------------------------------------------------------------------------
STREETS = [n[3:] for n in _P if n.startswith('at_')] if (_P := __import__('bench')._prints) else []
def post(p, h, r=0.032, tint=(0.30, 0.31, 0.33), at=(0, 0, 0)): x, y, z = at; p.tube([(x, y, z), (x, y + h, z)], r, 'paint', tint, 10); p.lathe([(r * 2.3, 0), (r * 2.3, 0.025), (r * 1.4, 0.05), (r, 0.10)], at, 'iron', GREY, 12); p.ball((x, y + h, z), r * 1.35, 'paint', tint, 10, 6); p.drum((x, y + h / 2, z), max(r, 0.05), h)
for _n in STREETS:
	@piece(75, 0, 'plate_' + _n)
	def _f(p, n='at_' + _n): p.board(n, (0, 0, 0.016), 0.92, 0.23, frame=('iron', DARK), k=0.016)
	@piece(75, 0, 'blade_' + _n)
	def _f(p, n='at_' + _n): p.board(n, (0.55, 0, 0), 0.96, 0.24, both=True, thick=0.018, btint=(0.25, 0.25, 0.27)); p.box((0.05, 0.28, 0.05), (0.05, 0, 0), 'iron', GREY, soft=0.006)
@piece(90, 50)
def sign_post(p): post(p, 3.35, 0.036); p.lathe([(0.05, 0), (0.085, 0.06), (0.03, 0.14), (0.0, 0.17)], (0, 3.36, 0), 'gold', (1, 0.85, 0.5), 12)
for _n in [n for n in __import__('bench')._prints if n.startswith('to_')]:
	@piece(80, 0, 'arm_' + _n[3:])
	def _f(p, n=_n):		# a finger: it points to +x, and is painted on both sides
		w, h, t = 1.10, 0.20, 0.026; p.box((w, h + 0.012, t), (0.06 + w / 2, 0, 0), 'planks_paint', (0.9, 0.86, 0.78), soft=0.004); p.print_(n, (0.06, -h / 2, t / 2 + 0.001), (w, 0, 0), (0, h, 0)); p.print_(n, (0.06 + w, -h / 2, -t / 2 - 0.001), (-w, 0, 0), (0, h, 0), (1, 1, 1)); p.box((0.06, h * 1.1, 0.075), (0.03, 0, 0), 'iron', GREY, soft=0.006)
for _n in [n for n in __import__('bench')._prints if n.startswith('round_')]:
	@piece(80, 40, 'post_' + _n)
	def _f(p, n=_n): post(p, 2.75, 0.03); p.disc(n, (0, 2.42, 0.045), 0.31)
for _n in [n for n in __import__('bench')._prints if n.startswith('sign_') and n != 'sign_post']:
	@piece(70, 0, 'wall_' + _n[5:])
	def _f(p, n=_n): p.board(n, (0, 0, 0.012), 0.80, 0.56, btint=(0.5, 0.5, 0.5)); [p.ball((x, y, 0.026), 0.012, 'chrome', (0.7, 0.7, 0.7), 6, 4) for x in (-0.37, 0.37) for y in (-0.25, 0.25)]
	@piece(75, 40, 'stand_' + _n[5:])
	def _f(p, n=_n): post(p, 2.05, 0.028, at=(-0.30, 0, 0)); post(p, 2.05, 0.028, at=(0.30, 0, 0)); p.board(n, (0, 1.72, 0.0), 0.92, 0.64, thick=0.066, both=True)
def torn(p, n, x, y, w, roll, z): p.board(n, (x, y, z), w, w / 0.7, roll=roll, thick=0.002, back='newspaper', btint=(0.9, 0.88, 0.8), gloss=0.9)
POSTERS = [n for n, i in __import__('bench')._prints.items() if n in ('cheese_week', 'heist', 'big_band', 'socks', 'vote_pigeon', 'vote_goat', 'snails', 'poo_tours', 'dump_cruise', 'pickles', 'moon_sale', 'whistle', 'laundry_opera', 'hats', 'tuba', 'mountain', 'dino_night', 'naps', 'soup', 'knit', 'robot_disco', 'pigeon_yoga', 'burp', 'tooth', 'spaghetti', 'umbrellas', 'gnomes', 'long_dogs', 'pancakes', 'jelly', 'royal_flush', 'stink_week', 'sofa_race', 'worm_race')]
NOTICES = ['lost_sock', 'found_sock', 'not_lost', 'free_piano', 'swap', 'my_way', 'goat_rent', 'wobbly']
OLD_PAPER = [lin(0.80, 0.42, 0.36), lin(0.86, 0.78, 0.52), lin(0.46, 0.60, 0.66), (0.66, 0.62, 0.54), (0.80, 0.77, 0.68), lin(0.60, 0.68, 0.48)]
def scrap(p, d, x, y, w, h, tint, z):
	"""What is left of older bills: a scrap with ragged edges, glued flat."""
	n = 7; e = 0.022 + 0.05 * min(w, h); top = [(-w / 2 + w * i / n, h / 2 + d.uniform(-e, e)) for i in range(n)]; right = [(w / 2 + d.uniform(-e, e), h / 2 - h * i / n) for i in range(n)]; low = [(w / 2 - w * i / n, -h / 2 + d.uniform(-e, e)) for i in range(n)]; left = [(-w / 2 + d.uniform(-e, e), -h / 2 + h * i / n) for i in range(n)]
	q = np.array([(0, 0)] + top + right + low + left) + (x, y); m = len(q) - 1; g = Geo(); g.put(np.stack([q[:, 0], q[:, 1], np.full(m + 1, z)], 1), np.tile([0, 0, 1.0], (m + 1, 1)), q * 0.8, [[0, (i + 1) % m + 1, i + 1] for i in range(m)], P['plain'], tint, 1.0); p.add(g)
for _i in range(14):
	@piece(60, 0, 'bills_%s' % 'abcdefghijklmn'[_i])
	def _f(p, i=_i):		# pasted on a wall: its middle is at 0, about 1.5 m over the ground
		d = np.random.default_rng(100 + i); n = 3 + i % 3; w = 0.60; q = [POSTERS[(i * 3 + j) % len(POSTERS)] for j in range(n)]; twice = q[0]
		scrap(p, d, 0, 0, w * n + 0.12, 1.02, (0.74, 0.70, 0.60), 0.002); [scrap(p, d, d.uniform(-0.5, 0.5) * n * w, d.choice([-1, 1]) * d.uniform(0.44, 0.55), d.uniform(0.25, 0.55), d.uniform(0.18, 0.34), OLD_PAPER[int(d.integers(6))], 0.004 + 0.0006 * k) for k in range(7)]
		for j in range(n): torn(p, q[j] if i % 4 else twice if j < 2 else q[j], (j - (n - 1) / 2) * (w + 0.02), d.uniform(-0.09, 0.09), w * d.uniform(0.96, 1.04), d.uniform(-2.5, 2.5), 0.009 + 0.003 * j)
		for j in range(1 + i % 2): torn(p, NOTICES[(i * 2 + j) % 8], d.uniform(-0.45, 0.45) * n * w, d.uniform(-0.30, 0.30), 0.21, d.uniform(-9, 9), 0.024 + 0.003 * j)
for _i, _n in enumerate(NOTICES):
	@piece(35, 0, 'note_' + _n)
	def _f(p, n=_n, i=_i): torn(p, n, 0, 0, 0.24, (i * 31) % 11 - 5, 0.005); p.box((0.05, 0.014, 0.001), (-0.08, 0.16, 0.008), 'plain', (0.9, 0.85, 0.6), roll=40, soft=0.0); p.box((0.05, 0.014, 0.001), (0.09, 0.155, 0.008), 'plain', (0.9, 0.85, 0.6), roll=-35, soft=0.0)
for _i, _n in enumerate([n for n in __import__('bench')._prints if n.startswith('neon_')]):
	@piece(140, 0, _n)
	def _f(p, n=_n):		# stands out from the wall: its foot is at the wall, 0, and it is read from both sides along the street
		w, h, t = 1.05, 0.63, 0.13; x = 0.22 + w / 2; p.box((w + 0.04, h + 0.04, t), (x, 0, 0), 'iron', DARK, soft=0.02); p.print_(n, (0.22, -h / 2, t / 2 + 0.003), (w, 0, 0), (0, h, 0), (1, 1, 1), NEON + 0.95); p.print_(n, (0.22 + w, -h / 2, -t / 2 - 0.003), (-w, 0, 0), (0, h, 0), (1, 1, 1), NEON + 0.95)
		for y in (-0.22, 0.22): p.tube([(0, y, 0), (0.24, y, 0)], 0.018, 'iron', GREY, 6)
		p.box((0.02, 0.6, 0.16), (0.01, 0, 0), 'iron', GREY, soft=0.004); p.tube([(0.05, 0.34, 0), (0.3, 0.42, 0), (0.6, 0.34, 0)], 0.008, 'plain', BLACK, 5)
@piece(110, 55)
def advert_column(p):		# with a hat of tin
	p.lathe([(0.74, 0), (0.74, 0.18), (0.64, 0.24), (0.62, 0.30), (0.62, 2.55), (0.70, 2.60), (0.74, 2.70), (0.70, 2.78), (0.60, 2.84), (0.42, 3.05), (0.16, 3.18), (0.10, 3.26), (0.12, 3.34), (0.0, 3.42)], (0, 0, 0), 'paint', (0.12, 0.30, 0.22), 28, k=0.6); p.drum((0, 1.6, 0), 0.66, 3.2); p.lathe([(0.625, 0.32), (0.625, 2.53)], (0, 0, 0), 'newspaper', (0.86, 0.82, 0.74), 28, k=0.8); d = p.dice
	for i in range(6): p.wrap(POSTERS[(i * 5) % len(POSTERS)], 0.631 + 0.002 * (i % 2), i * 60 + d.uniform(-4, 4), 0.62, 1.42 + d.uniform(-0.05, 0.05), 0.90); p.wrap(POSTERS[(i * 5 + 2) % len(POSTERS)], 0.631 + 0.002 * (i % 2), i * 60 + 24 + d.uniform(-4, 4), 0.60, 0.44 + d.uniform(-0.05, 0.05), 0.87)
	p.wrap('not_lost', 0.638, 14, 0.26, 1.18, 0.37, 3); p.wrap('lost_sock', 0.638, 190, 0.26, 1.24, 0.37, 3)
@piece(110, 50)
def town_map(p):
	for x in (-0.86, 0.86): p.tube([(x, 0, 0), (x, 2.45, 0)], 0.045, 'paint', (0.12, 0.30, 0.22), 10); p.ball((x, 2.50, 0), 0.075, 'gold', (1, 0.85, 0.5), 12, 8); p.lathe([(0.12, 0), (0.12, 0.04), (0.05, 0.10)], (x, 0, 0), 'iron', GREY, 12); p.drum((x, 1.2, 0), 0.06, 2.4)
	p.board('map', (0, 1.52, 0), 1.60, 1.33, both=True, thick=0.05, frame=('planks_dark', (0.7, 0.5, 0.4)), k=0.05); p.box((1.95, 0.05, 0.34), (0, 2.34, 0), 'paint', (0.12, 0.30, 0.22), soft=0.012); p.wall((1.75, 1.5, 0.08), (0, 1.5, 0)); p.light((0.0, 2.29, 0.12), 0.035)
@piece(650, 200)
def billboard(p):		# on a roof: its feet at 0. What hangs on it, and who stands in front of that, comes from FriendAds (expansions/friends/friend_ads.gd); its lamps stand below on the walk and look up, so that nobody has a shadow on their face
	w, h, y0 = 6.4, 3.2, 1.5; moss, rust, zinc = (0.13, 0.29, 0.25), (0.34, 0.40, 0.38), (0.72, 0.76, 0.78); mid = y0 + h / 2
	p.box((w + 0.10, h + 0.10, 0.04), (0, mid, 0.035), 'paint', zinc, soft=0.0, k=0.4); p.box((w + 0.20, h + 0.20, 0.03), (0, mid, 0.0), 'iron_worn', (0.62, 0.58, 0.54), soft=0.004, k=0.5)
	for y in (y0 - 0.085, y0 + h + 0.085): p.box((w + 0.34, 0.17, 0.155), (0, y, 0.055), 'paint', moss, soft=0.012, k=0.5); p.box((w + 0.02, 0.035, 0.05), (0, y + (0.10 if y < mid else -0.10), 0.095), 'paint', CREAM, soft=0.004)
	for x in (-w / 2 - 0.085, w / 2 + 0.085): p.box((0.17, h + 0.02, 0.155), (x, mid, 0.055), 'paint', moss, soft=0.012, k=0.5); p.box((0.035, h + 0.02, 0.05), (x + (0.10 if x < 0 else -0.10), mid, 0.095), 'paint', CREAM, soft=0.004)
	for y in np.linspace(y0 + 0.25, y0 + h - 0.25, 4): p.box((w + 0.22, 0.09, 0.06), (0, y, -0.045), 'iron_worn', rust, soft=0.006)
	for x in np.linspace(-w * 0.42, w * 0.42, 4):
		for d in (-0.055, 0.055): p.box((0.14, h + 1.55, 0.018), (x, (h + 1.55) / 2, -0.15 + d), 'iron_worn', rust, soft=0.003)
		p.box((0.018, h + 1.55, 0.10), (x, (h + 1.55) / 2, -0.15), 'iron_worn', rust, soft=0.0); p.box((0.34, 0.03, 0.34), (x, 0.015, -0.15), 'iron_worn', rust, soft=0.005); p.box((0.30, 0.03, 0.30), (x, 0.015, -1.62), 'iron_worn', rust, soft=0.005)
		p.tube([(x, 0.03, -1.62), (x, h * 0.72 + 1.4, -0.21)], 0.045, 'iron_worn', rust, 12); p.tube([(x, 0.9, -0.21), (x, 0.9, -1.27)], 0.026, 'iron_worn', rust, 10); p.drum((x, 1.0, -0.15), 0.10, 2.0)
		for sx in (-1, 1):
			for sz in (-1, 1): p.lathe([(0.0, 0.052), (0.017, 0.052), (0.017, 0.03), (0.0, 0.03)], (x + sx * 0.125, 0, -0.15 + sz * 0.125), 'iron', zinc, 6)
		p.tube([(x, 1.28, -0.10), (x, 1.28, 0.80)], 0.030, 'iron_worn', rust, 10); p.tube([(x, 0.80, -0.10), (x, 1.24, 0.66)], 0.018, 'iron_worn', rust, 8)
	for a, b in ((-w * 0.42, -w * 0.14), (w * 0.14, w * 0.42)): p.tube([(a, 0.12, -0.15), (b, 1.38, -0.15)], 0.014, 'iron', GREY, 8); p.tube([(b, 0.12, -0.15), (a, 1.38, -0.15)], 0.014, 'iron', GREY, 8)
	# the walk, its rail, and the ladder up to it
	p.box((w + 0.20, 0.035, 0.56), (0, 1.325, 0.47), 'grate', (0.7, 0.7, 0.7), soft=0.004)
	for z in (0.19, 0.76): p.box((w + 0.24, 0.10, 0.045), (0, 1.285, z), 'paint', moss, soft=0.006)
	for x in np.linspace(-w / 2 - 0.09, w / 2 + 0.09, 6): p.tube([(x, 1.30, 0.785), (x, 1.62, 0.785)], 0.014, 'paint', moss, 8)
	p.tube([(-w / 2 - 0.09, 1.62, 0.20), (-w / 2 - 0.09, 1.62, 0.785), (w / 2 + 0.09, 1.62, 0.785), (w / 2 + 0.09, 1.62, 0.20)], 0.016, 'paint', moss, 8)
	for s in (-1, 1): p.tube([(-w / 2 - 0.42 + s * 0.17, 0.0, 0.42), (-w / 2 - 0.42 + s * 0.17, 2.30, 0.42)], 0.018, 'iron_worn', rust, 8)
	for i in range(7): p.tube([(-w / 2 - 0.59, 0.24 + i * 0.29, 0.42), (-w / 2 - 0.25, 0.24 + i * 0.29, 0.42)], 0.011, 'iron', GREY, 6)
	# the lamps
	for x in (np.arange(4) + 0.5) / 4 * w - w / 2:
		p.tube([(x, 1.285, 0.76), (x, 1.25, 0.90), (x, 1.235, 1.03), (x, 1.27, 1.12), (x, 1.345, 1.165)], 0.021, 'paint', moss, 10); at = (x, 1.36, 1.17)
		p.lathe([(0.0, 0.075), (0.040, 0.068), (0.055, 0.038), (0.085, 0.012), (0.152, -0.065), (0.194, -0.138), (0.206, -0.174), (0.206, -0.20), (0.194, -0.204)], at, 'paint', moss, 26, pitch=152); p.lathe([(0.194, -0.204), (0.185, -0.174), (0.14, -0.085), (0.065, -0.033), (0.0, -0.026)], at, 'plain', CREAM, 26, pitch=152)
		p.lathe([(0.0, -0.206), (0.08, -0.202), (0.145, -0.191), (0.188, -0.176)], at, 'glow', (1.0, 0.90, 0.72), 26, gloss=GLOW + 0.9, pitch=152)
	p.wall((w + 0.3, h + 0.3, 0.16), (0, mid, 0.02))
@piece(650, 200)
def billboard_trestle(p):		# where the gable of the house would stand in front of the board: the board's steel stands on this. Its own feet at 0, the feet of the board on its top, 1.9 metres up
	w, H = 6.4, 1.9; rust, zinc = (0.34, 0.40, 0.38), (0.72, 0.76, 0.78); X = np.linspace(-w * 0.42, w * 0.42, 4); long = w * 0.84 + 0.62; leg = H - 0.18 - 0.156
	for z in (-0.15, -1.62):
		for y in (H - 0.009, H - 0.171): p.box((long, 0.018, 0.17), (0, y, z), 'iron_worn', rust, soft=0.003)
		p.box((long, 0.146, 0.014), (0, H - 0.09, z), 'iron_worn', rust, soft=0.0)
		for x in X:
			p.box((0.54, 0.13, 0.48), (x, 0.065, z), 'granite', (0.70, 0.69, 0.66), soft=0.018, k=0.7); p.box((0.32, 0.026, 0.30), (x, 0.143, z), 'iron_worn', rust, soft=0.004); p.drum((x, H / 2, z), 0.10, H)
			for d in (-0.055, 0.055): p.box((0.14, leg, 0.018), (x, 0.156 + leg / 2, z + d), 'iron_worn', rust, soft=0.003); p.box((0.012, 0.12, 0.05), (x, H - 0.09, z + d * 0.75), 'iron_worn', rust, soft=0.002)
			p.box((0.018, leg, 0.10), (x, 0.156 + leg / 2, z), 'iron_worn', rust, soft=0.0); p.box((0.24, 0.016, 0.17), (x, H - 0.188, z), 'iron_worn', rust, soft=0.003)
			for sx in (-1, 1):
				for sz in (-1, 1): p.lathe([(0.0, 0.052), (0.017, 0.052), (0.017, 0.03), (0.0, 0.03)], (x + sx * 0.125, 0.126, z + sz * 0.115), 'iron', zinc, 6)
				p.lathe([(0.0, 0.024), (0.013, 0.024), (0.013, 0.0), (0.0, 0.0)], (x + sx * 0.095, H, z + 0.045), 'iron', zinc, 6)
		for a, b in ((X[0], X[1]), (X[2], X[3])):
			for q, r in ((a, b), (b, a)): p.tube([(q, 0.22, z), (r, H - 0.24, z)], 0.013, 'iron', GREY, 8); p.tube([(q + (r - q) * 0.60, 0.22 + (H - 0.46) * 0.60, z), (q + (r - q) * 0.70, 0.22 + (H - 0.46) * 0.70, z)], 0.024, 'iron', zinc, 10)
	for x in X:
		p.box((0.09, 0.11, 1.30), (x, H - 0.09, -0.885), 'iron_worn', rust, soft=0.004)
		for s in (-1, 1): p.tube([(x + s * 0.035, 0.24, -0.885 + s * 0.67), (x + s * 0.035, H - 0.22, -0.885 - s * 0.67)], 0.021, 'iron_worn', rust, 10)
	# the ladder comes all the way down
	for s in (-1, 1): p.tube([(-w / 2 - 0.42 + s * 0.17, 0.0, 0.42), (-w / 2 - 0.42 + s * 0.17, H + 0.01, 0.42)], 0.018, 'iron_worn', rust, 8); p.box((0.09, 0.012, 0.09), (-w / 2 - 0.42 + s * 0.17, 0.006, 0.42), 'iron_worn', rust, soft=0.002)
	for i in range(1, 7): p.tube([(-w / 2 - 0.59, H + 0.24 - i * 0.29, 0.42), (-w / 2 - 0.25, H + 0.24 - i * 0.29, 0.42)], 0.011, 'iron', GREY, 6)
	for y in (0.75, 1.55): p.tube([(-w / 2 - 0.25, y, 0.42), (X[0], y, -0.095)], 0.012, 'iron_worn', rust, 8)
for _n in [n for n in __import__('bench')._prints if n.startswith('mural_')]:
	@piece(260, 0, _n)
	def _f(p, n=_n): w = 5.6; p.print_(n, (-w / 2, 0, 0.018), (w, 0, 0), (0, w, 0), (0.92, 0.90, 0.86), 0.95)		# painted on a gable: its foot in the middle at 0


# ---- lights -------------------------------------------------------------------------------------------------------------------------------------------
WARM = ((1.0, 0.80, 0.50),); GAY = ((1.0, 0.42, 0.30), (1.0, 0.80, 0.40), (0.45, 0.85, 0.50), (0.45, 0.70, 1.0), (0.95, 0.50, 0.80))
for _l in (5, 7, 9, 12, 16, 21):
	@piece(130, 0, 'garland_%d' % _l)
	def _f(p, l=_l): p.string((-l / 2, 0, 0), (l / 2, 0, 0), l * 0.075, 14, bulbs=int(l * 1.7), colours=WARM); [p.box((0.03, 0.09, 0.09), (s * l / 2, 0, 0), 'iron', GREY, soft=0.008) for s in (-1, 1)]
	@piece(120, 0, 'garland_gay_%d' % _l)
	def _f(p, l=_l): p.string((-l / 2, 0, 0), (l / 2, 0, 0), l * 0.085, 14, bulbs=int(l * 1.5), colours=GAY, size_=0.05); [p.box((0.03, 0.09, 0.09), (s * l / 2, 0, 0), 'iron', GREY, soft=0.008) for s in (-1, 1)]
	@piece(110, 0, 'bunting_%d' % _l)
	def _f(p, l=_l):
		sag = l * 0.06; at = lambda t: np.array([(t - 0.5) * l, -sag * 4 * t * (1 - t), 0]); p.string((-l / 2, 0, 0), (l / 2, 0, 0), sag, 14, r=0.005, tint=(0.8, 0.78, 0.7)); n = int(l * 2.4); T = [(0.85, 0.16, 0.12), (0.95, 0.72, 0.12), (0.10, 0.45, 0.55), (0.95, 0.93, 0.85), (0.20, 0.52, 0.24)]
		for i in range(n):
			a, b = at((i + 0.12) / n), at((i + 0.88) / n); c = (a + b) / 2 - (0, 0.30, 0); g = Geo(); g.put([a, b, c, a, b, c], [[0, 0, 1.0]] * 3 + [[0, 0, -1.0]] * 3, [(0, 0), (0.3, 0), (0.15, 0.3)] * 2, [[2, 1, 0], [3, 4, 5]], P['cloth'], T[i % 5], [FLAG + 0.0, FLAG + 0.0, FLAG + 0.75] * 2); p.add(g)
for _i, _n in enumerate([n for n in __import__('bench')._prints if n.startswith('ban_')]):
	@piece(170, 80, 'across_%s' % _n[4:])
	def _f(p, n=_n):		# a cloth across the whole street, between two ropes; it is 20 m from hook to hook
		L, w, h = 20.0, 7.6, 1.9
		for y0, y1 in ((0.0, -0.75), (-2.2, -0.75 - h)): p.string((-L / 2, y0, 0), (-w / 2, y1, 0), 0.25, 8, r=0.012, tint=(0.75, 0.7, 0.6)); p.string((L / 2, y0, 0), (w / 2, y1, 0), 0.25, 8, r=0.012, tint=(0.75, 0.7, 0.6))
		for e in (1, -1):		# both ways, and it swells a little in the wind
			a = np.linspace(-1, 1, 13); G_ = Geo(); num, lo, hi = printed(n)
			for j in range(12):
				q = [(e * a[j + d] * w / 2, y, e * 0.02 + 0.16 * math.cos(a[j + d] * 1.5 * math.pi)) for d, y in ((0, -0.75 - h), (1, -0.75 - h), (1, -0.75), (0, -0.75))]; u = [lo[0] + (hi[0] - lo[0]) * (a[j + d] + 1) / 2 for d in (0, 1)]; G_.put(q, [[0, 0, e]] * 4, [(u[0], hi[1]), (u[1], hi[1]), (u[1], lo[1]), (u[0], lo[1])], [[0, 1, 2], [0, 2, 3]], num, (1, 1, 1), 0.9)
			p.add(G_)
		[p.box((0.03, 0.12, 0.12), (s_ * L / 2, y, 0), 'iron', GREY, soft=0.008) for s_ in (-1, 1) for y in (0, -2.2)]
for _l in (6, 8):
	@piece(120, 0, 'lanterns_%d' % _l)
	def _f(p, l=_l):		# lanterns of paper
		sag = l * 0.07; p.string((-l / 2, 0, 0), (l / 2, 0, 0), sag, 14); n = int(l * 0.95)
		for i in range(n): t = (i + 0.5) / n; x, y = (t - 0.5) * l, -sag * 4 * t * (1 - t); c = [(1.0, 0.30, 0.20), (1.0, 0.74, 0.30), (0.95, 0.92, 0.80)][i % 3]; r = 0.15 + 0.03 * (i % 2); p.tube([(x, y, 0), (x, y - 0.10, 0)], 0.004, 'plain', BLACK, 4); p.lathe([(0.05, 0), (r * 0.72, r * 0.32), (r, r * 0.95), (r * 0.72, r * 1.58), (0.05, r * 1.9)], (x, y - 0.10 - r * 1.9, 0), 'linen', c, 12, k=3.0, gloss=GLOW + 0.30); p.lathe([(0.055, 0), (0.055, 0.02)], (x, y - 0.115, 0), 'plain', BLACK, 8)
def lamp(name, what, at, bulb, r=0.05, k=1.0, yaw=0, reach=120):
	@piece(reach, 40, name)
	def f(p): p.thing(what, at, yaw, k=k); p.light(bulb, r)
lamp('wall_lamp_a', 'wlamp_a', (0, -0.2, 0.09), (0, 0.02, 0.10), 0.045); lamp('wall_lamp_b', 'wlamp_b', (0, -0.17, 0.13), (0, -0.112, 0.19), 0.042); lamp('wall_lamp_old', 'lamp_wall', (0, -0.8, 0.42), (0, 0.24, 0.63), 0.075);
@piece(120, 40)
def wall_lamp_c(p):		# a trough of tin on two chains, with a tube of light in it
	p.thing('lamp_cage', (0, -0.36, 0.20)); p.tube([(-0.46, -0.315, 0.20), (0.46, -0.315, 0.20)], 0.026, 'glow', (1.0, 0.80, 0.52), 8, gloss=GLOW + 0.9)
	for s in (-1, 1): p.tube([(s * 0.225, 0.30, 0.0), (s * 0.225, 0.37, 0.03), (s * 0.225, 0.372, 0.21)], 0.012, 'iron', GREY, 6); p.box((0.05, 0.13, 0.012), (s * 0.225, 0.32, 0.006), 'iron', GREY, soft=0.003)
lamp('flood_light', 'flood', (0, -0.2, 0.22), (0, -0.19, 0.22), 0.06)
@piece(120, 50)
def lamp_goose(p):		# a swan's neck over a shop's back door
	p.box((0.12, 0.20, 0.03), (0, 0, 0.015), 'iron', GREY, soft=0.01); p.tube([(0, 0.02, 0.03), (0, 0.25, 0.10), (0, 0.38, 0.30), (0, 0.34, 0.50), (0, 0.22, 0.56)], 0.016, 'paint', (0.12, 0.30, 0.22), 8); p.lathe([(0.05, 0.085), (0.185, -0.015), (0.20, -0.02), (0.19, 0.0), (0.06, 0.10), (0.03, 0.13)], (0, 0.09, 0.56), 'paint', (0.12, 0.30, 0.22), 18); p.light((0, 0.11, 0.56), 0.05)


# ---- to sit on, to lean on ----------------------------------------------------------------------------------------------------------------------------
GREEN__ = (0.12, 0.30, 0.20)
@piece(110, 50)
def bench_long(p):		# slats on iron legs
	for x in (-0.82, 0.82):
		p.box((0.05, 0.42, 0.06), (x, 0.21, 0.18), 'iron', GREY, soft=0.012); p.box((0.05, 0.86, 0.06), (x, 0.42, -0.20), 'iron', GREY, pitch=-7, soft=0.012); p.box((0.05, 0.05, 0.46), (x, 0.40, 0.0), 'iron', GREY, soft=0.012); p.tube([(x, 0.62, -0.20), (x, 0.66, 0.05), (x, 0.60, 0.20), (x, 0.42, 0.21)], 0.018, 'iron', GREY, 7)
	for i in range(4): p.box((1.95, 0.032, 0.095), (0, 0.445, 0.17 - i * 0.112), 'slats', (0.62, 0.36, 0.20), soft=0.008, k=1.0)
	for i in range(3): p.box((1.95, 0.095, 0.028), (0, 0.58 + i * 0.125, -0.215 - i * 0.015), 'slats', (0.62, 0.36, 0.20), pitch=-7, soft=0.008, k=1.0)
	p.wall((1.95, 0.46, 0.50), (0, 0.23, 0)); p.wall((1.95, 0.45, 0.08), (0, 0.66, -0.23)); p.seat((-0.55, 0.0, 0.02), 0, 0.72); p.seat((0.55, 0.0, 0.02), 0, 0.72); p.box((0.30, 0.09, 0.006), (0, 0.71, -0.215), 'brass', (1, 1, 1), pitch=-7, soft=0.0)
@piece(110, 50)
def bench_sofa(p):		# somebody lives out here, and rather well
	p.thing('sofa', (0, 0, 0), solid=False); p.wall((2.6, 0.45, 0.85), (0, 0.22, 0)); p.wall((2.6, 0.6, 0.2), (0, 0.75, -0.36)); p.thing('ottoman', (-0.2, 0, 1.05), 8, k=0.8, solid=True); p.thing('round_table_b', (1.80, 0, 0.05), 0, k=0.72, solid=True); p.thing('lantern_oil', (1.76, 0.54, 0.02), 20); p.thing('teacup', (1.90, 0.54, 0.16), 60, k=0.7); p.thing('books_b', (-0.22, 0.50, 1.05), 30); p.thing('radio', (-1.75, 0, 0.05), 24, solid=True); p.light((1.76, 0.66, 0.02), 0.022)
	p.sheet((-1.6, 0.012, 1.75), (3.2, 0, 0), (0, 0.0, -2.1), 'rug'); p.seat((-0.75, 0.0, 0.12), 0, 0.95); p.seat((0.62, 0.0, 0.12), 0, 0.95)
@piece(110, 50)
def bench_stone(p): p.box((2.1, 0.12, 0.55), (0, 0.42, 0), 'granite', (1, 1, 1), soft=0.02, solid=True); [p.box((0.35, 0.36, 0.42), (x, 0.18, 0), 'granite', (0.85, 0.85, 0.85), soft=0.02, solid=True) for x in (-0.75, 0.75)]; p.seat((-0.55, 0, 0), 0, 0.7); p.seat((0.55, 0, 0), 0, 0.7)
@piece(110, 50)
def bench_ring(p):		# round a tree
	n = 12
	for i in range(n):
		a = i * 360 / n + 15; old = p.M; p.M = old @ mat((0, 0, 0), a)
		for j in range(4): w = 2 * (1.02 + j * 0.115) * math.tan(math.pi / n) * 0.985; p.box((w, 0.035, 0.10), (0, 0.445, 1.02 + j * 0.115), 'planks_worn', (0.95, 0.85, 0.7), soft=0.006, k=1.0, shift=(i * 0.31, j * 0.2))
		if i % 2 == 0: p.box((0.05, 0.42, 0.46), (0, 0.21, 1.20), 'iron', GREY, soft=0.01)
		p.wall((0.62, 0.46, 0.46), (0, 0.23, 1.20)); p.M = old
	for a in (45, 165, 285): p.seat((1.20 * S(a), 0, 1.20 * C(a)), a, 0.85)
@piece(130, 60)
def bus_stop(p):
	c = (0.12, 0.30, 0.22); W, D, H = 3.4, 1.35, 2.45
	for x in (-W / 2, 0, W / 2): p.box((0.08, H, 0.08), (x, H / 2, -D / 2), 'paint', c, soft=0.012); p.drum((x, H / 2, -D / 2), 0.06, H)
	for x in (-W / 2, W / 2): p.box((0.08, H, 0.08), (x, H / 2, D / 2 - 0.15), 'paint', c, soft=0.012); p.drum((x, H / 2, D / 2 - 0.15), 0.06, H)
	p.box((W + 0.35, 0.07, D + 0.45), (0, H + 0.06, 0.05), 'paint', c, soft=0.03, pitch=2.5); p.box((W + 0.39, 0.03, D + 0.49), (0, H + 0.02, 0.05), 'chrome', (0.8, 0.8, 0.8), pitch=2.5); p.box((W - 0.1, 0.9, 0.035), (0, 0.62, -D / 2), 'planks_paint', (0.60, 0.80, 0.70), soft=0.006, solid=True); p.board('take_a_bite', (-0.86, 1.70, -D / 2), 1.5, 0.95, both=True, thick=0.04, frame=('iron', GREY)); p.board('bus', (0.86, 1.70, -D / 2), 0.90, 0.95, both=True, thick=0.04, frame=('iron', GREY)); p.wall((W, 1.3, 0.08), (0, 1.75, -D / 2))
	for i in range(3): p.box((W - 0.5, 0.035, 0.11), (0, 0.45, -0.42 + i * 0.13), 'slats', (0.62, 0.36, 0.20), soft=0.008, k=1.0)
	for x in (-1.2, 0, 1.2): p.box((0.05, 0.43, 0.36), (x, 0.215, -0.30), 'iron', GREY, soft=0.01)
	p.wall((W - 0.5, 0.46, 0.38), (0, 0.23, -0.30)); [p.seat((x, 0, -0.28), 0, 0.75) for x in (-0.95, 0, 0.95)]; p.light((0, H - 0.03, 0.1), 0.05); post(p, 2.9, 0.035, c, (W / 2 + 0.65, 0, 0.5)); p.disc('round_snail', (W / 2 + 0.65, 2.62, 0.55), 0.27, both=False); p.thing('suitcase', (1.25, 0, 0.12), 70); p.thing('hat_fisher', (0.36, 0.47, -0.30), 30); crumbs(p, 4, 1.2, 0.3, 0, 0.2, (0, 1, 3, 4))
@piece(120, 55)
def phone(p):		# the line is always free, and the receiver is a banana
	c = (0.10, 0.46, 0.50); p.box((0.95, 2.35, 0.08), (0, 1.175, -0.42), 'paint', c, soft=0.02, solid=True)
	for x in (-0.46, 0.46): p.box((0.07, 1.55, 0.72), (x, 1.55, -0.08), 'paint', c, soft=0.03, solid=True)
	p.lathe([(0.50, 0), (0.49, 0.10), (0.36, 0.30), (0.0, 0.40)], (0, 2.32, -0.08), 'paint', c, 20, k=0.8); p.board('sign_order', (0, 2.12, 0.30), 0.80, 0.24); p.box((0.46, 0.62, 0.16), (0, 1.45, -0.32), 'iron', (0.5, 0.5, 0.5), soft=0.02)
	for i in range(12): p.box((0.045, 0.035, 0.02), (-0.02 + (i % 3) * 0.06, 1.52 - i // 3 * 0.05, -0.235), 'chrome', (0.9, 0.9, 0.9), soft=0.004)
	p.thing('bananas', (-0.16, 1.60, -0.20), 0, 90, 0, 1.25); p.tube([(-0.16, 1.46, -0.18), (-0.20, 1.10, -0.12), (-0.05, 0.98, -0.16), (0.10, 1.18, -0.22)], 0.012, 'chrome', (0.8, 0.8, 0.8), 6); p.box((0.84, 0.03, 0.34), (0, 1.02, -0.22), 'plate', (0.9, 0.9, 0.9)); p.thing('books_b', (0.22, 1.035, -0.22), 14); p.light((0, 2.26, -0.05), 0.05); p.box((1.0, 0.05, 0.95), (0, 0.025, -0.05), 'concrete', (0.9, 0.9, 0.9))
@piece(130, 60)
def kiosk(p):		# papers, sweets, gossip
	c, d_ = (0.12, 0.30, 0.22), p.dice; n = 6; R = 1.15
	for i in range(n):
		old = p.M; p.M = old @ mat((0, 0, 0), i * 60); w = 2 * R * math.tan(math.pi / n) * 1.0
		p.box((w, 1.0, 0.06), (0, 0.5, R), 'paint', c, soft=0.01); p.box((w * 0.8, 0.7, 0.03), (0, 0.5, R + 0.04), 'paint', np.array(c) * 1.4, soft=0.01); p.box((0.10, 2.45, 0.10), (w / 2, 1.22, R - 0.02), 'paint', c, soft=0.02); p.box((w, 0.30, 0.07), (0, 2.30, R), 'paint', c, soft=0.01); p.wall((w, 1.02, 0.12), (0, 0.51, R)); p.box((w + 0.12, 0.05, 0.36), (0, 1.02, R + 0.05), 'planks_dark', (0.9, 0.7, 0.5), soft=0.01)
		if i:		# the papers stand in rows all the way up
			p.box((w, 1.1, 0.03), (0, 1.60, R - 0.05), 'planks_dark', (0.6, 0.5, 0.4)); p.wall((w, 1.1, 0.10), (0, 1.6, R - 0.05)); m = 0
			for y in (1.08, 1.42, 1.76): p.tube([(-w / 2, y + 0.06, R + 0.03), (w / 2, y + 0.06, R + 0.03)], 0.006, 'chrome', (0.8, 0.8, 0.8), 4); [p.board((POSTERS + NOTICES)[(i * 11 + m * 7 + k * 5 + int(y * 10)) % 38], (-w / 2 + 0.17 + k * 0.245, y + 0.16, R - 0.01), 0.215, 0.307, pitch=-8, thick=0.006) for k in range(5)]
		p.M = old
	p.lathe([(1.55, 0), (1.58, 0.05), (1.40, 0.14), (0.95, 0.40), (0.40, 0.62), (0.16, 0.70), (0.13, 0.82), (0.20, 0.92), (0.0, 1.06)], (0, 2.44, 0), 'roof_slate', (0.55, 0.85, 0.75), 24, k=0.6); p.lathe([(0.0, 0.0), (1.50, 0.0)], (0, 2.45, 0), 'paint', c, 24)
	p.board('sign_moon', (0, 2.30, R + 0.045), 1.0, 0.26); p.thing('till', (0.32, 1.045, R - 0.32), 180, k=0.62); p.thing('cookie_b', (-0.3, 1.045, R + 0.05)); [p.thing(['cookie_a', 'cookie_b', 'bun', 'apple'][k % 4], (-0.45 + 0.13 * k, 1.045, R + 0.08), k * 50) for k in range(5)]; p.light((0, 2.38, 0.6), 0.07); p.thing('stool_b', (-0.1, 0, 0.1), 10); p.thing('cat_stone', (-0.32, 1.045, 0.86), 20)
@piece(110, 50)
def cabinet_a(p): p.thing('box_utility', (0, 0, 0), solid=True); p.board('not_lost', (-0.16, 0.62, 0.222), 0.20, 0.285, roll=5, thick=0.002); p.board('wobbly', (0.20, 0.48, 0.222), 0.17, 0.243, roll=-7, thick=0.002)
@piece(110, 50)
def cabinet_b(p):		# painted by a school class
	p.box((1.25, 1.30, 0.45), (0, 0.72, 0), 'paint', (0.26, 0.38, 0.38), soft=0.015, solid=True); p.box((1.31, 0.05, 0.51), (0, 1.39, 0), 'paint', (0.20, 0.30, 0.30), soft=0.01); p.box((1.28, 0.10, 0.48), (0, 0.05, 0), 'concrete', (0.8, 0.8, 0.8), soft=0.01); p.print_('mural_garden', (-0.60, 0.12, 0.2265), (1.20, 0, 0), (0, 1.20, 0), (0.74, 0.72, 0.66)); p.box((0.012, 1.2, 0.006), (0, 0.72, 0.229), 'plain', BLACK, soft=0.0); p.box((0.03, 0.14, 0.03), (0.07, 0.76, 0.24), 'chrome', (0.7, 0.7, 0.7), soft=0.005); [p.box((0.34, 0.012, 0.006), (0.31, 1.18 + i * 0.03, 0.229), 'plain', BLACK, soft=0.0) for i in range(4)]
@piece(110, 50)
def cabinet_c(p):		# nobody knows what is in it, but it hums in tune
	p.box((0.80, 0.10, 0.44), (0, 0.05, 0), 'concrete', (0.8, 0.8, 0.8), solid=True); p.box((0.74, 1.42, 0.38), (0, 0.81, 0), 'paint', (0.38, 0.47, 0.40), soft=0.018, solid=True, k=0.7); p.box((0.82, 0.05, 0.46), (0, 1.55, 0), 'paint', (0.30, 0.38, 0.32), soft=0.012)
	for x in (-0.182, 0.182): p.box((0.345, 1.28, 0.012), (x, 0.82, 0.194), 'paint', (0.42, 0.52, 0.44), soft=0.005, k=0.7); [p.box((0.24, 0.012, 0.012), (x, 0.32 + i * 0.035, 0.203), 'plain', (0.10, 0.12, 0.11)) for i in range(5)]; [p.box((0.03, 0.09, 0.02), (x * 1.9, y, 0.2), 'iron', GREY, soft=0.003) for y in (0.35, 1.3)]
	p.box((0.02, 0.14, 0.03), (0.03, 0.85, 0.21), 'chrome', (0.6, 0.6, 0.6), soft=0.004); p.board('sign_trombone', (0.0, 1.20, 0.206), 0.44, 0.31, roll=-2, thick=0.006); p.board('goat_rent', (-0.2, 0.66, 0.204), 0.17, 0.243, roll=6, thick=0.002); p.thing('box_power', (0.78, 0.62, -0.04), k=1.0); p.tube([(0.78, 0.0, -0.1), (0.78, 0.66, -0.1)], 0.045, 'iron', GREY, 8)
@piece(100, 45)
def locker(p):		# parcels wait here, one has legs
	for i in range(5):
		for j in range(4): p.box((0.44, 0.44, 0.50), (-0.92 + i * 0.46, 0.34 + j * 0.46, 0), 'paint', (0.95, 0.72, 0.10) if (i + j) % 3 else (0.20, 0.36, 0.60), soft=0.012); p.box((0.03, 0.10, 0.015), (-0.76 + i * 0.46, 0.34 + j * 0.46, 0.255), 'chrome', (0.7, 0.7, 0.7), soft=0.003)
	p.box((2.40, 0.10, 0.54), (0, 0.06, 0), 'iron', GREY); p.box((2.44, 0.05, 0.62), (0, 1.98, 0.02), 'iron', GREY, soft=0.01); p.board('sign_ring', (0, 2.24, 0.06), 1.5, 0.44); [p.tube([(x, 1.98, 0), (x, 2.1, 0)], 0.02, 'iron', GREY, 6) for x in (-0.6, 0.6)]; p.wall((2.4, 2.0, 0.54), (0, 1.0, 0)); carton(p, (1.55, 0, 0.1), (0.42, 0.36, 0.36), 15, False); p.thing('boots', (1.55, 0.02, 0.42), 5, k=0.45)
@piece(110, 50)
def drink(p):		# a lion that only ever says "glug"
	p.box((0.62, 1.25, 0.40), (0, 0.62, -0.16), 'sandstone', (1, 1, 1), soft=0.03, solid=True); p.box((0.76, 0.12, 0.54), (0, 1.29, -0.16), 'sandstone', (0.95, 0.95, 0.95), soft=0.03); p.thing('lion_head', (0, 0.72, 0.10), 0, k=0.95); p.lathe([(0.12, 0), (0.15, 0.10), (0.10, 0.22), (0.12, 0.40), (0.34, 0.52), (0.36, 0.60), (0.31, 0.60), (0.24, 0.55), (0.0, 0.53)], (0, 0, 0.36), 'sandstone', (1, 1, 1), 20, k=1.0); p.lathe([(0.31, 0.57), (0.0, 0.57)], (0, 0, 0.36), 'water', (0.8, 1.0, 1.0), 16); p.drum((0, 0.3, 0.36), 0.34, 0.6); p.tube([(0, 0.86, 0.30), (0, 0.78, 0.36), (0, 0.58, 0.38)], 0.014, 'water', (0.9, 1, 1), 6); p.thing('duck', (0.12, 0.57, 0.42), 200, k=0.42)
@piece(110, 50)
def bollards(p):
	for x in (-1.5, 0, 1.5): p.lathe([(0.13, 0), (0.13, 0.08), (0.085, 0.13), (0.07, 0.70), (0.10, 0.74), (0.10, 0.80), (0.06, 0.84), (0.075, 0.90), (0.0, 0.98)], (x, 0, 0), 'iron', (0.45, 0.45, 0.46), 16, k=1.5); p.drum((x, 0.5, 0), 0.10, 1.0)
	for x in (-0.75, 0.75): p.tube([(x + (t - 0.5) * 1.36, 0.70 - 0.22 * 4 * t * (1 - t), 0) for t in np.linspace(0, 1, 9)], 0.018, 'iron', (0.4, 0.4, 0.4), 6)
@piece(120, 55)
def clock_post(p):		# it is always half past lunch
	c = (0.10, 0.12, 0.12); p.lathe([(0.26, 0), (0.26, 0.10), (0.18, 0.20), (0.17, 0.75), (0.21, 0.80), (0.12, 0.90), (0.07, 1.10), (0.055, 2.90), (0.10, 2.96), (0.06, 3.05), (0.10, 3.14)], (0, 0, 0), 'iron', (0.35, 0.37, 0.36), 18, k=1.0); p.drum((0, 1.6, 0), 0.16, 3.2)
	for s in (0, 180): old = p.M; p.M = old @ mat((0, 3.55, 0), s); p.lathe([(0.42, 0.0), (0.40, 0.14), (0.36, 0.17), (0.0, 0.17)], (0, 0, 0), 'iron', (0.35, 0.37, 0.36), 28, pitch=90); p.lathe([(0.35, 0.0), (0, 0.0)], (0, 0, 0.176), 'glow_white', (1.0, 0.96, 0.84), 28, pitch=90, gloss=GLOW + 0.35); [p.box((0.014 if h % 3 else 0.026, 0.055, 0.004), (0.30 * S(h * 30), 0.30 * C(h * 30), 0.180), 'plain', BLACK, roll=-h * 30, soft=0.0) for h in range(12)]; p.box((0.022, 0.18, 0.004), (0.07 * S(15), 0.07 * C(15), 0.184), 'plain', BLACK, roll=-15, soft=0.0); p.box((0.014, 0.28, 0.004), (0, -0.12, 0.187), 'plain', BLACK, soft=0.0); p.M = old
	p.lathe([(0.10, 0), (0.05, 0.08), (0.08, 0.14), (0.0, 0.26)], (0, 3.95, 0), 'gold', (1, 0.85, 0.5), 12)
@piece(100, 45)
def barber_pole(p):
	p.lathe([(0.10, 0), (0.10, 0.05), (0.03, 0.10)], (0, 0, 0), 'iron', GREY, 12); p.tube([(0, 0, 0), (0, 1.1, 0)], 0.03, 'chrome', (0.8, 0.8, 0.8), 8); g = Geo(); T = [(0.85, 0.10, 0.10), (0.95, 0.95, 0.95), (0.15, 0.25, 0.65), (0.95, 0.95, 0.95)]; H_ = 0.115; high = lambda b, i: min(max(1.15 + H_ * (b - 4 + 4 * i / 20), 1.15), 2.03)
	for i in range(20):		# four ribbons that climb once round in as many steps
		for b in range(12):
			q = [(0.10 * math.cos(math.pi * v / 10), high(b + u, v), 0.10 * math.sin(math.pi * v / 10)) for v, u in ((i + 1, 0), (i, 0), (i, 1), (i + 1, 1))]
			if q[2][1] - q[1][1] + q[3][1] - q[0][1] > 0.001: g.put(q, [(v[0] * 10, 0, v[2] * 10) for v in q], [(0, 0), (1, 0), (1, 1), (0, 1)], [[0, 1, 2], [0, 2, 3]], P['plain'], T[b % 4], 0.25)
	p.add(g); p.lathe([(0.12, 0), (0.12, 0.05), (0.09, 0.08), (0.10, 0.13), (0.0, 0.20)], (0, 2.03, 0), 'chrome', (0.9, 0.9, 0.9), 14); p.lathe([(0.10, 0), (0.12, 0.03), (0.12, 0.07)], (0, 1.08, 0), 'chrome', (0.9, 0.9, 0.9), 14); p.drum((0, 1.1, 0), 0.11, 2.2)


BLOOM = (0.60, 0.60, 0.60)
# ---- what dogs leave -----------------------------------------------------------------------------------------------------------------------------------
for _i, _n in enumerate(['flag_mine', 'flag_oops', 'flag_art', 'flag_two']):
	@piece(42, 0, 'plop_' + _n[5:])
	def _f(p, n=_n, i=_i):		# small, proud, and somebody has put a flag in it
		r = 0.075 + 0.012 * i
		for j in range(4): q = r * (1 - j * 0.23); p.ball((0.012 * (j % 2), r * 0.42 * j + r * 0.30, 0.010 * ((j + 1) % 2)), q, 'poop', (1, 1, 1), 12, 7, 0.52, yaw=j * 40)
		p.lathe([(r * 0.30, 0), (r * 0.16, r * 0.30), (0.0, r * 0.55)], (0.01, r * 1.60, 0.01), 'poop', (1, 1, 1), 8, roll=14); p.box((0.006, 0.24, 0.006), (-0.012, r * 1.3 + 0.10, 0), 'planks_rough', (0.9, 0.75, 0.5), roll=6); p.board(n, (0.078, r * 1.3 + 0.18, 0), 0.19, 0.045, roll=6, yaw=(i * 40) % 50 - 20, both=True, thick=0.003, back='plain', btint=(0.9, 0.9, 0.9))


# ---- plants in the street -----------------------------------------------------------------------------------------------------------------------------
def pot_(p, what, r, h, page, tint, at=(0, 0, 0)): p.lathe([(r * 0.72, 0), (r * 0.80, 0.02), (r, h * 0.9), (r * 1.08, h * 0.92), (r * 1.08, h), (r * 0.94, h), (r * 0.90, h * 0.90), (0, h * 0.90)], at, page, tint, 20, k=1.0); p.drum((at[0], at[1] + h / 2, at[2]), r, h)
@piece(100, 45)
def tub_palm(p): p.thing('wine_barrel', (0, -0.36, 0), k=1.0); p.lathe([(0.33, 0.44), (0, 0.44)], (0, 0, 0), 'earth', (0.8, 0.7, 0.6), 16); p.thing('pachira', (0, 0.42, 0), 40, k=0.98); p.drum((0, 0.3, 0), 0.36, 0.6); [p.thing('periwinkle_b', (0.2 * C(a), 0.38, 0.2 * S(a)), a, k=0.6) for a in (20, 140, 260)]
@piece(95, 40)
def tub_bush(p): pot_(p, '', 0.40, 0.55, 'plaster_worn', (0.86, 0.42, 0.26)); p.thing('plant_bush', (0, 0.42, 0), 70, k=1.05); [p.thing('gazania_a', (0.26 * C(a), 0.44, 0.26 * S(a)), a, k=0.8, plain=1) for a in range(0, 360, 72)]
@piece(95, 40)
def tub_flowers(p): pot_(p, '', 0.46, 0.42, 'concrete', (0.98, 0.90, 0.80)); p.thing('bloom_ball', (0, 0.30, 0), 30, k=1.6, tint=BLOOM, plain=1); [p.thing('bloom_row', (0.20 * S(a), -0.26, 0.20 * C(a)), a, k=0.84, tint=BLOOM, plain=1) for a in (10, 130, 250)]
@piece(95, 40)
def trough(p):
	for i in range(3): p.box((1.62, 0.150, 0.46), (0, 0.105 + i * 0.155, 0), 'slats', (0.42, 0.66, 0.60), soft=0.012, k=0.7)
	for x in (-0.79, 0.79): [p.box((0.06, 0.52, 0.06), (x, 0.26, z), 'slats', (0.36, 0.58, 0.53), soft=0.008) for z in (-0.21, 0.21)]
	p.box((1.5, 0.02, 0.38), (0, 0.46, 0), 'earth', (0.8, 0.7, 0.6)); p.wall((1.62, 0.5, 0.46), (0, 0.25, 0)); [p.thing('bloom_row', (x, -0.17, z), a, k=0.90, tint=BLOOM, plain=1) for x, z, a in ((-0.38, 0.06, 0), (0.38, 0.06, 0))]; p.thing('bloom_ball', (0.0, 0.36, -0.05), 40, k=1.0, tint=BLOOM, plain=1)
@piece(95, 40)
def trough_herbs(p): p.thing('planter_b', (0, 0, 0), k=1.25, solid=True); p.box((1.3, 0.02, 0.40), (0, 0.50, 0), 'earth', (0.8, 0.7, 0.6)); p.plain = 1; [p.thing(['heather_a', 'nettle', 'shrub_c', 'empodium_a', 'heather_b', 'weed_a'][i % 6], (-0.58 + i * 0.097, 0.49, (i % 3 - 1) * 0.12), i * 71, k=[1.7, 1.2, 0.34, 1.6, 1.6, 1.4][i % 6]) for i in range(13)]; p.board('goat_rent', (0.45, 0.72, 0.22), 0.12, 0.17, thick=0.004); p.box((0.012, 0.3, 0.012), (0.45, 0.58, 0.21), 'planks_rough', (0.8, 0.6, 0.4))
@piece(60, 0)
def window_box(p):		# hangs under a window: its back is the wall
	p.box((1.05, 0.20, 0.22), (0, 0.10, 0.12), 'slats', (0.86, 0.40, 0.30), soft=0.01, k=0.8); p.box((0.98, 0.02, 0.16), (0, 0.20, 0.12), 'earth', (0.8, 0.7, 0.6)); p.thing('bloom_row', (0, -0.60, 0.17), 0, k=1.12, tint=BLOOM, plain=1); [p.box((0.03, 0.03, 0.22), (x, -0.02, 0.12), 'iron', GREY) for x in (-0.35, 0.35)]
@piece(60, 0)
def basket_hang(p):		# from a bracket on a wall or a lamp
	p.tube([(0, 0.05, 0), (0, 0.06, 0.42), (0, 0.0, 0.46)], 0.014, 'iron', DARK, 6); p.tube([(0, -0.22, 0.012), (0, 0.04, 0.28)], 0.009, 'iron', DARK, 5); p.box((0.05, 0.34, 0.014), (0, -0.09, 0.007), 'iron', DARK, soft=0.003); [p.tube([(0, 0.0, 0.42), (0.20 * C(a), -0.42, 0.42 + 0.20 * S(a))], 0.004, 'iron', DARK, 4) for a in (0, 120, 240)]
	p.lathe([(0.03, -0.17), (0.13, -0.14), (0.20, -0.04), (0.215, 0.0)], (0, -0.42, 0.42), 'straw', (0.62, 0.48, 0.34), 14, k=1.6); p.lathe([(0.215, 0.0), (0.0, 0.01)], (0, -0.44, 0.42), 'earth', (0.7, 0.6, 0.5), 14); p.thing('bloom_drop', (0, -1.40, 0.42), 20, k=0.86, tint=BLOOM, plain=1); p.thing('bloom_bowl', (0, -0.52, 0.42), 60, k=0.98, tint=BLOOM, plain=1)


# ---- somebody is digging ------------------------------------------------------------------------------------------------------------------------------
def cone(p, x, z, yaw=0, pitch=0, y=0.0): p.box((0.36, 0.03, 0.36), (x, y + 0.015, z), 'plain', (0.10, 0.10, 0.11), yaw, pitch); p.lathe([(0.135, 0.02), (0.108, 0.20), (0.075, 0.36), (0.034, 0.58), (0.0, 0.59)], (x, y, z), 'plain', (0.92, 0.28, 0.05), 14, pitch=pitch); p.lathe([(0.112, 0.20), (0.079, 0.36)], (x, y, z), 'plain', (0.95, 0.95, 0.92), 14, pitch=pitch)
@piece(80, 40)
def cones(p): cone(p, -0.9, 0, 10); cone(p, 0.0, 0.1, 40); cone(p, 0.95, -0.05, 22); [p.drum((x, 0.25, 0), 0.14, 0.5) for x in (-0.9, 0, 0.95)]
@piece(110, 50)
def dig(p):		# the hole is fine
	d = p.dice; p.lathe([(1.38, 0.004), (1.25, 0.03), (0.95, 0.10), (0.70, 0.05), (0.62, 0.012), (0.0, 0.012)], (0, 0, 0), 'earth', (0.75, 0.62, 0.50), 24, k=0.8); p.lathe([(0.60, 0.0), (0.0, 0.0)], (0, 0.018, 0), 'plain', (0.02, 0.018, 0.016), 20)
	for a, b in ((0, 1.62), (90, 1.62), (180, 1.62), (270, 1.62)):
		old = p.M; p.M = old @ mat((0, 0, 0), a); p.thing('barrier', (0, 0, b), 0, k=1.15); p.wall((1.8, 1.25, 0.3), (0, 0.62, b)); p.M = old
	p.board('sign_hole', (0, 1.08, 1.90), 0.80, 0.56); p.thing('broom', (-0.42, 0.0, 0.35), 20, -14, 6); p.thing('ladder_long', (0.18, -0.55, 0.25), 200, 0, 12, 1.0); p.thing('bucket', (0.85, 0.09, -0.65), 60); p.thing('duck', (-0.1, 0.02, -0.12), 30, k=1.4); cone(p, -0.1, -0.13, 0, 0, 0.42)
	for x, z in ((-1.9, 1.9), (1.95, 1.8), (1.8, -1.95)): cone(p, x, z, x * 30)
	p.ball((2.6, 0.02, -0.4), 0.72, 'crumpled', (0.72, 0.52, 0.28), 16, 8, 0.62, k=2.0); p.wall((1.2, 0.4, 1.2), (2.6, 0.2, -0.4)); p.box((0.75, 0.05, 0.5), (-2.4, 0.03, 0.4), 'plate', (0.8, 0.8, 0.8), 20); p.string((-1.62, 1.18, 1.62), (1.62, 1.18, 1.62), 0.10, 10, bulbs=4, colours=((1.0, 0.45, 0.12),), size_=0.05)
@piece(100, 45)
def paving(p):		# they went to lunch in spring
	for i in range(4):
		for j in range(6 - i): p.box((0.42, 0.06, 0.42), (-0.9 + (i % 2) * 0.45, 0.03 + j * 0.062, (i // 2) * 0.46), 'granite', (0.9 + 0.05 * (j % 2),) * 3, (i * j * 17) % 5 - 2, soft=0.006)
	p.wall((0.95, 0.36, 0.95), (-0.68, 0.18, 0.23)); p.ball((0.85, 0.0, 0.2), 0.62, 'crumpled', (0.72, 0.52, 0.28), 16, 8, 0.55, k=2.0); p.wall((0.9, 0.3, 0.9), (0.85, 0.15, 0.2)); p.thing('bucket', (0.20, 0, 0.75), 30); p.thing('broom', (1.05, 0.12, 0.25), 0, 64, 30); p.thing('boots', (0.18, 0, -0.35), 200, k=0.9); p.board('sign_moon', (-0.68, 0.58, 0.40), 0.50, 0.35, pitch=-20); cone(p, 1.65, 0.5, 20)


# ---- papers, letters, water -----------------------------------------------------------------------------------------------------------------------------
RED_, TEAL_, MUSTARD_, LEAF_, PLUM_, STEEL_ = (0.42, 0.055, 0.035), (0.035, 0.18, 0.20), (0.34, 0.185, 0.03), (0.045, 0.165, 0.065), (0.17, 0.08, 0.25), (0.07, 0.145, 0.31)		# all about as bright as one another: a camera runs along a row of them at arm's length
def paper_box(p, x, z, yaw, tint, front, card, lean=0.0, pile=0, stickers=()):
	"""A box that sells the paper: a coin, a tug, and the door bangs on somebody's fingers."""
	old = p.M; p.M = old @ mat((x, 0, z), yaw, 0, lean); t = np.array(tint); d = p.dice
	for a in (-0.17, 0.17): p.box((0.05, 0.26, 0.34), (a, 0.13, 0), 'iron', (0.42, 0.42, 0.43), soft=0.006); p.box((0.075, 0.018, 0.40), (a, 0.009, 0), 'iron', (0.36, 0.36, 0.37), soft=0.004)
	p.box((0.47, 0.72, 0.40), (0, 0.60, 0), 'paint', t, soft=0.018, k=0.8, solid=True); p.box((0.474, 0.050, 0.404), (0, 0.268, 0), 'rust', (0.9, 0.8, 0.7), soft=0.004, k=1.4); p.box((0.485, 0.045, 0.425), (0, 0.975, 0.004), 'paint', t * 0.82, pitch=5, soft=0.014, k=0.8)
	p.box((0.385, 0.455, 0.010), (0, 0.720, 0.200), 'plain', (0.030, 0.032, 0.036), soft=0.0, gloss=0.10); p.box((0.315, 0.385, 0.008), (0.004, 0.712, 0.206), 'newspaper', (0.70, 0.69, 0.64), soft=0.0, roll=1.2, gloss=0.22, k=1.0); p.board(front, (0.004, 0.665, 0.2125), 0.135, 0.193, roll=1.2, thick=0.002); p.box((0.27, 0.050, 0.003), (0.006, 0.862, 0.2115), 'plain', (0.05, 0.05, 0.055), soft=0.0, roll=1.2, gloss=0.3)
	for y in (0.487, 0.953): p.box((0.425, 0.026, 0.026), (0, y, 0.208), 'chrome', (0.62, 0.63, 0.65), soft=0.004)
	for a in (-0.200, 0.200): p.box((0.026, 0.490, 0.026), (a, 0.72, 0.208), 'chrome', (0.62, 0.63, 0.65), soft=0.004)
	p.tube([(-0.11, 0.935, 0.212), (-0.11, 0.930, 0.258), (0.11, 0.930, 0.258), (0.11, 0.935, 0.212)], 0.010, 'chrome', (0.75, 0.76, 0.78), 7); p.board(card, (0, 0.380, 0.2045), 0.255, 0.178, thick=0.004)
	p.box((0.19, 0.20, 0.17), (0.115, 1.085, -0.075), 'paint', t * 0.72, soft=0.014, k=0.8); p.box((0.115, 0.090, 0.006), (0.115, 1.095, 0.012), 'chrome', (0.62, 0.63, 0.65), soft=0.002); p.box((0.006, 0.030, 0.004), (0.095, 1.108, 0.016), 'plain', BLACK, soft=0.0); p.lathe([(0.012, 0), (0.012, 0.008), (0, 0.010)], (0.140, 1.078, 0.014), 'brass', (0.8, 0.75, 0.6), 8, pitch=90)
	for i in range(pile): p.box((0.29, 0.030, 0.215), (-0.105 + 0.006 * (i % 3), 1.012 + 0.031 * i, 0.02), 'newspaper', (0.72, 0.71, 0.66), yaw=(i * 7) % 11 - 5, soft=0.006, k=1.0)
	for i, n in enumerate(stickers): p.board(n, (0.2365, 0.48 + 0.25 * i, -0.06 + 0.10 * (i % 2)), 0.105, 0.150, yaw=90, roll=9 - 17 * i, thick=0.0015)
	p.M = old
@piece(100, 45)
def papers_a(p):		# good news, bad news, no news
	paper_box(p, -0.53, 0.00, 2.0, RED_, 'heist', 'sign_moon', 0.0, 3, ('lost_sock',)); paper_box(p, 0.00, -0.02, -1.5, TEAL_, 'vote_goat', 'sign_pigeon', 0.0, 0); paper_box(p, 0.54, 0.02, 3.5, MUSTARD_, 'dino_night', 'sign_hamster', -1.6, 0, ('goat_rent', 'pigeon_yoga'))
	p.tube([(-0.76, 0.30, -0.17), (-0.52, 0.17, -0.215), (-0.25, 0.27, -0.20), (0.02, 0.16, -0.225), (0.30, 0.27, -0.20), (0.55, 0.18, -0.21), (0.78, 0.30, -0.16)], 0.011, 'iron', (0.6, 0.6, 0.62), 6); p.lathe([(0.028, 0), (0.030, 0.008), (0.041, 0.105), (0.044, 0.108), (0.038, 0.108), (0.027, 0.014), (0, 0.012)], (0.40, 0.995, 0.07), 'plain', (0.72, 0.70, 0.62), 12, gloss=0.4); p.lathe([(0.0345, 0.036), (0.0390, 0.080)], (0.40, 0.995, 0.07), 'cardboard', (1, 1, 1), 12)
@piece(100, 45)
def papers_b(p):		# one of them only has crosswords
	paper_box(p, -0.27, 0.0, -2.5, LEAF_, 'worm_race', 'sign_crumbs', 1.2, 0, ('bees',)); paper_box(p, 0.28, 0.01, 1.5, PLUM_, 'moon_sale', 'sign_order', 0.0, 5, ('found_sock',))
	for i in range(6): p.box((0.31, 0.040, 0.24), (0.86, 0.021 + 0.041 * i, 0.02), 'newspaper', (0.72, 0.71, 0.66), yaw=(i * 13) % 9 - 4 + 88, soft=0.008, k=1.0)
	p.tube([(0.86, 0.0, -0.165), (0.86, 0.262, -0.150), (0.86, 0.262, 0.190), (0.86, 0.0, 0.205)], 0.005, 'rope', (0.9, 0.8, 0.6), 5); p.wall((0.26, 0.25, 0.33), (0.86, 0.125, 0.02))
@piece(100, 45)
def papers_c(p):		# a comic, a gazette, and somebody's lunch
	paper_box(p, -0.28, 0.0, 1.0, STEEL_, 'robot_disco', 'sign_head', 0.0, 0, ('knit',)); paper_box(p, 0.27, 0.03, -4.0, RED_, 'big_cheese', 'sign_squirrel', 0.0, 2); p.thing('bun', (-0.34, 1.0, 0.05), 40, k=1.1); p.thing('apple', (-0.18, 1.0, 0.09), 10)


def pillar(p, tint):
	"""Letters go in at the top. What comes out at the bottom is not discussed."""
	t = np.array(tint); p.lathe([(0.275, 0), (0.275, 0.16), (0.262, 0.185), (0.262, 0.20)], (0, 0, 0), 'paint', (0.040, 0.040, 0.044), 26, k=0.8); p.lathe([(0.238, 0.19), (0.238, 1.20), (0.252, 1.215), (0.252, 1.25), (0.238, 1.265), (0.238, 1.36)], (0, 0, 0), 'paint', t, 28, k=0.8); p.lathe([(0.238, 1.35), (0.300, 1.375), (0.305, 1.43), (0.262, 1.470), (0.150, 1.535), (0.0, 1.560)], (0, 0, 0), 'paint', t * 0.92, 28, k=0.8); p.drum((0, 0.72, 0), 0.27, 1.44)
	p.box((0.33, 0.060, 0.060), (0, 1.166, 0.222), 'paint', t * 0.85, soft=0.012, k=0.8, pitch=12); p.box((0.275, 0.038, 0.030), (0, 1.112, 0.232), 'plain', (0.012, 0.012, 0.014), soft=0.0, gloss=0.5); p.box((0.31, 0.018, 0.034), (0, 1.086, 0.226), 'brass', (0.75, 0.66, 0.46), soft=0.004)
	p.box((0.300, 0.018, 0.022), (0, 0.955, 0.228), 'paint', t * 0.70, soft=0.004); p.box((0.300, 0.018, 0.022), (0, 0.330, 0.228), 'paint', t * 0.70, soft=0.004); [p.box((0.018, 0.64, 0.022), (a, 0.643, 0.196), 'paint', t * 0.70, soft=0.004) for a in (-0.150, 0.150)]; p.lathe([(0.020, 0), (0.020, 0.010), (0.0, 0.014)], (0.105, 0.63, 0.222), 'brass', (0.75, 0.66, 0.46), 10, pitch=90); p.box((0.008, 0.040, 0.006), (0.105, 0.63, 0.238), 'plain', BLACK, soft=0.0)
	p.lathe([(0.243, 0.198), (0.243, 0.30)], (0, 0, 0), 'rust', (0.95, 0.75, 0.62), 28, k=1.5)
@piece(105, 45)
def post_a(p):		# full again, and one of them answers back
	pillar(p, RED_); p.box((0.200, 0.215, 0.006), (0, 0.800, 0.238), 'plain', (0.80, 0.79, 0.74), soft=0.0); p.board('my_way', (0, 0.800, 0.243), 0.135, 0.193, thick=0.002)
	for x, a, b, t in ((-0.075, 14, 38, (0.80, 0.76, 0.66)), (0.010, -9, 30, (0.62, 0.72, 0.78)), (0.085, 6, 46, (0.80, 0.62, 0.62))): p.box((0.125, 0.005, 0.165), (x, 1.112, 0.300), 'plain', t, a, -b * 0.4, soft=0.0); p.box((0.022, 0.0065, 0.026), (x + 0.036, 1.116, 0.352), 'plain', (0.45, 0.10, 0.08), a, -b * 0.4, soft=0.0)
	p.box((0.17, 0.004, 0.12), (0.24, 0.006, 0.42), 'plain', (0.80, 0.78, 0.70), 33, soft=0.0); p.box((0.024, 0.005, 0.028), (0.29, 0.008, 0.385), 'plain', (0.08, 0.20, 0.42), 33, soft=0.0)
@piece(105, 45)
def post_b(p):		# somebody has knitted it a hat, with a duck
	pillar(p, RED_); p.board('knit', (0, 0.785, 0.246), 0.175, 0.250, roll=-3, thick=0.003); p.lathe([(0.322, 1.300), (0.334, 1.330), (0.326, 1.455), (0.276, 1.520), (0.160, 1.578), (0.0, 1.600)], (0, 0, 0), 'knit', (0.42, 0.62, 0.80), 26, k=2.2); p.lathe([(0.328, 1.285), (0.350, 1.305), (0.346, 1.345), (0.328, 1.360)], (0, 0, 0), 'knit', (0.90, 0.72, 0.30), 26, k=2.2)
	for i in range(9): a = i * 40; p.ball((0.340 * S(a), 1.300, 0.340 * C(a)), 0.030, 'knit', [(0.80, 0.30, 0.34), (0.86, 0.82, 0.70), (0.34, 0.62, 0.36)][i % 3], 8, 6, k=3.0)
	p.thing('duck', (0.0, 1.592, 0.02), 24, k=0.92); [p.ball((r * S(a), y, r * C(a)), 0.026, 'knit', t, 8, 6, k=3.0) for a0 in (20, 95, 165, 240, 310) for r, y in ((0.225, 1.545),) for a, t in ((a0, (0.88, 0.74, 0.30)), (a0 + 9, (0.84, 0.50, 0.58)), (a0 - 9, (0.84, 0.50, 0.58)))]
@piece(95, 40)
def hydrant_a(p): p.thing('hydrant', (0, 0, 0), 0, solid=True); p.lathe([(0.21, 0), (0.20, 0.014), (0, 0.016)], (0, 0, 0), 'concrete', (0.58, 0.58, 0.58), 18)
@piece(95, 40)
def hydrant_b(p):		# it drips, and somebody is grateful
	p.thing('hydrant_old', (0, 0, 0), 20, solid=True); p.lathe([(0.21, 0), (0.20, 0.014), (0, 0.016)], (0, 0, 0), 'concrete', (0.55, 0.55, 0.55), 18); a = np.linspace(0, 2 * math.pi, 23)[:-1]; g = [[(0.34 + r * (0.30 + 0.05 * math.sin(3 * q + 1) + 0.03 * math.sin(5 * q)) * math.cos(q) * 1.25, 0.006, 0.22 + r * (0.30 + 0.05 * math.sin(3 * q + 1)) * math.sin(q)) for q in (*a, a[0])] for r in (0.02, 1.0)]
	p.add(kit.sheet(np.array(g), P['plain'], (0.030, 0.034, 0.038), 0.05, both=True)); p.thing('duck', (0.36, 0.0, 0.26), 130, k=0.62)


if __name__ == '__main__': make()
