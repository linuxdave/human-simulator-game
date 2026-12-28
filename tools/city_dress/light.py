"""Where the light of the street lamps falls: a map of the whole city, a metre a point, for all its shaders (shaders/city_lamps.gdshaderinc). Lamps come from the survey and from whatever else has written some down (.godot/city_build/lamps_*.json).
PY tools/city_dress/light.py -> assets/city_dress/lamps.png (red: how much, the root of it; green, blue: on which side the lamps are; alpha: 255)"""
import glob, json, math, os, struct, sys, zlib
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..")); sys.path.insert(0, HERE)
from plan_city import BOX, CX, CZ
FULL, HIGH, WIDE = 4.0, 4.1, 26
O = json.load(open(os.path.join(ROOT, "data", "city_dress", "plan.json"))); lamps = [(q[0] - CX, q[1] - CZ, [1.0, 0.72, 0.95, 0.95][q[3]]) for q in O["lamps"]]
for f in sorted(glob.glob(os.path.join(ROOT, ".godot", "city_build", "lamps_*.json"))): lamps += [(q[0] - CX, q[1] - CZ, q[2]) for q in json.load(open(f))]
W, H = int(BOX[1] - BOX[0]) + 1, int(BOX[3] - BOX[2]) + 1; S = np.zeros((H, W)); D = np.zeros((H, W, 2))
for x, y, k in lamps:
	i, j = int(round(x - BOX[0])), int(round(y - BOX[2])); a, b, c, d = max(i - WIDE, 0), min(i + WIDE + 1, W), max(j - WIDE, 0), min(j + WIDE + 1, H)
	if a >= b or c >= d: continue
	X, Y = np.meshgrid(np.arange(a, b) + BOX[0], np.arange(c, d) + BOX[2]); u, v = x - X, y - Y; r2 = u * u + v * v; q = r2 + HIGH ** 2; s = k * 19.0 / (5.0 + q * (1.0 + q * 0.012)) * np.clip((WIDE - np.sqrt(r2)) / 6, 0, 1); S[c:d, a:b] += s; D[c:d, a:b, 0] += s * u; D[c:d, a:b, 1] += s * v
D /= np.maximum(S, 1e-6)[:, :, None]; S = np.where(S > 0.8, 0.8 + 0.7 * (1 - np.exp(-(S - 0.8) / 0.7)), S)		# where many lamps meet it does not get as bright as day
P = np.zeros((H, W, 3), np.uint8); P[:, :, 0] = np.round(np.sqrt(np.clip(S / FULL, 0, 1)) * 255); P[:, :, 1:] = np.round((np.clip(D / 16.0, -1, 1) * 0.5 + 0.5) * 255)
raw = np.hstack([np.zeros((H, 1), np.uint8), P.reshape(H, W * 3)]).tobytes(); f = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
open(os.path.join(ROOT, "assets", "city_dress", "lamps.png"), "wb").write(b"\x89PNG\r\n\x1a\n" + f(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0)) + f(b"IDAT", zlib.compress(raw, 9)) + f(b"IEND", b"")); print("light of %d lamps, brightest %.2f, on %d %% of the land" % (len(lamps), S.max(), 100 * (S > 0.12).sum() / 198000))
