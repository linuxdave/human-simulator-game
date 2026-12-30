"""What comes out of a bin in New Nibbling when a car has gone through it: a banana skin, an apple core, balls of paper, a cup with its straw, a sock, chips, somebody's ice cream. A little larger than life, or nobody would see them from behind a wheel.
They lie in a long row here, two metres apart; tools/city_dress/loosen.py makes a loose part of each of them (kind "rubbish"). What the landfill already has (fish bones, tins, bottles, pizza boxes) is taken from there: pack_loose.gd."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
K = 1.35			# larger than life
def noise(d, n):
	"""A smooth function over the ball of all directions, out of a few waves."""
	W = d.normal(0, 1, (n, 3)); f = d.uniform(1.5, 5.0, n); s = d.uniform(0, 6.28, n); return lambda v: sum(np.sin((v @ w) * q + t) for w, q, t in zip(W, f, s)) / math.sqrt(n)
def around(rows, cols, at, colour, page, gloss=0.9, k=6.0):
	"""Something round that is nowhere quite round. at(direction, how far up: 0-1, how far round: 0-1) -> places; colour likewise."""
	u, w = np.meshgrid(np.linspace(0, 1, rows), np.linspace(0, 1, cols), indexing='ij'); a = w * 2 * np.pi; e = (u - 0.5) * np.pi; v = np.stack([np.cos(e) * np.cos(a), np.sin(e), np.cos(e) * np.sin(a)], 2); q = at(v, u, w); q[:, -1] = q[:, 0]; q[0] = q[0].mean(0); q[-1] = q[-1].mean(0)
	g = kit.sheet(q, P[page], (1, 1, 1), gloss, np.stack([w * 0.6 * k, (1 - u) * 0.35 * k], 2)); n = g.n.reshape(rows, cols, 3); m = n[:, 0] + n[:, -1]; m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9); n[:, 0] = m; n[:, -1] = m; n[0] = (0, -1, 0); n[-1] = (0, 1, 0)
	if (n.reshape(-1, 3) * (g.p - g.p.mean(0))).sum() < 0: g.n = -g.n; g.t = g.t[:, ::-1]; g.n.reshape(rows, cols, 3)[0] = (0, -1, 0); g.n.reshape(rows, cols, 3)[-1] = (0, 1, 0)
	g.c = np.clip(colour(v, u, w), 0, 1).reshape(-1, 3); return g
mix_ = lambda a, b, t: np.asarray(a, float) * (1 - t[..., None]) + np.asarray(b, float) * t[..., None]
step_ = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
YELLOW, RIPE, INNER = (0.90, 0.60, 0.03), (0.20, 0.09, 0.02), (0.90, 0.80, 0.52)
def peel(p, x, seed):
	"""A banana, afterwards: the stalk still up, its four strips lie round it."""
	d = np.random.default_rng(seed); f = noise(d, 9); M = p.M; p.M = M @ mat((x, 0, 0), d.uniform(0, 360), 0, 0, K); s = np.linspace(-1, 1, 7); t = np.linspace(0, 1, 15)
	for i in range(4):
		a = math.radians(90 * i + d.uniform(-14, 14)); long = d.uniform(0.150, 0.185); sway = d.uniform(-0.035, 0.035); curl = d.uniform(0.004, 0.028); out = np.array([math.cos(a), 0, math.sin(a)]); side = np.array([-out[2], 0, out[0]]); rows = []
		for u in t:
			wide = 0.030 * math.sin(math.pi * min(0.16 + 0.80 * u ** 0.8, 0.985)) ** 0.8 + 0.001; y = 0.082 * (1 - u) ** 2.4 + 0.006 + 0.012 * math.sin(u * 5.0 + i) ** 2 * u + curl * u ** 5; r = 0.010 + long * u ** 0.85
			rows.append([out * r + side * (q * wide + sway * u * u) + np.array([0, y + 0.007 * (1 - q * q) * (1 - 0.5 * u), 0]) for q in s])
		q = np.array(rows); dot = np.clip(f(q.reshape(-1, 3) * 34) - 0.75, 0, 1).reshape(q.shape[:2]) * 1.6; tip = step_(0.90, 1.0, np.repeat(t[:, None], 7, 1)); tone = mix_(mix_(YELLOW, (0.80, 0.62, 0.05), np.repeat(1 - t[:, None], 7, 1) * 0.6), RIPE, np.clip(np.maximum(dot, tip), 0, 0.9))
		g = kit.sheet(q, P['plain'], tone.reshape(-1, 3), 0.55, None, 3.0); up = g.n.reshape(q.shape)[7, 3][1] > 0
		if not up: g.n = -g.n; g.t = g.t[:, ::-1]
		p.geo(g); u = g.copy(); u.p = u.p - g.n * 0.0035; u.n = -u.n; u.t = u.t[:, ::-1]; u.c = np.broadcast_to(np.array(INNER) * 0.92, u.c.shape).copy(); u.gloss[:] = 0.85; p.geo(u)
	p.tube([(0, 0.070, 0), (0.001, 0.094, 0.001), (0.007, 0.116, 0.003), (0.018, 0.136, 0.006)], [0.020, 0.0135, 0.0095, 0.0105], 'plain', (0.62, 0.52, 0.06), 10, gloss=0.6, k=3.0); p.ball((0.0186, 0.1372, 0.0062), 0.0098, 'plain', (0.10, 0.05, 0.02), 9, 5, 0.6, gloss=0.9); p.M = M
def core(p, x, seed):
	"""An apple, afterwards."""
	d = np.random.default_rng(seed); f = noise(d, 8); M = p.M; p.M = M @ mat((x, 0.030 * K, 0), 40, 0, 78, K); n = 9; bite = d.uniform(0, 6.28, n); high = d.uniform(-0.25, 0.25, n)
	def at(v, u, w):
		y = (u - 0.5) * 2; flesh = step_(0.62, 0.38, np.abs(y)); r = 0.0385 * np.sqrt(np.clip(1 - np.abs(y) ** 2.6, 0, 1)) * (1 - 0.20 * step_(0.7, 1.0, np.abs(y))); a = w * 2 * np.pi; m = np.zeros_like(r)
		for b, h_ in zip(bite, high): e = np.abs(np.angle(np.exp(1j * (a - b)))); m = np.maximum(m, np.clip(1 - (e / 0.62) ** 2 - ((y - h_) / 0.55) ** 2, 0, 1) ** 0.5)
		r = r * (1 - flesh * (0.40 + 0.24 * m)) + 0.0006 * f(v * 9); yy = y * 0.040 - np.sign(y) * 0.009 * step_(0.80, 1.0, np.abs(y)) * (1 - np.minimum(r / 0.02, 1)); return np.stack([r * np.cos(a), yy, r * np.sin(a)], 2)
	def tone(v, u, w): y = (u - 0.5) * 2; skin = step_(0.50, 0.60, np.abs(y) + 0.05 * f(v * 5)); red = mix_((0.60, 0.03, 0.03), (0.66, 0.34, 0.05), np.clip(0.5 + 0.7 * f(v * 2.2), 0, 1) * 0.7); return red * skin[..., None] + mix_((0.90, 0.80, 0.52), (0.55, 0.33, 0.12), np.clip(0.35 + 0.5 * f(v * 7), 0, 1) * 0.7) * (1 - skin[..., None])
	p.geo(around(25, 25, at, tone, 'plain', 0.5, 2.0)); p.tube([(0, 0.026, 0), (0.002, 0.044, 0.001), (0.007, 0.058, 0.002)], [0.0018, 0.0016, 0.0022], 'bark', (0.8, 0.6, 0.4), 6, k=6.0); p.geo(kit.sheet(np.array([[(0.004 + 0.034 * a_, 0.046 + 0.012 * math.sin(a_ * 3), b_ * 0.012 * math.sin(math.pi * min(a_ + 0.06, 1))) for b_ in (-1, 0, 1)] for a_ in np.linspace(0, 1, 7)]), P['plain'], (0.10, 0.26, 0.04), 0.6, both=True)); p.M = M
def wad(p, x, seed, r=0.052, page='crumpled', tint=(1, 1, 1), flat=0.86):
	"""A ball of paper: creases, and flat places between them."""
	d = np.random.default_rng(seed); n = 26; N = d.normal(0, 1, (n, 3)); N /= np.linalg.norm(N, axis=1, keepdims=True); D = d.uniform(0.74, 1.0, n); f = noise(d, 14)
	def at(v, u, w): c = np.maximum(v @ N.T, 1e-3); q = np.min(D / c, axis=2); q = np.minimum(q, 1.16) * (1 - 0.075 * np.exp(-np.abs(f(v * 1.7)) * 9.0) - 0.055 * np.exp(-np.abs(f(v[..., [2, 0, 1]] * 2.3)) * 9.0)); return v * (q * r)[..., None] * (1, flat, 1)
	g = around(27, 39, at, lambda v, u, w: mix_(np.array(tint) * 1.0, np.array(tint) * 0.50, np.exp(-np.abs(f(v * 1.7)) * 9.0) * 0.55), page, 0.95, 1.5 if page == 'crumpled' else 3.0); p.geo(g, (x, r * K * 0.8, 0), 0, 0, 0, K)
def cup(p, x, tint=(0.80, 0.06, 0.05)):
	"""It was a lemonade. The straw is still in it."""
	M = p.M; p.M = M @ mat((x, 0.045 * K, 0), 25, 0, 86, K); p.lathe([(0.0, 0.004), (0.027, 0.004), (0.028, 0.0), (0.030, 0.0), (0.0405, 0.112), (0.0405, 0.114)], (0, 0, 0), 'stripes', (1, 1, 1), 22, k=3.0, gloss=0.55); p.lathe([(0.0312, 0.016), (0.0318, 0.016), (0.0346, 0.046), (0.034, 0.046)], (0, 0, 0), 'plain', tint, 22, gloss=0.5)
	p.lathe([(0.0415, 0.108), (0.0438, 0.1085), (0.0438, 0.1145), (0.0415, 0.1165), (0.0400, 0.1165), (0.0385, 0.1130), (0.0, 0.1130)], (0, 0, 0), 'plain', (0.90, 0.90, 0.88), 22, gloss=0.3); p.lathe([(0.0062, 0.113), (0.0062, 0.1155), (0.0030, 0.1155)], (0.012, 0, 0), 'plain', (0.70, 0.70, 0.68), 9, gloss=0.4); p.tube([(0.010, 0.050, 0), (0.0145, 0.160, 0), (0.016, 0.176, 0.001), (0.028, 0.196, 0.004), (0.044, 0.206, 0.007)], 0.0036, 'stripes', (1, 1, 1), 9, k=14.0, gloss=0.4); p.M = M
def sock(p, x, a=(0.05, 0.30, 0.34), b=(0.88, 0.80, 0.62), seed=1):
	"""The other one is still being looked for."""
	d = np.random.default_rng(seed); M = p.M; p.M = M @ mat((x, 0.020 * K, 0), 30, 0, 0, (K, K * 0.52, K)); q = np.array([(-0.118, 0.0, -0.012), (-0.106, 0.0, -0.010), (-0.085, 0, -0.006), (-0.060, 0, -0.002), (-0.035, 0, 0.000), (-0.012, 0, 0.004), (0.008, 0, 0.014), (0.020, 0, 0.034), (0.026, 0, 0.060), (0.031, 0, 0.086), (0.034, 0, 0.108), (0.035, 0, 0.126), (0.035, 0, 0.137)])
	r = np.array([0.0335, 0.0340, 0.0310, 0.0300, 0.0305, 0.0330, 0.0375, 0.0350, 0.0310, 0.0305, 0.0290, 0.0215, 0.0060]) * (1 + 0.05 * d.normal(0, 1, 13)); m = 40; t = np.linspace(0, 1, m); s = np.linspace(0, 1, 13); Q = np.stack([np.interp(t, s, q[:, i]) for i in range(3)], 1); Q = (Q + np.roll(Q, 1, 0) + np.roll(Q, -1, 0)) / 3; Q[0], Q[-1] = q[0], q[-1]; R = np.interp(t, s, r) * (1 + 0.030 * np.sin(t * 46) * (t > 0.10))
	c = np.where(((t * 11).astype(int) % 2 == 0)[:, None], a, b); c = np.where(((t < 0.10) | (t > 0.86) | ((t > 0.42) & (t < 0.56)))[:, None], np.array((0.72, 0.10, 0.07)), c); g = kit.tube(Q, R, 16, P['knit'], np.repeat(c, 17, 0), 1.0, 9.0, False); p.geo(g)
	g = kit.tube(Q[:5] + [(0.001, 0, 0)], R[:5] * 0.90, 16, P['knit'], (0.20, 0.03, 0.03), 1.0, 9.0, False); g.n = -g.n; g.t = g.t[:, ::-1]; p.geo(g); p.M = M
def chips(p, x, seed=4):
	"""A few are still in it."""
	d = np.random.default_rng(seed); M = p.M; p.M = M @ mat((x, 0.026 * K, 0), 20, 82, 0, K); A = np.array([(-0.026, 0, 0.014), (0.026, 0, 0.014), (0.026, 0, -0.014), (-0.026, 0, -0.014)]); B = np.array([(-0.043, 0.098, 0.021), (0.043, 0.098, 0.021), (0.043, 0.118, -0.021), (-0.043, 0.118, -0.021)])
	for i in range(4):
		j = (i + 1) % 4; n = 9; u = np.linspace(0, 1, n); low = A[i] + (A[j] - A[i]) * u[:, None]; top = B[i] + (B[j] - B[i]) * u[:, None]
		if i == 0: top[:, 1] -= 0.020 * np.sin(u * np.pi)
		rows = np.array([low + (top - low) * v for v in np.linspace(0, 1, 5)]); g = kit.sheet(rows, P['stripes'], (1, 1, 1), 0.6, None, 6.0); mid = (A.mean(0) + B.mean(0)) / 2
		if (g.n * (g.p - mid)).sum() < 0: g.n = -g.n; g.t = g.t[:, ::-1]
		p.geo(g); b = g.copy(); b.p = b.p - g.n * 0.0012; b.n = -b.n; b.t = b.t[:, ::-1]; b.c[:] = (0.80, 0.78, 0.74); b.page[:] = P['plain']; p.geo(b)
	p.geo(kit.box((0.050, 0.002, 0.026), 0.0, P['plain'], (0.85, 0.83, 0.80)), (0, 0.001, 0))
	for i in range(11): h = d.uniform(0.060, 0.088); p.box((0.0088, h, 0.0088), (d.uniform(-0.028, 0.028), 0.060 + h * 0.42, d.uniform(-0.011, 0.011)), 'dough', (1.0, 0.80 + d.uniform(-0.08, 0.08), 0.36), yaw=d.uniform(0, 90), pitch=d.uniform(-9, 9), roll=d.uniform(-14, 14), soft=0.0014, k=5.0)
	for i in range(2): p.box((0.0088, 0.070, 0.0088), (0.052 + 0.02 * i, 0.100 + 0.05 * i, 0.016), 'dough', (1.0, 0.80, 0.36), yaw=20, pitch=88, roll=30 + 60 * i, soft=0.0014, k=5.0)
	p.M = M
def cone(p, x, tint=(0.95, 0.42, 0.50), seed=9):
	"""It has been dropped once already."""
	d = np.random.default_rng(seed); f = noise(d, 10); M = p.M; p.M = M @ mat((x, 0.036 * K, 0), -30, 0, 74, K); p.lathe([(0.0, 0.0), (0.005, 0.002), (0.0300, 0.104), (0.0325, 0.105), (0.0325, 0.121), (0.0300, 0.121), (0.0285, 0.108), (0.0, 0.106)], (0, 0, 0), 'honeycomb', (0.92, 0.62, 0.30), 22, k=7.0, gloss=0.9)
	def at(v, u, w): r = 0.0400 * (1 + 0.05 * f(v * 3.0) + 0.02 * f(v * 9)); q = v * r[..., None] * (1, 0.92, 1); q[..., 1] += 0.140 - 0.022 * np.clip(-v[..., 1], 0, 1); q[..., 0] += 0.006 * (1 - u); return q
	p.geo(around(17, 25, at, lambda v, u, w: mix_(np.array(tint), np.array(tint) * 1.25, np.clip(0.5 + 0.5 * f(v * 4), 0, 1)), 'ice', 0.5, 2.0)); [p.geo(kit.box((0.010, 0.0032, 0.0032), 0.0012, P['plain'], c), tuple(0.0408 * np.array(v) * (1, 0.92, 1) + (0.004, 0.140, 0)), float(d.uniform(0, 180)), float(d.uniform(-40, 40)), 0) for v, c in zip([q / np.linalg.norm(q) for q in d.normal(0, 1, (26, 3)) + (0, 0.9, 0)], [(0.95, 0.80, 0.10), (0.10, 0.45, 0.80), (0.90, 0.90, 0.88), (0.15, 0.60, 0.25)] * 7)]; p.M = M
def egg(p, x, seed=2):
	"""Half an egg. Nobody is in it any more."""
	d = np.random.default_rng(seed); edge = 0.012 + 0.006 * np.abs(d.normal(0, 1, 25)); edge[-1] = edge[0]; w = np.linspace(0, 1, 25); M = p.M; p.M = M @ mat((x, 0.020 * K, 0), 0, 24, 12, K)
	for s in (1.0, 0.95):
		rows = []
		for u in np.linspace(0, 1, 10): e = -np.pi / 2 + u * (np.pi / 2 + edge / 0.026 * 0.8); r = 0.025 * np.cos(e) * s; rows.append(np.stack([r * np.cos(w * 6.2832), 0.030 * np.sin(e) * s, r * np.sin(w * 6.2832)], 1))
		g = kit.sheet(np.array(rows), P['plain'], (0.86, 0.66, 0.48) if s == 1.0 else (0.92, 0.90, 0.85), 0.6, None, 2.0); out = (g.n * g.p).sum() > 0
		if out != (s == 1.0): g.n = -g.n; g.t = g.t[:, ::-1]
		p.geo(g)
	p.M = M
def pizza(p, x, seed=11):
	"""The last slice. The rat has it, mostly."""
	d = np.random.default_rng(seed); f = noise(d, 12); g_ = noise(d, 10); M = p.M; p.M = M @ mat((x, 0.004 * K, 0), 15, 0, 0, K); R = 0.150; H = math.radians(21); m, n = 23, 17; u, w = np.meshgrid(np.linspace(0, 1, m), np.linspace(-1, 1, n), indexing='ij')
	def place(y, r_=1.0): a = w * H * r_; r = R * (0.03 + 0.93 * u); return np.stack([r * np.sin(a), y, r * np.cos(a) - R * 0.55], 2)
	flat = place(np.zeros_like(u)) * 30; b = f(flat); c = g_(flat * 1.7); bend = 0.010 * (1 - u) ** 3; edge = np.clip((np.abs(w) - 0.80) / 0.2, 0, 1)
	top = place(0.0125 + 0.0022 * b + 0.0012 * c - 0.0050 * edge ** 2 + bend, 1 + 0.025 * np.sin(u * 19)[...]); tone = mix_((0.95, 0.70, 0.22), (1.0, 0.86, 0.52), np.clip(0.5 + 0.5 * b, 0, 1)); tone = mix_(tone, (0.60, 0.07, 0.02), np.clip(np.maximum(edge ** 2 * 0.9, step_(0.55, 1.1, c)) , 0, 0.92)); tone = mix_(tone, (0.42, 0.18, 0.05), np.clip(step_(0.9, 1.5, b) * 0.75, 0, 1))
	low = place(0.0004 + bend + 0.0007 * c, 0.985); side = [np.stack([low[:, k], top[:, k]], 1) for k in (0, -1)] + [np.stack([low[0], top[0]], 1)]
	def put_(rows, tint, gloss, out): g = kit.sheet(rows, P['plain'], tint, gloss, None, 4.0); (g.n * out).sum() < 0 and (setattr(g, 'n', -g.n), setattr(g, 't', g.t[:, ::-1])); p.geo(g)
	put_(top, tone.reshape(-1, 3), 0.42, np.array((0, 1, 0))); put_(low, mix_((0.72, 0.44, 0.18), (0.36, 0.18, 0.06), np.clip(0.4 + 0.5 * c, 0, 1)).reshape(-1, 3), 0.85, np.array((0, -1, 0)))
	for rows, out in zip(side, ((-math.cos(H), 0, -math.sin(H)), (math.cos(H), 0, -math.sin(H)), (0, 0, -1))): put_(rows, (0.86, 0.60, 0.30), 0.7, np.array(out))
	a = np.linspace(-H * 1.03, H * 1.03, 21); arc = np.stack([R * 0.985 * np.sin(a), 0.0105 + 0.0020 * np.sin(a * 23 + 1), R * 0.985 * np.cos(a) - R * 0.55], 1); r = 0.0118 * (1 + 0.14 * np.sin(a * 31) + 0.06 * d.normal(0, 1, 21)); r[[0, -1]] *= 0.72; g = kit.tube(arc, r, 14, P['dough'], (1, 1, 1), 0.7, 6.0, True); up = np.clip((g.p[:, 1] - 0.004) / 0.018, 0, 1); g.c = mix_((0.90, 0.62, 0.30), (0.62, 0.30, 0.09), np.clip(up + 0.25 * f(g.p * 60), 0, 1)); p.geo(g)
	for a_, r_, k in ((-0.16, 0.112, 1.0), (0.17, 0.094, 0.94), (-0.02, 0.062, 0.9), (0.02, 0.128, 0.8)):
		q = (r_ * math.sin(a_), 0.0142 + 0.010 * (1 - r_ / R) ** 3, r_ * math.cos(a_) - R * 0.55); p.lathe([(0.0174 * k, -0.0010), (0.0184 * k, 0.0016), (0.0172 * k, 0.0034), (0.0150 * k, 0.0026), (0.0095 * k, 0.0014), (0.0, 0.0016)], q, 'plain', (0.60, 0.10, 0.05), 20, gloss=0.35); [p.ball((q[0] + e * math.sin(t), q[1] + 0.0016, q[2] + e * math.cos(t)), 0.0013, 'plain', (0.90, 0.62, 0.50), 6, 4, 0.5, gloss=0.5) for e, t in zip(d.uniform(0.002, 0.013, 9) * k, d.uniform(0, 6.28, 9))]
	for i in range(3): t = d.uniform(-0.2, 0.2); r_ = d.uniform(0.05, 0.12); p.geo(kit.sheet(np.array([[(e * 0.011, 0.0165 + 0.004 * math.sin(e * 3 + i), j * 0.0065 * math.sqrt(max(1 - e * e, 0.0))) for j in (-1, 0, 1)] for e in np.linspace(-1, 1, 7)]), P['plain'], (0.10, 0.30, 0.04), 0.5, both=True), (r_ * math.sin(t), 0, r_ * math.cos(t) - R * 0.55), float(d.uniform(0, 180)))
	p.M = M


NAMES = ['peel', 'core', 'wad', 'cup', 'sock', 'chips', 'icecone', 'egg', 'pizza', 'envelope', 'postcard', 'parcel']
@piece(95, 60, floor=-30.0)
def rubbish(p):
	x = iter(np.arange(0, 200, 2.0)); peel(p, next(x), 3); peel(p, next(x), 8); core(p, next(x), 5); core(p, next(x), 12); wad(p, next(x), 1); wad(p, next(x), 2, 0.046, 'newspaper'); wad(p, next(x), 3, 0.056, 'crumpled', (0.95, 0.72, 0.34)); wad(p, next(x), 6, 0.044, 'crumpled', (0.62, 0.80, 0.88)); cup(p, next(x)); cup(p, next(x), (0.06, 0.26, 0.55))
	sock(p, next(x)); sock(p, next(x), (0.80, 0.50, 0.05), (0.12, 0.10, 0.30), 5); chips(p, next(x)); icecone(p, next(x)); egg(p, next(x)); p.thing('croissant', (next(x), 0, 0), 20, k=1.25); p.thing('cassette', (next(x), 0, 0), 0, k=1.5); p.thing('cookie_a', (next(x), 0, 0), 0, k=1.6); p.thing('clock_alarm', (next(x), 0, 0), 0); pizza(p, next(x))
icecone = cone


# ---- out of a letter box --------------------------------------------------------------------------------------------------------------------------------
INK, CARD_ = (0.035, 0.05, 0.16), (0.93, 0.90, 0.82)
class Slip:
	"""A piece of paper that has been carried about: it is bent a little, and whatever is on it is bent with it. u, v: -1 to 1; up: how far above it."""
	def __init__(s, w, h, seed, bend=0.011): d = np.random.default_rng(seed); s.w, s.h, s.b, s.c, s.a, s.f = w / 2, h / 2, bend, d.uniform(-0.6, 0.6), d.uniform(0, 6.28), noise(d, 7); s.top = 0.0		# top: how high its upper side lies; stamps and ink go on it
	def at(s, u, v, up=0.0):
		u, v = np.asarray(u, float), np.asarray(v, float); x, z = u * s.w, -v * s.h; e = math.cos(s.a) * u + math.sin(s.a) * v; y = s.b * (e * e * 0.6 + 0.25 * s.c * u * v + 0.06 * s.f(np.stack([u, v, u * 0], -1) * 1.4)) + 0.006; return np.stack([x, y + up, z], -1)
	def face(s, p, page, tint, up=0.0, lo=(-1, -1), hi=(1, 1), under=False, n=11, m=8, gloss=0.9, uv=None, k=1.2):
		u, v = np.meshgrid(np.linspace(lo[0], hi[0], n), np.linspace(lo[1], hi[1], m), indexing='ij'); a, b = u, v
		if uv: a = uv[0][0] + (u - lo[0]) / (hi[0] - lo[0]) * (uv[1][0] - uv[0][0]); b = uv[1][1] - (v - lo[1]) / (hi[1] - lo[1]) * (uv[1][1] - uv[0][1]); t = np.stack([a, b], 2)
		else: t = np.stack([a * s.w * k * 2, b * s.h * k * 2], 2)
		s.put(p, kit.sheet(s.at(u, v, up), page if isinstance(page, int) else P[page], tint, gloss, t), under)
	def put(s, p, g, under=False):
		if (g.n[:, 1].mean() < 0) != under: g.n = -g.n; g.t = g.t[:, ::-1]
		p.geo(g)
	def fan(s, p, q, tint, up, under=False, page='plain', gloss=0.8):
		"""Something flat with any outline: q: places on the paper, all round."""
		up = up if under else up + s.top; q = np.array(q, float); c = q.mean(0); g = Geo(); r = np.vstack([[c], q]); n = len(q); g.put(s.at(r[:, 0], r[:, 1], up), np.tile([0, 1.0, 0], (n + 1, 1)), r * 0.4, [[0, i + 1, (i + 1) % n + 1] for i in range(n)], P[page], tint, gloss); a = g.p[g.t[0]]
		if np.cross(a[1] - a[0], a[2] - a[0])[1] < 0: g.t = g.t[:, ::-1]
		if under: g.n = -g.n; g.t = g.t[:, ::-1]
		p.geo(g)
	def pen(s, p, path, wide, tint=INK, up=0.0007, under=False):
		"""A stroke of ink."""
		up = up if under else up + s.top; q = np.array(path, float); t = np.gradient(q, axis=0) * (s.w, s.h); o = np.stack([-t[:, 1], t[:, 0]], 1); o /= np.maximum(np.linalg.norm(o, axis=1, keepdims=True), 1e-9); o = o * wide / 2 / (s.w, s.h); s.put(p, kit.sheet(np.stack([s.at((q - o)[:, 0], (q - o)[:, 1], up), s.at((q + o)[:, 0], (q + o)[:, 1], up)], 1), P['plain'], tint, 0.7), under)
	def words(s, p, d, u0, v0, long, n, gap, high, wide, tint=INK, under=False):
		"""Handwriting. It says something quite nice."""
		for i in range(n):
			u = u0; end = u0 + long * (1.0 - 0.32 * (i == n - 1) - d.uniform(0, 0.12))
			while u < end - 0.05:
				w = d.uniform(0.09, 0.24); m = max(int(w / 0.011), 6); t = np.linspace(0, 1, m); tall = np.repeat(d.uniform(0.25, 1.0, m // 3 + 1), 3)[:m]; s.pen(p, np.stack([u + t * min(w, end - u), v0 - i * gap + high * tall * np.sin(np.arange(m) * 2.1 + d.uniform(0, 6))], 1), wide, tint, under=under); u += w + 0.045
def stamp(p, s, what, u=0.74, v=0.58, ink=True, size_=(0.040, 0.048)):
	"""With teeth, a picture, and somebody has hit it hard."""
	a, b = size_[0] / s.w / 2, size_[1] / s.h / 2; q = []; T_ = lambda i: 1.0 + 0.055 * (-1) ** i
	for (x0, y0), (x1, y1), m in (((-1, -1), (1, -1), 14), ((1, -1), (1, 1), 17), ((1, 1), (-1, 1), 14), ((-1, 1), (-1, -1), 17)):
		for i in range(m): t = i / m; x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t; k = T_(i) if i else 1.0; q.append((u + a * x * (k if abs(x) == 1 else 1), v + b * y * (k if abs(y) == 1 else 1)))
	s.fan(p, q, (0.94, 0.93, 0.88), 0.0008, gloss=0.6); n, lo, hi = printed(what); s.face(p, n, (1, 1, 1), s.top + 0.0013, (u - a * 0.82, v - b * 0.84), (u + a * 0.82, v + b * 0.84), n=3, m=3, gloss=0.5, uv=(lo, hi))
	if ink:
		t = np.linspace(0, 6.2832, 29); [s.pen(p, np.stack([u - a * 1.25 + r / s.w * np.cos(t), v - b * 0.25 + r / s.h * np.sin(t)], 1), 0.0016, (0.09, 0.09, 0.11), 0.0017) for r in (0.0165, 0.0110)]
		for i in range(4): x = np.linspace(u - a * 1.25 - 0.018 / s.w - 0.34, u - a * 1.25 - 0.018 / s.w, 24); s.pen(p, np.stack([x, v - b * 0.25 + (i - 1.5) * 0.0062 / s.h + 0.0016 / s.h * np.sin(np.arange(24) * 1.05)], 1), 0.0015, (0.09, 0.09, 0.11), 0.0017)
def envelope(p, x, seed, tint, picture, seal=None, air=False):
	d = np.random.default_rng(seed); M = p.M; p.M = M @ mat((x, 0, 0), d.uniform(-30, 30), 0, 0, K); s = Slip(0.215, 0.150, seed); s.top = 0.0022; c = np.array(tint); s.face(p, 'plain', c, s.top, k=2.0); s.face(p, 'plain', c * 0.94, 0.0, under=True, k=2.0)
	t = np.linspace(-1, 1, 23)			# its edge, and behind it the four flaps, one over the other
	for q in (np.stack([t, t * 0 - 1], 1), np.stack([t * 0 + 1, t], 1), np.stack([-t, t * 0 + 1], 1), np.stack([t * 0 - 1, -t], 1)):
		e = kit.sheet(np.stack([s.at(q[:, 0], q[:, 1], 0.0), s.at(q[:, 0], q[:, 1], 0.0022)], 1), P['crumpled'], c * 0.9, 0.9); mid = s.at(0, 0, 0.001); (e.n * (e.p - mid)).sum() < 0 and (setattr(e, 'n', -e.n), setattr(e, 't', e.t[:, ::-1])); p.geo(e)
	for k, q in enumerate(([(-1, -1), (-1, 1), (-0.72, 0.62), (-0.10, 0.02), (-0.72, -0.62)], [(1, 1), (1, -1), (0.72, -0.62), (0.10, 0.02), (0.72, 0.62)], [(1, -1), (-1, -1), (-0.62, -0.60), (-0.08, 0.10), (0.08, 0.10), (0.62, -0.60)], [(-1, 1), (1, 1), (0.62, 0.50), (0.10, -0.12), (0, -0.16), (-0.10, -0.12), (-0.62, 0.50)])):
		s.fan(p, q, c * (0.90, 0.90, 0.955, 1.0)[k], -0.0006 - 0.0005 * k, True, 'plain', 0.9); s.pen(p, np.array(q[2:] if k != 3 else q[1:] + q[:1]) * 1.0, 0.0011, c * 0.62, -0.0008 - 0.0005 * k, True)
	if air:			# in a hurry
		for i in range(26):
			for v in (-1, 1): u = -1 + i / 13; s.fan(p, [(u, v), (u + 0.050, v), (u + 0.050 + 0.018 * v, v * 0.905), (u + 0.018 * v, v * 0.905)], [(0.70, 0.05, 0.06), (0.05, 0.14, 0.46)][i % 2], 0.0005)
		for i in range(18):
			for u in (-1, 1): v = -1 + i / 9; s.fan(p, [(u, v), (u, v + 0.072), (u * 0.935, v + 0.072 + 0.02 * u), (u * 0.935, v + 0.02 * u)], [(0.05, 0.14, 0.46), (0.70, 0.05, 0.06)][i % 2], 0.0005)
	if seal:		# from somebody who means it
		g = np.linspace(0, 6.2832, 30)[:-1]; r = 0.0135 * (1 + 0.05 * np.sin(g * 5 + 1) + 0.04 * np.sin(g * 3)); s.fan(p, np.stack([r / s.w * np.cos(g), -0.12 + r / s.h * np.sin(g)], 1), seal, -0.0040, True, gloss=0.30); h_ = np.stack([16 * np.sin(g) ** 3, 13 * np.cos(g) - 5 * np.cos(2 * g) - 2 * np.cos(3 * g) - np.cos(4 * g)], 1) * 0.00048; s.fan(p, h_ / (s.w, s.h) + (0, -0.12), np.array(seal) * 1.5 + 0.02, -0.0046, True, gloss=0.25)
	s.words(p, d, -0.30, 0.02, 0.98, 4, 0.20, 0.060, 0.0021); s.words(p, d, -0.90, 0.80, 0.50, 2, 0.13, 0.035, 0.0015); stamp(p, s, picture); p.M = M
def postcard(p, x, seed, picture, stamp_):
	"""The weather is fine. There was a car."""
	d = np.random.default_rng(seed); M = p.M; p.M = M @ mat((x, 0, 0), d.uniform(-30, 30), 0, 0, K); s = Slip(0.190, 0.133, seed, 0.014); n, lo, hi = printed(picture); s.face(p, 'plain', (0.93, 0.92, 0.88), -0.0004, under=False, gloss=0.4); s.face(p, n, (1, 1, 1), 0.0006, (-0.95, -0.93), (0.95, 0.93), gloss=0.35, uv=(lo, hi)); p.M = p.M @ mat((0, 0.012, 0), 0, 0, 180); b = Slip(0.190, 0.133, seed, -0.014); b.a = math.pi - s.a; b.c = -s.c; b.f = lambda v: 0 * v[..., 0]
	b.face(p, 'plain', CARD_, 0.0, k=2.0); b.pen(p, [(0.04, -0.82), (0.04, 0.0), (0.04, 0.82)], 0.0013, (0.3, 0.3, 0.32)); b.words(p, d, -0.88, 0.62, 0.84, 6, 0.24, 0.055, 0.0018); b.words(p, d, 0.14, -0.06, 0.74, 3, 0.26, 0.055, 0.0018); stamp(p, b, stamp_, 0.76, 0.54, size_=(0.034, 0.042)); p.M = M
def parcel(p, x, seed, tint=(0.98, 0.90, 0.78)):
	"""Do not shake it. It has been shaken."""
	d = np.random.default_rng(seed); M = p.M; w, h, l = 0.225, 0.105, 0.155; p.M = M @ mat((x, 0, 0), 18, 0, 0, K); p.box((w, h, l), (0, h / 2, 0), 'cardboard', tint, soft=0.006, k=1.6); p.box((w + 0.0016, h + 0.0016, 0.030), (0, h / 2, 0.028), 'plain', (0.60, 0.42, 0.22), soft=0.006, gloss=0.35)
	for q in ([(-0.03, 0, -l / 2), (-0.03, 0, l / 2), (-0.03, h, l / 2), (-0.03, h, -l / 2)], [(-w / 2, 0, -0.022), (w / 2, 0, -0.022), (w / 2, h, -0.022), (-w / 2, h, -0.022)]): c = np.array(q); m = c.mean(0); c = m + (c - m) * (1 + 0.0022 / np.maximum(np.abs(c - m), 0.02)); p.tube([*c, c[0]], 0.0026, 'rope', (0.95, 0.80, 0.55), 7, k=6.0)
	for a in (30, 150, 215, 325): r = 0.030; t = np.linspace(0, 1, 9); p.tube([(-0.03 + math.cos(math.radians(a)) * r * u, h + 0.004 + (0.017 * math.sin(math.pi * u) if a < 180 else 0.001), -0.022 + math.sin(math.radians(a)) * r * u) for u in t], 0.0022, 'rope', (0.95, 0.80, 0.55), 6, k=6.0)
	p.M = p.M @ mat((0.052, h - 0.0052, -0.012), 0, 0, 0); s = Slip(0.110, 0.115, seed, 0.0); s.f = lambda v: 0 * v[..., 0]; s.fan(p, [(-0.9, -0.72), (0.9, -0.72), (0.9, 0.5), (-0.9, 0.5)], (0.93, 0.91, 0.84), 0.0004); s.words(p, d, -0.72, 0.16, 1.5, 3, 0.30, 0.085, 0.0020, INK); p.M = M


@piece(95, 60, floor=-30.0)
def letters(p):
	envelope(p, 0, 3, (0.95, 0.90, 0.76), 'mural_cat'); envelope(p, 2, 7, (0.90, 0.92, 0.93), 'mural_giraffe', air=True); envelope(p, 4, 12, (0.95, 0.62, 0.64), 'mural_moon', (0.42, 0.02, 0.03)); envelope(p, 6, 21, (0.55, 0.74, 0.88), 'mural_fish'); postcard(p, 8, 4, 'mural_octopus', 'mural_moon'); postcard(p, 10, 9, 'mural_whale', 'mural_cat'); parcel(p, 12, 5)
if __name__ == "__main__": make()
