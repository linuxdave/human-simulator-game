"""The lawns of the shore and the squares as a net of triangles, from greens.py: grass that rises softly, and a rim of stone round each that one hardly notices underfoot.
Blender -b --factory-startup -P tools/city_dress/lay_greens.py -> .godot/city_build/greens.{json,bin}, then pack_ground.gd"""
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..")); sys.path.insert(0, HERE); WORK = os.path.join(ROOT, ".godot", "city_build")
from mathutils.geometry import delaunay_2d_cdt
from geo2 import *
from plan_city import CX, CZ, BOX, STEP
Z = np.load(os.path.join(WORK, "greens.npz")); high, deep, edge = Z["high"], Z["deep"], Z["edge"]; WALK, CELL, RIM = 3.39, 40.0, 0.17; blob = bytearray(); out = {"cells": {}, "rims": {}, "solid": []}
def put(a, k): a = np.ascontiguousarray(a, {"f": "<f4", "i": "<i4", "b": "u1"}[k]); o = len(blob); blob.extend(a.tobytes()); blob.extend(b"\0" * (-len(blob) % 4)); return [o, a.nbytes]
gy, gx = np.gradient(high, STEP); inner = np.where(deep > 0.8, 1.0, 0.0); all_v, all_t, solids, rims, n0 = [], [], [], [], 0
for i in np.unique(Z["rims"][:, 2]):
	c = Z["rims"][Z["rims"][:, 2] == i][:, :2]; c = c if area(c) < 0 else c[::-1]; c = even(c, 0.8, True); t = np.roll(c, -1, 0) - np.roll(c, 1, 0); t /= np.linalg.norm(t, axis=1, keepdims=True); o = np.stack([-t[:, 1], t[:, 0]], 1); o = o if sample(deep, c + o * 0.6).mean() > 0 else -o		# o: into the lawn
	a, b = c + o * (RIM - 0.03), c + o * 0.62; V = [tuple(q) for q in np.vstack([a, b])]; m = len(c); E = [(k, (k + 1) % m) for k in range(m)] + [(m + k, m + (k + 1) % m) for k in range(m)]; lo, hi = c.min(0), c.max(0); g = np.stack([q.ravel() for q in np.meshgrid(np.arange(math.floor(lo[0]), hi[0], 1.0), np.arange(math.floor(lo[1]), hi[1], 1.0))], 1); g[:, 0] += 0.5 * (np.round(g[:, 1]) % 2); g = g[sample(deep, g) > 1.05]; g = g[[bool(holds(c, q)) for q in g]] if len(g) else g; V += [tuple(q) for q in g]
	v, _, f, *_ = delaunay_2d_cdt(V, E, [], 0, 1e-5); v = np.array([tuple(q) for q in v]); f = np.array([q for q in f if len(q) == 3]); mid = v[f].mean(1); p, q = v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]; size = p[:, 0] * q[:, 1] - p[:, 1] * q[:, 0]; f[size < 0] = f[size < 0][:, ::-1]; inside = np.array([bool(holds(a, w)) for w in mid]); f = f[(np.abs(size) > 1e-7) & inside]
	h = sample(high, v); near = sample(deep, v) < 0.75; h = np.where(near, np.minimum(h, 0.10), h); all_v.append(np.stack([v[:, 0] + CX, WALK + h, v[:, 1] + CZ], 1)); all_t.append(f + n0); n0 += len(v)
	way = sample(edge, c) < 0.15; top = np.where(way, 0.012, 0.105); P3 = lambda q, y: np.stack([q[:, 0] + CX, np.full(len(q), WALK) + y, q[:, 1] + CZ], 1)		# where the path comes in, the rim lies flat
	A, B, C_ = P3(c, -0.03), P3(c + o * 0.015, top - 0.012), P3(c + o * 0.035, top); D = P3(c + o * RIM, top); rims.append((A, B, C_, D, o)); O = P3(c - o * 0.30, -0.012); I = P3(a, sample(high, a) if len(a) else 0); N = np.roll(np.arange(m), -1)
	for p, q in ((O, C_), (C_, D)): solids.append(np.stack([p, q, q[N], p, q[N], p[N]], 1).reshape(-1, 3))		# one walks up a little ramp, whatever it looks like
V, T = np.vstack(all_v), np.vstack(all_t); q = V[:, [0, 2]] - (CX, CZ); nrm = np.stack([-sample(gx, q) * sample(inner, q), np.ones(len(q)), -sample(gy, q) * sample(inner, q)], 1); nrm /= np.linalg.norm(nrm, axis=1, keepdims=True); key = np.floor((q[T].mean(1) - (BOX[0], BOX[2])) / CELL).astype(int); total = 0
for k in np.unique(key, axis=0): s = T[(key == k).all(1)]; u, back = np.unique(s, return_inverse=True); out["cells"]["green_%d_%d" % tuple(k)] = {"n": len(u), "v": put(V[u], "f"), "nrm": put(nrm[u], "f"), "i": put(back.reshape(-1, 3), "i"), "solid": put(V[s].reshape(-1, 3), "f")}; total += len(s)
cells = {}
for A, B, C_, D, o in rims:
	N = np.roll(np.arange(len(A)), -1); o3 = np.stack([o[:, 0], 0 * o[:, 0], o[:, 1]], 1); up = np.array([0, 1.0, 0])
	for p, r, n1, n2 in ((A, B, -o3, -o3), (B, C_, -o3 * 0.7 + up * 0.7, -o3 * 0.7 + up * 0.7), (C_, D, up + 0 * o3, up + 0 * o3)):
		mid = (p + r + p[N] + r[N])[:, [0, 2]] / 4 - (CX, CZ); k = np.floor((mid - (BOX[0], BOX[2])) / CELL).astype(int)
		for j in range(len(A)): cells.setdefault(tuple(k[j]), []).append((p[j], r[j], r[N[j]], p[N[j]], n1[j], n1[N[j]]))
for k, L in sorted(cells.items()):
	v = np.array([w for q in L for w in q[:4]]); n = np.array([w for q in L for w in (q[4], q[4], q[5], q[5])]); i = (np.arange(len(L))[:, None] * 4 + np.array([0, 1, 2, 0, 2, 3])).reshape(-1, 3); a, b = v[i[:, 1]] - v[i[:, 0]], v[i[:, 2]] - v[i[:, 0]]; flip = (np.cross(a, b) * n[i[:, 0]]).sum(1) > 0; i[flip] = i[flip][:, ::-1]; out["rims"]["rim_%d_%d" % k] = {"v": put(v, "f"), "nrm": put(n, "f"), "i": put(i, "i")}
S = np.vstack(solids); a, b = S[1::3] - S[::3], S[2::3] - S[::3]; f = np.cross(a, b)[:, 1] > 0; S = S.reshape(-1, 3, 3); S[f] = S[f][:, ::-1]; out["solid"] = [put(S.reshape(-1, 3), "f")]
H, W = high.shape; e8 = lambda a: np.clip(np.round(a * 255), 0, 255).astype(np.uint8); zero = np.zeros((H, W), np.uint8); out["maps"] = {"w": W, "h": H, "from": [BOX[0] + CX, BOX[2] + CZ], "step": STEP, "high": put((WALK + high).astype(np.float32), "f"), "soft": put(np.stack([e8(np.clip(edge, -2.5, 2.5) / 5 + 0.5), zero, e8(Z["wild"]), zero], 2), "b"), "kind": put(np.stack([np.full((H, W), 2, np.uint8), e8(Z["bed"]), zero + 255, e8(np.clip(deep, 0, 25.5) / 25.5)], 2), "b")}
n = max(H, W); ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); grass = ss(0.05, 0.45, edge) * (1 - ss(0.2, 0.5, Z["bed"])) * ss(0.35, 0.75, deep); long_ = np.where(grass > 0, np.clip(Z["wild"] * 1.1 + 0.25 * ss(1.2, 0.1, edge) + 0.3 * ss(0.9, 0.3, deep), 0, 1), 0); sq = lambda a, v: np.pad(a, ((0, n - H), (0, n - W)), constant_values=v)		# where blades of grass stand, and how long they are
out["maps"].update({"n": n, "tall": put(sq((WALK + high).astype(np.float32), WALK), "f"), "cover": put(np.stack([sq(e8(grass), 0), sq(e8(long_), 0)], 2), "b")})
open(os.path.join(WORK, "greens.bin"), "wb").write(blob); json.dump(out, open(os.path.join(WORK, "greens.json"), "w")); print("greens: %d triangles in %d cells, %d cells of rim, %.1f MB" % (total, len(out["cells"]), len(cells), len(blob) / 1e6))
