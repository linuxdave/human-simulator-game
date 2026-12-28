"""The shops of New Nibbling one can walk into (data/city_dress/inside.json): the whole room behind an open front, twelve times. The origin is the middle of the front, on the pavement; the room goes back from there, z from 0 down to -deep.
Shelves and counters are those the photographer built (pieces_room.py), cut to the width of the room; what there is to laugh about stands in the middle. How wide and deep: .godot/city_build/houses.json."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_window import *
from pieces_yard import shirt, trousers, linen
from pieces_shore import ring, rowboat, netheap, arcade
from pieces_alley import cat, duck, drape, crown, toilet, sock, rat
from pieces_food import cheese, wheel_of, fish, box_of
from pieces_street import S, C, carton, bag
from pieces_room import wall, case, books_, table, bistro, blackboards, sign_, panels, glassy, OAK_, WAL, PALE_, STEEL_, lerp
ROOMS = {n[5:]: g.f for n, g in ALL.items() if n.startswith('room_')}; ALL.clear()
HOUSES = {h['inside'][3:]: (h['fronts'][0]['real'], h['deep']) for h in json.load(open(os.path.join(MADE, 'houses.json')))['houses'] if h['inside']}
TALL, FRONT, STOP = 3.34, -0.42, lin(0.30, 0.20, 0.14)


def put(p, what, M, lo=-9.0, hi=9.0, less=1.0, seed=''):
	"""Something of the photographer's (or a function that builds something), of which only what lies between x = lo and x = hi is wanted. less: with so many of its triangles."""
	q = Piece('room_%s%s' % (what if isinstance(what, str) else what.__name__, seed)); (ROOMS[what] if isinstance(what, str) else what)(q); g = q.g if lo < -8 and hi > 8 else between(q.g, lo, hi)
	if less < 1 and g.tris(): g = plainer(g, int(g.tris() * less))
	p.add(g, M); p.things += [(n, p.M @ M @ T, t, l, e) for n, T, t, l, e in q.things if lo - 0.08 < T[0, 3] < hi + 0.08]; return p
class Room:
	def __init__(r, p, kind, floor=('slats', OAK_, 0.7), top=('plaster_wall', (1, 1, 1), 0.4), wood=WAL, beams=0, dull=0.8):
		real, deep = HOUSES[kind]; r.p, r.real, r.w, r.b, r.wood = p, real, real / 2 - 0.33, -deep + 0.08, wood; w, b = r.w, r.b; X, Z = np.meshgrid(np.linspace(-w - 0.10, w + 0.10, int(w * 5)), np.linspace(b - 0.10, -0.298, int(-b * 2.5)))
		p.add(kit.sheet(np.stack([X, X * 0 + 0.012, Z], 2), P[floor[0]], floor[1], dull, None, floor[2])); p.add(kit.sheet(np.stack([X, X * 0 + TALL, Z[::-1]], 2), P[top[0]], top[1], 1.0, None, top[2]))
		for i in range(beams): z = b + (-0.3 - b) * (i + 0.5) / beams; p.box((w * 2 + 0.2, 0.15, 0.13), (0, TALL - 0.07, z), 'slats', wood, soft=0.01, k=0.8)
		p.box((w * 2 + 0.3, 0.27, 0.12), (0, TALL - 0.125, -0.362), 'slats', wood, soft=0.01)
		for s in (-1, 1): p.box((0.12, TALL, 0.12), (s * (real / 2 - 0.36), TALL / 2, -0.362), 'slats', wood, soft=0.01, turn=True); p.box((0.40, TALL, 0.40), (s * (w - 0.19), TALL / 2, b + 0.19), 'slats', wood, soft=0.012, turn=True); p.box((0.44, 0.16, 0.44), (s * (w - 0.19), 0.08, b + 0.19), 'slats', np.array(wood) * 0.7, soft=0.01); p.wall((0.42, TALL, 0.42), (s * (w - 0.19), TALL / 2, b + 0.19))
	def frame(r, side): return mat((0, 0, r.b)) if side == 0 else mat((side * r.w, 0, (FRONT + r.b) / 2), -90 * side)
	def half(r, side): return r.w if side == 0 else (FRONT - r.b) / 2
	def wall(r, side, what, depth=0.36, shift=0.0, less=1.0, low=None, seed='', end=()):
		"""side: 0 at the back, -1 to the left, 1 to the right, seen from the street. depth: how far its shelves stand out; low: (how far, how high) its counters do. It goes round after 8 m.
		end: the boards that close it towards the street, where it is cut: (how far, how high, page, tint)."""
		p, h, M = r.p, r.half(side), r.frame(side)
		for n in (-1, 0, 1):
			lo, hi = max(-4.0, -h - shift - 8 * n), min(4.0, h - shift - 8 * n)
			if hi - lo > 0.12: put(p, 'wall_' + what if isinstance(what, str) else what, M @ mat((shift + 8 * n, 0, 0)), lo, hi, less, '%s%d%d' % (seed, side, n))
		old = p.M; p.M = old @ M; p.wall((h * 2, TALL, depth + 0.1), (0, TALL / 2, depth / 2 - 0.05))
		if low: p.wall((h * 2, low[1], low[0]), (0, low[1] / 2, low[0] / 2))
		for d, y, page, tint in end: p.box((0.03, y, d), (side * (h - 0.015), y / 2, d / 2), page, tint, soft=0.005, turn=page == 'slats', gloss=0.4 if page == 'paint' else 1.0)
		p.M = old
	def desk(r, what, x, z, yaw=0, long=4.0, shift=0.0, less=1.0, who=0, stand=0.0):
		"""A counter, its front to +z, with somebody behind it."""
		p = r.p; h = long / 2; put(p, 'desk_' + what if isinstance(what, str) else what, mat((x, 0, z), yaw) @ mat((shift, 0, 0)), -h - shift, h - shift, less); old = p.M; p.M = old @ mat((x, 0, z), yaw); [p.box((0.03, 0.99, 0.54), (s * (h - 0.015), 0.495, 0.0), 'slats', r.wood, soft=0.004) for s in (-1, 1)]; p.wall((long, 1.04, 0.62), (0, 0.52, 0)); p.post((stand, 0, -0.78), 0, who); p.M = old
	def isle(r, what, x, z, yaw=0, k=1.0, solid=None):
		put(r.p, 'isle_' + what if isinstance(what, str) else what, mat((x, 0, z), yaw, 0, 0, k))
		if solid: r.p.wall(solid, (x, solid[1] / 2, z), yaw)
	def lamps(r, what, xs, zs, y=1.34): [put(r.p, 'lamp_' + what, mat((x, y, z))) for x in xs for z in zs]
def shop(kind, **shell):
	def w(f):
		@piece(95, 0, 'in_' + kind, rays=12, share=(0.30, 0.08))
		def g(p): p.most = 0.55; f(p, Room(p, kind, **shell))
		return f
	return w
def shiny(p, n, gloss=0.12): p.g.gloss[n:] = gloss
def carpet(p, x, z, w, d, page='rug', tint=(1, 1, 1), yaw=0): p.box((w, 0.014, d), (x, 0.018, z), page, tint, yaw=yaw, soft=0.0, k=1.0 / max(w, d))
def plinth_(p, x, z, w, h, d, tint=(0.94, 0.93, 0.90), page='paint', yaw=0): p.box((w, h, d), (x, h / 2, z), page, tint, yaw=yaw, soft=0.012); p.wall((w, h, d), (x, h / 2, z), yaw)
def rope_(p, a, b, h=0.92, post=True):
	a, b = np.array(a, float), np.array(b, float)
	if post: [p.lathe([(0.15, 0), (0.13, 0.03), (0.02, 0.06), (0.02, h), (0.045, h + 0.03), (0, h + 0.07)], (q[0], 0.012, q[1]), 'gold', (1, 0.85, 0.5), 16) for q in (a, b)]
	t = np.linspace(0, 1, 9); q = a[None] + (b - a)[None] * t[:, None]; p.tube(np.stack([q[:, 0], h - 0.04 - 0.22 * 4 * t * (1 - t), q[:, 1]], 1), 0.022, 'velvet', RED, 8)


# ---- THE BIG CHEESE ------------------------------------------------------------------------------------------------------------------------------------------
WAX = [lin(0.80, 0.10, 0.08), lin(0.97, 0.76, 0.22), lin(0.94, 0.54, 0.14), lin(0.17, 0.15, 0.16), lin(0.95, 0.89, 0.72), lin(0.62, 0.30, 0.16), lin(0.46, 0.56, 0.30)]
def rounds(q):
	wall(q, 'plaster_worn', lin(0.95, 0.84, 0.58), 'planks_dark', (1.2, 1.1, 1.0), 0.5, WAL, k=0.4); D = q.dice
	for x in (-3, -1, 1, 3):
		case(q, x, 1.97, [0.50, 1.00, 1.48, 1.94, 2.38], 0.46, 'slats', OAK_, np.array(OAK_) * 0.42, 2.80); [box_of(q, (x + u, 0.10, 0.24), 0, 0, (0.56, 0.30, 0.38), OAK_) for u in (-0.62, 0.0, 0.62)]; [wheel_of(q, (x + u + v, 0.26, 0.24), 0.12, 0.12, tint=WAX[(i + j) % 7]) for i, u in enumerate((-0.62, 0.0, 0.62)) for j, v in enumerate((-0.13, 0.13))]
		for y, room_ in zip((0.50, 1.00, 1.48, 1.94, 2.38), (0.46, 0.44, 0.42, 0.40, 0.38)):
			a = x - 0.90
			while a < x + 0.62:
				c = WAX[int(D.integers(7))]; t = D.random(); rr = D.uniform(0.13, 0.195)
				if t < 0.42: n = int(D.integers(2, 4)); h = room_ * 0.84 / n; [wheel_of(q, (a + rr + D.uniform(-0.01, 0.01), y + h * m, 0.25), rr, h * 0.97, tint=c) for m in range(n)]
				elif t < 0.76: h = D.uniform(0.12, 0.20); cheese(q, (a + rr, y, 0.25), rr, h, c, int(D.uniform(70, 150)), -145 + D.uniform(-25, 25)); ticket(q, a + rr, y + h, 0.30, w=0.09)
				else: rr = min(rr, room_ * 0.46); wheel_of(q, (a + rr, y + rr, 0.20), rr, 0.11, tint=c, tilt=90)
				a += rr * 2 + D.uniform(0.02, 0.06)
@shop('cheese', floor=('check', (0.95, 0.86, 0.66), 0.5), beams=5)
def _f(p, r):
	r.wall(0, rounds, 0.46); r.wall(-1, 'jars', 0.40, 0.4, 0.45, end=((0.40, 0.99, 'slats', WAL), (0.26, 2.74, 'slats', WAL))); r.wall(1, rounds, 0.46, seed='b', end=((0.48, 2.83, 'slats', OAK_),))
	def slab(q): glassy(q, lambda x, y, i: (cheese(q, (x, y, 0.05), 0.105, 0.09 + 0.03 * (i % 3), WAX[(i * 3) % 7], 100, -140 + 9 * (i % 5)) if i % 3 else [q.box((0.20, 0.05, 0.13), (x, y + 0.026 + 0.052 * j, 0.05), 'cheese', (1, 0.92, 0.62), yaw=4 * j, soft=0.006, k=2.0) for j in range(2)])); q.box((4.0, 0.05, 0.62), (0, 1.015, 0), 'marble', (0.95, 0.94, 0.92), soft=0.008, k=0.8); q.box((4.0, 0.09, 0.05), (0, 0.045, 0.26), 'plain', DARK, soft=0.0); q.thing('till', (-0.4, 1.04, 0.0), 180, k=0.95); cheese(q, (0.75, 1.04, 0), 0.24, 0.20, WAX[0], 70, -130); q.lathe([(0.30, 0), (0.30, 0.02), (0, 0.022)], (1.5, 1.04, 0.0), 'slats', OAK_, 24); wheel_of(q, (1.5, 1.06, 0), 0.20, 0.10, tint=WAX[4]); q.board('say_help', (-1.35, 1.22, 0.10), 0.46, 0.30, 8, -10, thick=0.01)
	r.desk(slab, -1.55, -4.75, long=4.0); r.lamps('factory', (-2.2, 0.0, 2.2), (-1.7, -3.9)); p.board('cheese_loud', (-1.55, 2.62, r.b + 0.55), 1.9, 0.95, pitch=6, frame=('slats', WAL))
	x, z, R, H = 1.55, -2.55, 1.18, 1.02; cheese(p, (x, 0.012, z), R, H, WAX[2], 72, -(90 + 36) + 24); p.drum((x, H / 2, z), R, H)		# and somebody lives in it
	for a, y, q_ in ((-60, 0.62, 0.13), (-88, 0.30, 0.09), (-40, 0.80, 0.07), (120, 0.6, 0.14), (160, 0.35, 0.10), (200, 0.7, 0.12)): p.lathe([(q_, 0), (0, 0)], (x + (R + 0.003) * S(a), y, z + (R + 0.003) * C(a)), 'plain', lin(0.52, 0.27, 0.05), 18, yaw=a, pitch=90, gloss=1.0)
	old = p.M; p.M = old @ mat((x + (R - 0.005) * S(-20), 0.012, z + (R - 0.005) * C(-20)), -20)
	p.box((0.17, 0.25, 0.03), (0, 0.145, 0.0), 'plain', lin(0.72, 0.16, 0.14), soft=0.004, gloss=0.35); p.lathe([(0.085, 0), (0.085, 0.03), (0, 0.03)], (0, 0.27, -0.015), 'plain', lin(0.72, 0.16, 0.14), 16, pitch=90, gloss=0.35); [p.box((0.012, 0.20, 0.004), (u, 0.14, 0.017), 'plain', lin(0.45, 0.08, 0.08), soft=0.0) for u in (-0.04, 0.0, 0.04)]; p.ball((0.055, 0.14, 0.024), 0.010, 'brass', (1, 1, 1), 8, 6); p.lathe([(0.018, 0), (0.018, 0.006), (0, 0.006)], (0.0, 0.27, 0.015), 'glow', (1.0, 0.82, 0.45), 10, pitch=90, gloss=GLOW + 0.8)
	p.box((0.26, 0.022, 0.11), (0, 0.011, 0.06), 'marble', (0.9, 0.9, 0.88), soft=0.004); p.box((0.16, 0.008, 0.07), (0, 0.026, 0.062), 'hessian', lin(0.62, 0.42, 0.22), soft=0.0, k=3.0); p.tube([(0.13, 0, 0.12), (0.13, 0.30, 0.12), (0.10, 0.33, 0.12)], 0.006, 'iron', DARK, 6); p.light((0.095, 0.315, 0.12), 0.016); p.box((0.075, 0.05, 0.035), (-0.15, 0.17, 0.02), 'plain', lin(0.20, 0.42, 0.70), soft=0.004, gloss=0.3); p.tube([(-0.15, 0, 0.02), (-0.15, 0.15, 0.02)], 0.005, 'slats', OAK_, 5); p.box((0.036, 0.004, 0.004), (-0.15, 0.18, 0.039), 'plain', DARK, soft=0.0)
	[(p.lathe([(0.055, 0), (0.055, 0.012), (0, 0.012)], (u, y, 0.002), 'glow', (1.0, 0.80, 0.42), 14, pitch=90, gloss=GLOW + 0.7), ring(p, (u, y, 0.012), 0.056, 0.008, 'slats', WAL, 5, 16), p.box((0.006, 0.11, 0.006), (u, y, 0.017), 'slats', WAL, soft=0.0), p.box((0.11, 0.006, 0.006), (u, y, 0.017), 'slats', WAL, soft=0.0)) for u, y in ((-0.20, 0.44), (0.17, 0.52))]; p.spot('gerald', (0, 0, 0.35)); p.M = old
	p.tube([(x - 0.5, H, z - 0.35), (x - 0.5, H + 0.26, z - 0.35)], 0.055, 'brick_red', (1, 1, 1), 9, k=3.0); p.lathe([(0.075, 0), (0.075, 0.03), (0, 0.03)], (x - 0.5, H + 0.26, z - 0.35), 'terracotta', (1, 1, 1), 12)
	p.M = old @ mat((x, 0.012, z), 24); carpet(p, 0, 0.62, 0.62, 0.42, 'rug', (1, 1, 1)); p.thing('armchair', (-0.16, 0.02, 0.50), 34, k=0.30); rat(p, (-0.13, 0.17, 0.54), 34, 1.5); p.thing('nightstand', (0.16, 0.02, 0.34), -20, k=0.26); lampshade(p, 0.16, 0.20, 0.34, 'brass_vase_b', 0.18, SUN, 0.055, 0.065); p.thing('tv', (0.27, 0.02, 0.86), 205, k=0.30); [p.box((0.028, 0.045, 0.006), (0.02 + 0.035 * i, 0.045, 0.80), 'canvas', GAY[i], roll=8 * i, soft=0.0) for i in range(3)]; p.M = old
	r.isle('kitchen_a', -2.35, -2.2, 14, solid=(1.0, 0.76, 0.8)); p.thing('barrel_a', (3.0, 0.012, -0.95), 0, k=0.8, solid=True); wheel_of(p, (3.0, 0.75, -0.95), 0.30, 0.17, tint=WAX[1]); wheel_of(p, (3.02, 0.92, -0.94), 0.22, 0.13, tint=WAX[0]); p.thing('crate', (-3.15, 0.012, -0.95), 90, k=1.0, solid=True); [wheel_of(p, (-3.15, 0.36 + 0.12 * i, -0.95 + 0.02 * i), 0.19 - 0.02 * i, 0.12, tint=WAX[(4, 0, 1)[i]]) for i in range(3)]; p.disc('round_cheese', (0.0, 2.55, -0.75), 0.30, both=True); p.tube([(0, 2.85, -0.75), (0, TALL, -0.75)], 0.008, 'iron', DARK, 5)


# ---- STICKY FINGERS ------------------------------------------------------------------------------------------------------------------------------------------
def candy(q):
	wall(q, 'plaster_worn', lin(0.98, 0.66, 0.76), 'tiles_wall', CREAM, 0.9, CREAM, k=0.4, skirt=CREAM); D = q.dice
	for i, x in enumerate((-3, -1, 1, 3)):
		q.box((1.94, 0.88, 0.40), (x, 0.44, 0.20), 'paint', lin(0.48, 0.84, 0.78) if i % 2 else lin(0.99, 0.80, 0.36), soft=0.01, k=0.8); q.box((1.98, 0.04, 0.44), (x, 0.90, 0.21), 'marble', (0.96, 0.95, 0.93), soft=0.008); [(q.box((0.56, 0.32, 0.02), (x + u, y, 0.41), 'paint', CREAM, soft=0.008), q.ball((x + u, y, 0.43), 0.022, 'brass', (1, 1, 1), 8, 6)) for u in (-0.62, 0.0, 0.62) for y in (0.26, 0.64)]
		case(q, x, 1.94, [0.93, 1.40, 1.87, 2.34], 0.30, 'paint', CREAM, lin(0.96, 0.52, 0.66), 2.82, foot=False)
		for j, y in enumerate((0.93, 1.40, 1.87, 2.34)):
			if (i + j) % 4 == 3: [lolly(q, x - 0.75 + 0.25 * a, y, 0.15, 0.10, 0.30, GAY[(a + i) % 8]) for a in range(7)]; q.box((1.84, 0.09, 0.16), (x, y + 0.045, 0.15), 'stripes', PINK, soft=0.006, k=2.0); continue
			[jar(q, x - 0.79 + 0.226 * a, y, 0.15, 0.092, 0.33, ('sprinkles', 'candy', 'confetti', 'candy', 'sprinkles')[(a + i + j) % 5], ((1, 1, 1), PINK, (1, 1, 1), MINT, SUN, RED, lin(0.70, 0.58, 0.86))[(a * 3 + j + i) % 7], lid='paint', lt=(RED, TEAL, SUN)[(i + j) % 3], k=5.0) for a in range(8)]
@shop('sweets', floor=('check', (1.0, 0.66, 0.76), 0.5), wood=CREAM, top=('stripes', lin(1.0, 0.72, 0.80), 0.30))
def _f(p, r):
	r.wall(0, candy, 0.42, less=0.6); r.wall(-1, candy, 0.42, less=0.6, seed='a', end=((0.44, 0.94, 'paint', CREAM), (0.32, 2.85, 'paint', CREAM))); r.wall(1, candy, 0.42, less=0.6, seed='c', shift=1.0, end=((0.44, 0.94, 'paint', CREAM), (0.32, 2.85, 'paint', CREAM))); r.desk('jars', -0.95, -5.55, long=3.4, shift=-0.3); r.lamps('ball', (-1.6, 1.6), (-1.6, -3.6, -5.4))
	x, z = -1.30, -2.35; D = p.dice; T_ = lin(0.84, 0.10, 0.10)		# taller than whoever built it
	p.lathe([(0.50, 0), (0.52, 0.06), (0.44, 0.12), (0.40, 0.20), (0.44, 0.75), (0.50, 0.92), (0.52, 1.00), (0.40, 1.05)], (x, 0.012, z), 'paint', T_, 28, gloss=0.3); ring(p, (x, 1.03, z), 0.50, 0.03, 'brass', (1, 1, 1), 8, 32, 'y')
	for i in range(190): h = 1 - 2 * (i + 0.5) / 190; a = i * 2.39996; q = math.sqrt(1 - h * h); (p.ball((x + 0.545 * q * math.cos(a), 1.62 + 0.545 * h, z + 0.545 * q * math.sin(a)), 0.078 * D.uniform(0.93, 1.05), 'plain', GAY[int(D.integers(8))], 8, 6, gloss=0.10) if h < 0.90 else None)
	p.lathe([(0.40, 0), (0.36, 0.08), (0.20, 0.16), (0.06, 0.19), (0.06, 0.24), (0, 0.27)], (x, 2.12, z), 'paint', T_, 26, gloss=0.3); ring(p, (x, 2.13, z), 0.40, 0.025, 'brass', (1, 1, 1), 8, 28, 'y'); p.ball((x, 2.42, z), 0.07, 'brass', (1, 1, 1), 14, 10); p.drum((x, 1.2, z), 0.55, 2.4)
	old = p.M; p.M = old @ mat((x, 0, z), 16); p.box((0.34, 0.36, 0.10), (0, 0.66, 0.42), 'chrome', CHROME, soft=0.02); p.lathe([(0.085, 0), (0.085, 0.03), (0.03, 0.05), (0.03, 0.09), (0, 0.09)], (0, 0.70, 0.47), 'chrome', CHROME, 16, pitch=90); p.box((0.05, 0.24, 0.035), (0, 0.70, 0.57), 'chrome', CHROME, roll=28, soft=0.012); p.box((0.018, 0.055, 0.02), (0.11, 0.78, 0.475), 'plain', DARK, soft=0.0); p.lathe([(0.12, 0), (0.12, 0.16), (0.10, 0.16), (0.10, 0.02), (0, 0.02)], (0, 0.26, 0.38), 'chrome', CHROME, 18, pitch=72); p.ball((0, 0.27, 0.50), 0.075, 'plain', SUN, 12, 9, gloss=0.1); p.spot('gum', (0, 0, 0.62)); p.M = old
	old = p.M; p.M = old @ mat((1.75, 0.012, -2.15), -22); p.spot('@toy_gummy', (0, 0, 0)); p.spot('gummy', (0, 0, 0.95)); p.M = old
	p.lathe([(0.30, 0), (0.36, 0.40), (0.33, 0.40), (0.30, 0.34), (0, 0.34)], (-2.35, 0.012, -0.95), 'stripes', TEAL, 24, k=2.0); p.drum((-2.35, 0.2, -0.95), 0.36, 0.42); [lolly(p, -2.35 + u, 0.34, -0.95 + v, q, h, c) for u, v, q, h, c in ((-0.10, -0.12, 0.30, 1.75, RED), (0.16, 0.05, 0.24, 1.25, TEAL), (-0.16, 0.14, 0.20, 0.85, ORANGE), (0.10, 0.20, 0.16, 0.55, lin(0.55, 0.25, 0.62)))]
	[p.tube([(x_, 0.012, z_), (x_, 1.70, z_)] + [(x_ + d * 0.17 * (1 - math.cos(t)), 1.70 + 0.17 * math.sin(t), z_) for t in np.linspace(0.3, math.pi, 7)] + [(x_ + d * 0.34, 1.60, z_)], 0.055, 'stripes', c, 12, k=3.0, gloss=0.25) for x_, z_, d, c in ((2.52, -0.80, -1, RED), (0.95, -5.55, 1, GREEN))]; p.drum((2.52, 0.9, -0.8), 0.08, 1.8)
	p.board('chalk_sticky', (0.45, 2.55, -5.20), 0.66, 0.86, frame=('slats', OAK_), both=True); p.tube([(0.2, 2.98, -5.2), (0.2, TALL, -5.2)], 0.006, 'iron', DARK, 5); p.tube([(0.7, 2.98, -5.2), (0.7, TALL, -5.2)], 0.006, 'iron', DARK, 5); r.isle('jars_b', 1.75, -4.05, 0, solid=(1.1, 0.8, 0.55))


# ---- THE ROOFTOP BAKERY --------------------------------------------------------------------------------------------------------------------------------------
def corner_(q):
	wall(q, 'brick_white', (2.6, 2.4, 2.1), 'slats', lin(0.40, 0.56, 0.52), 1.05, lin(0.40, 0.56, 0.52), k=0.6, skirt=lin(0.32, 0.46, 0.43)); q.box((3.6, 0.45, 0.50), (0.9, 0.225, 0.27), 'slats', OAK_, soft=0.01); [q.box((1.16, 0.10, 0.46), (-0.3 + 1.2 * i, 0.49, 0.28), 'velvet', (lin(0.80, 0.34, 0.26), lin(0.93, 0.70, 0.30), lin(0.34, 0.52, 0.50))[i], soft=0.04, k=1.5) for i in range(3)]; [q.board(n, (x, y, 0.05), w, h, frame=('slats', WAL), k=0.03) for n, x, y, w, h in (('stall_bread', 0.9, 2.45, 1.9, 0.95), ('chalk_pie', -0.75, 2.2, 0.56, 0.78))]
	[q.box((0.90, 0.03, 0.22), (x, y, 0.13), 'slats', WAL, soft=0.005) for x in (-2.6,) for y in (1.55, 2.05)]; [q.thing(n, (-2.92 + 0.32 * i, y + 0.015, 0.13), a, k=k) for y, w in ((1.55, (('teapot', 40, 1.0), ('jug', 10, 0.9), ('brass_pot_a', 0, 0.8))), (2.05, (('jug_metal', 30, 1.0), ('clock_mantel', 0, 0.8), ('teapot', -50, 0.9)))) for i, (n, a, k) in enumerate(w)]
@shop('bakery', floor=('parquet_b', (1.15, 1.0, 0.85), 0.5), beams=5)
def _f(p, r):
	r.wall(0, 'bakery', 0.42, less=0.36); r.wall(-1, 'kitchen', 0.12, low=(0.72, 0.95), end=((0.585, 0.942, 'chrome', STEEL_),)); r.wall(1, corner_, 0.05); r.desk('bakery', -0.6, -5.35, long=4.0, less=0.5); r.lamps('straw', (-2.0, 1.9), (-1.7, -3.7, -5.6))
	M = p.M; p.M = M @ r.frame(1); p.wall((3.6, 0.50, 0.52), (0.9, 0.25, 0.27)); [p.seat((0.9 + u, 0.54, 0.32), 0, 0.85) for u in (-1.3, 0.0, 1.3)]; p.M = M
	x, z, a = 0.55, -2.55, 28; old = p.M; p.M = old @ mat((x, 0.012, z), a); p.thing('bed', (0, 0, 0), 0, k=1.15); p.wall((1.02, 0.62, 2.2), (0, 0.31, 0)); p.spot('@toy_dough', (0, 0, 0)); p.spot('dough', (-0.85, 0, 0.1), -90); p.M = old		# the dough is resting
	old = p.M; p.M = old @ mat((x + 0.95, 0, z + 1.0), 18); p.tube([(0, 0, 0), (0, 0.80, 0)], 0.018, 'slats', WAL, 7); p.lathe([(0.15, 0), (0.14, 0.02), (0, 0.03)], (0, 0.012, 0), 'slats', WAL, 16); p.board('sign_nap', (0, 0.98, 0.01), 0.52, 0.34, pitch=-8, thick=0.014); p.M = old
	for i, (x_, z_) in enumerate(((2.35, -1.75), (2.35, -4.35))): old = p.M; p.M = old @ mat((x_, 0.012, z_)); bistro(p, 0.0, (lin(0.92, 0.50, 0.40), lin(0.55, 0.74, 0.70))[i]); p.thing('cafe_chair', (-0.72, 0, 0), 90, k=1.0); p.seat((-0.70, 0, 0), 90, -0.75); p.drum((0, 0.38, 0), 0.40, 0.76); p.M = old
	[p.lathe([(0.22, 0), (0.27, 0.10), (0.27, 0.42), (0.20, 0.56), (0.13, 0.60), (0.19, 0.68), (0.10, 0.66)], (x_, y_, z_), 'hessian', (1.6, 1.45, 1.2), 18, k=1.6, yaw=a_, pitch=t_) for x_, y_, z_, a_, t_ in ((-3.0, 0.012, -0.95, 0, 0), (-2.42, 0.012, -0.98, 50, 0), (-2.72, 0.012, -1.42, 20, 0))]; p.wall((1.1, 0.6, 0.9), (-2.7, 0.3, -1.1)); p.spot('flour', (-2.35, 0, -1.75), 152)


# ---- THE BIG SIT ---------------------------------------------------------------------------------------------------------------------------------------------
@shop('seats', floor=('parquet', (1.05, 0.95, 0.85), 0.5), dull=0.55)
def _f(p, r):
	r.wall(0, 'fine', 0.16, 1.0); r.wall(-1, 'gallery', 0.05, 0.6); r.wall(1, 'gallery', 0.05, 3.6); r.lamps('crown', (-2.4, 2.4), (-2.2, -5.4), 1.28); r.desk('fine', 0.2, -6.75, long=3.4, shift=0.2)
	plinth_(p, -3.85, -3.7, 1.55, 0.14, 5.6); [(toilet(p, (-4.0, 0.14, z), 90, 'paint', c), p.seat((-3.88, 0.58, z), 90, 1.0)) for z, c in ((-1.7, (0.94, 0.94, 0.92)), (-3.0, lin(0.98, 0.74, 0.80)), (-4.3, lin(0.55, 0.78, 0.74)))]		# thrones, all in a row
	p.box((1.10, 0.22, 1.10), (-3.95, 0.25, -5.75), 'marble', (0.95, 0.94, 0.92), soft=0.012, k=0.8); p.wall((1.1, 0.36, 1.1), (-3.95, 0.18, -5.75)); toilet(p, (-4.05, 0.36, -5.75), 90, 'gold', (1.0, 0.86, 0.48)); crown(p, (-4.25, 1.22, -5.75), 0.15); rope_(p, (-3.10, -5.15), (-3.10, -6.35)); p.spot('flush', (-2.75, 0, -5.75), 90); M = p.M; p.M = M @ r.frame(-1); p.board('tale_throne', (1.85, 1.85, 0.06), 0.72, 0.46, frame=('gold', (1, 0.85, 0.5)), k=0.03); p.M = M; p.seat((-3.93, 0.80, -5.75), 90, 1.6)
	carpet(p, -0.9, -2.35, 2.9, 2.2, 'rug', (1, 1, 1)); [p.thing(n, (x, 0.02, z), a, k=k, solid=True) for n, x, z, a, k in (('sofa', -0.95, -3.15, 0, 0.92), ('armchair', -2.05, -1.75, 60, 1.0), ('rocking', 0.35, -1.75, -58, 1.0))]; [p.seat(q, a, b) for q, a, b in (((-1.55, 0.50, -3.05), 0, 0.9), ((-0.35, 0.50, -3.05), 0, 0.9), ((-2.0, 0.47, -1.72), 60, 0.8), ((0.30, 0.46, -1.72), -58, 0.8))]; p.lathe([(0.38, 0.34), (0.40, 0.37), (0.38, 0.40), (0, 0.40)], (-0.9, 0.012, -2.1), 'slats', WAL, 26); [p.tube([(-0.9 + 0.28 * S(a), 0.012, -2.1 + 0.28 * C(a)), (-0.9 + 0.20 * S(a), 0.36, -2.1 + 0.20 * C(a))], 0.018, 'slats', WAL, 6) for a in (0, 120, 240)]; p.thing('teapot', (-0.95, 0.412, -2.1), 30); p.drum((-0.9, 0.2, -2.1), 0.38, 0.4)
	carpet(p, -0.9, -5.05, 2.6, 1.5, 'jacquard', lin(0.42, 0.60, 0.62)); [p.thing(n, (x, 0.02, z), a, k=k, solid=True) for n, x, z, a, k in (('daybed', -1.0, -5.25, 0, 0.95), ('lounge', 0.95, -4.9, -36, 0.95))]; [p.seat(q, a, b) for q, a, b in (((-1.4, 0.52, -5.12), 0, 0.9), ((-0.6, 0.52, -5.12), 0, 0.9), ((0.90, 0.48, -4.85), -36, 0.9))]
	z = -1.25		# from hardly to far too much
	for i, k in enumerate((0.16, 0.26, 0.42, 0.68, 1.0, 1.55, 2.7)):
		d = 0.56 * k; z -= d * 0.62 + 0.06; p.thing('chair_w', (3.55 - 0.18 * k, 0.012, z), -90, k=k); s = 0.47 * k
		if k > 0.9: p.wall((0.50 * k, 0.06 * k, 0.46 * k), (3.55 - 0.18 * k, s - 0.03 * k, z)); p.wall((0.05 * k, 0.52 * k, 0.44 * k), (3.55 - 0.18 * k + 0.23 * k, s + 0.26 * k, z)); [p.wall((0.05 * k, s, 0.05 * k), (3.55 - 0.18 * k + u * 0.21 * k, s / 2, z + v * 0.18 * k)) for u in (-1, 1) for v in (-1, 1)]; p.seat((3.55 - 0.24 * k, s + 0.012, z), -90, 0.6 + 0.35 * k)
		if i == 2: bear(p, (3.55 - 0.20 * k, s + 0.012, z), 0.62, yaw=-90)
		z -= d * 0.62
	p.box((0.55, 0.42, 0.55), (2.28, 0.22, z + 0.85), 'velvet', lin(0.20, 0.42, 0.42), soft=0.05, k=1.5); p.wall((0.55, 0.43, 0.55), (2.28, 0.215, z + 0.85)); p.board('chalk_chairs', (0.6, 2.62, -0.95), 0.68, 0.90, frame=('slats', OAK_), both=True); [p.tube([(0.6 + s * 0.25, 3.05, -0.95), (0.6 + s * 0.25, TALL, -0.95)], 0.006, 'iron', DARK, 5) for s in (-1, 1)]
	p.thing('pachira', (4.2, 0.012, -0.95), 0, k=1.0); p.lathe([(0.22, 0), (0.28, 0.34), (0.25, 0.34)], (4.2, 0.012, -0.95), 'terracotta', (1, 1, 1), 18)


# ---- THE LOUD SHOP -------------------------------------------------------------------------------------------------------------------------------------------
SLEEVES = ['round_duck', 'big_band', 'round_smile', 'tuba', 'socks', 'round_cheese', 'whistle', 'robot_disco', 'round_snail', 'soup', 'moon_sale', 'round_boots', 'laundry_opera', 'burp', 'pigeon_yoga', 'dino_night', 'spaghetti', 'snails', 'knit', 'naps']
def records(q):
	wall(q, 'plaster_worn', lin(0.22, 0.34, 0.44), 'slats', WAL, 0.95, WAL, k=0.4)
	for j, y in enumerate((1.22, 1.68, 2.14)): q.box((7.8, 0.03, 0.10), (0, y, 0.07), 'slats', OAK_, soft=0.004); q.box((7.8, 0.05, 0.012), (0, y + 0.02, 0.115), 'slats', OAK_, soft=0.0); [sleeve(q, SLEEVES[(i * 3 + j * 7) % 20], (-3.72 + 0.391 * i, y + 0.19, 0.07), 0.34, 0, -8) for i in range(20)]
	for i in range(4): x = -3 + 2 * i; q.box((1.9, 0.62, 0.42), (x, 0.55, 0.24), 'slats', OAK_, soft=0.01); q.box((1.9, 0.24, 0.30), (x, 0.12, 0.18), 'slats', WAL, soft=0.0); [[q.box((0.006, 0.30, 0.30), (x - 0.84 + 0.45 * b + 0.0125 * a, 0.80, 0.25), 'canvas', GAY[(a * 5 + b + i) % 8], pitch=-6, soft=0.0) for a in range(30)] for b in range(4)]
@shop('music', floor=('planks_worn', (1.0, 0.82, 0.66), 0.6), top=('plaster_worn', lin(0.30, 0.26, 0.28), 0.4), beams=6)
def _f(p, r):
	r.wall(0, 'music', 0.32, low=(0.66, 1.2)); r.wall(-1, records, 0.14, low=(0.46, 0.9)); r.lamps('factory', (-1.9, 0.6, 2.6), (-1.7, -4.0)); r.desk('music', -1.55, -6.0, long=3.6)
	def drapes(q): wall(q, 'plaster_worn', lin(0.40, 0.16, 0.18), k=0.4, rail=WAL); [drape(q, -3.95 + 1.6 * i, -2.45 + 1.6 * i, 0.10, 3.05, 0.10, 6, 'velvet', lin(0.62, 0.10, 0.12)) for i in range(5)]
	r.wall(1, drapes, 0.14); D = p.dice
	p.box((2.6, 0.20, 3.4), (2.72, 0.11, -4.4), 'planks_dark', (1.5, 1.35, 1.2), soft=0.01, k=0.8); p.box((2.62, 0.05, 3.42), (2.72, 0.19, -4.4), 'slats', WAL, soft=0.012); p.wall((2.6, 0.215, 3.4), (2.72, 0.1075, -4.4)); M = p.M; p.M = M @ mat((2.85, 0.215, -4.75), -50)		# the stage
	carpet(p, 0, 0, 1.9, 1.5, 'rug', (1, 1, 1)); T_ = lin(0.16, 0.52, 0.60); p.lathe([(0.32, -0.21), (0.32, 0.21)], (0, 0.34, 0.12), 'paint', T_, 30, pitch=90, gloss=0.3, k=1.0); p.lathe([(0.315, 0), (0, 0.004)], (0, 0.34, 0.33), 'canvas', (0.97, 0.95, 0.88), 30, pitch=90); [ring(p, (0, 0.34, 0.12 + v), 0.325, 0.018, 'slats', CREAM, 7, 30) for v in (-0.20, 0.20)]; q = p.M; p.disc('round_smile', (0, 0.34, 0.338), 0.17, thick=0.004)
	[drum_(p, x, y, z, a, h, T_) for x, y, z, a, h in ((-0.24, 0.72, 0.06, 0.15, 0.20), (0.24, 0.72, 0.06, 0.17, 0.22), (0.62, 0.02, -0.20, 0.22, 0.48), (-0.60, 0.50, -0.18, 0.18, 0.15))]; [p.tube([(x, 0, z), (x, h, z)], 0.012, 'chrome', CHROME, 7) for x, z, h in ((-0.60, -0.18, 0.5), (-0.85, 0.22, 1.12), (0.90, 0.20, 1.20))]; [p.lathe([(0.24, 0), (0.05, 0.030), (0.03, 0.05), (0, 0.052)], (x, h, z), 'brass', (1, 1, 1), 26, pitch=10, yaw=a) for x, z, h, a in ((-0.85, 0.22, 1.12, 30), (0.90, 0.20, 1.20, -30))]; p.thing('stool_round', (0, 0, -0.58), 0, k=0.72); p.drum((0, 0.45, 0.05), 0.55, 0.9); p.spot('drums', (0, 0, 0.95)); p.M = M
	p.tube([(1.85, 0.215, -3.45), (1.85, 1.55, -3.45), (1.75, 1.62, -3.35)], 0.012, 'chrome', CHROME, 7); p.ball((1.72, 1.65, -3.32), 0.045, 'grate', (0.5, 0.5, 0.5), 10, 8, 1.2, k=8.0); p.lathe([(0.15, 0), (0.14, 0.02), (0, 0.03)], (1.85, 0.215, -3.45), 'iron', DARK, 18); [(p.box((0.62, 0.72, 0.36), (x, 0.215 + 0.36, z), 'leather', (0.16, 0.15, 0.16), yaw=a, soft=0.02, k=1.0), p.wall((0.62, 0.72, 0.36), (x, 0.575, z), a)) for x, z, a in ((3.55, -3.05, -70), (3.45, -5.85, -120))]
	x, z = -2.35, -1.75; p.M = M @ mat((x, 0.012, z), 24); [p.box((0.10, 2.05, 0.10), (s * 0.82, 1.02, 0), 'slats', lin(0.60, 0.12, 0.10), soft=0.015, turn=True) for s in (-1, 1)]; p.box((2.05, 0.12, 0.12), (0, 2.05, 0), 'slats', lin(0.60, 0.12, 0.10), soft=0.02); [p.box((0.12, 0.09, 0.70), (s * 0.82, 0.045, 0), 'slats', lin(0.60, 0.12, 0.10), soft=0.015) for s in (-1, 1)]; p.spot('@toy_gong', (0, 2.0, 0)); p.wall((1.8, 2.1, 0.16), (0, 1.05, 0)); p.tube([(0.98, 0.9, 0.05), (0.98, 0.45, 0.10)], 0.014, 'slats', OAK_, 6); p.ball((0.98, 0.94, 0.05), 0.06, 'velvet', CREAM, 10, 8); p.spot('gong', (0, 0, 0.7)); p.M = M		# do not
	p.M = M @ mat((0.95, 0.012, -1.65), -16); p.box((1.15, 0.10, 0.85), (0, 0.05, 0), 'slats', WAL, soft=0.01); p.box((1.15, 0.06, 0.85), (0, 1.18, 0), 'slats', WAL, soft=0.01); [[p.tube([(-0.54 + 0.12 * i, 0.10, s * 0.39), (-0.54 + 0.12 * i, 1.16, s * 0.39)], 0.010, 'brass', (1, 1, 1), 6) for i in range(10)] for s in (-1, 1)]; [[p.tube([(s * 0.54, 0.10, -0.27 + 0.135 * i), (s * 0.54, 1.16, -0.27 + 0.135 * i)], 0.010, 'brass', (1, 1, 1), 6) for i in range(5)] for s in (-1, 1)]; [trumpet(p, (x_, 0.42 + 0.20 * (i % 2), z_), a, t_, 0, 1.15) for i, (x_, z_, a, t_) in enumerate(((-0.25, 0.1, 40, -30), (0.10, -0.12, -50, -35), (0.28, 0.12, 120, -28), (-0.05, 0.15, 190, -40)))]; p.box((1.0, 0.04, 0.7), (0, 0.12, 0), 'straw', (1.0, 0.85, 0.5), soft=0.01, k=2.0); p.board('sign_trombone', (0, 1.45, 0.38), 0.74, 0.47, thick=0.014, frame=('slats', WAL)); [p.tube([(s * 0.3, 1.2, 0.38), (s * 0.3, 1.25, 0.38)], 0.012, 'slats', WAL, 5) for s in (-1, 1)]; p.wall((1.15, 1.2, 0.85), (0, 0.6, 0)); p.spot('trombones', (0, 0, 0.85)); p.M = M
	horn(p, (0.75, 0.012, -6.6), -14, 2.6); p.wall((1.0, 1.2, 1.0), (0.75, 0.6, -6.6), -14)


# ---- LOST SOCKS ----------------------------------------------------------------------------------------------------------------------------------------------
@shop('laundry', floor=('tiles_long', (0.86, 0.95, 0.96), 0.7), wood=lin(0.86, 0.90, 0.92), top=('tiles_wall', lin(0.97, 0.97, 0.95), 0.9), dull=0.6)
def _f(p, r):
	def lines(q):
		wall(q, 'tiles_wall', lin(0.72, 0.88, 0.90), k=0.5, rail=CREAM, crown_=False); [q.board(n, (x, y, 0.05), w, h, frame=('paint', c), k=0.03) for n, x, y, w, h, c in (('tale_socks', 0.0, 2.72, 1.30, 0.80, TEAL), ('lost_sock', -1.55, 2.0, 0.55, 0.78, RED), ('found_sock', 1.55, 2.0, 0.55, 0.78, RED), ('laundry_opera', -2.5, 2.1, 0.60, 0.86, SUN), ('laundry_opera', 2.5, 2.1, 0.60, 0.86, SUN))]
	r.wall(0, lines, 0.05); r.wall(-1, 'laundry', 0.66); r.wall(1, 'laundry', 0.66, 3.2); m_ = p.M
	for s in (-1, 1): p.M = m_ @ r.frame(s); p.box((0.03, 1.87, 0.68), (s * (r.half(s) - 0.015), 0.935, 0.34), 'paint', (0.92, 0.93, 0.94), soft=0.006, gloss=0.4); p.M = m_		# the side of the last machine, towards the street
	r.lamps('tin', (-1.1, 1.1), (-1.6, -3.8, -6.0)); D = p.dice; x, z = 0.0, -6.45		# all of them left ones, and something lives in there
	p.lathe([(1.62, 0), (1.45, 0.30), (1.05, 0.80), (0.55, 1.20), (0.18, 1.38), (0, 1.40)], (x, 0.0, z), 'knit', lin(0.42, 0.36, 0.44), 30, k=1.6)
	for i in range(330):
		t = D.uniform(0, 1) ** 0.75; a = D.uniform(0, 2 * math.pi); q = 1.66 * (1 - t) ** 0.72; h = 1.42 * t; k = D.uniform(0.75, 1.25)
		if z + q * math.cos(a) < r.b + 0.12 or abs(q * math.sin(a)) > r.w - 0.7: continue
		c = GAY[int(D.integers(8))] if D.random() < 0.7 else CREAM; g = 'stripes' if D.random() < 0.45 else 'knit'; at = (x + q * math.sin(a), 0.05 + h, z + q * math.cos(a))
		p.tube([(at[0] - 0.13 * k * math.cos(a), at[1] - 0.02, at[2] + 0.13 * k * math.sin(a)), at, (at[0] + 0.10 * k * math.cos(a + 0.8), at[1] - 0.05 * k, at[2] - 0.10 * k * math.sin(a + 0.8) + 0.04)], [0.050 * k, 0.058 * k, 0.045 * k], g, c, 7, k=4.0 if g == 'stripes' else 3.0)
	[(p.spot('@toy_eye', (x + s * 0.17, 0.80, z + 0.98)), p.lathe([(0.122, 0), (0.122, 0.05), (0.09, 0.09)], (x + s * 0.17, 0.83, z + 0.965), 'knit', lin(0.62, 0.30, 0.52), 14, pitch=52)) for s in (-1, 1)]; p.drum((x, 0.45, z), 1.35, 0.9); p.drum((x, 0.7, z), 0.8, 1.4); p.spot('sockbeast', (0, 0, -4.75))
	[(r.isle('laundry_a', 0.0, zz, 90), p.wall((0.5, 0.45, 1.5), (0, 0.225, zz)), [p.seat((s * 0.05, 0.48, zz + v), s * 90, 0.75) for s, v in ((-1, 0.35), (1, -0.35))]) for zz in (-1.75, -3.65)]; p.thing('trolley', (1.35, 0.012, -4.85), 24, k=0.95); p.wall((0.6, 1.0, 0.7), (1.35, 0.5, -4.85), 24)
	p.tube([(-r.w + 0.4, 2.62, -2.7), (0, 2.52, -2.7), (r.w - 0.4, 2.62, -2.7)], 0.006, 'rope', (0.9, 0.9, 0.85), 4); M = p.M; p.M = M @ mat((0, 0, -2.7)); [shirt(p, u, 2.55, 0.75, c, 0) for u, c in ((-1.75, CREAM), (1.70, lin(0.60, 0.78, 0.90)))]; [trousers(p, u, 2.54, 0.75, c, 0) for u, c in ((0.85, lin(0.30, 0.42, 0.62)),)]; [sock(p, u, 2.53, 0.8, c) for u, c in ((-1.05, RED), (-0.55, SUN), (-0.10, TEAL), (0.32, PINK))]; p.M = M
	M = p.M; p.M = M @ r.frame(-1); p.spot('washer', (0.4, 0, 1.0)); p.M = M; p.M = M @ r.frame(1); p.spot('washer', (-0.6, 0, 1.0)); p.M = M; p.post((-1.15, 0.0, -4.7), 40)


# ---- SOMETHING FISHY -----------------------------------------------------------------------------------------------------------------------------------------
@shop('fish', floor=('tiles_long', (0.55, 0.72, 0.80), 0.7), wood=lin(0.86, 0.92, 0.95), top=('slats', (1.6, 1.8, 1.9), 0.6), beams=5, dull=0.45)
def _f(p, r):
	r.wall(0, 'fish', 0.30, low=(0.58, 1.02)); r.wall(-1, 'fish', 0.30, 0.6, low=(0.58, 1.02), seed='l', end=((0.585, 0.905, 'chrome', STEEL_),)); r.wall(1, 'pets', 0.40, 1.1, low=(0.50, 1.36)); r.lamps('tin', (-2.7, 0.0, 2.7), (-1.7, -3.9, -6.1)); r.desk('fish', -0.9, -6.0, long=4.0, less=1.0); D = p.dice; M = p.M
	p.M = M @ mat((0.55, 0.012, -2.75), 24); rowboat(p, FLAG, False); [p.box((0.10, 0.10, 1.2), (x, 0.05, 0), 'slats', OAK_, soft=0.01) for x in (-0.8, 0.8)]; [p.ball((x, 0.26, 0), a, 'ice', (0.90, 0.96, 1.0), 18, 10, 0.42, k=1.6) for x, a in ((-0.95, 0.42), (-0.45, 0.52), (0.1, 0.54), (0.65, 0.48), (1.1, 0.34))]		# the catch of the day came with its boat
	[fish(p, (-1.05 + 0.24 * i, 0.47 + 0.015 * (i % 3), (-0.17, 0.02, 0.20)[i % 3]), D.uniform(0.38, 0.52), ((0.62, 0.70, 0.78), (0.95, 0.52, 0.42), (0.45, 0.62, 0.70), (0.80, 0.76, 0.56))[i % 4], 80 + D.uniform(-25, 25)) for i in range(10)]; fish(p, (0.25, 0.62, 0.0), 1.25, (0.55, 0.66, 0.78), 8, 90); [p.thing('lemon', (x, 0.50, z), 40 * i, k=1.1) for i, (x, z) in enumerate(((-0.75, 0.30), (0.5, 0.33), (0.95, -0.12)))]; p.wall((3.0, 0.55, 1.25), (0, 0.275, 0)); p.board('card_fish', (-1.15, 0.92, 0.10), 0.52, 0.34, 0, -8, thick=0.01, both=True); p.tube([(-1.15, 0.4, 0.09), (-1.15, 0.78, 0.09)], 0.010, 'slats', OAK_, 5); p.spot('boat', (0, 0, 1.05)); p.M = M
	p.M = M @ mat((-2.75, 0.012, -1.75), 40); p.lathe([(0.34, 0), (0.32, 0.05), (0.05, 0.08), (0.045, 1.12)], (0, 0, 0), 'slats', WAL, 20); p.box((1.30, 0.66, 0.05), (0, 1.52, 0.0), 'slats', WAL, soft=0.02, k=0.9); p.spot('@toy_singer', (0.34, 1.56, 0.11)); p.board('say_ask', (0, 1.10, 0.10), 0.50, 0.32, pitch=-14, thick=0.012); p.drum((0, 0.9, 0), 0.34, 1.8); p.spot('songfish', (0, 0, 0.85)); p.M = M		# it only knows one song
	r.isle('fish_a', 3.0, -1.55, -70, solid=(1.3, 0.7, 0.6)); r.isle('fish_b', 2.9, -4.35, 90, solid=(1.3, 0.8, 0.6)); netheap(p, (-3.55, 0.012, -4.55), 0.46, 0.40); p.thing('buoy', (3.55, 0.012, -6.5), 0, k=0.62, solid=True); p.board('stall_fish', (0.0, 2.72, -0.80), 2.1, 1.05 * 0.5, both=True, frame=('slats', WAL)); [p.tube([(s * 0.8, 2.98, -0.80), (s * 0.8, TALL, -0.80)], 0.007, 'iron', DARK, 5) for s in (-1, 1)]


# ---- THE OFF SWITCH ------------------------------------------------------------------------------------------------------------------------------------------
def tins(q):
	wall(q, 'planks_paint', lin(0.62, 0.72, 0.74), 'planks_worn', (1.0, 0.9, 0.8), 0.9, STEEL_, k=0.5); D = q.dice
	for i, x in enumerate((-3, -1, 1, 3)):
		case(q, x, 1.95, [0.55, 1.15, 1.75, 2.35], 0.42, 'paint', lin(0.24, 0.34, 0.40), None, 2.95)
		for j, y in enumerate((0.55, 1.15, 1.75)): [robot(q, (x - 0.66 + 0.44 * a, y, 0.22), 0.88, GAY[(a * 3 + i + j * 2) % 8], ((0.5, 0.92, 1.0), (1.0, 0.75, 0.35))[(a + i) % 2], float(D.uniform(-16, 16)), up=(a + j + i) % 3 == 0) for a in range(4)]
		[carton(q, (x - 0.55 + 0.55 * a, 2.35, 0.20), (0.42, 0.26, 0.30), float(D.uniform(-8, 8))) for a in range(3)]; [q.thing(n, (x + u, 0.10, 0.22), a, k=0.8) for n, u, a in (('toolbox', -0.5, 5), ('tv_b', 0.15, -10), ('radio', 0.62, 14))]
@shop('robots', floor=('concrete', (0.66, 0.66, 0.64), 0.4), wood=lin(0.24, 0.34, 0.40), top=('slats', lin(0.94, 0.95, 0.93), 0.6), beams=4)
def _f(p, r):
	r.wall(0, 'workshop', 0.12, 1.2, low=(0.70, 0.92)); r.wall(-1, tins, 0.42, less=0.75, end=((0.44, 2.98, 'paint', lin(0.24, 0.34, 0.40)),)); r.wall(1, 'boxes', 0.48, less=0.7, end=((0.44, 2.58, 'paint', lin(0.42, 0.46, 0.50)),)); r.lamps('factory', (-3.2, 0.0, 3.2), (-1.6, -4.2)); r.desk('workshop', -1.2, -4.40, long=4.0); M = p.M
	p.M = M @ mat((2.75, 0.012, -2.75), -20); robot(p, (0, 0, 0), 4.3, lin(0.88, 0.62, 0.16), (0.5, 0.95, 1.0), 0, up=1); [p.lathe([(0.16, 0), (0.16, 0.03), (0.14, 0.03)], (s * 0.22, 1.34, 0.30), 'chrome', CHROME, 22, pitch=90) for s in (-1, 1)]; [p.lathe([(0.135, 0), (0, 0)], (s * 0.22, 1.34, 0.318), 'plain', CREAM, 20, pitch=90, gloss=0.3) for s in (-1, 1)]; [p.box((0.012, 0.11, 0.006), (s * 0.22 + 0.02, 1.38, 0.324), 'plain', RED, roll=-24 * s, soft=0.0) for s in (-1, 1)]; [[p.lathe([(0.022, 0), (0.022, 0.012), (0, 0.018)], (sx * 0.38, 0.62 + 0.70 * t, 0.285), 'chrome', CHROME, 8, pitch=90) for t in (0, 0.33, 0.66, 1)] for sx in (-1, 1)]; p.tube([(-0.30, 0.75, -0.30), (-0.42, 0.5, -0.42), (-0.7, 0.03, -0.6), (-1.2, 0.02, -0.7)], 0.030, 'plain', DARK, 7)
	p.board('tale_robot', (0.0, 0.86, 0.30), 0.52, 0.36, pitch=-4, thick=0.012); p.wall((0.95, 2.5, 0.62), (0, 1.25, 0)); p.spot('hug', (0, 0, 0.95)); p.M = M		# it helped him
	p.M = M @ mat((-2.55, 0.012, -2.35), 18); p.box((0.95, 0.16, 0.75), (0, 0.08, 0), 'paint', lin(0.95, 0.74, 0.12), soft=0.02); [p.box((0.13, 0.165, 0.76), (-0.36 + 0.24 * i, 0.082, 0), 'paint', DARK, soft=0.02) for i in range(4)]; p.box((0.72, 1.20, 0.34), (0, 0.76, -0.05), 'paint', lin(0.72, 0.74, 0.74), soft=0.025, k=0.8); p.box((0.52, 0.66, 0.03), (0, 0.90, 0.125), 'paint', DARK, soft=0.01); p.box((0.07, 0.42, 0.02), (0, 0.92, 0.145), 'plain', (0.02, 0.02, 0.02), soft=0.0); p.spot('@toy_lever', (0, 0.92, 0.10)); [p.lathe([(0.04, 0), (0.04, 0.02), (0, 0.032)], (s * 0.27, 1.24, 0.125), 'glow', c, 14, pitch=90, gloss=GLOW + 0.7) for s, c in ((-1, GREEN), (1, RED))]; p.board('say_push', (0, 1.56, 0.02), 0.74, 0.47, frame=('paint', DARK), thick=0.02); p.wall((0.9, 1.75, 0.6), (0, 0.875, -0.02)); p.spot('offswitch', (0, 0, 0.95)); p.M = M
	r.isle('workshop_a', 0.35, -2.1, 82, solid=(0.6, 0.8, 1.6)); [robot(p, (-0.2 + 0.42 * i, 0.012, -0.95), 0.62, GAY[i + 1], (0.5, 0.92, 1.0), 90) for i in range(4)]; duck(p, (1.62, 0.012, -0.95), 90, 1.0); [tv(p, (0.95 + 0.62 * (i % 3), 0.012 + 0.47 * (i // 3), -5.55), 4 * (i % 3) - 4, 1.0, ('round_smile', 'round_duck', 'round_snail', 'round_cheese', 'round_boots', 'round_smile')[i]) for i in range(6)]; p.wall((1.9, 0.95, 0.5), (1.57, 0.475, -5.55)); r.isle('workshop_b', 4.05, -4.9, -90, solid=(0.9, 0.9, 1.5))


# ---- OVER YOUR HEAD ------------------------------------------------------------------------------------------------------------------------------------------
HATS = ('top', 'bowler', 'straw', 'sun', 'sombrero', 'fez', 'witch', 'beret', 'chef')
def hats_(q):
	wall(q, 'jacquard', lin(0.62, 0.74, 0.70), 'slats', WAL, 0.95, WAL, k=0.6); D = q.dice; n = 0
	for i, x in enumerate((-3, -1, 1, 3)):
		q.box((1.92, 0.50, 0.40), (x, 0.25, 0.20), 'slats', WAL, soft=0.01); [(q.box((0.88, 0.36, 0.02), (x + u, 0.26, 0.41), 'slats', np.array(WAL) * 1.4, soft=0.008), q.ball((x + u, 0.26, 0.43), 0.02, 'brass', (1, 1, 1), 8, 6)) for u in (-0.46, 0.46)]
		case(q, x, 1.92, [0.52, 0.98, 1.44, 1.90, 2.36], 0.36, 'slats', OAK_, np.array(OAK_) * 0.45, 2.84, foot=False)
		for j, y in enumerate((0.52, 0.98, 1.44, 1.90, 2.36)):
			for a in range(5): n += 1; K = HATS[(n * 4 + j) % 9]; q.lathe([(0.055, 0), (0.05, 0.01), (0.012, 0.02), (0.012, 0.06), (0.05, 0.075), (0, 0.08)], (x - 0.74 + 0.37 * a, y, 0.18), 'slats', OAK_, 10); hat(q, (x - 0.74 + 0.37 * a, y + 0.055, 0.18), K, GAY[(n * 5 + i) % 8], GAY[(n * 3 + 1) % 8], {'sombrero': 0.62, 'sun': 0.76, 'witch': 0.80, 'straw': 0.92}.get(K, 1.0), float(D.uniform(-30, 30)), float(D.uniform(-4, 4)))
@shop('hats', floor=('parquet', (1.0, 0.9, 0.8), 0.6), beams=5)
def _f(p, r):
	r.wall(0, hats_, 0.42, less=0.7); r.wall(-1, hats_, 0.42, less=0.7, seed='l', end=((0.38, 2.86, 'slats', OAK_),)); r.wall(1, 'clothes', 0.50); r.lamps('shade', (-1.9, 1.9), (-1.6, -3.6, -5.4)); r.desk('clothes', -0.9, -5.35, long=3.8); M = p.M; carpet(p, 0.1, -2.7, 3.4, 2.5, 'rug', (1, 1, 1))
	p.M = M @ mat((0.15, 0.02, -2.75), 0); N_ = lin(0.10, 0.09, 0.12); p.lathe([(0.0, 0.0), (0.66, 0.0), (0.70, 0.02), (0.62, 0.30), (0.60, 0.80), (0.70, 1.18), (0.98, 1.22), (1.02, 1.25), (1.00, 1.28), (0.70, 1.24), (0.585, 0.82), (0.60, 0.32), (0.0, 0.30)], (0, 0, 0), 'velvet', N_, 40, k=0.8); p.lathe([(0.612, 0.72), (0.63, 1.02)], (0, 0, 0), 'cloth', lin(0.80, 0.12, 0.14), 40, k=1.0); p.lathe([(0.60, 0.86), (0, 0.90)], (0, 0, 0), 'confetti', (1, 1, 1), 30, k=1.0); [p.wall((0.42, 1.24, 0.14), (0.60 * S(a), 0.62, 0.60 * C(a)), a) for a in range(0, 360, 36)]; p.drum((0, 0.45, 0), 0.6, 0.9)		# nothing in it. Go on, look
	p.spot('@toy_rabbit', (-0.10, 0.66, 0.0)); p.tube([(0.95, 0.03, 0.55), (0.48, 1.42, 0.45)], 0.020, 'plain', DARK, 9, gloss=0.2); [p.tube([a, b], 0.021, 'plain', CREAM, 9, gloss=0.2) for a, b in (((0.95, 0.03, 0.55), (0.92, 0.12, 0.545)), ((0.51, 1.33, 0.455), (0.48, 1.42, 0.45)))]; p.spot('tophat', (0, 0, 1.35)); p.M = M
	for i, (n, x, z, h, k, K, c, dy, dz, hk) in enumerate((('bust', -2.35, -1.05, 1.0, 1.0, 'sombrero', RED, 0.47, 0.0, 0.8), ('gnome', 2.45, -1.05, 0.72, 0.95, 'top', PLUM, 0.50, 0.0, 0.8), ('horse_head', 2.45, -3.95, 1.0, 1.0, 'sun', SUN, 0.36, -0.02, 0.8), ('cat_stone', -2.35, -3.95, 0.95, 1.4, 'fez', RED, 0.37, 0.05, 0.75))): plinth_(p, x, z, 0.42, h, 0.42, (0.62, 0.60, 0.57)); a = -28 if x > 0 else 28; p.thing(n, (x, h, z), a, k=k); hat(p, (x + dz * S(a), h + dy * k / (1.0 if n != 'cat_stone' else 1.4), z + dz * C(a)), K, c, TEAL, hk, a)
	p.M = M @ mat((2.95, 0.012, -5.75), -50); p.box((0.95, 2.05, 0.06), (0, 1.04, 0), 'gold', (1, 0.85, 0.5), soft=0.03); p.box((0.80, 1.88, 0.02), (0, 1.05, 0.032), 'chrome', (0.95, 0.96, 0.98), soft=0.0, k=0.03, gloss=0.03); [p.tube([(s * 0.42, 0.0, 0.18), (s * 0.42, 0.9, -0.03)], 0.02, 'gold', (1, 0.85, 0.5), 7) for s in (-1, 1)]; p.wall((0.95, 2.05, 0.16), (0, 1.02, 0)); p.spot('tryhat', (0, 0, 0.95)); p.M = M; p.board('tale_hats', (0.15, 2.72, -0.80), 0.95, 0.52, both=True, frame=('slats', WAL)); [p.tube([(0.15 + s * 0.35, 2.98, -0.8), (0.15 + s * 0.35, TALL, -0.8)], 0.006, 'iron', DARK, 5) for s in (-1, 1)]


# ---- SHHH! ---------------------------------------------------------------------------------------------------------------------------------------------------
@shop('books', floor=('parquet_b', (1.0, 0.85, 0.7), 0.6), beams=5)
def _f(p, r):
	r.wall(0, 'books', 0.36); r.wall(-1, 'books', 0.36, 1.2, seed='l', end=((0.30, 2.80, 'slats', WAL),)); r.wall(1, 'books', 0.36, 2.6, seed='r', end=((0.30, 2.80, 'slats', WAL),)); r.lamps('shade', (-1.9, 1.9), (-1.6, -4.4)); r.desk('books', 1.35, -4.85, long=3.4, who=0, stand=0.3); M = p.M; D = p.dice
	p.M = M @ mat((0.95, 0.012, -2.05), -14); [p.box((0.12, 0.62, 0.70), (s * 0.78, 0.31, 0), 'slats', WAL, soft=0.02) for s in (-1, 1)]; p.box((1.9, 0.10, 0.80), (0, 0.66, 0), 'slats', WAL, soft=0.02, pitch=0)		# it took two people to close it
	for s in (-1, 1):
		u = np.linspace(0, 1, 9); y = 0.80 + 0.13 * np.sin(np.pi * u ** 0.7) * (1 - 0.35 * u); g = np.array([[(s * (0.02 + 0.98 * a), b, z) for a, b in zip(u, y)] for z in (-0.68, 0.68)]); g = g if s > 0 else g[:, ::-1]; p.add(kit.sheet(g, P['newspaper'], lin(0.98, 0.95, 0.88), 1.0, None, 0.5, True, 0.09)); p.box((1.04, 0.03, 1.46), (s * 0.52, 0.725, 0), 'canvas', lin(0.62, 0.12, 0.12), soft=0.008, k=1.5)
	for n, s, w, h in (('mural_whale', -1, 0.70, 0.0), ('mural_giraffe', 1, 0.70, 0.0)): k_, lo, hi = printed(n); u = np.linspace(0.14, 0.86, 7); y = 0.80 + 0.13 * np.sin(np.pi * u ** 0.7) * (1 - 0.35 * u) + 0.004; X_ = s * (0.02 + 0.98 * u); X_, y = (X_, y) if s > 0 else (X_[::-1], y[::-1]); g = np.array([[(a, b, z) for a, b in zip(X_, y)] for z in (-0.50, 0.12)]); uv = np.array([[(lo[0] + (hi[0] - lo[0]) * i / 6, v) for i in range(7)] for v in (lo[1], hi[1])]); p.add(kit.sheet(g, k_, (1, 1, 1), 0.8, uv, 1.0))
	p.wall((2.0, 0.92, 1.4), (0, 0.46, 0)); p.tube([(0.0, 0.86, 0.6), (0.02, 0.84, 0.74), (0.03, 0.55, 0.78), (0.05, 0.30, 0.80)], 0.018, 'velvet', SUN, 6); p.thing('spectacles', (0.55, 0.905, 0.42), 200, k=2.2); p.spot('bigbook', (0, 0, 1.15)); p.M = M
	carpet(p, -1.9, -2.75, 2.3, 1.9, 'rug', (1, 1, 1)); [p.thing('armchair', (x, 0.02, z), a, k=0.98, solid=True) for x, z, a in ((-2.75, -2.05, 74), (-2.65, -3.50, 100))]; [p.seat((x, 0.47, z), a, 0.8) for x, z, a in ((-2.70, -2.03, 74), (-2.60, -3.51, 100))]; p.lathe([(0.16, 0), (0.15, 0.02), (0.02, 0.05), (0.014, 1.50)], (-3.15, 0.012, -2.78), 'brass', (1, 1, 1), 18); p.lathe([(0.24, 0), (0.14, 0.27)], (-3.15, 1.45, -2.78), 'linen', lin(0.96, 0.84, 0.60), 24, k=2.0, gloss=GLOW + 0.4); p.light((-3.15, 1.52, -2.78), 0.05)
	for x, z, n in ((-1.35, -1.05, 9), (-1.75, -1.15, 5), (3.15, -0.95, 12), (2.80, -1.10, 6), (-0.75, -4.4, 14), (-0.35, -4.55, 8), (3.05, -3.2, 10)):
		y = 0.012
		for i in range(n): h = D.uniform(0.028, 0.06); w = D.uniform(0.17, 0.26); p.box((w, h, w * 1.35), (x + D.uniform(-0.02, 0.02), y + h / 2, z + D.uniform(-0.02, 0.02)), 'canvas', GAY[int(D.integers(8))], yaw=D.uniform(-25, 25), soft=0.004, k=2.0); y += h
		if n in (5, 14): cat(p, (x, y, z), 40 if n == 5 else 20, 1.1, 1 if n == 5 else 3)
		p.wall((0.34, y, 0.40), (x, y / 2, z))
	p.disc('round_quiet', (0.0, 2.58, -0.80), 0.34, both=True); p.tube([(0, 2.92, -0.8), (0, TALL, -0.8)], 0.008, 'iron', DARK, 5); p.M = M @ mat((-1.55, 0.012, -5.35), 0); p.lathe([(0.25, 0), (0.22, 0.03), (0.04, 0.06), (0.035, 0.16), (0.02, 0.19)], (0, 0, 0), 'slats', WAL, 20); ring(p, (0, 0.62, 0), 0.41, 0.014, 'brass', (1, 1, 1), 6, 30); p.spot('@toy_globe', (0, 0.62, 0)); p.drum((0, 0.45, 0), 0.38, 0.9); p.spot('globe', (0.0, 0, 0.75)); p.M = M


# ---- GAME ON ---------------------------------------------------------------------------------------------------------------------------------------------------
GAMES = ['den_fly', 'dino_night', 'worm_race', 'sofa_race', 'stink_week', 'robot_disco', 'snails', 'jelly', 'moon_sale', 'heist', 'spaghetti', 'pancakes']
def cabinet(p, x, z, yaw, c, game, k=1.0):
	"""An arcade machine: 0.72 wide, 1.9 high, its front to +z."""
	M = p.M; p.M = M @ mat((x, 0.012, z), yaw, 0, 0, k); d2 = np.array(c) * 0.55; [p.box((0.03, 1.90, 0.62), (s * 0.35, 0.95, -0.10), 'paint', d2, soft=0.012, turn=True) for s in (-1, 1)]; [p.box((0.03, 0.88, 0.30), (s * 0.35, 0.44, 0.32), 'paint', d2, soft=0.012, turn=True) for s in (-1, 1)]; p.box((0.68, 0.84, 0.74), (0, 0.42, 0.06), 'paint', c, soft=0.01, k=0.8); p.box((0.68, 0.05, 0.36), (0, 0.90, 0.30), 'paint', DARK, pitch=10, soft=0.01); p.box((0.68, 0.72, 0.04), (0, 1.25, 0.02), 'plain', (0.02, 0.02, 0.025), pitch=-12, soft=0.0, gloss=0.2)
	old = p.M; p.M = old @ mat((0, 1.25, 0.045), 0, -12); p.print_(game, (-0.255, -0.255, 0.004), (0.51, 0, 0), (0, 0.51, 0), gloss=GLOW + 0.20); [p.box((w, h, 0.03), (u, v, 0.01), 'plain', (0.03, 0.03, 0.035), soft=0.006, gloss=0.25) for w, h, u, v in ((0.62, 0.05, 0, 0.29), (0.62, 0.05, 0, -0.29), (0.05, 0.62, 0.29, 0), (0.05, 0.62, -0.29, 0))]; p.M = old
	p.box((0.68, 0.30, 0.44), (0, 1.75, 0.04), 'paint', DARK, soft=0.012); p.box((0.62, 0.20, 0.012), (0, 1.75, 0.266), 'glow', np.minimum(np.array(c) * 1.5 + 0.10, 1), soft=0.004, gloss=GLOW + 0.42); [p.box((0.46 - 0.12 * i, 0.028, 0.006), (0, 1.79 - 0.05 * i, 0.275), 'plain', CREAM if i % 2 == 0 else SUN, soft=0.0) for i in range(3)]; p.tube([(-0.18, 0.92, 0.32), (-0.18, 1.00, 0.30)], 0.010, 'chrome', CHROME, 7); p.ball((-0.18, 1.02, 0.295), 0.028, 'plain', RED, 10, 8, gloss=0.12); [p.lathe([(0.022, 0), (0.022, 0.014), (0, 0.018)], (0.02 + 0.075 * i, 0.925 + 0.010 * (i % 2), 0.32 - 0.05 * (i % 2)), 'plain', GAY[i], 10, pitch=10, gloss=0.12) for i in range(4)]; p.box((0.26, 0.22, 0.02), (0, 0.42, 0.435), 'iron', (0.35, 0.36, 0.38), soft=0.006); [p.box((0.02, 0.05, 0.01), (s * 0.06, 0.46, 0.448), 'glow', (1.0, 0.45, 0.2), soft=0.0, gloss=GLOW + 0.5) for s in (-1, 1)]; p.wall((0.74, 1.9, 0.86), (0, 0.95, 0.03)); p.M = M
def night(q):
	wall(q, 'stars', (0.55, 0.50, 0.85), 'velvet', lin(0.24, 0.14, 0.34), 0.9, lin(0.40, 0.24, 0.52), k=0.4, skirt=DARK); [q.box((8.4, 0.030, 0.03), (0, y, 0.05), 'glow', c, soft=0.0, gloss=GLOW + 0.55) for y, c in ((2.42, lin(0.98, 0.36, 0.72)), (2.52, lin(0.30, 0.86, 0.95)))]; [q.board(n, (x, 2.86, 0.05), 0.46, 0.46, frame=('plain', DARK), k=0.02) for n, x in zip(GAMES[::-1], np.linspace(-3.6, 3.6, 9))]
@shop('games', floor=('confetti', (0.24, 0.20, 0.42), 0.5), wood=lin(0.24, 0.15, 0.34), top=('plaster_worn', lin(0.16, 0.13, 0.22), 0.4), dull=1.0)
def _f(p, r):
	[r.wall(s, night, 0.05, seed='n%d' % s) for s in (0, -1, 1)]; r.lamps('bulbs', (-1.4, 1.4), (-1.6, -3.8, -5.8), 1.34); c = [lin(0.92, 0.30, 0.42), lin(0.20, 0.60, 0.80), lin(0.97, 0.72, 0.18), lin(0.36, 0.72, 0.42), lin(0.60, 0.36, 0.78), lin(0.95, 0.52, 0.20)]
	for i in range(5): z = -1.35 - 1.04 * i; [(cabinet(p, s * (r.w - 0.50), z, -90 * s, c[(i * 2 + (s > 0) * 3) % 6], GAMES[(i + (s > 0) * 5) % 12]), p.spot('machine', (s * (r.w - 1.32), 0, z), -90 * s)) for s in (-1, 1)]; [(p.thing('stool_round', (s * (r.w - 1.28), 0.012, z), 0, k=0.62), p.seat((s * (r.w - 1.28), 0.47, z), 90 * s, -0.55)) if (i + (s > 0)) % 2 == 0 else None for s in (-1, 1)]
	M = p.M; p.M = M @ mat((-0.55, 0.012, r.b + 0.55)); arcade(p); p.spot('claw', (0, 0, 1.0)); p.M = M; p.board('neon_arcade', (0, 2.62, -0.85), 0.80, 0.80, both=True, gloss=NEON + 0.35, frame=('plain', DARK)); [p.tube([(s * 0.3, 3.02, -0.85), (s * 0.3, TALL, -0.85)], 0.006, 'iron', DARK, 5) for s in (-1, 1)]
	p.M = M @ mat((0.0, 0.012, -3.15), 0); p.box((1.12, 0.14, 1.95), (0, 0.78, 0), 'paint', lin(0.16, 0.30, 0.62), soft=0.02); p.box((1.0, 0.02, 1.82), (0, 0.855, 0), 'plain', lin(0.90, 0.95, 0.98), soft=0.0, gloss=0.12); [p.box((1.14, 0.09, 0.05), (0, 0.88, s * 0.95), 'chrome', CHROME, soft=0.012) for s in (-1, 1)]; [p.box((0.05, 0.09, 1.95), (s * 0.545, 0.88, 0), 'chrome', CHROME, soft=0.012) for s in (-1, 1)]; p.box((1.0, 0.003, 0.03), (0, 0.8665, 0), 'plain', RED, soft=0.0); ring(p, (0, 0.866, 0), 0.20, 0.010, 'plain', RED, 4, 28, 'y'); [p.box((0.12, 0.72, 0.30), (0, 0.36, s * 0.6), 'paint', DARK, soft=0.02) for s in (-1, 1)]; p.box((0.60, 0.06, 1.7), (0, 0.04, 0), 'paint', DARK, soft=0.02); [(p.lathe([(0.055, 0), (0.055, 0.02), (0.02, 0.03), (0.02, 0.06), (0, 0.065)], (u, 0.866, v), 'plain', q, 16, gloss=0.2)) for u, v, q in ((0.22, 0.62, RED), (-0.15, -0.66, SUN))]; p.spot('@toy_puck', (0.1, 0.866, 0.2)); p.wall((1.14, 0.93, 1.95), (0, 0.465, 0)); p.spot('puck', (0, 0, 1.30)); p.M = M		# air hockey
	p.M = M @ mat((2.05, 0.012, r.b + 0.75), -24); put(p, 'desk_toys', mat((0, 0, 0)), -0.95, 0.95); [p.box((0.03, 0.99, 0.54), (s * 0.94, 0.495, 0), 'slats', WAL, soft=0.004) for s in (-1, 1)]; p.wall((1.9, 1.04, 0.62), (0, 0.52, 0)); p.M = M; p.post((1.35, 0.0, r.b + 1.75), 20)


# ---- THE BALD TRUTH ----------------------------------------------------------------------------------------------------------------------------------------------
@shop('barber', floor=('check', (0.95, 0.95, 0.92), 0.5), top=('tiles_wall', lin(0.97, 0.94, 0.86), 0.9), dull=0.5)
def _f(p, r):
	def cuts(q): wall(q, 'plaster_worn', PALE_, 'tiles_wall', lin(0.16, 0.36, 0.38), 1.1, OAK_, k=0.4); [q.board(n, (x, y, 0.05), w, h, frame=('gold', (1, 0.85, 0.5)), k=0.03) for n, x, y, w, h in (('hats', -2.2, 2.2, 0.62, 0.88), ('vote_goat', -1.35, 2.2, 0.62, 0.88), ('sign_head', 0.0, 2.45, 1.25, 0.80), ('chalk_heads', 1.35, 2.2, 0.62, 0.88), ('big_band', 2.2, 2.2, 0.62, 0.88))]
	r.wall(0, cuts, 0.05); r.wall(-1, 'barber', 0.10, 0.0, low=(0.50, 0.88)); r.wall(1, 'barber', 0.10, 1.0, low=(0.50, 0.88)); r.lamps('ball', (-1.3, 1.3), (-1.5, -3.4, -5.2)); D = p.dice; M = p.M; r.isle('barber_b', -0.9, r.b + 0.42, 0); r.isle('barber_b', 1.15, r.b + 0.42, 0); [p.seat((x + u, 0.47, r.b + 0.46), 0, 0.75) for x in (-0.9, 1.15) for u in (-0.62, 0.62)]; p.wall((4.0, 0.46, 0.5), (0.12, 0.23, r.b + 0.42))
	for i, (s, z) in enumerate(((-1, -1.45), (-1, -3.45), (1, -1.45), (1, -3.45))):
		x = s * (r.w - 1.28); p.thing('barber', (x, 0.012, z), 90 * s, k=1.0); p.wall((0.72, 0.50, 0.70), (x, 0.25, z)); D_ = [(D.uniform(-0.6, 0.6), D.uniform(-0.6, 0.6), D.uniform(0.05, 0.11)) for _ in range(9)]; c = (lin(0.36, 0.20, 0.10), lin(0.80, 0.42, 0.14), lin(0.12, 0.10, 0.10), lin(0.86, 0.70, 0.36))[i]; [p.ball((x - s * 0.25 + u, 0.016, z + v), q, 'fur', c, 9, 5, 0.28, k=2.0, yaw=60 * j) for j, (u, v, q) in enumerate(D_)]
		if i != 2: p.seat((x + s * 0.02, 0.58, z), 90 * s, -0.95); p.spot('haircut', (x - s * 0.85, 0, z + 0.25), -90 * s)
	x, z = r.w - 1.28, -1.45; p.M = M @ mat((x, 0.56, z), 90); p.thing('gnome', (0, 0.0, 0.0), 0, k=1.15); p.lathe([(0.34, -0.06), (0.30, 0.16), (0.17, 0.34), (0.12, 0.37)], (0, 0.02, 0), 'linen', CREAM, 22, k=2.0); [p.ball((0.13 * S(a), 0.58 + 0.03 * (j % 2), 0.13 * C(a)), 0.075, 'plain', (0.98, 0.98, 0.97), 9, 7) for j, a in enumerate(range(0, 360, 45))]; p.ball((0, 0.66, 0), 0.11, 'plain', (0.98, 0.98, 0.97), 11, 8); p.M = M; p.spot('gnomecut', (x - 0.85, 0, z), -90)		# he comes every day and brings his own hat
	[(p.lathe([(0.13, 0), (0.14, 0.05), (0.10, 0.10)], (x_, 0.85, -0.70), 'chrome', CHROME, 18), p.lathe([(0.095, 0), (0.095, 0.85)], (x_, 0.95, -0.70), 'stripes', RED, 20, k=3.0, gloss=0.2), p.lathe([(0.10, 0), (0.14, 0.05), (0.13, 0.10), (0.06, 0.16), (0, 0.17)], (x_, 1.80, -0.70), 'chrome', CHROME, 18), p.lathe([(0.15, 0), (0.13, 0.03), (0.05, 0.06), (0.05, 0.85)], (x_, 0.012, -0.70), 'chrome', CHROME, 18), p.drum((x_, 1.0, -0.70), 0.14, 2.0)) for x_ in (-(r.w - 0.55), r.w - 0.55)]
	p.thing('tool_cart', (0.05, 0.012, -4.35), 8, k=0.72, solid=True); [bottle(p, -0.18 + 0.09 * i, 0.70, -4.35, 0.028, 0.16 + 0.03 * (i % 3), (TEAL, RED, SUN, PINK, BLUE)[i]) for i in range(5)]; p.post((0.0, 0.0, -2.55), 60)


# ---- what moves in there (scripts/nibble_shops.gd) -----------------------------------------------------------------------------------------------------------
def moving(name, rays=16): return piece(60, 0, 'toy_' + name, rays=rays, share=(0.40, 0.14))
@moving('gummy')
def _t(p): bear(p, (0, 0, 0), 4.0, RED, 0, TEAL, 'plain'); shiny(p, 0, 0.10); p.drum((0, 0.62, 0), 0.52, 1.24); p.drum((0, 1.42, 0), 0.30, 0.44)
@moving('dough')
def _t(p):
	D_ = lin(0.98, 0.90, 0.74); p.ball((0, 0.80, -0.42), 0.40, 'dough', D_, 28, 18, 0.80, k=1.5); p.ball((0, 0.70, 0.30), 0.44, 'dough', D_, 22, 14, 0.62, k=1.5)
	[p.tube([(u + 0.072 * v, 0.83 - 0.030 * (1 - v * v), -0.42 + math.sqrt(max(0.40 ** 2 * (1 - ((0.03 - 0.030 * (1 - v * v)) / 0.32) ** 2) - (u + 0.072 * v) ** 2, 0)) + 0.004) for v in (-1, -0.5, 0, 0.5, 1)], 0.011, 'plain', lin(0.30, 0.16, 0.08), 6) for u in (-0.13, 0.13)]; p.ball((0, 0.765, -0.012), 0.036, 'plain', lin(0.95, 0.66, 0.60), 9, 7); [p.ball((s * 0.23, 0.745, -0.095), 0.050, 'plain', lin(0.98, 0.66, 0.62), 9, 7, 0.75) for s in (-1, 1)]
	g = np.zeros((9, 17, 3))
	for j in range(9):
		for i in range(17): u, v = -0.60 + 1.20 * i / 16, 0.05 + 1.02 * j / 8; h = 0.62 + 0.40 * math.sqrt(max(1 - (u / 0.60) ** 2, 0)) * (0.50 + 0.42 * math.exp(-((v - 0.32) / 0.42) ** 2)); g[j, i] = (u * 0.93, h if abs(u) < 0.55 else 0.42, v)
	p.add(kit.sheet(g, P['gingham'], lin(0.95, 0.40, 0.34), 1.0, None, 1.6, True, 0.02)); t = np.linspace(0, 1, 8); p.add(kit.tube(np.stack([0.04 + 0.36 * t, 1.04 + 0.22 * np.sin(t * 2.6), -0.52 - 0.10 * t], 1), 0.235 * (1 - t) ** 0.8 + 0.012, 18, P['stripes'], lin(0.34, 0.54, 0.78), 1.0, 2.0)); p.ball((0.41, 1.13, -0.63), 0.06, 'knit', CREAM, 10, 8, k=2.0); ring(p, (0.03, 1.03, -0.51), 0.225, 0.035, 'knit', CREAM, 7, 22, 'y')
@moving('gong')
def _t(p): [p.tube([(s * 0.30, 0.0, 0), (s * 0.30, -0.40, 0.03)], 0.010, 'rope', (1, 1, 1), 5) for s in (-1, 1)]; p.lathe([(0.60, 0), (0.62, 0.05), (0.56, 0.075), (0.20, 0.085), (0.16, 0.12), (0, 0.13)], (0, -0.92, -0.03), 'brass', (1, 1, 1), 40, pitch=90, k=1.5); p.lathe([(0.60, 0.0), (0, 0.0)], (0, -0.92, -0.035), 'brass', (0.8, 0.8, 0.8), 30, pitch=-90)
@moving('eye')
def _t(p): p.ball((0, 0, 0), 0.115, 'plain', (0.95, 0.94, 0.90), 20, 15, gloss=0.12); p.lathe([(0.068, 0), (0.060, 0.012), (0, 0.020)], (0, 0, 0.0925), 'plain', lin(0.20, 0.44, 0.34), 18, pitch=90, gloss=0.10); p.lathe([(0.042, 0), (0.036, 0.009), (0, 0.013)], (0, 0, 0.1035), 'plain', (0.015, 0.015, 0.015), 16, pitch=90, gloss=0.06); p.ball((0.018, 0.024, 0.1125), 0.009, 'plain', (1, 1, 1), 7, 5, gloss=0.1)
@moving('singer')
def _t(p): fish(p, (-0.34, 0, 0), 0.95, lin(0.36, 0.66, 0.58), 0, 0); [p.box((0.10, 0.07, 0.03), (-0.52 + s * 0.055, -0.13, 0.08), 'velvet', RED, roll=s * 24, soft=0.012) for s in (-1, 1)]; p.ball((-0.52, -0.13, 0.095), 0.022, 'velvet', RED, 8, 6)
@moving('lever')
def _t(p): p.tube([(0, 0, 0), (0, 0.24, 0.32)], 0.035, 'chrome', CHROME, 12); p.ball((0, 0.27, 0.36), 0.105, 'plain', RED, 18, 13, gloss=0.12)
@moving('rabbit')
def _t(p):
	W_ = (0.94, 0.92, 0.88); p.ball((0, 0.02, 0), 0.205, 'velvet', W_, 20, 15, 0.92, k=2.0); p.ball((0, -0.36, -0.02), 0.27, 'velvet', W_, 20, 14, 1.15, k=2.0); [p.ball((s * 0.078, -0.030, 0.150), 0.080, 'velvet', W_, 12, 9, 0.80, k=2.0) for s in (-1, 1)]; p.ball((0, 0.012, 0.205), 0.030, 'velvet', lin(0.96, 0.52, 0.58), 9, 7, 0.8)
	[p.ball((s * 0.095, 0.075, 0.160), 0.034, 'plain', (0.03, 0.02, 0.03), 12, 9, gloss=0.08) for s in (-1, 1)]; [p.ball((s * 0.088, 0.088, 0.189), 0.008, 'plain', (1, 1, 1), 6, 5, gloss=0.1) for s in (-1, 1)]; [p.box((0.032, 0.055, 0.012), (s * 0.018, -0.120, 0.185), 'plain', (0.96, 0.95, 0.90), soft=0.004) for s in (-1, 1)]; [[p.tube([(s * 0.07, -0.03 + 0.012 * i, 0.20), (s * 0.26, -0.06 + 0.045 * i, 0.17)], 0.0022, 'plain', DARK, 3) for i in range(3)] for s in (-1, 1)]
	for s in (-1, 1):
		q = [(s * 0.075, 0.14, -0.02), (s * 0.095, 0.33, -0.04), (s * 0.135, 0.55, -0.05), (s * 0.155, 0.70, -0.03), (s * 0.158, 0.76, -0.015)] if s < 0 else [(0.075, 0.14, -0.02), (0.10, 0.32, -0.04), (0.15, 0.49, -0.03), (0.24, 0.53, 0.03), (0.30, 0.43, 0.08)]
		p.tube(q, [0.050, 0.082, 0.085, 0.060, 0.014], 'velvet', W_, 12, k=2.0); d = np.array([0, 0, 0.046]) if s < 0 else np.array([0.0, 0.02, 0.044]); p.tube([np.array(a) + d for a in q[:4]], [0.022, 0.048, 0.050, 0.026], 'velvet', lin(0.97, 0.70, 0.74), 9, k=2.0)
	[p.ball((s * 0.20, -0.10, 0.13), 0.062, 'velvet', W_, 11, 8, 0.8, k=2.0) for s in (-1, 1)]; [p.box((0.16, 0.10, 0.05), (s * 0.095, -0.225, 0.215), 'velvet', RED, roll=s * 20, soft=0.02) for s in (-1, 1)]; p.ball((0, -0.225, 0.235), 0.036, 'velvet', RED, 9, 7)
@moving('globe')
def _t(p):
	r, M = 0.36, p.M; p.ball((0, 0, 0), r, 'plain', lin(0.18, 0.44, 0.66), 30, 21, gloss=0.2); d = p.dice; [p.ball((r * 0.945 * S(a) * C(b), r * 0.945 * S(b), r * 0.945 * C(a) * C(b)), r * 0.27 * d.uniform(0.6, 1.3), 'moss', (0.9, 0.95, 0.6), 10, 7) for a, b in ((-40, 30), (-20, 45), (20, 10), (45, 40), (60, -20), (-60, -10), (10, -42), (130, 20), (200, 10), (250, 35), (160, -35), (95, 50))]; p.tube([(0, -r - 0.04, 0), (0, r + 0.04, 0)], 0.012, 'brass', (1, 1, 1), 8)
@moving('puck')
def _t(p): p.lathe([(0.042, 0), (0.044, 0.004), (0.044, 0.014), (0.040, 0.018), (0, 0.018)], (0, 0, 0), 'plain', GREEN, 22, gloss=0.2)


if __name__ == "__main__": make()
