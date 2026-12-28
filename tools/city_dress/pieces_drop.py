"""Five metres by five of what people let fall, to be photographed from above (shoot_drops.gd): the ground of New Nibbling strews it about (shaders/city_drops.gdshaderinc). It repeats, and nothing lies across an edge, so that
every repetition can leave out other things. Where each thing lies goes into .godot/city_build/drops.json, so that drops.py can give it a number of its own.
Blender -b --factory-startup -P tools/city_dress/pieces_drop.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_street import crumbs, C, S
ALL.clear()
SIDE = 5.0
GAY_ = [(0.78, 0.06, 0.05), (0.05, 0.30, 0.55), (0.90, 0.52, 0.04), (0.08, 0.42, 0.18), (0.70, 0.12, 0.34), (0.92, 0.90, 0.84), (0.30, 0.10, 0.44)]
def tin_flat(p, x, z, yaw, c): p.lathe([(0.001, 0), (0.030, 0), (0.033, 0.006), (0.033, 0.112), (0.028, 0.120), (0.001, 0.120)], (x, 0.016, z), 'plain', c, 12, yaw=yaw, pitch=90, gloss=0.25)
def tin_stamped(p, x, z, yaw, c): p.lathe([(0.043, 0.0), (0.040, 0.004), (0.034, 0.012), (0.001, 0.012)], (x, 0, z), 'plain', c, 14, yaw=yaw, gloss=0.3); p.lathe([(0.030, 0.013), (0.026, 0.016), (0.001, 0.016)], (x, 0.001, z), 'iron', (1.6, 1.6, 1.6), 14, yaw=yaw, gloss=0.25)
def cap(p, x, z, yaw, c): p.lathe([(0.015, 0.001), (0.012, 0.007), (0.001, 0.007)], (x, 0, z), 'plain', c, 13, yaw=yaw, gloss=0.3)
def paper(p, x, z, yaw, w, h, tint, page='plain', lift=0.012):
	"""A sheet that has been rained on and trodden on: not quite flat."""
	n = 5; d = p.dice; X, Z = np.meshgrid(np.linspace(-w / 2, w / 2, n), np.linspace(-h / 2, h / 2, n)); Y = 0.004 + lift * d.random((n, n)) * (0.3 + 0.7 * (np.maximum(np.abs(X) / w, np.abs(Z) / h) * 2) ** 2); g = kit.sheet(np.stack([X, Y, Z], 2), P[page], tint, 0.95, None, 1.0, False, 0.0); p.geo(g, (x, 0, z), yaw)
def picture_(p, name, x, z, yaw, w, h): a = math.radians(yaw); u = np.array([math.cos(a), 0, -math.sin(a)]); v = np.array([-math.sin(a), 0, -math.cos(a)]); o = np.array([x, 0.006, z]); p.print_(name, o - u * w / 2 - v * h / 2, u * w, v * h, (0.92, 0.90, 0.86), 0.9)
def straw(p, x, z, yaw, c): u = np.array([math.cos(yaw), 0, math.sin(yaw)]); v = np.array([-u[2], 0, u[0]]); o = np.array([x, 0.004, z]); p.tube([o - u * 0.09, o + u * 0.045, o + u * 0.09 + v * 0.022], 0.0032, 'plain', c, 6, gloss=0.4)
def stick(p, x, z, yaw): p.box((0.105, 0.003, 0.010), (x, 0.002, z), 'planks_paint', (1.5, 1.25, 0.9), yaw=yaw, soft=0.001, k=3.0)
def wrapper(p, x, z, yaw, c):
	"""A sweet has been in it: twisted at both ends."""
	d = p.dice; n = 9; r = [0.030, 0.026, 0.006, 0.013, 0.016, 0.013, 0.006, 0.027, 0.032]; X = np.linspace(-0.06, 0.06, n); q = np.array([[(X[i], 0.006 + 0.006 * d.random() + (0.008 if 2 < i < 6 and abs(j) < 1 else 0), j * r[i] * 0.9) for i in range(n)] for j in (-1, -0.4, 0.4, 1)]); p.geo(kit.sheet(q, P['plain'], c, 0.22, None, 1.0, False, 0.0), (x, 0, z), yaw)
def peel(p, x, z, yaw):
	"""A banana, afterwards."""
	for i in range(4):
		a = math.radians(yaw + 90 * i + 15 * p.dice.uniform(-1, 1)); u = np.array([math.cos(a), 0, math.sin(a)]); v = np.array([-u[2], 0, u[0]]); bend = p.dice.uniform(-0.03, 0.03); rows = []
		for s in (-1.0, -0.4, 0.4, 1.0): rows.append([(np.array([x, 0, z]) + u * t * 0.15 + v * (s * 0.020 * math.sin(max(1 - t, 0.08) * 1.5) + bend * t * t) + np.array([0, 0.026 * math.exp(-t * 5) + 0.006 + 0.004 * (1 - abs(s)), 0])) for t in np.linspace(0.0, 1.0, 7)])
		p.geo(kit.sheet(np.array(rows), P['plain'], (0.86, 0.60, 0.06) if i % 2 else (0.70, 0.46, 0.05), 0.6, None, 1.0, False, 0.0))
	p.ball((x, 0.026, z), 0.012, 'plain', (0.20, 0.12, 0.04), 8, 6)
def plane_(p, x, z, yaw):
	a = math.radians(yaw); u = np.array([math.cos(a), 0, math.sin(a)]); v = np.array([-u[2], 0, u[0]]); o = np.array([x, 0.008, z]); up = np.array([0, 1.0, 0])
	for s in (1, -1): q = [[o + u * 0.13, o + u * 0.13], [o - u * 0.10 + v * s * 0.004 + up * 0.004, o - u * 0.10 + v * s * 0.075 + up * 0.016]]; q = q if s > 0 else [list(reversed(r)) for r in q]; p.geo(kit.sheet(np.array(q), P['plain'], (0.88, 0.87, 0.83) if s > 0 else (0.72, 0.72, 0.70), 0.9, None, 1.0, True, 0.0))
def glove(p, x, z, yaw, c):
	a = math.radians(yaw); f = lambda px, pz: (x + px * math.cos(a) - pz * math.sin(a), 0.014, z + px * math.sin(a) + pz * math.cos(a)); p.ball(f(0, 0), 0.045, 'knit', c, 10, 6, 0.30, k=2.0)
	for i in range(4): p.tube([f(-0.03 + 0.02 * i, 0.02), f(-0.042 + 0.028 * i, 0.09 + 0.012 * math.sin(i * 1.05))], 0.010, 'knit', c, 7)
	p.tube([f(0.035, -0.01), f(0.075, 0.03)], 0.011, 'knit', c, 7); p.tube([f(0, -0.03), f(0, -0.085)], 0.032, 'knit', tuple(q * 0.7 for q in c), 9)
WHAT = [("cup", 0.09, 9), ("ball", 0.06, 16), ("pizza", 0.30, 2), ("news", 0.22, 7), ("tin", 0.07, 7), ("tin_s", 0.05, 8), ("bun", 0.06, 3), ("fork", 0.09, 7), ("paper", 0.13, 13), ("bill", 0.17, 7), ("ticket", 0.06, 13), ("straw", 0.10, 10), ("stick", 0.06, 9), ("wrap", 0.07, 19), ("peel", 0.16, 3), ("plane", 0.14, 3), ("glove", 0.14, 1), ("sock", 0.15, 1), ("card", 0.07, 9), ("carton", 0.13, 6), ("cookie", 0.05, 3), ("bone", 0.12, 1), ("key", 0.05, 2), ("cassette", 0.07, 1), ("duck", 0.15, 1), ("pawn", 0.05, 1), ("apple", 0.05, 3), ("cap", 0.02, 40)]
POSTER_ = ["cheese_week", "vote_goat", "snails", "pickles", "socks", "tuba", "naps", "pigeon_yoga", "pancakes", "jelly", "worm_race"]
@piece(95, 0, 'room_drop')
def _drop(p):
	d = p.dice; done = []
	for what, r, n in sorted(WHAT, key=lambda q: -q[1]):
		for i in range(n):
			for _ in range(400):
				x, z = d.uniform(-SIDE / 2 + r + 0.03, SIDE / 2 - r - 0.03, 2); near_ = [(x - a) ** 2 + (z - b) ** 2 < (r + q + 0.02) ** 2 for a, b, q, _ in done]
				if not any(near_): break
			else: continue
			done.append((float(x), float(z), r, what)); yaw = float(d.uniform(0, 360)); c = GAY_[int(d.integers(len(GAY_)))]
			if what == "news": paper(p, x, z, yaw, 0.26, 0.34, (1, 1, 1), 'newspaper', 0.016)
			elif what in ("cup", "ball", "pizza", "tin", "bun", "fork"): crumbs(p, 1, 0.0, 0.0, x, z, (("cup", "ball", "pizza", "news", "tin", "bun", "fork").index(what),))
			elif what == "tin_s": (tin_stamped if i % 2 else tin_flat)(p, x, z, yaw, c)
			elif what == "paper": w = d.uniform(0.09, 0.20); paper(p, x, z, yaw, w, w * d.uniform(0.7, 1.4), [(0.84, 0.83, 0.78), (0.80, 0.70, 0.50), (0.70, 0.78, 0.80), (0.86, 0.76, 0.30)][i % 4], 'newspaper' if i % 3 == 0 else 'plain')
			elif what == "bill": picture_(p, POSTER_[i % len(POSTER_)], x, z, yaw, 0.20, 0.286)
			elif what == "ticket": paper(p, x, z, yaw, 0.075, 0.034, [(0.80, 0.30, 0.22), (0.86, 0.80, 0.62), (0.34, 0.56, 0.66)][i % 3], lift=0.004)
			elif what == "straw": straw(p, x, z, math.radians(yaw), c)
			elif what == "stick": stick(p, x, z, yaw)
			elif what == "wrap": wrapper(p, x, z, yaw, c)
			elif what == "peel": peel(p, x, z, yaw)
			elif what == "plane": plane_(p, x, z, yaw)
			elif what == "glove": glove(p, x, z, yaw, (0.60, 0.05, 0.05))
			elif what == "sock": p.M = mat((x, 0.02, z), yaw, -90, 0) @ p.M; p.tube([(0, 0.10, 0), (0, 0.0, 0), (0.05, -0.05, 0)], 0.028, 'knit', (0.10, 0.36, 0.34), 9, k=2.0); p.tube([(0, 0.10, 0), (0, 0.125, 0)], 0.030, 'knit', (0.85, 0.80, 0.66), 9, k=2.0); p.M = np.eye(4)
			elif what == "card": w = 0.063; paper(p, x, z, yaw, w, 0.089, (0.90, 0.89, 0.86) if i % 2 else (0.52, 0.06, 0.07), lift=0.003)
			elif what == "carton": w = d.uniform(0.12, 0.24); paper(p, x, z, yaw, w, w * d.uniform(0.5, 0.9), (0.95, 0.90, 0.85), 'cardboard', 0.02)
			elif what == "cookie": p.thing('cookie_a', (x, 0, z), yaw)
			elif what == "bone": p.tube([(x - 0.06, 0.012, z), (x + 0.06, 0.012, z)], 0.008, 'plain', (0.82, 0.78, 0.66), 8); [p.ball((x + a, 0.014, z + b), 0.014, 'plain', (0.82, 0.78, 0.66), 8, 6) for a in (-0.066, 0.066) for b in (-0.011, 0.011)]
			elif what == "key": p.tube([(x + 0.012 * math.cos(q), 0.003, z + 0.012 * math.sin(q)) for q in np.linspace(0, 6.283, 11)], 0.0022, 'brass', (1, 1, 1), 5, gloss=0.3); p.box((0.036, 0.003, 0.004), (x + 0.030, 0.003, z), 'brass', (1, 1, 1), soft=0.0); p.box((0.004, 0.003, 0.010), (x + 0.044, 0.003, z + 0.005), 'brass', (1, 1, 1), soft=0.0)
			elif what == "cassette": p.thing('cassette', (x, 0, z), yaw)
			elif what == "duck": p.thing('duck', (x, 0, z), yaw, 0, 0, 0.7)
			elif what == "pawn": p.lathe([(0.001, 0), (0.016, 0), (0.014, 0.008), (0.007, 0.016), (0.006, 0.032), (0.010, 0.036), (0.001, 0.056)], (x, 0.012, z), 'plain', (0.86, 0.80, 0.66), 10, yaw=yaw, pitch=90, gloss=0.4)
			elif what == "apple": p.thing('apple_b', (x, 0, z), yaw, 0, 0, 0.8)
			elif what == "cap": cap(p, x, z, yaw, c if i % 3 else (0.55, 0.52, 0.46))
	json.dump({"side": SIDE, "things": done}, open(os.path.join(MADE, 'drops.json'), 'w')); print("DROPS %d things" % len(done))
if __name__ == "__main__": make()
