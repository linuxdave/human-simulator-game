"""The green islands of New Nibbling: lawns along the whole shore with a path that winds through them, round the fountain, at the gate of the bridge and in its ring. They lie on the pavement, with a rim of stone round each.

    $PY tools/city_dress/greens.py [picture.png]      after survey.py; before lay_greens.py, furnish.py
-> .godot/city_build/greens.npz (for lay_greens.py and stage.py), greens_ways.json"""
from stage import *

G = STEP; H, W = K.shape; X, Y = np.meshgrid(BOX[0] + np.arange(W) * G, BOX[2] + np.arange(H) * G); XY = np.stack([X.ravel(), Y.ravel()], 1)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
def noise(size, seed):
	r = np.random.default_rng(seed); T = r.random((256, 256)); u, v = X / size + 91.3, Y / size + 57.9; i, j = np.floor(u).astype(int), np.floor(v).astype(int); a, b = u - i, v - j; a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b); t = lambda p, q: T[q % 256, p % 256]
	return (t(i, j) * (1 - a) + t(i + 1, j) * a) * (1 - b) + (t(i, j + 1) * (1 - a) + t(i + 1, j + 1) * a) * b
def near_to(mask, most=5.0):
	"""How far it is to the nearest spot of a mask, up to so many metres."""
	n = int(most / G); D = np.full(mask.shape, most); P = np.pad(mask, n)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			d = math.hypot(i, j) * G
			if d < most: D = np.where(P[n + j:n + j + H, n + i:n + i + W], np.minimum(D, d), D)
	return D
def soft(F, r):
	n = int(r / G); w = np.ones(2 * n + 1) / (2 * n + 1)
	for _ in range(2): F = np.apply_along_axis(lambda a: np.convolve(np.pad(a, n, mode="edge"), w, "valid"), 0, F); F = np.apply_along_axis(lambda a: np.convolve(np.pad(a, n, mode="edge"), w, "valid"), 1, F)
	return F
def from_line(L, closed=False, far=6.0, field=None):
	"""Metres from every point of the map to a line, where it is not farther than so much."""
	D = np.full((H, W), far) if field is None else field; Q_ = np.vstack([L, L[:1]]) if closed else np.asarray(L)
	for a, b in zip(Q_[:-1], Q_[1:]):
		x0, x1, y0, y1 = (int(max(min(a[0], b[0]) - far - BOX[0], 0) / G), int(min(max(a[0], b[0]) + far - BOX[0], BOX[1] - BOX[0]) / G) + 1, int(max(min(a[1], b[1]) - far - BOX[2], 0) / G), int(min(max(a[1], b[1]) + far - BOX[2], BOX[3] - BOX[2]) / G) + 1); s = (slice(y0, y1), slice(x0, x1)); d = b - a; t = np.clip(((X[s] - a[0]) * d[0] + (Y[s] - a[1]) * d[1]) / max(float(d @ d), 1e-9), 0, 1); D[s] = np.minimum(D[s], np.hypot(X[s] - a[0] - d[0] * t, Y[s] - a[1] - d[1] * t))
	return D
def filled(P):
	"""The spots of the map inside an outline, row by row."""
	P = np.asarray(P, float); m = np.zeros((H, W), bool); a, b = P, np.roll(P, -1, 0)
	for j in range(max(int((P[:, 1].min() - BOX[2]) / G), 0), min(int((P[:, 1].max() - BOX[2]) / G) + 2, H)):
		y = BOX[2] + j * G; c = (a[:, 1] > y) != (b[:, 1] > y); x = np.sort(a[c, 0] + (y - a[c, 1]) / (b[c, 1] - a[c, 1]) * (b[c, 0] - a[c, 0]))
		for u, v in zip(x[::2], x[1::2]): m[j, max(int(math.ceil((u - BOX[0]) / G)), 0):max(int(math.floor((v - BOX[0]) / G)) + 1, 0)] = True
	return m
def poly(P):
	"""Metres into a polygon, less than nothing outside; right only near its edge."""
	m = filled(P); d = from_line(np.array(P, float), True, 12.0); return np.where(m, d, -d)
disc = lambda x, y, r: r - np.hypot(X - x, Y - y)
rounded = lambda x, y, a, b, r, t=0.0: (lambda u, v: r - np.hypot(np.maximum(np.abs(u) - a + r, 0), np.maximum(np.abs(v) - b + r, 0)) - np.minimum(np.maximum(np.abs(u) - a + r, np.abs(v) - b + r), 0))((X - x) * math.cos(t) + (Y - y) * math.sin(t), (Y - y) * math.cos(t) - (X - x) * math.sin(t))

# ---- where people walk, and where the shore needs its stones ------------------------------------------------------------------------------------------
small = (taken[1::2, 1::2] | taken[::2, ::2] | taken[1::2, ::2] | taken[::2, 1::2]) & WALKED; busy = np.zeros((H, W), bool); h, w = min(H, small.shape[0]), min(W, small.shape[1]); busy[:h, :w] = small[:h, :w] > 0; to_walk = near_to(busy, 4.0)
QUAY_ = [(-290, -72), (-205, -84), (-168, -40), (-168, 84), (-215, 96), (-290, 96)]		# the working harbour: stone and cranes
band = np.minimum(K - 3.6, COAST - 5.6); band[(B > -1.0) | (PARK > -2.0) | (K <= 0)] = -6.0; shore_ = np.minimum(band, to_walk - 1.0)
for q in [local(p["from"]) for p in plan["piers"]]: shore_ = np.minimum(shore_, -disc(q[0], q[1], 9.0))
shore_ = np.minimum(shore_, -disc(hall[0], hall[1] + 4, 23.0)); shore_ = np.minimum(shore_, -poly(QUAY_)); u = (X + 191) * math.cos(0.72) + (Y - 171) * math.sin(0.72); v = (Y - 171) * math.cos(0.72) - (X + 191) * math.sin(0.72); shore_ = np.minimum(shore_, (np.hypot(u / 17.0, v / 10.5) - 1) * 10.5)		# the skaters have theirs
lines = [l for w_, l in zip(plan["walks"], walks) if w_["kind"] == "shore"]
shore_[filled(LINES["Crust Road"])] = -6.0		# only what lies between the ring road and the water

def unloop(L, wide=2.6):
	"""A line that comes back to where it was takes the short way."""
	i = 0; L = [np.array(q) for q in L]
	while i < len(L):
		near_ = [j for j in range(i + 7, min(i + 90, len(L))) if np.hypot(*(L[j] - L[i])) < wide]
		if near_: del L[i + 1:near_[-1]]
		i += 1
	return np.array(L)


# ---- the path that winds along the shore: from the promenade so far inland, once near the street, once near the water ---------------------------------------
ways = []; s_all = 0.0
for l in lines:
	S = lengths(l); s = np.arange(0, S[-1], 1.0); q = np.stack([np.interp(s, S, l[:, 0]), np.interp(s, S, l[:, 1])], 1); far = np.full(len(q), 0.0); d = np.zeros((len(q), 2))
	e = 1.0; gx = (sample(COAST, q + (e, 0)) - sample(COAST, q - (e, 0))); gy = (sample(COAST, q + (0, e)) - sample(COAST, q - (0, e))); n = np.hypot(gx, gy) + 1e-9; d = np.stack([gx / n, gy / n], 1)
	for _ in range(3): d = (np.roll(d, 3, 0) + d + np.roll(d, -3, 0)) / 3
	open_ = np.ones(len(q), bool)
	for r in np.arange(0.5, 46.0, 0.5): u = sample(K, q + d * r); open_ &= (u > 0); far = np.where(open_, r, far)
	far = np.convolve(np.pad(far, 12, mode="edge"), np.ones(25) / 25, "valid"); wave = 0.5 + 0.5 * np.sin(s / 7.4 + 1.3 * np.sin(s / 31.0)); r = 5.4 + (far - 10.6) * (0.18 + 0.64 * wave); line = q + d * r[:, None]; ok = far > 14.5; i = 0
	while i < len(ok):
		if not ok[i]: i += 1; continue
		j = i
		while j + 1 < len(ok) and ok[j + 1] and np.hypot(*(line[j + 1] - line[j])) < 6: j += 1
		if j - i > 24:
			L = line[i:j + 1]
			for _ in range(24): L[1:-1] = (L[:-2] + 2 * L[1:-1] + L[2:]) / 4
			L = even(unloop(L), 1.0)
			for _ in range(24): L[1:-1] = (L[:-2] + 2 * L[1:-1] + L[2:]) / 4
			ways.append(even(L, 1.0))
		i = j + 1
print("winding path: %s m" % ", ".join("%d" % lengths(w)[-1] for w in ways))

# ---- lawns drawn by hand: the four round the fountain, the triangle and the ring at the bridge, the four corners of the other squares --------------------
hx, hy = heart; own = np.full((H, W), -6.0)
for sx, sy, a, b in ((-1, -1, 7.6, 6.8), (1, -1, 7.6, 6.8), (-1, 1, 7.6, 6.4), (1, 1, 7.6, 6.4)): own = np.maximum(own, np.minimum(rounded(hx + sx * 15.2, hy + sy * 14.4, a, b, 3.0), np.hypot(X - hx, Y - hy) - 12.6))
own = np.maximum(own, disc(RING[0], RING[1], 6.4))
tri = [np.array(q, float) for q in ((133, 156), (137, 153.6), (172, 167), (171.6, 171.4), (134, 172.4))]; t_ = np.minimum(poly(tri), to_walk - 0.9); own = np.maximum(own, t_)
gate = np.minimum(np.minimum(K - 3.6, COAST - 3.6), to_walk - 0.9); gate[(Y < 178) | (X < 126) | (COAST < 0) | (K < 0)] = -6.0; own = np.maximum(own, gate)

field = np.maximum(np.clip(shore_, -6, 6), np.clip(own, -6, 6)); field = soft(field, 1.5); field = np.minimum(field, np.where(busy, -1.0, 9.0)); lawns = []
for c in contours(field, 0.25):
	A = area(c)
	if A < 34.0: continue		# too small to be worth mowing
	c = simple(c, 0.05); lawns.append(c)
keep_ = np.zeros((H, W), bool)
for c in lawns: keep_ |= filled(c)
to_rim = np.full((H, W), 9.0)
for c in lawns: to_rim = from_line(c, True, 9.0, to_rim)
deep = np.where(keep_, to_rim, -to_rim); print("%d lawns, %d m2, the largest %d" % (len(lawns), keep_.sum() * G * G, max(area(c) for c in lawns)))

# ---- how high, what grows, where the path is ---------------------------------------------------------------------------------------------------------------------
def way_out(L):
	"""On from its end to the nearest stones, in a bow."""
	q, d = L[-1], unit(L[-1] - L[-6]); best = None
	for a in np.radians(np.arange(-80, 81, 10)):
		t = np.array([d[0] * math.cos(a) - d[1] * math.sin(a), d[0] * math.sin(a) + d[1] * math.cos(a)])
		for r_ in np.arange(0, 22, 0.5):
			if sample(deep, q + t * r_) < -0.6:
				if best is None or r_ + abs(a) * 5 < best[0]: best = (r_ + abs(a) * 5, t, r_)
				break
	if best is None or best[2] < 1: return L
	e = q + best[1] * best[2]; m = q + d * best[2] * 0.45; u = np.linspace(0, 1, 12)[1:, None]; return np.vstack([L, (1 - u) ** 2 * q + 2 * u * (1 - u) * m + u ** 2 * e])
cut = []
for L in ways:		# only as far as there is a lawn round it
	on = sample(deep, L) > 0.8; i = 0
	while i < len(on):
		if not on[i]: i += 1; continue
		j = i
		while j + 1 < len(on) and on[j + 1]: j += 1
		if j - i > 16: M = way_out(L[i:j + 1]); cut.append(even(way_out(M[::-1]), 1.0))
		i = j + 1
ways = cut; edge = np.full((H, W), 6.0)
for L in ways: edge = from_line(L, False, 6.0, edge)
edge = edge - 1.25; west = ss(-60, -190, X) * ss(-60, -120, Y); north_east = ss(90, 150, X) * ss(-90, -130, Y); near_heart = disc(hx, hy, 32.0) > 0
roll = 0.30 + 0.75 * noise(24, 5) + 0.25 * noise(9, 6) + 0.7 * west + 0.35 * north_east; roll = np.where(near_heart, 0.34, roll); roll = np.where(disc(RING[0], RING[1], 9) > 0, 0.30, roll); high = 0.085 + ss(0.2, 8.0, deep) * roll * 0.95
mid = soft(high, 2.5); t = ss(3.2, 0.0, edge); high = high + (np.minimum(mid, high) * 0.8 - high) * t; high = np.where(edge < 0.4, high - 0.03 * ss(0.4, -0.3, edge), high); high = high * ss(0.0, 0.5, deep) + 0.085 * (1 - ss(0.0, 0.5, deep)); high = high - ss(2.2, 0.2, edge) * ss(1.2, 0.1, deep) * 0.055
patch = noise(8, 31) * 0.6 + noise(3.4, 32) * 0.4; wild = np.clip(ss(0.52, 0.74, patch) * 0.8 + 0.5 * west, 0, 1) * ss(0.6, 2.2, deep); wild[near_heart] = 0.0; bed = np.zeros((H, W)); BEDS = []
for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):		# round the fountain: a bow of flowers in each lawn, towards the water
	for a in np.radians(np.arange(30, 61, 7.4)): BEDS.append((hx + sx * math.cos(a) * 14.6, hy + sy * math.sin(a) * 14.6, 0.80, 1.0, math.atan2(sy * math.sin(a), sx * math.cos(a))))
for i in range(14): a = i * math.pi / 7; BEDS.append((RING[0] + math.cos(a) * 5.2, RING[1] + math.sin(a) * 5.2, 0.55, 1.05, a))
for x, y, t in ((142.5, 168.2, 0.0), (149.5, 168.8, 0.0), (156.5, 169.0, 0.0), (141.0, 160.5, 0.36), (150.0, 163.6, 0.36)): BEDS.append((x, y, 2.2, 0.8, t))
for x, y, a, b, t in BEDS: u, v = (X - x) * math.cos(t) + (Y - y) * math.sin(t), (Y - y) * math.cos(t) - (X - x) * math.sin(t); bed = np.maximum(bed, ss(0.10, -0.06, np.maximum(np.abs(u) - a, np.abs(v) - b)))
bed *= ss(0.2, 0.5, deep); high += bed * 0.08; high = np.where(keep_, high, 0.0)
np.savez(os.path.join(WORK, "greens.npz"), high=high.astype(np.float32), deep=deep.astype(np.float32), edge=np.clip(edge, -3, 6).astype(np.float32), wild=wild.astype(np.float32), bed=bed.astype(np.float32), beds=np.array(BEDS), rims=np.concatenate([np.hstack([c, np.full((len(c), 1), i)]) for i, c in enumerate(lawns)]), ways=np.concatenate([np.hstack([c, np.full((len(c), 1), i)]) for i, c in enumerate(ways)]))
print("highest %.2f m, steepest %.0f degrees" % (high.max(), math.degrees(math.atan(float(np.hypot(*np.gradient(high, G))[deep > 1.0].max())))))
if len(sys.argv) > 1:
	from view import png
	im = np.ones((H, W, 3)) * (0.80, 0.77, 0.70); im[K < 0] = (0.52, 0.52, 0.54); im[B > 0] = (0.70, 0.45, 0.38); im[PARK > 0] = (0.60, 0.76, 0.48); im[COAST < 0] = (0.45, 0.66, 0.80); g = np.gradient(high, G); s = np.clip(0.8 - g[1] - g[0], 0.4, 1.3)[..., None]; m = deep > 0; im[m] = (np.array((0.40, 0.60, 0.28)) * s)[m]; im[m & (edge < 0)] = (0.85, 0.78, 0.60); im[bed > 0.5] = (0.75, 0.25, 0.5); im[busy & (K > 0)] = im[busy & (K > 0)] * 0.85; png(sys.argv[1], (np.clip(np.repeat(np.repeat(im, 2, 0), 2, 1), 0, 1) * 255).astype(np.uint8))
