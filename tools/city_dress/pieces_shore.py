"""The park, the water's edge and the landmarks of New Nibbling. Blender -b --factory-startup -P tools/city_dress/pieces_shore.py [-- name name* ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_street import S, C, bag, carton, crumbs, cone, pallet
from pieces_food import box_of, fish
ALL.clear()
IRON_, ZINC, DARK, RUST_ = (0.30, 0.31, 0.32), (0.62, 0.65, 0.66), (0.055, 0.058, 0.062), (0.34, 0.17, 0.09)
CREAM_, GREEN__, RED__, TAR = lin(0.93, 0.90, 0.80), lin(0.16, 0.36, 0.26), lin(0.74, 0.16, 0.12), (0.03, 0.03, 0.032)
def ring(p, at, r, t, page='paint', tint=CREAM_, sides=5, n=16, axis='z', lo=0.0, hi=360.0):
	a = np.radians(np.linspace(lo, hi, n + 1)); c, s = np.cos(a) * r, np.sin(a) * r; o = np.array(at, float); q = np.stack([c, s, 0 * a], 1) if axis == 'z' else np.stack([0 * a, s, c], 1) if axis == 'x' else np.stack([c, 0 * a, s], 1); full = hi - lo >= 359.9; p.add(tube(q + o, t, sides, P[page], tint, 1.0, 2.0, closed=full))


# ---- the park -------------------------------------------------------------------------------------------------------------------------------------------
@piece(260, 120)
def park_bridge(p):		# over the neck of the pond, along x: one step up is a good place to throw bread from
	L, W, H = 21.0, 3.2, 1.75; y = lambda x: H * (1 - (2 * x / L) ** 2); g = lambda x: 0.30 + 1.0 * abs(2 * x / L) ** 2.2; n = 48
	for i in range(n): x = (i + 0.5) / n * L - L / 2; a = math.degrees(math.atan2(y(x + 0.1) - y(x - 0.1), 0.2)); p.box((L / n * 0.95, 0.055, W), (x, y(x) - 0.03, 0), 'slats', (0.62 + 0.10 * (i * 7 % 3), 0.46 + 0.07 * (i * 5 % 3), 0.34), roll=a, soft=0.006, k=1.0, turn=True, shift=(i * 0.31, 0))
	m = 14
	for i in range(m):
		x0, x1 = i / m * L - L / 2, (i + 1) / m * L - L / 2; x = (x0 + x1) / 2; d = math.hypot(x1 - x0, y(x1) - y(x0)); a = math.degrees(math.atan2(y(x1) - y(x0), x1 - x0)); p.wall((d + 0.04, 0.24, W + 0.3), (x, (y(x0) + y(x1)) / 2 - 0.13, 0), 0, 0, a); [p.wall((d + 0.04, 1.12, 0.14), (x, (y(x0) + y(x1)) / 2 + 0.54, s * (W / 2 + 0.08)), 0, 0, a) for s in (-1, 1)]
	for s in (-1, 1):
		z = s * (W / 2 + 0.08); X = np.linspace(-L / 2, L / 2, 29); p.tube([(x, y(x) + 1.06, z) for x in X], 0.048, 'slats', (0.42, 0.24, 0.13), 8); p.tube([(x, y(x) + 0.14, z) for x in X], 0.028, 'paint', CREAM_, 6); p.tube([(x, y(x) + 0.94, z) for x in X], 0.022, 'paint', CREAM_, 6); p.tube([(x, y(x) - 0.12, z) for x in X], 0.075, 'paint', CREAM_, 8); p.tube([(x, y(x) - 0.12 - g(x), z) for x in X], 0.075, 'paint', CREAM_, 8)
		for i in range(27):		# rings that hold hands
			x = (i + 0.5) / 27 * L - L / 2; ring(p, (x, y(x) + 0.54, z), 0.39, 0.017, n=14, sides=4)
			if i % 3 == 0: p.tube([(x - L / 54, y(x - L / 54) - 0.1, z), (x - L / 54, y(x - L / 54) + 1.06, z)], 0.03, 'paint', CREAM_, 6)
		for i in range(18): x = (i + 0.5) / 18 * L - L / 2; r = (g(x) - 0.12) / 2; ring(p, (x, y(x) - 0.12 - g(x) / 2, z), r, 0.026, n=14, sides=5); u = (i + 1) / 18 * L - L / 2; p.tube([(u, y(u) - 0.12, z), (u, y(u) - 0.12 - g(u), z)], 0.024, 'paint', CREAM_, 5)
		for e in (-1, 1):
			x = e * (L / 2 + 0.05); p.box((0.52, 1.9, 0.52), (x, 0.32, z), 'sandstone', (0.95, 0.92, 0.86), soft=0.02, k=0.8, solid=True); p.box((0.66, 0.12, 0.66), (x, 1.32, z), 'sandstone', (0.98, 0.95, 0.90), soft=0.02, k=0.8); p.lathe([(0.10, 0), (0.13, 0.04), (0.08, 0.10), (0.24, 0.26), (0.30, 0.42), (0.33, 0.44), (0.30, 0.46), (0, 0.44)], (x, 1.38, z), 'stone_white', (0.92, 0.90, 0.85), 18, k=1.5); [p.thing(q, (x + 0.13 * S(a), 1.80, z + 0.13 * C(a)), a, k=k, plain=1) for q, a, k in (('gazania_a', 20, 1.3), ('heather_a', 140, 1.4), ('periwinkle_a', 260, 1.3))]
	for x in (-L / 2 + 0.9, L / 2 - 0.9): p.box((0.9, 1.5, W + 0.5), (x, y(x) - 0.95, 0), 'sandstone', (0.85, 0.82, 0.76), soft=0.02, k=0.6)
@piece(120, 60)
def wall_park(p): p.box((4.0, 0.62, 0.34), (0, 0.31, 0), 'sandstone', (0.74, 0.70, 0.63), soft=0.012, k=0.9, solid=True); p.box((4.02, 0.11, 0.46), (0, 0.67, 0), 'sandstone', (0.88, 0.85, 0.80), soft=0.02, k=0.8, solid=True)
@piece(120, 60)
def wall_park_half(p): p.box((2.0, 0.62, 0.34), (0, 0.31, 0), 'sandstone', (0.74, 0.70, 0.63), soft=0.012, k=0.9, solid=True); p.box((2.02, 0.11, 0.46), (0, 0.67, 0), 'sandstone', (0.88, 0.85, 0.80), soft=0.02, k=0.8, solid=True)
def gateway(name, sign, w, h=3.6, tint=GREEN__, bulbs=0, page='sandstone', stone=(0.86, 0.80, 0.70)):
	"""Two pillars of stone and an iron bow with a name on it. w: how wide one walks through."""
	@piece(190, 90, name)
	def f(p):
		for s in (-1, 1): x = s * (w / 2 + 0.36); p.box((0.72, h - 0.9, 0.72), (x, (h - 0.9) / 2, 0), page, stone, soft=0.02, k=0.9, solid=True); p.box((0.88, 0.14, 0.88), (x, h - 0.83, 0), 'sandstone', (0.95, 0.92, 0.86), soft=0.02); p.box((0.84, 0.26, 0.84), (x, 0.13, 0), 'sandstone', (0.85, 0.82, 0.76), soft=0.02); p.lathe([(0.10, 0), (0.12, 0.08), (0.06, 0.12)], (x, h - 0.76, 0), 'iron', DARK, 12); p.ball((x, h - 0.44, 0), 0.21, 'glow_white', (0.95, 0.90, 0.80), 16, 10, 1.0, GLOW + 0.5)
		a = np.linspace(0, math.pi, 21); R = w / 2 + 0.1
		for q, t in ((1.0, 0.035), (0.90, 0.02)): p.tube([(-R * math.cos(u), h - 0.95 + R * 0.42 * q * math.sin(u), 0) for u in a], t, 'iron', DARK, 6)
		for u in a[1:-1]: p.tube([(-R * math.cos(u), h - 0.95 + R * 0.378 * math.sin(u), 0), (-R * math.cos(u), h - 0.95 + R * 0.42 * math.sin(u), 0)], 0.010, 'iron', DARK, 4)
		W = min(w * 0.82, 4.2); p.board(sign, (0, h - 0.95 + R * 0.42 + 0.02, 0.0), W, W * 0.25, thick=0.05, frame=('gold', (0.9, 0.75, 0.4)), both=True, k=0.045)
		if bulbs: B = W / 2 + 0.12; Q = W * 0.125 + 0.12; y = h - 0.93 + R * 0.42; [p.ball((x, yy, z), 0.032, 'glow', (1.0, 0.80, 0.46), 7, 5, 1.0, GLOW + 0.9) for z in (0.06, -0.06) for x, yy in [(q, y + e * Q) for q in np.linspace(-B, B, bulbs) for e in (-1, 1)]]
gateway('gate_snack', 'gate_snack', 4.6); gateway('gate_snack_wide', 'gate_snack', 7.4, 4.3); gateway('gate_market', 'gate_market', 5.0, 4.2, RED__, 13, 'brick_red', (1.0, 0.95, 0.9)); gateway('gate_harbour', 'gate_harbour', 6.0, 4.4, page='brick_yellow', stone=(0.9, 0.86, 0.8)); gateway('gate_beach', 'gate_beach', 4.6, 3.8, CREAM_, 11, 'plaster_wall', (0.86, 0.94, 0.96))
@piece(240, 120)
def bandstand(p):		# eight iron columns and a roof like a hat; whoever stands in it is heard
	R, B = 4.3, 0.62; p.lathe([(R + 0.25, 0), (R + 0.25, B - 0.10), (R + 0.36, B - 0.08), (R + 0.36, B), (0, B)], (0, 0, 0), 'brick_red', (0.95, 0.9, 0.85), 8, k=0.8, sharp=20, yaw=22.5); p.lathe([(R + 0.38, B - 0.09), (R + 0.38, B + 0.005), (R - 0.05, B + 0.006)], (0, 0, 0), 'sandstone', (0.95, 0.92, 0.86), 8, k=0.8, sharp=20, yaw=22.5); p.lathe([(R - 0.05, B + 0.012), (0, B + 0.012)], (0, 0, 0), 'slats', (0.62, 0.44, 0.30), 8, k=1.0, yaw=22.5)
	[p.wall((2 * (R + 0.2) * S(22.5) * 2 * 0.5, B, 2 * (R + 0.2) * C(22.5)), (0, B / 2, 0), a) for a in (0, 45, 90, 135)]
	for i in range(8):
		a = 22.5 + i * 45; x, z = R * 0.94 * S(a), R * 0.94 * C(a); p.lathe([(0.13, 0), (0.13, 0.10), (0.07, 0.18), (0.055, 2.5), (0.11, 2.62), (0.11, 2.70)], (x, B, z), 'paint', GREEN__, 10); p.drum((x, B + 1.4, z), 0.09, 2.8); b = a + 45; u, v = R * 0.94 * S(b), R * 0.94 * C(b); p.tube([(x, B + 2.72, z), (u, B + 2.72, v)], 0.05, 'paint', GREEN__, 6); mid = np.array([(x + u) / 2, 0, (z + v) / 2])
		p.tube([(x + (u - x) * t, B + 2.66 - 0.42 * abs(2 * t - 1) ** 2, z + (v - z) * t) for t in np.linspace(0, 1, 9)], 0.022, 'paint', CREAM_, 5)
		if i != 7: p.tube([(x, B + 0.92, z), (u, B + 0.92, v)], 0.032, 'paint', GREEN__, 6); [p.tube([(x + (u - x) * t, B, z + (v - z) * t), (x + (u - x) * t, B + 0.92, z + (v - z) * t)], 0.012, 'paint', CREAM_, 4) for t in np.linspace(0.08, 0.92, 12)]; p.wall((math.hypot(u - x, v - z), 0.95, 0.08), (mid[0], B + 0.47, mid[2]), math.degrees(math.atan2(-(v - z), u - x)))
		c = CREAM_ if i % 2 else GREEN__; r0, r1 = R + 0.55, 0.62; A = np.array([r0 * S(a), B + 2.68, r0 * C(a)]); D = np.array([r0 * S(b), B + 2.68, r0 * C(b)]); E_ = np.array([r1 * S(b), B + 4.25, r1 * C(b)]); F = np.array([r1 * S(a), B + 4.25, r1 * C(a)]); m = 6; pts = [[(A + (D - A) * s) * (1 - t) + (F + (E_ - F) * s) * t - np.array([0, 0.42 * math.sin(math.pi * t) , 0]) for s in np.linspace(0, 1, 3)] for t in np.linspace(0, 1, m + 1)]; p.add(sheet(np.array(pts), P['iron_corr'], c, 0.8, k=1.0, both=True, thick=0.03))
	p.lathe([(0.66, B + 4.2), (0.70, B + 4.32), (0.45, B + 4.6), (0.40, B + 5.0), (0.50, B + 5.06), (0.05, B + 5.55), (0.03, B + 5.95), (0, B + 6.0)], (0, 0, 0), 'paint', GREEN__, 16); p.ball((0, B + 6.08, 0), 0.11, 'gold', (1, 0.85, 0.5), 12, 8)
	for i in range(4): h = B * (3 - i) / 4 + 0.0; p.box((1.9, 0.155, 0.36), (0, h - 0.075 + 0.0, R * 0.924 + 0.30 + i * 0.34), 'sandstone', (0.95, 0.92, 0.86), soft=0.01, k=0.8)
	p.wall((1.9, 0.10, 1.62), (0, B * 0.47, R * 0.924 + 0.80), 0, 24); [p.thing(q, (x, B + 0.012, z), a, k=k) for q, x, z, a, k in (('stool_round', -1.4, 0.2, 0, 0.8), ('stool_round', 1.2, 0.5, 40, 0.8), ('stool_round', 0.0, -1.3, 80, 0.8), ('ukulele', -1.4, 0.65, 0, 1.0), ('megaphone', 1.2, 0.1, 40, 1.2))]
	for x, z, a in ((-0.8, 0.9, 200), (0.7, 1.1, 160), (0.1, -0.5, 180)): p.tube([(x, B, z), (x, B + 1.05, z)], 0.012, 'iron', DARK, 5); p.box((0.46, 0.32, 0.012), (x, B + 1.18, z), 'iron', DARK, a, -22, soft=0.0)
	for i in range(8): a = i * 45; p.ball((R * 0.80 * S(a), B + 2.55, R * 0.80 * C(a)), 0.07, 'glow', (1.0, 0.80, 0.50), 9, 6, 1.0, GLOW + 0.9)
def hollow(r, squash, y, front, back, rows=22, n=60):
	"""A ball about (0, y, 0) that one can walk through along z. front, back: its two holes, (height of the middle, half the width, half the height). Gives the outside, the inside, and the two rims."""
	a = np.linspace(0, 2 * math.pi, n + 1); c, d = np.cos(a), np.sin(a); reach = []
	for h, w, u in (front, back):		# how far out from the middle of the ball the rim is, in each direction
		lo, hi = np.zeros(n + 1), np.full(n + 1, 0.999)
		for _ in range(40): q = (lo + hi) / 2; out_ = (np.abs(r * q * c) / w) ** 3 + (np.abs(y + r * squash * q * d - h) / u) ** 3 > 1; hi = np.where(out_, q, hi); lo = np.where(out_, lo, q)
		reach.append(np.arcsin(lo))
	t = reach[0] + (math.pi - reach[1] - reach[0]) * np.linspace(0, 1, rows)[:, None]; G = np.stack([r * np.sin(t) * c, y + r * squash * np.sin(t) * d, r * np.cos(t)], 2); N = (G - (0, y, 0)) / (1, squash ** 2, 1); N /= np.linalg.norm(N, axis=2, keepdims=True); f = np.linspace(1, 0, 9)[:, None, None]
	return G, N, G[0] * (1 - f) + G[-1] * f, G[0], G[-1]
@piece(130, 60)
def play_lick(p):		# somebody very big sticks out a tongue: one climbs up behind, walks through the head and slides down it. It is a real hole, 1.8 m high in front (a player has 1.62) and higher behind, so that the camera gets through as well
	skin, pink, B, F = lin(0.42, 0.68, 0.38), lin(0.90, 0.36, 0.42), 2.95, 2.075; G, N, inner, lips, nape = hollow(1.85, 0.98, B, (2.84, 0.74, 0.99), (2.92, 0.88, 1.47)); g = sheet(G, P['paint'], skin, 0.92, k=0.8); g.n[:] = N.reshape(-1, 3); p.add(g); p.add(sheet(inner, P['plain'], lin(0.55, 0.13, 0.15), 0.45))
	p.add(tube(lips, 0.085, 10, P['plain'], lin(0.80, 0.25, 0.30), 0.40, closed=True)); p.add(tube(nape, 0.055, 8, P['paint'], skin, 0.9, closed=True)); p.box((2.2, 1.9, 1.4), (0, 0.95, -0.1), 'planks_paint', lin(0.75, 0.50, 0.30), soft=0.06, k=0.7, solid=True); p.tube([(0, 4.08, 0.5), (0, 3.92, 0.5)], 0.028, 'plain', pink, 7); p.ball((0, 3.90, 0.5), 0.06, 'plain', pink, 10, 7, gloss=0.35)
	for s in (-1, 1): p.ball((s * 0.70, 4.52, 0.62), 0.52, 'plain', (0.92, 0.92, 0.88), 18, 12, gloss=0.35); p.ball((s * 0.62, 4.56, 1.04), 0.19, 'plain', (0.015, 0.015, 0.02), 12, 8, gloss=0.2); p.ball((s * 0.19, 4.09, 1.42), 0.075, 'plain', (0.03, 0.05, 0.03), 8, 6); p.box((0.26, 0.29, 0.11), (s * 0.42, 3.65, 1.60), 'plain', (0.92, 0.90, 0.82), soft=0.04)
	U = np.linspace(0, 1, 13); path = [(0, 2.05 - 1.85 * (3 * u ** 2 - 2 * u ** 3) * 0.97, 0.9 + 4.1 * u) for u in U]; flat_ = [(0, 2.08, z) for z in (-1.12, -0.6, 0.0, 0.5)]		# the floor lies a little above where the tongue begins: at an edge of 2 cm the camera takes what comes for a steep climb, right into the ceiling
	g = np.array([[(v * w, y + 0.15 * v * v * e, z) for v in np.linspace(-1, 1, 7)] for (w, e), (x, y, z) in zip([(0.50, 0.3), (0.55, 0.5), (0.58, 0.8), (0.60, 1.0)] + [(0.62 + 0.10 * math.sin(u * math.pi) + 0.06 * u, 1.0) for u in U], flat_ + path)]); p.add(sheet(g[::-1], P['plain'], pink, 0.35, both=True, thick=0.06)); p.lathe([(0, 0), (0.66, 0.0), (0.60, 0.07), (0, 0.09)], (0, 0.10, 4.92), 'plain', pink, 18, gloss=0.35)
	for (a, b) in zip(path[:-1:2], path[2::2]): d = math.hypot(b[1] - a[1], b[2] - a[2]); p.wall((1.4, 0.12, d + 0.05), (0, (a[1] + b[1]) / 2 - 0.05, (a[2] + b[2]) / 2), 0, math.degrees(math.atan2(a[1] - b[1], b[2] - a[2])))
	[p.box((0.95, 0.06, 0.24), (0, 0.27 + i * 0.27, -2.35 + i * 0.21), 'slats', (0.70, 0.50, 0.34), soft=0.008, k=1.0) for i in range(7)]; p.wall((1.0, 0.10, 2.606), (0, 1.021, -1.687), 0, -51.5); [p.box((0.07, 0.14, 2.65), (s * 0.50, 1.02, -1.72), 'slats', (0.55, 0.38, 0.25), pitch=-51.5, soft=0.01) for s in (-1, 1)]; [p.tube([(s * 0.52, 0.0, -2.5), (s * 0.52, 0.95, -2.5), (s * 0.52, 2.95, -0.95)], 0.03, 'iron', lin(0.95, 0.72, 0.15), 7) for s in (-1, 1)]
	p.wall((1.5, 0.25, 1.815), (0, F - 0.125, 0.0325)); [(p.wall((0.62, 1.5, 2.2), (s * 1.12, 2.45, 0.0)), p.wall((0.40, 1.0, 1.7), (s * 1.01, 3.70, 0.0))) for s in (-1, 1)];  p.board('sign_lick', (2.05, 1.0, 1.0), 0.62, 0.44, 20); p.tube([(2.05, 0, 0.98), (2.05, 1.0, 0.98)], 0.03, 'iron', DARK, 6)
@piece(120, 60)
def play_swings(p):
	for s in (-1, 1): [p.tube([(s * 1.9, 2.4, 0), (s * 2.15, 0, z)], 0.045, 'paint', lin(0.20, 0.50, 0.62), 8) for z in (-0.95, 0.95)]; p.wall((0.25, 2.4, 0.4), (s * 2.0, 1.2, 0)); p.wall((0.16, 0.5, 2.0), (s * 2.12, 0.25, 0))
	p.tube([(-1.95, 2.4, 0), (1.95, 2.4, 0)], 0.055, 'paint', lin(0.20, 0.50, 0.62), 10)
	for x, z in ((-0.85, 0.0), (0.85, 0.25)): [p.tube([(x + s * 0.24, 2.38, 0), (x + s * 0.24, 0.52 + z * 0.1, z)], 0.010, 'chrome', (0.7, 0.7, 0.7), 4) for s in (-1, 1)]; p.box((0.56, 0.04, 0.24), (x, 0.50 + z * 0.1, z), 'plain', (0.05, 0.05, 0.05), soft=0.012)
	p.box((4.2, 0.02, 2.4), (0, 0.01, 0), 'crumpled', (0.72, 0.52, 0.28), soft=0.0, k=0.6)
@piece(120, 60)
def play_dome(p):		# ropes and rods, for apes
	R = 2.0; V = [(R * S(a) * C(e), R * S(e), R * C(a) * C(e)) for e, n, o in ((4, 8, 0), (34, 8, 22.5), (64, 4, 0)) for a in [o + i * 360 / n for i in range(n)]] + [(0, R, 0)]; E = [(i, j) for i in range(len(V)) for j in range(i) if 0 < math.dist(V[i], V[j]) < 1.72]; c = [lin(0.86, 0.22, 0.16), lin(0.96, 0.74, 0.18), lin(0.16, 0.48, 0.68), lin(0.30, 0.62, 0.32)]
	for n, (i, j) in enumerate(E): p.tube([V[i], V[j]], 0.030, 'paint', c[n % 4], 6)
	[p.ball(v, 0.065, 'paint', (0.85, 0.85, 0.82), 8, 6) for v in V]; p.wall((2.6, 1.3, 2.6), (0, 0.65, 0)); p.wall((1.5, 0.6, 1.5), (0, 1.6, 0), 45); p.box((4.4, 0.02, 4.4), (0, 0.01, 0), 'crumpled', (0.72, 0.52, 0.28), 22, soft=0.0, k=0.6)
@piece(120, 60)
def play_sand(p):		# a pit with a castle, half finished, architect at lunch
	W = 3.4; p.box((W - 0.2, 0.14, W - 0.2), (0, 0.07, 0), 'crumpled', (0.74, 0.54, 0.29), soft=0.0, k=0.6, solid=True); [p.box((W, 0.26, 0.24), (0, 0.13, s * W / 2), 'slats', (0.62, 0.44, 0.30), soft=0.02, k=1.0, solid=True) for s in (-1, 1)]; [p.box((0.24, 0.26, W), (s * W / 2, 0.13, 0), 'slats', (0.62, 0.44, 0.30), soft=0.02, k=1.0, solid=True, turn=True) for s in (-1, 1)]; castle(p, (-0.4, 0.14, -0.3)); p.thing('bucket', (0.8, 0.14, 0.5), 20, k=0.6, tint=None); p.thing('duck', (1.0, 0.14, -0.6), 230, k=1.2); p.tube([(0.35, 0.16, 0.95), (0.62, 0.20, 1.05)], 0.012, 'plain', lin(0.90, 0.25, 0.20), 6); p.box((0.10, 0.015, 0.14), (0.28, 0.17, 0.93), 'plain', lin(0.90, 0.25, 0.20), 70, soft=0.004)
def castle(p, at, k=1.0):
	M = p.M; p.M = M @ mat(at, 0, 0, 0, k); T = (0.66, 0.47, 0.25); p.lathe([(0.62, 0), (0.50, 0.10), (0, 0.13)], (0, 0, 0), 'crumpled', T, 18, k=1.0)
	for x, z, r, h in ((-0.30, -0.28, 0.12, 0.42), (0.30, -0.28, 0.12, 0.42), (-0.30, 0.28, 0.12, 0.36), (0.30, 0.28, 0.12, 0.36), (0, -0.05, 0.17, 0.62)): p.lathe([(r * 1.12, 0.05), (r, h * 0.7), (r * 1.15, h * 0.75), (r * 1.15, h), (0, h)], (x, 0.05, z), 'crumpled', T, 12, k=1.0); [p.box((0.045, 0.05, 0.03), (x + r * S(a), h + 0.07, z + r * C(a)), 'crumpled', T, a, soft=0.0) for a in range(0, 360, 60)]
	[p.box((0.5, 0.22, 0.09), (0, 0.19, z), 'crumpled', T, soft=0.01, k=1.0) for z in (-0.28, 0.28)]; [p.box((0.09, 0.22, 0.5), (x, 0.19, 0), 'crumpled', T, soft=0.01, k=1.0) for x in (-0.30, 0.30)]; p.box((0.12, 0.14, 0.012), (0, 0.18, 0.33), 'plain', (0.10, 0.07, 0.04), soft=0.0); p.tube([(0, 0.65, -0.05), (0, 0.92, -0.05)], 0.006, 'slats', (0.8, 0.6, 0.4), 4); p.cloth([(0, 0.80, -0.05), (0.16, 0.83, -0.05), (0.16, 0.88, -0.05), (0, 0.92, -0.05)], 'cloth', RED__, FLAG, (0, 0.6, 0.6, 0), 0, 2, 1); p.M = M
@piece(130, 60)
def rose_arch(p):		# a tunnel of slats that flowers have taken over
	T = (0.90, 0.88, 0.82)
	for z in (-1.4, 0, 1.4):
		[p.box((0.09, 2.3, 0.09), (s * 1.3, 1.15, z), 'planks_paint', T, soft=0.008, solid=True) for s in (-1, 1)]; a = np.linspace(0, math.pi, 11); p.tube([(-1.3 * math.cos(u), 2.3 + 0.55 * math.sin(u), z) for u in a], 0.04, 'paint', T, 6)
	for u in np.linspace(0, math.pi, 9): x, y = -1.3 * math.cos(u), 2.3 + 0.55 * math.sin(u); p.tube([(x, y + 0.03, -1.6), (x, y + 0.03, 1.6)], 0.022, 'paint', T, 5)
	for s in (-1, 1): [p.tube([(s * 1.3, y, -1.4), (s * 1.3, y, 1.4)], 0.016, 'paint', T, 4) for y in (0.5, 1.0, 1.5, 2.0)]
	p.plain = 1; d = p.dice
	for i in range(42): u = d.uniform(-0.55, math.pi + 0.55); z = d.uniform(-1.5, 1.5); x, y = (-1.34 * math.cos(u), 2.3 + 0.60 * math.sin(u)) if 0 <= u <= math.pi else (-1.34 if u < 0 else 1.34, 2.3 + (u if u < 0 else math.pi - u) * 2.9); p.thing(['periwinkle_a', 'heather_a', 'gazania_c', 'periwinkle_b'][i % 4], (x, y, z), d.uniform(0, 360), 0, math.degrees(math.atan2(-x, 1.2)) * 0.8 + d.uniform(-25, 25), d.uniform(1.3, 2.0))
	p.thing('iron_chair', (0.72, 0, 0.3), -70, solid=True); p.seat((0.72, 0, 0.3), -70, -0.7)
@piece(95, 45)
def picnic_a(p): p.cloth([(-0.95, 0.012, 0.95), (0.95, 0.018, 0.95), (0.95, 0.012, -0.95), (-0.95, 0.02, -0.95)], 'gingham', (1.0, 0.42, 0.40), FLAG, (0, 0, 0, 0), 0.0, 4, 4, k=0.8); p.thing('wicker_b', (-0.45, 0.02, -0.4), 20, k=1.4); p.thing('loaf_b', (0.1, 0.02, -0.35), 40, k=1.2); p.thing('carrot_cake', (0.35, 0.02, 0.1), 10); p.thing('teapot', (-0.1, 0.02, 0.25), 70); p.thing('teacup', (-0.4, 0.02, 0.4), 0, k=0.6); p.thing('teacup', (0.15, 0.02, 0.55), 0, k=0.6); p.pile(['apple', 'pear'], (0.60, 0.02, -0.45), 0.25, 0.2, 4, 1); p.thing('hat_fisher', (-0.7, 0.02, 0.65), 0); p.thing('boots', (1.25, 0, 0.4), 60, k=0.7); p.tube([(-0.6, 0.03, 0.05), (-0.42, 0.03, -0.05)], 0.02, 'sausage', (1, 1, 1), 7)
@piece(95, 45)
def picnic_b(p): p.cloth([(-0.8, 0.012, 1.0), (0.8, 0.018, 1.0), (0.8, 0.012, -1.0), (-0.8, 0.02, -1.0)], 'stripes', lin(0.45, 0.72, 0.85), FLAG, (0, 0, 0, 0), 0.0, 4, 4, k=0.6); p.thing('basket_b', (0.5, 0.02, -0.6), 30); p.thing('melon', (-0.3, 0.02, -0.3), 0); p.box((0.24, 0.03, 0.16), (0.05, 0.03, 0.1), 'melon_in', (1, 1, 1), 30); p.thing('radio', (-0.5, 0.02, 0.5), 30, k=0.8); p.thing('ukulele', (0.25, 0.06, 0.55), 70, 88); p.thing('football', (1.3, 0, 0.3), 0, k=1.1); p.thing('books_a', (0.55, 0.02, 0.1), 10, k=0.7); p.thing('spectacles', (0.35, 0.02, -0.15), 200, k=1.3)
@piece(130, 60)
def bales(p):		# straw, for whoever misses the bend
	def bale(x, y, z, a): p.box((1.05, 0.46, 0.50), (x, y + 0.23, z), 'straw', (1, 1, 1), a, soft=0.04, k=1.3); [p.box((0.02, 0.475, 0.515), (x + s * 0.28 * C(a), y + 0.23, z - s * 0.28 * S(a)), 'rope', (0.7, 0.6, 0.4), a, soft=0.0) for s in (-1, 1)]; p.wall((1.05, 0.46, 0.50), (x, y + 0.23, z), a)
	bale(-1.1, 0, 0, 4); bale(0, 0, 0.05, -3); bale(1.1, 0, -0.04, 5); bale(-0.55, 0.46, 0.0, 2); bale(0.6, 0.46, 0.02, -6); p.board('sign_cheese', (0, 0.62, 0.32), 0.62, 0.44)
@piece(130, 60)
def cheese_wheels(p):		# ready for the hill
	for x, y, r, t, a in ((-0.75, 0, 0.55, (0.88, 0.60, 0.16), 12), (0.42, 0, 0.55, (0.74, 0.12, 0.08), -14)): p.lathe([(r * 0.93, -0.17), (r, -0.13), (r, 0.13), (r * 0.93, 0.17), (0, 0.17)], (x, r, 0), 'wax', t, 24, pitch=82, yaw=a, k=1.5); p.lathe([(0, -0.17), (r * 0.93, -0.17)], (x, r, 0), 'wax', t, 24, pitch=82, yaw=a, k=1.5); p.wall((1.05, 1.05, 0.4), (x, 0.53, 0), a)
	p.box((2.6, 0.12, 0.10), (-0.15, 0.06, 0.30), 'slats', (0.6, 0.42, 0.28)); p.board('cheese_week', (1.55, 0.55, 0), 0.6, 0.85, -12, -8, frame=('slats', (0.5, 0.32, 0.2)))
@piece(170, 90)
def duck_big(p): p.thing('duck', (0, 0, 0), 0, k=11.0, plain=0); p.wall((2.0, 1.7, 3.0), (0, 0.85, 0.1)); p.wall((1.4, 1.3, 1.4), (0, 2.35, 0.35))
@piece(110, 55)
def gnomes(p):		# a village at the foot of a tree
	for i, (a, k) in enumerate(((10, 1.0), (75, 0.8), (150, 0.92), (215, 1.1), (300, 0.75))):
		x, z = 1.15 * S(a), 1.15 * C(a); M = p.M; p.M = M @ mat((x, 0, z), a, 0, 0, k); p.lathe([(0.24, 0), (0.27, 0.12), (0.22, 0.34)], (0, 0, 0), 'plaster_worn', (0.96, 0.92, 0.84), 14); p.lathe([(0.42, 0.28), (0.40, 0.36), (0.26, 0.56), (0.0, 0.66)], (0, 0, 0), 'velvet', [RED__, lin(0.85, 0.55, 0.15), lin(0.55, 0.20, 0.45), RED__, lin(0.20, 0.45, 0.55)][i], 16); [p.ball((0.30 * S(b), 0.47 + 0.05 * (j % 2), 0.30 * C(b)), 0.045, 'plain', (0.95, 0.93, 0.88), 8, 5, 0.6) for j, b in enumerate(range(0, 360, 60))]; p.box((0.13, 0.22, 0.03), (0, 0.11, 0.25), 'slats', (0.45, 0.28, 0.16), soft=0.01, k=3.0); p.ball((0.13, 0.22, 0.225), 0.045, 'glow', (1.0, 0.76, 0.42), 9, 6, 1.0, GLOW + 0.7); p.M = M
	[p.thing('gnome', (0.75 * S(a), 0, 0.75 * C(a)), a + 20, k=0.62) for a in (40, 110, 250)]; p.string((1.0, 0.55, 0.4), (-0.2, 0.55, 1.15), 0.08, 8, 0.004, bulbs=6, size_=0.018, drop=0.02)


# ---- the harbour ----------------------------------------------------------------------------------------------------------------------------------------
def hull(p, L, B, D, tint, code=1.0, page='paint', rim=(0.45, 0.30, 0.20), transom=0.75):
	"""A boat's body along x, its bow at +x, keel at y = 0. """
	U = np.linspace(0, 1, 13); V = np.linspace(-1, 1, 11); half = lambda u: B / 2 * (transom + (1 - transom) * math.sin(min(u / 0.45, 1) * math.pi / 2)) if u < 0.45 else B / 2 * math.cos((u - 0.45) / 0.55 * math.pi / 2) ** 0.72 + 0.01; top = lambda u: D * (1.0 + 0.42 * max(u - 0.4, 0) ** 1.6 * 2 + 0.10 * (1 - u) ** 2); keel = lambda u: D * 0.55 * max(u - 0.72, 0) ** 2 * 7
	g = np.array([[((u - 0.5) * L + (0.10 * L * max(abs(v) - 0.0, 0) ** 2 * max(u - 0.8, 0) * 1.5), keel(u) + (top(u) - keel(u)) * abs(v) ** 2.3, half(u) * np.sign(v) * abs(v) ** 0.62) for v in V] for u in U]); s = sheet(g[::-1], P[page], tint, code, k=0.9, both=True, thick=0.035); p.add(s)
	e = g[0]; m = e.mean(0); f = Geo(); f.put(np.vstack([[m], e]), np.tile([-1.0, 0, 0], (len(e) + 1, 1)), np.vstack([[m], e])[:, [2, 1]] * 0.9, [[0, i + 1, i + 2] for i in range(len(e) - 1)] + [[0, i + 2, i + 1] for i in range(len(e) - 1)], P[page], tint, code); p.add(f); [p.tube([tuple(q) for q in g[:, i]], 0.030, 'slats', rim, 6) for i in (0, len(V) - 1)]; return g
def rowboat(p, code=CLOTH, oars=True):
	hull(p, 3.3, 1.35, 0.52, (0.95, 0.95, 0.93), code); [p.box((0.24, 0.035, 1.12 if x < 0.6 else 0.86), (x, 0.36, 0), 'slats', (0.66, 0.48, 0.32), soft=0.006, turn=True) for x in (-0.95, 0.0, 0.85)]
	if oars: [p.tube([(-1.1, 0.45, s * 0.35), (1.1, 0.50, s * 0.30)], 0.020, 'slats', (0.75, 0.56, 0.36), 6) for s in (-1, 1)]; [p.box((0.42, 0.02, 0.13), (1.25, 0.50, s * 0.30), 'slats', (0.75, 0.56, 0.36), soft=0.004) for s in (-1, 1)]
@piece(120, 60)
def boat_row(p): rowboat(p); p.wall((3.0, 0.5, 1.2), (-0.05, 0.25, 0)); p.thing('bucket', (0.45, 0.10, 0.1), 0, k=0.7); p.thing('life_jacket', (-0.95, 0.38, 0.0), 20, -80, k=0.8)
@piece(120, 60)
def boat_dry(p):		# upside down on two trestles, being thought about
	M = p.M; p.M = M @ mat((0, 1.22, 0), 0, 180); rowboat(p, CLOTH, False); p.M = M
	for x in (-0.9, 0.9): p.box((0.09, 0.09, 1.5), (x, 0.68, 0), 'slats', (0.7, 0.5, 0.32)); [p.tube([(x + s * 0.28, 0, z), (x, 0.66, z)], 0.035, 'slats', (0.7, 0.5, 0.32), 6) for s in (-1, 1) for z in (-0.6, 0.6)]
	p.wall((3.2, 1.2, 1.35), (0, 0.6, 0)); p.thing('bucket', (1.3, 0, 0.85), 0, k=0.8); p.board('sign_paint', (0.1, 1.02, 0.60), 0.5, 0.35, pitch=-40)
def fishboat(name, sign, tint):
	@piece(200, 110, name)
	def f(p):		# afloat: y = 0 is the water
		M = p.M; p.M = M @ mat((0, -0.55, 0)); g = hull(p, 7.4, 2.5, 1.45, tint, 0.8, 'planks_paint', transom=0.86); p.box((5.4, 0.06, 1.9), (-0.7, 0.95, 0), 'slats', (0.58, 0.42, 0.30), soft=0.0, k=1.0); p.wall((6.6, 1.0, 2.1), (-0.2, 0.5, 0)); [p.wall((6.0, 0.6, 0.12), (-0.5, 1.25, s * 1.12)) for s in (-1, 1)]; p.tube([tuple(q * (1, 1, 1.01)) for q in g[:, 1]], 0.035, 'paint', RED__, 6); p.tube([tuple(q * (1, 1, 1.01)) for q in g[:, -2]], 0.035, 'paint', RED__, 6)
		p.box((1.7, 1.75, 1.45), (0.7, 1.85, 0), 'planks_paint', CREAM_, soft=0.03, k=0.7, solid=True); p.box((2.0, 0.09, 1.75), (0.7, 2.76, 0), 'paint', RED__, soft=0.02); [p.box((0.02, 0.50, 0.52), (1.56, 2.25, s * 0.33), 'glass', (0.30, 0.42, 0.45), soft=0.0) for s in (-1, 1)]; [p.box((0.55, 0.50, 0.02), (x, 2.25, s * 0.735), 'glass', (0.30, 0.42, 0.45), soft=0.0) for s in (-1, 1) for x in (0.35, 1.05)]; p.tube([(0.1, 2.8, 0.35), (0.1, 3.5, 0.35)], 0.09, 'iron', DARK, 10); p.tube([(-1.2, 0.95, 0), (-1.2, 5.2, 0)], 0.055, 'slats', (0.72, 0.52, 0.34), 8); p.tube([(-1.2, 1.9, 0), (-3.4, 3.4, 0)], 0.04, 'slats', (0.72, 0.52, 0.34), 7); [p.tube([(-1.2, 5.1, 0), q], 0.009, 'plain', TAR, 4) for q in ((3.4, 2.1, 0), (-3.4, 3.4, 0), (-3.5, 1.5, 1.0), (-3.5, 1.5, -1.0), (0.8, 2.8, 0))]; p.light((-1.2, 5.26, 0), 0.07)
		p.cloth([(-3.3, 1.1, 0.95), (-1.6, 1.1, 1.0), (-1.5, 2.1, 0.1), (-3.2, 3.2, 0.0)], 'net', (0.55, 0.60, 0.42), FLAG, (0.1, 0.1, 0, 0), 0.25, 5, 4, k=1.0); [p.lathe([(0.0, -0.10), (0.10, -0.05), (0.10, 0.05), (0.0, 0.10)], (-2.6 + 0.35 * i, 1.10, 0.85 - 0.25 * (i % 2)), 'plain', [lin(0.95, 0.45, 0.10), lin(0.95, 0.85, 0.25)][i % 2], 10) for i in range(4)]; p.thing('crate', (-2.6, 0.98, -0.55), 5, plain=1); p.thing('lifebuoy', (0.7, 1.55, 0.74), 0, k=0.9)
		for s in (-1, 1): None
		p.board(sign, (0.7, 2.98, 0.0), 1.5, 0.32, thick=0.04, both=True); [p.tube([(0.7 + s * 0.6, 2.78, 0), (0.7 + s * 0.6, 2.86, 0)], 0.02, 'iron', DARK, 5) for s in (-1, 1)]; [p.thing('tyre', (x, 1.02, s * 1.30), 0, 90, 0, 0.62) for x in (-2.0, 0.2) for s in (-1, 1)]; p.M = M
fishboat('boat_biscuit', 'boat_biscuit', lin(0.20, 0.42, 0.56)); fishboat('boat_tea', 'boat_tea', lin(0.36, 0.52, 0.38)); fishboat('boat_cod', 'boat_cod', lin(0.72, 0.30, 0.20))
def netheap(p, at, r, h, tint=(0.40, 0.46, 0.34)): d = p.dice; g = np.array([[(at[0] + r * q * S(a) * (1 + 0.15 * math.sin(a * 0.07)), at[1] + h * (1 - q ** 1.7) * (0.85 + 0.15 * math.sin(a * 0.11 + q * 7)), at[2] + r * 0.75 * q * C(a)) for a in np.linspace(0, 360, 17)] for q in (0.02, 0.3, 0.55, 0.8, 1.0)]); p.add(sheet(g, P['net'], tint, 1.0, k=1.0, both=True, thick=0.0)); q = g.copy(); q[:, :, 1] *= 0.92; p.add(sheet(q, P['hessian'], np.array(tint) * 0.55, 1.0, k=1.0)); [p.ball((at[0] + r * 0.8 * S(i * 47), at[1] + h * 0.42, at[2] + r * 0.6 * C(i * 47)), 0.075, 'plain', [lin(0.95, 0.45, 0.10), lin(0.95, 0.85, 0.25), lin(0.9, 0.9, 0.85)][i % 3], 9, 6, 0.75, 0.6) for i in range(9)]
@piece(100, 50)
def quay_nets(p): netheap(p, (0, 0, 0), 1.25, 0.62); p.wall((1.9, 0.45, 1.3), (0, 0.22, 0)); p.thing('buoy', (1.55, 0, 0.1), 0, k=0.42); p.tube([(1.0 + 0.3 * S(i * 40) * (1 - i / 60), 0.03 + 0.012 * i / 9, 0.95 + 0.3 * C(i * 40) * (1 - i / 60)) for i in range(40)], 0.022, 'rope', (0.9, 0.8, 0.6), 5)
def pot_lobster(p, x, y, z, yaw):
	M = p.M; p.M = M @ mat((x, y, z), yaw); p.box((0.80, 0.04, 0.50), (0, 0.03, 0), 'slats', (0.5, 0.38, 0.27), soft=0.004); a = np.linspace(0, math.pi, 8)
	for u in (-0.36, 0, 0.36): p.tube([(u, 0.05 + 0.40 * math.sin(t), -0.24 * math.cos(t)) for t in a], 0.016, 'slats', (0.62, 0.46, 0.32), 5)
	g = np.array([[(u, 0.05 + 0.395 * math.sin(t), -0.235 * math.cos(t)) for u in np.linspace(-0.37, 0.37, 3)] for t in a]); p.add(sheet(g, P['net'], (0.25, 0.42, 0.40), 1.0, k=1.6, both=True)); [p.tube([(-0.38, 0.05 + 0.40 * S(t), -0.24 * C(t)), (0.38, 0.05 + 0.40 * S(t), -0.24 * C(t))], 0.010, 'slats', (0.62, 0.46, 0.32), 4) for t in (30, 90, 150)]; p.M = M
@piece(100, 50)
def quay_pots(p): [pot_lobster(p, *q) for q in ((-0.85, 0, 0, 3), (0.02, 0, 0.02, -4), (0.90, 0, -0.03, 5), (-0.42, 0.46, 0.0, 2), (0.46, 0.46, 0.02, -6), (0.0, 0.92, 0.0, 12))]; p.wall((2.6, 0.95, 0.55), (0, 0.47, 0)); p.ball((1.5, 0.16, 0.2), 0.16, 'plain', lin(0.95, 0.45, 0.10), 12, 8, gloss=0.5); p.tube([(1.5, 0.30, 0.2), (1.42, 0.38, 0.1), (1.3, 0.3, 0.05), (1.2, 0.45, 0.0)], 0.014, 'rope', (0.9, 0.8, 0.6), 5)
@piece(100, 50)
def quay_fish(p):		# this morning's, and a customer
	T = [(0.62, 0.70, 0.78), (0.95, 0.50, 0.40), (0.50, 0.62, 0.52), (0.85, 0.80, 0.60)]
	for i, (x, y, z, a) in enumerate(((-0.95, 0, 0, 4), (-0.15, 0, 0.05, -5), (-0.55, 0.21, 0.02, 3), (0.72, 0, -0.05, 12))): box_of(p, (x, y, z), a, 0, (0.74, 0.20, 0.46), [lin(0.35, 0.62, 0.80), lin(0.92, 0.90, 0.84), lin(0.86, 0.40, 0.25), lin(0.35, 0.62, 0.80)][i], 'planks_paint'); p.box((0.68, 0.05, 0.40), (x, y + 0.13, z), 'ice', (0.92, 0.97, 1.0), a, soft=0.01, k=2.0); [fish(p, (x - 0.24 + j * 0.12, y + 0.175, z), 0.36, T[(i + j) % 4], 84 + j * 4 + a) for j in range(5)]
	p.wall((2.6, 0.32, 0.5), (-0.1, 0.16, 0)); p.thing('cat_stone', (0.75, 0.0, 0.62), 190, k=1.35); p.thing('bucket', (1.45, 0, 0.1), 0, k=0.9); fish(p, (1.45, 0.52, 0.1), 0.42, T[1], 20, 0)
@piece(100, 50)
def quay_crates(p): [p.thing('crate', q[:3], q[3], k=1.0, plain=1, solid=True) for q in ((-0.8, 0, 0, 5), (0.05, 0, 0.04, -7), (0.9, 0, 0, 12), (-0.4, 0.36, 0.0, -3), (0.45, 0.36, 0.05, 16), (0.0, 0.72, 0.0, 40))]; p.thing('barrel_a', (1.75, 0, 0.1), 30, solid=True); p.thing('barrel_broken', (-1.75, 0, 0.1), 80, solid=True); p.tube([(-1.1 + 0.28 * S(i * 45), 0.03 + 0.01 * (i // 8), 0.85 + 0.28 * C(i * 45)) for i in range(33)], 0.024, 'rope', (0.9, 0.8, 0.6), 5)
@piece(90, 45)
def quay_bollard(p): p.lathe([(0.30, 0), (0.30, 0.05), (0.17, 0.12), (0.15, 0.42), (0.27, 0.50), (0.28, 0.58), (0.20, 0.64), (0, 0.66)], (0, 0, 0), 'iron', DARK, 16); p.drum((0, 0.33, 0), 0.24, 0.66); [p.tube([(0.20 * S(a), 0.18 + 0.045 * j + a / 9000, 0.20 * C(a)) for a in range(0, 361, 30)], 0.026, 'rope', (0.92, 0.84, 0.66), 6) for j in range(4)]; p.tube([(0.20, 0.20, 0), (0.5, 0.05, 0.1), (0.9, 0.03, 0.3), (1.3, 0.03, 0.1)], 0.026, 'rope', (0.92, 0.84, 0.66), 6)
@piece(120, 60)
def anchor(p):		# retired
	p.box((2.0, 0.5, 1.1), (0, 0.25, 0), 'sandstone', (0.98, 0.94, 0.86), soft=0.03, k=0.8, solid=True); M = p.M; p.M = M @ mat((0, 0.62, 0), 0, -12, 14); T = (0.16, 0.17, 0.18); p.tube([(0, 0, 0), (0, 2.3, 0)], [0.11, 0.075], 'iron', T, 10); ring(p, (0, 2.48, 0), 0.19, 0.035, 'iron', T, 7); p.tube([(-0.75, 2.05, 0), (0.75, 2.05, 0)], 0.055, 'slats', (0.45, 0.30, 0.20), 8); a = np.linspace(-1.15, 1.15, 13); p.tube([(1.05 * math.sin(u), 1.05 - 1.05 * math.cos(u), 0) for u in a], [0.05 + 0.07 * math.cos(u) for u in a], 'iron', T, 9)
	for s in (-1, 1): x, y = s * 1.05 * math.sin(1.15), 1.05 - 1.05 * math.cos(1.15); g = Geo(); q = [(x + s * 0.02, y + 0.30, 0.02), (x - s * 0.30, y - 0.04, 0.05), (x + s * 0.20, y - 0.16, 0.05)]; n = np.array([0, 0, 1.0]); g.put(q + [(a, b, -c) for a, b, c in q], np.vstack([np.tile(n, (3, 1)), np.tile(-n, (3, 1))]), [(0, 0), (0.3, 0.3), (0.3, 0)] * 2, [[0, 1, 2], [0, 2, 1], [3, 4, 5], [3, 5, 4]], P['iron'], T, 1.0); p.add(g)
	p.M = M; p.wall((1.6, 2.6, 0.5), (0, 1.5, 0)); p.board('sign_duck', (0.62, 0.28, 0.56), 0.5, 0.35)
@piece(420, 220)
def crane_quay(p):		# it moves things from here to there, and on Fridays back. The water is at -z
	T, D = lin(0.93, 0.62, 0.10), lin(0.60, 0.36, 0.06)
	for x in (-2.0, 2.0):
		for z in (-2.0, 2.0): p.box((0.42, 5.4, 0.42), (x, 2.7, z), 'paint', T, soft=0.02, k=0.6, solid=True); p.box((0.9, 0.42, 1.1), (x, 0.21, z), 'iron', DARK, soft=0.03, solid=True); [p.tube([(x - 0.24, 0.16, z + s * 0.30), (x + 0.24, 0.16, z + s * 0.30)], 0.16, 'iron', IRON_, 12) for s in (-1, 1)]
		p.box((0.30, 0.36, 4.3), (x, 5.3, 0), 'paint', T, soft=0.02, k=0.6); p.tube([(x, 1.2, -1.9), (x, 5.1, 1.9)], 0.05, 'paint', D, 6); p.tube([(x, 1.2, 1.9), (x, 5.1, -1.9)], 0.05, 'paint', D, 6)
	for z in (-2.0, 2.0): p.box((4.3, 0.36, 0.30), (0, 5.3, z), 'paint', T, soft=0.02, k=0.6)
	p.box((4.6, 0.12, 4.6), (0, 5.54, 0), 'grate', (0.6, 0.6, 0.6), soft=0.0, k=1.0, solid=True); p.lathe([(1.2, 0), (1.2, 0.35), (0, 0.35)], (0, 5.6, 0), 'iron', IRON_, 20); p.box((2.6, 1.7, 2.8), (0, 6.85, 0.9), 'planks_paint', T, soft=0.04, k=0.5, solid=True); p.box((2.8, 0.12, 3.1), (0, 7.78, 0.9), 'iron_corr', IRON_, soft=0.01); p.box((1.4, 1.6, 1.0), (-0.9, 6.85, -0.95), 'paint', CREAM_, soft=0.03); p.box((1.2, 0.9, 0.03), (-0.9, 7.05, -1.46), 'glass', (0.30, 0.42, 0.45), soft=0.0); p.box((0.03, 0.9, 0.8), (-1.61, 7.05, -0.95), 'glass', (0.30, 0.42, 0.45), soft=0.0); p.board('sign_works', (0.35, 6.95, 2.32), 1.2, 0.84); p.box((1.6, 0.8, 0.6), (0.4, 6.2, 2.5), 'concrete', (0.6, 0.6, 0.58), soft=0.03)
	A, B = np.array([0.55, 6.6, -0.6]), np.array([0.55, 13.8, -10.6]); d = (B - A) / np.linalg.norm(B - A); up = np.array([0, d[2], -d[1]]) * -1; n = 11; W = lambda t: 0.55 * (1 - 0.65 * t); K = lambda t: 0.75 * (1 - 0.7 * t); pt = lambda t, s, u: A + (B - A) * t + np.array([s * W(t), 0, 0]) + up * (K(t) if u else 0)
	for s in (-1, 1): [p.tube([pt(t, s, u) for t in (0, 0.5, 1)], 0.05, 'paint', T, 6) for u in (0, 1)]
	for i in range(n): t0, t1 = i / n, (i + 1) / n; [p.tube([pt(t0, s, i % 2), pt(t1, s, 1 - i % 2)], 0.028, 'paint', T, 5) for s in (-1, 1)]; p.tube([pt(t1, -1, 1), pt(t1, 1, 1)], 0.026, 'paint', T, 5); p.tube([pt(t0, -1, 0), pt(t1, 1, 0)], 0.026, 'paint', T, 5)
	p.tube([(0.55, 7.7, 1.6), (0.55, 10.8, 0.6)], 0.07, 'paint', T, 6); [p.tube([(0.55, 10.8, 0.6), tuple(q)], 0.018, 'plain', TAR, 4) for q in (B, (A + B) / 2, (0.55, 7.8, 2.3))]; h = B + (0, -8.9, -0.1); p.tube([tuple(B), tuple(h + (0, 0.5, 0))], 0.016, 'plain', TAR, 4); p.ball(tuple(h + (0, 0.42, 0)), 0.17, 'paint', RED__, 10, 7); a = np.linspace(-0.6, 3.6, 9); p.tube([(h[0] + 0.16 * math.sin(u), h[1] + 0.10 + 0.16 * math.cos(u), h[2]) for u in a], 0.035, 'iron', DARK, 6); p.light(tuple(B + (0, 0.2, 0)), 0.09, (1.0, 0.30, 0.20))
	p.box((1.3, 0.12, 1.3), tuple(h + (0, -1.15, 0)), 'slats', (0.6, 0.45, 0.3)); [p.tube([tuple(h + (0, 0.02, 0)), tuple(h + (sx * 0.6, -1.1, sz * 0.6))], 0.012, 'rope', (0.9, 0.8, 0.6), 4) for sx in (-1, 1) for sz in (-1, 1)]; p.thing('sofa', tuple(h + (0, -1.09, 0)), 20, k=0.62); [p.tube([(2.30, 0, s * 0.22), (2.30, 5.6, s * 0.22)], 0.02, 'iron', IRON_, 5) for s in (-1, 1)]; [p.tube([(2.30, y, -0.22), (2.30, y, 0.22)], 0.014, 'iron', IRON_, 4) for y in np.arange(0.35, 5.6, 0.33)]
def container(p, x, y, z, yaw, code=CLOTH, tint=(0.95, 0.95, 0.95), sign=None):
	M = p.M; p.M = M @ mat((x, y, z), yaw); L, H, W = 6.0, 2.5, 2.4; p.box((L - 0.1, H - 0.2, W - 0.06), (0, H / 2, 0), 'iron_corr', tint, gloss=code, soft=0.0, k=0.55); [p.box((L, 0.14, 0.12), (0, yy, s * (W / 2 - 0.05)), 'iron', (0.42, 0.42, 0.42), soft=0.01) for yy in (0.07, H - 0.07) for s in (-1, 1)]; [p.box((0.14, H, 0.14), (sx * (L / 2 - 0.07), H / 2, sz * (W / 2 - 0.07)), 'iron', (0.42, 0.42, 0.42), soft=0.01) for sx in (-1, 1) for sz in (-1, 1)]; [p.box((0.10, 0.14, W), (sx * (L / 2 - 0.05), yy, 0), 'iron', (0.42, 0.42, 0.42), soft=0.01) for sx in (-1, 1) for yy in (0.07, H - 0.07)]
	[p.tube([(L / 2 + 0.03, 0.12, zz), (L / 2 + 0.03, H - 0.12, zz)], 0.022, 'chrome', (0.6, 0.6, 0.6), 6) for zz in (-0.75, -0.25, 0.25, 0.75)]; p.box((0.012, H - 0.3, 0.02), (L / 2 - 0.03, H / 2, 0), 'plain', TAR, soft=0.0); p.wall((L, H, W), (0, H / 2, 0))
	if sign: p.print_(sign, (-1.4, 0.75, W / 2 + 0.012), (2.0, 0, 0), (0, 1.0, 0))
	p.M = M
@piece(200, 100)
def container_a(p): container(p, 0, 0, 0, 0, sign='take_a_bite')
@piece(240, 120)
def container_b(p): container(p, 0, 0, -1.3, 0, FLAG, lin(0.72, 0.28, 0.18), 'toothpaste'); container(p, 0.4, 0, 1.3, 0, FLAG, lin(0.20, 0.46, 0.52), 'cheese_loud'); container(p, 0.1, 2.5, 0.1, 4, FLAG, lin(0.86, 0.66, 0.22), 'last_fry')
@piece(130, 60)
def fish_rack(p):		# drying in the wind. The gulls have been told
	for x in (-1.6, 1.6): [p.tube([(x, 0, z), (x, 2.2, 0)], 0.035, 'slats', (0.62, 0.46, 0.32), 6) for z in (-0.6, 0.6)]; p.wall((0.2, 2.1, 0.8), (x, 1.05, 0))
	[p.tube([(-1.75, y, z), (1.75, y, z)], 0.022, 'slats', (0.62, 0.46, 0.32), 6) for y, z in ((2.18, 0), (1.55, 0.18), (1.55, -0.18))]
	for i in range(11): fish_ = (-1.4 + (i % 6) * 0.55 + 0.12 * (i // 6), 1.88 if i < 6 else 1.26, 0.0 if i < 6 else 0.18); M = p.M; p.M = M @ mat(fish_, 0, 0, 90); fish(p, (0, 0, 0), 0.44, (0.75, 0.70, 0.58), 0, 0); p.M = M
@piece(300, 150)
def lighthouse(p):		# for ships, and for anybody who lost a sock
	W_, R_ = (0.90, 0.88, 0.84), lin(0.76, 0.16, 0.12); r = lambda y: 2.0 - 0.075 * y; p.lathe([(2.7, 0), (2.7, 0.5), (2.5, 0.6), (0, 0.6)], (0, 0, 0), 'sandstone', (0.98, 0.94, 0.86), 20, k=0.7); p.drum((0, 0.3, 0), 2.65, 0.6)
	for i in range(5): y0, y1 = 0.6 + i * 1.9, 0.6 + (i + 1) * 1.9; p.lathe([(r(y0), y0), (r(y1), y1)], (0, 0, 0), 'plaster_worn', W_ if i % 2 == 0 else R_, 26, k=0.5)
	T = 10.1; p.lathe([(1.35, T), (2.0, T + 0.25), (2.0, T + 0.40), (0, T + 0.40)], (0, 0, 0), 'iron', IRON_, 24); ring(p, (0, T + 1.30, 0), 1.92, 0.035, 'iron', DARK, 6, 28, 'y'); [p.tube([(1.92 * S(a), T + 0.4, 1.92 * C(a)), (1.92 * S(a), T + 1.3, 1.92 * C(a))], 0.018, 'iron', DARK, 4) for a in range(0, 360, 20)]; p.lathe([(1.0, T + 0.4), (1.0, T + 0.95)], (0, 0, 0), 'plaster_worn', W_, 16, k=0.5); p.lathe([(0.95, T + 0.95), (0.95, T + 2.35)], (0, 0, 0), 'glow_white', (0.85, 0.80, 0.62), 12, gloss=GLOW + 0.8); [p.tube([(0.97 * S(a), T + 0.95, 0.97 * C(a)), (0.97 * S(a), T + 2.35, 0.97 * C(a))], 0.025, 'iron', DARK, 5) for a in range(0, 360, 45)]; p.lathe([(1.25, T + 2.35), (1.22, T + 2.45), (0.25, T + 3.25), (0, T + 3.3)], (0, 0, 0), 'paint', R_, 20); p.tube([(0, T + 3.2, 0), (0, T + 4.1, 0)], 0.03, 'iron', DARK, 5); p.drum((0, T / 2, 0), 1.95, T)
	p.box((1.05, 2.0, 0.18), (0, 1.6, 1.88), 'planks_blue', (0.8, 0.9, 0.9), soft=0.01, k=0.8); p.box((1.30, 0.14, 0.4), (0, 2.68, 1.86), 'sandstone', (0.98, 0.94, 0.86), soft=0.01); [p.box((0.42, 0.70, 0.10), (0, y, r(y) - 0.01), 'glow', (0.45, 0.42, 0.36), soft=0.01, gloss=GLOW + 0.6) for y in (4.2, 7.2)]; p.board('found_sock', (0.95, 1.6, 1.70), 0.42, 0.6, 28)


# ---- the beach ------------------------------------------------------------------------------------------------------------------------------------------
@piece(170, 80)
def beach_hut(p):		# every one another colour
	w, d, h = 1.9, 1.9, 1.95; n = 9
	for i in range(n):
		x = (i + 0.5) / n * w - w / 2; t = h + 0.62 * (1 - abs(2 * x / w)); c, code = ((0.96, 0.96, 0.94), CLOTH) if i % 2 == 0 else ((0.90, 0.88, 0.82), 0.9)
		if abs(x) > 0.42: p.box((w / n * 0.98, t, 0.04), (x, t / 2 + 0.12, d / 2), 'paint', c, gloss=code, soft=0.004, k=0.7, turn=True, shift=(i * 0.3, 0))
		else: p.box((w / n * 0.98, t - 1.75, 0.04), (x, 1.87 + (t - 1.75) / 2, d / 2), 'paint', c, gloss=code, soft=0.004, k=0.7, turn=True)
	p.box((0.88, 1.72, 0.05), (0, 0.98, d / 2 - 0.02), 'slats', (0.98, 0.96, 0.90), soft=0.008, k=1.2, turn=True); [p.box((0.80, 0.09, 0.02), (0, y, d / 2 + 0.012), 'slats', (0.90, 0.88, 0.82), soft=0.004, k=1.2) for y in (0.42, 1.52)]; p.ball((0.32, 0.95, d / 2 + 0.03), 0.025, 'brass', (1, 1, 1), 8, 6); [p.box((0.04, h, d), (s * w / 2, h / 2 + 0.12, 0), 'paint', (0.96, 0.96, 0.94), gloss=CLOTH, soft=0.004, k=0.7) for s in (-1, 1)]; p.box((w, h + 0.4, 0.04), (0, h / 2 + 0.3, -d / 2), 'paint', (0.9, 0.9, 0.86), soft=0.0, k=0.7); a = math.degrees(math.atan2(0.62, w / 2)); q = math.hypot(0.62, w / 2) + 0.16
	for s in (-1, 1): p.box((q, 0.05, d + 0.35), (s * (w / 4 + 0.05), h + 0.12 + 0.31 - 0.015, 0.03), 'paint', (0.90, 0.88, 0.82), roll=-s * a, soft=0.004, k=0.7); p.box((q, 0.12, 0.03), (s * (w / 4 + 0.05), h + 0.12 + 0.30, d / 2 + 0.20), 'paint', (0.90, 0.88, 0.82), roll=-s * a, soft=0.004)
	p.box((w + 0.1, 0.12, d + 0.9), (0, 0.06, 0.4), 'slats', (0.66, 0.52, 0.38), soft=0.008, k=1.0); p.wall((w, h + 0.45, d), (0, h / 2 + 0.3, 0)); p.wall((w, 0.12, 0.8), (0, 0.06, d / 2 + 0.4)); ring(p, (0, h + 0.36, d / 2 + 0.03), 0.13, 0.03, 'paint', RED__, 6, 14)
def parasol(p, at, r, h, lean=0, n=8, yaw=0):
	M = p.M; p.M = M @ mat(at, yaw, 0, lean); p.tube([(0, 0, 0), (0, h + 0.45, 0)], 0.02, 'slats', (0.9, 0.85, 0.75), 7); p.canopy((0, 0, 0), r, h, h + 0.42, n); p.ball((0, h + 0.46, 0), 0.035, 'slats', (0.9, 0.85, 0.75), 8, 6); [p.tube([(0, h + 0.10, 0), (r * 0.62 * math.cos(2 * math.pi * i / n), h + 0.165, r * 0.62 * math.sin(2 * math.pi * i / n))], 0.006, 'slats', (0.9, 0.85, 0.75), 4) for i in range(n)]; p.M = M
def sunbed(p, x, z, yaw, towel=None): M = p.M; p.M = M @ mat((x, 0, z), yaw); T = (0.80, 0.62, 0.44); [p.box((0.60, 0.022, 0.085), (0, 0.32, 0.72 - i * 0.105), 'slats', T, soft=0.004, k=1.0) for i in range(12)]; [p.box((0.60, 0.022, 0.085), (0, 0.35 + i * 0.062, -0.55 - i * 0.082), 'slats', T, pitch=36, soft=0.004, k=1.0) for i in range(6)]; [p.box((0.045, 0.05, 1.35), (s * 0.28, 0.29, 0.10), 'slats', T, soft=0.006, turn=True) for s in (-1, 1)]; [p.box((0.045, 0.29, 0.045), (s * 0.28, 0.145, zz), 'slats', T, soft=0.004) for s in (-1, 1) for zz in (0.68, -0.45)]; p.cloth([(-0.27, 0.345, 0.70), (0.27, 0.345, 0.70), (0.27, 0.345, -0.50), (-0.27, 0.345, -0.50)], 'stripes' if towel is None else 'cloth', (0.95, 0.95, 0.95), CLOTH, (0, 0, 0, 0), 0, 2, 3, k=0.8); p.wall((0.62, 0.35, 1.7), (0, 0.17, 0.0)); p.seat((0, 0, 0.3), 0, 0.9); p.M = M
@piece(120, 60)
def beach_set_a(p): sunbed(p, -0.85, 0, 6); sunbed(p, 0.85, 0.05, -5, 1); parasol(p, (0, 0, -0.25), 1.25, 1.95, 5); p.thing('bucket', (0.1, 0, 0.55), 0, k=0.55); p.thing('radio', (-0.1, 0, 0.15), 10, k=0.8); p.thing('duck', (1.45, 0, 0.9), 200, k=1.3)
@piece(120, 60)
def beach_set_b(p): p.cloth([(-0.5, 0.015, 0.95), (0.5, 0.015, 0.95), (0.5, 0.02, -0.95), (-0.5, 0.02, -0.95)], 'cloth', (0.95, 0.95, 0.95), CLOTH, (0, 0, 0, 0), 0, 3, 3); p.cloth([(0.75, 0.015, 0.9), (1.7, 0.015, 1.1), (2.0, 0.02, -0.7), (1.05, 0.02, -0.9)], 'stripes', (0.95, 0.95, 0.95), CLOTH, (0, 0, 0, 0), 0, 3, 3, k=0.8); parasol(p, (0.62, -0.05, -0.4), 1.2, 1.75, 14, yaw=200); p.thing('books_a', (0.1, 0.03, 0.2), 30, k=0.6); p.thing('spectacles', (-0.2, 0.03, 0.4), 0, k=1.4); p.thing('hat_fisher', (0.1, 0.03, -0.7), 0, k=1.2); castle(p, (-1.4, 0, 0.3), 1.25); p.thing('bucket', (-0.75, 0, 0.8), 0, k=0.5); p.wall((1.1, 0.6, 1.1), (-1.4, 0.3, 0.3))
@piece(130, 60)
def surf_rack(p):
	for y in (0.55, 1.25): p.tube([(-1.5, y, 0), (1.5, y, 0)], 0.035, 'slats', (0.7, 0.52, 0.36), 7)
	[p.tube([(s * 1.5, 0, 0), (s * 1.5, 1.5, 0)], 0.05, 'slats', (0.7, 0.52, 0.36), 7) for s in (-1, 1)]; p.wall((3.2, 1.5, 0.5), (0, 0.75, 0.1)); C_ = [('stripes', lin(0.95, 0.75, 0.35)), ('confetti', (1, 1, 1)), ('honeycomb', (1, 1, 1)), ('stars', (1, 1, 1)), ('plain', lin(0.25, 0.62, 0.62))]
	for i in range(5): x = -1.15 + i * 0.57; g = np.array([[(x + 0.24 * u * math.sqrt(max(1 - abs(v * 2 - 1) ** 3.0, 0.0)), 0.04 + v * 2.05, 0.20 - v * 0.20 + 0.10 * max(v - 0.8, 0) * 3) for v in np.linspace(0, 1, 13)] for u in (-1, -0.5, 0, 0.5, 1)]); p.add(sheet(g, P[C_[i][0]], C_[i][1], 0.35, k=1.0, both=True, thick=0.04))
	p.board('sign_ring', (1.95, 1.0, 0), 0.6, 0.42, -15); p.tube([(1.95, 0, -0.02), (1.95, 1.0, -0.02)], 0.03, 'slats', (0.7, 0.52, 0.36), 6)
@piece(150, 70)
def guard_chair(p):		# from here one sees everything, except the ice cream melting
	for s in (-1, 1): [p.tube([(s * 0.85, 0, z), (s * 0.45, 2.1, z * 0.45)], 0.05, 'planks_paint', (0.92, 0.90, 0.85), 7) for z in (-0.85, 0.85)]
	p.box((1.05, 0.06, 0.95), (0, 2.1, 0), 'slats', (0.78, 0.62, 0.46), soft=0.008, k=1.0, solid=True); p.box((1.0, 0.75, 0.05), (0, 2.80, -0.42), 'planks_paint', RED__, soft=0.01, pitch=-8, k=0.8); p.box((0.95, 0.06, 0.55), (0, 2.45, -0.12), 'planks_paint', RED__, soft=0.01, k=0.8); [p.box((0.06, 0.35, 0.5), (s * 0.46, 2.62, -0.12), 'planks_paint', (0.92, 0.90, 0.85), soft=0.01) for s in (-1, 1)]; [p.tube([(-0.62 + 0.09 * i, 0.35 + 0.35 * i, 0.72 - 0.10 * i), (0.62 - 0.09 * i, 0.35 + 0.35 * i, 0.72 - 0.10 * i)], 0.03, 'slats', (0.78, 0.62, 0.46), 6) for i in range(5)]; parasol(p, (0.35, 2.1, -0.40), 0.95, 1.55, 0); p.thing('lifebuoy', (0.0, 2.95, -0.47), 180, 8); p.wall((1.5, 2.1, 1.5), (0, 1.05, 0)); p.thing('megaphone', (0.3, 2.14, 0.3), 40)
@piece(130, 60)
def volley(p): [p.tube([(s * 3.4, 0, 0), (s * 3.4, 2.3, 0)], 0.045, 'slats', (0.78, 0.62, 0.46), 7, solid=True) for s in (-1, 1)]; p.cloth([(-3.35, 1.35, 0), (3.35, 1.35, 0), (3.35, 2.25, 0), (-3.35, 2.25, 0)], 'net', (0.92, 0.92, 0.88), FLAG, (0.15, 0.15, 0, 0), 0.06, 12, 3, k=1.0); [p.tube([(-3.4, y, 0), (3.4, y, 0)], 0.012, 'plain', (0.9, 0.9, 0.86), 4) for y in (1.35, 2.25)]
@piece(120, 60)
def windbreak(p): [p.tube([(x, 0, z), (x, 1.15, z)], 0.02, 'slats', (0.8, 0.6, 0.4), 5) for x, z in ((-1.6, 0.3), (-0.55, 0), (0.55, 0), (1.6, 0.3))]; [p.cloth([(a, 0.10, b), (c, 0.10, d), (c, 1.05, d), (a, 1.05, b)], 'stripes', (0.95, 0.95, 0.95), CLOTH, (0.2, 0.2, 0.1, 0.1), 0, 4, 2, k=0.8) for a, b, c, d in ((-1.6, 0.3, -0.55, 0), (-0.55, 0, 0.55, 0), (0.55, 0, 1.6, 0.3))]


# ---- landmarks ------------------------------------------------------------------------------------------------------------------------------------------
@piece(420, 220)
def doughnut_big(p):		# stands upright in the middle of the roundabout. Somebody has been at it
	R, r, Y = 2.75, 1.22, 3.95; lo, hi = 74, 74 + 326; U = np.radians(np.linspace(lo, hi, 61)); d = p.dice; at = lambda u, f, q: np.array([(R + q * math.cos(f)) * math.cos(u), Y + (R + q * math.cos(f)) * math.sin(u), q * math.sin(f)]); F = np.linspace(0, 2 * math.pi, 23); g = np.array([[at(u, f, r * (1 + 0.012 * math.sin(7 * u + 3 * f))) for f in F] for u in U]); p.add(sheet(g, P['dough'], lin(0.86, 0.58, 0.28), 0.75, k=0.5))
	for u, s in ((U[0], -1), (U[-1], 1)):		# where the bite went through: crumb
		n = np.array([-math.sin(u), math.cos(u), 0]) * s; m = np.array([R * math.cos(u), Y + R * math.sin(u), 0]); e = np.array([at(u, f, r) for f in F]); q = Geo(); inner = np.array([m + (at(u, f, r * 0.62) - m) - n * 0.34 for f in F]); mid = m - n * 0.42; N_ = np.tile(n, (len(F), 1)); q.put(np.vstack([e, inner]), np.vstack([N_, N_]), np.vstack([e, inner])[:, [2, 1]] * 0.7, [t for i in range(len(F) - 1) for t in ([i, i + 1, i + len(F)], [i + 1, i + 1 + len(F), i + len(F)], [i, i + len(F), i + 1], [i + 1, i + len(F), i + 1 + len(F)])], P['dough'], lin(0.98, 0.88, 0.62), 1.0); q.put(np.vstack([[mid], inner]), np.vstack([[n], N_]), np.vstack([[mid], inner])[:, [2, 1]] * 0.7, [t for i in range(1, len(F)) for t in ([0, i, i + 1], [0, i + 1, i])], P['dough'], lin(0.98, 0.88, 0.62), 1.0); p.add(q)
	V = np.linspace(-1, 1, 13); edge = lambda u, v: 90 + v * (88 + (13 * math.sin(u * 9) + 7 * math.sin(u * 17 + 1)) * abs(v)); q = np.array([[at(u, math.radians(edge(u, v)), r * (1.055 - 0.05 * abs(v) ** 6)) for v in V] for u in U[1:-1]]); p.add(sheet(q, P['plain'], lin(0.96, 0.46, 0.62), 0.22, k=0.5)); C_ = [lin(0.98, 0.95, 0.88), lin(0.98, 0.82, 0.20), lin(0.25, 0.65, 0.80), lin(0.45, 0.78, 0.36), lin(0.86, 0.20, 0.22), lin(0.50, 0.30, 0.70)]
	for i in range(150): u = d.uniform(U[2], U[-3]); f = math.radians(90 + d.uniform(-66, 66)); a = at(u, f, r * 1.065); t = np.array([-math.sin(u), math.cos(u), 0]); b = np.array([-math.sin(f) * math.cos(u), -math.sin(f) * math.sin(u), math.cos(f)]); w = d.uniform(0, math.pi); e = (t * math.cos(w) + b * math.sin(w)) * 0.13; p.tube([tuple(a - e), tuple(a + e)], 0.042, 'plain', C_[i % 6], 6, gloss=0.35)
	p.lathe([(3.5, 0), (3.5, 0.45), (3.3, 0.55), (0, 0.55)], (0, 0, 0), 'sandstone', (0.98, 0.94, 0.86), 28, k=0.6); p.drum((0, 0.27, 0), 3.4, 0.55); [p.wall((1.9, 1.9, 2.2), ((R) * C(a), Y + R * S(a), 0), 0, 0, a) for a in range(110, 400, 36)]; [p.board('gate_doughnut', (3.62 * S(a), 0.36, 3.62 * C(a)), 2.4, 0.6, a, -8, thick=0.05, frame=('gold', (0.9, 0.75, 0.4))) for a in (0, 120, 240)]; [p.thing(q, (3.05 * S(a), 0.55, 3.05 * C(a)), a, k=k, plain=1) for q, a, k in [(['gazania_a', 'heather_a', 'periwinkle_a', 'heather_b'][i % 4], i * 18 + 9, 1.7) for i in range(20)]]; [p.thing('flood', (2.2 * s, 0.55, 2.35), 0, 130, 0, 0.9) for s in (-1, 1)]; [p.light((2.2 * s, 0.75, 2.25), 0.09) for s in (-1, 1)]
@piece(260, 120)
def cheese_big(p):		# on Cheese Corner: a slice for giants, let to mice
	L, W, H = 4.2, 2.6, 1.9; A, B, D = np.array([0, 0, L / 2]), np.array([-W / 2, 0, -L / 2]), np.array([W / 2, 0, -L / 2]); up = np.array([0, H, 0]); T = (1.0, 0.86, 0.40)
	for a, b, page, tint, q in ((A, D, 'cheese', T, 0.8), (B, A, 'cheese', T, 0.8), (D, B, 'wax', (0.90, 0.60, 0.14), 1.0)): n = np.cross(b - a, up); n /= np.linalg.norm(n); w = np.linalg.norm(b - a); g = Geo(); g.put([a, b, b + up, a + up], np.tile(n, (4, 1)), [(0, H * 0.55), (w * 0.55, H * 0.55), (w * 0.55, 0), (0, 0)], [[0, 1, 2], [0, 2, 3]], P[page], tint, q); p.add(g)
	g = Geo(); g.put([A + up, D + up, B + up], np.tile([0, 1.0, 0], (3, 1)), [(0.5, 0), (0, 2.0), (1.3, 2.0)], [[0, 1, 2]], P['cheese'], T, 0.8); p.add(g); n = np.array([L, 0, W / 2]) / math.hypot(L, W / 2); d = p.dice
	for s in (-1, 1):
		for i in range(6): t = 0.16 + 0.14 * i; r = d.uniform(0.10, 0.27); m = A + ((D if s > 0 else B) - A) * t + (0, 0.45 + (i * 7 % 4) * 0.34, 0); k = n * (s, 1, 1); p.lathe([(r, 0), (0, 0)], tuple(m + k * 0.006), 'plain', lin(0.62, 0.40, 0.10), 16, yaw=math.degrees(math.atan2(k[0], k[2])), pitch=90, gloss=1.0)
	[p.wall((W * (0.16 + 0.21 * i), H, L / 4.6), (0, H / 2, L / 2 - (i + 0.55) * L / 4.4)) for i in range(4)]; p.box((3.4, 0.24, 5.0), (0, -0.0, 0), 'sandstone', (0.98, 0.94, 0.86), soft=0.03, k=0.6); k = np.array([L, 0, W / 2]) / math.hypot(L, W / 2); m = A + (D - A) * 0.72; yaw = math.degrees(math.atan2(k[0], k[2])); M = p.M; p.M = M @ mat(tuple(m + k * 0.02 + (0, 0.12, 0)), yaw); p.box((0.42, 0.52, 0.05), (0, 0.26, 0), 'planks_paint', RED__, soft=0.012, k=3.0); p.lathe([(0.21, 0), (0.21, 0.05), (0, 0.05)], (0, 0.52, -0.025), 'planks_paint', RED__, 16, pitch=90, k=3.0); p.lathe([(0.11, 0), (0, 0)], (0, 0.50, 0.032), 'glow', (0.95, 0.70, 0.36), 14, pitch=90, gloss=GLOW + 0.7); p.ball((0.14, 0.24, 0.04), 0.02, 'brass', (1, 1, 1), 8, 6); p.box((0.5, 0.05, 0.25), (0, 0.02, 0.14), 'stone_white', (0.9, 0.9, 0.88), soft=0.01); p.M = M; [p.thing('rat', q, a, k=1.8) for q, a in (((1.35, 0.12, 0.3), 60), ((0.2, H, -0.7), 200), ((-1.25, 0.12, 1.2), 300))]
@piece(220, 110)
def founder(p):		# Sir Nibble. The hat is not his
	p.box((2.2, 0.35, 2.2), (0, 0.175, 0), 'sandstone', (0.98, 0.94, 0.86), soft=0.03, k=0.8, solid=True); p.box((1.25, 1.9, 1.25), (0, 1.3, 0), 'sandstone', (0.88, 0.84, 0.76), soft=0.03, k=0.8, solid=True); p.box((1.45, 0.16, 1.45), (0, 2.3, 0), 'sandstone', (0.98, 0.94, 0.86), soft=0.03, k=0.8); p.thing('bust', (0, 2.38, 0), 0, k=4.4, solid=True); s = size('bust'); h = 2.38 + s[1] * 4.4; p.lathe([(0.36, 0), (0.36, 0.05), (0.26, 0.06), (0.05, 0.82), (0, 0.82)], (0.06, h - 0.13, -0.02), 'plain', lin(0.96, 0.42, 0.08), 18, roll=-9, pitch=-6, gloss=0.6); p.lathe([(0.205, 0.26), (0.142, 0.47)], (0.06, h - 0.13, -0.02), 'plain', (0.92, 0.92, 0.90), 18, roll=-9, pitch=-6, gloss=0.6); p.board('founder', (0, 1.42, 0.632), 0.95, 0.665, thick=0.03); [p.ball((x, 2.40, z), 0.05, 'plain', (0.90, 0.90, 0.86), 7, 4, 0.25) for x, z in ((0.5, 0.55), (-0.45, 0.6), (0.62, -0.1))]
def brollies(w, rows=2):
	"""Umbrellas in the air from wall to wall, for the lane that is named after them."""
	@piece(130, 60, 'umbrellas_%d' % w)
	def f(p):
		C_ = [lin(0.90, 0.24, 0.22), lin(0.97, 0.74, 0.18), lin(0.18, 0.60, 0.72), lin(0.42, 0.72, 0.34), lin(0.95, 0.50, 0.66), lin(0.96, 0.52, 0.16), lin(0.40, 0.34, 0.70)]; n = max(int(round(w / 1.15)), 3); q = 0
		for r in range(rows):
			z0 = (r - (rows - 1) / 2) * 1.35; sag = 0.05 * w; p.string((-w / 2, 0.02, z0), (w / 2, 0.02, z0), sag, 14, 0.008, (0.10, 0.10, 0.10))
			for i in range(n):
				t = (i + 0.5 + 0.18 * (r % 2)) / n; x = (t - 0.5) * w; y = -sag * 4 * t * (1 - t) - 0.05; tint = C_[(q * 3 + r) % 7]; q += 1; M = p.M; p.M = M @ mat((x, y, z0), p.dice.uniform(0, 45), p.dice.uniform(-9, 9), p.dice.uniform(-9, 9)); R = 0.56; g = Geo()
				for j in range(8):
					a, b = 2 * math.pi * j / 8, 2 * math.pi * (j + 1) / 8; A, B = np.array([R * math.cos(a), -0.28, R * math.sin(a)]), np.array([R * math.cos(b), -0.28, R * math.sin(b)]); u, v = np.array([R * 0.62 * math.cos(a), -0.075, R * 0.62 * math.sin(a)]), np.array([R * 0.62 * math.cos(b), -0.075, R * 0.62 * math.sin(b)]); m = (A + B) / 2 * (0.90, 1, 0.90) + (0, 0.03, 0); k = np.array([math.cos((a + b) / 2), 1.3, math.sin((a + b) / 2)]); k /= np.linalg.norm(k); g.put([(0, 0, 0), u, v, A, m, B], [(0, 1, 0), k, k, k, k, k], [(0, 0), (0.3, 0), (0.3, 0.3), (0.5, 0), (0.5, 0.2), (0.5, 0.4)], [[0, 2, 1], [1, 4, 3], [1, 2, 4], [2, 5, 4]], P['canvas'], tint, FLAG + 0.18)
				e = g.copy(); e.n = -e.n; e.t = e.t[:, ::-1]; g.add(e); p.add(g); p.tube([(0, 0.07, 0), (0, -0.62, 0), (0.03, -0.68, 0), (0.07, -0.66, 0)], 0.009, 'plain', TAR, 5); p.M = M
for _w in (4, 5, 6, 7, 8, 9, 11): brollies(_w)
@piece(150, 70)
def arcade(p):		# three machines with claws, on the pavement; nobody has ever won the elephant
	for i, c in enumerate((lin(0.92, 0.32, 0.50), lin(0.22, 0.60, 0.78), lin(0.97, 0.74, 0.20))):
		x = (i - 1) * 1.02; p.box((0.92, 0.82, 0.86), (x, 0.41, 0), 'paint', c, soft=0.03, k=0.8); p.box((0.92, 0.30, 0.86), (x, 1.98, 0), 'paint', c, soft=0.03, k=0.8); [p.box((0.05, 1.05, 0.05), (x + sx * 0.43, 1.34, sz * 0.40), 'chrome', (0.8, 0.8, 0.8), soft=0.008) for sx in (-1, 1) for sz in (-1, 1)]; p.box((0.86, 1.02, 0.02), (x, 1.34, -0.39), 'stars', (1, 1, 1), soft=0.0, k=1.0); p.box((0.80, 0.02, 0.76), (x, 0.83, 0), 'velvet', lin(0.3, 0.2, 0.5), soft=0.0); p.plain = 2; p.pile([['duck', 'horse'], ['elephant', 'baseball'], ['gnome', 'duck']][i], (x, 0.84, -0.05), 0.70, 0.62, 9, 2, [0.75, 1.4, 0.35][i], up=40, lift=0.12); p.tube([(x + 0.1, 1.84, 0), (x + 0.1, 1.52, 0)], 0.012, 'chrome', (0.8, 0.8, 0.8), 5); [p.tube([(x + 0.1, 1.52, 0), (x + 0.1 + 0.10 * S(a), 1.44, 0.10 * C(a)), (x + 0.1 + 0.05 * S(a), 1.34, 0.05 * C(a))], 0.010, 'chrome', (0.8, 0.8, 0.8), 5) for a in (0, 120, 240)]; p.tube([(x - 0.2, 0.80, 0.42), (x - 0.2, 0.95, 0.46)], 0.012, 'chrome', (0.8, 0.8, 0.8), 5); p.ball((x - 0.2, 0.97, 0.465), 0.03, 'plain', RED__, 9, 6, gloss=0.3); p.box((0.30, 0.22, 0.02), (x + 0.2, 0.30, 0.435), 'plain', TAR, soft=0.0); [p.ball((x + (k - 2) * 0.17, 1.98, 0.44), 0.028, 'glow', (1.0, 0.82, 0.45), 7, 5, 1.0, GLOW + 0.8) for k in range(5)]
	p.board('arcade', (0, 2.42, 0.1), 2.6, 0.65, thick=0.06, frame=('gold', (0.9, 0.75, 0.4)), both=True); [p.tube([(s * 1.0, 2.1, 0.1), (s * 1.0, 2.2, 0.1)], 0.02, 'iron', DARK, 5) for s in (-1, 1)]; p.wall((3.05, 2.15, 0.9), (0, 1.07, 0))
@piece(140, 60)
def chess_table(p):		# the pieces are taller than some players
	n = 8; q = 0.62
	for i in range(n):
		for j in range(n): p.box((q, 0.012, q), ((i - 3.5) * q, 0.008, (j - 3.5) * q), 'plain', (0.86, 0.84, 0.78) if (i + j) % 2 else (0.06, 0.06, 0.065), soft=0.0, gloss=0.9)
	for side, (what, tint) in enumerate((('chess_king', None),)): pass


if __name__ == '__main__': ALL.pop('chess_table', None); make()
