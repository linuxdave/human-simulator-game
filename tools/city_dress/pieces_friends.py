"""What Otto's six friends stand on, hand out, cut and bake in their shops (expansions/friends). fr_box_<who>: the thing under their feet, so that one sees their face from the door. fr_post_<who>: the posts in the door that let people in and cars not.
The rest belongs to their games. A hat stands with its rim at 0; hair has the middle of the head at 0 and looks to +z.
Blender -b --factory-startup -P tools/city_dress/pieces_friends.py [-- name name* ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_street import S, C
from pieces_window import hat, robot, RED, BLUE, SUN, CREAM, GREEN, TEAL, PINK, ORANGE, DARK, WOOD, OAK, NIGHT, MINT, PLUM, GAY, CHROME
from pieces_shore import ring
ALL.clear()
GOLD, LIME, BLACK_, RUBBER, STEEL = (1.0, 0.88, 0.55), lin(0.70, 0.93, 0.13), (0.028, 0.028, 0.032), (0.045, 0.045, 0.05), (0.62, 0.64, 0.66)
HEAD = 0.262		# how far it is from the middle of our head to its skin


def friend(name, rays=12, reach=60): return piece(reach, 0, 'fr_' + name, rays=rays, share=(0.42, 0.16))
def bolts(p, n, r, y, k=0.008, page='chrome', tint=STEEL, start=0): [p.lathe([(k, 0), (k, k * 0.55), (k * 0.7, k * 0.8), (0, k * 0.8)], (r * S(start + a * 360 / n), y, r * C(start + a * 360 / n)), page, tint, 6, sharp=20) for a in range(n)]
def star(p, r, page='gold', tint=GOLD, deep=0.012, gloss=1.0):
	"""A five-pointed star that looks to +z, raised to its middle."""
	g = Geo(); a = np.radians(np.arange(10) * 36.0); q = np.where(np.arange(10) % 2 == 0, r, r * 0.42); rim = np.stack([np.sin(a) * q, np.cos(a) * q, np.zeros(10)], 1); top = np.array([0, 0, deep])
	for i in range(10): u, v = rim[(i + 1) % 10], rim[i]; n = np.cross(v - u, top - u); n /= np.linalg.norm(n); n = n if n[2] > 0 else -n; g.put([u, v, top], np.tile(n, (3, 1)), np.array([u[:2], v[:2], top[:2]]) * 3, [[0, 1, 2]] if np.cross(v - u, top - u)[2] > 0 else [[0, 2, 1]], P[page], tint, gloss)
	p.add(g)
def drips(p, r, y, n, tint, lo=0.03, hi=0.12, w=0.016, gloss=0.07, page='plain'):
	"""Something that has run over an edge."""
	d = p.dice
	for i in range(n): a = 360 * (i + d.uniform(-0.3, 0.3)) / n; l = d.uniform(lo, hi); q = w * d.uniform(0.8, 1.35); p.tube([(r * S(a) * 0.93, y + q * 0.2, r * C(a) * 0.93), (r * S(a), y - 0.004, r * C(a)), (r * S(a), y - l * 0.5, r * C(a)), (r * S(a), y - l, r * C(a))], [q * 0.7, q, q * 0.72, q * 0.8], page, tint, 9, gloss=gloss); p.ball((r * S(a), y - l, r * C(a)), q * 1.15, page, tint, 10, 8, 1.3, gloss=gloss)
def castor(p, x, z, yaw=0, r=0.034):
	M = p.M; p.M = M @ mat((x, 0, z), yaw); p.lathe([(0, -0.013), (r * 0.8, -0.013), (r, -0.008), (r, 0.008), (r * 0.8, 0.013), (0, 0.013)], (0, r, -0.012), 'plain', RUBBER, 18, roll=90, gloss=0.7); p.lathe([(0, -0.015), (r * 0.45, -0.015), (r * 0.45, 0.015), (0, 0.015)], (0, r, -0.012), 'chrome', STEEL, 12, roll=90); [p.box((0.004, r * 1.5, 0.026), (s * 0.018, r * 1.35, -0.006), 'chrome', STEEL, pitch=-10, soft=0.001) for s in (-1, 1)]; p.lathe([(0.024, 0), (0.024, 0.010), (0.014, 0.018), (0.014, 0.03)], (0, r * 2.0, 0), 'chrome', STEEL, 14); p.M = M


# ---- under their feet --------------------------------------------------------------------------------------------------------------------------------
@friend('box_otto')
def _f(p):		# four hundred sweets. He stands on the lid, so that nobody else gets one
	p.lathe([(0.300, 0), (0.334, 0.004), (0.342, 0.016), (0.338, 0.030), (0.326, 0.036), (0.326, 0.322), (0.336, 0.332)], (0, 0, 0), 'candy', (1, 1, 1), 44, k=1.5, gloss=0.30); ring(p, (0, 0.018, 0), 0.338, 0.011, 'gold', GOLD, 8, 44, 'y'); ring(p, (0, 0.322, 0), 0.337, 0.012, 'gold', GOLD, 8, 44, 'y')
	p.lathe([(0.340, 0.326), (0.354, 0.334), (0.356, 0.350), (0.356, 0.398), (0.350, 0.420), (0.334, 0.434), (0.310, 0.440), (0.296, 0.432), (0.284, 0.441), (0.10, 0.449), (0.0, 0.45)], (0, 0, 0), 'sprinkles', (1.02, 0.98, 1.0), 44, k=1.6, gloss=0.22); drips(p, 0.356, 0.392, 17, LIME, 0.05, 0.20, 0.017)
	a = np.linspace(0, 360, 61); w = [0.355 + 0.006 * math.sin(math.radians(b * 9)) for b in a]; p.add(kit.tube(np.array([(r * S(b), 0.398 + 0.006 * S(b * 7), r * C(b)) for r, b in zip(w, a)]), 0.018, 8, P['plain'], LIME, 0.07, closed=False))
	for b, c in ((8, RED), (-34, SUN), (52, TEAL)): M = p.M; p.M = M @ mat((0.329 * S(b), 0.180 + 0.03 * C(b * 3), 0.329 * C(b)), b); p.lathe([(0.062, 0), (0.060, 0.014), (0.046, 0.026), (0, 0.030)], (0, 0, 0), 'plain', CREAM, 24, pitch=90, gloss=0.12); q = np.linspace(0, 1, 34); p.tube([(0.052 * (0.06 + t) * C(t * 900), 0.052 * (0.06 + t) * S(t * 900), 0.034 - 0.014 * t * t) for t in q], 0.0062, 'plain', c, 6, gloss=0.12); p.M = M
	d = p.dice; [(p.ball((x, 0.026, z), 0.027, 'plain', c, 12, 9, 0.9, gloss=0.10), [p.lathe([(0.004, 0), (0.014, 0.012), (0.022, 0.030)], (x + s * 0.024 * C(y), 0.026, z - s * 0.024 * S(y)), 'glass', np.minimum(np.array(c) * 1.4 + 0.1, 1), 9, yaw=y, roll=-90 * s, gloss=0.2) for s in (-1, 1)]) for x, z, c, y in ((0.43, 0.10, SUN, 20), (-0.41, 0.17, PINK, 70), (0.36, 0.25, TEAL, 120))]
@friend('box_ciaran')
def _f(p):		# a drum from the circus. The lion has retired
	H = 0.50; p.lathe([(0.36, 0), (0.402, 0.004), (0.408, 0.016), (0.408, 0.036), (0.398, 0.046), (0.388, 0.050)], (0, 0, 0), 'gold', GOLD, 48, k=1.5)
	for i in range(8): p.lathe([(0.386, 0.048), (0.352, 0.410)], (0, 0, 0), 'paint', lin(0.80, 0.10, 0.13) if i % 2 else (0.92, 0.88, 0.76), 7, k=1.0, arc=45.4, start=i * 45 + 22.5, gloss=0.45)
	for i in range(8):
		a = 45 * i; M = p.M; p.M = M @ mat((0.3735 * S(a), 0.215, 0.3735 * C(a)), a, -5.4); star(p, 0.085, 'gold' if i % 2 == 0 else 'plain', GOLD if i % 2 == 0 else CREAM, 0.016, 1.0 if i % 2 == 0 else 0.3); p.M = M; b = a + 22.5; p.tube([(0.389 * S(b), 0.05, 0.389 * C(b)), (0.355 * S(b), 0.410, 0.355 * C(b))], 0.0075, 'gold', GOLD, 7); p.ball((0.391 * S(b), 0.062, 0.391 * C(b)), 0.013, 'gold', GOLD, 9, 7)
	p.lathe([(0.352, 0.404), (0.374, 0.408), (0.380, 0.420), (0.380, 0.452), (0.372, 0.462)], (0, 0, 0), 'velvet', lin(0.55, 0.07, 0.12), 48, k=2.0); [p.tube([(0.383 * S(a), 0.424, 0.383 * C(a)), (0.386 * S(a), 0.392, 0.386 * C(a)), (0.384 * S(a + 1), 0.362 - 0.006 * (i % 3), 0.384 * C(a + 1))], [0.0062, 0.0072, 0.0035], 'rope', GOLD, 5, k=6.0) for i, a in enumerate(np.arange(0, 360, 5.0))]; ring(p, (0, 0.426, 0), 0.384, 0.0085, 'gold', GOLD, 7, 48, 'y')
	p.lathe([(0.370, 0.455), (0.386, 0.460), (0.390, 0.470), (0.390, 0.486), (0.382, 0.496), (0.360, H - 0.001), (0.0, H)], (0, 0, 0), 'planks_worn', (0.98, 0.70, 0.46), 48, k=1.3); ring(p, (0, 0.4985, 0), 0.300, 0.006, 'gold', GOLD, 6, 48, 'y')
@friend('box_dax')
def _f(p):		# a flight case. It has been to more places than he has
	W, H, D, y0 = 0.62, 0.40, 0.48, 0.088; h = H - y0; m = y0 + h / 2; c = y0 + h * 0.66
	p.box((W - 0.012, h - 0.012, D - 0.012), (0, m, 0), 'leather', (0.075, 0.075, 0.085), soft=0.004, k=2.0, gloss=0.75)
	for x in (-1, 1):
		for z in (-1, 1): p.box((0.030, h - 0.03, 0.030), (x * (W / 2 - 0.012), m, z * (D / 2 - 0.012)), 'chrome', STEEL, soft=0.006, k=1.0); castor(p, x * (W / 2 - 0.07), z * (D / 2 - 0.07), 40 * x + 65 * z)
		for y in (y0 + 0.008, H - 0.008): p.box((0.030, 0.030, D - 0.03), (x * (W / 2 - 0.012), y, 0), 'chrome', STEEL, soft=0.006, k=1.0)
	for z in (-1, 1): [p.box((W - 0.03, 0.030, 0.030), (0, y, z * (D / 2 - 0.012)), 'chrome', STEEL, soft=0.006, k=1.0) for y in (y0 + 0.008, H - 0.008)]
	for x in (-1, 1):
		for y in (-1, 1): [(p.ball((x * (W / 2 - 0.016), m + y * (h / 2 - 0.016), z * (D / 2 - 0.016)), 0.031, 'chrome', (0.80, 0.81, 0.82), 14, 10), [p.ball((x * (W / 2 - 0.016) + dx * x, m + y * (h / 2 - 0.016) + dy * y, z * (D / 2 - 0.016) + dz * z), 0.005, 'chrome', STEEL, 6, 5) for dx, dy, dz in ((-0.026, 0.008, 0.026), (0.026, 0.008, -0.026))]) for z in (-1, 1)]
	for z in (-1, 1): [p.box((W - 0.05, 0.014, 0.012), (0, c + s * 0.008, z * (D / 2 - 0.002)), 'chrome', STEEL, soft=0.003, k=1.0) for s in (-1, 1)]
	for x in (-1, 1): [p.box((0.012, 0.014, D - 0.05), (x * (W / 2 - 0.002), c + s * 0.008, 0), 'chrome', STEEL, soft=0.003, k=1.0) for s in (-1, 1)]
	for z, yaw in ((D / 2 + 0.002, 0), (-D / 2 - 0.002, 180)):		# butterfly latches
		for x in (-0.19, 0.19): M = p.M; p.M = M @ mat((x, c, z), yaw); p.box((0.082, 0.082, 0.006), (0, 0, 0), 'plate', STEEL, soft=0.002, k=2.0); p.lathe([(0.027, 0), (0.027, 0.004), (0.020, 0.006), (0, 0.006)], (0, 0, 0.003), 'chrome', (0.42, 0.43, 0.45), 18, pitch=90); [p.box((0.022, 0.007, 0.010), (s * 0.013, 0.004 * s, 0.012), 'chrome', (0.85, 0.86, 0.87), roll=22, yaw=s * -24, soft=0.002) for s in (-1, 1)]; [p.lathe([(0.004, 0), (0.004, 0.002), (0, 0.003)], (a * 0.033, b * 0.033, 0.003), 'chrome', (0.8, 0.8, 0.8), 7, pitch=90) for a in (-1, 1) for b in (-1, 1)]; p.M = M
	for x, yaw in ((W / 2 + 0.002, 90), (-W / 2 - 0.002, -90)): M = p.M; p.M = M @ mat((x, m - 0.03, 0), yaw); p.box((0.150, 0.092, 0.005), (0, 0, 0), 'plate', (0.36, 0.37, 0.39), soft=0.002, k=2.0); p.tube([(-0.048, -0.004, 0.004), (-0.044, -0.004, 0.020), (0.044, -0.004, 0.020), (0.048, -0.004, 0.004)], 0.0065, 'chrome', (0.8, 0.8, 0.8), 8); p.tube([(-0.030, -0.004, 0.020), (0.030, -0.004, 0.020)], 0.0105, 'plain', RUBBER, 9, gloss=0.8); p.M = M
	z = D / 2 - 0.004; p.sheet((-0.255, y0 + 0.028, z), (0.150, 0.010, 0), (-0.009, 0.128, 0), printed('arcade')[0], lo=printed('arcade')[1], hi=printed('arcade')[2], gloss=0.35); p.print_('tale_rocket', (0.055, y0 + 0.026, z), (0.176, -0.016, 0), (0.011, 0.116, 0), gloss=0.4); p.print_('any_fish' if 'any_fish' in __import__('bench')._prints else 'round_duck', (-0.075, y0 + 0.045, z), (0.105, 0.02, 0), (-0.018, 0.10, 0), gloss=0.4)
	p.print_('no_dunk', (-W / 2 + 0.05, H + 0.0005, 0.14), (0.16, 0, -0.05), (-0.034, 0, -0.11), gloss=0.5); p.box((W - 0.10, 0.004, 0.10), (0, H - 0.003, -0.10), 'plain', RUBBER, soft=0.001, gloss=0.9)
@friend('box_roland')
def _f(p):		# goes up, goes down, goes round. He pushes himself off at the customers
	H = 0.42; [castor(p, 0.245 * S(a), 0.245 * C(a), a + 100) for a in range(36, 396, 72)]
	for a in range(36, 396, 72): p.tube([(0.03 * S(a), 0.105, 0.03 * C(a)), (0.14 * S(a), 0.100, 0.14 * C(a)), (0.245 * S(a), 0.086, 0.245 * C(a))], [0.022, 0.018, 0.014], 'chrome', (0.80, 0.81, 0.82), 10)
	p.lathe([(0.052, 0.088), (0.052, 0.120), (0.034, 0.135), (0.034, 0.215), (0.024, 0.220), (0.024, 0.275), (0.060, 0.282), (0.180, 0.290)], (0, 0, 0), 'chrome', (0.80, 0.81, 0.82), 24); ring(p, (0, 0.158, 0), 0.215, 0.010, 'chrome', (0.82, 0.83, 0.84), 9, 40, 'y'); [p.tube([(0.034 * S(a), 0.158, 0.034 * C(a)), (0.215 * S(a), 0.158, 0.215 * C(a))], 0.006, 'chrome', STEEL, 7) for a in range(0, 360, 120)]
	p.lathe([(0.300, 0.284), (0.336, 0.288), (0.340, 0.296), (0.340, 0.322), (0.334, 0.330)], (0, 0, 0), 'chrome', (0.84, 0.85, 0.86), 44); [p.box((0.012, 0.022, 0.004), (0.341 * S(a), 0.309, 0.341 * C(a)), 'plain', (0.1, 0.1, 0.1), yaw=a, soft=0.001) for a in range(0, 360, 12)]
	c = lin(0.62, 0.10, 0.10); a = np.linspace(0, 2 * np.pi, 73); rs = np.linspace(0.338, 0.0, 13); g = np.zeros((13, 73, 3))
	for i, r in enumerate(rs):
		t = 1 - (r / 0.338); dome = 0.330 + 0.090 * (1 - (1 - min(t * 3.2, 1)) ** 2.6); pleat = 0.0
		for j, b in enumerate(a): pleat = 0.006 * abs(math.sin(b * 8)) * min(t * 4, 1) * min(r / 0.10, 1); g[i, j] = (math.sin(b) * (r + (0.006 if 0 < i < 3 else 0)), min(dome - 0.006 + pleat, H), math.cos(b) * (r + (0.006 if 0 < i < 3 else 0)))
	p.add(kit.sheet(g[:, ::-1], P['leather'], c, 0.42, None, 2.2)); ring(p, (0, 0.338, 0), 0.341, 0.0075, 'leather', np.array(c) * 0.55, 7, 44, 'y'); [p.ball((r * S(a_), H - 0.002, r * C(a_)), 0.011, 'leather', np.array(c) * 0.7, 10, 7, 0.55, gloss=0.4) for r, n in ((0.0, 1), (0.10, 0)) for a_ in range(0, 360, 360 // n if n else 361)]
	p.tube([(0.05, 0.272, 0), (0.24, 0.258, 0.02), (0.355, 0.262, 0.03)], 0.006, 'chrome', STEEL, 7); p.ball((0.362, 0.262, 0.031), 0.016, 'plain', BLACK_, 10, 8, gloss=0.25)
@friend('box_turtle')
def _f(p):		# a crate of flour with a cushion on it. The cushion was first
	W, D, h = 0.64, 0.54, 0.27; T = (1.18, 0.98, 0.72); d = p.dice
	for z in (-1, 1): [p.box((W, 0.076, 0.016), (d.uniform(-0.003, 0.003), 0.052 + 0.086 * i, z * (D / 2 - 0.008)), 'planks_worn', np.array(T) * d.uniform(0.88, 1.05), roll=d.uniform(-0.5, 0.5), soft=0.004, k=1.2) for i in range(3)]
	for x in (-1, 1): [p.box((0.016, 0.076, D - 0.034), (x * (W / 2 - 0.012), 0.052 + 0.086 * i, 0), 'planks_worn', np.array(T) * d.uniform(0.85, 1.05), soft=0.004, k=1.2) for i in range(3)]
	for x in (-1, 1): [(p.box((0.046, h - 0.004, 0.018), (x * (W / 2 - 0.045), h / 2, z * (D / 2 + 0.006)), 'planks_worn', np.array(T) * 0.92, soft=0.004, k=1.2, turn=True), [p.lathe([(0.0055, 0), (0.005, 0.002), (0, 0.003)], (x * (W / 2 - 0.045) + e * 0.012, 0.052 + 0.086 * i, z * (D / 2 + 0.0155)), 'iron', (0.5, 0.5, 0.5), 7, pitch=90 * z) for i in range(3) for e in (-1, 1)]) for z in (-1, 1)]
	p.box((W - 0.03, 0.02, D - 0.03), (0, 0.012, 0), 'planks_rough', (0.5, 0.42, 0.32), soft=0.002); p.box((W - 0.04, 0.02, D - 0.04), (0, h - 0.030, 0), 'planks_worn', T, soft=0.002); p.print_('card_bread', (-0.135, 0.050, D / 2 + 0.0012), (0.255, -0.006, 0), (0.004, 0.178, 0), gloss=0.9)
	n, m = 25, 21; g = np.zeros((n, m, 3)); lo = np.zeros((n, m, 3))
	for i in range(n):
		for j in range(m):
			u, v = -1 + 2 * i / (n - 1), -1 + 2 * j / (m - 1); e = (1 - abs(u) ** 3.2) * (1 - abs(v) ** 3.2); k = 1 + 0.05 * (abs(u * v)) ** 3; sag = 0.020 * math.exp(-(u * u + v * v) * 5); g[i, j] = (v * 0.315 * k, h - 0.018 + 0.072 + 0.088 * max(e, 0) ** 0.42 - sag - 0.010, u * 0.262 * k); lo[i, j] = (v * 0.315 * k, h - 0.018 + 0.072 - 0.075 * max(e, 0) ** 0.40 - 0.010, u * 0.262 * k)
	p.add(kit.sheet(g, P['gingham'], (1.05, 1.0, 0.95), 1.0, None, 2.2)); p.add(kit.sheet(lo[:, ::-1], P['gingham'], (0.95, 0.9, 0.85), 1.0, None, 2.2)); e = np.linspace(0, 2 * np.pi, 81); q = []
	for t in e: c, s = math.cos(t), math.sin(t); w = max(abs(c), abs(s)); u, v = s / w, c / w; k = 1 + 0.05 * (abs(u * v)) ** 3; q.append((v * 0.315 * k, h + 0.045, u * 0.262 * k))
	p.tube(q, 0.0085, 'cloth', lin(0.20, 0.42, 0.34), 7, k=4.0, caps=False)
	for x in (-1, 1): [p.tube([(x * 0.325, h + 0.045, z * 0.272), (x * 0.343, h + 0.030, z * 0.288), (x * 0.348, h - 0.005, z * 0.292)], [0.008, 0.013, 0.004], 'knit', CREAM, 7, k=5.0) for z in (-1, 1)]
	[p.ball((x, 0.004, z), r, 'linen', (0.96, 0.95, 0.92), 14, 5, 0.16) for x, z, r in ((0.40, 0.20, 0.075), (0.33, 0.33, 0.055), (-0.37, 0.26, 0.050), (0.45, 0.12, 0.030))]
@friend('box_ottobot')
def _f(p):		# where he gets his strength from. It hums
	H = 0.35; p.lathe([(0.385, 0), (0.400, 0.004), (0.404, 0.016), (0.404, 0.030), (0.394, 0.040)], (0, 0, 0), 'iron', (0.42, 0.44, 0.47), 48, k=1.0)
	for i in range(24): a = i * 15; g = [(0.394, 0.040), (0.372, 0.120)]; p.lathe(g, (0, 0, 0), 'paint', lin(0.98, 0.76, 0.10) if i % 2 else (0.045, 0.045, 0.05), 3, arc=15.3, start=a, gloss=0.55)
	p.lathe([(0.372, 0.118), (0.378, 0.124), (0.378, 0.138), (0.364, 0.146), (0.352, 0.150), (0.352, 0.162)], (0, 0, 0), 'chrome', STEEL, 48); p.lathe([(0.346, 0.162), (0.346, 0.196)], (0, 0, 0), 'glow', (0.05, 0.62, 0.95), 48, gloss=NEON + 0.30); p.lathe([(0.352, 0.196), (0.358, 0.202), (0.358, 0.300), (0.350, 0.314), (0.336, 0.322)], (0, 0, 0), 'plate', (0.52, 0.56, 0.60), 48, k=1.5)
	bolts(p, 16, 0.390, 0.036, 0.011); [(p.box((0.072, 0.066, 0.010), (0.357 * S(a), 0.250, 0.357 * C(a)), 'louvre', (0.62, 0.65, 0.68), yaw=a, soft=0.002, k=5.0), [p.ball((0.361 * S(a + s * 6.6), 0.250 + t * 0.027, 0.361 * C(a + s * 6.6)), 0.0045, 'chrome', (0.8, 0.8, 0.8), 6, 5) for s in (-1, 1) for t in (-1, 1)]) for a in (60, 120, 180, 240, 300)]
	M = p.M; p.M = M @ mat((0, 0.252, 0.358)); p.lathe([(0.052, 0), (0.054, 0.006), (0.054, 0.016), (0.046, 0.019)], (0, 0, 0), 'chrome', (0.85, 0.86, 0.87), 28, pitch=90); p.lathe([(0.046, 0.012), (0, 0.012)], (0, 0, 0), 'plain', CREAM, 24, pitch=90, gloss=0.5); [p.box((0.003, 0.010 if i % 3 else 0.015, 0.002), (0.036 * S(-120 + i * 20), 0.036 * C(-120 + i * 20), 0.013), 'plain', RED if i > 9 else DARK, roll=-(-120 + i * 20), soft=0.0) for i in range(13)]; p.box((0.004, 0.036, 0.002), (-0.012, 0.007, 0.0145), 'plain', RED, roll=60, soft=0.0); p.lathe([(0.007, 0), (0.006, 0.006), (0, 0.007)], (0, 0, 0.012), 'chrome', STEEL, 10, pitch=90); p.M = M
	p.lathe([(0.336, 0.320), (0.330, 0.334), (0.300, 0.340)], (0, 0, 0), 'chrome', STEEL, 48); p.lathe([(0.300, 0.340), (0.298, 0.346), (0.150, 0.346), (0.146, 0.340)], (0, 0, 0), 'plain', RUBBER, 48, gloss=0.85); [p.lathe([(r + 0.006, 0.346), (r + 0.004, H), (r - 0.004, H), (r - 0.006, 0.346)], (0, 0, 0), 'plain', (0.07, 0.07, 0.08), 48, gloss=0.8) for r in (0.285, 0.255, 0.225, 0.195, 0.168)]; p.lathe([(0.146, 0.338), (0, 0.338)], (0, 0, 0), 'glow', (0.05, 0.62, 0.95), 36, gloss=NEON + 0.18); p.lathe([(0.146, 0.346), (0.140, 0.3485), (0.120, 0.3485), (0.114, 0.340)], (0, 0, 0), 'chrome', (0.8, 0.82, 0.84), 36)
	p.tube([(-0.20, 0.09, -0.33), (-0.24, 0.04, -0.42), (-0.21, 0.018, -0.56), (-0.02, 0.018, -0.68), (0.10, 0.018, -0.82), (0.02, 0.018, -1.00)], 0.016, 'plain', RUBBER, 9, gloss=0.6); p.lathe([(0.030, 0), (0.030, 0.03), (0.018, 0.045)], (-0.196, 0.09, -0.315), 'plain', (0.10, 0.10, 0.11), 12, pitch=-70, gloss=0.5)


# ---- in the door -------------------------------------------------------------------------------------------------------------------------------------
def foot(p, r=0.105, page='iron', tint=(0.32, 0.33, 0.35)): p.lathe([(r * 0.97, 0), (r, 0.004), (r, 0.012), (r * 0.94, 0.017), (r * 0.60, 0.020), (r * 0.52, 0.032)], (0, 0, 0), page, tint, 24); bolts(p, 4, r * 0.78, 0.017, 0.010, 'chrome', STEEL, 45)
@friend('post_otto')
def _f(p): foot(p, 0.100, 'gold', GOLD); p.lathe([(0.034, 0.02), (0.034, 0.62)], (0, 0, 0), 'candy', (1, 1, 1), 18, k=3.5, gloss=0.22); ring(p, (0, 0.625, 0), 0.034, 0.010, 'gold', GOLD, 7, 18, 'y'); p.ball((0, 0.715, 0), 0.092, 'plain', CREAM, 26, 18, gloss=0.10); [p.tube([(0.0935 * C(90 - 176 * t + 88 - 90) * S(b + 260 * t) , 0.715 + 0.0935 * S(88 - 176 * t), 0.0935 * C(88 - 176 * t) * C(b + 260 * t)) for t in np.linspace(0, 1, 26)], 0.0125, 'plain', c, 6, gloss=0.10) for b, c in ((0, lin(0.95, 0.24, 0.30)), (120, LIME), (240, lin(0.98, 0.62, 0.14)))]
@friend('post_ciaran')
def _f(p): foot(p, 0.105, 'gold', GOLD); p.lathe([(0.034, 0.02), (0.032, 0.60), (0.040, 0.61), (0.040, 0.63), (0.030, 0.64)], (0, 0, 0), 'plain', BLACK_, 18, gloss=0.18); [ring(p, (0, y, 0), 0.034, 0.009, 'gold', GOLD, 7, 18, 'y') for y in (0.12, 0.52, 0.60)]; hat(p, (0, 0.635, 0), 'top', BLACK_, lin(0.80, 0.09, 0.12), 0.80, 0, 0)
@friend('post_dax')
def _f(p):		# a joystick. It steers nothing, but everybody tries
	p.lathe([(0.100, 0), (0.105, 0.006), (0.105, 0.052), (0.096, 0.062)], (0, 0, 0), 'plain', (0.06, 0.05, 0.09), 24, gloss=0.4); p.lathe([(0.105, 0.030), (0.1065, 0.031), (0.1065, 0.039), (0.105, 0.040)], (0, 0, 0), 'glow', (0.35, 1.0, 0.92), 24, gloss=NEON + 0.30); [p.lathe([(0.096 - 0.014 * i, 0.060 + 0.022 * i), (0.092 - 0.014 * i, 0.076 + 0.022 * i), (0.080 - 0.014 * i, 0.084 + 0.022 * i)], (0, 0, 0), 'plain', RUBBER, 22, gloss=0.8) for i in range(4)]; p.lathe([(0.030, 0.13), (0.027, 0.63)], (0, 0, 0), 'chrome', (0.78, 0.80, 0.82), 18); p.ball((0, 0.705, 0), 0.088, 'plain', lin(0.95, 0.12, 0.14), 24, 17, gloss=0.10); p.lathe([(0.040, 0.612), (0.040, 0.630), (0.030, 0.636)], (0, 0, 0), 'chrome', STEEL, 16)
@friend('post_roland')
def _f(p):
	foot(p, 0.100, 'chrome', (0.72, 0.73, 0.75)); p.lathe([(0.050, 0.02), (0.050, 0.05), (0.034, 0.07), (0.034, 0.14), (0.058, 0.155), (0.062, 0.165), (0.062, 0.185), (0.052, 0.195)], (0, 0, 0), 'chrome', (0.82, 0.83, 0.85), 24); p.lathe([(0.049, 0.19), (0.049, 0.60)], (0, 0, 0), 'candy', (1, 1, 1), 22, k=3.0, gloss=0.08); [p.tube([(0.0505 * S(b + 900 * t), 0.19 + 0.41 * t, 0.0505 * C(b + 900 * t)) for t in np.linspace(0, 1, 40)], 0.0045, 'plain', lin(0.16, 0.30, 0.72), 5, gloss=0.1) for b in (0, 180)]
	p.lathe([(0.052, 0.595), (0.062, 0.605), (0.062, 0.628), (0.052, 0.640), (0.046, 0.665), (0.030, 0.690), (0.012, 0.700)], (0, 0, 0), 'chrome', (0.82, 0.83, 0.85), 24); p.ball((0, 0.735, 0), 0.044, 'chrome', (0.88, 0.89, 0.90), 18, 13)
@friend('post_turtle')
def _f(p):		# a rolling pin with a day off
	foot(p, 0.105); W_ = (0.86, 0.62, 0.40)
	for q in ([(0.026, 0.02), (0.026, 0.115)], [(0.030, 0.112), (0.054, 0.116), (0.062, 0.128), (0.062, 0.24), (0.062, 0.36), (0.062, 0.48), (0.062, 0.582), (0.054, 0.594), (0.030, 0.598)], [(0.018, 0.596), (0.020, 0.612), (0.029, 0.630), (0.033, 0.670), (0.030, 0.720), (0.018, 0.748), (0.004, 0.754)]): p.tube([(0, y, 0) for _, y in q], [r for r, _ in q], 'slats', W_, 22, k=1.6, gloss=0.75)
	ring(p, (0, 0.604, 0), 0.021, 0.005, 'brass', (1, 1, 1), 6, 16, 'y'); [p.ball((0.056 * S(a), y, 0.056 * C(a)), r, 'linen', (0.97, 0.96, 0.93), 10, 7, 1.5) for a, y, r in ((20, 0.30, 0.018), (75, 0.42, 0.014), (200, 0.24, 0.020), (300, 0.36, 0.016))]
@friend('post_ottobot')
def _f(p):
	foot(p, 0.110); [p.lathe([(0.052, 0.02 + 0.09 * i), (0.052, 0.112 + 0.09 * i)], (0, 0, 0), 'paint', lin(0.98, 0.76, 0.10) if i % 2 else (0.05, 0.05, 0.055), 20, gloss=0.6) for i in range(6)]; p.lathe([(0.052, 0.56), (0.058, 0.565), (0.058, 0.580), (0.030, 0.586)], (0, 0, 0), 'chrome', STEEL, 20); c = lin(0.36, 0.72, 0.78); p.box((0.150, 0.118, 0.128), (0, 0.650, 0), 'paint', c, soft=0.020, gloss=0.45)
	for s in (-1, 1): p.ball((s * 0.036, 0.664, 0.064), 0.019, 'glow', (0.5, 0.95, 1.0), 12, 9, gloss=NEON + 0.35); p.lathe([(0.0235, 0), (0.0235, 0.010), (0.0190, 0.010)], (s * 0.036, 0.664, 0.060), 'chrome', CHROME, 14, pitch=90); p.lathe([(0.020, 0), (0.020, 0.016), (0.010, 0.024), (0, 0.025)], (s * 0.074, 0.650, 0), 'chrome', CHROME, 12, roll=-90 * s)
	[p.box((0.010, 0.014, 0.006), (-0.030 + 0.015 * i, 0.616, 0.064), 'plain', DARK, soft=0.0) for i in range(5)]; p.tube([(0, 0.705, 0), (0, 0.760, 0)], 0.0045, 'chrome', CHROME, 6); p.ball((0, 0.770, 0), 0.016, 'plain', RED, 10, 8, gloss=0.15)


# ---- what they hand out, hold and use ----------------------------------------------------------------------------------------------------------------
def sour(p, c, dark):
	"""A drop with crystals on it, in a twist of cellophane."""
	d = p.dice; p.ball((0, 0, 0), 0.050, 'plain', c, 22, 15, 0.92, gloss=0.10)
	for i in range(170): u = 1 - 2 * (i + 0.5) / 170; f = i * 2.39996; v = np.array([math.sqrt(1 - u * u) * math.cos(f), u * 0.92, math.sqrt(1 - u * u) * math.sin(f)]); k = d.uniform(0.0030, 0.0056); p.box((k, k, k), tuple(v * 0.0508), 'glow_white' if i % 9 == 0 else 'plain', np.minimum(np.array(c) * 0.5 + 0.55, 1.1), d.uniform(0, 90), d.uniform(0, 90), d.uniform(0, 90), soft=k * 0.12, gloss=0.12)
	for s in (-1, 1):
		T = np.linspace(0, 2 * np.pi, 49); g = np.array([[(s * (0.044 + 0.052 * v), (0.007 + 0.036 * v ** 1.2) * math.sin(t) * (1 + 0.22 * math.sin(9 * t) * v), (0.007 + 0.036 * v ** 1.2) * math.cos(t) * (1 + 0.22 * math.sin(9 * t) * v)) for t in T] for v in np.linspace(0, 1, 7)]); p.add(kit.sheet(g[:, ::(-1 if s > 0 else 1)], P['plain'], np.minimum(np.array(c) * 1.1 + 0.08, 1), 0.08, None, 1.0, True)); ring(p, (s * 0.047, 0, 0), 0.0075, 0.0026, 'gold', GOLD, 6, 14, 'x')
@friend('drop_0')
def _f(p): sour(p, lin(0.66, 0.96, 0.10), 0)
@friend('drop_1')
def _f(p): sour(p, lin(1.0, 0.24, 0.16), 0)
@friend('drop_2')
def _f(p): sour(p, lin(0.22, 0.62, 1.0), 0)
@friend('sour')
def _f(p):		# how brave two tongues are, in drops. It stands on the counter
	W, H = 0.64, 0.92; p.box((W + 0.06, 0.05, 0.25), (0, 0.025, 0), 'slats', OAK, soft=0.010, k=1.2); p.box((W + 0.03, 0.014, 0.225), (0, 0.057, 0), 'gold', GOLD, soft=0.004); p.box((W, H - 0.14, 0.045), (0, 0.06 + (H - 0.14) / 2, -0.055), 'paint', lin(1.0, 0.86, 0.90), soft=0.008, gloss=0.45)
	for x in (-W / 2 + 0.012, W / 2 - 0.012): p.tube([(x, 0.06, -0.02), (x, H - 0.08, -0.02)], 0.016, 'candy', (1, 1, 1), 12, k=5.0, gloss=0.25); p.ball((x, H - 0.065, -0.02), 0.024, 'gold', GOLD, 12, 9)
	a = np.linspace(0, np.pi, 25); q = [(-(W / 2 - 0.02) * math.cos(b), H - 0.10 + 0.135 * math.sin(b), -0.055) for b in a]; g = np.array([[(x, H - 0.10, -0.034) for x, _, _ in q], [(x, y, -0.034) for x, y, _ in q]]); p.add(kit.sheet(g[::-1], P['paint'], lin(0.95, 0.32, 0.44), 0.45, None, 1.0, True, 0.04)); p.tube(q, 0.013, 'gold', GOLD, 8)
	p.M = mat((0, H - 0.055, -0.030)); star(p, 0.050, 'gold', GOLD, 0.014); p.M = np.eye(4)
	for s in (-1, 1):
		x = s * 0.150; p.lathe([(0.030, 0), (0.060, 0.004), (0.062, 0.020), (0.052, 0.030), (0.050, 0.040)], (x, 0.064, 0.020), 'brass', (1, 1, 1), 24); [ring(p, (x, 0.150 + 0.058 * i, 0.020), 0.0425, 0.0022, 'glass' if i % 5 else 'gold', (2.4, 2.6, 2.7) if i % 5 else GOLD, 5, 22, 'y') for i in range(11)]; [p.box((0.022 if i % 5 else 0.040, 0.004, 0.003), (x + 0.066 + (0 if i % 5 else 0.009), 0.150 + 0.058 * i, -0.031), 'plain', DARK, soft=0.0) for i in range(11)]
		p.lathe([(0.050, 0), (0.054, 0.006), (0.054, 0.018), (0.040, 0.028), (0.016, 0.034), (0.012, 0.050)], (x, 0.755, 0.020), 'brass', (1, 1, 1), 24); b = np.linspace(8, 90, 8); p.lathe([(0.030 * C(v), 0.800 + 0.026 * S(v)) for v in b], (x, 0, 0.020), 'gold', GOLD, 18); c = lin(0.10, 0.36, 0.90) if s < 0 else lin(0.96, 0.42, 0.08); p.lathe([(0.030, 0), (0.030, 0.004), (0, 0.005)], (x - 0.075, 0.118, -0.0315), 'plain', c, 20, pitch=90, gloss=0.25)
@friend('juice')
def _f(p): p.lathe([(0, 0), (0.0375, 0.0), (0.0385, 0.01), (0.0385, 0.985), (0.036, 1.0), (0, 0.994)], (0, 0, 0), 'glow', lin(0.62, 0.98, 0.06), 22, gloss=NEON + 0.10)
@friend('scissor')
def _f(p):		# one half. The other half is the same one, turned over
	q = [(0.000, 0.012), (0.012, 0.012), (0.0125, 0.030), (0.0110, 0.080), (0.0070, 0.130), (0.0015, 0.168), (-0.0012, 0.170), (-0.0010, 0.080), (-0.0020, 0.030)]; a = np.array([(x, y, 0.0024) for x, y in q]); g = Geo(); mid = a.mean(0) + (0, 0, 0.0016); n = len(a)
	for z, s in ((1, 1), (-1, -1)): b = a * (1, 1, z); m = mid * (1, 1, z); [g.put([b[i], b[(i + 1) % n], m], np.tile([0, 0, float(s)], (3, 1)), np.array([b[i][:2], b[(i + 1) % n][:2], m[:2]]) * 8, [[0, 1, 2]] if s > 0 else [[0, 2, 1]], P['chrome'], (0.86, 0.88, 0.90), 1.0) for i in range(n)]
	p.add(g); p.tube(np.vstack([a * (1, 1, 0), a[:1] * (1, 1, 0)]), 0.0024, 'chrome', (0.90, 0.91, 0.92), 6, k=3.0); p.tube([(0.004, 0.022, 0), (-0.002, -0.012, 0), (-0.013, -0.045, 0)], [0.0085, 0.0075, 0.0070], 'chrome', (0.84, 0.86, 0.88), 9); t = np.linspace(0, 2 * np.pi, 29)[:-1]; p.add(kit.tube(np.array([(-0.032 + 0.023 * math.sin(b), -0.078 + 0.034 * math.cos(b), 0) for b in t]), 0.0082, 9, P['plain'], lin(0.90, 0.14, 0.16), 0.22, 1.0, closed=True)); p.lathe([(0.0075, -0.0058), (0.0075, 0.0058), (0.0040, 0.0072), (0, 0.0072)], (0.004, 0.016, 0), 'brass', (1, 1, 1), 14, pitch=90)
@friend('comb')
def _f(p): c = lin(0.13, 0.42, 0.46); p.tube([(0, y, 0) for y in np.linspace(-0.10, 0.10, 9)], 0.0062, 'plain', c, 8, gloss=0.2); [p.box((0.034 - 0.004 * abs(i - 14) / 14, 0.0028 if i < 14 else 0.0040, 0.0034), (0.020, -0.096 + (0.0060 * i if i < 14 else 0.084 + 0.0098 * (i - 14)), 0), 'plain', c, soft=0.0008, gloss=0.2) for i in range(25)]
@friend('bread')
def _f(p):		# what he carries is in no hurry
	p.thing('basket_c', (0, 0, 0), 0, k=1.0); n, m = 21, 17; g = np.zeros((n, m, 3))
	for i in range(n):
		for j in range(m): u, v = -1 + 2 * i / (n - 1), -1 + 2 * j / (m - 1); w = max(abs(u), abs(v)); g[i, j] = (v * 0.262, 0.215 + (0.030 * math.cos(v * 2.2) * math.cos(u * 2.0) if w < 0.86 else -0.10 * (w - 0.86) / 0.14 + 0.020) + 0.006 * math.sin(u * 11 + v * 5), u * 0.152)
	p.add(kit.sheet(g, P['gingham'], lin(0.98, 0.56, 0.50), 1.0, None, 3.0, True, 0.004)); [p.thing(a, (x, y, z), yw, pi, ro, k=k) for a, x, y, z, yw, pi, ro, k in (('loaf_b', -0.075, 0.226, 0.030, 70, 0, 12, 0.92), ('loaf_a', 0.105, 0.228, 0.055, 15, 0, 0, 1.20), ('loaf_c', 0.150, 0.235, -0.050, 40, 28, 0, 1.15), ('loaf_e', 0.030, 0.290, -0.030, -35, 0, 0, 1.15), ('loaf_d', -0.150, 0.300, -0.030, 10, 20, 0, 1.25))]
	t = np.linspace(-0.34, 0.34, 15); p.add(kit.tube(np.array([(-0.02 + 0.30 * a, 0.34 + 0.42 * (a + 0.34), -0.075 + 0.05 * a) for a in t]), 0.032 * (1 - np.abs(t / 0.34) ** 5 * 0.7), 12, P['dough'], (0.98, 0.64, 0.33), 0.8, 2.0)); [p.box((0.040, 0.007, 0.014), (-0.02 + 0.30 * a - 0.018, 0.34 + 0.42 * (a + 0.34) + 0.012, -0.075 + 0.05 * a + 0.024), 'dough', (1.1, 1.0, 0.80), yaw=20, roll=54, pitch=40, soft=0.003) for a in (-0.22, -0.11, 0.0, 0.11, 0.22)]
@friend('loaf')
def _f(p): p.thing('loaf_b', (0, 0, 0), 0, k=1.15)
def tin(p, c, eyes, kind=0):
	"""A tin robot without arms: those are fr_tin_arm, so that they can wave them."""
	M = p.M; p.M = M @ mat((0, 0, 0), 0, 0, 0, 1.0); D_ = np.array(c); p.box((0.20, 0.21, 0.135), (0, 0.255, 0), 'paint', c, soft=0.018, k=1.4, gloss=0.42); p.box((0.206, 0.018, 0.141), (0, 0.166, 0), 'chrome', STEEL, soft=0.004); p.box((0.206, 0.018, 0.141), (0, 0.346, 0), 'chrome', STEEL, soft=0.004); [p.ball((x * 0.088, y, 0.069), 0.0055, 'chrome', (0.85, 0.85, 0.85), 8, 6) for x in (-1, 1) for y in (0.190, 0.322)]
	p.box((0.128, 0.092, 0.006), (0, 0.262, 0.069), 'plain', CREAM, soft=0.002, gloss=0.3); [p.lathe([(0.0115, 0), (0.0115, 0.006), (0.009, 0.009), (0, 0.009)], (-0.040 + 0.040 * i, 0.238, 0.072), 'glow' if i == kind % 3 else 'plain', GAY[(i + kind) % 5], 12, pitch=90, gloss=NEON + 0.1 if i == kind % 3 else 0.2) for i in range(3)]; p.lathe([(0.021, 0), (0.021, 0.003), (0, 0.0035)], (0.030, 0.282, 0.072), 'plain', (0.95, 0.94, 0.88), 16, pitch=90, gloss=0.3); p.box((0.003, 0.016, 0.0015), (0.034, 0.288, 0.0765), 'plain', RED, roll=-35, soft=0.0); p.box((0.050, 0.020, 0.003), (-0.030, 0.282, 0.0725), 'louvre', (0.5, 0.52, 0.55), soft=0.0, k=10.0)
	[p.lathe([(r, 0), (r, 0.006)], (0, 0.352 + 0.008 * i, 0), 'plain', RUBBER, 16) for i, r in enumerate((0.036, 0.031, 0.036, 0.031))]; h = 0.445
	if kind % 4 == 0: p.box((0.150, 0.118, 0.118), (0, h, 0), 'paint', D_ * 0.95, soft=0.022, gloss=0.42)
	elif kind % 4 == 1: p.lathe([(0.066, -0.055), (0.074, -0.050), (0.074, 0.030), (0.066, 0.050), (0.045, 0.068), (0, 0.075)], (0, h, 0), 'paint', D_ * 0.95, 26, gloss=0.42)
	elif kind % 4 == 2: p.taper((0.105, 0.095), (0.165, 0.125), 0.118, (0, h - 0.058, 0), 'paint', D_ * 0.95, gloss=0.42)
	else: p.box((0.122, 0.140, 0.112), (0, h + 0.008, 0), 'paint', D_ * 0.95, soft=0.030, gloss=0.42)
	z = {0: 0.059, 1: 0.071, 2: 0.056, 3: 0.056}[kind % 4]
	for s in (-1, 1): p.ball((s * 0.034, h + 0.014, z), 0.0185, 'glow', eyes, 14, 10, gloss=NEON + 0.22); p.lathe([(0.0235, 0), (0.0235, 0.011), (0.0185, 0.011)], (s * 0.034, h + 0.014, z - 0.004), 'chrome', CHROME, 16, pitch=90); p.ball((s * 0.034 + 0.003, h + 0.013, z + 0.0165), 0.006, 'plain', (0.02, 0.02, 0.03), 8, 6, gloss=0.1); p.lathe([(0.019, 0), (0.019, 0.012), (0.010, 0.020), (0.010, 0.026), (0, 0.027)], (s * (0.074 if kind % 4 != 3 else 0.060), h, 0), 'chrome', CHROME, 14, roll=-90 * s); p.lathe([(0.026, 0), (0.026, 0.012), (0, 0.018)], (s * 0.099, 0.318, 0), 'chrome', STEEL, 14, roll=-90 * s)
	[p.box((0.008, 0.016, 0.004), (-0.024 + 0.012 * i, h - 0.032, z - 0.001), 'plain', (0.95, 0.95, 0.92) if i % 2 else DARK, soft=0.0) for i in range(5)]; [p.tube([(s * 0.054, 0.150, 0), (s * 0.054, 0.062, 0)], 0.0215, 'chrome', (0.62, 0.64, 0.66), 12) for s in (-1, 1)]; [ring(p, (s * 0.054, y, 0), 0.0215, 0.004, 'plain', RUBBER, 6, 16, 'y') for s in (-1, 1) for y in (0.085, 0.105, 0.125)]; [p.box((0.080, 0.046, 0.128), (s * 0.056, 0.026, 0.016), 'paint', D_ * 0.72, soft=0.014, gloss=0.42) for s in (-1, 1)]; [p.box((0.084, 0.010, 0.132), (s * 0.056, 0.005, 0.016), 'plain', RUBBER, soft=0.003, gloss=0.8) for s in (-1, 1)]
	top = h + {0: 0.058, 1: 0.074, 2: 0.060, 3: 0.078}[kind % 4]; p.tube([(0, top, 0), (0, top + 0.055, 0)], 0.0036, 'chrome', CHROME, 7); p.ball((0, top + 0.064, 0), 0.0135, 'glow', (1.0, 0.16, 0.10), 12, 9, gloss=NEON + 0.12); p.tube([(0, 0.262, -0.068), (0, 0.262, -0.105)], 0.007, 'brass', (1, 1, 1), 8); [ring(p, (s * 0.030, 0.262, -0.110), 0.022, 0.0065, 'brass', (1, 1, 1), 7, 18, 'z') for s in (-1, 1)]; p.M = M
for _i, (_c, _e) in enumerate(((lin(0.92, 0.26, 0.20), (1.0, 0.85, 0.30)), (lin(0.12, 0.56, 0.60), (0.40, 0.95, 1.0)), (lin(0.96, 0.66, 0.12), (0.50, 1.0, 0.55)), (lin(0.55, 0.30, 0.74), (1.0, 0.55, 0.85)))): friend('tin_%d' % _i)(lambda p, c=_c, e=_e, i=_i: tin(p, c, e, i))
@friend('tin_arm')
def _f(p):		# it hangs down from its shoulder at 0
	p.ball((0, 0, 0), 0.021, 'chrome', STEEL, 14, 10); q = [(0, -0.012, 0), (0.006, -0.050, 0.002), (0.004, -0.090, 0.008), (0.0, -0.128, 0.014)]; p.tube(q, 0.0125, 'chrome', (0.60, 0.62, 0.65), 11); [ring(p, tuple(np.array(q[0]) + (np.array(q[3]) - q[0]) * t + (0.004 * math.sin(t * 3), 0, 0)), 0.0125, 0.0032, 'plain', RUBBER, 6, 14, 'y') for t in (0.12, 0.26, 0.40, 0.54, 0.68, 0.82)]; p.lathe([(0.017, 0), (0.019, 0.006), (0.019, 0.020), (0.012, 0.026)], (0.0, -0.152, 0.015), 'chrome', CHROME, 14); [p.tube([(s * 0.006, -0.150, 0.015), (s * 0.022, -0.166, 0.017), (s * 0.018, -0.190, 0.019), (s * 0.006, -0.198, 0.020)], 0.0058, 'chrome', (0.75, 0.77, 0.80), 8) for s in (-1, 1)]
@friend('plug')
def _f(p):		# goes into anything, even you. It looks along +z
	p.lathe([(0.012, -0.075), (0.016, -0.070), (0.017, -0.030), (0.040, -0.012), (0.052, 0.004), (0.054, 0.030), (0.050, 0.038), (0, 0.040)], (0, 0, 0), 'plain', lin(0.98, 0.78, 0.12), 26, pitch=90, gloss=0.30); [p.box((0.007, 0.018, 0.046), (s * 0.017, 0, 0.060), 'brass', (1, 1, 1), soft=0.003) for s in (-1, 1)]; [p.ball((s * 0.0185, 0.0340, 0.020), 0.0085, 'plain', (0.95, 0.95, 0.95), 10, 8, gloss=0.2) for s in (-1, 1)]; [p.ball((s * 0.0185, 0.0405, 0.0225), 0.0040, 'plain', (0.02, 0.02, 0.02), 8, 6, gloss=0.1) for s in (-1, 1)]; [ring(p, (0, 0, -0.045 - 0.010 * i), 0.0165, 0.0030, 'plain', RUBBER, 6, 16, 'z') for i in range(3)]
@friend('coin')
def _f(p):		# a stamp of one of the six. Their face is laid on in the game
	p.lathe([(0, -0.013), (0.128, -0.013), (0.146, -0.011), (0.152, -0.005), (0.152, 0.005), (0.146, 0.011), (0.128, 0.013), (0.126, 0.0085), (0, 0.0085)], (0, 0, 0), 'gold', GOLD, 48, pitch=90, k=1.5); [p.box((0.0055, 0.009, 0.020), (0.1515 * S(a), 0.1515 * C(a), 0), 'gold', GOLD, roll=-a, soft=0.0015) for a in range(0, 360, 6)]; [p.ball((0.137 * S(a), 0.137 * C(a), 0.0118), 0.0038, 'gold', GOLD, 8, 6) for a in range(0, 360, 15)]
@friend('score')
def _f(p):		# who has bowled over how much
	W, H = 1.16, 0.92; p.box((W, H, 0.050), (0, 0, 0), 'plain', (0.018, 0.020, 0.030), soft=0.006, gloss=0.35); [p.box((W + 0.09, 0.050, 0.085), (0, s * (H / 2 + 0.018), 0.006), 'paint', lin(0.30, 0.18, 0.52), soft=0.014, gloss=0.4) for s in (-1, 1)]; [p.box((0.050, H + 0.02, 0.085), (s * (W / 2 + 0.018), 0, 0.006), 'paint', lin(0.30, 0.18, 0.52), soft=0.014, gloss=0.4) for s in (-1, 1)]
	n = 20; [p.ball((-W / 2 + W * (i + 0.5) / n, s * (H / 2 + 0.018), 0.052), 0.0145, 'glow', (1.0, 0.80, 0.34) if i % 2 else (0.40, 1.0, 0.92), 10, 7, gloss=NEON + (0.10 if i % 2 else 0.30)) for i in range(n) for s in (-1, 1)]; [p.ball((s * (W / 2 + 0.018), -H / 2 + H * (i + 0.5) / 15, 0.052), 0.0145, 'glow', (1.0, 0.80, 0.34) if i % 2 else (0.40, 1.0, 0.92), 10, 7, gloss=NEON + (0.10 if i % 2 else 0.30)) for i in range(15) for s in (-1, 1)]
	p.box((W - 0.09, 0.006, 0.004), (0, H / 2 - 0.205, 0.027), 'glow', (0.40, 1.0, 0.92), soft=0.0, gloss=NEON + 0.30); [p.tube([(s * 0.40, H / 2 + 0.04, 0), (s * 0.40, H / 2 + 0.9, 0)], 0.008, 'chrome', STEEL, 7) for s in (-1, 1)]
	M = p.M; p.M = M @ mat((-0.47, H / 2 - 0.105, 0.030), 0, 0, 0, 0.62); p.lathe([(0.075, -0.10), (0.090, 0.075), (0.096, 0.082), (0.096, 0.095), (0.070, 0.108), (0, 0.112)], (0, 0, 0), 'plain', (0.60, 0.64, 0.68), 20, gloss=0.4) if False else None; p.M = M


# ---- to be worn --------------------------------------------------------------------------------------------------------------------------------------
def worn(name): return piece(70, 0, name, rays=14, share=(0.46, 0.18))
CAP, UNDER = lin(0.60, 0.90, 0.13), lin(0.31, 0.56, 0.08)
def cactus(p, k=1.0):
	"""Two arms, flat enough to be sewn on: black, then mint, then green. It looks to +z."""
	M = p.M; bend = lambda s: [(0, 0.034, 0), (s * 0.018, 0.034, 0), (s * 0.030, 0.036, 0), (s * 0.038, 0.042, 0), (s * 0.041, 0.052, 0), (s * 0.041, 0.070 if s < 0 else 0.080, 0)]
	for i, (more, page, c, up) in enumerate(((0.0085, 'plain', (0.012, 0.014, 0.012), 0.0), (0.0040, 'canvas', lin(0.62, 0.96, 0.70), 0.0035), (0.0, 'canvas', lin(0.06, 0.62, 0.28), 0.0065))):
		p.M = M @ mat((0, 0, up * k), 0, 0, 0, (k, k, k * (0.34 if i < 2 else 0.42))); a = [(0, -0.030 + more * 0.2, 0), (0, 0.0, 0), (0, 0.05, 0), (0, 0.088, 0)]; p.tube(a, 0.0205 + more, page, c, 18, gloss=0.8, k=6.0); p.ball((0, 0.088, 0), 0.0205 + more, page, c, 18, 12, gloss=0.8, k=6.0); p.ball((0, -0.030 + more * 0.2, 0), 0.0205 + more, page, c, 18, 12, 0.25, gloss=0.8, k=6.0)
		for s in (-1, 1): q = bend(s); p.tube(q, 0.0118 + more, page, c, 14, gloss=0.8, k=6.0); p.ball(q[-1], 0.0118 + more, page, c, 14, 10, gloss=0.8, k=6.0)
	p.M = M @ mat((0, 0, 0.0065 * k), 0, 0, 0, k); z = lambda x, r: 0.42 * math.sqrt(max(r * r - x * x, 0)) + 0.0006
	for x in (-0.010, 0.0, 0.010): p.tube([(x, y, z(x, 0.0205)) for y in np.linspace(-0.026, 0.094 - abs(x) * 0.5, 8)], 0.0009, 'plain', lin(0.03, 0.36, 0.16), 4)
	[p.ball((x, y, z(x, 0.0205)), 0.0012, 'plain', lin(0.80, 1.0, 0.82), 5, 4) for x, y in ((-0.0055, -0.012), (0.0050, 0.004), (-0.0045, 0.022), (0.0055, 0.040), (-0.0055, 0.058), (0.0045, 0.074), (-0.0040, 0.090), (0.0135, 0.018), (-0.0138, 0.038), (0.0138, 0.060))]; p.M = M
@worn('hat_cactus')
def _f(p):		# his own. He has nine more, all the same
	R, H, n, m = 0.273, 0.262, 97, 22; T = np.linspace(0, 2 * np.pi, n); w = 0.40		# 0 is the front
	def at(t, u, out=0.0):
		b = (t + np.pi) % (2 * np.pi) - np.pi; back = abs(b) - (np.pi - w); lift = 0.066 * math.sqrt(max(1 - ((np.pi - abs(b)) / w) ** 2, 0)) if back > 0 else 0.0; f = 0.5 + 0.5 * math.cos(t); y0 = lift; q = u * math.pi / 2; e = 0.60 - 0.13 * f; r = R * max(math.cos(q), 0.0) ** e; y = H * math.sin(q) ** (0.86 + 0.10 * f); y = y0 + (H - y0) * (y / H) if u < 1 else H
		if y0 > 0: q2 = math.asin(min((y / H) ** (1 / (0.86 + 0.10 * f)), 1)); r = R * max(math.cos(q2), 0.0) ** e
		s = abs(math.sin(3 * t)); r += (0.0045 * min(s * 2.2, 1) - 0.0030) * min(r / 0.08, 1) + out * min(r / 0.05, 1); return (r * math.sin(t) * 0.985, y + (out if u > 0.75 else 0) * 0.7, r * math.cos(t) * 1.03 - 0.004)
	U = np.concatenate([np.linspace(0, 0.62, 12), np.linspace(0.70, 1.0, m - 12)]); g = np.array([[at(t, u) for t in T] for u in U]); p.add(kit.sheet(g[:, ::-1], P['canvas'], CAP, 0.92, None, 4.0, True, 0.004))
	for i in range(6):
		t = i * math.pi / 3		# the seams, and a row of stitches on either side of each
		p.tube([at(t, u, 0.0022) for u in np.linspace(0.02, 0.97, 16)], 0.0019, 'canvas', np.array(CAP) * 0.55, 5, k=5.0)
		for s in (-1, 1): [p.tube([at(t + s * 0.030 / max(math.cos(u * 1.45), 0.22), u, 0.0014), at(t + s * 0.030 / max(math.cos((u + 0.026) * 1.45), 0.22), u + 0.026, 0.0014)], 0.0011, 'plain', lin(0.72, 0.95, 0.36), 4) for u in np.arange(0.03, 0.86, 0.045)]
		q = at(t + math.pi / 6, 0.60, 0.0015); a = np.array(q) - (0, 0.10, 0); a /= np.linalg.norm(a); M = p.M; p.M = M @ mat(q, math.degrees(math.atan2(a[0], a[2])), -math.degrees(math.asin(a[1]))); ring(p, (0, 0, 0), 0.0062, 0.0020, 'cloth', np.array(CAP) * 0.70, 6, 14, 'z'); p.lathe([(0.005, 0), (0, 0.0002)], (0, 0, 0), 'plain', (0.02, 0.03, 0.01), 10, pitch=90); p.M = M
	p.ball((0, H + 0.004, -0.004), 0.0165, 'canvas', CAP, 16, 9, 0.62, k=6.0)
	# the brim is flat. That is the whole point
	A = np.radians(np.linspace(-82, 82, 41)); V = np.linspace(0, 1, 11); b = np.zeros((11, 41, 3)); arc = lambda a, v: (math.sin(a) * (R * 0.985 + (0.030 * v)) * (1 + 0.02 * v), 0.012 - 0.018 * v * math.cos(a) - 0.030 * abs(math.sin(a)) ** 3 * (0.35 + 0.65 * v), math.cos(a) * R * 1.03 - 0.004 + v * 0.205 * max(math.cos(a * 1.02), 0) ** 0.62)
	for i, v in enumerate(V):
		for j, a in enumerate(A): b[i, j] = arc(a, v)
	p.add(kit.sheet(b, P['canvas'], CAP, 0.88, None, 4.0)); lo = b - (0, 0.0085, 0); p.add(kit.sheet(lo[:, ::-1], P['canvas'], UNDER, 0.95, None, 4.0)); edge = np.array([arc(a, 1.0) for a in A]) - (0, 0.0042, 0); p.tube(edge, 0.0056, 'canvas', CAP, 8, k=5.0)
	for v in (0.12, 0.27, 0.42, 0.57, 0.72, 0.87): pts = [arc(a, v) for a in np.radians(np.linspace(-74, 74, 112))]; [p.tube([np.array(pts[i]) + (0, 0.0009, 0), np.array(pts[i + 1]) + (0, 0.0009, 0)], 0.0010, 'plain', lin(0.72, 0.95, 0.36), 4) for i in range(0, 110, 2)]
	for y in (0.012, 0.030): t = np.linspace(np.pi - 0.44, np.pi + 0.44, 13); p.tube([((R + 0.002) * math.sin(a) * 0.985, y, (R + 0.002) * math.cos(a) * 1.03 - 0.004) for a in t], 0.0062, 'plain', np.array(CAP) * 0.8, 7, gloss=0.35)
	for i in range(7): a = np.pi - 0.30 + 0.10 * i; p.ball(((R + 0.008) * math.sin(a) * 0.985, 0.021, (R + 0.008) * math.cos(a) * 1.03 - 0.004), 0.0052, 'plain', lin(0.40, 0.66, 0.08), 9, 6, gloss=0.3)
	t = np.linspace(0, 2 * np.pi, 65)[:-1]; p.add(kit.tube(np.array([((R - 0.006) * math.sin(a), 0.010 + (0.056 * math.sqrt(max(1 - ((np.pi - abs((a + np.pi) % (2 * np.pi) - np.pi)) / w) ** 2, 0)) if abs((a + np.pi) % (2 * np.pi) - np.pi) > np.pi - w else 0), (R - 0.006) * math.cos(a) * 1.03) for a in t]), 0.010, 7, P['canvas'], np.array(CAP) * 0.55, 1.0, 4.0, closed=True))
	q = at(0, 0.36); M = p.M; p.M = M @ mat((0, 0.088, at(0, 0.30)[2] + 0.0045), 0, -7); cactus(p, 1.12); p.M = M
@worn('hat_tiny')
def _f(p):		# it fits a mouse, or a very sure head
	hat(p, (0.075, 0.012, 0.03), 'top', BLACK_, lin(0.80, 0.09, 0.12), 0.66, 12, 17); M = p.M; p.M = M @ mat((0.075, 0.012, 0.03), 12, 0, 17, 0.66); p.box((0.052, 0.074, 0.0022), (0.040, 0.074, 0.103), 'plain', (0.95, 0.94, 0.90), yaw=14, roll=-14, soft=0.0008, gloss=0.4); [p.ball((0.040 + x, 0.080 + y, 0.1045), r, 'plain', lin(0.90, 0.10, 0.16), 10, 6, gloss=0.4) for x, y, r in ((-0.0065, 0.004, 0.0085), (0.0065, 0.004, 0.0085), (0.0, -0.005, 0.0065))]
	ring(p, (0, 0.0165, 0), 0.146, 0.0026, 'gold', GOLD, 6, 34, 'y'); p.M = M
	t = np.linspace(0, 1, 30)
	for s in (-1, 1): p.tube([(s * 0.262 * math.sin(a), -0.150 + 0.268 * math.cos(a) , 0.02 + 0.03 * math.sin(a)) for a in t * 1.9 + 0.25], 0.0024, 'plain', (0.92, 0.90, 0.86), 5)
@worn('hat_lid')
def _f(p):		# first prize. The bin wants it back
	Z = (0.80, 0.82, 0.84); n = 73; rs = [(0.285, 0.0), (0.297, 0.004), (0.299, 0.013), (0.290, 0.020), (0.276, 0.022), (0.262, 0.030), (0.215, 0.055), (0.208, 0.062), (0.200, 0.061), (0.150, 0.078), (0.143, 0.085), (0.135, 0.084), (0.070, 0.098), (0.0, 0.102)]; T = np.linspace(0, 2 * np.pi, n); dent = lambda x, z: -0.020 * math.exp(-((x - 0.15) ** 2 + (z - 0.09) ** 2) / 0.0036) - 0.012 * math.exp(-((x + 0.12) ** 2 + (z + 0.13) ** 2) / 0.0030)
	g = np.array([[(r * math.sin(t), y + dent(r * math.sin(t), r * math.cos(t)), r * math.cos(t)) for t in T] for r, y in rs]); p.add(kit.sheet(g[:, ::-1], P['iron'], Z, 0.75, None, 1.6, True, 0.004)); [p.tube([(0.262 * S(a), 0.032 + dent(0.262 * S(a), 0.262 * C(a)), 0.262 * C(a)), (0.212 * S(a), 0.060 + dent(0.212 * S(a), 0.212 * C(a)), 0.212 * C(a))], 0.0042, 'iron', Z, 6, k=1.5) for a in range(0, 360, 15)]
	p.tube([(-0.070, 0.098, 0), (-0.068, 0.128, 0), (-0.056, 0.142, 0), (0.056, 0.142, 0), (0.068, 0.128, 0), (0.070, 0.098, 0)], 0.0088, 'iron', (0.58, 0.60, 0.62), 10, k=2.0); [(p.box((0.030, 0.004, 0.022), (s * 0.072, 0.099, 0), 'iron', (0.6, 0.6, 0.6), soft=0.001, roll=-s * 10), [p.ball((s * 0.072 + e * 0.009, 0.102, 0), 0.0035, 'chrome', STEEL, 7, 5) for e in (-1, 1)]) for s in (-1, 1)]
	M = p.M; p.M = M @ mat((0, 0.052, 0.236), 0, -62); p.lathe([(0.048, 0), (0.048, 0.003), (0.044, 0.005), (0, 0.005)], (0, 0, 0), 'plain', lin(0.16, 0.30, 0.72), 28, pitch=90, gloss=0.3); p.M = p.M @ mat((0, 0, 0.0055)); star(p, 0.034, 'gold', GOLD, 0.008); p.M = M
@worn('hat_bun')
def _f(p):		# a head in a bun. Please do not lick the customers
	B = (1.10, 0.66, 0.30); a = np.linspace(0, 90, 15); p.lathe([(0.250, 0.028), (0.286, 0.020)] + [(0.302 * C(b) ** 0.82, 0.050 + 0.215 * S(b)) for b in a], (0, 0, 0), 'dough', B, 44, k=1.6, gloss=0.35, sharp=60); d = p.dice
	for i in range(130):
		b, t = math.degrees(math.asin(d.uniform(0.28, 0.995))), d.uniform(0, 360); n = np.array([S(t) * C(b), S(b) * 1.15, C(t) * C(b)]); n /= np.linalg.norm(n); q = np.array([0.302 * C(b) ** 0.82 * S(t), 0.050 + 0.215 * S(b), 0.302 * C(b) ** 0.82 * C(t)]); M = p.M; p.M = M @ mat(q, t, 90 - b, 0) @ mat((0, 0, 0), 0, 0, 0) @ mat((0, 0, 0), d.uniform(0, 360)); p.ball((0, 0.0004, 0), 0.0082, 'plain', (0.96, 0.88, 0.66), 7, 5, 0.42, gloss=0.4); p.M = M
	t = np.linspace(0, 2 * np.pi, 145); g = np.zeros((5, 145, 3))
	for i in range(5):
		for j, b in enumerate(t): r = 0.236 + 0.030 * i; g[i, j] = (r * math.sin(b), 0.030 - 0.0045 * i * i * 0.6 + (0.0042 * i) * math.sin(b * 17 + 0.6 * math.sin(b * 5)), r * math.cos(b))
	p.add(kit.sheet(g[:, ::-1], P['cabbage'], (0.80, 1.05, 0.55), 0.5, None, 2.0, True)); q = 0.212
	for b in range(4): x = b * 90 + 45; p.add(kit.sheet(np.array([[(u * S(x) + v * C(x), 0.020 - 0.055 * max(math.hypot(u, v) - 0.262, 0) ** 0.8 * 1.6, u * C(x) - v * S(x)) for v in np.linspace(-(0.33 - u) * 1.0, (0.33 - u) * 1.0, 9)] for u in np.linspace(0.16, 0.328, 8)]), P['plain'], lin(1.0, 0.76, 0.16), 0.35, None, 1.0, True, 0.004))
	p.lathe([(0.10, 0.002), (0.272, 0.002), (0.280, 0.008), (0.280, 0.013), (0.272, 0.018), (0.10, 0.018)], (0, 0, 0), 'plain', lin(0.90, 0.17, 0.12), 44, gloss=0.15); p.lathe([(0.12, -0.034), (0.276, -0.034), (0.290, -0.026), (0.292, -0.014), (0.284, -0.004), (0.20, 0.0)], (0, 0, 0), 'poop', (0.90, 0.75, 0.62), 44, k=2.0, gloss=0.55)


# ---- hair by the master ------------------------------------------------------------------------------------------------------------------------------
def lock(p, path, r, tint, sides=6, page='plain', gloss=0.42): p.tube(path, r, page, tint, sides, gloss=gloss)
def shade(d, c, by=0.22): return np.clip(np.array(c) * d.uniform(1 - by, 1 + by), 0, 1.2)
@worn('hair_one')
def _f(p):		# there it is. He has washed it
	c = lin(0.24, 0.13, 0.07); t = np.linspace(0, 1, 34); q = [(0.012 * math.sin(a * 5) + 0.085 * max(a - 0.45, 0) * 2 * math.cos((a - 0.45) * 13), 0.255 + 0.335 * a - 0.10 * max(a - 0.55, 0) + 0.060 * max(a - 0.45, 0) * math.sin((a - 0.45) * 13), -0.01 + 0.03 * a) for a in t]; p.tube(q, 0.0125 * (1 - t) ** 0.55 + 0.0022, 'plain', c, 10, gloss=0.30); p.ball((0, 0.258, -0.01), 0.022, 'plain', lin(0.90, 0.88, 0.86), 14, 8, 0.45, gloss=0.4)
	M = p.M; p.M = M @ mat((0.003, 0.318, -0.004), 0, 0, 4, 1.25); [p.add(kit.sheet(np.array([[(s * (0.010 + 0.062 * u), v * (0.010 + 0.030 * u ** 0.7) + 0.006 * math.sin(u * 3), 0.012 * math.sin(u * math.pi) * (1 - v * v) + 0.004 * math.sin(v * 9 + u * 5)) for v in np.linspace(-1, 1, 9)] for u in np.linspace(0, 1, 9)])[:, ::(1 if s > 0 else -1)], P['velvet'], lin(0.94, 0.14, 0.20), 0.8, None, 4.0, True, 0.004)) for s in (-1, 1)]; p.ball((0, 0, 0.004), 0.0155, 'velvet', lin(0.86, 0.10, 0.16), 14, 10, 1.1); p.M = M
@worn('hair_rooster')
def _f(p):		# up at five every morning
	d = p.dice; n = 13
	for i in range(n):
		a = math.radians(66 - 168 * i / (n - 1)); base = np.array([0, 0.252 * math.cos(a), 0.252 * math.sin(a)]); out = np.array([0, math.cos(a), math.sin(a)]); up = out * 0.72 + np.array([0, 0.42, -0.24]); up /= np.linalg.norm(up); long = 0.150 + 0.125 * math.sin(math.pi * (i + 1.4) / (n + 1.2)); along = np.array([0, -math.sin(a), math.cos(a)])
		for j in range(30):
			u, v = d.uniform(-1, 1), d.uniform(-1, 1); s = base + along * 0.026 * v + np.array([0.020 * u, 0, 0]) - out * 0.012; e = base + up * long * (1 - 0.32 * (u * u + v * v) * 0.5) * d.uniform(0.90, 1.03) + np.array([0.004 * u, 0, 0]) + along * 0.010 * v; m = (s + e) / 2 + np.array([0.016 * u, 0, 0]) + along * 0.022 * v + out * 0.010; f = j / 30; top = lin(1.0, 0.72, 0.12); low = lin(0.96, 0.16, 0.42); w = [np.array(low) * d.uniform(0.7, 1.0), np.array(low) * 0.5 + np.array(top) * 0.5, np.array(top) * d.uniform(0.85, 1.05)]
			p.tube([s, s * 0.45 + m * 0.55], [0.0062, 0.0072], 'plain', w[0], 5, gloss=0.40, caps=False); p.tube([s * 0.45 + m * 0.55, m * 0.6 + e * 0.4], [0.0072, 0.0060], 'plain', w[1], 5, gloss=0.40, caps=False); p.tube([m * 0.6 + e * 0.4, m * 0.2 + e * 0.8, e], [0.0060, 0.0036, 0.0006], 'plain', w[2], 5, gloss=0.40)
def cap_of(p, n, colours, edge, r=0.268, thick=0.0068, wave=0.004, seg=9, whorl=(0.0, 0.0), rows=3):
	"""Hair that falls from the crown down to a line. edge(turn) -> how far down it goes, as an angle from the top."""
	d = p.dice
	for k in range(rows):
		for i in range(n):
			t = 360 * (i + d.uniform(-0.45, 0.45)) / n; e = edge(t % 360) * (1 + d.uniform(-0.015, 0.015)) * (1 - 0.02 * k); a0 = d.uniform(2, 14); bend = d.uniform(-5, 5); q = []
			for s in np.linspace(0, 1, seg): a = a0 + (e - a0) * s; b = t + bend * math.sin(s * 3.1) + 14 * (1 - s) ** 3; o = r + 0.0055 * k + 0.010 * math.sin(min(s, 1) * 2.6) + d.uniform(-wave, wave) * 0.5; q.append((o * S(a) * S(b), o * C(a), o * S(a) * C(b)))
			w = thick * d.uniform(0.75, 1.25); p.tube(q, [w * v for v in (0.7, 1.0, 1.15, 1.25, 1.3, 1.3, 1.25, 1.1, 0.55)][:seg], 'plain', shade(d, colours[int(d.integers(len(colours)))]), 5, gloss=0.36)
@worn('hair_bowl')
def _f(p):		# he used the bowl of the dog. The dog has gone without
	cap_of(p, 118, [lin(0.52, 0.30, 0.13), lin(0.60, 0.36, 0.17), lin(0.45, 0.25, 0.11)], lambda t: 69 if t < 66 or t > 294 else 69 + 33 * min(min(t - 66, 294 - t) / 30, 1))
@worn('hair_tower')
def _f(p):		# up there it is a bit colder
	d = p.dice; W_ = [lin(0.96, 0.80, 0.42), lin(0.90, 0.70, 0.32), lin(0.99, 0.87, 0.55)]; cap_of(p, 84, W_, lambda t: 74 if t < 62 or t > 298 else 74 + 24 * min(min(t - 62, 298 - t) / 30, 1), rows=2); turns = 8.0; N = 230
	for k in range(9):
		o = k * 40; q, rr = [], []
		for t in np.linspace(0, 1, N): a = 360 * turns * t + 8 * math.sin(t * 40 + k); R = 0.200 * (1 - t) ** 0.62 + 0.030; y = 0.185 + 0.400 * t; r0 = 0.0290 * (1 - 0.42 * t); q.append(((R + r0 * C(o + a * 0.9)) * S(a), y + r0 * S(o + a * 0.9), (R + r0 * C(o + a * 0.9)) * C(a) - 0.02 - 0.03 * t)); rr.append(0.0125 * (1 - 0.40 * t))
		p.tube(q, rr, 'plain', shade(d, W_[k % 3], 0.12), 6, gloss=0.34)
	p.ball((0, 0.40, -0.035), 0.12, 'plain', lin(0.62, 0.44, 0.18), 18, 12, 1.5, gloss=0.8); ring(p, (0, 0.292, -0.028), 0.206, 0.013, 'velvet', lin(0.36, 0.62, 0.90), 9, 48, 'y'); M = p.M; p.M = M @ mat((0, 0.292, 0.186), 0, 0, 0, 1.2); [p.add(kit.sheet(np.array([[(s * (0.008 + 0.060 * u), v * (0.008 + 0.028 * u ** 0.7), 0.012 * math.sin(u * math.pi) * (1 - v * v)) for v in np.linspace(-1, 1, 7)] for u in np.linspace(0, 1, 7)])[:, ::(1 if s > 0 else -1)], P['velvet'], lin(0.36, 0.62, 0.90), 0.8, None, 4.0, True, 0.004)) for s in (-1, 1)]; p.ball((0, 0, 0.004), 0.014, 'velvet', lin(0.28, 0.52, 0.80), 12, 9); p.M = M
	from pieces_place import bird
	[p.tube([(0.060 * S(a) * d.uniform(0.7, 1.1), 0.585 + d.uniform(-0.012, 0.022), 0.060 * C(a) * d.uniform(0.7, 1.1) - 0.05), (0.075 * S(a + 55), 0.590 + d.uniform(-0.012, 0.022), 0.075 * C(a + 55) - 0.05), (0.060 * S(a + 105), 0.588 + d.uniform(-0.012, 0.02), 0.060 * C(a + 105) - 0.05)], 0.0026, 'straw', (1.0, 0.85, 0.6), 4) for a in range(0, 360, 9)]; bird(p, (0, 0.585, -0.05), 20, 0.62)
@worn('hair_clown')
def _f(p):		# half price: he only did the sides
	d = p.dice; cs = [lin(0.98, 0.30, 0.10), lin(1.0, 0.42, 0.12), lin(0.90, 0.20, 0.08)]
	for s in (-1, 1):
		c = np.array([s * 0.275, 0.045, -0.020])
		for i in range(150):
			u = 1 - 2 * (i + 0.5) / 150; f = i * 2.39996; n = np.array([math.sqrt(1 - u * u) * math.cos(f), u, math.sqrt(1 - u * u) * math.sin(f)]); q = c + n * np.array([0.105, 0.130, 0.130]) * d.uniform(0.80, 1.04)
			if np.linalg.norm(q) < 0.262: continue
			a = np.cross(n, [0.3, 1, 0.2]); a /= np.linalg.norm(a); b = np.cross(n, a); r = d.uniform(0.017, 0.026); ph = d.uniform(0, 6.3); p.tube([q + (a * math.cos(ph + v * 9.5) + b * math.sin(ph + v * 9.5)) * r * (1 - 0.35 * v) + n * (0.034 * v - 0.012) for v in np.linspace(0, 1, 13)], 0.0088, 'plain', shade(d, cs[i % 3], 0.16), 5, gloss=0.42)
		p.ball(tuple(c), 0.100, 'plain', lin(0.62, 0.13, 0.05), 16, 12, 1.2, gloss=0.8)
@worn('hair_hedge')
def _f(p):		# he learned it on this
	d = p.dice; G_ = [lin(0.24, 0.46, 0.13), lin(0.32, 0.56, 0.17), lin(0.18, 0.38, 0.11), lin(0.42, 0.64, 0.22)]
	for c, r, n in (((0, 0.128, 0), 0.268, 900), ((0, 0.475, 0), 0.120, 360)):
		c = np.array(c); p.ball(tuple(c), r * 0.93, 'moss', (0.45, 0.55, 0.35), 26, 18, 0.92, k=2.0)
		for i in range(n):
			u = 1 - 2 * (i + 0.5) / n; f = i * 2.39996; v = np.array([math.sqrt(1 - u * u) * math.cos(f), u * 0.92, math.sqrt(1 - u * u) * math.sin(f)]); q = c + v * r * d.uniform(0.93, 1.05)
			if r > 0.2 and (q[1] < 0.085 + 0.04 * d.uniform(-1, 1) or np.linalg.norm(q) < 0.255): continue
			a = np.cross(v, d.normal(size=3)); a /= np.linalg.norm(a); w = v * d.uniform(0.35, 0.9) + a; w /= np.linalg.norm(w); side = np.cross(w, v); side /= np.linalg.norm(side); l = d.uniform(0.026, 0.040); nn = np.cross(side, w); p.add(kit.sheet(np.array([[q + w * l * s + side * x * l * 0.34 * math.sin(min(s * 2.9 + 0.22, 3.1)) + nn * (0.10 * l * abs(x) - 0.16 * l * s * s) for x in (-1, 0, 1)] for s in (0, 0.35, 0.7, 1.0)]), P['plain'], shade(d, G_[int(d.integers(4))], 0.15), 0.45, None, 1.0, True))
	p.tube([(0, 0.33, 0), (0.004, 0.42, 0)], 0.022, 'bark', (0.8, 0.7, 0.6), 9, k=3.0); [p.ball((0.268 * S(a) * C(b), 0.128 + 0.252 * S(b), 0.268 * C(a) * C(b)), 0.0135, 'plain', lin(0.90, 0.16, 0.14), 10, 8, gloss=0.12) for a, b in ((20, 40), (75, 22), (-40, 28), (-95, 45), (150, 30), (200, 55), (250, 20), (310, 62))]


# ---- for the lawn at home ----------------------------------------------------------------------------------------------------------------------------
def ribbed(p, path, radius, ribs, tint, deep=0.10, n=97, gloss=0.10):
	"""A soft column along a line, with ribs. Its ends are closed by radius 0."""
	q = np.array(path, float); d = np.gradient(q, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); x = np.array([1.0, 0, 0]) if abs(d[0][0]) < 0.8 else np.array([0, 0, 1.0]); T = np.linspace(0, 2 * np.pi, n); g = []
	for i in range(len(q)): x = x - d[i] * (x @ d[i]); x /= np.linalg.norm(x); y = np.cross(d[i], x); r = radius[i] * (1 - deep * (0.5 + 0.5 * np.cos(ribs * T)) ** 3); g.append(q[i] + x * (np.cos(T) * r)[:, None] + y * (np.sin(T) * r)[:, None])
	p.add(kit.sheet(np.array(g), P['plain'], tint, gloss, None, 1.0)); return np.array(g)
@piece(100, 100, 'loose_cactus', rays=10, share=(0.40, 0.14))
def _f(p):		# for whoever knows all six. It is a sweet. It says ouch all the same
	d = p.dice; c = (0.20, 0.62, 0.07); p.lathe([(0, 0), (0.155, 0), (0.165, 0.008), (0.196, 0.170), (0.214, 0.174), (0.220, 0.186), (0.220, 0.232), (0.212, 0.240), (0.198, 0.240), (0.192, 0.205)], (0, 0, 0), 'terracotta', (1.05, 0.92, 0.85), 44, k=1.5); p.lathe([(0.196, 0.206), (0.15, 0.222), (0, 0.232)], (0, 0, 0), 'sprinkles', (1.05, 1.0, 1.0), 36, k=2.2, gloss=0.25); drips(p, 0.219, 0.232, 13, lin(0.98, 0.62, 0.74), 0.04, 0.12, 0.013)
	grids = []; t = np.linspace(0, 1, 26); r = 0.150 * np.sqrt(np.clip(1 - np.clip((t - 0.80) / 0.20, 0, 1) ** 2, 0, 1)) * (0.93 + 0.10 * np.sin(t * 3.0)); r[-1] = 0.0015; grids.append(ribbed(p, np.stack([0 * t, 0.20 + 0.72 * t, 0 * t], 1), r, 12, c))
	for s, lo, up, k in ((-1, 0.47, 0.27, 1.0), (1, 0.56, 0.22, 0.92)):
		a = np.linspace(0, 1, 10); b = np.linspace(0, np.pi / 2, 9)[1:]; e = np.linspace(0, 1, 15)[1:]; q = [(s * (0.08 + 0.10 * v), lo, 0) for v in a] + [(s * (0.18 + 0.075 * math.sin(v)), lo + 0.075 * (1 - math.cos(v)), 0) for v in b] + [(s * 0.255, lo + 0.075 + up * v, 0) for v in e]; w = np.concatenate([np.full(18, 1.0), np.sqrt(np.clip(1 - np.clip((e - 0.72) / 0.28, 0, 1) ** 2, 0, 1))]) * 0.074 * k; w[-1] = 0.001; grids.append(ribbed(p, q, w, 9, c, 0.10, 64))
	for g in grids:
		m, n = g.shape[:2]
		for _ in range(int(m * n * 0.075)): i, j = int(d.integers(1, m - 1)), int(d.integers(0, n)); q = g[i, j]; k = d.uniform(0.0045, 0.0085); q[1] > 0.235 and p.box((k, k, k), tuple(q), 'plain', (0.92, 1.0, 0.92), d.uniform(0, 90), d.uniform(0, 90), d.uniform(0, 90), soft=k * 0.12, gloss=0.12)
	for i in range(5): a = i * 72; p.ball((0.052 * S(a), 0.935, 0.052 * C(a)), 0.034, 'plain', lin(1.0, 0.42, 0.62), 14, 9, 0.55, gloss=0.12)
	p.ball((0, 0.948, 0), 0.026, 'plain', lin(1.0, 0.84, 0.22), 14, 10, gloss=0.12); z = 0.146
	for s in (-1, 1): p.ball((s * 0.055, 0.700, z), 0.034, 'plain', (0.97, 0.97, 0.96), 18, 13, gloss=0.08); p.ball((s * 0.052, 0.698, z + 0.024), 0.0165, 'plain', (0.015, 0.015, 0.02), 13, 10, gloss=0.06); p.ball((s * 0.052 + 0.006, 0.706, z + 0.037), 0.0045, 'plain', (1, 1, 1), 8, 6, gloss=0.1); p.ball((s * 0.098, 0.640, z - 0.028), 0.022, 'plain', lin(1.0, 0.55, 0.62), 12, 8, 0.7, gloss=0.2)
	p.tube([(0.042 * math.sin(v), 0.652 - 0.030 * math.cos(v), z + 0.012) for v in np.linspace(-1.25, 1.25, 11)], 0.0062, 'plain', (0.10, 0.03, 0.03), 8, gloss=0.2); p.ball((0.006, 0.612, z + 0.014), 0.0165, 'plain', lin(0.95, 0.36, 0.45), 12, 9, 1.25, gloss=0.1); p.drum((0, 0.48, 0), 0.20, 0.96)


# ---- out of the hat ----------------------------------------------------------------------------------------------------------------------------------
@friend('topper')
def _f(p):		# there is another one in it. There always is
	hat(p, (0, 0.012, 0), 'top', BLACK_, lin(0.80, 0.09, 0.12), 1.0, 0, 0); ring(p, (0, 0.019, 0), 0.221, 0.0036, 'gold', GOLD, 7, 44, 'y')
SILKS = [lin(0.92, 0.12, 0.16), lin(1.0, 0.62, 0.08), lin(0.98, 0.86, 0.20), lin(0.16, 0.68, 0.34), lin(0.12, 0.45, 0.92), lin(0.56, 0.26, 0.82)]
def silk(p, i):		# one of very many handkerchiefs, knotted to the next one. It runs along +y from 0 to 0.26
	d = p.dice; c = np.array(SILKS[i]); n = 19; T = np.linspace(0, 2 * np.pi, 34); t = np.linspace(0, 1, n); g = []
	for v in t: r = 0.0135 + 0.066 * math.sin(math.pi * v) ** 1.25; f = 1 - 0.46 * math.sin(math.pi * v) * (0.5 + 0.5 * np.cos(5 * T + 3.2 * v + i)) ** 2 - 0.16 * math.sin(math.pi * v) * np.cos(9 * T - 4 * v); w = 0.012 * math.sin(2 * math.pi * v + i); g.append(np.stack([np.cos(T) * r * f + w, 0 * T + 0.26 * v, np.sin(T) * r * f * 0.62], 1))
	p.add(kit.sheet(np.array(g)[:, ::-1], P['silk'] if 'silk' in P else P['canvas'], c, 0.42, None, 5.0)); q = 0.26
	for k, a in ((0.0, 26), (0.016, -30)): M = p.M; p.M = M @ mat((0, q - 0.006 + k, 0), d.uniform(0, 360), a); ring(p, (0, 0, 0), 0.0150, 0.0115, 'canvas', c * 0.86, 8, 18, 'y'); p.M = M
	for s in (-1, 1): M = p.M; p.M = M @ mat((s * 0.018, q + 0.004, 0.006), s * 70, 0, s * -58); e = np.linspace(0, 1, 7); u = np.linspace(-1, 1, 7); p.add(kit.sheet(np.array([[(x * (0.010 + 0.030 * v), 0.062 * v, 0.010 * math.sin(3 * x + 2 * v)) for x in u] for v in e]), P['canvas'], c, 0.42, None, 5.0, True, 0.0016)); p.M = M
for _i in range(6): friend('silk_%d' % _i)(lambda p, i=_i: silk(p, i))
@friend('wand')
def _f(p):		# it does nothing. Please do not tell it
	p.lathe([(0, -0.10), (0.0075, -0.098), (0.0085, -0.094), (0.0085, -0.045)], (0, 0, 0), 'plain', (0.95, 0.94, 0.90), 16, gloss=0.25); p.lathe([(0.0088, -0.046), (0.0088, 0.150)], (0, 0, 0), 'plain', (0.02, 0.018, 0.022), 16, gloss=0.18); p.lathe([(0.0085, 0.149), (0.0078, 0.200), (0.0065, 0.206), (0, 0.208)], (0, 0, 0), 'plain', (0.95, 0.94, 0.90), 16, gloss=0.25); [ring(p, (0, y, 0), 0.0088, 0.0016, 'gold', GOLD, 6, 18, 'y') for y in (-0.045, 0.149)]


# ---- in the workshop ---------------------------------------------------------------------------------------------------------------------------------
@friend('hammer')
def _f(p):		# its handle is below, at 0; it hits to +z
	p.tube([(0, 0, 0), (0, 0.10, 0.004), (0, 0.24, -0.002), (0, 0.42, 0)], [0.019, 0.021, 0.0155, 0.0150], 'slats', (1.05, 0.95, 0.85), 14, k=2.5); p.ball((0, 0.002, 0), 0.019, 'slats', (0.9, 0.8, 0.7), 12, 8, 0.6); [ring(p, (0, y, 0), 0.0205, 0.0022, 'plain', lin(0.90, 0.16, 0.12), 6, 18, 'y') for y in (0.055, 0.075, 0.095)]
	p.box((0.050, 0.056, 0.060), (0, 0.425, 0.0), 'iron', (0.62, 0.64, 0.68), soft=0.006, k=2.0); p.lathe([(0.024, 0), (0.026, 0.010), (0.026, 0.044), (0.034, 0.052), (0.036, 0.058), (0.036, 0.078), (0.033, 0.083), (0, 0.084)], (0, 0.425, 0.026), 'iron', (0.70, 0.72, 0.76), 22, pitch=90, k=2.0, gloss=0.6)
	p.loft([(0.020, 0.024, 0.0), (0.018, 0.020, 0.030), (0.020, 0.006, 0.085), (0.021, 0.0025, 0.098)], (0, 0.425, -0.028), 'iron', (0.66, 0.68, 0.72)) if hasattr(p, 'loft') else p.box((0.040, 0.020, 0.085), (0, 0.425, -0.066), 'iron', (0.66, 0.68, 0.72), pitch=-6, soft=0.006, k=2.0)
@friend('wrench')
def _f(p):		# the same size as its hammer, for whatever turns
	c = (0.74, 0.76, 0.80); p.box((0.030, 0.34, 0.011), (0, 0.17, 0), 'chrome', c, soft=0.0045, gloss=0.8); p.box((0.014, 0.26, 0.0135), (0, 0.17, 0), 'chrome', np.array(c) * 0.72, soft=0.002, gloss=0.9)
	ring(p, (0, -0.012, 0), 0.026, 0.0105, 'chrome', c, 10, 26, 'z'); t = np.radians(np.linspace(38, 322, 25)); p.tube([(0.036 * math.sin(a), 0.372 + 0.036 * math.cos(a), 0) for a in t], 0.0125, 'chrome', c, 10, gloss=0.8)
	for s in (-1, 1): p.box((0.016, 0.034, 0.016), (s * 0.026, 0.410, 0), 'chrome', c, roll=-s * 6, soft=0.004, gloss=0.8)


if __name__ == '__main__': make()
