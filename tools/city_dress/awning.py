"""The cloth of the awnings: woven, sewn from strips, washed out by rain that ran down it. 1 m x 1 m, goes on without a seam. Colour and relief, computed: awning.py <folder>
(then cwebp -q 90 awning.png -o assets/town/textures/awning_canvas_diff.webp and the relief as awning_canvas_ddna.jpg; what it averages to goes into city_skin.gd)"""
import sys, zlib, struct
import numpy as np
S = 1024; rng = np.random.default_rng(77); y, x = np.mgrid[0:S, 0:S] / S


def noise(fx, fy, octaves=4, seed=0):
	"""Smooth noise that repeats after 1, with fx by fy waves in the coarsest layer."""
	out = np.zeros((S, S)); amp = 1.0; tot = 0.0; r = np.random.default_rng(seed)
	for o in range(octaves):
		a, b = max(int(fx * 2 ** o), 1), max(int(fy * 2 ** o), 1); g = r.random((b, a)); u, v = x * a, y * b; i, j = np.floor(u).astype(int), np.floor(v).astype(int); f, h = u - i, v - j; f, h = f * f * (3 - 2 * f), h * h * (3 - 2 * h)
		q = lambda di, dj: g[(j + dj) % b, (i + di) % a]
		out += amp * ((q(0, 0) * (1 - f) + q(1, 0) * f) * (1 - h) + (q(0, 1) * (1 - f) + q(1, 1) * f) * h); tot += amp; amp *= 0.5
	return out / tot


n = 170		# threads to the metre, enough for a coarse canvas
warp, weft = 0.5 + 0.5 * np.cos(2 * np.pi * x * n), 0.5 + 0.5 * np.cos(2 * np.pi * y * n); over = (np.floor(x * n) + np.floor(y * n)) % 2; weave = np.where(over > 0.5, warp, weft)
runs = noise(26, 1, 3, 1); spots = noise(5, 5, 4, 2); folds = noise(3, 2, 3, 3)
seam = np.exp(-((np.abs(x - 0.5)) / 0.0035) ** 2); hem = np.exp(-((np.abs(x - 0.5) - 0.012) / 0.0016) ** 2) * (np.mod(y * 90, 1) < 0.62)
c = 0.60 * (0.90 + 0.10 * weave) * (0.90 + 0.16 * (runs - 0.5) * 2 * 0.55 + 0.10) * (0.95 + 0.10 * spots) * (1 - 0.10 * seam) * (1 - 0.12 * hem)
grey = np.clip(np.stack([c * 1.0, c * 0.992, c * 0.975], 2), 0, 1); h = weave * 0.0006 + folds * 0.030 + seam * 0.0016 + hem * 0.0006
gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * S / 2, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * S / 2; k = 1.0 / np.sqrt(1 + (gx * 1.6) ** 2 + (gy * 1.6) ** 2); nor = np.stack([0.5 - gx * 1.6 * k * 0.5, 0.5 + gy * 1.6 * k * 0.5, 0.5 + k * 0.5], 2)


def png(p, a):
	a = (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8); raw = b''.join(b'\0' + a[i].tobytes() for i in range(S)); c_ = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
	open(p, 'wb').write(b'\x89PNG\r\n\x1a\n' + c_(b'IHDR', struct.pack('>IIBBBBB', S, S, 8, 2, 0, 0, 0)) + c_(b'IDAT', zlib.compress(raw, 6)) + c_(b'IEND', b''))


png(sys.argv[1] + '/awning.png', grey); png(sys.argv[1] + '/awning_n.png', nor); lin = np.where(grey <= 0.04045, grey / 12.92, ((grey + 0.055) / 1.055) ** 2.4); print('average (linear)', np.round(lin.mean((0, 1)), 4), 'relief', np.round(np.abs(gx).mean(), 3))
