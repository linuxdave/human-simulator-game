"""What is behind the goods in a shop window: the walls of eighteen kinds of shops, each 8 m long and 3.3 m high, their counters and what stands about in them. They are only ever photographed (shoot_rooms.gd):
the pictures are what shaders/city_shops.gdshaderinc shows behind the glass, each at its own depth. A wall goes round: its left end joins its right one. Front to +z; the wall is at z = 0."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_window import *
from pieces_window import _sheep
from pieces_yard import shirt, trousers, linen
from pieces_shore import netheap
ALL.clear()
KINDS = ['books', 'jars', 'boxes', 'kitchen', 'green', 'clothes', 'gallery', 'laundry', 'fine', 'workshop', 'music', 'bakery', 'curios', 'fish', 'barber', 'wool', 'toys', 'pets']
L, H = 8.0, 3.32
OAK_, WAL, PALE_, STEEL_ = lin(0.80, 0.62, 0.42), lin(0.42, 0.27, 0.17), lin(0.90, 0.86, 0.78), (0.70, 0.73, 0.76)


def room(name): return piece(60, 0, 'room_' + name, rays=20)
def wall(p, page='plaster_worn', tint=PALE_, low=None, ltint=None, lh=1.0, rail=OAK_, k=0.5, skirt=None, crown_=True):
	"""The wall itself: above and below a rail, with a skirting board and a moulding under the ceiling."""
	p.box((L + 0.4, H + 0.4, 0.10), (0, H / 2, -0.05), page, tint, soft=0.0, k=k)
	if low: p.box((L + 0.4, lh, 0.03), (0, lh / 2, 0.012), low, ltint, soft=0.0, k=0.5 if low == 'tiles_wall' else 0.7); p.box((L + 0.4, 0.06, 0.06), (0, lh, 0.03), 'slats', rail, soft=0.008)
	p.box((L + 0.4, 0.15, 0.04), (0, 0.075, 0.03), 'slats', skirt or rail, soft=0.006)
	if crown_: p.box((L + 0.4, 0.10, 0.08), (0, H - 0.06, 0.04), 'slats', skirt or rail, soft=0.02)
def case(p, x, w, ys, d=0.30, page='slats', tint=OAK_, back=None, y1=None, z=0.0, side=0.035, foot=True, top=True):
	"""Shelves between two uprights; ys: the heights of the boards. Gives back the boards' tops."""
	y1 = y1 if y1 else ys[-1] + 0.36
	for s in (-1, 1): p.box((side, y1, d), (x + s * (w - side) / 2, y1 / 2, z + d / 2), page, tint, soft=0.004, turn=True)
	if back is not None: p.box((w - side, y1, 0.012), (x, y1 / 2, z + 0.012), page, back, soft=0.0, turn=True)
	for y in ys: p.box((w - side * 2 + 0.004, 0.028, d), (x, y - 0.014, z + d / 2), page, tint, soft=0.003)
	if top: p.box((w + 0.05, 0.05, d + 0.03), (x, y1, z + d / 2), page, tint, soft=0.01)
	if foot: p.box((w - side * 2, 0.10, 0.03), (x, 0.05, z + d - 0.03), page, np.array(tint) * 0.8, soft=0.0)
def books_(p, x, w, y, z, h=0.25, d=0.17):
	"""A row of books, some of them leaning, with a gap now and then."""
	D = p.dice; a = x - w / 2 + 0.03; b = x + w / 2 - 0.03
	while a < b - 0.08:
		n = min(D.uniform(0.22, 0.62), b - a); hh = h * D.uniform(0.82, 1.0); row_books(p, a + n / 2, y, z, n, hh, d, float(D.uniform(0, 0.75))); a += n + 0.003
		if D.random() < 0.28 and a < b - 0.16: t = D.uniform(0.030, 0.045); p.box((t, h * 0.92, d), (a + 0.075, y + h * 0.45, z), 'canvas', GAY[int(D.integers(8))], roll=-19, soft=0.003); a += 0.15
		elif D.random() < 0.20: a += D.uniform(0.06, 0.16)
def paints(p, x, y, z, k=1.0):
	for i, (a, b, c) in enumerate(((-0.13, 0, RED), (0.02, 0.03, SUN), (0.17, -0.02, TEAL), (-0.05, 0, CREAM), (0.10, 0, BLUE))): u, v, h = x + a * k, y + (0.165 * k if i > 2 else 0), 0.16 * k; p.lathe([(0.066 * k, 0), (0.066 * k, h), (0.070 * k, h + 0.004), (0.058 * k, h + 0.006), (0, h + 0.004)], (u, v, z + b), 'iron', (0.75, 0.76, 0.78), 16); p.lathe([(0.0675 * k, 0.03 * k), (0.0675 * k, h - 0.03 * k)], (u, v, z + b), 'plain', c, 16, gloss=0.3)
def rail_lamp(p, x, y=2.72, c=lin(0.20, 0.22, 0.24)): p.tube([(x, y, 0.02), (x, y + 0.08, 0.16), (x, y + 0.04, 0.34)], 0.010, 'brass', (1, 1, 1), 7); p.lathe([(0.075, 0), (0.028, 0.085), (0, 0.09)], (x, y - 0.045, 0.34), 'paint', c, 16, gloss=0.4); p.light((x, y - 0.035, 0.34), 0.030)
def sign_(p, name, x, y, w, h=None, z=0.05, frame='slats', c=WAL): p.board(name, (x, y, z), w, h or w * 0.6, frame=(frame, c), k=0.03)
def blackboards(p, xs, y=2.35, w=0.95):
	for i, x in enumerate(xs): p.board(('chalk_soup', 'chalk_cocoa', 'chalk_fish', 'chalk_loud', 'chalk_dogs')[i % 5], (x, y, 0.05), w * 0.62, w * 0.88, frame=('slats', OAK_), k=0.03)
def tiles(p, x, y, w, h, page='tiles_wall', tint=(1, 1, 1), k=1.0): p.box((w, h, 0.02), (x, y + h / 2, 0.012), page, tint, soft=0.0, k=k)
def cups(p, x0, x1, y, z, n, c=(CREAM, TEAL, PINK, SUN)): [p.lathe([(0.028, 0), (0.042, 0.012), (0.046, 0.075), (0.041, 0.075), (0.036, 0.014), (0, 0.012)], (lerp(x0, x1, (i + 0.5) / n), y, z), 'plain', c[i % len(c)], 12, gloss=0.15) for i in range(n)]
def lerp(a, b, t): return a + (b - a) * t
def plates(p, x, y, z, n=8, r=0.12, c=CREAM): [p.lathe([(r * 0.5, 0), (r, 0.012), (r, 0.018), (r * 0.5, 0.008), (0, 0.008)], (x, y + 0.014 * i, z), 'plain', c, 18, gloss=0.15) for i in range(n)]
def pan(p, x, y, z, r=0.13, c=(0.55, 0.30, 0.16)): p.lathe([(r, 0), (r, 0.03), (0, 0.032)], (x, y, z), 'plain', c, 22, pitch=90, gloss=0.25); ring(p, (x, y, z + 0.03), r * 0.97, 0.008, 'plain', c, 5, 22); p.box((0.028, 0.24, 0.012), (x, y + r + 0.10, z + 0.02), 'iron', (0.25, 0.25, 0.27), soft=0.004)


# ---- the walls -------------------------------------------------------------------------------------------------------------------------------------
@room('wall_books')
def _f(p):
	wall(p, tint=lin(0.52, 0.60, 0.52)); D = p.dice
	for i in range(8):
		x = -3.5 + i; low = i in (3,); ys = [0.12, 0.47, 0.80, 1.13, 1.46, 1.79, 2.12, 2.43]; case(p, x, 0.99, ys, 0.28, tint=WAL, back=np.array(WAL) * 0.45, y1=2.78)
		for j, y in enumerate(ys):
			if (i, j) == (3, 4): cat(p, (x - 0.1, y, 0.15), 10, 0.95, 1); p.thing('candle_b', (x + 0.3, y, 0.14), 0, k=0.8); continue
			if (i, j) == (5, 3): globe(p, (x, y, 0.15), 0.10); books_(p, x - 0.34, 0.26, y, 0.13, 0.25); continue
			if (i, j) == (1, 5): p.thing('clock_mantel', (x - 0.2, y, 0.14), 0, k=0.72); books_(p, x + 0.22, 0.46, y, 0.13, 0.25); continue
			if D.random() < 0.16: p.box((0.21, 0.04, 0.17), (x - 0.25, y + 0.02, 0.15), 'canvas', GAY[(i + j) % 8], soft=0.003); p.box((0.19, 0.035, 0.16), (x - 0.24, y + 0.058, 0.15), 'canvas', GAY[(i * 3 + j) % 8], yaw=7, soft=0.003); books_(p, x + 0.14, 0.62, y, 0.13, 0.25)
			else: books_(p, x, 0.93, y, 0.13, 0.27)
	for x in (-3, -1, 1, 3): rail_lamp(p, x, 2.92, lin(0.16, 0.30, 0.24))
	for s in (-1, 1): p.tube([(1.55 + s * 0.20, 0.02, 0.80), (1.55 + s * 0.17, 2.80, 0.30)], 0.020, 'slats', OAK_, 8)
	[p.tube([(1.36, 0.32 + 0.31 * i, 0.745 - 0.056 * i), (1.74, 0.32 + 0.31 * i, 0.745 - 0.056 * i)], 0.014, 'slats', OAK_, 6) for i in range(8)]
@room('wall_jars')
def _f(p):
	wall(p, tint=lin(0.72, 0.58, 0.42)); D = p.dice; KL = ('candy', 'sprinkles', 'straw', 'moss', 'confetti', 'bark', 'petals', 'gravel')
	for i in range(8):
		x = -3.5 + i; ys = [1.02, 1.36, 1.70, 2.04, 2.36]; case(p, x, 0.99, ys, 0.24, tint=WAL, back=np.array(WAL) * 0.4, y1=2.72, foot=False); p.box((0.97, 0.98, 0.38), (x, 0.49, 0.19), 'slats', WAL, soft=0.006, turn=False)
		for a in range(4):
			for b in range(4): u, v = x - 0.352 + 0.235 * a, 0.17 + 0.215 * b; p.box((0.205, 0.185, 0.02), (u, v, 0.388), 'slats', np.array(WAL) * 1.5, soft=0.005); p.ball((u, v - 0.02, 0.408), 0.013, 'brass', (1, 1, 1), 8, 6); p.box((0.085, 0.04, 0.003), (u, v + 0.045, 0.400), 'plain', (0.90, 0.86, 0.74), soft=0.0)
		for j, y in enumerate(ys):
			q = (i * 2 + j) % 5
			if q == 4: [bottle(p, x - 0.39 + 0.098 * a, y, 0.12, 0.034, 0.27, (lin(0.20, 0.45, 0.30), lin(0.45, 0.22, 0.10), lin(0.20, 0.35, 0.55), lin(0.55, 0.16, 0.20))[(a + i) % 4]) for a in range(9)]
			elif q == 3: [p.box((0.105, 0.16 + 0.03 * (a % 2), 0.10), (x - 0.38 + 0.127 * a, y + 0.08 + 0.015 * (a % 2), 0.12), 'plain', (lin(0.85, 0.30, 0.22), lin(0.16, 0.42, 0.40), lin(0.95, 0.75, 0.28), CREAM)[(a + i + j) % 4], soft=0.006, gloss=0.35) for a in range(7)]
			else: [jar(p, x - 0.37 + 0.148 * a, y, 0.12, 0.060, 0.25, KL[(a + i * 3 + j) % 8], ((1, 1, 1), (1.0, 0.75, 0.55), (0.8, 1.0, 0.7), (1.0, 0.8, 0.9))[(a + j) % 4], ('brass', 'chrome')[j % 2], (1, 1, 1)) for a in range(6)]
	for x in (-3, -1, 1, 3): rail_lamp(p, x, 2.90, lin(0.55, 0.14, 0.10))
@room('wall_boxes')
def _f(p):
	wall(p, tint=lin(0.80, 0.77, 0.70)); D = p.dice
	for i in range(5):
		x = -3.2 + 1.6 * i; ys = [0.16, 0.64, 1.12, 1.60, 2.08]; case(p, x, 1.58, ys, 0.42, 'paint', lin(0.42, 0.46, 0.50), None, 2.56, top=False, foot=False)
		for j, y in enumerate(ys):
			a = x - 0.74
			while a < x + 0.72:
				w = min(D.uniform(0.22, 0.46), x + 0.74 - a)
				if w < 0.12: break
				if (i + j) % 3 == 0:		# shoe boxes, in piles
					c = (lin(0.88, 0.40, 0.25), CREAM, lin(0.25, 0.45, 0.60), lin(0.90, 0.72, 0.30), lin(0.45, 0.62, 0.50))[int(D.integers(5))]; m = 3
					for q in range(m): p.box((min(w, 0.33), 0.115, 0.30), (a + w / 2, y + 0.0575 + 0.120 * q, 0.22), 'plain', c, yaw=D.uniform(-2, 2), soft=0.003, gloss=0.8); p.box((min(w, 0.33) + 0.008, 0.032, 0.306), (a + w / 2, y + 0.100 + 0.120 * q, 0.22), 'plain', np.array(c) * 0.8, soft=0.003, gloss=0.8); p.box((0.09, 0.045, 0.003), (a + w / 2, y + 0.045 + 0.12 * q, 0.374), 'plain', (0.92, 0.90, 0.84), soft=0.0)
				else: h = D.uniform(0.18, 0.40); p.box((w - 0.015, h, 0.34), (a + w / 2, y + h / 2, 0.22), 'cardboard', (1, 1, 1) if D.random() < 0.7 else (0.9, 1.0, 0.9), yaw=D.uniform(-3, 3), soft=0.004, k=1.0); p.box((0.05, h + 0.002, 0.345), (a + w / 2, y + h / 2, 0.22), 'plain', (0.62, 0.48, 0.30), soft=0.0, gloss=0.4); p.box((0.12, 0.08, 0.003), (a + w * 0.68, y + h * 0.55, 0.396), 'plain', (0.92, 0.90, 0.84), soft=0.0)
				a += w
	p.thing('ladder_b', (0.10, 0, 0.62), 8, k=0.95); sign_(p, 'say_gift', -2.4, 2.90, 0.90, 0.42); sign_(p, 'say_last', 1.6, 2.90, 0.90, 0.42)
@room('wall_kitchen')
def _f(p):
	wall(p, 'tiles_wall', (0.98, 0.97, 0.94), k=0.5, rail=STEEL_, crown_=False); D = p.dice; p.box((L + 0.4, 0.10, 0.03), (0, 1.50, 0.02), 'tiles_wall', lin(0.18, 0.46, 0.42), soft=0.0, k=1.0)
	for x0, w in ((-3.0, 2.0), (1.0, 3.0)): p.box((w, 0.04, 0.55), (x0, 0.92, 0.30), 'chrome', STEEL_, soft=0.006); p.box((w - 0.04, 0.84, 0.50), (x0, 0.46, 0.27), 'chrome', (0.60, 0.62, 0.65), soft=0.006); [p.box((0.012, 0.76, 0.004), (x0 - w / 2 + 0.5 * i, 0.46, 0.523), 'plain', (0.12, 0.12, 0.13), soft=0.0) for i in range(1, int(w / 0.5))]; [p.tube([(x0 - w / 2 + 0.12 + 0.5 * i, 0.78, 0.545), (x0 - w / 2 + 0.38 + 0.5 * i, 0.78, 0.545)], 0.009, 'chrome', CHROME, 6) for i in range(int(w / 0.5))]
	p.box((1.40, 0.90, 0.60), (-1.15, 0.45, 0.31), 'chrome', (0.34, 0.35, 0.37), soft=0.01); p.box((1.1, 0.42, 0.01), (-1.15, 0.42, 0.615), 'plain', (0.015, 0.015, 0.018), soft=0.004, gloss=0.08); p.box((1.0, 0.30, 0.004), (-1.15, 0.42, 0.622), 'glow', lin(1.0, 0.45, 0.14), soft=0.0, gloss=GLOW + 0.12); p.tube([(-1.70, 0.70, 0.655), (-0.60, 0.70, 0.655)], 0.012, 'chrome', CHROME, 7); [p.lathe([(0.022, 0), (0.018, 0.02), (0, 0.02)], (-1.6 + 0.18 * i, 0.80, 0.612), 'plain', RED, 10, pitch=90) for i in range(6)]
	[p.lathe([(0.16, 0), (0.17, 0.26), (0.172, 0.28), (0.10, 0.31), (0, 0.33)], (x, 0.92, 0.30), 'chrome', c, 24, gloss=0.6) for x, c in ((-1.50, (0.75, 0.40, 0.24)), (-0.86, STEEL_))]; [p.tube([(x + s * 0.17, 1.10, 0.30), (x + s * 0.21, 1.13, 0.30), (x + s * 0.17, 1.16, 0.30)], 0.010, 'chrome', CHROME, 6) for x in (-1.50, -0.86) for s in (-1, 1)]
	p.taper((1.7, 0.70), (0.7, 0.34), 0.55, (-1.15, 1.95, 0.36), 'chrome', STEEL_); p.box((1.72, 0.10, 0.72), (-1.15, 1.92, 0.36), 'chrome', CHROME, soft=0.01); p.box((0.62, 0.90, 0.32), (-1.15, 2.92, 0.20), 'chrome', STEEL_, soft=0.01); p.light((-1.15, 1.875, 0.40), 0.05)
	for x0, w in ((-3.0, 1.9), (1.25, 2.6)):
		p.box((w, 0.03, 0.26), (x0, 1.72, 0.14), 'chrome', STEEL_, soft=0.004); n = int(w / 0.30)
		for i in range(n): x = x0 - w / 2 + (i + 0.5) * w / n; q = i % 4; (plates(p, x, 1.735, 0.14, 9, 0.115) if q == 0 else jar(p, x, 1.735, 0.14, 0.06, 0.24, ('straw', 'sprinkles', 'gravel')[i % 3], (1, 1, 1), 'chrome') if q == 1 else cups(p, x - 0.12, x + 0.12, 1.735, 0.14, 2) if q == 2 else bottle(p, x, 1.735, 0.14, 0.042, 0.28, (lin(0.75, 0.20, 0.12), lin(0.90, 0.68, 0.15))[i % 2]))
	p.tube([(-3.9, 1.44, 0.10), (-2.1, 1.44, 0.10)], 0.010, 'chrome', CHROME, 7); [pan(p, -3.7 + 0.36 * i, 1.13 + 0.02 * i, 0.06, 0.15 - 0.014 * i, ((0.70, 0.34, 0.18), (0.10, 0.10, 0.11))[i % 2]) for i in range(5)]
	p.tube([(0.1, 1.44, 0.10), (2.6, 1.44, 0.10)], 0.010, 'chrome', CHROME, 7); [(p.tube([(0.25 + 0.17 * i, 1.43, 0.10), (0.25 + 0.17 * i, 1.14, 0.09)], 0.007, 'chrome', CHROME, 6), p.ball((0.25 + 0.17 * i, 1.11, 0.09), 0.036, 'chrome', CHROME, 10, 7, (0.5, 1.3)[i % 2])) for i in range(6)]; [p.thing('onion', (1.55 + 0.05 * (i % 2), 1.36 - 0.07 * i, 0.10), i * 80, k=0.8) for i in range(6)]
	full(p, ['bun'], (2.2, 0.945, 0.28), 0, 0, 10, 2, 0.75, None, (0.50, 0.10, 0.34)); full(p, ['lemon', 'apple_b'], (-3.3, 0.945, 0.28), 0, 0, 12, 2, 0.8, None, (0.46, 0.10, 0.34)); p.thing('microwave', (0.05, 0.94, 0.26), 0, k=0.95); p.thing('board', (-2.5, 0.945, 0.30), 90, k=1.0)
	blackboards(p, (0.30, 1.00, 1.70, 2.40), 2.55, 0.98); blackboards(p, (-3.35, -2.65), 2.55, 0.98); p.box((0.80, 1.98, 0.62), (3.35, 0.99, 0.32), 'paint', CREAM, soft=0.05, gloss=0.35); p.box((0.78, 0.012, 0.01), (3.35, 1.32, 0.632), 'plain', DARK, soft=0.0); p.tube([(3.06, 1.45, 0.66), (3.06, 1.75, 0.66)], 0.013, 'chrome', CHROME, 7); p.tube([(3.06, 0.90, 0.66), (3.06, 1.20, 0.66)], 0.013, 'chrome', CHROME, 7); p.print_('goat_rent', (3.18, 1.38, 0.632), (0.20, 0, 0), (0.0, 0.28, 0)); p.print_('lost_sock', (3.42, 1.02, 0.632), (0.17, 0, 0), (0.0, 0.24, 0)); carton(p, (3.25, 1.98, 0.30), (0.40, 0.26, 0.36), 6)
@room('wall_green')
def _f(p):
	wall(p, 'brick_white', (0.95, 0.94, 0.90), rail=lin(0.36, 0.44, 0.36), k=0.8); D = p.dice; T = ['plant_bush', 'plant_small', 'pachira', 'calathea_a', 'calathea_b', 'anthurium_a', 'plant_bush', 'heather_a', 'gazania_a', 'periwinkle_a', 'anthurium_b', 'gazania_b']; p.plain = 1; n = 0
	for i in range(5):
		x = -3.2 + 1.6 * i; ys = [0.34, 0.92, 1.50, 2.08]; case(p, x, 1.58, ys, 0.36, 'slats', lin(0.50, 0.58, 0.48), None, 2.50, foot=False)
		for j, y in enumerate(ys):
			m = 5 if j < 2 else 4
			for a in range(m):
				u = x - 0.74 + 1.48 * (a + 0.5) / m; r = 0.085 + 0.015 * (n % 3); c = (lin(0.80, 0.45, 0.30), CREAM, lin(0.30, 0.45, 0.50), lin(0.80, 0.45, 0.30))[n % 4]; p.lathe([(r * 0.7, 0), (r, r * 1.5), (r * 1.1, r * 1.5), (r * 1.1, r * 1.8), (0, r * 1.7)], (u, y, 0.19), 'plaster_worn', c, 14, k=2.0); k = T[n % 12]; s = size(k); p.thing(k, (u, y + r * 1.6, 0.19), n * 71, k=min(0.40 / s[1], 0.50 / max(s[0], s[2]), 1.0) * D.uniform(0.85, 1.1)); n += 1
	for i in range(5): u = -3.2 + 1.6 * i; [p.tube([(u, 2.95, 0.20), (u + 0.12 * S(a), 2.62, 0.20 + 0.12 * C(a))], 0.004, 'rope', (1, 1, 1), 4) for a in (0, 120, 240)]; p.lathe([(0.05, -0.12), (0.14, 0), (0.15, 0.02), (0, 0.0)], (u, 2.62, 0.20), 'wicker', (1, 1, 1), 14, k=3.0); [p.thing('weed_a', (u + 0.07 * S(a), 2.62, 0.20 + 0.07 * C(a)), a, 60, 0, 0.75) for a in (20, 140, 260)]
	[p.thing('can_water', (x, 0.0, 0.50), 30, k=0.9) for x in (-2.3,)]; [full(p, [k], (x, 0.02, 0.22), 0, 0, 7, 1, 0.55, None, (0.62, 0.14, 0.30), up=8) for k, x in (('heather_a', -3.55), ('gazania_c', -0.35), ('heather_b', 1.3), ('periwinkle_b', 2.85))]
@room('wall_clothes')
def _f(p):
	wall(p, 'plaster_worn', lin(0.80, 0.68, 0.60), 'slats', lin(0.40, 0.26, 0.20), 0.95, lin(0.40, 0.26, 0.20)); D = p.dice; N = (lin(0.70, 0.18, 0.16), lin(0.16, 0.26, 0.45), lin(0.82, 0.70, 0.48), lin(0.20, 0.40, 0.34), lin(0.55, 0.32, 0.52), CREAM, lin(0.86, 0.52, 0.22), lin(0.30, 0.30, 0.33))
	for x0, w in ((-3.0, 1.8), (0.0, 1.8), (2.6, 1.6)):
		p.tube([(x0 - w / 2, 2.02, 0.32), (x0 + w / 2, 2.02, 0.32)], 0.014, 'brass', (1, 1, 1), 9); [p.tube([(x0 + s * (w / 2 - 0.06), 2.02, 0.32), (x0 + s * (w / 2 - 0.06), 2.02, 0.0)], 0.012, 'brass', (1, 1, 1), 7) for s in (-1, 1)]; a = x0 - w / 2 + 0.07
		while a < x0 + w / 2 - 0.05: c = N[int(D.integers(8))]; h = D.uniform(0.78, 1.18); t = D.uniform(0.045, 0.075); p.taper((t * 1.25, 0.44), (t, 0.36), h - 0.10, (a, 1.92 - h, 0.32), ('velvet', 'knit', 'linen', 'jacquard')[int(D.integers(4))], c, k=2.0); p.taper((t, 0.36), (t * 0.5, 0.08), 0.10, (a, 1.82, 0.32), 'linen', c); p.tube([(a, 1.92, 0.32), (a, 1.98, 0.32), (a, 2.035, 0.33)], 0.004, 'chrome', CHROME, 4); a += t + 0.012
	for x0, w in ((-3.0, 1.8), (0.0, 1.8), (2.6, 1.6)): p.box((w, 0.03, 0.34), (x0, 2.36, 0.17), 'slats', WAL, soft=0.005); n = int(w / 0.36); [hat(p, (x0 - w / 2 + (i + 0.5) * w / n, 2.375, 0.18), ('bowler', 'top', 'straw', 'sun', 'beret', 'fez')[(i * 2 + int(x0 + 4)) % 6], N[(i * 3 + int(x0 + 4)) % 8], (RED, SUN, CREAM)[i % 3], 0.92) for i in range(n)]
	dummy(p, -1.50, 0.34, 'linen', CREAM, 0, 1.0, coat=('velvet', lin(0.20, 0.30, 0.52))); dummy(p, 1.35, 0.34, 'linen', CREAM, 0, 1.0, coat=('jacquard', lin(0.72, 0.42, 0.30)))
	p.box((0.62, 1.62, 0.03), (3.72, 1.20, 0.05), 'gold', (1, 0.85, 0.5), soft=0.012); p.box((0.52, 1.52, 0.006), (3.72, 1.20, 0.068), 'chrome', (0.93, 0.95, 0.96), soft=0.0, k=0.03, gloss=0.03); [p.board(n, (x, y, 0.03), 0.34, 0.48, frame=('gold', (1, 0.85, 0.5)), k=0.025) for n, x, y in (('hats', -1.52, 2.15), ('laundry_opera', 1.36, 2.15))]
@room('wall_gallery')
def _f(p):
	wall(p, 'plaster_worn', lin(0.93, 0.92, 0.88), k=0.35, rail=lin(0.90, 0.89, 0.85), crown_=False); G_ = [('mural_whale', -3.45, 1.70, 0.70), ('mural_cat', -2.45, 1.95, 0.52), ('mural_moon', -2.45, 1.32, 0.46), ('mural_octopus', -1.30, 1.72, 0.98), ('mural_garden', -0.15, 1.95, 0.56), ('mural_fish', -0.15, 1.28, 0.44), ('mural_hello', 0.90, 1.72, 0.82), ('mural_giraffe', 1.85, 1.78, 0.60), ('mural_cat', 2.62, 1.40, 0.42), ('mural_moon', 2.62, 2.02, 0.42), ('mural_whale', 3.40, 1.75, 0.74)]
	for i, (n, x, y, w) in enumerate(G_): p.board(n, (x, y, 0.05), w, w, 0, 0, (0, 0, 0, 2.2)[i % 4], 0.03, ('gold', (1, 0.85, 0.5)) if i % 3 else ('slats', DARK), k=0.05); p.box((0.13, 0.07, 0.003), (x + w / 2 + 0.16, y - w / 2, 0.006), 'plain', (0.95, 0.94, 0.90), soft=0.0)
	p.tube([(-L / 2 - 0.1, 3.05, 0.34), (L / 2 + 0.1, 3.05, 0.34)], 0.014, 'plain', DARK, 6); [(p.lathe([(0.045, 0), (0.045, 0.13), (0, 0.13)], (x, 2.92, 0.33), 'plain', DARK, 14, pitch=-28), p.light((x, 2.915, 0.335), 0.034)) for x in (-3.45, -2.45, -1.3, -0.15, 0.9, 1.85, 2.62, 3.40)]
	[p.tube([(x, 0, 0.75), (x, 0.80, 0.75)], 0.016, 'brass', (1, 1, 1), 8) for x in (-1.95, -0.65)]; p.tube([(-1.95 + 1.3 * t, 0.78 - 0.5 * t * (1 - t), 0.75) for t in np.linspace(0, 1, 11)], 0.017, 'velvet', RED, 8)
@room('wall_laundry')
def _f(p):
	wall(p, 'tiles_wall', lin(0.72, 0.88, 0.92), k=0.5, rail=(0.9, 0.92, 0.94), crown_=False); D = p.dice; p.box((L + 0.4, 0.05, 0.70), (0, 1.86, 0.34), 'paint', CREAM, soft=0.008)
	for i in range(12):
		x = -3.667 + 0.6667 * i
		for j in range(2):
			y = 0.02 + 0.92 * j; p.box((0.62, 0.90, 0.62), (x, y + 0.45, 0.32), 'paint', (0.92, 0.93, 0.94), soft=0.02, gloss=0.3); ring(p, (x, y + 0.42, 0.635), 0.205, 0.024, 'chrome', CHROME, 8, 26); p.lathe([(0.19, 0), (0.12, 0.012), (0, 0.02)], (x, y + 0.42, 0.630), 'plain', (0.035, 0.05, 0.06), 24, pitch=90, gloss=0.05); [p.ball((x + 0.10 * S(a + i * 40) * q, y + 0.36 + 0.06 * C(a + i * 40) * q, 0.632), 0.055, 'crumpled', (RED, SUN, TEAL, PINK, CREAM)[(i + a // 72 + j) % 5], 8, 6, 0.8) for q, a in ((0.2, 0), (0.9, 100), (0.9, 230))]; p.box((0.56, 0.10, 0.006), (x, y + 0.81, 0.632), 'plain', (lin(0.16, 0.40, 0.55), lin(0.80, 0.24, 0.20))[j], soft=0.002, gloss=0.3); p.lathe([(0.026, 0), (0.022, 0.02), (0, 0.02)], (x + 0.20, y + 0.81, 0.634), 'chrome', CHROME, 12, pitch=90); p.box((0.09, 0.04, 0.003), (x - 0.02, y + 0.81, 0.636), 'glow', lin(0.55, 1.0, 0.75), soft=0.0, gloss=GLOW + 0.25)
	for i in range(8): x = -3.5 + i; q = i % 4; (p.thing('basket_b', (x, 1.885, 0.32), 20, k=0.8), p.pile(['bag'], (x, 2.0, 0.32), 0.2, 0.2, 1, 1, 0.01)) if q == 0 else [p.box((0.17, 0.26, 0.10), (x - 0.19 + 0.19 * a, 2.015, 0.30), 'plain', GAY[(a + i) % 8], soft=0.006, gloss=0.4) for a in range(3)] if q == 1 else [p.box((0.40 - 0.02 * a, 0.055, 0.30), (x, 1.915 + 0.056 * a, 0.30), 'knit', (CREAM, SUN, TEAL, PINK, CREAM)[a], soft=0.02, k=2.0) for a in range(5)] if q == 2 else [bottle(p, x - 0.16 + 0.11 * a, 1.885, 0.30, 0.045, 0.27, GAY[(a * 3 + i) % 8]) for a in range(4)]
	sign_(p, 'laundry_opera', -2.6, 2.72, 0.60, 0.84, frame='paint', c=lin(0.16, 0.40, 0.55)); sign_(p, 'lost_sock', -0.6, 2.72, 0.52, 0.74, frame='paint', c=RED); sign_(p, 'found_sock', 0.2, 2.72, 0.52, 0.74, frame='paint', c=RED); sign_(p, 'say_smells', 2.4, 2.76, 0.95, 0.57, frame='paint', c=lin(0.16, 0.40, 0.55))
@room('wall_fine')
def _f(p):
	wall(p, 'jacquard', lin(0.62, 0.20, 0.18), 'slats', WAL, 1.05, np.array(WAL) * 1.2, k=1.2, skirt=WAL); G = (1, 0.85, 0.5)
	for i in range(4):
		x = -4 + 2 * i; p.box((0.34, 0.22, 0.20), (x, 0.11, 0.10), 'marble', (0.85, 0.83, 0.78), soft=0.015); p.lathe([(0.15, 0.22), (0.13, 0.27), (0.115, 0.32), (0.105, 2.70), (0.125, 2.76), (0.15, 2.82)], (x, 0, 0.10), 'marble', (0.90, 0.87, 0.80), 22, k=1.0); p.box((0.38, 0.10, 0.24), (x, 2.87, 0.10), 'gold', G, soft=0.02); p.box((0.34, 0.16, 0.20), (x, 3.00, 0.10), 'marble', (0.85, 0.83, 0.78), soft=0.01)
		m = x + 1.0; p.box((1.30, 0.70, 0.02), (m, 0.55, 0.03), 'slats', np.array(WAL) * 1.35, soft=0.012)
		n, w = (('mural_cat', 0.80), ('mural_whale', 0.96), ('mural_hello', 0.80), ('mural_garden', 0.96))[i]; p.board(n, (m, 1.98, 0.05), w, w, frame=('gold', G), k=0.075, thick=0.03); [(p.tube([(m + s * 0.68, 1.72, 0.02), (m + s * 0.68, 1.68, 0.10), (m + s * 0.68, 1.76, 0.13)], 0.010, 'brass', (1, 1, 1), 6), p.lathe([(0.045, 0), (0.070, 0.11)], (m + s * 0.68, 1.78, 0.13), 'linen', CREAM, 14, gloss=GLOW + 0.30)) for s in (-1, 1)]
	[p.thing('bust', (x, 1.08, 0.16), a, k=0.0001) for x, a in ()]; p.box((L + 0.4, 0.12, 0.14), (0, 3.14, 0.07), 'gold', G, soft=0.03); [p.thing(n, (x, 0, 0.45), a, k=k) for n, x, a, k in (('clock_tall', -1.0, 0, 1.0), ('planter_b', 3.0, 0, 0.8))]; p.thing('plant_tall', (3.0, 0.40, 0.45), 0, k=0.95)
@room('wall_workshop')
def _f(p):
	wall(p, 'planks_rough', lin(0.92, 0.84, 0.72), k=0.5, rail=lin(0.50, 0.38, 0.26)); D = p.dice
	for x0 in (-2.95, 1.05): p.box((2.0, 1.25, 0.02), (x0, 1.78, 0.03), 'paint', lin(0.92, 0.68, 0.24), soft=0.0); [p.box((0.007, 0.007, 0.002), (x0 - 0.95 + 0.10 * a, 1.20 + 0.10 * b, 0.041), 'plain', DARK, soft=0.0) for a in range(20) for b in range(12)]
	def tool(x, y, i):
		q = i % 7; I = (0.60, 0.62, 0.65); w = lin(0.72, 0.46, 0.26)
		if q == 0: p.box((0.045, 0.26, 0.028), (x, y - 0.06, 0.06), 'slats', w, soft=0.008); p.box((0.13, 0.045, 0.04), (x, y + 0.09, 0.06), 'iron', I, soft=0.006)
		elif q == 1: p.box((0.05, 0.20, 0.012), (x, y, 0.055), 'chrome', I, soft=0.004); ring(p, (x, y + 0.12, 0.055), 0.035, 0.011, 'chrome', I, 6, 14, 'z', -60, 240); ring(p, (x, y - 0.12, 0.055), 0.030, 0.011, 'chrome', I, 6, 14, 'z', 100, 420)
		elif q == 2: p.tube([(x, y - 0.12, 0.06), (x, y + 0.02, 0.06)], 0.008, 'chrome', CHROME, 6); p.lathe([(0.018, 0), (0.022, 0.05), (0.016, 0.11), (0, 0.115)], (x, y + 0.02, 0.06), 'plain', (RED, SUN, TEAL)[i % 3], 10, gloss=0.2)
		elif q == 3: g = [(x - 0.20, y - 0.02, 0.05), (x + 0.12, y - 0.06, 0.05)]; p.box((0.34, 0.09, 0.004), (x - 0.02, y, 0.055), 'chrome', CHROME, roll=-6, soft=0.001); p.box((0.10, 0.11, 0.025), (x + 0.18, y + 0.02, 0.058), 'slats', w, soft=0.012)
		elif q == 4: ring(p, (x, y, 0.06), 0.085, 0.022, 'plain', (0.05, 0.05, 0.055), 7, 22)
		elif q == 5: [p.tube([(x + s * 0.004, y + 0.10, 0.055), (x + s * 0.045, y - 0.10, 0.055)], 0.010, 'plain', RED, 6) for s in (-1, 1)]; p.box((0.05, 0.06, 0.02), (x, y + 0.12, 0.055), 'chrome', I, soft=0.005)
		else: p.box((0.03, 0.34, 0.008), (x, y, 0.05), 'plain', SUN, soft=0.001)
	k = 0
	for x0 in (-2.95, 1.05):
		for b in range(3):
			for a in range(6): tool(x0 - 0.80 + 0.32 * a + 0.02 * (b % 2), 2.20 - 0.40 * b, k); k += 1
			k += 2
	for x0, w in ((-2.95, 2.2), (1.05, 2.2)):
		p.box((w, 0.07, 0.62), (x0, 0.90, 0.33), 'planks_worn', (0.95, 0.80, 0.62), soft=0.008); [p.box((0.09, 0.87, 0.09), (x0 + s * (w / 2 - 0.08), 0.435, z), 'slats', OAK_, soft=0.006, turn=True) for s in (-1, 1) for z in (0.10, 0.56)]; p.box((w - 0.2, 0.03, 0.5), (x0, 0.30, 0.33), 'slats', OAK_, soft=0.004)
	p.thing('toolbox', (-3.45, 0.94, 0.32), 10, k=0.95); p.thing('tool_chest', (1.60, 0.94, 0.30), -6, k=0.65); [paints(p, x, 0.94, 0.30, 1.1) for x in (-2.75, 0.50)]; [jar(p, -2.2 + 0.0 + 0.12 * i, 0.94, 0.20, 0.045, 0.14, 'gravel', (1, 1, 1), 'plain', RED) for i in range(3)]; carton(p, (-3.3, 0.33, 0.33), (0.5, 0.34, 0.4), 5); p.thing('drum_b', (3.45, 0, 0.42), 0, k=0.9); p.thing('tyre', (0.6, 0.33, 0.36), 0, k=0.85); p.thing('bucket', (1.5, 0.33, 0.36), 0, k=1.0)
	for i, x in enumerate((-1.05, -0.35, 2.75, 3.40)): ring(p, (x, 2.10 - 0.05 * (i % 2), 0.10), 0.33, 0.020, 'plain', (0.03, 0.03, 0.035), 7, 34); ring(p, (x, 2.10 - 0.05 * (i % 2), 0.10), 0.305, 0.010, 'chrome', CHROME, 5, 34); [p.tube([(x, 2.10 - 0.05 * (i % 2), 0.10), (x + 0.30 * C(a), 2.10 - 0.05 * (i % 2) + 0.30 * S(a), 0.10)], 0.0025, 'chrome', CHROME, 3) for a in range(0, 360, 24)]; p.ball((x, 2.10 - 0.05 * (i % 2), 0.10), 0.030, 'chrome', CHROME, 10, 7)
	cycle(p, (-0.70, 0.0, 0.36), 0.80, lin(0.20, 0.50, 0.55), basket=False); ring(p, (2.9, 1.35, 0.08), 0.16, 0.050, 'rope', (1, 1, 1), 7, 24); ring(p, (3.45, 1.32, 0.08), 0.15, 0.045, 'rope', (0.6, 0.85, 1.0), 7, 24); p.thing('lifebuoy', (2.45, 1.05, 0.06), 0, k=0.0001); [rail_lamp(p, x, 2.70, lin(0.14, 0.34, 0.24)) for x in (-2.95, 1.05)]
@room('wall_music')
def _f(p):
	wall(p, 'plaster_worn', lin(0.66, 0.34, 0.26), 'slats', WAL, 0.95, WAL, k=0.4); D = p.dice; T_ = (None, lin(1.0, 0.62, 0.40), (0.35, 0.18, 0.10), None, lin(1.0, 0.45, 0.35), (0.25, 0.25, 0.28))
	[(guitar(p, (-3.62 + 0.40 * i, 1.36, 0.10), 0, 0, 0, 1.55, T_[i % 6]), p.box((0.05, 0.05, 0.10), (-3.62 + 0.40 * i, 2.22, 0.05), 'slats', WAL, soft=0.006)) for i in range(8)]; [(trumpet(p, (0.15, 2.25 - 0.36 * j, 0.10), 0, 0, 0, 1.15), p.box((0.04, 0.03, 0.09), (0.15, 2.25 - 0.36 * j, 0.05), 'brass', (1, 1, 1), soft=0.004)) for j in range(3)]
	case(p, 2.35, 1.0, [0.12, 0.50, 0.88, 1.26, 1.64, 2.02], 0.30, tint=WAL, back=np.array(WAL) * 0.4, y1=2.38); [books_(p, 2.35, 0.92, y, 0.15, 0.31, 0.20) for y in (0.12, 0.50, 0.88)]; [[p.box((0.006, 0.30, 0.30), (1.92 + 0.0115 * i, y + 0.15, 0.15), 'canvas', GAY[(i * 5 + int(y * 10)) % 8], soft=0.0) for i in range(74)] for y in (1.26, 1.64)]; horn(p, (2.35, 2.02, 0.16), 0, 0.62); [disc(p, (3.18 + 0.36 * (i % 2), 2.35 - 0.36 * (i // 2), 0.03), 0.16, GAY[i], 0, 90) for i in range(6)]
	M = p.M; p.M = M @ mat((-2.4, 0, 0.45), 0); p.box((1.50, 1.18, 0.40), (0, 0.59, -0.12), 'slats', WAL, soft=0.02, gloss=0.6); p.box((1.50, 0.06, 0.62), (0, 0.72, 0.02), 'slats', WAL, soft=0.015, gloss=0.6); p.print_('piano', (-0.68, 0.752, 0.30), (1.36, 0, 0), (0, 0.0005, -0.16)) if 'piano' in __import__('bench')._prints else None; p.box((1.36, 0.02, 0.15), (0, 0.755, 0.22), 'plain', CREAM, soft=0.002, gloss=0.2); [p.box((0.015, 0.018, 0.09), (-0.655 + 0.0267 * i, 0.772, 0.19), 'plain', DARK, soft=0.002) for i in range(50) if i % 7 not in (2, 6)]; p.box((1.52, 0.04, 0.44), (0, 1.19, -0.12), 'slats', np.array(WAL) * 1.2, soft=0.01); p.M = M; p.thing('candles_a', (-2.95, 1.21, 0.33), 0, k=0.7); p.thing('clock_mantel', (-2.0, 1.21, 0.33), 0, k=0.7); p.thing('stool_round', (-2.4, 0, 1.0), 0, k=0.0001)
	drum_(p, -0.95, 0.0, 0.42, 0.30, 0.44, RED); drum_(p, -0.95, 0.46, 0.40, 0.20, 0.26, CREAM); drum_(p, 0.95, 0.0, 0.40, 0.24, 0.62, lin(0.16, 0.36, 0.50)); drum_(p, 1.45, 0.0, 0.42, 0.17, 0.50, SUN); [p.board(n, (x, 2.78, 0.03), 0.9 if n == 'gate_market' else 0.44, 0.62, frame=('slats', DARK), k=0.025) for n, x in (('big_band', 1.05), ('tuba', 1.65))]
@room('wall_bakery')
def _f(p):
	wall(p, 'brick_white', (0.98, 0.95, 0.90), 'tiles_wall', lin(0.90, 0.62, 0.55), 1.05, OAK_, k=0.8); D = p.dice; Lo = ['loaf_a', 'loaf_b', 'loaf_c', 'loaf_d', 'loaf_e', 'loaf_f']; Pa = ['pastry_a', 'pastry_b', 'pastry_c', 'croissant', 'bun', 'cookie_a']
	for i in range(4):
		x = -3.0 + 2 * i; ys = [1.12, 1.50, 1.88, 2.26]; [p.box((1.86, 0.032, 0.34), (x, y - 0.016, 0.18), 'slats', OAK_, soft=0.004) for y in ys]; [p.box((0.045, 1.55, 0.34), (x + s * 0.93, 1.80, 0.18), 'slats', OAK_, soft=0.005, turn=True) for s in (-1, 1)]
		for j, y in enumerate(ys):
			q = (i + j) % 4
			if q == 0: [p.thing(Lo[(a + i) % 6], (x - 0.78 + 0.26 * a, y, 0.19), 90 + D.uniform(-12, 12), k=min(1.0, 0.24 / min(size(Lo[(a + i) % 6])[0], size(Lo[(a + i) % 6])[2]))) for a in range(7)]
			elif q == 1: [(p.thing('basket_b', (x - 0.60 + 0.60 * a, y, 0.19), 0, k=0.0001), full(p, [Pa[(a + i) % 6]], (x - 0.60 + 0.60 * a, y, 0.19), 0, 10, 11, 2, 0.95, None, (0.54, 0.12, 0.30))) for a in range(3)]
			elif q == 2: [(stand(p, x - 0.62 + 0.62 * a, y, 0.19, 0.14, 0.07), p.thing(('carrot_cake', 'choc_cake', 'cake_slice')[(a + i) % 3], (x - 0.62 + 0.62 * a, y + 0.075, 0.19), 0, k=0.24 / size(('carrot_cake', 'choc_cake', 'cake_slice')[(a + i) % 3])[0])) for a in range(3)]; cups(p, x - 0.42, x - 0.20, y, 0.24, 2); cups(p, x + 0.20, x + 0.42, y, 0.24, 2)
			else: [jar(p, x - 0.80 + 0.16 * a, y, 0.18, 0.062, 0.26, ('choc', 'candy', 'straw', 'sprinkles')[a % 4], (1, 1, 1), 'slats', OAK_) for a in range(11)]
	p.box((1.0, 0.92, 0.55), (0.0, 0.46, 0.30), 'chrome', STEEL_, soft=0.01); p.thing('coffee_cart', (0, 0, 0), 0, k=0.0001); M = p.M; p.M = M @ mat((0.0, 0.92, 0.32)); p.box((0.80, 0.46, 0.44), (0, 0.25, 0), 'chrome', (0.75, 0.40, 0.24), soft=0.03, gloss=0.5); p.box((0.82, 0.04, 0.46), (0, 0.49, 0), 'chrome', CHROME, soft=0.01); [(p.tube([(x, 0.25, 0.22), (x, 0.24, 0.30)], 0.022, 'chrome', CHROME, 8), p.box((0.025, 0.02, 0.15), (x, 0.245, 0.33), 'plain', DARK, soft=0.004)) for x in (-0.22, 0.10)]; [p.lathe([(0.03, 0), (0.026, 0.008), (0, 0.008)], (x, 0.40, 0.222), 'plain', CREAM, 14, pitch=90) for x in (-0.25, -0.12)]; cups(p, -0.36, 0.36, 0.51, 0.0, 6); p.M = M
	blackboards(p, (-1.0, 1.0), 2.80, 0.92); sign_(p, 'say_smells', -3.0, 2.84, 0.86, 0.48); sign_(p, 'say_help', 3.0, 2.84, 0.86, 0.48)
	for x in (-3.0, -1.9, 1.9, 3.0): p.box((0.95, 0.90, 0.40), (x, 0.45, 0.22), 'slats', OAK_, soft=0.008, turn=True); p.box((0.98, 0.04, 0.44), (x, 0.91, 0.23), 'marble', (0.92, 0.90, 0.86), soft=0.006)
	p.thing('sack', (-1.2, 0, 0.42), 20, k=0.95); p.thing('sack', (1.15, 0, 0.42), -30, k=0.9)
@room('wall_curios')
def _f(p):
	wall(p, 'plaster_worn', lin(0.24, 0.40, 0.38), 'slats', WAL, 0.95, WAL, k=0.4); G = (1, 0.85, 0.5)
	for n, x, a, k in (('clock_tall', -3.6, 0, 1.0), ('clock_tall', 0.35, 0, 1.04), ('cabinet_p', 1.55, 0, 0.92), ('drawers', -2.45, 0, 0.95), ('armchair', 3.2, -12, 0.92), ('cabinet_low', -0.75, 0, 0.92)): p.thing(n, (x, 0, max(size(n)[2] * k * 0.5, 0.2) + 0.03), a, k=k)
	y = size('drawers')[1] * 0.95; [p.thing(n, (x, y, 0.28), a, k=k) for n, x, a, k in (('brass_vase_a', -2.75, 0, 0.9), ('bust', -2.42, 14, 0.85), ('candles_a', -2.12, 0, 0.8))]; y = size('cabinet_low')[1] * 0.92; [p.thing(n, (x, y, 0.28), a, k=k) for n, x, a, k in (('lantern_oil', -1.15, 0, 1.2), ('elephant', -0.80, 20, 1.2), ('vase_a', -0.42, 0, 1.0))]
	[p.thing(n, (x, yy, 0.05), 0, k=k) for n, x, yy, k in (('mirror', -1.55, 1.40, 1.0), ('lion_head', -0.75, 1.75, 1.0), ('bull_head', 2.45, 1.70, 0.9), ('clock_wall', -3.02, 1.95, 0.95), ('horse_head', 3.55, 1.72, 0.9))]
	[p.board(n, (x, yy, 0.05), w, w, frame=('gold', G), k=0.045) for n, x, yy, w in (('mural_cat', -2.42, 2.12, 0.50), ('mural_whale', -0.75, 2.52, 0.62), ('mural_moon', 0.95, 2.60, 0.40), ('mural_garden', 3.0, 2.50, 0.52), ('mural_hello', -1.55, 2.62, 0.40))]; p.box((2.0, 0.03, 0.28), (1.9, 2.22, 0.14), 'slats', WAL, soft=0.005); [p.thing(n, (x, 2.235, 0.15), a, k=k) for n, x, a, k in (('teapot', 1.05, 20, 1.3), ('brass_vase_d', 1.38, 0, 0.8), ('griffin', 1.72, 0, 0.20), ('brass_pot_a', 2.10, 0, 0.8), ('camera_old', 2.42, 10, 1.1), ('goblet', 2.70, 0, 1.2))]
	p.thing('suitcase', (2.35, 0, 0.35), 5, k=0.9); p.thing('suitcase', (2.38, 0.50 * 0.9 + 0.02, 0.33), -8, k=0.62); cat(p, (2.36, 0.86, 0.33), 10, 1.0, 1); [rail_lamp(p, x, 2.92, lin(0.50, 0.36, 0.12)) for x in (-3.2, -0.2, 2.2)]; p.thing('horse', (0.95, 0, 0.60), -60, k=0.0001)
@room('wall_fish')
def _f(p):
	wall(p, 'tiles_wall', lin(0.62, 0.84, 0.90), k=0.5, rail=(0.88, 0.92, 0.95), crown_=False); D = p.dice; p.box((L + 0.4, 0.10, 0.03), (0, 1.20, 0.02), 'tiles_wall', lin(0.10, 0.32, 0.52), soft=0.0, k=1.0); p.box((L + 0.4, 0.10, 0.03), (0, 2.45, 0.02), 'tiles_wall', lin(0.10, 0.32, 0.52), soft=0.0, k=1.0)
	p.tube([(-3.9, 2.18, 0.22), (-1.0, 2.18, 0.22)], 0.014, 'chrome', CHROME, 8); [(_hung(p, -3.7 + 0.38 * i, 2.16, 0.22, 0.56 + 0.07 * (i % 3), ((0.62, 0.70, 0.78), (0.95, 0.52, 0.42), (0.80, 0.76, 0.56))[i % 3])) for i in range(8)]
	p.cloth([(-0.6, 1.36, 0.07), (1.75, 1.36, 0.07), (1.95, 2.95, 0.05), (-0.75, 2.95, 0.05)], 'net', lin(0.36, 0.46, 0.36), 0.95, (0, 0, 0, 0), 0.22, 10, 6, k=1.0); [p.ball((x, y, 0.13), 0.085, 'plain', c, 14, 10, gloss=0.15) for x, y, c in ((-0.3, 1.75, ORANGE), (0.5, 2.25, SUN), (1.2, 1.62, RED), (1.62, 2.40, TEAL))]; p.thing('lifebuoy', (0.45, 1.30, 0.10), 0, k=0.75)
	[p.box((1.9, 0.90, 0.55), (x, 0.45, 0.30), 'chrome', STEEL_, soft=0.01) for x in (-2.9, 0.0, 2.9)]
	for x in (-2.9, 0.0, 2.9): p.box((1.86, 0.10, 0.50), (x, 0.95, 0.31), 'ice', (0.90, 0.96, 1.0), soft=0.03, k=2.0, pitch=10); [fish(p, (x - 0.78 + 0.26 * i, 1.03, 0.30), 0.34, ((0.62, 0.70, 0.78), (0.95, 0.52, 0.42), (0.45, 0.62, 0.70))[(i + int(x + 4)) % 3], 80 + D.uniform(-10, 10)) for i in range(7)]
	blackboards(p, (2.45, 3.25), 2.05, 1.05); sign_(p, 'card_fish', 2.85, 2.82, 0.80, 0.48, frame='paint', c=lin(0.10, 0.32, 0.52))
def _hung(p, x, y, z, l, c): M = p.M; p.M = M @ mat((x, y - l / 2 - 0.05, z), 0, 0, 90); fish(p, (0, 0, 0), l, c, 0, 0); p.M = M; p.tube([(x, y, z), (x, y - 0.08, z)], 0.004, 'chrome', CHROME, 4)
@room('wall_barber')
def _f(p):
	wall(p, 'plaster_worn', lin(0.86, 0.80, 0.70), 'tiles_wall', lin(0.16, 0.36, 0.40), 1.10, (0.86, 0.80, 0.70), k=0.4)
	for i in range(4):
		x = -3.0 + 2 * i; p.box((1.10, 1.25, 0.04), (x, 1.98, 0.05), 'slats', WAL, soft=0.012); p.box((0.94, 1.09, 0.006), (x, 1.98, 0.074), 'chrome', (0.93, 0.95, 0.96), soft=0.0, k=0.03, gloss=0.03); [p.light((x + s * 0.52, 1.52 + 0.23 * b, 0.10), 0.030) for s in (-1, 1) for b in range(5)]
		p.box((1.36, 0.06, 0.42), (x, 1.02, 0.22), 'marble', (0.92, 0.91, 0.88), soft=0.01); p.lathe([(0.20, 0), (0.22, 0.12), (0.20, 0.13), (0.17, 0.03), (0, 0.02)], (x - 0.32, 0.93, 0.32), 'plain', CREAM, 22, gloss=0.1); p.tube([(x - 0.32, 1.05, 0.12), (x - 0.32, 1.24, 0.14), (x - 0.32, 1.22, 0.26)], 0.013, 'chrome', CHROME, 8); [bottle(p, x + 0.02 + 0.095 * a, 1.05, 0.14, 0.030, 0.17 + 0.03 * (a % 3), (lin(0.10, 0.45, 0.55), lin(0.80, 0.55, 0.15), RED, lin(0.30, 0.50, 0.25), PINK)[(a + i) % 5]) for a in range(6)]; p.box((1.20, 0.90, 0.34), (x, 0.45, 0.18), 'slats', WAL, soft=0.008); [p.tube([(x + s * 0.12, 0.62, 0.37), (x + s * 0.38, 0.62, 0.37)], 0.009, 'brass', (1, 1, 1), 6) for s in (-1, 1)]
		q = x + 1.0; p.board(('hats', 'big_band', 'vote_goat', 'dino_night')[i] if i != 2 else 'vote_goat', (q, 2.05, 0.03), 0.44, 0.63, frame=('gold', (1, 0.85, 0.5)), k=0.03); p.tube([(q - 0.25, 1.46, 0.10), (q + 0.25, 1.46, 0.10)], 0.010, 'brass', (1, 1, 1), 7); linen(p, q, 1.46, 0.36, 0.52, (CREAM, TEAL, CREAM, RED)[i], 'cloth', 0.12)
@room('wall_wool')
def _f(p):
	wall(p, tint=lin(0.86, 0.80, 0.72)); D = p.dice; R_ = [lin(0.80, 0.20, 0.18), lin(0.95, 0.55, 0.20), lin(0.95, 0.80, 0.30), lin(0.45, 0.65, 0.30), lin(0.20, 0.52, 0.50), lin(0.22, 0.36, 0.62), lin(0.52, 0.32, 0.60), lin(0.88, 0.48, 0.60), CREAM, lin(0.55, 0.42, 0.32)]
	w = 0.5; ys = [0.12, 0.47, 0.82, 1.17, 1.52, 1.87, 2.22]
	for i in range(17): p.box((0.024, 2.50, 0.34), (-4 + w * i, 1.32, 0.17), 'slats', OAK_, soft=0.003, turn=True)
	for y in ys + [2.57]: p.box((L + 0.2, 0.024, 0.34), (0, y - 0.012, 0.17), 'slats', OAK_, soft=0.003)
	p.box((L + 0.2, 2.5, 0.01), (0, 1.32, 0.012), 'slats', np.array(OAK_) * 0.45, soft=0.0)
	for i in range(16):
		for j, y in enumerate(ys):
			x = -3.75 + w * i; c = np.array(R_[(i + j * 3) % 10]); q = (i * 5 + j * 3) % 7
			if q == 3: [p.box((0.40 - 0.02 * a, 0.055, 0.28), (x, y + 0.03 + 0.057 * a, 0.19), 'knit', R_[(i + a) % 10], soft=0.02, k=2.5) for a in range(5)]
			elif q == 5: [p.lathe([(0.045, 0), (0.055, 0.03), (0.030, 0.20), (0, 0.21)], (x - 0.16 + 0.108 * a, y, 0.20), 'knit', R_[(i * 2 + a) % 10], 12, k=6.0) for a in range(4)]
			else: [yarn(p, (x - 0.145 + 0.145 * (a % 3) + (0.07 if a >= 3 else 0), y + 0.075 + 0.115 * (a // 3), 0.22), 0.074, c * (0.8 + 0.12 * (a % 3))) for a in range(5)]; [p.ball((x - 0.145 + 0.145 * a, y + 0.075, 0.09), 0.073, 'knit', c * 0.6, 9, 7, k=2.5) for a in range(3)]
	_sheep(p, (-1.0, 2.60, 0.18), 0.55, 10); _sheep(p, (1.9, 2.60, 0.18), 0.45, -20, lin(0.40, 0.34, 0.32)); [p.thing('basket_b', (x, 2.595, 0.18), 0, k=0.62) for x in (-2.8, 3.2)]
@room('wall_toys')
def _f(p):
	wall(p, 'plaster_worn', lin(0.95, 0.78, 0.40), 'slats', lin(0.80, 0.26, 0.22), 0.55, CREAM, k=0.4, skirt=CREAM); D = p.dice; n = 0
	for i in range(4):
		x = -3.0 + 2 * i; ys = [0.62, 1.08, 1.54, 2.00]; case(p, x, 1.96, ys, 0.36, 'paint', CREAM, lin(0.40, 0.72, 0.78), 2.46, foot=False)
		for j, y in enumerate(ys):
			q = (i * 3 + j) % 6
			if q == 0: [bear(p, (x - 0.76 + 0.30 * a, y, 0.18), 0.86, ((0.46, 0.21, 0.075), (0.80, 0.70, 0.55), (0.30, 0.16, 0.08), lin(0.90, 0.62, 0.66))[(a + i) % 4], D.uniform(-15, 15), GAY[a % 8]) for a in range(6)]
			elif q == 1: [robot(p, (x - 0.74 + 0.36 * a, y, 0.18), 0.85, (TEAL, RED, SUN, (0.62, 0.68, 0.72), BLUE)[(a + i) % 5], up=a % 2) for a in range(5)]
			elif q == 2: [duck(p, (x - 0.80 + 0.18 * a, y, 0.20), D.uniform(-30, 30), 0.85) for a in range(10)]
			elif q == 3: train(p, (x, y, 0.18), 0, 1.0); [block(p, (x - 0.82 + 0.09 * a, y, 0.12), 0.075, GAY[a % 8], D.uniform(-10, 10)) for a in range(3)]; [block(p, (x + 0.55 + 0.09 * (a % 4), y + 0.076 * (a // 4), 0.16), 0.075, GAY[(a + 3) % 8], D.uniform(-6, 6)) for a in range(8)]
			elif q == 4: [p.box((0.24, 0.32 - 0.03 * (a % 2), 0.10), (x - 0.78 + 0.26 * a, y + 0.16 - 0.015 * (a % 2), 0.16), 'plain', GAY[(a + i + j) % 8], soft=0.004, gloss=0.35) for a in range(7)]; [p.lathe([(0.055, 0), (0, 0.004)], (x - 0.78 + 0.26 * a, y + 0.17, 0.212), 'plain', CREAM, 16, pitch=90) for a in range(7)]
			else: [rocket(p, (x - 0.72 + 0.29 * a, y, 0.18), 0.36, GAY[(a + i) % 8]) for a in range(3)]; [p.ball((x + 0.22 + 0.20 * a, y + 0.09, 0.18), 0.09, 'stripes' if a % 2 else 'plain', GAY[(a * 3 + i) % 8], 16, 11, gloss=0.2, k=4.0, roll=30) for a in range(4)]
	[kite(p, x, 2.86, 0.12, 0.26, a, b, r, 3.2) for x, a, b, r in ((-3.2, RED, SUN, 14), (-1.2, TEAL, PINK, -12), (0.9, ORANGE, BLUE, 10), (2.9, PINK, SUN, -14))]
@room('wall_pets')
def _f(p):
	wall(p, 'plaster_worn', lin(0.62, 0.80, 0.70), 'tiles_wall', lin(0.90, 0.92, 0.88), 0.95, CREAM, k=0.4, skirt=CREAM); D = p.dice
	for i in range(3):		# the big tanks
		x = -2.75 + 1.35 * i; p.box((1.28, 0.62, 0.44), (x, 0.31, 0.24), 'slats', WAL, soft=0.01); p.box((1.22, 0.70, 0.38), (x, 0.98, 0.24), 'plain', lin(0.10, 0.52, 0.72), soft=0.004, gloss=GLOW + 0.10); p.box((1.28, 0.05, 0.44), (x, 1.35, 0.24), 'plain', DARK, soft=0.006); p.box((1.28, 0.03, 0.44), (x, 0.635, 0.24), 'plain', DARK, soft=0.004); p.box((1.20, 0.07, 0.02), (x, 0.69, 0.438), 'gravel', (2.4, 2.0, 1.4), soft=0.0)
		[fish(p, (x + D.uniform(-0.48, 0.48), D.uniform(0.80, 1.26), 0.455), D.uniform(0.09, 0.17), (ORANGE, SUN, RED, (0.9, 0.9, 1.0), lin(0.9, 0.5, 0.8))[(a + i) % 5], 0 if a % 2 else 180, 0) for a in range(8)]; [p.tube([(x + u, 0.70, 0.45), (x + u + 0.03 * S(a * 3), 0.70 + 0.16, 0.45), (x + u - 0.02, 0.70 + 0.30 + 0.1 * (a % 2), 0.45)], [0.012, 0.010, 0.003], 'plain', lin(0.20, 0.62, 0.30), 5) for a, u in enumerate((-0.5, -0.42, 0.30, 0.38, 0.50))]
	[p.box((1.28, 0.03, 0.30), (x, y, 0.16), 'slats', WAL, soft=0.005) for x in (-2.75, -1.40, -0.05) for y in (1.72, 2.14)]
	for i, x in enumerate((-2.75, -1.40, -0.05)): [p.lathe([(0.075, 0), (0.095, 0.05), (0.085, 0.055), (0.07, 0.015), (0, 0.012)], (x - 0.45 + 0.225 * a, 1.735, 0.16), 'plain', GAY[(a + i) % 8], 16, gloss=0.2) for a in range(5)]; [p.box((0.20, 0.30, 0.12), (x - 0.48 + 0.24 * a, 2.305, 0.16), 'plain', GAY[(a * 3 + i) % 8], soft=0.006, gloss=0.4) for a in range(5)]
	for i, x in enumerate((1.15, 1.95)): ring(p, (x, 1.36, 0.26), 0.20, 0.008, 'brass', (1, 1, 1), 5, 24, 'y'); [p.tube([(x + 0.20 * S(a), 1.36, 0.26 + 0.20 * C(a)), (x + 0.20 * S(a), 1.76, 0.26 + 0.20 * C(a)), (x + 0.10 * S(a), 1.93, 0.26 + 0.10 * C(a)), (x, 1.98, 0.26)], 0.0035, 'brass', (1, 1, 1), 4) for a in range(0, 360, 20)]; p.lathe([(0.205, 0), (0.205, 0.02), (0, 0.02)], (x, 1.35, 0.26), 'brass', (1, 1, 1), 24); p.tube([(x - 0.18, 1.56, 0.26), (x + 0.18, 1.56, 0.26)], 0.007, 'slats', OAK_, 6); parrot(p, (x, 1.545, 0.26), 20 - 40 * i, 0.95, (RED, lin(0.20, 0.55, 0.75))[i]); p.tube([(x, 1.98, 0.26), (x, 2.5, 0.20), (x, 2.5, 0.0)], 0.009, 'brass', (1, 1, 1), 6)
	p.box((1.7, 0.90, 0.46), (1.55, 0.45, 0.25), 'slats', OAK_, soft=0.01); [p.box((0.76, 0.66, 0.02), (1.55 + s * 0.42, 0.47, 0.485), 'plain', (0.02, 0.02, 0.022), soft=0.0) for s in (-1, 1)]; [p.tube([(1.55 + s * 0.42 - 0.35 + 0.0875 * a, 0.14, 0.50), (1.55 + s * 0.42 - 0.35 + 0.0875 * a, 0.80, 0.50)], 0.006, 'chrome', CHROME, 5) for s in (-1, 1) for a in range(9)]; cat(p, (1.13, 0.14, 0.42), 10, 1.0, 0); cat(p, (1.97, 0.14, 0.42), -16, 1.0, 1)
	for i, x in enumerate((2.95, 3.65)): case(p, x, 0.68, [0.12, 0.60, 1.08, 1.56, 2.04], 0.34, 'slats', OAK_, np.array(OAK_) * 0.5, 2.5); [[p.lathe([(0.12, 0), (0.14, 0.05), (0.13, 0.30), (0.08, 0.34), (0, 0.34)], (x - 0.16 + 0.32 * a, y, 0.18), 'hessian', ((1, 1, 1), (1.4, 0.9, 0.7), (0.8, 1.2, 0.9))[(a + i + int(y * 3)) % 3], 14, k=2.0) for a in range(2)] for y in (0.12, 1.08, 2.04)]; [[bone(p, (x - 0.2 + 0.2 * a, y + 0.02, 0.2), 20 * a) for a in range(3)] for y in ()]; [duck(p, (x - 0.22 + 0.15 * a, 0.60, 0.20), 15 * a, 0.85) for a in range(4)]; [p.ball((x - 0.22 + 0.147 * a, 1.56 + 0.065, 0.20), 0.065, 'plain', GAY[(a + i) % 8], 12, 9, gloss=0.3) for a in range(4)]
	sign_(p, 'vote_goat', 1.55, 2.80, 0.52, 0.74, frame='paint', c=TEAL)


# ---- the counters: 4 m long; the first 2.4 m of them have to do for a small shop. The front at z = 0.30, 1.04 m high; what stands on it stands behind that ---------
def desk(name, front='slats', tint=WAL, top='slats', ttint=None):
	def w(f):
		@room('desk_' + name)
		def g(p): p.box((4.0, 0.05, 0.62), (0, 1.015, 0), top, OAK_ if ttint is None else ttint, soft=0.008); f(p); p.box((4.0, 0.09, 0.05), (0, 0.045, 0.26), 'plain', DARK, soft=0.0)
		return f
	return w
def panels(p, page='slats', tint=WAL, n=5, inner=None, k=1.0): p.box((3.98, 0.95, 0.50), (0, 0.515, 0.02), page, tint, soft=0.006, k=k); [(p.box((4.0 / n - 0.14, 0.66, 0.02), (-2 + 4.0 / n * (i + 0.5), 0.53, 0.275), page, np.array(tint) * 1.35 if inner is None else inner, soft=0.014, k=k)) for i in range(n)]
def glassy(p, fill, y0=0.40, y1=0.98, c=lin(1.0, 0.86, 0.62)):
	"""A counter one can look into, lit from inside; fill(x, y, i) lays what is on its two boards."""
	p.box((3.98, y0, 0.50), (0, y0 / 2, 0.02), 'slats', WAL, soft=0.006); p.box((3.98, y1 - y0, 0.02), (0, (y0 + y1) / 2, -0.23), 'plain', (0.62, 0.58, 0.50), soft=0.0); [p.box((3.98, 0.02, 0.46), (0, y, 0.02), 'chrome', STEEL_, soft=0.002) for y in (y0, (y0 + y1) / 2)]; [p.box((0.025, y1 - y0, 0.03), (-1.99 + 0.995 * i, (y0 + y1) / 2, 0.255), 'brass', (1, 1, 1), soft=0.004) for i in range(5)]; p.box((3.9, 0.012, 0.03), (0, y1 - 0.012, 0.20), 'glow', c, soft=0.0, gloss=GLOW + 0.5)
	[fill(-1.82 + 0.28 * i, y, i + j * 5) for j, y in enumerate((y0 + 0.01, (y0 + y1) / 2 + 0.01)) for i in range(14)]
def till_(p, x=-0.4, k=0.95): p.thing('till', (x, 1.04, 0.0), 180, k=k)
@desk('books')
def _f(p): panels(p); till_(p); [p.thing(n, (x, 1.04, 0.05), a, k=k) for n, x, a, k in (('books_a', -1.55, 20, 1.0), ('books_b', -1.05, -20, 1.0), ('books_a', 1.0, 70, 1.1), ('books_b', 1.6, 10, 1.1))]; lampshade(p, 0.30, 1.04, -0.05, 'brass_vase_a', 0.60, lin(0.16, 0.42, 0.30), 0.14, 0.14); cat(p, (0.62, 1.04, 0.05), 24, 0.9, 1)
@desk('jars')
def _f(p): panels(p, n=8); till_(p); candy_jars(p, (-1.8, -1.62, -1.44, -1.26, -1.08), 1.04, 0.0); candy_jars(p, (0.75, 0.93, 1.11, 1.29, 1.47, 1.65), 1.04, 0.0, 2); p.lathe([(0.12, 0), (0.12, 0.02), (0.02, 0.04), (0.015, 0.34), (0, 0.35)], (0.25, 1.04, 0), 'brass', (1, 1, 1), 16); p.tube([(0.03, 1.36, 0), (0.47, 1.36, 0)], 0.009, 'brass', (1, 1, 1), 7); [(p.lathe([(0, -0.02), (0.08, 0), (0.075, 0)], (x, 1.16, 0), 'brass', (1, 1, 1), 16), [p.tube([(x, 1.36, 0), (x + 0.07 * S(a), 1.16, 0.07 * C(a))], 0.002, 'brass', (1, 1, 1), 3) for a in (0, 120, 240)]) for x in (0.05, 0.45)]
@desk('boxes', top='paint', ttint=lin(0.86, 0.84, 0.80))
def _f(p): panels(p, 'paint', lin(0.24, 0.42, 0.50), 4, lin(0.30, 0.50, 0.58)); till_(p); [carton(p, (x, 1.04, 0.0), s, a) for x, s, a in ((-1.6, (0.44, 0.26, 0.34), 8), (-1.62, (0.0001, 0.0001, 0.0001), 0), (1.1, (0.40, 0.20, 0.32), -6), (1.62, (0.32, 0.30, 0.30), 4))]; carton(p, (-1.55, 1.30, 0.0), (0.30, 0.18, 0.26), -10); [pair(p, x, 1.04, 0.05, 20, c=c) for x, c in ((0.35, (0.55, 0.16, 0.12)), (0.62, (0.16, 0.30, 0.42)))]
@desk('kitchen', top='chrome', ttint=STEEL_)
def _f(p): p.box((3.98, 0.95, 0.50), (0, 0.515, 0.02), 'tiles_wall', lin(0.80, 0.24, 0.18), soft=0.004, k=1.0); p.box((3.98, 0.12, 0.51), (0, 0.55, 0.02), 'tiles_wall', CREAM, soft=0.004, k=1.0); till_(p); [plates(p, x, 1.04, 0.0, 12, 0.12) for x in (-1.75, 0.35)]; [bottle(p, x, 1.04, 0.10, 0.03, 0.19, c) for x, c in ((-1.45, RED), (-1.36, SUN), (1.65, RED), (1.74, SUN))]; [p.lathe([(0.075, 0), (0.085, 0.07), (0.078, 0.07), (0.06, 0.012), (0, 0.01)], (x, 1.04, 0.05), 'plain', (CREAM, TEAL)[i % 2], 16, gloss=0.2) for i, x in enumerate((-1.1, -0.9, 0.7, 0.92))]; full(p, ['bun'], (1.28, 1.04, 0), 0, 0, 8, 2, 0.75, None, (0.46, 0.10, 0.34)); p.tube([(-2.0, 1.62, -0.05), (2.0, 1.62, -0.05)], 0.0001, 'plain', DARK, 3)
@desk('green')
def _f(p): panels(p, 'planks_rough', lin(0.80, 0.72, 0.60), 5, lin(0.76, 0.68, 0.54)); till_(p); p.plain = 1; [(zinc(p, (x, 1.04, 0), 0.10, 0.20), bunch(p, k, (x, 1.18, 0), 5, q, 0.11)) for x, k, q in ((-1.65, 'gazania_a', 0.95), (-1.25, 'heather_a', 0.95), (0.55, 'gazania_b', 0.95), (1.55, 'heather_b', 0.95))]; p.box((0.62, 0.10, 0.10), (1.05, 1.09, 0.05), 'newspaper', (1, 1, 1), soft=0.03); p.thing('plant_small', (0.18, 1.04, 0.0), 0, k=0.8)
@desk('clothes')
def _f(p): panels(p, 'slats', lin(0.46, 0.30, 0.22)); till_(p); hat(p, (-1.55, 1.04, 0), 'top', NIGHT, RED, 1.0); hat(p, (0.55, 1.04, 0), 'sun', SUN, RED, 1.0); [p.box((0.36 - 0.02 * i, 0.05, 0.28), (1.35, 1.065 + 0.052 * i, 0), 'knit', GAY[i], soft=0.018, k=2.5) for i in range(5)]; stand(p, -1.05, 1.04, 0.0, 0.07, 0.26); hat(p, (-1.05, 1.30, 0), 'beret', RED, RED, 0.9)
@desk('gallery', top='marble', ttint=(0.93, 0.92, 0.90))
def _f(p): p.box((3.98, 0.95, 0.50), (0, 0.515, 0.02), 'paint', lin(0.94, 0.93, 0.90), soft=0.008); p.thing('laptop', (-0.45, 1.04, 0.0), 180, k=1.0); p.thing('vase_a', (-1.5, 1.04, 0), 0, k=1.1); [p.box((0.22, 0.012, 0.30), (0.45 + 0.02 * i, 1.046 + 0.013 * i, 0), 'canvas', GAY[i], yaw=5 * i, soft=0.0) for i in range(6)]; p.thing('horse', (1.35, 1.04, 0), 80, k=min(0.40 / size('horse')[1], 1.0))
@desk('laundry', top='paint', ttint=CREAM)
def _f(p): panels(p, 'paint', lin(0.20, 0.46, 0.60), 4, lin(0.92, 0.94, 0.95)); till_(p); [[p.box((0.38 - 0.02 * i, 0.055, 0.30), (x, 1.068 + 0.056 * i, 0), 'knit', c[i % len(c)], soft=0.02, k=2.0) for i in range(5)] for x, c in ((-1.6, (CREAM, TEAL)), (0.65, (PINK, SUN, CREAM)))]; p.thing('basket_b', (1.45, 1.04, 0), 10, k=0.8); [p.ball((1.35 + 0.1 * i, 1.24, 0.02), 0.085, 'crumpled', (RED, SUN, CREAM)[i], 9, 7, 0.8) for i in range(3)]
@desk('fine', top='marble', ttint=(0.62, 0.34, 0.26))
def _f(p): panels(p, 'slats', WAL, 4); [p.box((0.10, 0.98, 0.10), (-2 + 1.0 * i, 0.49, 0.27), 'gold', (1, 0.85, 0.5), soft=0.02) for i in range(5)]; lampshade(p, -1.5, 1.04, 0, 'brass_vase_a', 0.60, lin(0.16, 0.42, 0.30), 0.14, 0.14); lampshade(p, 1.5, 1.04, 0, 'brass_vase_a', 0.60, lin(0.16, 0.42, 0.30), 0.14, 0.14); p.lathe([(0.06, 0), (0.065, 0.02), (0.05, 0.05), (0.01, 0.062), (0, 0.075)], (0.35, 1.04, 0.10), 'brass', (1, 1, 1), 18); p.box((0.40, 0.03, 0.28), (-0.35, 1.055, 0.05), 'canvas', (0.92, 0.90, 0.84), soft=0.004); p.thing('goblet', (0.85, 1.04, 0), 0, k=1.0)
@desk('workshop', top='planks_worn', ttint=(0.95, 0.80, 0.62))
def _f(p): panels(p, 'planks_rough', lin(0.74, 0.60, 0.44), 5, lin(0.70, 0.56, 0.40)); till_(p); p.thing('toolbox', (-1.55, 1.04, 0), 8, k=0.95); [jar(p, 0.40 + 0.13 * i, 1.04, 0.0, 0.05, 0.15, 'gravel', (1, 1, 1), 'plain', (RED, SUN, TEAL)[i % 3]) for i in range(4)]; paints(p, 1.30, 1.04, 0, 1.0); ring(p, (1.75, 1.10, 0), 0.12, 0.03, 'rope', (1, 1, 1), 7, 20, 'y')
@desk('music')
def _f(p): panels(p); till_(p); horn(p, (-1.55, 1.04, 0), 10, 0.85); [sleeve(p, n, (0.55 + 0.34 * i, 1.20, 0.02), 0.30, 0, -12) for i, n in enumerate(('round_duck', 'round_smile', 'round_cheese'))]; p.thing('boombox', (1.72, 1.04, 0), 0, k=0.0001)
@desk('bakery', top='marble', ttint=(0.93, 0.91, 0.87))
def _f(p):
	Pa = ['pastry_a', 'pastry_b', 'pastry_c', 'croissant', 'bun', 'cookie_a', 'carrot_cake', 'choc_cake']; glassy(p, lambda x, y, i: (p.lathe([(0.10, 0), (0.12, 0.012), (0, 0.010)], (x, y, 0.06), 'plain', CREAM, 14, gloss=0.2), [p.thing(Pa[(i + i // 14) % 8], (x + 0.05 * (q - 1), y + 0.012 + 0.03 * (q == 1), 0.06 + 0.03 * (q % 2)), q * 70, k=min(0.13 / size(Pa[(i + i // 14) % 8])[0], 1.0)) for q in range(3)])); till_(p); [(stand(p, x, 1.04, 0, 0.15, 0.14), p.thing(k, (x, 1.185, 0), 0, k=0.26 / size(k)[0])) for x, k in ((-1.55, 'choc_cake'), (0.55, 'carrot_cake'))]; full(p, ['croissant'], (1.35, 1.04, 0), 0, 8, 8, 2, 0.9, None, (0.55, 0.11, 0.34))
@desk('curios')
def _f(p): panels(p, 'slats', lin(0.36, 0.22, 0.14)); till_(p); [p.thing(n, (x, 1.04, 0), a, k=k) for n, x, a, k in (('clock_mantel', -1.65, 0, 0.9), ('lantern_diya', -1.2, 0, 1.0), ('griffin', 0.4, 10, 0.17), ('teapot', 0.8, 30, 1.2), ('camera_old', 1.2, -10, 1.2), ('brass_vase_b', 1.65, 0, 0.8))]
@desk('fish', top='chrome', ttint=STEEL_)
def _f(p): p.box((3.98, 0.95, 0.50), (0, 0.515, 0.02), 'tiles_wall', lin(0.12, 0.40, 0.58), soft=0.004, k=1.0); till_(p); p.box((1.2, 0.10, 0.46), (-1.35, 1.07, 0.02), 'ice', (0.90, 0.96, 1.0), soft=0.03, k=2.0); [fish(p, (-1.8 + 0.18 * i, 1.13, 0.02), 0.34, ((0.62, 0.70, 0.78), (0.95, 0.52, 0.42))[i % 2], 85) for i in range(6)]; crab(p, (0.55, 1.04, 0.05), 20, 1.3); p.box((0.9, 0.10, 0.46), (1.4, 1.07, 0.02), 'ice', (0.90, 0.96, 1.0), soft=0.03, k=2.0); fish(p, (1.4, 1.14, 0.05), 0.72, (0.55, 0.66, 0.78), 0)
@desk('barber', top='marble', ttint=(0.92, 0.91, 0.88))
def _f(p): panels(p, 'slats', WAL); till_(p); [bottle(p, -1.75 + 0.10 * i, 1.04, 0.0, 0.032, 0.18 + 0.03 * (i % 3), (lin(0.10, 0.45, 0.55), lin(0.80, 0.55, 0.15), RED, PINK)[i % 4]) for i in range(8)]; p.lathe([(0.05, 0), (0.055, 0.02), (0.05, 0.40), (0.055, 0.42), (0.03, 0.46), (0, 0.48)], (0.45, 1.04, 0), 'stripes', (1, 1, 1), 16, k=6.0, gloss=0.2); [spectacles(p, (0.85 + 0.20 * i, 1.04, 0.05), 0, 1.3, (DARK, RED, TEAL, SUN)[i % 4]) for i in range(5)]
@desk('wool')
def _f(p): panels(p, 'slats', OAK_, 5, lin(0.86, 0.70, 0.52)); till_(p); [yarn(p, (x, 1.04 + r, 0), r, c) for x, r, c in ((-1.7, 0.13, RED), (-1.42, 0.10, SUN), (-1.20, 0.08, TEAL), (0.5, 0.12, PINK), (0.76, 0.09, MINT))]; _sheep(p, (1.4, 1.04, 0), 0.62, -14)
@desk('toys', top='paint', ttint=SUN)
def _f(p): panels(p, 'paint', lin(0.86, 0.28, 0.22), 5, CREAM); till_(p); bear(p, (-1.55, 1.04, 0), 1.2, yaw=10); robot(p, (0.5, 1.04, 0), 1.1, TEAL, up=1); [duck(p, (0.9 + 0.17 * i, 1.04, 0.0), 20 - 10 * i, 0.9) for i in range(4)]; [balloon(p, x, y, 0, c, 0.12) for x, y, c in ((1.70, 1.72, RED), (1.84, 1.55, BLUE))]
@desk('pets', top='paint', ttint=lin(0.90, 0.88, 0.82))
def _f(p): panels(p, 'paint', lin(0.22, 0.50, 0.42), 5, lin(0.86, 0.92, 0.84)); till_(p); p.lathe([(0.10, 0), (0.17, 0.06), (0.18, 0.14), (0.12, 0.24), (0.13, 0.25)], (-1.5, 1.04, 0), 'plain', lin(0.45, 0.78, 0.90), 22, gloss=GLOW + 0.06); fish(p, (-1.5, 1.17, 0.19), 0.12, ORANGE, 0, 0); [p.lathe([(0.075, 0), (0.095, 0.05), (0.085, 0.055), (0.07, 0.015), (0, 0.012)], (0.45 + 0.22 * i, 1.04, 0.05), 'plain', GAY[i], 16, gloss=0.2) for i in range(4)]; cat(p, (1.55, 1.04, 0), -20, 1.05, 2)


# ---- what stands about: 2 m wide each, at most 2 m high. a: nearer the window, b: further in ----------------------------------------------------------------------
def isle(name): return room('isle_' + name)
def table(p, w=1.5, d=0.7, h=0.76, tint=OAK_, page='slats', x=0.0): p.box((w, 0.045, d), (x, h - 0.022, 0), page, tint, soft=0.008); [p.box((0.06, h - 0.045, 0.06), (x + s * (w / 2 - 0.08), (h - 0.045) / 2, z * (d / 2 - 0.08)), page, np.array(tint) * 0.9, soft=0.006, turn=True) for s in (-1, 1) for z in (-1, 1)]
def bistro(p, x=0.0, cloth=RED): p.lathe([(0.24, 0), (0.22, 0.02), (0.03, 0.05), (0.025, 0.70), (0.05, 0.73)], (x, 0, 0), 'iron', (0.30, 0.32, 0.34), 18); p.lathe([(0.40, 0.70), (0.42, 0.73), (0.42, 0.755), (0, 0.757)], (x, 0, 0), 'marble', (0.95, 0.94, 0.90), 30); cups(p, x - 0.22, x + 0.22, 0.757, 0.05, 2); [p.thing('chair_p', (x + s * 0.66, 0, 0.0), -s * 82, k=0.95) for s in (-1, 1)]; p.lathe([(0.03, 0), (0.035, 0.08), (0, 0.08)], (x, 0.757, -0.08), 'plain', CREAM, 10); p.thing('gazania_a', (x, 0.82, -0.08), 0, k=0.45)
@isle('books_a')
def _f(p): table(p, 1.7, 0.75); [p.thing(n, (x, 0.76, z), a, k=k) for n, x, z, a, k in (('books_a', -0.62, 0.1, 10, 1.1), ('books_b', -0.20, 0.05, 60, 1.1), ('books_a', 0.25, 0.1, -30, 1.1), ('books_b', 0.65, 0.05, 20, 1.1), ('books_a', -0.42, -0.15, 100, 1.0))]; p.board('say_new', (0.05, 1.12, -0.10), 0.40, 0.24, pitch=-6, frame=('slats', WAL), k=0.02); p.tube([(0.05, 0.76, -0.12), (0.05, 1.02, -0.11)], 0.008, 'slats', WAL, 5)
@isle('books_b')
def _f(p): p.thing('armchair', (-0.35, 0, 0), 22, k=0.95); p.lathe([(0.16, 0), (0.15, 0.02), (0.02, 0.05), (0.014, 1.50)], (0.50, 0, -0.1), 'brass', (1, 1, 1), 18); p.lathe([(0.22, 0), (0.13, 0.26)], (0.50, 1.42, -0.1), 'linen', CREAM, 24, gloss=GLOW + 0.30); p.thing('books_a', (0.62, 0, 0.15), 30, k=1.2); cat(p, (-0.33, 0.44, 0.12), 20, 1.0, 1)
@isle('jars_a')
def _f(p): p.thing('wine_barrel', (-0.45, 0, 0), 0, k=0.8); y = size('wine_barrel')[1] * 0.8; candy_jars(p, (-0.62, -0.45, -0.28), y, 0.05); [(p.lathe([(0.20, 0), (0.24, 0.10), (0.23, 0.36), (0.25, 0.40), (0.22, 0.41), (0, 0.36)], (x, 0, z), 'hessian', (1, 1, 1), 18, k=2.0), p.ball((x, 0.34, z), 0.20, 'crumpled', c, 14, 8, 0.5, k=5.0)) for x, z, c in ((0.22, 0.05, lin(0.70, 0.45, 0.25)), (0.72, 0.0, lin(0.60, 0.66, 0.35)))]
@isle('jars_b')
def _f(p): table(p, 1.2, 0.6, 0.80, WAL); [(p.lathe([(r, 0), (r, 0.02), (0.02, 0.03), (0.015, 0.20)], (0, 0.80 + 0.20 * i, 0), 'brass', (1, 1, 1), 22), [p.ball((r * 0.75 * S(a), 0.86 + 0.20 * i, r * 0.75 * C(a)), 0.038, 'plain', GAY[(a // 40 + i) % 8], 9, 7, gloss=0.15) for a in range(0, 360, 40)]) for i, r in enumerate((0.30, 0.22, 0.14))]; [lolly(p, x, 0.80, 0.0, 0.09, 0.34, c) for x, c in ((-0.48, RED), (0.48, TEAL))]
@isle('boxes_a')
def _f(p): p.box((1.5, 0.45, 0.45), (0, 0.225, 0), 'velvet', lin(0.20, 0.42, 0.42), soft=0.04); [pair(p, x, 0.45, 0.05, a, c=c, high=h) for x, a, c, h in ((-0.55, 20, (0.55, 0.16, 0.12), 0), (-0.18, -10, (0.16, 0.16, 0.18), 0.10), (0.20, 14, (0.72, 0.48, 0.22), 0), (0.56, -16, (0.16, 0.34, 0.46), 0.08))]
@isle('boxes_b')
def _f(p): p.thing('trolley', (-0.35, 0, 0), 14, k=0.9); [carton(p, (0.50, 0.0 + y, 0.0), s, a) for y, s, a in ((0.0, (0.55, 0.40, 0.45), 6), (0.40, (0.42, 0.30, 0.36), -12), (0.70, (0.30, 0.20, 0.26), 20))]
@isle('kitchen_a')
def _f(p): bistro(p)
@isle('kitchen_b')
def _f(p): table(p, 1.2, 0.7, 0.75, lin(0.74, 0.40, 0.30)); [noodles(p, (x, 0.75, 0.05), 0.9) for x in (-0.3, 0.3)]; [p.thing('stool_round', (x, 0, 0.45), 0, k=0.9) for x in (-0.35, 0.35)]; bottle(p, 0.0, 0.75, -0.1, 0.03, 0.18, RED)
@isle('green_a')
def _f(p): p.plain = 1; [(pot_(p, x, z, r, c), p.thing(k, (x, r * 1.35, z), a, k=q)) for x, z, r, c, k, a, q in ((-0.55, 0.0, 0.24, (0.86, 0.42, 0.26), 'plant_tall', 0, 1.25), (0.10, 0.12, 0.20, (0.86, 0.80, 0.70), 'plant_bush', 40, 0.95), (0.62, -0.05, 0.22, (0.40, 0.55, 0.58), 'pachira', 0, 1.0))]
@isle('green_b')
def _f(p): p.plain = 1; table(p, 1.5, 0.6, 0.62, lin(0.50, 0.58, 0.48)); [(zinc(p, (x, 0.62, 0), 0.11, 0.24), bunch(p, k, (x, 0.80, 0), 5, 0.95, 0.12)) for x, k in ((-0.55, 'gazania_a'), (-0.18, 'heather_a'), (0.20, 'anthurium_a'), (0.56, 'gazania_c'))]; [(zinc(p, (x, 0, 0.2), 0.14, 0.30, (0.6, 0.8, 0.8)), bunch(p, k, (x, 0.24, 0.2), 5, 1.1, 0.14)) for x, k in ((-0.35, 'periwinkle_a'), (0.35, 'gazania_b'))]
@isle('clothes_a')
def _f(p):
	[p.tube([(s * 0.75, 0.02, -0.25), (s * 0.75, 0.10, 0), (s * 0.75, 0.02, 0.25)], 0.016, 'chrome', CHROME, 7) for s in (-1, 1)]; p.tube([(-0.75, 0.10, 0), (-0.75, 1.55, 0), (0.75, 1.55, 0), (0.75, 0.10, 0)], 0.016, 'chrome', CHROME, 8); D = p.dice; a = -0.66
	while a < 0.66: c = (lin(0.70, 0.18, 0.16), lin(0.16, 0.26, 0.45), lin(0.82, 0.70, 0.48), lin(0.20, 0.40, 0.34), lin(0.55, 0.32, 0.52), CREAM, lin(0.86, 0.52, 0.22))[int(D.integers(7))]; h = D.uniform(0.75, 1.05); p.taper((0.08, 0.46), (0.06, 0.40), h, (a, 1.42 - h, 0), ('velvet', 'knit', 'linen')[int(D.integers(3))], c, k=2.0); p.tube([(a, 1.42, 0), (a, 1.565, 0)], 0.004, 'chrome', CHROME, 4); a += 0.085
@isle('clothes_b')
def _f(p): dummy(p, -0.45, 0, 'linen', CREAM, 0, 1.05, coat=('velvet', lin(0.52, 0.12, 0.18))); dummy(p, 0.45, 0, 'linen', CREAM, 0, 1.0, coat=('knit', lin(0.24, 0.42, 0.40))); hat(p, (-0.45, 1.65, 0), 'top', NIGHT, RED, 0.9); p.box((0.55, 0.42, 0.42), (0.0, 0.21, 0.20), 'velvet', lin(0.70, 0.50, 0.30), soft=0.04)
@isle('gallery_a')
def _f(p): cube(p, 0, 0, 0.50, 0.90, 0.50, 'paint', (0.94, 0.93, 0.90)); p.thing('horse', (0, 0.90, 0), 70, k=min(0.72 / size('horse')[1], 1.2))
@isle('gallery_b')
def _f(p): p.box((1.4, 0.10, 0.50), (0, 0.42, 0), 'slats', OAK_, soft=0.02); [p.box((0.08, 0.38, 0.44), (s * 0.55, 0.19, 0), 'slats', OAK_, soft=0.01) for s in (-1, 1)]
@isle('laundry_a')
def _f(p): p.box((1.5, 0.06, 0.45), (0, 0.44, 0), 'paint', ORANGE, soft=0.02, gloss=0.3); [p.tube([(s * 0.6, 0.41, 0), (s * 0.6, 0.02, 0.18)], 0.018, 'chrome', CHROME, 7) for s in (-1, 1)]; [p.tube([(s * 0.6, 0.41, 0), (s * 0.6, 0.02, -0.18)], 0.018, 'chrome', CHROME, 7) for s in (-1, 1)]; p.thing('basket_b', (0.45, 0.47, 0), 10, k=0.8); [p.ball((0.38 + 0.08 * i, 0.68, 0.02), 0.08, 'crumpled', (RED, SUN, CREAM)[i], 9, 7, 0.8) for i in range(3)]; p.box((0.22, 0.012, 0.28), (-0.4, 0.477, 0), 'newspaper', (1, 1, 1), yaw=14, soft=0.0)
@isle('laundry_b')
def _f(p): [p.tube([(s * 0.8, 0, 0), (s * 0.8, 1.7, 0)], 0.016, 'chrome', CHROME, 8) for s in (-1, 1)]; p.tube([(-0.8, 1.7, 0), (0.8, 1.7, 0)], 0.012, 'chrome', CHROME, 7); shirt(p, -0.42, 1.69, 0.95, RED); trousers(p, 0.10, 1.69, 0.95, lin(0.25, 0.35, 0.55)); shirt(p, 0.52, 1.69, 0.8, SUN)
@isle('fine_a')
def _f(p): [p.thing('chair_g', (x, 0, 0), a, k=0.98) for x, a in ((-0.55, 40), (0.55, -40))]; p.lathe([(0.20, 0), (0.18, 0.03), (0.03, 0.06), (0.03, 0.56), (0.28, 0.58), (0.28, 0.61), (0, 0.61)], (0, 0, 0), 'gold', (1, 0.85, 0.5), 22); p.thing('brass_vase_a', (0, 0.61, 0), 0, k=0.6); p.thing('gazania_a', (0, 0.86, 0), 0, k=0.9)
@isle('fine_b')
def _f(p): [p.lathe([(0.17, 0), (0.15, 0.03), (0.02, 0.06), (0.02, 0.92), (0.045, 0.95), (0, 0.99)], (x, 0, 0), 'gold', (1, 0.85, 0.5), 18) for x in (-0.9, 0.0, 0.9)]; [p.tube([(a + 0.9 * t, 0.88 - 0.9 * t * (1 - t), 0) for t in np.linspace(0, 1, 11)], 0.020, 'velvet', RED, 8) for a in (-0.9, 0.0)]
@isle('workshop_a')
def _f(p): cycle(p, (0, 0, 0), 0.95, lin(0.86, 0.30, 0.16))
@isle('workshop_b')
def _f(p): p.thing('tool_cart', (-0.40, 0, 0), 20, k=0.95); p.thing('drum', (0.50, 0, 0), 0, k=0.85); y = size('drum')[1] * 0.85; p.thing('tyre', (0.50, y, 0), 0, 90, 0, k=0.0001); paints(p, 0.46, y, 0, 1.0)
@isle('music_a')
def _f(p): [p.box((0.72, 0.42, 0.42), (x, 0.70, 0), 'slats', OAK_, soft=0.008) for x in (-0.42, 0.42)]; [[p.board(('round_duck', 'round_smile', 'round_cheese', 'round_boots', 'round_snail')[(i + j) % 5], (x - 0.18 + 0.36 * j, 0.98 + 0.0 * i, 0.12 - 0.10 * i), 0.31, 0.31, 0, -12, 0, 0.006, back='cardboard', btint=(1, 1, 1)) for i in range(3) for j in range(2)] for x in (-0.42, 0.42)]; [p.box((0.05, 0.50, 0.05), (x, 0.25, z), 'slats', OAK_, soft=0.004) for x in (-0.74, -0.1, 0.1, 0.74) for z in (-0.17, 0.17)]
@isle('music_b')
def _f(p): p.thing('stool_round', (-0.45, 0, 0), 0, k=0.9); guitar(p, (-0.40, 0.0, 0.25), 10, 6, -10, 1.9); [p.tube([(0.45 + 0.28 * S(a), 0, 0.28 * C(a)), (0.45, 0.62, 0)], 0.010, 'chrome', CHROME, 6) for a in (0, 120, 240)]; p.tube([(0.45, 0.62, 0), (0.45, 1.20, 0)], 0.010, 'chrome', CHROME, 6); p.box((0.46, 0.32, 0.012), (0.45, 1.30, 0), 'plain', DARK, pitch=-14, soft=0.0); p.box((0.40, 0.28, 0.004), (0.45, 1.305, 0.010), 'notes', (1, 1, 1), pitch=-14, soft=0.0, k=2.5)
@isle('bakery_a')
def _f(p): bistro(p)
@isle('bakery_b')
def _f(p): p.thing('wine_barrel', (0.0, 0, 0), 0, k=0.75); y = size('wine_barrel')[1] * 0.75; p.lathe([(0.45, 0), (0.45, 0.03), (0, 0.032)], (0, y, 0), 'slats', OAK_, 28); cups(p, -0.25, 0.25, y + 0.03, 0.05, 3); [p.thing('stool_c', (s * 0.70, 0, 0.05), -s * 80, k=0.9) for s in (-1, 1)]
@isle('curios_a')
def _f(p): p.thing('chest', (-0.25, 0, 0), 14, k=0.75); y = 0.45; p.thing('horse_head', (0, 0, 0), 0, k=0.0001); p.thing('griffin', (0.62, 0, 0.0), -20, k=0.42); p.thing('candles_a', (-0.30, 0.46, 0.0), 0, k=0.9)
@isle('curios_b')
def _f(p): p.thing('rocking', (-0.35, 0, 0), 24, k=0.95); (p.thing('nightstand', (0.50, 0, 0), 0, k=0.9), lampshade(p, 0.50, size('nightstand')[1] * 0.9, 0, 'brass_vase_b', 0.7, SUN, 0.16, 0.18))
@isle('fish_a')
def _f(p): [(p.thing('barrel_a', (x, 0, 0), a, k=0.72), p.ball((x, size('barrel_a')[1] * 0.72 - 0.02, 0), 0.20, 'ice', (0.9, 0.96, 1), 14, 8, 0.4, k=2.0), [fish(p, (x + 0.08 * S(q), size('barrel_a')[1] * 0.72 + 0.10, 0.08 * C(q)), 0.30, (0.62, 0.70, 0.78), q, 40) for q in (0, 100, 220)]) for x, a in ((-0.45, 0), (0.45, 60))]
@isle('fish_b')
def _f(p): [box_of(p, (x, y, 0), a, 0, (0.60, 0.17, 0.42), (0.50, 0.72, 0.85), 'paint') for x, y, a in ((-0.35, 0.0, 4), (-0.33, 0.175, -3), (-0.36, 0.35, 2), (0.42, 0.0, -6), (0.40, 0.175, 5))]; netheap(p, (-0.35, 0.52, 0), 0.26, 0.22); p.thing('buoy', (0.42, 0.36, 0), 0, k=min(0.55 / size('buoy')[1], 1.0))
@isle('barber_a')
def _f(p): p.thing('barber', (0, 0, 0), 24, k=1.0)
@isle('barber_b')
def _f(p): [p.thing('chair_w', (x, 0, 0), 0, k=0.95) for x in (-0.62, 0.0, 0.62)]; p.box((0.24, 0.01, 0.30), (0.0, 0.47, 0.05), 'newspaper', (1, 1, 1), yaw=20, soft=0.0)
@isle('wool_a')
def _f(p): p.thing('basket_b', (-0.45, 0, 0), 0, k=1.3); D = p.dice; [yarn(p, (-0.45 + D.uniform(-0.18, 0.18), 0.36 + 0.09 * (i % 3), D.uniform(-0.14, 0.14)), 0.10, GAY[i % 8]) for i in range(9)]; _sheep(p, (0.45, 0, 0), 1.25, -20)
@isle('wool_b')
def _f(p): p.thing('spinning_wheel', (0.1, 0, 0), 24, k=0.95); yarn(p, (-0.62, 0.13, 0.1), 0.13, RED)
@isle('toys_a')
def _f(p): bear(p, (-0.45, 0, 0), 3.4, yaw=14); [block(p, (0.35 + 0.24 * (i % 3), 0.24 * (i // 3), 0.0), 0.23, GAY[i % 8], 6 * i) for i in range(5)]
@isle('toys_b')
def _f(p): rocket(p, (-0.45, 0, 0), 1.5, RED); p.ball((0.35, 0.26, 0.0), 0.26, 'stripes', (1, 1, 1), 22, 15, gloss=0.2, k=1.5, roll=24); [balloon(p, x, y, -0.1, c, 0.14) for x, y, c in ((0.55, 1.55, SUN), (0.78, 1.36, TEAL), (0.66, 1.80, PINK))]
@isle('pets_a')
def _f(p): p.lathe([(0.48, 0), (0.50, 0.06), (0.48, 0.18), (0.42, 0.20), (0.36, 0.10), (0, 0.09)], (-0.35, 0, 0), 'velvet', lin(0.70, 0.30, 0.26), 26, k=1.5); cat(p, (-0.35, 0.10, 0.02), 24, 1.5, 0); [p.thing('sack', (0.55, 0, 0.0), 10, k=0.9) for _ in (0,)]; [p.lathe([(0.075, 0), (0.095, 0.05), (0.085, 0.055), (0.07, 0.015), (0, 0.012)], (0.05 + 0.2 * i, 0, 0.25), 'plain', (RED, TEAL)[i], 16, gloss=0.2) for i in range(2)]
@isle('pets_b')
def _f(p):		# up here one is the king of the shop
	p.lathe([(0.32, 0), (0.32, 0.05), (0, 0.05)], (0, 0, 0), 'velvet', TEAL, 24); p.tube([(0, 0.05, 0), (0, 1.55, 0)], 0.055, 'rope', (1, 1, 1), 14, k=2.0); [p.lathe([(r, 0), (r, 0.05), (0, 0.05)], (x, y, 0), 'velvet', TEAL, 22) for x, y, r in ((-0.22, 0.75, 0.24), (0.20, 1.15, 0.22), (0, 1.55, 0.26))]; cat(p, (0.0, 1.60, 0), 10, 1.1, 1); cat(p, (-0.25, 0.80, 0), -30, 1.0, 3)


# ---- lamps: 1 m wide, hung so that the light is 0.75 m below the top of the picture (2 m) ----------------------------------------------------------------------------
def lamp_(name): return room('lamp_' + name)
def cord(p, y=0.75): p.tube([(0, y, 0), (0, 2.0, 0)], 0.006, 'plain', DARK, 5)
@lamp_('tin')
def _f(p): cord(p, 0.90); bulb(p, 0, 0.70, 0, lin(0.14, 0.34, 0.28), 0.21); p.light((0, 0.72, 0.0), 0.055)
@lamp_('ball')
def _f(p): cord(p, 0.90); p.ball((0, 0.74, 0), 0.17, 'glow_white', (1.0, 0.93, 0.80), 22, 16, 1.0, GLOW + 0.5); p.lathe([(0.05, 0), (0.05, 0.05), (0, 0.06)], (0, 0.89, 0), 'brass', (1, 1, 1), 14)
@lamp_('straw')
def _f(p): cord(p, 0.96); p.lathe([(0.30, 0), (0.26, 0.12), (0.12, 0.25), (0.03, 0.27)], (0, 0.66, 0), 'wicker', (1.0, 0.86, 0.62), 26, k=2.0); p.light((0, 0.70, 0.0), 0.06)
@lamp_('paper')
def _f(p): cord(p, 0.94); lantern_paper(p, 0, 0.60, 0, (1.0, 0.92, 0.78), 0.22, 0.95)
@lamp_('crown')
def _f(p): cord(p, 1.10); p.thing('chandelier', (0, 0.62, 0), 0, k=1.0); [p.light((0.29 * S(a), 0.90, 0.29 * C(a)), 0.024) for a in range(30, 390, 60)]
@lamp_('factory')
def _f(p): cord(p, 1.0); p.thing('lamp_factory', (0, 0.62, 0), 0, k=min(0.42 / size('lamp_factory')[1], 1.0)); p.light((0, 0.66, 0.05), 0.05)
@lamp_('shade')
def _f(p): cord(p, 0.95); p.lathe([(0.24, 0), (0.17, 0.24)], (0, 0.62, 0), 'linen', lin(0.86, 0.40, 0.34), 26, k=2.0, gloss=GLOW + 0.25); [ring(p, (0, y, 0), r, 0.005, 'cloth', (0.9, 0.8, 0.6), 4, 26, 'y') for y, r in ((0.62, 0.24), (0.86, 0.17))]
@lamp_('bulbs')
def _f(p): [(p.tube([(x, y + 0.05, 0), (x * 0.3, 2.0, 0)], 0.004, 'plain', DARK, 4), p.lathe([(0.014, 0), (0.016, 0.05)], (x, y + 0.03, 0), 'brass', (1, 1, 1), 8), p.light((x, y, 0), 0.040)) for x, y in ((-0.26, 0.86), (-0.10, 0.66), (0.08, 0.92), (0.25, 0.72))]
if __name__ == "__main__": make()
