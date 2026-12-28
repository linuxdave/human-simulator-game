"""A piece of the plan, drawn large: python look.py out.png x y width [things.json]. x, y in metres from the middle of the island."""
import json, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..")); sys.path.insert(0, HERE)
from plan_city import png, CX, CZ
import math


def main(out, x, y, wide, more=None):
	O = json.load(open(os.path.join(ROOT, "data", "city_dress", "plan.json"))); N = 1400; k = N / wide; H = int(N * 0.72); x0, y0 = x - wide / 2, y - wide * 0.36; P = np.zeros((H, N, 3)) + np.array([44, 60, 74.0])
	gx, gy = np.meshgrid(x0 + (np.arange(N) + 0.5) / k, y0 + (np.arange(H) + 0.5) / k)
	def clip(Q): return not (Q[:, 0].max() < x0 or Q[:, 0].min() > x0 + wide or Q[:, 1].max() < y0 or Q[:, 1].min() > y0 + wide * 0.72)
	def fill(Q, c, a=1.0):
		Q = np.asarray(Q, float)
		if not clip(Q): return
		i0, i1 = max(int((Q[:, 0].min() - x0) * k), 0), min(int((Q[:, 0].max() - x0) * k) + 2, N); j0, j1 = max(int((Q[:, 1].min() - y0) * k), 0), min(int((Q[:, 1].max() - y0) * k) + 2, H); X, Y = gx[j0:j1, i0:i1], gy[j0:j1, i0:i1]; m = np.zeros(X.shape, bool)
		for (ax, ay), (bx, by) in zip(Q, np.roll(Q, -1, 0)):
			if ay != by: c_ = (ay > Y) != (by > Y); m ^= c_ & (X < (bx - ax) * (Y - ay) / (by - ay) + ax)
		P[j0:j1, i0:i1][m] = P[j0:j1, i0:i1][m] * (1 - a) + np.array(c) * a
	def line(Q, c, w=0.12, closed=True):
		Q = np.asarray(Q, float)
		if not clip(Q): return
		if w * k > 5:			# broad ones are drawn as areas
			for a, b in zip(Q, np.roll(Q, -1, 0)) if closed else zip(Q[:-1], Q[1:]): d = b - a; l = max(np.hypot(*d), 1e-9); n = np.array([-d[1], d[0]]) / l * w / 2; e = d / l * w * 0.12; fill([a - e + n, b + e + n, b + e - n, a - e - n], c)
			return
		for a, b in zip(Q, np.roll(Q, -1, 0)) if closed else zip(Q[:-1], Q[1:]):
			if max(a[0], b[0]) < x0 or min(a[0], b[0]) > x0 + wide or max(a[1], b[1]) < y0 or min(a[1], b[1]) > y0 + wide * 0.72: continue
			n = max(int(np.hypot(*(b - a)) * k * 1.5), 1); q = a + (b - a) * np.linspace(0, 1, n)[:, None]; i = ((q[:, 0] - x0) * k).astype(int); j = ((q[:, 1] - y0) * k).astype(int); r = max(int(w * k / 2), 0)
			for di in range(-r, r + 1):
				for dj in range(-r, r + 1): u, v = i + di, j + dj; m = (u >= 0) & (u < N) & (v >= 0) & (v < H); P[v[m], u[m]] = c
	at = lambda q: (q[0] - CX, q[1] - CZ)
	fill([at(q) for q in O["shore"]], (150, 146, 132))
	for n, q in O["places"].items(): fill([at(w) for w in q], (96, 134, 78) if n == "park" else (206, 184, 146))
	for r in O["roads"]:
		if r["kind"] == "car": L = [at(q) for q in r["line"]]; line(L, (86, 92, 98), r["half"] * 2, r["closed"])
		else: line([at(q) for q in r["line"]], (208, 176, 136), r["half"] * 2, False)
	for b in O["blocks"]: fill([at(q) for q in b["poly"]], (120, 112, 100))
	tone = [(178, 96, 74), (196, 130, 84), (160, 110, 120), (120, 120, 150), (200, 160, 90), (150, 90, 60), (140, 140, 110)]
	for p in O["plots"]:
		c, s = math.cos(p["yaw"]), math.sin(p["yaw"]); ox, oy = at(p["at"]); go = lambda q: (ox + q[0] * c + q[1] * s, oy - q[0] * s + q[1] * c)
		for h in p["houses"]:
			fill([go(q) for q in h["poly"]], tone[h["id"] % 7]); line([go(q) for q in h["poly"]], (40, 34, 30), 0.1)
			for f in h["fronts"]: x_, z_, a, w, r = f; e = (x_ - math.cos(a) * r / 2, z_ + math.sin(a) * r / 2), (x_ + math.cos(a) * r / 2, z_ - math.sin(a) * r / 2); line([go(q) for q in e], (255, 240, 120), 0.22, False); n = (x_ + math.sin(a) * 0.8, z_ + math.cos(a) * 0.8); line([go((x_, z_)), go(n)], (255, 240, 120), 0.12, False)
		if "tower" in p: w, d = p["tower"]["wide"] / 2, p["tower"]["deep"] / 2; fill([go(q) for q in ((-w, -d), (w, -d), (w, d), (-w, d))], (210, 210, 225))
		for g in p["gaps"]: q = go(g["at"]); line([(q[0] - 0.4, q[1]), (q[0] + 0.4, q[1])], (255, 60, 60), 0.6, False)
	for z in O["zebras"]: a = z["yaw"]; q = at(z["at"]); e = lambda u, v: (q[0] + math.cos(a) * u + math.sin(a) * v, q[1] - math.sin(a) * u + math.cos(a) * v); fill([e(-1.55, -z["half"]), e(1.55, -z["half"]), e(1.55, z["half"]), e(-1.55, z["half"])], (232, 230, 220), 0.7)
	for q in O["spaces"]: a = q[2]; c = at(q); e = lambda u, v: (c[0] + math.cos(a) * u + math.sin(a) * v, c[1] - math.sin(a) * u + math.cos(a) * v); fill([e(-2.4, -0.95), e(2.4, -0.95), e(2.4, 0.95), e(-2.4, 0.95)], (80, 130, 190))
	for l in O["lanes"]: line([at(q) for q in l["line"]], (250, 210, 60), 0.15)
	for w in O["walks"]: line([at(q) for q in w["line"]], (120, 240, 150), 0.12)
	for a, i, b, j, z in O["links"]: line([at(O["walks"][a]["line"][i]), at(O["walks"][b]["line"][j])], (255, 120, 255), 0.15, False)
	if more:
		for t in json.load(open(more)): q = t[1], t[2]; line([(q[0] - 0.1, q[1]), (q[0] + 0.1, q[1])], (255, 40, 40), 0.3, False)
	png(out, np.clip(P, 0, 255).astype(np.uint8))


if __name__ == "__main__": main(sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4]), sys.argv[5] if len(sys.argv) > 5 else None)
