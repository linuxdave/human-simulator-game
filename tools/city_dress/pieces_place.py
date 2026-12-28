"""What gives every square of New Nibbling a face of its own, and what stands along its shore. Blender -b --factory-startup -P tools/city_dress/pieces_place.py [-- name name* ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from geo2 import holds
from pieces_street import S, C, bag, carton, crumbs, cone, pallet
from pieces_food import box_of, fish
from pieces_shore import ring, hull, rowboat, netheap, pot_lobster, parasol, castle, IRON_, ZINC, RUST_, CREAM_, GREEN__, RED__, TAR
import pieces_shore as shore
ALL.clear()
DARK = (0.055, 0.058, 0.062); GOLD = lin(1.0, 0.78, 0.30); PALE = (0.98, 0.94, 0.86); PALE_D = (0.84, 0.80, 0.72); OAK = (0.72, 0.52, 0.34)
def steps(p, n=3, r=2.3, h=0.16, less=0.42, page='sandstone', sides=32): [(p.lathe([(r - i * less, 0), (r - i * less, h - 0.03), (r - i * less - 0.03, h), (0, h)], (0, i * h, 0), page, PALE if i % 2 == 0 else PALE_D, sides, k=0.6), p.drum((0, i * h + h / 2, 0), r - i * less, h)) for i in range(n)]
def plinth(p, y, w, h, plate, wide=0.86): p.box((w, h, w), (0, y + h / 2, 0), 'sandstone', PALE_D, soft=0.02, k=0.7, solid=True); p.box((w + 0.22, 0.12, w + 0.22), (0, y + h + 0.06, 0), 'sandstone', PALE, soft=0.03, k=0.7, solid=True); p.box((w + 0.16, 0.14, w + 0.16), (0, y + 0.07, 0), 'sandstone', PALE, soft=0.03, k=0.7); [p.board(plate, ((w / 2 + 0.014) * S(a), y + h * 0.55, (w / 2 + 0.014) * C(a)), wide, wide * 0.7, a, thick=0.02) for a in (0, 180)]
def blooms(p, r, y, n=10, k=1.2, start=0.0): [p.thing(['bloom_ball', 'heather_a', 'bloom_ball', 'periwinkle_a'][i % 4], (r * S(start + i * 360 / n), y, r * C(start + i * 360 / n)), i * 47, k=k * (1.0 if i % 2 == 0 else 1.25), plain=1, tint=(0.60,) * 3 if i % 2 == 0 else None) for i in range(n)]
def skin(q, r, x, y): d = np.asarray(r) ** 2 - (q[:, 0] - x) ** 2 - (q[:, 1] - y) ** 2; i = d > 0; return float((q[i, 2] + np.sqrt(d[i])).max()) if i.any() else 0.0		# how far in front the outside of a roll is
def coil(p, x, y, z, r, page='gold', tint=(1, 1, 1), gloss=1.0, turns=3.4, sides=16, start=205):
	"""The noble shape: one long roll, laid down in rounds, thinner and thinner."""
	n = 92; t = np.linspace(0, 1, n); a = t * turns * 2 * np.pi + math.radians(start); R = r * 0.66 * (1 - t) ** 0.72 * np.where(t < 0.02, 1, 1); th = r * 0.40 * (1 - t) ** 0.55 + r * 0.02; h = r * 0.36 + np.cumsum(np.concatenate([[0], (th[1:] + th[:-1]) * 0.5 * np.diff(t) * turns * 1.36])); q = np.stack([x + R * np.sin(a), y + h, z + R * np.cos(a)], 1); p.add(tube(q, th, sides, P[page], tint, gloss, 1.2)); fine = np.linspace(0, 1, 900); return np.stack([np.interp(fine, t, q[:, k]) for k in range(3)], 1), np.interp(fine, t, th)
def face(p, q, r, y, wide=0.30, e=0.15, mouth=0.36, x=0.0, ink=(0.10, 0.045, 0.02), white=(0.93, 0.92, 0.88)):
	for s in (-1, 1): z = skin(q, r, x + s * wide, y); p.ball((x + s * wide, y, z - e * 0.25), e, 'plain', white, 14, 10, gloss=0.3); p.ball((x + s * wide * 0.92, y + e * 0.05, z + e * 0.58), e * 0.42, 'plain', (0.015, 0.015, 0.02), 10, 7, gloss=0.2)
	u = np.linspace(-1, 1, 11); p.tube([(x + mouth * a, y - e * 1.75 - e * 0.95 * (1 - a * a), skin(q, r, x + mouth * a, y - e * 1.75 - e * 0.95 * (1 - a * a)) + e * 0.06) for a in u], e * 0.20, 'plain', ink, 7)


# ---- landmarks -------------------------------------------------------------------------------------------------------------------------------------------------
@piece(380, 200)
def golden_plop(p):		# the town won it twice
	steps(p); plinth(p, 0.48, 1.45, 1.15, 'gold_plop', 0.98); top = coil(p, 0, 1.75, 0, 1.12); [p.drum((0, 1.75 + h, 0), r, 0.62) for h, r in ((0.3, 1.05), (0.9, 0.75), (1.5, 0.42))]; blooms(p, 1.66, 0.32, 16, 1.0); [p.thing('flood', (1.55 * S(a), 0.32, 1.55 * C(a)), a + 180, 52, 0, 0.8) for a in (45, 135, 225, 315)]
	face(p, *top, 2.86, 0.27, 0.155, 0.36)
@piece(320, 170)
def pickle_big(p):		# asleep since the opening. In a barrel, naturally
	steps(p, 2, 2.0); n = 15; t = np.linspace(0, 1, n); r = 0.72 * np.sin(np.pi * np.clip(t * 0.93 + 0.055, 0, 1)) ** 0.42; q = np.stack([0.30 * np.sin(t * 2.4) - 0.12, 0.95 + t * 3.2, 0.10 * np.sin(t * 3)], 1); G_ = lin(0.33, 0.48, 0.14); p.add(tube(q, r, 22, P['wax'], G_, 0.42, 0.9)); d = p.dice
	for i in range(120): u = d.uniform(0.08, 0.95); a = d.uniform(0, 360); c = np.array([np.interp(u, t, q[:, k]) for k in range(3)]); R = float(np.interp(u, t, r)); p.ball(tuple(c + np.array([R * S(a), 0, R * C(a)]) * 0.995), d.uniform(0.025, 0.055), 'wax', np.array(G_) * d.uniform(0.7, 1.25), 7, 5, 0.8, 0.5)
	staves = 20; [p.taper((0.34, 0.09), (0.40, 0.09), 1.35, (1.02 * S(i * 18), 0.32, 1.02 * C(i * 18)), 'planks_rough', np.array(OAK) * (0.85 + 0.25 * ((i * 7) % 5) / 5), i * 18, pitch=7, k=1.2) for i in range(staves)]; [p.lathe([(R + 0.075, 0), (R + 0.095, 0.10)], (0, y, 0), 'iron', IRON_, 30) for y, R in ((0.55, 1.05), (1.25, 1.13))]; p.lathe([(1.08, 0), (0, 0)], (0, 1.50, 0), 'water', lin(0.42, 0.56, 0.22), 24, gloss=0.2); p.drum((0, 1.0, 0), 1.18, 1.4); p.drum((0.05, 2.9, 0), 0.72, 2.5)
	f_ = np.linspace(0, 1, 900); Q = np.stack([np.interp(f_, t, q[:, k]) for k in range(3)], 1); R_ = np.interp(f_, t, r)
	for s in (-1, 1): p.tube([(x, y, skin(Q, R_, x, y) + 0.012) for x, y in [(0.18 + s * 0.24 + 0.12 * math.cos(u), 3.14 - 0.06 * math.sin(u)) for u in np.linspace(0.2, 2.94, 8)]], 0.026, 'plain', (0.03, 0.05, 0.015), 6)
	p.tube([(x, y, skin(Q, R_, x, y) + 0.012) for x, y in [(0.18 + 0.15 * math.sin(u), 2.90 - 0.08 * math.cos(u)) for u in np.linspace(-1.3, 1.3, 9)]], 0.024, 'plain', (0.03, 0.05, 0.015), 6); p.lathe([(0.34, 0), (0.42, 0.22), (0.30, 0.16)], (0.13, 4.02, 0.02), 'gold', (1, 1, 1), 14, roll=-8, gloss=1.0); [p.ball((0.13 + 0.40 * S(i * 60), 4.26 - 0.05 * S(i * 60), 0.02 + 0.40 * C(i * 60)), 0.05, 'plain', RED__, 8, 6, gloss=0.3) for i in range(6)]; [p.board('the_pickle', (1.62 * S(a), 0.62, 1.62 * C(a)), 0.80, 0.56, a, -18, thick=0.03) for a in (20, 200)]; [p.tube([(1.62 * S(a), 0.30, 1.62 * C(a)), (1.60 * S(a), 0.55, 1.60 * C(a))], 0.025, 'iron', DARK, 5) for a in (20, 200)]; blooms(p, 1.62, 0.16, 12, 0.95, 55)
@piece(320, 170)
def herring_big(p):		# turns with the wind, in theory
	steps(p, 3, 2.2, 0.16, 0.38, 'stone_white'); p.lathe([(0.55, 0), (0.55, 0.16), (0.34, 0.30), (0.26, 0.9), (0.20, 1.0), (0.20, 1.12), (0.12, 1.2), (0.10, 3.9), (0.16, 4.0), (0.08, 4.12), (0, 4.14)], (0, 0.48, 0), 'iron', lin(0.16, 0.30, 0.28), 20); p.drum((0, 1.1, 0), 0.5, 1.25); p.drum((0, 3.1, 0), 0.13, 3.0)
	t = np.linspace(0, 1, 17); L = 3.4; r = L * 0.150 * np.sin(np.pi * np.clip(t * 0.92 + 0.07, 0, 1)) ** 0.72 + 0.012; q = np.stack([(t - 0.5) * L, 4.98 + 0.10 * np.sin(t * 3.1), 0.06 * np.sin(t * 6.2)], 1); g = tube(q, r, 18, P['scales'], lin(0.98, 0.76, 0.34), 0.30, 1.3); g.p[:, 2] *= 0.42; p.add(g)
	def fin(P_, th=0.03):
		c = np.array(P_, float); c = c if ((c[1:-1] - c[0])[:, 0] * (c[2:] - c[0])[:, 1] - (c[1:-1] - c[0])[:, 1] * (c[2:] - c[0])[:, 0]).sum() > 0 else c[::-1]; g = Geo()		# against the clock, seen from +z
		for z, s in ((th, 1), (-th, -1)): g.put(np.stack([c[:, 0], c[:, 1], np.full(len(c), z)], 1), np.tile([0, 0, s * 1.0], (len(c), 1)), c * 0.7, [([0, i, i + 1] if s > 0 else [0, i + 1, i]) for i in range(1, len(c) - 1)], P['gold'], (1, 1, 1), 1.0)
		p.add(g)
	fin([(-1.62, 4.98), (-2.30, 5.62), (-2.12, 5.02), (-2.34, 4.38)][::-1]); fin([(0.25, 5.44), (-0.10, 5.86), (-0.55, 5.72), (-0.45, 5.42)]); fin([(0.1, 4.58), (-0.35, 4.60), (-0.42, 4.26)][::-1]); [p.ball((1.36, 5.10, s * 0.145), 0.085, 'plain', (0.94, 0.93, 0.88), 12, 8, gloss=0.3) for s in (-1, 1)]; [p.ball((1.40, 5.11, s * 0.205), 0.038, 'plain', (0.01, 0.01, 0.012), 8, 6, gloss=0.2) for s in (-1, 1)]; p.wall((3.4, 0.9, 0.42), (0, 5.0, 0))
	for a, w in ((0, 'N'), (90, 'E'), (180, 'S'), (270, 'W')): p.tube([(0, 3.72, 0), (0.95 * S(a), 3.72, 0.95 * C(a))], 0.022, 'iron', lin(0.16, 0.30, 0.28), 6); p.ball((0.97 * S(a), 3.72, 0.97 * C(a)), 0.075, 'gold', (1, 1, 1), 9, 7)
	[p.board('the_herring', (0.60 * S(a), 1.10, 0.60 * C(a)), 0.72, 0.50, a, -14, thick=0.03) for a in (0, 180)]; blooms(p, 1.5, 0.32, 14, 0.95)
@piece(320, 170)
def palette_big(p):		# with everything still wet
	p.box((3.4, 0.24, 1.5), (0, 0.12, 0), 'concrete', (0.80, 0.78, 0.74), soft=0.03, k=0.6, solid=True); n = 40; a = np.linspace(0, 2 * np.pi, n, endpoint=False); R = 1.0 + 0.10 * np.cos(2 * a) + 0.10 * np.sin(a * 3 + 0.6); X_, Y_ = 1.62 * R * np.cos(a), 1.30 * R * np.sin(a); hole = (0.78, -0.62, 0.23); M = p.M; p.M = M @ mat((0, 1.62, 0.05), 0, -8); W = lin(0.72, 0.50, 0.28)
	from mathutils.geometry import delaunay_2d_cdt
	h = [(hole[0] + hole[2] * math.cos(u), hole[1] + hole[2] * math.sin(u)) for u in np.linspace(0, 2 * np.pi, 14, endpoint=False)]; V = [tuple(q) for q in np.stack([X_, Y_], 1)] + h; E = [(i, (i + 1) % n) for i in range(n)] + [(n + i, n + (i + 1) % 14) for i in range(14)]; v, _, f, *_ = delaunay_2d_cdt(V, E, [], 0, 1e-5); v = np.array([tuple(q) for q in v]); O_ = np.array(V[:n]); f = np.array([t for t in f if len(t) == 3 and holds(O_, v[list(t)].mean(0)) and math.hypot(*(v[list(t)].mean(0) - hole[:2])) > hole[2] * 0.98]); x, y = v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]; s = x[:, 0] * y[:, 1] - x[:, 1] * y[:, 0]; f[s < 0] = f[s < 0][:, ::-1]
	for z, d in ((0.07, 1), (-0.07, -1)): g = Geo(); g.put(np.stack([v[:, 0], v[:, 1], np.full(len(v), z)], 1), np.tile([0, 0, 1.0 * d], (len(v), 1)), v * 0.6, f if d > 0 else f[:, ::-1], P['planks_rough'], W, 0.8); p.add(g)
	for L_, s in ((np.array(V[:n]), 1), (np.array(h), -1)):
		for i in range(len(L_)): u, w = L_[i], L_[(i + 1) % len(L_)]; k = np.array([w[1] - u[1], u[0] - w[0], 0]) * s; k /= np.linalg.norm(k); g = Geo(); g.put([(*u, 0.07), (*u, -0.07), (*w, -0.07), (*w, 0.07)], np.tile(k, (4, 1)), [(0, 0), (0, 0.1), (0.2, 0.1), (0.2, 0)], [[0, 1, 2], [0, 2, 3]] if s > 0 else [[0, 2, 1], [0, 3, 2]], P['planks_rough'], np.array(W) * 0.8, 0.8); p.add(g)
	for i, c in enumerate((lin(0.86, 0.16, 0.14), lin(0.98, 0.72, 0.10), lin(0.20, 0.55, 0.26), lin(0.12, 0.36, 0.72), lin(0.52, 0.22, 0.58), lin(0.95, 0.94, 0.90))):
		u = 2.85 - i * 0.50; q = (1.18 * math.cos(u), 0.92 * math.sin(u), 0.07); [p.add(ball(b, P['plain'], c, 0.12, 1.0, 8, 16), mat((q[0] + dx, q[1] + dy, 0.07 + dz), 0, 90, 0, (1 + 0.12 * math.sin(i * 2), e, 0.92))) for b, dx, dy, dz, e in ((0.33, 0, 0, 0, 0.24), (0.22, 0.09, 0.06, 0.05, 0.36), (0.20, -0.12, -0.08, 0.02, 0.34), (0.10, 0.10, 0.08, 0.12, 0.8))]; l = (0.30, 0.52, 0.38, 0.62, 0.26, 0.44)[i]; p.tube([(q[0] - 0.05, q[1] - 0.18, 0.075), (q[0] - 0.05, q[1] - 0.18 - l * 0.6, 0.074), (q[0] - 0.045, q[1] - 0.18 - l, 0.078)], np.array([0.085, 0.045, 0.055]), 'plain', c, 8, gloss=0.12)
	p.M = M; [p.tube([(s * 0.7, 0.2, -0.05), (s * 0.5, 1.6, -0.34)], 0.06, 'iron', DARK, 7) for s in (-1, 1)]; p.wall((2.9, 2.4, 0.3), (0, 1.55, 0.05), 0, -8); M = p.M; p.M = M @ mat((1.35, 0.24, 0.42), 18, 4, -14); p.tube([(0, 0, 0), (0, 2.1, 0)], np.array([0.035, 0.075]), 'planks_rough', lin(0.86, 0.62, 0.32), 9); p.lathe([(0.085, 0), (0.095, 0.38), (0.08, 0.4)], (0, 2.08, 0), 'chrome', (0.8, 0.8, 0.8), 12); p.lathe([(0.08, 0), (0.17, 0.22), (0.13, 0.48), (0, 0.72)], (0, 2.46, 0), 'fur', lin(0.12, 0.36, 0.72), 12); p.M = M; p.board('the_palette', (-1.1, 0.46, 0.70), 0.72, 0.5, 0, -24, thick=0.03)
@piece(420, 230)
def fork_big(p):		# somebody was called to the telephone
	CH = (0.74, 0.76, 0.78); p.lathe([(1.7, 0), (1.62, 0.22), (1.3, 0.34), (0, 0.42)], (0, 0, 0), 'sandstone', PALE, 26, k=0.6); p.drum((0, 0.18, 0), 1.55, 0.36); t = np.linspace(0, 1, 15); y = 7.6 * t; x = 0.55 * np.sin(t * 2.9) - 0.1
	for j in range(4):		# four prongs up in the sky, joined below into one handle
		s = (j - 1.5) * 0.30; q = [(np.interp(v, y, x), v, s * min(max((v - 4.6) / 0.8, 0), 1) + 0.0) for v in (4.3, 4.7, 5.1, 5.6, 6.3, 7.0, 7.7, 8.5)]; p.tube([(a - (0.0 if v < 6.5 else 0.10 * (v - 6.5)), v, z) for a, v, z in q], np.array([0.13, 0.13, 0.12, 0.11, 0.10, 0.09, 0.075, 0.035]), 'chrome', CH, 9)
	g = np.array([[(np.interp(v, y, x) + 0.05 * abs(u) ** 2, v, u * w) for u in np.linspace(-1, 1, 7)] for v, w in ((3.3, 0.10), (3.6, 0.15), (3.9, 0.25), (4.15, 0.38), (4.4, 0.49), (4.7, 0.555), (5.0, 0.57), (5.2, 0.55))]); p.add(sheet(g[::-1], P['chrome'], CH, 1.0, both=True, thick=0.12)); p.tube([(np.interp(v, y, x), v, 0) for v in np.linspace(0.2, 3.9, 9)], np.linspace(0.20, 0.11, 9), 'chrome', CH, 12); p.drum((0.2, 2.0, 0), 0.22, 4.0); p.wall((0.4, 3.0, 1.3), (0.40, 5.6, 0))
	m = (0.30, 6.45, 0.0); p.ball(m, 0.92, 'poop', lin(0.98, 0.70, 0.50), 24, 16, 0.92, 0.7, 1.5); d = p.dice; [p.ball((m[0] + 0.86 * math.sin(b) * math.cos(c), m[1] + 0.80 * math.cos(b), m[2] + 0.86 * math.sin(b) * math.sin(c)), d.uniform(0.06, 0.14), 'poop', lin(0.95, 0.62, 0.42), 7, 5, 0.8, 0.7) for b, c in [(d.uniform(0.2, 2.6), d.uniform(0, 6.28)) for _ in range(40)]]; p.lathe([(0.80, -0.12), (0.62, 0.10), (0.30, 0.22), (0, 0.25)], (m[0], m[1] + 0.68, 0), 'plain', lin(0.80, 0.12, 0.08), 20, gloss=0.2)
	[p.tube([(m[0] + 0.76 * S(a), m[1] + 0.52, 0.76 * C(a)), (m[0] + 0.92 * S(a), m[1] + 0.15, 0.92 * C(a)), (m[0] + 0.93 * S(a), m[1] - l, 0.93 * C(a))], np.array([0.12, 0.10, 0.07]), 'plain', lin(0.80, 0.12, 0.08), 8, gloss=0.2) for a, l in ((20, 0.25), (95, 0.05), (160, 0.42), (230, 0.12), (300, 0.3))]
	for i in range(9): a0 = i * 40; u = np.linspace(0, 1, 16); p.tube([((0.75 + 0.55 * v) * S(a0 + 150 * v + 30 * math.sin(5 * v)), 0.40 + 0.09 * math.sin(v * 9 + i) - 0.24 * v, (0.75 + 0.55 * v) * C(a0 + 150 * v + 30 * math.sin(5 * v))) for v in u], 0.055, 'wax', lin(0.96, 0.84, 0.52), 7, gloss=0.45)
	p.board('the_fork', (0, 0.62, 1.78), 0.95, 0.66, 0, -22, thick=0.03); [p.tube([(s * 0.3, 0, 1.72), (s * 0.3, 0.6, 1.76)], 0.03, 'iron', DARK, 6) for s in (-1, 1)]
@piece(320, 170)
def whale_statue(p):		# Big Wave Dave
	steps(p, 2, 2.4, 0.2, 0.5, 'stone_white'); d = p.dice
	for i in range(7): a = i * 360 / 7 + 10; p.lathe([(0.95, 0), (0.72, 0.42), (0.30, 0.62), (0.0, 0.66)], (0.85 * S(a), 0.38, 0.85 * C(a)), 'marble', lin(0.56, 0.76, 0.80), 16, gloss=0.35, k=0.6, pitch=8 * C(a), roll=-8 * S(a))
	p.thing('whale_bronze', (0, 0.78, 0), 25, k=2.7, tint=(1.15, 1.1, 1.0), plain=0); p.drum((0, 1.3, 0), 1.25, 1.8); p.drum((0, 2.7, 0), 0.8, 1.6); [p.board('the_whale', (1.95 * S(a), 0.48, 1.95 * C(a)), 0.84, 0.59, a, -26, thick=0.03) for a in (0, 180)]


# ---- for the squares ---------------------------------------------------------------------------------------------------------------------------------------------
@piece(170, 90)
def mast(p):		# a pole to hang lights on, in a barrel of flowers
	p.thing('wine_barrel', (0, 0, 0), 20, k=1.05, solid=True); p.lathe([(0.33, 0), (0, 0.05)], (0, 0.86, 0), 'earth', (0.5, 0.4, 0.3), 14); p.tube([(0, 0.6, 0), (0, 5.5, 0)], np.array([0.062, 0.045]), 'slats', (0.80, 0.62, 0.44), 9); p.drum((0, 3.2, 0), 0.07, 4.8); [p.lathe([(0.05, 0), (0.075, 0.05), (0.05, 0.10)], (0, y, 0), 'brass', (1, 1, 1), 10) for y in (5.05, 5.45)]; p.ball((0, 5.72, 0), 0.15, 'glow', (1.0, 0.84, 0.58), 12, 9, 1.0, GLOW + 0.9); [p.thing('bloom_ball', (0.20 * S(a), 0.86, 0.20 * C(a)), a * 2, k=0.95, tint=(0.6,) * 3, plain=1) for a in (0, 120, 240)]; [p.thing('bloom_row', (0.24 * S(a), 0.12, 0.24 * C(a)), a, k=0.72, tint=(0.6,) * 3, plain=1) for a in (60, 200)]; [p.tube([(0, 5.1, 0), (0.16 * S(a), 5.1, 0.16 * C(a)), (0.16 * S(a), 5.16, 0.16 * C(a))], 0.010, 'iron', DARK, 5) for a in range(0, 360, 90)]
def flagpole(name, stripes, page='canvas', tint=(1, 1, 1)):
	@piece(320, 160, name)
	def f(p):
		p.box((0.62, 0.35, 0.62), (0, 0.175, 0), 'sandstone', PALE_D, soft=0.03, k=0.7, solid=True); p.tube([(0, 0.3, 0), (0, 8.4, 0)], np.array([0.065, 0.035]), 'paint', (0.88, 0.88, 0.85), 10); p.drum((0, 4.3, 0), 0.07, 8.0); p.ball((0, 8.47, 0), 0.10, 'gold', (1, 1, 1), 12, 8); p.cloth([(0.05, 6.55, 0), (2.45, 6.35, 0.18), (2.45, 7.90, 0.18), (0.05, 8.15, 0)], page, tint, FLAG, (0.05, 0.9, 0.9, 0.05), 0.0, 12, 6, 0.8, True, stripes); p.tube([(0.075, 1.4, 0), (0.05, 8.3, 0)], 0.006, 'rope', (0.9, 0.86, 0.75), 4); p.box((0.05, 0.16, 0.03), (0.085, 1.35, 0), 'brass', (1, 1, 1), soft=0.006)
flagpole('flag_a', (5, lin(0.98, 0.80, 0.26)), tint=lin(0.80, 0.18, 0.14)); flagpole('flag_b', (3, lin(0.96, 0.95, 0.90)), tint=lin(0.12, 0.42, 0.52)); flagpole('flag_c', (4, lin(0.96, 0.95, 0.90)), tint=lin(0.18, 0.44, 0.26)); flagpole('flag_d', None, 'gingham', (1.0, 0.45, 0.42))
@piece(150, 60)
def chess_ground(p):		# a metre to a square
	p.box((9.2, 0.030, 9.2), (0, 0.0, 0), 'stone_white', (0.78, 0.74, 0.66), soft=0.0, k=0.5); p.wall((9.2, 0.06, 9.2), (0, -0.015, 0))
	for i in range(8):
		for j in range(8): p.box((0.985, 0.012, 0.985), (i - 3.5, 0.016, j - 3.5), 'marble' if (i + j) % 2 else 'slats', (0.96, 0.93, 0.86) if (i + j) % 2 else (0.085, 0.080, 0.080), soft=0.0, k=0.45, shift=(i * 0.37, j * 0.53))
	p.board('chess', (4.95, 1.18, 4.4), 0.72, 0.5, -90, thick=0.03, both=True); p.tube([(4.98, 0, 4.4), (4.98, 1.2, 4.4)], 0.03, 'iron', DARK, 6, solid=True)
@piece(110, 55)
def piano(p):		# nobody carried it to the third floor
	T, U = lin(0.20, 0.55, 0.62), lin(0.96, 0.56, 0.62); p.box((1.52, 1.24, 0.34), (0, 0.66, -0.16), 'planks_paint', T, soft=0.02, k=1.1); p.box((1.58, 0.05, 0.42), (0, 1.30, -0.15), 'planks_paint', U, soft=0.015, k=1.2); p.box((1.52, 0.10, 0.36), (0, 0.68, 0.19), 'planks_paint', T, soft=0.015, k=1.2); [p.box((0.09, 0.66, 0.09), (s * 0.70, 0.33, 0.30), 'slats', U, soft=0.012, k=1.2) for s in (-1, 1)]; [p.box((0.06, 0.18, 0.36), (s * 0.735, 0.80, 0.19), 'slats', U, soft=0.02, k=1.2) for s in (-1, 1)]
	p.sheet((-0.69, 0.735, 0.36), (1.38, 0, 0), (0, 0.012, -0.24), 'keys', (1, 1, 1), 0.35, (0, 0), (1, 1)); p.box((1.40, 0.02, 0.26), (0, 0.72, 0.235), 'plain', (0.8, 0.8, 0.76), soft=0.0); p.box((0.80, 0.30, 0.02), (0, 1.02, 0.07), 'slats', U, pitch=-12, soft=0.006, k=1.2); p.sheet((-0.22, 0.90, 0.095), (0.44, 0, 0), (0, 0.30, -0.06), 'notes', (0.95, 0.93, 0.85), 0.9, (0, 0), (0.5, 0.35)); [p.lathe([(0.10, 0), (0.12, 0.03), (0.02, 0.05), (0, 0.05)], (s * 0.5, 0.40, 0.012), 'plain', lin(0.98, 0.80, 0.26), 12, pitch=90) for s in (-1, 1)]
	[p.tube([(x, 0.05, 0.02), (x, 0.06, 0.20)], 0.022, 'brass', (1, 1, 1), 6) for x in (-0.08, 0.08)]; p.thing('stool_round', (0.05, 0, 0.86), 20, k=0.80, solid=True); p.thing('bloom_bowl', (-0.55, 1.32, -0.14), 0, k=1.0, tint=(0.6,) * 3, plain=1); p.thing('candles_a', (0.52, 1.32, -0.14), 40, k=0.5); p.thing('hat_fisher', (0.12, 1.325, -0.12), 70, k=0.9); p.board('play_piano', (0.98, 0.46, 0.05), 0.58, 0.41, -14, -14, thick=0.02, both=True); [p.tube([(0.98 + s * 0.24, 0, 0.12), (0.98 + s * 0.22, 0.66, 0.0)], 0.014, 'slats', OAK, 5) for s in (-1, 1)]; p.wall((1.56, 1.32, 0.40), (0, 0.66, -0.15)); p.wall((1.5, 0.78, 0.36), (0, 0.39, 0.19))
@piece(100, 50)
def busker(p):		# back in five minutes
	p.cloth([(-1.2, 0.014, 0.85), (1.2, 0.014, 0.85), (1.2, 0.02, -0.85), (-1.2, 0.02, -0.85)], 'rug', (1, 1, 1), 1.0, n=2, m=2, k=0.4, both=False); p.thing('boombox', (-0.75, 0.36, -0.45), 14, k=1.1); p.thing('crate', (-0.75, 0, -0.45), 8, solid=True); p.thing('stool_a', (0.15, 0, -0.42), 0, k=0.8, solid=True); p.thing('ukulele', (0.15, 0.71, -0.44), 24, -78, k=1.35); p.thing('hat_fisher', (0.35, 0.10, 0.45), 30, 180, k=1.25); d = p.dice; [p.lathe([(0.020, 0), (0.020, 0.005), (0, 0.005)], (0.35 + d.uniform(-0.17, 0.17), 0.02 + 0.03 * d.random(), 0.45 + d.uniform(-0.17, 0.17)), 'gold', (1, 1, 1), 8, pitch=d.uniform(-20, 20)) for _ in range(14)]; p.thing('megaphone', (0.92, 0.02, -0.38), 40, k=1.0); p.board('tuba', (0.95, 0.42, 0.42), 0.42, 0.60, -14, -12, thick=0.012); p.tube([(0.98, 0, 0.12), (0.95, 0.62, 0.36)], 0.012, 'slats', OAK, 5)
@piece(140, 60)
def doormat(p):		# at the end of the bridge. Somebody's mother insisted
	p.box((5.4, 0.045, 2.75), (0, 0.022, 0), 'hessian', (0.52, 0.34, 0.18), soft=0.01, k=0.5); p.print_('mat', (-2.6, 0.047, 1.3), (5.2, 0, 0), (0, 0, -2.6), (0.92, 0.88, 0.80), 1.0); d = p.dice; [p.box((0.018, 0.012, 0.16), (-2.68 + i * 0.076, 0.02, s * (1.44 + d.uniform(-0.02, 0.02))), 'rope', (0.62, 0.42, 0.24), yaw=d.uniform(-14, 14), soft=0.0) for i in range(71) for s in (-1, 1)]; p.wall((5.4, 0.045, 2.75), (0, 0.022, 0))
@piece(130, 65)
def booth_tours(p):		# tickets for the finest smell in the county
	T, U = lin(0.45, 0.58, 0.18), lin(0.98, 0.94, 0.78); p.box((1.9, 1.0, 1.6), (0, 0.55, 0), 'slats', T, soft=0.02, k=0.9, solid=True); p.box((2.0, 0.10, 1.7), (0, 0.05, 0), 'planks_worn', (0.7, 0.65, 0.6), soft=0.01); p.box((2.05, 0.06, 0.42), (0, 1.08, 0.74), 'planks_rough', (0.80, 0.62, 0.42), soft=0.01, k=1.0); [p.box((0.10, 1.35, 0.10), (sx * 0.90, 1.72, sz * 0.75), 'slats', U, soft=0.01, k=1.0, solid=True) for sx in (-1, 1) for sz in (-1, 1)]; p.box((1.9, 1.35, 0.05), (0, 1.72, -0.76), 'slats', T, soft=0.0, k=0.9)
	for s in range(8): a = -1.15 + s * 0.2875; [p.box((0.2875, 0.03, 1.20), (a + 0.14, 2.60, z * 0.52), 'canvas', lin(0.45, 0.30, 0.14) if s % 2 else U, pitch=z * 24, soft=0.0, k=1.0) for z in (-1, 1)]
	p.board('tours', (0, 2.28, 1.02), 2.1, 0.525, 0, -6, thick=0.05, frame=('gold', (0.9, 0.75, 0.4))); p.board('poo_tours', (-0.55, 0.56, 0.815), 0.50, 0.71, thick=0.01); p.board('royal_flush', (0.05, 0.56, 0.815), 0.50, 0.71, thick=0.01); p.board('stink_week', (0.62, 0.56, 0.815), 0.50, 0.71, thick=0.01); coil(p, -0.62, 1.11, 0.70, 0.17, 'poop'); p.thing('till', (0.45, 1.11, 0.62), 0, k=0.8) if os.path.exists(os.path.join(ITEMS, 'till.json')) else None; p.thing('lantern_oil', (0.05, 1.11, 0.74), 30, k=1.1); face(p, *coil(p, 0, 2.86, 0, 0.42, 'poop'), 3.27, 0.10, 0.062, 0.14); [p.light((x, 2.30, 0.72), 0.045) for x in (-0.7, 0, 0.7)]; p.wall((2.3, 0.9, 2.1), (0, 2.75, 0))

def posts_brick(p, xs, h, w=0.55, z=0.0): [(p.box((w, h, w), (x, h / 2, z), 'brick_red', (0.95, 0.88, 0.82), soft=0.012, k=0.8, solid=True), p.box((w + 0.12, 0.10, w + 0.12), (x, h + 0.05, z), 'sandstone', PALE, soft=0.02, k=0.7), p.ball((x, h + 0.24, z), 0.17, 'sandstone', PALE, 14, 10)) for x in xs]
@piece(320, 160)
def welcome_board(p):		# the first thing one reads on this side of the water
	posts_brick(p, (-3.0, 3.0), 3.5); p.board('welcome', (0, 2.25, 0.02), 5.2, 2.6, thick=0.10, frame=('gold', (0.95, 0.80, 0.45)), k=0.07, both=True); [p.box((5.5, 0.12, 0.14), (0, y, 0), 'slats', (0.36, 0.26, 0.18), soft=0.012) for y in (0.80, 3.70)]; p.box((5.3, 0.42, 0.62), (0, 0.21, 0.35), 'brick_red', (0.95, 0.88, 0.82), soft=0.012, k=0.8, solid=True); p.box((5.1, 0.03, 0.44), (0, 0.42, 0.35), 'earth', (0.5, 0.4, 0.3), soft=0.0); [p.thing(['bloom_ball', 'heather_a', 'bloom_ball', 'periwinkle_a'][i % 4], (-2.3 + i * 0.42, 0.40, 0.35 + 0.08 * (-1) ** i), i * 47, k=1.25, plain=1, tint=(0.60,) * 3 if i % 2 == 0 else None) for i in range(12)]; [p.thing('flood', (x, 0.42, 0.95), 180, 62, 0, 0.8) for x in (-1.5, 1.5)]; p.wall((5.2, 2.7, 0.14), (0, 2.25, 0)); bird(p, (-1.2, 3.77, 0), 20, 1.2, True); bird(p, (1.7, 3.77, 0), -30, 1.05)
@piece(320, 160)
def cheese_board(p):
	[p.box((0.22, 4.2, 0.22), (x, 2.1, 0), 'slats', (0.86, 0.80, 0.66), soft=0.012, k=0.8, solid=True) for x in (-2.0, 2.0)]; p.board('big_cheese', (0, 3.0, 0.0), 3.7, 1.85, thick=0.09, frame=('gold', (0.95, 0.80, 0.45)), k=0.06, both=True); [p.box((4.2, 0.10, 0.12), (0, y, 0), 'slats', (0.86, 0.80, 0.66), soft=0.012) for y in (1.96, 4.04)]; p.wall((3.8, 2.0, 0.14), (0, 3.0, 0)); p.string((-2.0, 4.3, 0), (2.0, 4.3, 0), 0.10, 10, bulbs=9)
@piece(140, 65)
def easels(p):		# the painters are at lunch
	for i, (x, z, yaw, what) in enumerate(((-1.55, 0.1, 14, 'mural_cat'), (0.0, -0.15, -4, 'mural_moon'), (1.5, 0.12, -18, 'mural_octopus'))):
		M = p.M; p.M = M @ mat((x, 0, z), yaw); [p.tube([(s * 0.38, 0, 0.22), (s * 0.07, 1.85, -0.10)], 0.020, 'slats', OAK, 6) for s in (-1, 1)]; p.tube([(0, 0, -0.55), (0, 1.75, -0.12)], 0.020, 'slats', OAK, 6); p.box((0.80, 0.045, 0.09), (0, 0.72, 0.12), 'slats', OAK, soft=0.006); p.board(what, (0, 1.17, 0.045), 0.84, 0.84, 0, -10, thick=0.03, back='canvas', btint=(0.9, 0.88, 0.8)); [p.ball((-0.28 + 0.14 * k, 0.765, 0.13), 0.030, 'plain', c, 8, 6, 0.8, 0.15) for k, c in enumerate((lin(0.86, 0.16, 0.14), lin(0.98, 0.72, 0.10), lin(0.12, 0.36, 0.72), lin(0.20, 0.55, 0.26)))]; p.wall((0.8, 1.5, 0.35), (0, 0.75, 0)); p.M = M
	p.thing('stool_a', (0.72, 0, 0.62), 20, k=0.75, solid=True); p.thing('bucket', (-0.75, 0, 0.55), 40, k=0.6); d = p.dice; [p.lathe([(d.uniform(0.03, 0.11), 0), (0, 0.001)], (d.uniform(-2, 2), 0.004 + i * 0.0002, d.uniform(0.1, 0.9)), 'plain', [lin(0.86, 0.16, 0.14), lin(0.98, 0.72, 0.10), lin(0.12, 0.36, 0.72), lin(0.20, 0.55, 0.26)][i % 4], 9, gloss=0.2) for i in range(26)]


# ---- on the sand: the same as on flat ground, but made for its slope; their fronts look down to the water --------------------------------------------------------------
def sandy(name, f, reach=130, shade=60):
	@piece(reach, shade, name)
	def g(p): p.slope = 0.30; f(p)
sandy('sand_beds', shore.beach_set_a); sandy('sand_towels', shore.beach_set_b); sandy('sand_volley', shore.volley); sandy('sand_surf', shore.surf_rack); sandy('sand_guard', shore.guard_chair, 170); sandy('sand_boat', shore.boat_row)
def _wind(p): shore.windbreak(p); p.cloth([(-1.2, 0.015, 1.5), (-0.3, 0.015, 1.5), (-0.3, 0.02, 0.35), (-1.2, 0.02, 0.35)], 'cloth', (0.95, 0.95, 0.95), CLOTH, (0, 0, 0, 0), 0, 3, 3); p.thing('basket_b', (0.55, 0, 0.62), 20); p.thing('cushion', (0.2, 0.06, 1.15), 70, k=0.55); p.thing('radio', (1.15, 0, 0.75), -20, k=0.8)
def _castles(p):		# a town of its own, with a mayor
	castle(p, (0, 0, 0), 1.55); castle(p, (-1.35, 0, 0.55), 0.95); castle(p, (1.25, 0, 0.45), 1.05); p.lathe([(2.35, 0.0), (2.2, 0.09), (2.05, 0.02)], (0, 0, 0.2), 'crumpled', (0.72, 0.52, 0.28), 30, k=0.8); p.thing('duck', (0.35, 0, 1.15), 15, k=1.2); p.thing('bucket', (-0.75, 0, 1.45), 10, k=0.5); p.wall((1.4, 0.75, 1.4), (0, 0.37, 0)); [p.wall((0.9, 0.5, 0.9), (x, 0.25, 0.5)) for x in (-1.35, 1.25)]
sandy('sand_wind', _wind); sandy('sand_castles', _castles)
@piece(180, 80)
def sand_hut(p):		# on legs, as the beach goes down under it; three steps to its door
	M = p.M; p.M = M @ mat((0, 0.42, 0)); shore.beach_hut(p); p.M = M; [p.box((0.12, 0.42 + 0.30 * z + 0.35, 0.12), (x, 0.42 - (0.42 + 0.30 * z + 0.35) / 2 + 0.02, z), 'planks_rough', OAK, soft=0.008, k=1.0) for x in (-0.95, 0, 0.95) for z in (-0.9, 0.3, 1.45)]; [p.box((1.0, 0.06, 0.30), (0.0, 0.30 - 0.24 * i, 1.98 + 0.28 * i), 'planks_rough', OAK, soft=0.006, k=1.0, solid=True) for i in range(4)]; [p.box((0.05, 0.12, 1.35), (x, 0.0, 2.35), 'planks_rough', OAK, pitch=40, soft=0.004) for x in (-0.45, 0.45)]

@piece(260, 130)
def flood_mast(p):		# for whoever works at night
	p.lathe([(0.34, 0), (0.34, 0.30), (0.26, 0.36), (0, 0.36)], (0, 0, 0), 'concrete', (0.86, 0.85, 0.82), 16, k=0.8); p.drum((0, 0.18, 0), 0.34, 0.36); p.lathe([(0.10, 0.36), (0.085, 3.6), (0.065, 7.4), (0.0, 7.45)], (0, 0, 0), 'iron', (0.42, 0.44, 0.46), 12); p.drum((0, 3.9, 0), 0.09, 7.2); p.box((1.7, 0.09, 0.09), (0, 7.25, 0), 'iron', (0.42, 0.44, 0.46), soft=0.01); [p.box((0.44, 0.34, 0.20), (x, 7.12, 0.16), 'paint', (0.20, 0.22, 0.23), pitch=38, soft=0.03) for x in (-0.62, 0.0, 0.62)]; [p.box((0.36, 0.26, 0.02), (x, 7.12 - 0.105 * S(38), 0.16 + 0.105 * C(38)), 'glow_white', (1.0, 0.95, 0.82), pitch=38, soft=0.004, gloss=GLOW + 0.9) for x in (-0.62, 0.0, 0.62)]
	p.box((0.34, 0.46, 0.16), (0, 1.35, 0.14), 'paint', (0.30, 0.36, 0.33), soft=0.012); p.board('sign_dont', (0, 1.36, 0.226), 0.26, 0.182, thick=0.004); [p.tube([(-0.16, y, 0.05), (0.16, y, 0.05)], 0.012, 'iron', (0.42, 0.44, 0.46), 5) for y in np.arange(2.2, 7.0, 0.42)]; bird(p, (0.3, 7.29, 0), 40, 1.2, True)


# ---- the harbour ---------------------------------------------------------------------------------------------------------------------------------------------
@piece(280, 140, rays=10)
def boathouse(p):		# one can walk in. The boat cannot get out: they built it first
	W, L, H, R = 7.0, 9.0, 3.4, 2.0; T, U = lin(0.62, 0.22, 0.16), lin(0.92, 0.88, 0.78); p.box((W + 0.3, 0.10, L + 0.3), (0, 0.0, 0), 'concrete', (0.66, 0.64, 0.60), soft=0.0, k=0.4, solid=True)
	for s in (-1, 1):
		p.box((0.14, H, L), (s * W / 2, H / 2, 0), 'slats', T, soft=0.0, k=0.55, turn=True, solid=True); [p.box((0.20, H, 0.20), (s * W / 2, H / 2, z), 'slats', U, soft=0.012, k=0.8) for z in (-L / 2, -L / 6, L / 6, L / 2)]; a = math.degrees(math.atan2(R, W / 2)); l = math.hypot(R, W / 2) + 0.45; p.box((l, 0.07, L + 0.9), (s * (W / 4 + 0.14), H + R / 2 - 0.02, 0), 'iron_corr', (0.50, 0.47, 0.44), roll=-s * a, soft=0.0, k=0.4, solid=True)
		p.box((1.2, 0.9, 0.05), (s * (W / 2 + 0.08), 1.9, -0.0), 'glass', (0.30, 0.42, 0.45), yaw=90, soft=0.0); [p.box((1.36, 0.09, 0.09), (s * (W / 2 + 0.09), y, 0), 'slats', U, yaw=90, soft=0.01) for y in (1.42, 2.38)]; p.thing('lifebuoy', (s * (W / 2 + 0.10), 1.4, 2.9), s * 90, k=1.1)
	door = 3.5; [p.box(((W - door) / 2, H, 0.14), (s * (door / 2 + (W - door) / 4), H / 2, L / 2), 'slats', T, soft=0.0, k=0.55, solid=True) for s in (-1, 1)]; p.box((W, H, 0.14), (0, H / 2, -L / 2), 'slats', T, soft=0.0, k=0.55, solid=True)
	for z, n in ((L / 2, 1), (-L / 2, -1)):		# gables
		for f in (1, -1): g = Geo(); g.put([(-W / 2, H, z + f * n * 0.07), (W / 2, H, z + f * n * 0.07), (0, H + R, z + f * n * 0.07)], np.tile([0, 0, 1.0 * f * n], (3, 1)), [(-2, -H * 0.55), (2, -H * 0.55), (0, -(H + R) * 0.55)], [[0, 1, 2]] if f * n > 0 else [[0, 2, 1]], P['slats'], T, 1.0); p.add(g)
		p.wall((W * 0.5, R * 0.6, 0.14), (0, H + R * 0.3, z))
	[p.box((door / 2, 3.1, 0.08), (s * (door / 2 + (door / 4) * C(68)), 1.55, L / 2 + 0.10 + (door / 4) * S(68)), 'planks_rough', lin(0.30, 0.48, 0.50), yaw=-s * 68, soft=0.01, k=0.8, solid=True) for s in (-1, 1)]; p.box((door + 0.3, 0.2, 0.22), (0, 3.22, L / 2 + 0.02), 'slats', U, soft=0.012); p.board('boathouse', (0, 4.02, L / 2 + 0.12), 3.6, 0.9, thick=0.05, frame=('slats', U), k=0.06); p.thing('lamp_cage', (0, 3.36, L / 2 + 0.26), 0, k=0.6); p.light((0, 3.30, L / 2 + 0.42), 0.06)
	M = p.M; p.M = M @ mat((-0.6, 1.0, -0.9), 90, 0, 6); hull(p, 4.6, 1.7, 0.72, lin(0.30, 0.55, 0.66)); p.M = M; [p.box((1.6, 0.14, 0.14), (-0.6, 0.86, z), 'planks_rough', OAK, soft=0.01) for z in (-2.2, 0.4)]; [p.tube([(-0.6 + s * 0.7, 0.05, z + e * 0.3), (-0.6 + s * 0.6, 0.86, z)], 0.045, 'slats', OAK, 6) for s in (-1, 1) for e in (-1, 1) for z in (-2.2, 0.4)]; p.wall((1.7, 1.7, 4.4), (-0.6, 0.85, -0.9))
	p.thing('long_table', (2.75, 0.05, -2.4), 90, k=1.0, solid=True); p.thing('tool_chest', (2.8, 1.0, -2.9), -90); p.thing('toolbox', (2.75, 1.0, -1.9), -70); p.thing('lantern_oil', (2.95, 1.0, -2.3), 0); p.thing('shelf_worn', (2.9, 0.05, 1.0), -90, solid=True); p.thing('barrel_a', (2.8, 0.05, 2.6), 0, solid=True); netheap(p, (-2.5, 0.05, 2.6), 0.8, 0.45); p.thing('ladder_b', (2.75, 0.05, -0.4), -90) ; [p.tube([(-3.30, 0.1 + 0.02 * i, -3.2 + 0.22 * i), (-3.22, 3.0, -3.1 + 0.2 * i)], 0.022, 'slats', (0.75, 0.56, 0.36), 6) for i in range(5)]; p.board('sign_paint', (-1.45, 1.35, -0.2), 0.6, 0.42, -90, thick=0.01); [p.tube([(0, H + R - 0.35, z), (0, 2.95, z)], 0.008, 'plain', TAR, 4) for z in (-2, 1.6)]; [p.thing('lamp_factory', (0, 2.35, z), 0, k=0.55) for z in (-2, 1.6)]; [p.light((0, 2.42, z), 0.09) for z in (-2, 1.6)]
@piece(280, 140, rays=10)
def fish_hall(p):		# a roof on iron legs; below it everything that swam yesterday
	W, D, H = 13.0, 7.0, 3.3; I = lin(0.14, 0.34, 0.30); p.box((W, 0.08, D), (0, 0.0, 0), 'tiles_long', (0.72, 0.74, 0.72), soft=0.0, k=0.5, solid=True)
	for i in range(4):
		x = -W / 2 + 0.7 + i * (W - 1.4) / 3
		for s in (-1, 1): p.lathe([(0.20, 0), (0.20, 0.16), (0.11, 0.26), (0.085, H - 0.3), (0.16, H - 0.12), (0.16, H)], (x, 0.03, s * (D / 2 - 0.5)), 'iron', I, 14); p.drum((x, H / 2, s * (D / 2 - 0.5)), 0.12, H); [p.tube([(x, H - 0.75, s * (D / 2 - 0.5)), (x + e * 0.32, H - 0.30, s * (D / 2 - 0.5)), (x + e * 0.75, H - 0.04, s * (D / 2 - 0.5))], 0.028, 'iron', I, 6) for e in (-1, 1)]
		p.tube([(x, H, -D / 2 + 0.4), (x, H + 1.5, 0), (x, H, D / 2 - 0.4)], 0.05, 'iron', I, 6); p.tube([(x, H, -D / 2 + 0.4), (x, H, D / 2 - 0.4)], 0.032, 'iron', I, 6)
	for s in (-1, 1): p.box((W, 0.22, 0.14), (0, H + 0.02, s * (D / 2 - 0.5)), 'iron', I, soft=0.01); a = math.degrees(math.atan2(1.5, D / 2)); l = math.hypot(1.5, D / 2) + 0.5; p.box((W + 0.7, 0.07, l), (0, H + 0.80, s * (D / 4 + 0.12)), 'iron_corr', (0.42, 0.50, 0.48), pitch=s * a, soft=0.0, k=0.45, solid=True); n = 26; [p.box((0.30, 0.36, 0.02), (-W / 2 + 0.25 + i * (W - 0.5) / (n - 1), H - 0.22, s * (D / 2 + 0.36)), 'canvas', lin(0.18, 0.52, 0.60) if i % 2 else (0.93, 0.91, 0.84), soft=0.0) for i in range(n)]; p.tube([(-W / 2, H - 0.04, s * (D / 2 + 0.36)), (W / 2, H - 0.04, s * (D / 2 + 0.36))], 0.02, 'iron', I, 5)
	for s in (-1, 1): p.board('fish_hall', (0, H + 0.42, s * (D / 2 + 0.42)), 4.4, 1.1, 90 - s * 90, thick=0.05, frame=('gold', (0.9, 0.75, 0.4)), k=0.05); p.board('fish_hall', (s * (W / 2 + 0.38), H + 0.72, 0), 2.8, 0.7, s * 90, thick=0.05, frame=('gold', (0.9, 0.75, 0.4)))
	d = p.dice; tones = [(0.75, 0.80, 0.85), (0.85, 0.62, 0.55), (0.55, 0.68, 0.78), (0.90, 0.86, 0.70)]
	for x in (-3.9, 0.0, 3.9):		# three slabs of ice, seen from both sides
		p.box((2.9, 0.78, 1.5), (x, 0.42, 0), 'tiles_wall', (0.86, 0.90, 0.90), soft=0.02, k=0.7, solid=True); [p.box((2.9, 0.06, 0.95), (x, 0.92, s * 0.42), 'ice', (0.92, 0.96, 1.0), pitch=s * 14, soft=0.01, k=1.0) for s in (-1, 1)]
		for s in (-1, 1): [fish(p, (x - 1.15 + 0.46 * i, 1.05 - 0.115 * r, s * (0.25 + 0.36 * r)), d.uniform(0.34, 0.46), tones[int(d.integers(4))], 90 + s * 12 + d.uniform(-10, 10)) for i in range(6) for r in range(2)]
		p.board('card_fish', (x + 0.9, 1.26, 0.05), 0.30, 0.18, 0, thick=0.006, both=True); p.tube([(x, H + 1.1, 0), (x, 2.75, 0)], 0.008, 'plain', TAR, 4); p.lathe([(0.07, 0.17), (0.33, -0.01), (0.34, 0.0), (0.08, 0.20), (0.03, 0.22)], (x, 2.55, 0), 'paint', (0.86, 0.86, 0.82), 18); p.light((x, 2.60, 0), 0.10)
	[p.thing('crate', (-W / 2 + 1.0 + 0.1 * i, 0.04 + 0.35 * i, -D / 2 + 1.3), 8 * i, solid=True) for i in range(3)]; p.thing('barrel_a', (W / 2 - 1.1, 0.04, D / 2 - 1.3), 0, solid=True); p.thing('basket_b', (W / 2 - 1.6, 0.04, -D / 2 + 1.2), 30, k=1.5); p.thing('bucket', (-1.9, 0.04, 1.4), 20); p.thing('broom', (1.95, 0.04, 0.95), 0, -8); p.thing('trolley', (2.0, 0.04, -1.5), 140); [p.lathe([(d.uniform(0.15, 0.4), 0), (0, 0.001)], (d.uniform(-5, 5), 0.045, d.uniform(-2.6, 2.6)), 'water', (0.55, 0.60, 0.62), 12, gloss=0.05) for _ in range(7)]
def cargo(name, n, tint, seed):
	@piece(130, 65, name)
	def f(p):		# under a cloth, tied down. Nobody asks
		d = np.random.default_rng(seed); W, D, H = 2.6, 1.7, 1.5; [pallet(p, (x, 0, 0), 0) for x in (-0.65, 0.65)]; step = [d.uniform(-0.22, 0.0) for _ in range(3)]; h = lambda x, z: H + step[min(int((x / W + 0.5) * 3), 2)] - 0.05 * abs(math.sin(9 * x + seed)) * abs(math.cos(7 * z)) - 0.10 * (max(abs(x) / (W / 2), abs(z) / (D / 2)) ** 16); X_, Z_ = [np.unique(np.concatenate([np.linspace(-1, 1, k), [-0.82, 0.82, -0.86, 0.86]])) for k in (25, 19)]
		def at_(u, v): e = max(abs(u), abs(v)); q = min(e / 0.82, 1); s = 1 + 0.10 * max(e - 0.82, 0) / 0.18; x, z = u / max(e, 1e-6) * q * W / 2 * s if e > 0 else 0, v / max(e, 1e-6) * q * D / 2 * s if e > 0 else 0; y = 0.15 + h(x / s, z / s) * (1 if e <= 0.82 else max(1 - (e - 0.82) / 0.18, 0) * 0.93); w = max(e - 0.82, 0) / 0.18 * 0.055; return (x + w * math.sin(23 * v + seed), y, z + w * math.sin(27 * u))
		p.add(sheet(np.array([[at_(u, v) for u in X_] for v in Z_]), P['canvas'], tint, 0.42, k=0.7, both=True, thick=0.01)); [p.tube([at_(u, v) for u, v in L], 0.013, 'rope', (0.95, 0.85, 0.65), 5) for L in ([(-0.4, v) for v in np.linspace(-1, 1, 15)], [(0.4, v) for v in np.linspace(-1, 1, 15)], [(u, 0.0) for u in np.linspace(-1, 1, 17)])]; p.wall((W * 0.96, H, D * 0.96), (0, H / 2 + 0.12, 0)); carton(p, (W / 2 + 0.35, 0, 0.35), (0.5, 0.36, 0.42), 24, False) if n else p.thing('barrel_a', (W / 2 + 0.55, 0, 0.2), 0, solid=True)
cargo('cargo_a', 1, lin(0.16, 0.50, 0.38), 3); cargo('cargo_b', 0, lin(0.86, 0.46, 0.16), 8); cargo('cargo_c', 1, lin(0.20, 0.42, 0.74), 15)
@piece(170, 80)
def crates_high(p): d = p.dice; [p.thing('crate', (-0.85 + 0.86 * i + d.uniform(-0.03, 0.03), 0.35 * l, -0.22 + 0.45 * j + d.uniform(-0.02, 0.02)), d.uniform(-5, 5) + 180 * (l % 2), plain=1) for l in range(5) for i in range(3) for j in range(2) if (l * 7 + i * 3 + j) % 11 > l * 1.4 - 0.5]; p.wall((2.55, 1.3, 0.9), (0, 0.65, 0)); p.thing('lifebuoy', (1.15, 0, 0.62), 0, -12); p.thing('basket_c', (-1.0, 0, 0.75), 20, k=1.2)
@piece(320, 150)
def marker(p): p.thing('sea_marker', (0, 0, 0), 0, k=0.62, solid=False); p.drum((0, 0.7, 0), 0.85, 1.4); p.drum((0, 2.6, 0), 0.4, 2.6)
@piece(160, 80)
def nets_dry(p):		# they have been out all night
	[p.tube([(x, 0, 0), (x, 2.3, 0)], 0.05, 'slats', (0.62, 0.48, 0.36), 7, solid=True) for x in (-2.2, 0, 2.2)]; p.tube([(-2.4, 2.25, 0), (2.4, 2.25, 0)], 0.035, 'slats', (0.62, 0.48, 0.36), 6)
	for x, w, t in ((-1.15, 1.9, (0.36, 0.44, 0.34)), (1.1, 1.8, (0.62, 0.42, 0.26))): u = np.linspace(-1, 1, 9); v = np.linspace(0, 1, 8); p.add(sheet(np.array([[(x + a * w / 2 * (1 - 0.12 * b), 2.27 - b * (1.75 + 0.2 * math.cos(a * 3)), 0.10 * math.sin(a * 5 + b * 4) * b + 0.05) for a in u] for b in v]), P['net'], t, 1.0, k=1.2, both=True, thick=0.004)); [p.ball((x + a * w / 2, 0.42 + 0.1 * math.cos(a * 3), 0.05), 0.045, 'plain', lin(0.90, 0.48, 0.14), 7, 5) for a in (-0.9, -0.45, 0, 0.45, 0.9)]
@piece(150, 70)
def books_quay(p):		# green boxes on the wall of the quay, as in other old towns with a river and too many books
	T = lin(0.14, 0.34, 0.24); W = 2.3; [p.box((0.10, 0.82, 0.10), (sx * 1.0, 0.41, sz * 0.26), 'slats', T, soft=0.01, k=1.0) for sx in (-1, 1) for sz in (-1, 1)]; p.box((W, 0.07, 0.86), (0, 0.80, 0), 'slats', T, soft=0.01, k=1.0); [p.box((W, 0.24, 0.04), (0, 0.94, s * 0.41), 'slats', T, soft=0.006, k=1.0) for s in (-1, 1)]; [p.box((0.04, 0.24, 0.84), (s * W / 2, 0.94, 0), 'slats', T, soft=0.006, k=1.0, turn=True) for s in (-1, 1)]; p.box((W + 0.1, 0.05, 0.95), (0, 1.66, -0.62), 'slats', T, pitch=-62, soft=0.008, k=1.0); p.board('quay_books', (0, 1.52, -0.50), 1.9, 0.475, 0, -30, thick=0.02); [p.tube([(s * 1.08, 1.0, -0.2), (s * 1.08, 1.5, -0.62)], 0.014, 'iron', DARK, 5) for s in (-1, 1)]; d = p.dice
	for r in range(2):
		for i in range(8): p.thing(['books_a', 'books_b'][int(d.integers(2))], (-0.98 + 0.28 * i, 0.86 + 0.08 * r, -0.22 + 0.36 * r - 0.0), d.uniform(-8, 8), k=1.0, plain=1)
	p.thing('postcards', (0.62, 0.84, 0.44), 0, -12, k=0.55); p.wall((W, 1.05, 0.9), (0, 0.52, 0)); p.thing('stool_a', (1.55, 0, 0.35), 20, k=0.8, solid=True); p.thing('teacup', (1.55, 0.70, 0.35), 0, k=1.0) if os.path.exists(os.path.join(ITEMS, 'teacup.json')) else None


# ---- the skate ground, the open-air pictures ----------------------------------------------------------------------------------------------------------------------
@piece(160, 80)
def skate_quarter(p):
	W, H, R, D = 4.2, 1.45, 1.9, 1.15; a = np.linspace(0, math.acos(1 - H / R), 11); z = R * np.sin(a[-1]) - R * np.sin(a); prof = [(D / 2 + float(q), float(R * (1 - math.cos(u)))) for q, u in zip(z, a)]; T = lin(0.86, 0.66, 0.42)
	p.add(sheet(np.array([[(x, y + 0.012, zz) for x in np.linspace(-W / 2, W / 2, 5)] for zz, y in prof][::-1]), P['planks_rough'], T, 0.55, k=0.6, both=True, thick=0.02)); p.box((W, 0.06, D), (0, H - 0.02, 0), 'planks_rough', T, soft=0.004, k=0.6); p.tube([(-W / 2, H + 0.02, D / 2), (W / 2, H + 0.02, D / 2)], 0.035, 'chrome', (0.8, 0.8, 0.8), 8)
	for s in (-1, 1): q = np.array([(s * W / 2, y, zz) for zz, y in prof] + [(s * W / 2, H, -D / 2), (s * W / 2, 0, -D / 2)]); g = Geo(); c = q.mean(0); m = len(q); g.put(np.vstack([[(s * W / 2, 0.0, D / 2)], q]), np.tile([1.0 * s, 0, 0], (m + 1, 1)), np.vstack([[(s * W / 2, 0.0, D / 2)], q])[:, [2, 1]] * 0.6, [([0, i, i + 1] if s < 0 else [0, i + 1, i]) for i in range(1, m)], P['planks_paint'], lin(0.24, 0.52, 0.62) if s > 0 else lin(0.90, 0.40, 0.46), 0.8); g2 = g.copy(); g2.n = -g2.n; g2.t = g2.t[:, ::-1]; g.add(g2); p.add(g)
	p.box((W, H, 0.05), (0, H / 2, -D / 2), 'planks_paint', lin(0.98, 0.76, 0.28), soft=0.0, k=0.6); p.wall((W, H, D), (0, H / 2 - 0.02, 0)); [p.wall((W, 0.10, math.hypot(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1]) + 0.04), (0, (prof[i][1] + prof[i + 1][1]) / 2 - 0.05, (prof[i][0] + prof[i + 1][0]) / 2), 0, math.degrees(math.atan2(prof[i + 1][1] - prof[i][1], prof[i][0] - prof[i + 1][0]))) for i in range(len(prof) - 1)]; [p.tube([(x, H, -D / 2 + 0.05), (x, H + 0.95, -D / 2 + 0.05)], 0.022, 'iron', DARK, 6, solid=True) for x in np.linspace(-W / 2 + 0.05, W / 2 - 0.05, 4)]; p.tube([(-W / 2 + 0.05, H + 0.95, -D / 2 + 0.05), (W / 2 - 0.05, H + 0.95, -D / 2 + 0.05)], 0.025, 'iron', DARK, 6); p.board('skate', (0, H * 0.5, -D / 2 - 0.05), 1.3, 0.91, 180, thick=0.01); p.board('heist', (-1.4, H * 0.5, -D / 2 - 0.04), 0.6, 0.86, 180, 0, 4, thick=0.005); p.board('robot_disco', (1.4, H * 0.5, -D / 2 - 0.04), 0.6, 0.86, 180, 0, -5, thick=0.005)
@piece(130, 65)
def skate_box(p): T = lin(0.86, 0.66, 0.42); p.box((1.6, 0.42, 1.8), (0, 0.21, 0), 'planks_rough', T, soft=0.006, k=0.6, solid=True); [p.box((1.55, 0.05, 1.8), (s * 1.50, 0.185, 0), 'planks_rough', T, roll=-s * 15.6, soft=0.0, k=0.6, solid=True) for s in (-1, 1)]; [p.box((1.6, 0.40, 0.02), (0, 0.2, s * 0.905), 'planks_paint', lin(0.40, 0.30, 0.60), soft=0.0, k=0.7) for s in (-1, 1)]; p.box((1.6, 0.05, 0.06), (0, 0.44, 0.88), 'chrome', (0.8, 0.8, 0.8), soft=0.006); p.tube([(-1.5, 0.05, 0), (-0.7, 0.85, 0), (0.7, 0.85, 0), (1.5, 0.05, 0)], 0.028, 'iron', lin(0.95, 0.72, 0.15), 8); p.wall((1.4, 0.06, 0.07), (0, 0.85, 0)); p.board('sign_toes', (0, 0.22, 0.925), 0.5, 0.35, thick=0.006)
@piece(110, 55)
def skate_rail(p): p.tube([(-1.7, 0.42, 0), (1.7, 0.42, 0)], 0.035, 'iron', lin(0.90, 0.30, 0.22), 8); [p.tube([(x, 0, 0), (x, 0.42, 0)], 0.03, 'iron', DARK, 6) for x in (-1.35, 1.35)]; [p.box((0.3, 0.02, 0.3), (x, 0.01, 0), 'iron', DARK, soft=0.003) for x in (-1.35, 1.35)]; p.wall((3.4, 0.08, 0.08), (0, 0.42, 0)); cone(p, 2.2, 0.3, 20)
@piece(320, 150)
def screen_open(p):		# pictures in the open. Bring your own sofa
	W, H = 7.2, 3.6; [p.box((0.24, 5.6, 0.24), (s * (W / 2 + 0.16), 2.8, 0), 'slats', (0.36, 0.26, 0.18), soft=0.012, k=0.8, solid=True) for s in (-1, 1)]; [p.box((W + 0.6, 0.22, 0.20), (0, y, 0), 'slats', (0.36, 0.26, 0.18), soft=0.012, k=0.8) for y in (1.46, 5.38)]; p.box((W, H + 0.08, 0.06), (0, 1.58 + H / 2, 0.0), 'canvas', (0.80, 0.77, 0.70), soft=0.0); p.print_('screen', (-2.82, 1.98, 0.045), (5.64, 0, 0), (0, 2.82, 0), (0.95, 0.95, 0.95), GLOW + 0.12); p.wall((W, H, 0.16), (0, 1.58 + H / 2, 0))
	[p.tube([(s * (W / 2 + 0.16), 4.4, -0.05), (s * (W / 2 + 0.16), 0.05, -2.2)], 0.06, 'slats', (0.36, 0.26, 0.18), 7) for s in (-1, 1)]; [p.box((0.6, 0.3, 0.6), (s * (W / 2 + 0.16), 0.15, z), 'concrete', (0.7, 0.68, 0.64), soft=0.03, solid=True) for s in (-1, 1) for z in (0, -2.2)]; [p.cloth([(s * (W / 2 + 0.05), 1.3, 0.16), (s * (W / 2 - 0.55), 1.3, 0.22), (s * (W / 2 - 0.78), 5.3, 0.18), (s * (W / 2 + 0.05), 5.3, 0.16)], 'velvet', lin(0.62, 0.10, 0.12), FLAG, (0.2, 0.2, 0, 0), 0.0, 8, 5, 0.6) for s in (-1, 1)]; p.string((-W / 2, 5.72, 0.1), (W / 2, 5.72, 0.1), 0.12, 14, bulbs=15)
@piece(110, 55)
def projector_stand(p): p.thing('crate', (0, 0, 0), 0, solid=True); p.thing('crate', (0.02, 0.35, 0.0), 90, solid=True); p.thing('projector', (0, 0.70, 0), 180, k=1.25); p.thing('basket_b', (0.75, 0, 0.1), 20); d = p.dice; [p.ball((0.75 + d.uniform(-0.2, 0.2), 0.20 + 0.05 * d.random(), 0.1 + d.uniform(-0.15, 0.15)), 0.028, 'candy', (0.98, 0.94, 0.78), 6, 5) for _ in range(40)]; p.board('burp', (-0.72, 0.42, 0.2), 0.42, 0.60, 12, -10, thick=0.012)


# ---- gardens -------------------------------------------------------------------------------------------------------------------------------------------------------
def patch(name, kind):
	@piece(100, 50, name)
	def f(p):
		W, D = 3.2, 1.3; [p.box((W + 0.08, 0.34, 0.05), (0, 0.17, s * D / 2), 'planks_worn', (0.72, 0.58, 0.44), soft=0.006, k=0.8) for s in (-1, 1)]; [p.box((0.05, 0.34, D), (s * W / 2, 0.17, 0), 'planks_worn', (0.72, 0.58, 0.44), soft=0.006, k=0.8, turn=True) for s in (-1, 1)]; p.box((W, 0.02, D), (0, 0.27, 0), 'earth', (0.55, 0.42, 0.32), soft=0.0, k=0.8); p.wall((W + 0.1, 0.34, D + 0.1), (0, 0.17, 0)); d = p.dice; mid = lambda i, j, n, m: (-W / 2 + (i + 0.5) * W / n + d.uniform(-0.05, 0.05), 0.27, -D / 2 + (j + 0.5) * D / m + d.uniform(-0.04, 0.04))
		if kind == 0:
			for i in range(6):
				for j in range(2): x, y, z = mid(i, j, 6, 2); r = d.uniform(0.15, 0.21); p.ball((x, y + r * 0.75, z), r, 'cabbage', (1, 1, 1), 14, 9, 0.85, 0.6); [p.thing('calathea_b', (x, y - 0.02, z), a, k=0.45, plain=1, tint=(0.75, 1.0, 0.7)) for a in (int(d.integers(360)),)]
			p.board('cabbages', (W / 2 - 0.2, 0.78, 0), 0.52, 0.36, 8, -6, thick=0.015, both=True); p.tube([(W / 2 - 0.2, 0.2, -0.02), (W / 2 - 0.2, 0.9, -0.03)], 0.018, 'slats', OAK, 5)
		elif kind == 1:
			for i in range(4): x, y, z = mid(i, 0, 4, 1); r = d.uniform(0.20, 0.32); p.ball((x, y + r * 0.72, z + d.uniform(-0.2, 0.2)), r, 'pumpkin', (1, 1, 1), 18, 10, 0.78, 0.6); p.tube([(x, y + r * 1.4, z), (x + 0.03, y + r * 1.4 + 0.12, z + 0.02)], 0.025, 'moss', (0.7, 0.7, 0.4), 6)
			[p.thing('shrub_c', (x, 0.22, z), d.uniform(0, 360), k=0.52, plain=1) for x, z in ((-1.3, 0.3), (-0.4, -0.4), (0.5, 0.35), (1.3, -0.3))]
		else:
			[p.thing(['weed_b', 'dandelion_a', 'nettle', 'empodium_a', 'gazania_a'][i % 5], mid(i, j, 9, 3), d.uniform(0, 360), k=d.uniform(1.6, 2.4), plain=1) for i in range(9) for j in range(3)]; [p.thing(['calathea_a', 'heather_b', 'plant_small'][i % 3], (-1.35 + i * 0.54, 0.24, -0.38 + 0.1 * (i % 2)), i * 70, k=0.7, plain=1) for i in range(6)]; [p.thing('can_water', (W / 2 + 0.35, 0, 0.2), 60, k=1.3)]
patch('veg_cabbage', 0); patch('veg_pumpkin', 1); patch('veg_herbs', 2)
@piece(130, 65)
def scarecrow(p):		# Nigel. The birds like him very much
	p.tube([(0, 0, 0), (0, 1.95, 0)], 0.035, 'slats', OAK, 7); p.tube([(-0.85, 1.38, 0), (0.85, 1.42, 0)], 0.028, 'slats', OAK, 6); T = lin(0.78, 0.26, 0.20); p.lathe([(0.20, 0), (0.27, 0.10), (0.24, 0.50), (0.15, 0.66), (0.08, 0.70)], (0, 0.82, 0), 'gingham', (1.0, 0.45, 0.40), 14, k=1.6); [p.tube([(s * 0.14, 1.40, 0), (s * 0.45, 1.41, 0.01), (s * 0.74, 1.40, 0)], np.array([0.11, 0.095, 0.10]), 'gingham', (1.0, 0.45, 0.40), 9, k=1.6) for s in (-1, 1)]; d = p.dice
	[p.tube([(s * 0.74, 1.40, 0), (s * (0.92 + d.uniform(-0.03, 0.05)), 1.40 + d.uniform(-0.10, 0.10), d.uniform(-0.09, 0.09))], 0.007, 'straw', (1, 1, 1), 4) for s in (-1, 1) for _ in range(9)]; [p.tube([(s * 0.10, 0.88, 0), (s * 0.13, 0.55, 0.02), (s * 0.14, 0.22, 0.0)], np.array([0.12, 0.10, 0.09]), 'knit', lin(0.24, 0.34, 0.52), 9) for s in (-1, 1)]; p.ball((0, 1.76, 0.0), 0.19, 'hessian', (0.95, 0.80, 0.58), 16, 11, 1.08); [p.ball((s * 0.07, 1.80, 0.165), 0.028, 'plain', TAR, 8, 6) for s in (-1, 1)]; p.lathe([(0.030, 0), (0, 0.16)], (0, 1.74, 0.18), 'plain', lin(0.95, 0.50, 0.12), 8, pitch=86); p.tube([(0.09 * math.sin(u), 1.665 - 0.035 * math.cos(u), 0.165) for u in np.linspace(-1.1, 1.1, 7)], 0.008, 'plain', TAR, 5); p.lathe([(0.36, 0), (0.35, 0.02), (0.18, 0.05), (0.15, 0.22), (0.04, 0.26), (0, 0.26)], (0.01, 1.89, -0.01), 'straw', (0.95, 0.85, 0.6), 18, roll=-7); p.board('nigel', (0, 1.16, 0.262), 0.40, 0.28, 0, -4, 3, thick=0.01); p.drum((0, 1.0, 0), 0.2, 2.0); bird(p, (0.62, 1.44, 0), 100, 0.9); bird(p, (0.02, 2.13, -0.02), -20, 0.9); bird(p, (-0.50, 1.43, 0), 200, 0.85, True)
def bird(p, at, yaw=0, k=1.0, gull=False, down=False):
	"""A pigeon, or a gull. It has seen you eat."""
	M = p.M; p.M = M @ mat(at, yaw, 0, 0, k); B, W_, L_ = ((0.80, 0.80, 0.78), (0.40, 0.43, 0.46), lin(0.98, 0.72, 0.12)) if gull else (lin(0.52, 0.55, 0.62), lin(0.40, 0.43, 0.50), lin(0.88, 0.42, 0.36)); F = 'plain' if gull else 'feather'; t = np.linspace(0, 1, 9); r = 0.080 * np.sin(np.pi * np.clip(t * 0.9 + 0.06, 0, 1)) ** 0.7; q = np.stack([t * 0, 0.145 + 0.03 * t, -0.17 + 0.30 * t], 1); p.add(tube(q, r, 11, P[F], B, 0.8, 2.5)); n = 0.065 if down else 0.255; f = 0.185 if down else 0.118
	p.tube([(0, 0.150, 0.060), (0, 0.178, 0.098), (0, (0.178 + n) / 2, (0.098 + f) / 2 + (0.03 if down else 0.012)), (0, n, f)], np.array([0.066, 0.055, 0.040, 0.034]), F, B if gull else lin(0.24, 0.42, 0.40), 9); p.ball((0, n + 0.012, f + 0.005), 0.040, F, B if gull else lin(0.34, 0.38, 0.46), 10, 8); p.lathe([(0.013, 0), (0, 0.055)], (0, n + 0.008, f + 0.036), 'plain', L_ if gull else (0.20, 0.18, 0.18), 6, pitch=90 + (55 if down else 6)); [p.ball((s * 0.031, n + 0.02, f + 0.020), 0.0085, 'plain', lin(0.95, 0.45, 0.10) if not gull else (0.01, 0.01, 0.01), 6, 5, gloss=0.2) for s in (-1, 1)]
	for s in (-1, 1): p.add(ball(0.085, P[F], W_, 0.8, 2.0, 7, 10), mat((s * 0.062, 0.168, -0.035), s * 4, 8, s * -8, (0.34, 0.62, 1.55))); gull and p.add(ball(0.040, P[F], (0.035, 0.036, 0.04), 0.8, 2.0, 6, 8), mat((s * 0.046, 0.158, -0.168), s * 10, 8, s * -8, (0.34, 0.42, 1.55))); p.tube([(s * 0.03, 0.10, 0.0), (s * 0.032, 0.008, 0.012)], 0.006, 'plain', L_, 5); p.box((0.035, 0.006, 0.045), (s * 0.032, 0.004, 0.022), 'plain', L_, soft=0.0)
	p.box((0.062, 0.010, 0.13), (0, 0.158, -0.215), F, B if gull else W_, pitch=-6, soft=0.003, k=2.0); p.M = M
@piece(55, 25)
def gull_a(p): bird(p, (0, 0, 0), 0, 1.35, True)
@piece(55, 25)
def gull_b(p): bird(p, (0, 0, 0), 0, 1.35, True, True)
@piece(60, 25)
def pigeons_a(p): d = p.dice; [bird(p, (0.42 * math.cos(i * 2.4) * math.sqrt(i + 0.3) * 0.62, 0, 0.42 * math.sin(i * 2.4) * math.sqrt(i + 0.3) * 0.62), d.uniform(0, 360), 1.05, False, i % 3 != 0) for i in range(7)]; [p.ball((d.uniform(-0.8, 0.8), 0.008, d.uniform(-0.8, 0.8)), 0.012, 'dough', (1, 0.9, 0.7), 5, 4) for _ in range(30)]
@piece(60, 25)
def pigeons_b(p): [bird(p, (x, 0, 0.02 * (i % 2)), [0, 20, -14, 170, 6][i], 1.05) for i, x in enumerate((-0.62, -0.36, -0.12, 0.26, 0.56))]
@piece(55, 25)
def pigeon_one(p): bird(p, (0, 0, 0), 0, 1.05)
@piece(150, 75)
def pigeon_hotel(p):		# breakfast included
	p.box((0.22, 3.0, 0.22), (0, 1.5, 0), 'slats', (0.86, 0.84, 0.78), soft=0.01, k=0.9, solid=True); [p.tube([(0.55 * S(a), 2.95, 0.55 * C(a)), (0, 2.3, 0)], 0.035, 'slats', (0.86, 0.84, 0.78), 6) for a in range(45, 405, 90)]; c = lin(0.95, 0.62, 0.68); p.box((1.35, 1.55, 1.35), (0, 3.75, 0), 'slats', c, soft=0.015, k=0.9, solid=True); [p.taper((1.75, 1.75), (0.2, 0.2), 0.75, (0, 4.52, 0), 'roof_slate', (0.75, 0.80, 0.85), k=0.9)]; p.ball((0, 5.32, 0), 0.09, 'gold', (1, 1, 1), 10, 8); p.wall((1.5, 0.7, 1.5), (0, 4.85, 0)); p.box((1.6, 0.06, 1.6), (0, 2.97, 0), 'slats', (0.86, 0.84, 0.78), soft=0.01)
	for a in (0, 90, 180, 270):
		M = p.M; p.M = M @ mat((0, 3.0, 0), a)
		for i in range(6): x, y = (i % 3 - 1) * 0.40, 0.42 + (i // 3) * 0.62; p.lathe([(0.115, 0), (0, 0)], (x, y, 0.682), 'plain', (0.03, 0.022, 0.02), 14, pitch=90); p.lathe([(0.115, 0), (0.145, 0), (0.145, 0.02), (0.115, 0.02)], (x, y, 0.675), 'slats', (0.92, 0.90, 0.84), 14, pitch=90); p.box((0.30, 0.02, 0.13), (x, y - 0.14, 0.74), 'slats', (0.92, 0.90, 0.84), soft=0.003)
		bird(p, (0.40 * ((a // 90) % 3 - 1), 0.30, 0.76), 10, 0.8); p.M = M
	p.board('pigeon_hotel', (0, 2.35, 0.14), 0.86, 0.60, 0, thick=0.02)
@piece(110, 55)
def hives(p):
	for x, c in ((-0.95, lin(0.98, 0.84, 0.44)), (0.0, lin(0.62, 0.80, 0.84)), (0.95, lin(0.94, 0.66, 0.62))): [p.box((0.10, 0.32, 0.10), (x + sx * 0.2, 0.16, sz * 0.2), 'slats', OAK, soft=0.008) for sx in (-1, 1) for sz in (-1, 1)]; [p.box((0.58 - 0.01 * i, 0.24, 0.52), (x, 0.44 + i * 0.25, 0), 'slats', c, soft=0.008, k=1.1) for i in range(3)]; p.box((0.68, 0.07, 0.62), (x, 1.10, 0), 'iron', (0.62, 0.64, 0.65), soft=0.01); p.box((0.30, 0.03, 0.02), (x, 0.36, 0.265), 'plain', TAR, soft=0.0); p.box((0.4, 0.02, 0.14), (x, 0.335, 0.32), 'slats', OAK, soft=0.003)
	p.wall((2.6, 1.15, 0.6), (0, 0.57, 0)); p.board('bees', (1.62, 0.95, 0.1), 0.66, 0.46, -10, thick=0.02, both=True); p.tube([(1.62, 0, 0.08), (1.62, 1.1, 0.08)], 0.024, 'slats', OAK, 6)


# ---- chalk on the ground: lines a hand has drawn, so thin that nobody trips --------------------------------------------------------------------------------------------
CHALK = [lin(0.98, 0.96, 0.92), lin(0.98, 0.70, 0.78), lin(0.62, 0.84, 0.95), lin(0.99, 0.88, 0.50), lin(0.70, 0.90, 0.66)]
def stroke(p, pts, c=0, w=0.035):
	P_ = np.array(pts, float); q = [np.array([x, 0.004, -y]) for x, y in P_]
	for a, b in zip(q[:-1], q[1:]):
		d = b - a; l = np.linalg.norm(d)
		if l < 1e-4: continue
		s = np.array([-d[2], 0, d[0]]) / l * w / 2; e = d / l * w * 0.4; g = Geo(); g.put([a - s - e, a + s - e, b + s + e, b - s + e], np.tile([0, 1.0, 0], (4, 1)), [(0, 0), (0, w), (l, w), (l, 0)], [[0, 1, 2], [0, 2, 3]], P['crumpled'], CHALK[c % 5], 1.0); n = np.cross(g.p[1] - g.p[0], g.p[2] - g.p[0]); g.t = g.t[:, ::-1] if n[1] < 0 else g.t; p.add(g)
def round_(x, y, r, a0=0, a1=360, n=20, squash=1.0): return [(x + r * C(a), y + r * squash * S(a)) for a in np.linspace(a0, a1, n + 1)]
DIGIT = {1: [(-.1, .1), (.05, .22), (.05, -.22)], 2: [(-.13, .12), (-.05, .22), (.1, .2), (.12, .08), (-.14, -.2), (.15, -.2)], 3: [(-.12, .2), (.12, .2), (-.02, .04), (.12, -.05), (.05, -.2), (-.13, -.18)], 4: [(.08, -.22), (.08, .22), (-.14, -.06), (.16, -.06)], 5: [(.12, .22), (-.1, .22), (-.12, .02), (.08, .04), (.13, -.1), (.04, -.21), (-.13, -.18)], 6: [(.1, .22), (-.08, .06), (-.12, -.1), (0, -.22), (.12, -.1), (.02, .02), (-.1, -.05)], 7: [(-.13, .21), (.13, .21), (-.03, -.22)], 8: [(0, .02), (-.11, .12), (0, .22), (.11, .12), (0, .02), (-.13, -.1), (0, -.22), (.13, -.1), (0, .02)]}
@piece(60, 0)
def chalk_hop(p):
	w = 0.62; y = 0.0; cells = [(0,), (0,), (-1, 1), (0,), (-1, 1), (0,)]; n = 1
	for row in cells:
		for x in row: cx = x * w / 2; stroke(p, [(cx - w / 2, y), (cx + w / 2, y), (cx + w / 2, y + w), (cx - w / 2, y + w), (cx - w / 2, y)], n % 5); stroke(p, [(cx + u, y + w / 2 + v) for u, v in DIGIT[n]], (n + 2) % 5, 0.04); n += 1
		y += w
	stroke(p, [(-w * 0.8, y)] + [(w * 0.8 * -C(a), y + w * 0.8 * S(a)) for a in range(15, 180, 15)] + [(w * 0.8, y), (-w * 0.8, y)], 1); stroke(p, round_(-0.2, y + 0.24, 0.05), 3); stroke(p, round_(0.2, y + 0.24, 0.05), 3); stroke(p, round_(0, y + 0.22, 0.2, 200, 340, 8), 3)
@piece(50, 0)
def chalk_sun(p): stroke(p, round_(0, 0, 0.45), 3, 0.05); [stroke(p, [(0.58 * C(a), 0.58 * S(a)), ((0.92 if i % 2 else 0.78) * C(a), (0.92 if i % 2 else 0.78) * S(a))], 3, 0.045) for i, a in enumerate(range(0, 360, 30))]; stroke(p, round_(-0.15, 0.12, 0.045), 0); stroke(p, round_(0.15, 0.12, 0.045), 0); stroke(p, round_(0, 0, 0.24, 205, 335, 10), 1)
@piece(50, 0)
def chalk_snail(p): t = np.linspace(0, 5.6 * np.pi, 60); stroke(p, [((0.05 + 0.028 * u) * math.cos(u), 0.35 + (0.05 + 0.028 * u) * math.sin(u)) for u in t], 1, 0.04); stroke(p, [(-0.75, -0.18), (0.62, -0.18), (0.80, 0.02), (0.84, 0.34), (0.98, 0.40), (1.06, 0.26), (0.98, 0.0), (0.80, -0.24), (-0.75, -0.24), (-0.75, -0.18)], 4, 0.04); stroke(p, [(0.90, 0.40), (0.84, 0.60)], 4); stroke(p, [(1.0, 0.38), (1.06, 0.58)], 4); stroke(p, [(-0.9, -0.21), (-1.3, -0.16), (-1.7, -0.22), (-2.1, -0.15)], 2, 0.03)
@piece(50, 0)
def chalk_cat(p): stroke(p, round_(0, 0, 0.42, squash=0.88), 2, 0.045); [stroke(p, [(s * 0.36, 0.20), (s * 0.40, 0.56), (s * 0.12, 0.36)], 2, 0.045) for s in (-1, 1)]; [stroke(p, round_(s * 0.15, 0.06, 0.05), 0) for s in (-1, 1)]; stroke(p, [(-0.04, -0.06), (0.04, -0.06), (0, -0.11), (-0.04, -0.06)], 1); [stroke(p, [(s * 0.12, -0.10), (s * 0.55, -0.05 + 0.07 * k)], 0, 0.02) for s in (-1, 1) for k in (-1, 0, 1)]; stroke(p, [(0.30, -0.24), (0.52, -0.72), (0.30, -1.22), (-0.30, -1.22), (-0.52, -0.72), (-0.30, -0.24)], 2, 0.045); stroke(p, [(0.42, -1.10), (0.82, -1.0), (0.96, -0.7), (0.86, -0.5)], 2, 0.045)
@piece(50, 0)
def chalk_dino(p): stroke(p, [(-1.6, 0.0), (-1.1, 0.22), (-0.6, 0.62), (0.0, 0.72), (0.45, 0.55), (0.72, 0.95), (0.85, 1.35), (1.15, 1.45), (1.42, 1.30), (1.38, 1.16), (1.08, 1.12), (0.98, 0.62), (0.78, 0.18), (0.62, -0.02), (0.60, -0.45), (0.42, -0.45), (0.40, -0.02), (-0.30, -0.02), (-0.32, -0.45), (-0.52, -0.45), (-0.55, 0.02), (-1.6, 0.0)], 4, 0.045); [stroke(p, [(x - 0.11, y), (x, y + 0.22), (x + 0.13, y + dy)], 1) for x, y, dy in ((-0.92, 0.42, 0.10), (-0.55, 0.66, 0.05), (-0.18, 0.74, 0.0), (0.2, 0.70, -0.06))]; stroke(p, round_(1.16, 1.32, 0.03, n=8), 3)
@piece(50, 0)
def chalk_arrow(p): stroke(p, [(-1.2, 0.0), (-0.6, 0.12), (0.0, -0.04), (0.6, 0.05)], 0, 0.06); stroke(p, [(0.25, 0.32), (0.66, 0.05), (0.28, -0.26)], 0, 0.06); stroke(p, round_(-1.55, 0.0, 0.14), 1)


if __name__ == '__main__': make()
