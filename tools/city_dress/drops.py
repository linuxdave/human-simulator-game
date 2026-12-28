"""The book of what lies about on the ground of New Nibbling, three layers of 5 x 5 m: fallen leaves (scans, ambientCG, CC0), rubbish (pieces_drop.py, shoot_drops.gd) and what is small: chewing gum, grit, droppings, confetti.
Every thing has a number between 0 and 1. shaders/city_drops.gdshaderinc shows it wherever more is strewn than its number says, so nothing is ever cut in half, and a street can have as much of it as it deserves.
Blender -b --factory-startup -P tools/city_dress/drops.py -- <folder with the scans> -> assets/city_dress/drops_color.webp (+ alpha), drops_feel.webp (normal x, y, number)"""
import json, math, os, sys
import numpy as np, bpy
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..")); MADE = os.path.join(ROOT, ".godot", "city_build"); OUT = os.path.join(ROOT, "assets", "city_dress"); FROM = sys.argv[sys.argv.index("--") + 1]
N, SIDE = 2048, 5.0; PX = N / SIDE; dice = np.random.default_rng(24)
def read(path):
	im = bpy.data.images.load(path, check_existing=False); im.colorspace_settings.name = "Non-Color"; a = np.empty(im.size[0] * im.size[1] * im.channels, np.float32); im.pixels.foreach_get(a); a = a.reshape(im.size[1], im.size[0], im.channels)[::-1]; bpy.data.images.remove(im); return a
def blur(a, r, wrap=True):
	for ax in (0, 1):
		k = np.exp(-0.5 * (np.arange(-3 * r, 3 * r + 1) / max(r, 1e-6)) ** 2); k /= k.sum(); a = sum(w * np.roll(a, i, ax) for i, w in zip(range(-3 * r, 3 * r + 1), k))
	return a


class Sheet:
	"""Colour, alpha, how high, whose number."""
	def __init__(s): s.c = np.zeros((N, N, 3), np.float32); s.a = np.zeros((N, N), np.float32); s.h = np.zeros((N, N), np.float32); s.i = np.full((N, N), -1.0, np.float32)
	def stamp(s, x, y, col, al, high, number, dark=0.42, off=(3, 4)):
		"""Lays a small picture down with its middle at x, y (points), a soft shadow first."""
		h, w = al.shape; pad = 7; A = np.pad(al, pad); sh = A.copy()
		for ax in (0, 1): sh = sum(np.roll(sh, k, ax) * q for k, q in zip((-3, -2, -1, 0, 1, 2, 3), (0.05, 0.12, 0.2, 0.26, 0.2, 0.12, 0.05)))
		for q, c_, h_, dx, dy in ((sh * dark, None, None, *off), (A, np.pad(col, ((pad, pad), (pad, pad), (0, 0))), np.pad(high, pad), 0, 0)):
			r = (np.arange(h + 2 * pad) + int(y) - h // 2 - pad + dy) % N; k = (np.arange(w + 2 * pad) + int(x) - w // 2 - pad + dx) % N; I = np.ix_(r, k); a0 = s.a[I]; a1 = q + a0 * (1 - q); m = np.maximum(a1, 1e-5)[..., None]
			s.c[I] = ((c_ if c_ is not None else 0.02) * q[..., None] + s.c[I] * (a0 * (1 - q))[..., None]) / m; s.a[I] = a1; s.i[I] = np.where(q > 0.04, number, s.i[I])
			if h_ is not None: s.h[I] = s.h[I] * (1 - q) + (h_ + 0.4 * s.h[I]) * q


def cut(name, cells):
	"""Leaves of a scan, each in a frame of its own: colour, opacity."""
	c = read(os.path.join(FROM, name, name + "_1K-JPG_Color.jpg"))[..., :3]; a = read(os.path.join(FROM, name, name + "_1K-JPG_Opacity.jpg"))[..., 0]; H, W = a.shape; out = []
	for x0, y0, x1, y1 in cells:
		q = a[int(y0 * H):int(y1 * H), int(x0 * W):int(x1 * W)]; k = c[int(y0 * H):int(y1 * H), int(x0 * W):int(x1 * W)]; r = np.where((q > 0.5).sum(1) > 3)[0]; s = np.where((q > 0.5).sum(0) > 3)[0]; out.append((k[r[0]:r[-1] + 1, s[0]:s[-1] + 1], q[r[0]:r[-1] + 1, s[0]:s[-1] + 1]))
	return out
grid = lambda nx, ny, w=1.0: [(i / nx * w, j / ny, (i + 1) / nx * w, (j + 1) / ny) for j in range(ny) for i in range(nx)]
LEAVES = [(q, 0.085) for q in cut("LeafSet010", grid(2, 2))] + [(q, 0.090) for q in cut("LeafSet016", grid(3, 2))] + [(q, 0.070) for q in cut("LeafSet023", grid(2, 3))] + [(q, 0.065) for q in cut("LeafSet001", grid(3, 2))] + [(q, 0.075) for q in cut("LeafSet005", [(0.44, 0.0, 0.70, 0.86), (0.74, 0.0, 1.0, 0.9)])]
TONES = np.array([(0.82, 0.60, 0.13), (0.78, 0.46, 0.10), (0.72, 0.32, 0.08), (0.56, 0.20, 0.09), (0.45, 0.29, 0.14), (0.38, 0.25, 0.14), (0.52, 0.48, 0.17), (0.40, 0.46, 0.18)]); SHARE = np.array([0.20, 0.17, 0.13, 0.10, 0.16, 0.12, 0.07, 0.05])
def leaves():
	s = Sheet(); n = 11000; ids = np.sort(dice.random(n))[::-1]
	for number in ids:
		(c, a), size = LEAVES[int(dice.integers(len(LEAVES)))]; h, w = a.shape; k = size * dice.uniform(0.72, 1.18) * PX / max(h, w); f = dice.uniform(0, 2 * math.pi); m = int(math.hypot(h, w) * k) + 3; y, x = np.mgrid[0:m, 0:m] - m / 2.0; curl = dice.uniform(0.62, 1.0)		# some have rolled up and look narrow
		u = (x * math.cos(f) + y * math.sin(f)) / k / curl + w / 2; v = (-x * math.sin(f) + y * math.cos(f)) / k + h / 2; ui, vi = np.clip(u.astype(int), 0, w - 1), np.clip(v.astype(int), 0, h - 1); inside = (u > 0) & (u < w - 1) & (v > 0) & (v < h - 1)
		step = max(int(1 / k), 1); C, A = np.zeros((m, m, 3)), np.zeros((m, m))
		for i in range(2):
			for j in range(2): uu, vv = np.clip(ui + i * step // 2, 0, w - 1), np.clip(vi + j * step // 2, 0, h - 1); C += c[vv, uu] / 4; A += a[vv, uu] / 4
		A = np.where(inside, np.clip((A - 0.3) / 0.4, 0, 1), 0); L = C.mean(2); L = L / max(L[A > 0.5].mean() if (A > 0.5).any() else 1, 0.05); tone = TONES[dice.choice(8, p=SHARE)] * dice.uniform(0.82, 1.12); two = TONES[dice.choice(8, p=SHARE)]; t = np.clip(0.5 + (x * math.cos(f * 3) + y * math.sin(f * 3)) / m * 1.6, 0, 1)[..., None] * 0.5; col = np.clip((tone * (1 - t) + two * t) * (0.35 + 0.65 * L[..., None]) * (0.86 + 0.28 * np.clip(0.5 + x / m, 0, 1))[..., None], 0, 1)
		s.stamp(dice.uniform(0, N), dice.uniform(0, N), col, A, 0.35 + 0.5 * np.abs(-x * math.sin(f + 1.57) + y * math.cos(f + 1.57)) / m + 0.12 * L, number)
	return s


def rubbish():
	s = Sheet(); q = read(os.path.join(MADE, "drops.png")); L = json.load(open(os.path.join(MADE, "drops.json"))); a = q[..., 3]; c = np.where(a[..., None] > 0.02, q[..., :3] / np.maximum(a, 0.02)[..., None], 0); lum = c.mean(2); T = L["things"]; ids = (np.argsort(np.argsort(dice.random(len(T)))) + 0.5) / len(T)
	for (x, z, r, what), number in zip(T, ids):
		i, j, m = int((x / SIDE + 0.5) * N), int((z / SIDE + 0.5) * N), int((r + 0.035) * PX); r_, k_ = (np.arange(-m, m + 1) + j) % N, (np.arange(-m, m + 1) + i) % N; I = np.ix_(r_, k_); flat = what in ("news", "paper", "bill", "ticket", "card", "carton"); own = np.clip((r + 0.022) * PX - np.hypot(*np.mgrid[-m:m + 1, -m:m + 1]), 0, 1) * a[I]; s.stamp(i, j, c[I], own, np.full(a[I].shape, 0.35 if flat else 0.8) + 0.25 * lum[I], number, 0.40 if flat else 0.55, (2, 3) if flat else (5, 6))
	return s


def small():
	s = Sheet(); L = []
	L += [("gum", v) for v in dice.uniform(0.0, 0.75, 210)] + [("grit", v) for v in dice.uniform(0.0, 1.0, 1500)] + [("drop", v) for v in dice.uniform(0.25, 1.0, 46)] + [("bit", v) for v in dice.uniform(0.60, 1.0, 1500)] + [("petal", v) for v in dice.uniform(0.45, 1.0, 240)] + [("twig", v) for v in dice.uniform(0.10, 1.0, 120)]
	for what, number in sorted(L, key=lambda q: -q[1]):
		r = {"gum": dice.uniform(0.010, 0.019), "grit": 0.0018 + 0.006 * dice.random() ** 3, "drop": dice.uniform(0.012, 0.026), "bit": dice.uniform(0.003, 0.0065), "petal": dice.uniform(0.008, 0.013), "twig": dice.uniform(0.03, 0.07)}[what] * PX; m = int(r * 2.4) + 3; y, x = np.mgrid[0:2 * m + 1, 0:2 * m + 1] - m; f = dice.uniform(0, 6.283); u, v = x * math.cos(f) + y * math.sin(f), -x * math.sin(f) + y * math.cos(f); t = np.arctan2(v, u); d = np.hypot(u, v); p = dice.uniform(0, 6.283, 4)
		if what == "gum": e = r * (1 + 0.10 * np.sin(3 * t + p[0]) + 0.07 * np.sin(5 * t + p[1])); col = [(0.17, 0.165, 0.16), (0.24, 0.23, 0.22), (0.46, 0.43, 0.40), (0.42, 0.28, 0.29)][int(dice.choice(4, p=[0.45, 0.35, 0.14, 0.06]))]; k = 0.80; dark = 0.0
		elif what == "grit": e = r * (1 + 0.2 * np.sin(2 * t + p[0])); g = dice.uniform(0.18, 0.62); col = (g, g * 0.95, g * 0.86); k = 1.0; dark = 0.35
		elif what == "drop": e = r * (0.72 + 0.20 * np.sin(4 * t + p[0]) + 0.18 * np.sin(7 * t + p[1]) + 0.1 * np.sin(11 * t + p[2])); col = (0.80, 0.80, 0.76); k = 0.86; dark = 0.0
		elif what == "bit": e = r * (1.0 if number > 0.8 else 0.9 + 0.35 * np.cos(4 * t)); col = [(0.86, 0.22, 0.20), (0.96, 0.76, 0.18), (0.20, 0.56, 0.74), (0.34, 0.66, 0.34), (0.90, 0.46, 0.62), (0.95, 0.94, 0.90), (0.55, 0.32, 0.66)][int(dice.integers(7))]; k = 0.95; dark = 0.2
		elif what == "petal": e = r * (0.72 + 0.34 * np.cos(t)); col = [(0.94, 0.70, 0.76), (0.96, 0.90, 0.86), (0.92, 0.52, 0.62), (0.97, 0.84, 0.50)][int(dice.integers(4))]; k = 0.95; dark = 0.25
		else: d = np.where(np.abs(u) < r, np.abs(v + 0.10 * r * np.sin(u / r * 2 + p[0])), 99); e = np.full(d.shape, 1.3); col = (0.27, 0.19, 0.12); k = 1.0; dark = 0.35
		A = np.clip(e - d + 0.5, 0, 1) * k; C = np.ones((*A.shape, 3)) * np.array(col) * (1.0 - 0.18 * np.clip(d / np.maximum(e, 1), 0, 1) + 0.10 * np.clip(-(x + y) / m, -1, 1))[..., None]
		if what == "drop": C = np.where((d < r * 0.38)[..., None], np.array([0.24, 0.24, 0.20]), C)
		s.stamp(dice.uniform(m + 9, N - m - 9), dice.uniform(m + 9, N - m - 9), np.clip(C, 0, 1), A, np.full(A.shape, 0.12 if what in ("gum", "drop") else 0.3), number, dark, (1, 2))
	return s


def finish(s):
	"""Where nothing lies the colour and the number of what is next to it, so that no seam shows from afar."""
	w = (s.a > 0.02) * 1.0; c = s.c * w[..., None]; i = np.where(w > 0, s.i, -1.0)
	for k in (1, 2, 4, 8, 16, 32, 64):
		for ax in (0, 1):
			for g in (k, -k): j = np.roll(i, g, ax); i = np.where(i < 0, j, i); c = np.where((w < 0.5)[..., None], np.roll(c, g, ax), c); w = np.maximum(w, (np.roll(w, g, ax) > 0.5) * 1.0)
	h = blur(s.h * np.clip(s.a, 0, 1), 1); nx, ny = (np.roll(h, 1, 1) - np.roll(h, -1, 1)) * 1.5, (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * 1.5; half = lambda q: (q[::2, ::2] + q[1::2, ::2] + q[::2, 1::2] + q[1::2, 1::2]) / 4
	return np.concatenate([np.clip(c, 0, 1), s.a[..., None]], 2), np.stack([half(np.clip(nx, -1, 1)) * 0.5 + 0.5, half(np.clip(ny, -1, 1)) * 0.5 + 0.5, np.clip(np.where(i[::2, ::2] < 0, 0.5, i[::2, ::2]), 0, 1), np.ones((N // 2, N // 2))], 2)
def save(q, path):
	im = bpy.data.images.new("q", q.shape[1], q.shape[0], alpha=True); im.colorspace_settings.name = "Non-Color"; im.alpha_mode = "CHANNEL_PACKED"; im.pixels.foreach_set(q[::-1].astype(np.float32).ravel()); im.file_format = "PNG"; im.filepath_raw = path; im.save(); bpy.data.images.remove(im)
made = [finish(f()) for f in (leaves, rubbish, small)]; save(np.concatenate([q[0] for q in made], 1), os.path.join(MADE, "drops_color.png")); save(np.concatenate([q[1] for q in made], 1), os.path.join(MADE, "drops_feel.png"))
print("DROPS | three layers; covered at most: " + ", ".join("%.0f %%" % (100 * (q[0][..., 3] > 0.5).mean()) for q in made))
