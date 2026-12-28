"""New Nibbling from above, with everything that stands in it: PY tools/city_dress/view.py out.png [x0 x1 y0 y1] [dots to the metre]"""
import struct, zlib
from stage import *
from stage import _green


def png(path, a): h, w, c = a.shape; raw = np.hstack([np.zeros((h, 1), np.uint8), a.reshape(h, w * c)]).tobytes(); f = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d)); open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + f(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + f(b"IDAT", zlib.compress(raw, 1)) + f(b"IEND", b""))


if __name__ == "__main__":
	a = [float(v) for v in sys.argv[2:]]; x0, x1, y0, y1 = a[:4] if len(a) >= 4 else (-300, 280, -262, 236); m = a[4] if len(a) > 4 else 3; W, H = int((x1 - x0) * m), int((y1 - y0) * m); X, Y = np.meshgrid(x0 + (np.arange(W) + 0.5) / m, y0 + (np.arange(H) + 0.5) / m); q = np.stack([X.ravel(), Y.ravel()], 1); im = np.zeros((H, W, 3)); k = sample(K, q).reshape(H, W); b = sample(B, q).reshape(H, W); c = sample(COAST, q).reshape(H, W); p = sample(PARK, q).reshape(H, W)
	im[:] = (0.80, 0.77, 0.70); im[k < 0] = (0.52, 0.52, 0.54); im[b > 0] = (0.68, 0.62, 0.52); im[p > 0] = (0.60, 0.76, 0.48); im[c < 0] = (0.45, 0.66, 0.80); g = sample(_green['deep'], q).reshape(H, W) > 0; e = sample(_green['edge'], q).reshape(H, W); f = sample(_green['bed'], q).reshape(H, W) > 0.5; im[g] = (0.52, 0.72, 0.42); im[g & (e < 0)] = (0.86, 0.78, 0.60); im[f] = (0.95, 0.62, 0.75); i, j = ((X - BOX[0]) * Q).astype(int).clip(0, TW - 1), ((Y - BOX[2]) * Q).astype(int).clip(0, TH - 1); im[HOUSE[j, i] > 0] = (0.74, 0.42, 0.34); im[HOUSE[j, i] >= 60000] = (0.50, 0.34, 0.46); walk = (taken[j, i] & WALKED) > 0; im[walk] = im[walk] * 0.8 + np.array((1, 1, 1)) * 0.2
	step = 50 if m < 6 else 10
	for v in np.arange(math.ceil(x0 / step) * step, x1, step): u = int((v - x0) * m); im[:, u] = im[:, u] * 0.6 if v % 100 else im[:, u] * 0.3
	for v in np.arange(math.ceil(y0 / step) * step, y1, step): u = int((v - y0) * m); im[u, :] = im[u, :] * 0.6 if v % 100 else im[u, :] * 0.3
	T = json.load(open(os.path.join(ROOT, "data/city_dress/things.json")))["sets"]; tone = lambda s: (0.13, 0.42, 0.16) if s.startswith("trees/") else (1.0, 0.9, 0.2) if "streetlight_01b" in s else (0.1, 0.1, 0.1) if s.startswith(("bags", "bulky", "skip", "wheel", "litter")) else (0.85, 0.1, 0.1) if s.startswith(("stall", "cart", "cafe", "show", "aboard")) else (0.1, 0.25, 0.8)
	for s, v in T.items():
		if s.startswith(("plate", "blade", "arm_", "nature", "farm", "town/flowers", "town/streetlight_fl", "back_", "roof", "litter", "leaves", "note", "basket", "neon", "wall", "mural", "bills", "billboard")): continue
		for i in range(0, len(v), 5):
			o = local((v[i], v[i + 2])); w, d = (1.2, 1.2) if s.startswith("trees/") else (0.5, 0.5) if "/" in s else (0, 0); r = v[i + 3]
			if not w: o, w, d = box_at(s, o, r, v[i + 4])
			if not (x0 < o[0] < x1 and y0 < o[1] < y1): continue
			z = math.hypot(w, d) / 2 + 0.3; u0, u1, w0, w1 = max(int((o[0] - z - x0) * m), 0), min(int((o[0] + z - x0) * m) + 1, W), max(int((o[1] - z - y0) * m), 0), min(int((o[1] + z - y0) * m) + 1, H); A, O = along(r), out(r); dx, dy = X[w0:w1, u0:u1] - o[0], Y[w0:w1, u0:u1] - o[1]; on = (np.abs(dx * A[0] + dy * A[1]) <= max(w / 2, 0.5 / m)) & (np.abs(dx * O[0] + dy * O[1]) <= max(d / 2, 0.5 / m)); im[w0:w1, u0:u1][on] = tone(s)
	def word(t, u, w, n=2):
		for ch in t:
			if ch == "-": im[w + 2 * n:w + 3 * n, u:u + 3 * n] = 0
			elif ch.isdigit():
				rows = {"0": "75557", "1": "26227", "2": "71747", "3": "71717", "4": "55711", "5": "74717", "6": "74757", "7": "71111", "8": "75757", "9": "75717"}[ch]
				for r_, v_ in enumerate(rows):
					for c_ in range(3):
						if int(v_) >> (2 - c_) & 1: im[w + r_ * n:w + (r_ + 1) * n, u + c_ * n:u + (c_ + 1) * n] = 0
			u += 4 * n
	for v in np.arange(math.ceil(x0 / step) * step, x1, step): word(str(int(v)), int((v - x0) * m) + 3, 3)
	for v in np.arange(math.ceil(y0 / step) * step, y1, step): word(str(int(v)), 3, int((v - y0) * m) + 3)
	png(sys.argv[1], (np.clip(im, 0, 1) * 255).astype(np.uint8))
