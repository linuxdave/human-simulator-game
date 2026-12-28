"""What one can play with in New Nibbling: loose things to kick and to throw (loose_…: one body each, see NibbleLoose), chessmen as tall as a child, and what belongs to the toys (toy_…, see NibbleToys), birds, and the hats one wins.
Loose things lie with their foot at 0 and their middle over 0, as they should lie when nobody has touched them.
Blender -b --factory-startup -P tools/city_dress/pieces_play.py [-- name name* ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_street import S, C, bag, carton, cone, BLACK_
from pieces_window import shoe, donut, bear, trumpet, globe, inside, RED, BLUE, SUN, CREAM, GREEN, TEAL, PINK, ORANGE, DARK, WOOD, OAK, IRON_, NIGHT, MINT, PLUM, GAY
from pieces_food import fish, wheel_of
from pieces_shore import ring
from pieces_place import coil
from pieces_alley import bone
ALL.clear()


def loose(name, reach=90): return piece(reach, reach, 'loose_' + name, rays=8)
@loose('ball')
def _f(p): p.thing('football', (0, 0, 0), 0, k=1.35)
@loose('beach')
def _f(p):		# lighter than it looks
	r = 0.30; a = np.linspace(-90, 90, 13); [p.lathe([(max(r * C(b), 0.0), r + r * S(b)) for b in a], (0, 0, 0), 'plain', [RED, CREAM, BLUE, CREAM, SUN, CREAM][i], 24, gloss=0.22, arc=60.5, start=i * 60.0) for i in range(6)]; [p.ball((0, y, 0), 0.045, 'plain', CREAM, 10, 5, 0.5, gloss=0.25) for y in (0.012, 2 * r - 0.012)]
@loose('duck')
def _f(p): p.thing('duck', (0, 0, 0), 0, k=1.45)
@loose('cone')
def _f(p): cone(p, 0, 0)
@loose('cheese')
def _f(p): p.lathe([(0, 0), (0.205, 0.0), (0.22, 0.02), (0.22, 0.115), (0.205, 0.135), (0, 0.135)], (0, 0, 0), 'wax', (0.80, 0.13, 0.08), 26, k=1.5); p.lathe([(0.12, 0.1355), (0, 0.137)], (0, 0, 0), 'plain', lin(0.98, 0.84, 0.40), 20, gloss=0.6)
@loose('tin')
def _f(p): p.lathe([(0, 0), (0.088, 0), (0.092, 0.008), (0.088, 0.016), (0.088, 0.204), (0.092, 0.212), (0.088, 0.22), (0.080, 0.214), (0, 0.214)], (0, 0, 0), 'chrome', (0.88, 0.88, 0.88), 20); p.lathe([(0.0895, 0.024), (0.0895, 0.196)], (0, 0, 0), 'plain', lin(0.86, 0.26, 0.20), 20, gloss=0.5); p.lathe([(0.0902, 0.075), (0.0902, 0.150)], (0, 0, 0), 'plain', CREAM, 20, gloss=0.5); [p.ball((0.0885 * S(b), 0.112, 0.0885 * C(b)), 0.022, 'plain', lin(0.96, 0.62, 0.16), 8, 6, gloss=0.4) for b in (0, 120, 240)]
@loose('bag')
def _f(p): bag(p, 0, 0, 0.85)
@loose('box')
def _f(p): carton(p, (0, 0, 0), (0.46, 0.34, 0.40), 0, False)
@loose('boot')
def _f(p):		# a left one. It is always a left one
	Y = lin(0.96, 0.74, 0.16); M = p.M; p.M = M @ mat((0, 0, 0.055), 0, 0, 0, (0.62, 1, 1.5)); p.lathe([(0, 0), (0.118, 0), (0.122, 0.012), (0.120, 0.030), (0.112, 0.034)], (0, 0, 0), 'plain', (0.10, 0.09, 0.08), 20, gloss=0.6); p.lathe([(0.112, 0.030), (0.112, 0.060), (0.098, 0.095), (0.070, 0.122), (0.030, 0.138), (0, 0.141)], (0, 0, 0), 'plain', Y, 20, gloss=0.22); p.M = M
	p.lathe([(0.072, 0.045), (0.074, 0.12), (0.078, 0.22), (0.086, 0.36), (0.090, 0.365), (0.090, 0.385), (0.080, 0.385), (0.074, 0.22), (0.0, 0.10)], (0, 0, -0.045), 'plain', Y, 20, gloss=0.22); p.lathe([(0.0885, 0.335), (0.0905, 0.350)], (0, 0, -0.045), 'plain', RED, 20, gloss=0.3)
@loose('bread')
def _f(p):		# longer than an arm
	t = np.linspace(-1, 1, 11); p.add(tube(np.stack([t * 0, 0.052 + t * 0, t * 0.36], 1), 0.052 * (1 - np.abs(t) ** 4 * 0.72), 11, P['dough'], (0.92, 0.62, 0.34), 0.85, 2.0)); [p.box((0.062, 0.010, 0.020), (0, 0.100, z), 'dough', (1, 0.94, 0.78), yaw=38, soft=0.004) for z in (-0.20, -0.10, 0, 0.10, 0.20)]
@loose('melon')
def _f(p): p.thing('melon', (0, 0, 0), 0, k=1.25)
@loose('gnome')
def _f(p): p.thing('gnome', (0, 0, 0), 0, k=0.92)
@loose('lid')
def _f(p): p.lathe([(0, 0.055), (0.12, 0.052), (0.26, 0.022), (0.285, 0.0), (0.292, 0.006), (0.265, 0.030), (0.13, 0.062), (0, 0.066)], (0, 0, 0), 'iron', (0.86, 0.88, 0.90), 26, k=0.8); p.tube([(-0.07, 0.060, 0), (-0.06, 0.105, 0), (0.06, 0.105, 0), (0.07, 0.060, 0)], 0.010, 'iron', (0.55, 0.55, 0.56), 7)
@loose('fish')
def _f(p): fish(p, (0, 0.058, 0), 0.58, (0.62, 0.78, 0.95), 0, 90)
@loose('donut')
def _f(p): donut(p, (0, 0, 0), 0.165, 0.080, dots=26)
@loose('crate')
def _f(p): p.thing('crate', (0, 0, 0), 0)
@loose('tyre')
def _f(p): p.thing('tyre', (0, 0.086, -0.300), 0, 90)
@loose('bucket')
def _f(p): p.thing('bucket', (0, 0, 0), 0)
@loose('pumpkin')
def _f(p):
	for a in range(0, 360, 40): p.ball((0.085 * S(a), 0.135, 0.085 * C(a)), 0.135, 'pumpkin', (1, 1, 1), 12, 9, 0.98, 0.7, k=2.0)
	p.tube([(0, 0.22, 0), (0.012, 0.30, 0.01), (0.045, 0.335, 0.02)], [0.026, 0.017, 0.020], 'bark', lin(0.62, 0.72, 0.36), 7)
@loose('bear')
def _f(p): bear(p, (0, 0, 0), 1.35, (0.62, 0.36, 0.17), page='knit')
@loose('bananas')
def _f(p): p.thing('bananas', (0, 0, 0), 0, k=2.1)
@loose('clock')
def _f(p): p.thing('clock_alarm', (0, 0, 0), 0, k=2.0)
@loose('teapot')
def _f(p): p.thing('teapot', (0, 0, 0), 0, k=1.8)
@loose('sausage')
def _f(p):		# the end of it has not been found
	t = np.linspace(-1, 1, 15); p.add(tube(np.stack([0.05 * np.sin(t * 2.6), 0.050 + t * 0, t * 0.46], 1), 0.050 * np.maximum(1 - np.abs(t) ** 9, 0.05), 11, P['sausage'], (1, 1, 1), 0.45, 2.0)); [p.lathe([(0.012, 0), (0.022, 0.030)], (0.05 * math.sin(s * 2.6), 0.05, s * 0.455), 'sausage', (0.8, 0.7, 0.6), 7, pitch=90 * s) for s in (-1, 1)]
@loose('globe')
def _f(p): globe(p, (0, 0, 0), 0.17)
@loose('trumpet')
def _f(p): trumpet(p, (0, 0.045, 0), 0, 0, 0, 1.45)
@loose('bone')
def _f(p): bone(p, (0, 0, 0), 0, 2.6)
@loose('egg')
def _f(p):		# not a hen's. We have asked the hens
	a = np.linspace(-90, 90, 13); p.lathe([(max(0.150 * C(b) * (1 - 0.14 * S(b)), 0.0), 0.200 + 0.200 * S(b)) for b in a], (0, 0, 0), 'plain', lin(0.86, 0.92, 0.88), 20, gloss=0.4); d = p.dice; [p.ball((0.146 * S(u) * C(v) * (1 - 0.14 * S(v)), 0.20 + 0.196 * S(v), 0.146 * C(u) * C(v) * (1 - 0.14 * S(v))), 0.020 * d.uniform(0.6, 1.3), 'plain', lin(0.46, 0.62, 0.58), 7, 5, gloss=0.4) for u, v in [(d.uniform(0, 360), d.uniform(-50, 62)) for _ in range(26)]]
@loose('pants')
def _f(p):		# somebody is missing them
	c = lin(0.95, 0.95, 0.91); a = np.linspace(0, 2 * np.pi, 19)
	def leg(o, rows, flip=False): p.add(kit.sheet(np.array([[(o + x + w * math.sin(t), 0.085 + h * math.cos(t) * (1 + 0.05 * math.sin(5 * t + z * 30)), z) for t in (a[::-1] if flip else a)] for z, x, w, h in rows]), P['cloth'], c, 0.95, None, 2.0, True))
	leg(0.0, [(-0.17, 0, 0.205, 0.075), (-0.10, 0, 0.212, 0.083), (0.0, 0, 0.225, 0.084), (0.05, 0, 0.228, 0.078)]); [leg(0.0, [(0.02, s * 0.112, 0.112, 0.080), (0.10, s * 0.122, 0.118, 0.080), (0.21, s * 0.136, 0.126, 0.082)]) for s in (-1, 1)]
	p.add(kit.sheet(np.array([[(1.03 * w * math.sin(t), 0.085 + 1.05 * h * math.cos(t), z) for t in a] for z, w, h in ((-0.185, 0.205, 0.075), (-0.135, 0.209, 0.079))]), P['knit'], RED, 0.95, None, 3.0, True))
	for x, z in ((-0.12, -0.08), (0.02, -0.10), (0.13, -0.05), (-0.05, -0.02), (0.07, 0.03), (-0.15, 0.06), (0.17, 0.12), (-0.11, 0.15), (0.10, 0.18)):
		y = 0.085 + 0.083 * math.sqrt(max(1 - (x / 0.235) ** 2, 0.05)); [p.ball((x + s * 0.011, y, z), 0.016, 'plain', lin(0.92, 0.16, 0.26), 9, 4, 0.22) for s in (-1, 1)]; p.ball((x, y, z + 0.012), 0.016, 'plain', lin(0.92, 0.16, 0.26), 4, 4, 0.22)
@loose('can')
def _f(p): p.thing('can_water', (0, 0, 0), 0, k=1.1)
@loose('boombox')
def _f(p): p.thing('boombox', (0, 0, 0), 0, k=1.0)


# ---- the game in the park that has been going on since spring --------------------------------------------------------------------------------------
def man(name, what, k, dark=False):
	@piece(110, 110, name, rays=10)
	def f(p): p.thing(what, (0, 0, 0), 0, k=k)
for n, w, b, k in (('pawn', 'chess_pawn', 'chess_pawn_b', 11.5), ('rook', 'chess_rook_w', 'chess_rook_b', 12.5), ('knight', 'chess_knight', 'chess_knight_b', 12.5), ('bishop', 'chess_bishop', 'chess_bishop_b', 12.5), ('queen', 'chess_queen_w', 'chess_queen', 13.0), ('king', 'chess_king', 'chess_king_b', 13.0)): man('man_%s_w' % n, w, k); man('man_%s_b' % n, b, k)


# ---- the piano on the ground: the keys are their own pieces and go down ------------------------------------------------------------------------------
KW, KL = 0.56, 1.9
@piece(130, 60)
def toy_piano(p):		# 0 is the middle of the row of keys; one stands on them and looks to -z
	W = KW * 8; I = lin(0.10, 0.09, 0.09); p.box((W + 0.5, 0.05, 0.42), (0, 0.030, -KL / 2 - 0.20), 'slats', I, soft=0.012, k=0.7); [p.box((0.24, 0.07, KL + 0.10), (s * (W / 2 + 0.12), 0.030, 0.02), 'slats', I, soft=0.012, k=0.7) for s in (-1, 1)]; p.box((W + 0.5, 0.05, 0.12), (0, 0.022, KL / 2 + 0.06), 'slats', I, soft=0.010, k=0.7); p.box((W + 0.02, 0.012, KL), (0, 0.004, 0), 'plain', (0.02, 0.02, 0.022), soft=0.0)
	p.box((W + 0.02, 0.018, 0.05), (0, 0.062, -KL / 2 + 0.02), 'velvet', RED, soft=0.004); p.wall((W + 0.5, 0.06, KL + 0.56), (0, 0.03, -0.10)); [p.wall((W + 0.5, 0.04, 0.30), (0, 0.018, z), 0, a) for z, a in ((KL / 2 + 0.24, 11), (-KL / 2 - 0.52, -11))]
	# the music stands behind it, for those who can read
	[p.tube([(x, 0, -KL / 2 - 0.86), (x, 1.62, -KL / 2 - 0.86)], 0.032, 'iron', DARK, 8, solid=True) for x in (-0.86, 0.86)]; p.board('play_floor', (0, 1.28, -KL / 2 - 0.86), 1.62, 0.98, thick=0.04, both=False, frame=('slats', I))
@piece(130, 60)
def toy_key_w(p): p.box((KW - 0.016, 0.040, KL - 0.02), (0, 0.030, 0), 'plain', (0.90, 0.88, 0.82), soft=0.008, gloss=0.20)
@piece(130, 60)
def toy_key_b(p): p.box((KW * 0.54, 0.052, KL * 0.60), (0, 0.044, 0), 'plain', (0.030, 0.030, 0.032), soft=0.012, gloss=0.18)


# ---- a roundabout: the more one pushes, the further one flies ------------------------------------------------------------------------------------------
@piece(130, 60)
def toy_round(p):		# what turns
	R = 1.55; c = [RED, SUN, lin(0.16, 0.48, 0.68), lin(0.30, 0.62, 0.32)]
	for i in range(8): p.lathe([(R, 0.070), (R, 0.088), (R - 0.012, 0.096), (0, 0.096)], (0, 0, 0), 'paint', c[i % 4], 40, k=0.7, arc=45.2, start=i * 45.0)
	p.lathe([(R - 0.05, 0.040), (R, 0.070)], (0, 0, 0), 'iron', DARK, 40); ring(p, (0, 0.082, 0), R + 0.004, 0.016, 'chrome', (0.9, 0.9, 0.9), 6, 40, 'y')
	for a in range(45, 405, 90): x, z = S(a), C(a); p.tube([(x * 1.38, 0.09, z * 1.38), (x * 1.38, 0.72, z * 1.38), (x * 1.26, 0.86, z * 1.26), (x * 0.30, 0.90, z * 0.30), (x * 0.10, 0.90, z * 0.10)], 0.024, 'chrome', (0.92, 0.92, 0.92), 9)
	p.lathe([(0.10, 0.09), (0.075, 0.14), (0.070, 0.84), (0.10, 0.88), (0.10, 0.94), (0, 0.96)], (0, 0, 0), 'paint', lin(0.94, 0.92, 0.86), 18); p.ball((0, 1.08, 0), 0.15, 'cheese', (1.0, 0.86, 0.40), 16, 11, 0.9, 0.8)
	[p.ball((s * 0.055, 1.11, 0.128), 0.026, 'plain', (0.95, 0.94, 0.9), 9, 7, gloss=0.3) for s in (-1, 1)]; [p.ball((s * 0.053, 1.112, 0.150), 0.011, 'plain', (0.02, 0.02, 0.02), 7, 5) for s in (-1, 1)]; p.tube([(x, 1.045 - 0.022 * (1 - (x / 0.06) ** 2), 0.143 - abs(x) * 0.18) for x in np.linspace(-0.06, 0.06, 7)], 0.007, 'plain', (0.10, 0.03, 0.02), 6)
@piece(130, 60)
def toy_round_foot(p): p.lathe([(2.35, 0.004), (2.25, 0.018), (0, 0.020)], (0, 0, 0), 'crumpled', (0.72, 0.52, 0.28), 34, k=0.6); p.lathe([(0.55, 0.02), (0.50, 0.045), (0, 0.045)], (0, 0, 0), 'iron', DARK, 24); p.board('play_round', (1.75, 1.20, -1.62), 0.86, 0.60, 20, thick=0.03, both=True); p.tube([(1.75, 0, -1.65), (1.75, 1.45, -1.65)], 0.030, 'iron', DARK, 7, solid=True)


# ---- the parachute of the cardboard rocket -----------------------------------------------------------------------------------------------------------
@piece(220, 120)
def toy_chute(p):		# once a tablecloth
	R = 1.7; e = [(R * C(b), R * 0.78 * S(b)) for b in (0, 16, 34, 54, 76, 90)]
	for i in range(8): g = np.array([[(r * S(a), 3.0 + y - (0.10 * abs(S((a - i * 45) * 4)) if j == 0 else 0.0), r * C(a)) for a in np.linspace(i * 45, i * 45 + 45, 6)] for j, (r, y) in enumerate(e)][::-1]); p.add(kit.sheet(g, P['gingham'] if i % 2 else P['cloth'], (0.95, 0.94, 0.90) if i % 2 else RED, 1.0, None, 1.0, True))
	[p.tube([(R * S(a), 3.0, R * C(a)), (0.10 * S(a), 0.0, 0.10 * C(a))], 0.006, 'rope', (1, 1, 1), 4) for a in range(0, 360, 45)]


# ---- birds: on the ground (pigeon_one) and in the air. The wings beat in the shader (bird_…: city_bird.gdshader), so they lie flat here -----------------------------------------------
def flying(name, B, W_, L_, k, tip):
	@piece(120, 40, name, rays=4)
	def f(p):
		p.M = p.M @ mat(k=k); t = np.linspace(0, 1, 9); r = 0.074 * np.sin(np.pi * np.clip(t * 0.9 + 0.06, 0, 1)) ** 0.7; p.add(tube(np.stack([t * 0, 0.004 - 0.02 * (1 - t), -0.19 + 0.34 * t], 1), r, 9, P['feather'], B, 0.8, 2.5)); p.ball((0, 0.028, 0.165), 0.042, 'feather', B if name == 'bird_gull' else lin(0.30, 0.40, 0.42), 9, 7); p.lathe([(0.013, 0), (0, 0.055)], (0, 0.024, 0.200), 'plain', L_, 6, pitch=94)
		for s in (-1, 1):
			X = [0.045, 0.16, 0.29, 0.42, 0.50]; lead = [0.075, 0.105, 0.085, 0.020, -0.050]; trail = [-0.115, -0.105, -0.085, -0.075, -0.085]; g = np.array([[(s * x, 0.018 + 0.010 * (1 - v) * (1 - x), a + (b - a) * v) for v in np.linspace(0, 1, 4)] for x, a, b in zip(X, lead, trail)]); g = g if s < 0 else g[:, ::-1]; h = kit.sheet(g, P['feather'], W_, 0.85, None, 3.0, True); h.c = h.c * np.where(np.abs(h.p[:, :1]) > 0.40, np.array(tip), 1.0); p.add(h); p.ball((s * 0.030, 0.045, 0.182), 0.008, 'plain', (0.02, 0.02, 0.02), 6, 4)
		g = np.array([[(x * (0.30 + 0.70 * v), 0.0, -0.17 - 0.15 * v) for x in np.linspace(-0.085, 0.085, 4)] for v in np.linspace(1, 0, 3)]); p.add(kit.sheet(g, P['feather'], W_, 0.85, None, 3.0, True))
	return f
flying('bird_pigeon', lin(0.52, 0.55, 0.62), lin(0.50, 0.53, 0.60), (0.20, 0.18, 0.18), 1.05, (0.45, 0.45, 0.48)); flying('bird_gull', (0.80, 0.80, 0.78), (0.62, 0.65, 0.68), lin(0.98, 0.72, 0.12), 1.45, (0.12, 0.12, 0.12))


# ---- what one wins. A hat stands with its rim at 0 -----------------------------------------------------------------------------------------------------
@piece(70, 70)
def hat_cheese(p):		# one size fits all mice
	L, W, H = 0.42, 0.40, 0.17; A, B, D = np.array([0, 0, L * 0.62]), np.array([-W / 2, 0, -L * 0.38]), np.array([W / 2, 0, -L * 0.38]); up = np.array([0, H, 0]); T = (1.0, 0.86, 0.40)
	for a, b, page, tint, q in ((A, D, 'cheese', T, 0.8), (B, A, 'cheese', T, 0.8), (D, B, 'wax', (0.86, 0.16, 0.10), 1.0)): n = np.cross(b - a, up); n /= np.linalg.norm(n); w = np.linalg.norm(b - a); g = Geo(); g.put([a, b, b + up, a + up], np.tile(n, (4, 1)), [(0, H * 3), (w * 3, H * 3), (w * 3, 0), (0, 0)], [[0, 1, 2], [0, 2, 3]], P[page], tint, q); p.add(g)
	for y, s in ((H, 1.0), (0.0, -1.0)): g = Geo(); g.put([A + (0, y, 0), D + (0, y, 0), B + (0, y, 0)], np.tile([0, s, 0], (3, 1)), [(0.5, 0), (0, 1.3), (1.0, 1.3)], [[0, 1, 2]] if s > 0 else [[0, 2, 1]], P['cheese'], T, 0.8); p.add(g)
@piece(70, 70)
def hat_duck(p):		# it says when to turn left
	for i, (r, y) in enumerate(((0.125, 0.020), (0.140, 0.048), (0.120, 0.070))): ring(p, (0, y, 0), r, 0.026, 'straw', (1.0, 0.92, 0.72), 7, 22, 'y')
	d = p.dice; [p.tube([(0.13 * S(a), 0.05, 0.13 * C(a)), (0.185 * S(a + 14), 0.05 + d.uniform(-0.03, 0.04), 0.185 * C(a + 14))], 0.004, 'straw', (1.0, 0.92, 0.72), 4) for a in range(0, 360, 24)]; p.lathe([(0.13, 0.05), (0, 0.045)], (0, 0, 0), 'straw', (0.9, 0.8, 0.6), 16); p.thing('duck', (0, 0.055, -0.01), 0, k=0.92)
@piece(70, 70)
def hat_bell(p):		# please ring for attention
	p.lathe([(0.165, 0), (0.170, 0.020), (0.150, 0.032), (0, 0.032)], (0, 0, 0), 'slats', lin(0.34, 0.20, 0.12), 26, k=1.6); a = np.linspace(4, 90, 9); p.lathe([(0.128 * C(b), 0.040 + 0.105 * S(b)) for b in a], (0, 0, 0), 'gold', (1.0, 0.92, 0.70), 28); p.lathe([(0.134, 0.034), (0.128, 0.047)], (0, 0, 0), 'gold', (1.0, 0.92, 0.70), 28); p.lathe([(0.016, 0.140), (0.016, 0.172), (0.034, 0.176), (0.034, 0.190), (0.026, 0.196), (0, 0.197)], (0, 0, 0), 'plain', RED, 16, gloss=0.25)
@piece(70, 70)
def hat_story(p):		# one can read by it
	q = [(0.215, 0.0), (0.120, 0.225)]; p.lathe(q, (0, 0, 0), 'linen', lin(0.96, 0.70, 0.40), 26, k=2.0, gloss=GLOW + 0.16); p.lathe([(q[1][0] - 0.004, q[1][1]), (q[0][0] - 0.004, q[0][1])], (0, 0, 0), 'linen', CREAM, 26, k=2.0, gloss=GLOW + 0.10); [ring(p, (0, y, 0), r, 0.008, 'velvet', RED, 6, 26, 'y') for r, y in ((0.215, 0.004), (0.120, 0.225))]; [p.tube([(0.216 * S(a), 0.0, 0.216 * C(a)), (0.216 * S(a), -0.040, 0.216 * C(a))], 0.0055, 'velvet', RED, 5) for a in range(0, 360, 12)]; p.ball((0, 0.235, 0), 0.020, 'gold', (1, 1, 1), 9, 7); p.tube([(-0.12, 0.222, 0), (0.12, 0.222, 0)], 0.004, 'brass', (1, 1, 1), 5)


# ---- the hill ---------------------------------------------------------------------------------------------------------------------------------------
@piece(120, 120, rays=10)
def roll_cheese(p):		# forty kilos, no brakes. It lies, and gets up when it is let go
	r, h = 0.52, 0.30; p.lathe([(0, 0), (r * 0.94, 0.0), (r, 0.045), (r, h - 0.045), (r * 0.94, h), (0, h)], (0, 0, 0), 'wax', lin(0.98, 0.74, 0.18), 34, k=1.5); ring(p, (0, h, 0), r * 0.80, 0.010, 'wax', RED, 6, 34, 'y'); ring(p, (0, 0, 0), r * 0.80, 0.010, 'wax', RED, 6, 34, 'y')
	for y, s in ((h + 0.002, 1), (-0.002, -1)): [p.ball((x * 0.15, y, -0.10), 0.055, 'plain', (0.02, 0.02, 0.02), 12, 4, 0.16) for x in (-1, 1)]; p.tube([(x, y, 0.09 + 0.10 * (1 - (x / 0.24) ** 2)) for x in np.linspace(-0.24, 0.24, 9)], 0.016, 'plain', (0.10, 0.03, 0.02), 6)
@piece(130, 60)
def roll_rack(p):		# where they wait
	[p.box((0.12, 0.62, 2.1), (x, 0.31, 0.1), 'slats', (0.62, 0.42, 0.28), soft=0.012, k=0.9) for x in (-0.36, 0.36)]; p.box((0.62, 0.08, 2.2), (0, 0.60, 0.1), 'planks_rough', (0.80, 0.62, 0.42), pitch=10, soft=0.01, k=0.9); p.wall((0.85, 0.62, 2.1), (0, 0.31, 0.1)); [p.box((0.06, 0.34, 2.2), (s * 0.38, 0.72, 0.1), 'slats', RED, pitch=10, soft=0.01, k=0.9) for s in (-1, 1)]; p.box((0.86, 0.10, 0.10), (0, 0.60, 1.20), 'slats', SUN, soft=0.012); p.tube([(0.56, 0, 0.9), (0.56, 0.95, 0.9)], 0.028, 'iron', DARK, 8, solid=True); p.tube([(0.56, 0.92, 0.9), (0.72, 1.22, 0.78)], 0.018, 'iron', (0.7, 0.7, 0.7), 7); p.ball((0.73, 1.25, 0.77), 0.05, 'plain', RED, 10, 8, gloss=0.25); p.board('play_roll', (-0.98, 1.30, 0.55), 0.90, 0.63, 12, thick=0.03, both=True); p.tube([(-0.98, 0, 0.52), (-0.98, 1.50, 0.52)], 0.030, 'iron', DARK, 7, solid=True)


if __name__ == '__main__': make()
