"""The ground of New Nibbling from its survey (survey.py): streets, kerbs, pavements, the quay and its wall, cut into cells; what is solid of it; and the maps that the shader and the game read.
Blender -b --factory-startup -P tools/city_dress/lay_ground.py -> .godot/city_build/ground.{json,bin}, then pack_ground.gd makes assets/city_dress/ground.res of it."""
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..")); sys.path.insert(0, HERE)
from mathutils.geometry import delaunay_2d_cdt
from plan_city import BOX, STEP, CX, CZ, DOUGHNUT, near, inside
from geo2 import *

STREET, WALK, BED = 3.31, 3.39, -14.6
CELL = 80.0
Z = np.load(os.path.join(ROOT, ".godot", "city_build", "survey.npz")); K, B, coast, park = Z["K"], Z["B"], Z["coast"], Z["park"]; O = json.load(open(os.path.join(ROOT, "data", "city_dress", "plan.json"))); shore = np.array(O["shore"]) - (CX, CZ)


# ---- one net of triangles over everything, with every edge that matters as an edge of its own --------------------------------------------------------
V, E = [], []
def add(P, closed=True):
	n = len(V); V.extend(P.tolist()); m = len(P); E.extend((n + i, n + (i + 1) % m) for i in range(m if closed else m - 1))
def trail(F, level, tol, keep):
	"""A line of a field, but only where `keep` says so."""
	for c in contours(F, level):
		c = simple(c, tol); m = keep(c)
		if m.all(): add(c); continue
		i = 0; n = len(c); start = int(np.argmin(m)); c = np.roll(c, -start, 0); m = np.roll(m, -start)
		while i < n:
			if m[i]:
				j = i
				while j + 1 < n and m[j + 1]: j += 1
				if j > i: add(c[i:j + 1], False)
				i = j + 1
			else: i += 1


on_land = lambda c: sample(coast, c) > -0.6
add(shore); trail(K, 0.0, 0.010, on_land); trail(K, 0.028, 0.012, on_land); trail(K, 0.30, 0.02, on_land); trail(np.minimum(park, 40.0), 0.45, 0.03, lambda c: np.ones(len(c), bool))
bx = np.arange(BOX[0], BOX[1] + 1, 20.0); by = np.arange(BOX[2], BOX[3] + 1, 20.0); GX, GY = np.meshgrid(bx, by); g = np.stack([GX.ravel(), GY.ravel()], 1); g = g[(sample(coast, g) > 3) & (np.abs(sample(K, g)) > 1.5)]; n0 = len(V); V.extend(g.tolist())
v, e, f, *_ = delaunay_2d_cdt([tuple(q) for q in V], E, [], 0, 1e-5); v = np.array([tuple(q) for q in v]); f = np.array([t for t in f if len(t) == 3]); print("points %d, edges %d, triangles %d" % (len(v), len(e), len(f)))
mid = v[f].mean(1); k_, c_, p_ = sample(K, mid), sample(coast, mid), sample(park, mid); a_ = (v[f[:, 1]] - v[f[:, 0]]); b_ = (v[f[:, 2]] - v[f[:, 0]]); size = a_[:, 0] * b_[:, 1] - a_[:, 1] * b_[:, 0]; flip = size < 0; f[flip] = f[flip][:, ::-1]		# seen from above (y to the south) Godot's front goes with the clock
good = (c_ > 0) & (np.abs(size) > 1e-7); street = f[good & (k_ < 0)]; walk = f[good & (k_ >= 0) & (p_ < 0.45)]
print("street %d, pavement %d triangles" % (len(street), len(walk)))
near_k = sample(K, v); h_walk = np.where(near_k < 0.014, WALK - 0.018, WALK)			# the edge of the kerb is a little worn


# ---- upright: the face of the kerb, and the wall down into the sea ---------------------------------------------------------------------------------
faces = []			# (a, b, y0, y1, part): seen from the side where a is on the left
for c in contours(K):
	c = simple(c, 0.010)
	for a, b in zip(c, np.roll(c, -1, 0)):
		if sample(coast, (a + b) / 2)[0] > -0.02: faces.append((a, b, STREET - 0.04, WALK - 0.018, 1))		# the pavement lies on the left of the way, so whoever stands on the street has a on the right
walls = [(a, b) for a, b in zip(shore, np.roll(shore, -1, 0))]


out = {"cells": {}}; blob = bytearray()
def put(a, kind): global blob; a = np.ascontiguousarray(a, {"f": "<f4", "i": "<i4", "h": "<i2", "e": "<f2", "b": "u1"}[kind]); at = len(blob); blob += a.tobytes(); blob += b"\0" * (-len(blob) % 4); return [at, a.nbytes]


def cells(tri, height, name, normal=None):
	m = v[tri].mean(1); key = np.floor((m - (BOX[0], BOX[2])) / CELL).astype(int)
	for q in np.unique(key, axis=0):
		t = tri[(key == q).all(1)]; u, inv = np.unique(t, return_inverse=True); P = np.stack([v[u][:, 0] + CX, height[u] if isinstance(height, np.ndarray) else np.full(len(u), height), v[u][:, 1] + CZ], 1); N = np.tile([0.0, 1.0, 0.0], (len(u), 1))
		edge = (near_k[u] < 0.014) & (name == "walk")
		out["cells"].setdefault("%s_%d_%d" % (name, *q), []).append([P, N, inv.reshape(-1, 3)]); del edge
cells(street, STREET, "street"); cells(walk, h_walk, "walk")


def upright(list_, name, part):
	"""Drawn from the side that n points to: from the street, and from the sea."""
	by = {}
	for a, b, y0, y1, _ in list_: m = (a + b) / 2; by.setdefault((int((m[0] - BOX[0]) // CELL), int((m[1] - BOX[2]) // CELL)), []).append((a, b, y0, y1))
	for q, L in by.items():
		P, N, I = [], [], []
		for a, b, y0, y1 in L:
			d = b - a; n = np.array([-d[1], d[0]]) / max(np.hypot(*d), 1e-9); k = len(P); P += [(b[0] + CX, y0, b[1] + CZ), (a[0] + CX, y0, a[1] + CZ), (a[0] + CX, y1, a[1] + CZ), (b[0] + CX, y1, b[1] + CZ)]; N += [(n[0], 0.0, n[1])] * 4; I += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
		out["cells"].setdefault("%s_%d_%d" % (name, *q), []).append([np.array(P), np.array(N), np.array(I)])
upright(faces, "walk", 1); upright([(a, b, BED, WALK, 2) for a, b in walls], "wall", 2)
solid = []
for key, L in out["cells"].items():
	n = 0; P, N, I = [], [], []
	for p, m, i in L: P.append(p); N.append(m); I.append(i + n); n += len(p)
	P, N, I = np.vstack(P), np.vstack(N), np.vstack(I); out["cells"][key] = {"n": len(P), "v": put(P, "f"), "nrm": put(N, "f"), "i": put(I, "i")}
	if not key.startswith("wall"): up = N[I[:, 0], 1] > 0.5; solid.append(P[np.where(up[:, None], I, I[:, ::-1])].reshape(-1, 3))		# but nobody runs their shins against the front of a kerb: that is solid from behind only
print("cells %d, triangles %d" % (len(out["cells"]), sum(c["i"][1] // 12 for c in out["cells"].values())))
out["solid"] = [put(s, "f") for s in solid]


# ---- what holds even if a triangle should be missed: boxes under all of it, and thick ones behind the wall --------------------------------------------
s = 2.0; nx, ny = int((BOX[1] - BOX[0]) / s), int((BOX[3] - BOX[2]) / s); cx = BOX[0] + (np.arange(nx) + 0.5) * s; cy = BOX[2] + (np.arange(ny) + 0.5) * s; gx, gy = np.meshgrid(cx, cy); free = sample(coast, np.stack([gx.ravel(), gy.ravel()], 1)).reshape(gx.shape) > 1.5; boxes = []
while free.any():			# the largest rectangle first would be best; one that grows from the first free place does as well
	j, i = np.argwhere(free)[0]; w = 1
	while i + w < nx and free[j, i + w] and w < 60: w += 1
	h = 1
	while j + h < ny and free[j + h, i:i + w].all() and h < 60: h += 1
	free[j:j + h, i:i + w] = False; boxes.append([BOX[0] + i * s, BOX[2] + j * s, w * s, h * s])
rough = simple(shore, 0.10); sides = []
for a, b in zip(rough, np.roll(rough, -1, 0)): sides.append([float(q) for q in (*((a + b) / 2), np.hypot(*(b - a)), math.atan2(-(b - a)[1], (b - a)[0]))])
out["boxes"] = boxes; out["sides"] = sides; print("boxes %d, pieces of wall %d" % (len(boxes), len(sides)))


# ---- the maps ----------------------------------------------------------------------------------------------------------------------------------
c = lambda a, m: np.clip(a, -m, m); H, W = K.shape
hub = np.hypot(np.linspace(BOX[0], BOX[1], W)[None, :] - DOUGHNUT[0], np.linspace(BOX[2], BOX[3], H)[:, None] - DOUGHNUT[1])
out["maps"] = {"w": W, "h": H, "step": STEP, "from": [BOX[0] + CX, BOX[2] + CZ]}
bay = np.full((H, W), -1.0); X, Y = np.meshgrid(np.linspace(BOX[0], BOX[1], W), np.linspace(BOX[2], BOX[3], H)); rows = {}
for q in O["spaces"]: rows.setdefault((q[3], 0), []).append(q)
line_of = [np.array(r["line"]) - (CX, CZ) for r in O["roads"]]
for (piece, _), L in rows.items():
	r = O["pieces"][piece]["road"]; half = O["roads"][r]["half"]
	for side in (-1, 1):
		s_ = sorted(project(line_of[r], np.array(q[:2]) - (CX, CZ), O["roads"][r]["closed"])[0] for q in L if (lambda c, t: ((np.array(q[:2]) - (CX, CZ) - c) @ np.array([-t[1], t[0]])) * side > 0)(*at(line_of[r], project(line_of[r], np.array(q[:2]) - (CX, CZ), O["roads"][r]["closed"])[0], O["roads"][r]["closed"])))
		i = 0
		while i < len(s_):
			j = i
			while j + 1 < len(s_) and s_[j + 1] - s_[j] < 6.4: j += 1
			lo, hi = s_[i] - 2.9, s_[j] + 2.9; m = (Z["piece"] == piece) & (Z["over"] * side > half - 3.4) & (K < 1.0); e_ = np.minimum(Z["along"] - lo, hi - Z["along"]); bay = np.where(m & (e_ > -1.5), np.maximum(bay, e_), bay); i = j + 1
sea = coast < -3.0; fine = lambda a, m, k: np.where(sea, -m, np.round(c(a, m) * k) / k)			# rounded, so that they take little room: to 4 mm near by, to 4 cm far off
some = lambda a, m: np.where(np.abs(a) < 6, fine(a, m, 256), fine(a, m, 16))
out["maps"]["near"] = put(np.stack([some(K, 40), some(B, 40), some(coast, 40), fine(bay, 1e3, 256)], 2), "e")
out["maps"]["way"] = put(np.where(sea[:, :, None], 0.0, np.round(np.stack([Z["along"], np.clip(Z["over"], -30, 30)], 2) * 256) / 256), "f")
quarters = ["downtown", "skyglass", "midtown", "garden", "harbour", "university", "arts", "market"]; mids = np.array([np.mean(b["poly"], 0) for b in O["blocks"]]) - (CX, CZ); kinds = np.array([quarters.index(b["quarter"]) for b in O["blocks"]])
block = np.full((H, W), 255, np.uint8); far = np.full((H, W), 1e9)
for i, b in enumerate(O["blocks"]):
	P = np.array(b["poly"]) - (CX, CZ); d = near(P, X, Y, True, 30.0); d = np.where(inside(P, X, Y), -d, d); m = d < far; far = np.where(m, d, far); block[m & (d < 28)] = i
place = np.zeros((H, W), np.uint8)
for i, n in enumerate(["fountain", "pickle", "herring", "palette", "corner"]): place[Z["place_" + n] > 0] = i + 1
place[(hub < DOUGHNUT[3] + 0.5)] = 6; kind = np.where(block < 255, kinds[np.minimum(block, len(kinds) - 1)], 8).astype(np.uint8)
kinds_ = np.stack([Z["piece"], Z["which"], block, kind + place * 16], 2); kinds_[sea] = (255, 255, 255, 8); out["maps"]["kind"] = put(kinds_, "b")
q = slice(None, None, 2); fields = np.stack([c(K, 300), c(B, 300), c(coast, 300)], 0)[:, q, q] * 100.0; f_ = np.round(fields).astype("<i2"); open(os.path.join(ROOT, "data", "city_dress", "fields.i16"), "wb").write(np.array([f_.shape[2], f_.shape[1]], "<i4").tobytes() + f_.tobytes())
out["pieces"] = [[p["a"], p["b"], O["roads"][p["road"]]["half"]] + sorted(z["s"] for z in O["zebras"] if z["piece"] == i) for i, p in enumerate(O["pieces"])]; out["roads"] = [[r["name"], r["kind"], r["half"]] for r in O["roads"]]
D = os.path.join(ROOT, ".godot", "city_build"); open(os.path.join(D, "ground.bin"), "wb").write(blob); json.dump(out, open(os.path.join(D, "ground.json"), "w")); print("ground: %.1f MB" % (len(blob) / 1e6))
