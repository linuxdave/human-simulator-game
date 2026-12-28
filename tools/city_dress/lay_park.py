"""The ground of the great park as a net of triangles, from park.py: it begins exactly where the pavement round it ends, and has the water's edge as an edge of its own.
Blender -b --factory-startup -P tools/city_dress/lay_park.py -> .godot/city_build/park.{json,bin}, then pack_ground.gd"""
import json, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..")); sys.path.insert(0, HERE); WORK = os.path.join(ROOT, ".godot", "city_build")
from mathutils.geometry import delaunay_2d_cdt
from geo2 import *
from plan_city import CX, CZ
Z = np.load(os.path.join(WORK, "park.npz")); X0, Y0, G = Z["frame"]; high, pond, shore = Z["high"], Z["pond"], Z["shore"]; park = np.load(os.path.join(WORK, "survey.npz"))["park"]; WALK, WATER, CELL = 3.39, -0.55, 32.0
f = lambda F, q: sample(F, q, X0, Y0, G)
V, E = [], []
def add(P): n = len(V); V.extend(P.tolist()); m = len(P); E.extend((n + i, n + (i + 1) % m) for i in range(m))
rim = max((c for c in contours(np.minimum(park, 40.0), 0.45)), key=len); rim = simple(rim, 0.03); add(rim); add(simple(shore, 0.08))
grid = np.stack([q.ravel() for q in np.meshgrid(np.arange(X0, X0 + (high.shape[1] - 1) * G, 1.0), np.arange(Y0, Y0 + (high.shape[0] - 1) * G, 1.0))], 1); grid[:, 0] += 0.5 * (np.round(grid[:, 1]) % 2); grid = grid[(sample(park, grid) > 1.0) & (np.abs(f(pond, grid)) > 0.45)]; V.extend(grid.tolist())
v, _, t, *_ = delaunay_2d_cdt([tuple(q) for q in V], E, [], 0, 1e-5); v = np.array([tuple(q) for q in v]); t = np.array([q for q in t if len(q) == 3]); m = v[t].mean(1); a, b = v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]; size = a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]; t[size < 0] = t[size < 0][:, ::-1]; good = (np.abs(size) > 1e-7) & (sample(park, m) > 0.45 - 1e-3); wet = good & (f(pond, m) < 0); t_all, t_wet = t[good], t[wet]
h = f(high, v); gy, gx = np.gradient(high, G); n = np.stack([-f(gx, v), np.ones(len(v)), -f(gy, v)], 1); n /= np.linalg.norm(n, axis=1, keepdims=True); P = np.stack([v[:, 0] + CX, WALK + h, v[:, 1] + CZ], 1)
blob = bytearray(); out = {"cells": {}}
def put(a, k): a = np.ascontiguousarray(a, {"f": "<f4", "i": "<i4", "e": "<f2", "b": "u1"}[k]); o = len(blob); blob.extend(a.tobytes()); blob.extend(b"\0" * (-len(blob) % 4)); return [o, a.nbytes]
key = np.floor((v[t_all].mean(1) - (X0, Y0)) / CELL).astype(int)
for q in np.unique(key, axis=0): s = t_all[(key == q).all(1)]; u, back = np.unique(s, return_inverse=True); out["cells"]["park_%d_%d" % tuple(q)] = {"n": len(u), "v": put(P[u], "f"), "nrm": put(n[u], "f"), "i": put(back.reshape(-1, 3), "i"), "solid": put(P[s].reshape(-1, 3), "f")}
u, back = np.unique(t_wet, return_inverse=True); W = P[u].copy(); W[:, 1] = WALK + WATER; out["water"] = {"v": put(W, "f"), "i": put(back.reshape(-1, 3), "i")}
H, B = high.shape; e8 = lambda a: np.clip(np.round(a * 255), 0, 255).astype(np.uint8); out["maps"] = {"w": B, "h": H, "from": [X0 + CX, Y0 + CZ], "step": G, "high": put((WALK + high).astype(np.float32), "f"), "soft": put(np.stack([e8(np.clip(Z["edge"], -2.5, 2.5) / 5 + 0.5), e8(Z["wood"]), e8(Z["wild"]), e8(np.maximum(Z["sand"], 0))], 2), "b"), "kind": put(np.stack([Z["kind"], e8(Z["bed"]), e8(np.clip(pond, -8, 8) / 16 + 0.5), e8(np.clip(Z["inside"], 0, 25.5) / 25.5)], 2), "b")}
open(os.path.join(WORK, "park.bin"), "wb").write(blob); json.dump(out, open(os.path.join(WORK, "park.json"), "w")); print("park: %d triangles in %d cells, water %d, %.1f MB" % (len(t_all), len(out["cells"]), len(t_wet), len(blob) / 1e6))
