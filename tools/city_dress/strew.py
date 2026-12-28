"""How much lies about where: a map of New Nibbling, a metre a point, on the same sheet as the light of its lamps (light.py). Red: leaves, most of them under trees and where the wind drops them. Green: rubbish, round bins, bags, stalls and in
the yards. Blue: gum, crumbs and confetti, where people sit, wait and celebrate. shaders/city_drops.gdshaderinc strews the things of drops.py by it.
PY tools/city_dress/strew.py -> assets/city_dress/strewn.png"""
import json, math, os, struct, sys, zlib
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..")); sys.path.insert(0, HERE)
from plan_city import BOX, CX, CZ
from geo2 import sample
W, H = int(BOX[1] - BOX[0]) + 1, int(BOX[3] - BOX[2]) + 1; X, Y = np.meshgrid(np.arange(W) + BOX[0], np.arange(H) + BOX[2]); P = np.stack([X.ravel(), Y.ravel()], 1); Z = np.load(os.path.join(ROOT, ".godot", "city_build", "survey.npz")); at = lambda f: sample(Z[f], P).reshape(H, W); kerb, back, park = at("K"), at("B"), at("park")
sets = json.load(open(os.path.join(ROOT, "data", "city_dress", "things.json")))["sets"]; dice = np.random.default_rng(5); L, R, S = np.zeros((H, W)), np.zeros((H, W)), np.zeros((H, W))
def spot(M, x, y, r, k):
	i, j, n = int(round(x - BOX[0])), int(round(y - BOX[2])), int(r) + 2; a, b, c, d = max(i - n, 0), min(i + n + 1, W), max(j - n, 0), min(j + n + 1, H)
	if a < b and c < d: q = np.hypot(X[c:d, a:b] - x, Y[c:d, a:b] - y) / r; M[c:d, a:b] = 1 - (1 - M[c:d, a:b]) * (1 - k * np.clip(1.15 - q, 0, 1) ** 1.3)
TREES = {"oak_a": (7.5, 0.80), "oak_b": (5.5, 0.75), "oak_c": (4.8, 0.70), "ash_a": (7.5, 0.70), "ash_b": (5.5, 0.65), "aspen_a": (5.0, 0.70), "aspen_b": (4.2, 0.62), "bush_a": (2.0, 0.25), "bush_b": (1.6, 0.2), "bush_c": (2.2, 0.25)}
DIRT = [("skip", 5.0, 0.8), ("bulky", 5.0, 0.8), ("bags_", 3.2, 0.75), ("pizza_tower", 3.5, 0.75), ("cartons", 3.0, 0.6), ("lean_cartons", 2.8, 0.5), ("lean_bags", 3.0, 0.7), ("lean_diner", 3.0, 0.5), ("wheelie", 3.0, 0.5), ("recycle", 3.5, 0.5), ("cans_row", 3.0, 0.5), ("town/paris_trashcan", 2.6, 0.45), ("litter_", 2.6, 0.42), ("stall_", 4.5, 0.5), ("cart_", 4.0, 0.5), ("den_", 4.0, 0.35), ("tale_", 4.0, 0.35), ("bench_", 2.2, 0.16), ("kit/bench", 2.2, 0.16), ("bus_stop", 3.5, 0.4), ("phone", 2.0, 0.35), ("picnic", 3.0, 0.3), ("billboard", 2.0, 0.2), ("bills_", 2.0, 0.35), ("crates_", 2.0, 0.22), ("pallets", 2.4, 0.3), ("yard_", 3.0, 0.3), ("busker", 3.0, 0.3), ("coffee_van", 4.0, 0.4), ("kiosk", 3.5, 0.35), ("screen_open", 9.0, 0.5), ("skate_", 4.0, 0.3), ("sand_", 3.0, 0.12)]
FINE = [("bench", 2.6, 0.55), ("kit/bench", 2.6, 0.55), ("cafe_", 3.0, 0.40), ("bus_stop", 4.0, 0.7), ("phone", 2.2, 0.5), ("busker", 4.5, 0.95), ("stall_", 4.0, 0.5), ("cart_", 4.0, 0.6), ("neon_", 3.0, 0.3), ("gull_", 2.0, 0.4), ("pigeon", 3.5, 0.6), ("town/paris_trashcan", 2.0, 0.5), ("show_flowers", 3.0, 0.9), ("rose_arch", 4.0, 0.9), ("basket_hang", 1.6, 0.75), ("bandstand", 9.0, 0.95), ("doughnut_big", 9.0, 0.9), ("fork_big", 5.0, 0.6), ("kiosk", 3.5, 0.6), ("garland_gay", 6.0, 0.85), ("bunting_", 6.0, 0.9), ("play_", 5.0, 0.6), ("tale_", 3.0, 0.5)]
for k, v in sets.items():
	for M, rows in ((R, DIRT), (S, FINE)):
		for name, r, a in rows:
			if k.startswith(name):
				for i in range(0, len(v), 5): spot(M, v[i] - CX, v[i + 2] - CZ, r, a * dice.uniform(0.6, 1.15))
				break
	if k.startswith("trees/") and k[6:] in TREES:
		r, a = TREES[k[6:]]
		for i in range(0, len(v), 5): spot(L, v[i] - CX + 0.8, v[i + 2] - CZ + 0.5, r * v[i + 4], a * dice.uniform(0.7, 1.1))
def soft(M, r):
	n = 3 * r; q = np.exp(-0.5 * (np.arange(-n, n + 1) / r) ** 2); q /= q.sum()
	for ax in (0, 1): E = np.pad(M, [(n, n) if a == ax else (0, 0) for a in (0, 1)], mode="edge"); M = sum(w * np.take(E, range(i, i + M.shape[ax]), ax) for i, w in enumerate(q))
	return M
yard = np.clip(back / 0.8, 0, 1) * (park < 0); pave = (kerb > 0) & (back < 0) & (park < 0); road = kerb < 0
L = np.clip(L * np.where(road, 0.62, 1.0) + soft(L, 9) * 0.55 + 0.012, 0, 1); R = np.where(road, R * 0.45, R) + 0.035 + 0.24 * yard + soft(R, 6) * 0.35; R = np.where(park > 0, R * 0.55 - 0.03, R); S = np.where(road, S * 0.4, S) + 0.10 + 0.22 * pave + soft(S, 5) * 0.4; S = np.where(park > 0, S * 0.7, S)
Q = np.zeros((H, W, 3), np.uint8)
for i, M in enumerate((L, R, S)): Q[:, :, i] = np.round(np.clip(M, 0, 1) ** 0.5 * 255)
raw = np.hstack([np.zeros((H, 1), np.uint8), Q.reshape(H, W * 3)]).tobytes(); f = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
open(os.path.join(ROOT, "assets", "city_dress", "strewn.png"), "wb").write(b"\x89PNG\r\n\x1a\n" + f(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0)) + f(b"IDAT", zlib.compress(raw, 9)) + f(b"IEND", b"")); land = pave | (yard > 0.5) | (park > 0)
print("strewn on the land: leaves %.2f, rubbish %.2f, small things %.2f" % tuple(np.clip(M, 0, 1)[land].mean() for M in (L, R, S)))
