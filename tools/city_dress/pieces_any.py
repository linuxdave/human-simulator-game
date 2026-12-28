"""Windows of New Nibbling of which there is only one of each: for shops with more window than goods. They fit any trade, because none of them has anything to do with it.
Named win_any_<what>. Blender -b --factory-startup -P tools/city_dress/pieces_any.py [-- name name* ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_window import *
from pieces_window import _sheep
from pieces_place import coil
ALL.clear()
def cup(p, at, k=1.0, yaw=0, c=CREAM, band=RED, saucer=True, roll=0):
	M = p.M; p.M = M @ mat(at, yaw, 0, roll, k); h = 0.0
	if saucer: p.lathe([(0.030, 0), (0.034, 0.004), (0.068, 0.013), (0.070, 0.016), (0.034, 0.008), (0, 0.007)], (0, 0, 0), 'plain', c, 20, gloss=0.12); p.lathe([(0.0665, 0.0145), (0.060, 0.0128)][::-1], (0, 0.0012, 0), 'plain', band, 20, gloss=0.12); h = 0.007
	p.lathe([(0.022, 0), (0.024, 0.006), (0.040, 0.028), (0.045, 0.058), (0.042, 0.058), (0.036, 0.028), (0, 0.012)], (0, h, 0), 'plain', c, 20, gloss=0.12); p.lathe([(0.0440, 0.042), (0.0455, 0.054)], (0, h, 0), 'plain', band, 20, gloss=0.12); p.lathe([(0.041, 0.050), (0, 0.050)], (0, h, 0), 'plain', lin(0.42, 0.22, 0.10), 14, gloss=0.1); ring(p, (0.053, h + 0.033, 0), 0.017, 0.0042, 'plain', c, 6, 12, 'z'); p.M = M


@win('any_asleep')
def _f(p):		# back at four, or five
	rug(p, 1.2, 0.6, 0.0); p.box((0.98, 0.16, 0.50), (0, 0.17, -0.03), 'slats', OAK, soft=0.02, k=1.0); [p.box((0.05, h, 0.52), (s * 0.50, h / 2, -0.03), 'slats', OAK, soft=0.012, k=1.0) for s, h in ((-1, 0.72), (1, 0.46))]; p.box((0.94, 0.13, 0.47), (0, 0.31, -0.03), 'linen', CREAM, soft=0.05); p.box((0.27, 0.11, 0.40), (-0.33, 0.41, -0.03), 'linen', (0.96, 0.95, 0.92), roll=12, soft=0.05)
	p.ball((-0.27, 0.50, -0.02), 0.115, 'fur', (0.46, 0.21, 0.075), 14, 10, k=2.0); p.ball((-0.235, 0.505, 0.075), 0.048, 'fur', (0.95, 0.52, 0.22), 10, 8, k=2.0); p.ball((-0.232, 0.520, 0.120), 0.016, 'plain', DARK, 7, 5, gloss=0.2); [p.ball((-0.27 + a, 0.60, b), 0.040, 'fur', (0.46, 0.21, 0.075), 8, 6) for a, b in ((-0.06, 0.03), (0.06, 0.03))]
	[p.tube([(-0.285 + s * 0.045, 0.548, 0.086), (-0.27 + s * 0.045, 0.540, 0.094), (-0.255 + s * 0.045, 0.548, 0.088)], 0.004, 'plain', DARK, 5) for s in (-1, 1)]; p.lathe([(0.118, 0), (0.10, 0.07), (0.05, 0.17), (0, 0.22)], (-0.31, 0.56, -0.05), 'stripes', BLUE, 18, k=4.0, roll=34); p.ball((-0.45, 0.735, -0.05), 0.035, 'knit', CREAM, 9, 7)
	u, v = np.meshgrid(np.linspace(-0.22, 0.49, 17), np.linspace(-0.29, 0.26, 11)); h = 0.40 + 0.14 * np.exp(-((u - 0.12) / 0.26) ** 2 - (v / 0.15) ** 2) + 0.05 * np.exp(-((u - 0.40) / 0.06) ** 2 - ((np.abs(v) - 0.07) / 0.05) ** 2); h = np.where(np.abs(v + 0.015) > 0.245, 0.24, h); p.add(kit.sheet(np.stack([u, h, v], 2), P['gingham'], (0.62, 0.86, 1.0), 1.0, None, 2.0, False))
	[(p.box((s, s * 0.17, 0.012), (0.02 + 0.17 * i, 0.98 + 0.20 * i, -0.06), 'glow', (1.0, 0.86, 0.50), gloss=GLOW + 0.3, soft=0.0), p.box((s, s * 0.17, 0.012), (0.02 + 0.17 * i, 0.98 + 0.20 * i - s * 0.75, -0.06), 'glow', (1.0, 0.86, 0.50), gloss=GLOW + 0.3, soft=0.0), p.box((s * 1.08, s * 0.17, 0.012), (0.02 + 0.17 * i, 0.98 + 0.20 * i - s * 0.375, -0.06), 'glow', (1.0, 0.86, 0.50), gloss=GLOW + 0.3, soft=0.0, roll=43), thread(p, 0.02 + 0.17 * i, 0.98 + 0.2 * i, -0.06)) for i, s in enumerate((0.10, 0.14, 0.19))]
	p.board('any_nap', (0.44, 0.58, 0.245), 0.23, 0.161, 0, -6, 2, 0.008); [p.ball((0.30 + s * 0.05, 0.035, 0.24), 0.042, 'knit', PINK, 9, 6, 0.7) for s in (-1, 1)]


@win('any_tank')
def _f(p):		# the goldfish has a castle, and lets everybody know
	p.box((1.10, 0.46, 0.44), (0, 0.23, -0.04), 'slats', WOOD, soft=0.012, k=1.0); w, h, d, y = 1.02, 0.72, 0.38, 0.47; p.box((w, h, 0.01), (0, y + h / 2, -0.04 - d / 2), 'plain', lin(0.14, 0.52, 0.66), soft=0.0, gloss=GLOW + 0.10); [p.box((0.01, h, d), (s * w / 2, y + h / 2, -0.04), 'plain', lin(0.16, 0.50, 0.62), soft=0.0) for s in (-1, 1)]; [p.box((0.022, h + 0.03, 0.022), (a * w / 2, y + h / 2, -0.04 + b * d / 2), 'iron', IRON_, soft=0.0) for a in (-1, 1) for b in (-1, 1)]
	[p.box((w + 0.03, 0.026, 0.026), (0, y + q, -0.04 + d / 2), 'iron', IRON_, soft=0.0) for q in (0, h)]; p.box((w + 0.05, 0.05, d + 0.05), (0, y + h + 0.03, -0.04), 'paint', DARK, soft=0.01); p.box((w * 0.9, 0.012, 0.05), (0, y + h, -0.02), 'glow_white', (0.80, 0.95, 1.0), gloss=GLOW + 0.4, soft=0.0); p.box((w - 0.03, 0.09, d - 0.03), (0, y + 0.05, -0.04), 'gravel', lin(0.95, 0.72, 0.80), soft=0.02, k=2.0)
	castle_ = lambda x, r, hh: (p.lathe([(r, 0), (r, hh), (r * 1.18, hh + 0.01), (r * 1.18, hh + 0.05), (0, hh + 0.05)], (x, y + 0.09, -0.10), 'stone_white', (1.2, 1.0, 0.8), 14, k=2.0), p.lathe([(r * 1.1, 0), (0, r * 2.2)], (x, y + 0.14 + hh, -0.10), 'paint', RED, 14)); castle_(-0.27, 0.060, 0.22); castle_(-0.12, 0.045, 0.30); castle_(0.02, 0.055, 0.17); p.box((0.27, 0.14, 0.06), (-0.13, y + 0.15, -0.09), 'stone_white', (1.2, 1.0, 0.8), soft=0.0, k=2.0); p.lathe([(0.04, 0), (0, 0)], (-0.19, y + 0.16, -0.055), 'plain', DARK, 12, pitch=90)
	[p.tube([(x, y + 0.08, z), (x + 0.02, y + 0.18, z), (x - 0.02, y + 0.30, z), (x + 0.015, y + hh, z)], [0.012, 0.014, 0.012, 0.003], 'plain', lin(0.24, 0.60, 0.28), 6) for x, z, hh in ((0.22, -0.10, 0.50), (0.27, -0.06, 0.40), (0.31, -0.12, 0.56), (0.43, -0.05, 0.34), (-0.44, -0.08, 0.44), (-0.40, -0.12, 0.36))]
	for x, yy, z, k, c, a in ((-0.02, 0.50, 0.05, 1.0, (1.0, 0.36, 0.04), 0), (0.34, 0.24, 0.08, 0.62, (1.0, 0.62, 0.06), 180), (-0.34, 0.44, 0.06, 0.55, (0.24, 0.42, 0.90), 0), (0.10, 0.27, 0.09, 0.42, (0.95, 0.90, 0.86), 180)):
		M = p.M; p.M = M @ mat((x, y + yy, z), a, 0, 0, k); p.ball((0, 0, 0), 0.10, 'scales', c, 14, 10, 0.72, gloss=0.25); [p.tube([(-0.08, 0, 0), (-0.13, 0.05 * s, 0), (-0.19, 0.085 * s, 0)], [0.018, 0.022, 0.004], 'plain', c, 6) for s in (-1, 1)]; p.tube([(0.02, 0.06, 0), (-0.03, 0.11, 0), (-0.07, 0.09, 0)], [0.018, 0.014, 0.003], 'plain', c, 6); [(p.ball((0.055, 0.022, s * 0.070), 0.022, 'plain', CREAM, 9, 7, gloss=0.2), p.ball((0.063, 0.022, s * 0.087), 0.011, 'plain', (0.01, 0.01, 0.01), 7, 5, gloss=0.1)) for s in (-1, 1)]; p.M = M
	[p.ball((0.10 + 0.012 * math.sin(i * 2.1), y + 0.46 + 0.045 * i, 0.06), 0.006 + 0.0016 * i, 'plain', (0.85, 0.95, 1.0), 7, 5, gloss=0.05) for i in range(5)]; p.board('any_fish', (0.0, 0.24, 0.19), 0.38, 0.266, 0, 0, -2, 0.01); snail(p, (0.36, y + h + 0.055, -0.02), 70, 0.7)


@win('any_presents')
def _f(p):		# not for you. Perhaps for you
	d = p.dice; y = 0.0; C_ = [(RED, SUN), (TEAL, CREAM), (SUN, PLUM), (PINK, RED), (GREEN, RED), (BLUE, CREAM), (PLUM, SUN), (CREAM, TEAL)]; pages = ['paint', 'gingham', 'paint', 'stripes', 'paint', 'confetti', 'paint', 'stripes']
	def gift(x, y, z, w, h, dd, yaw, i):
		a, b = C_[i % 8]; M = p.M; p.M = M @ mat((x, y, z), yaw); p.box((w, h, dd), (0, h / 2, 0), pages[i % 8], a, soft=0.006, k=2.5, gloss=0.5); p.box((w * 0.14, h + 0.006, dd + 0.006), (0, h / 2, 0), 'cloth', b, soft=0.002); p.box((w + 0.006, h + 0.006, dd * 0.14), (0, h / 2, 0), 'cloth', b, soft=0.002); s = min(w, dd) * 0.26; [p.tube([(0, h, 0), (q * s * 0.7, h + s * 0.75, s * 0.2), (q * s * 1.25, h + s * 0.45, 0.0), (q * s * 0.6, h + s * 0.12, -s * 0.1), (0, h, 0)], s * 0.16, 'cloth', b, 6) for q in (-1, 1)]; p.ball((0, h + s * 0.12, 0), s * 0.24, 'cloth', b, 8, 6); p.M = M; return y + h
	for i, (w, h, yaw) in enumerate(((0.56, 0.36, 4), (0.44, 0.26, -12), (0.36, 0.30, 16), (0.26, 0.17, -8), (0.19, 0.16, 20), (0.12, 0.10, -14))): y = gift(-0.10 + 0.02 * math.sin(i * 1.7), y, -0.03, w, h, min(w, 0.50), yaw, i)
	gift(0.40, 0, 0.06, 0.32, 0.24, 0.32, -18, 6); gift(0.42, 0.24, 0.05, 0.20, 0.30, 0.20, 24, 3); gift(-0.48, 0, 0.12, 0.22, 0.46, 0.20, 10, 7); bear(p, (0.28, 0, 0.25), 0.45, yaw=-20, bow=SUN); p.board('any_gift', (-0.10, 0.17, 0.27), 0.27, 0.19, 0, 0, -4, 0.008)


@win('any_mouse')
def _f(p):		# wound up on Mondays, stops on Thursdays
	Y = 0.06; p.box((1.18, Y, 0.56), (0, Y / 2, 0), 'paint', lin(0.94, 0.78, 0.30), soft=0.01); G = lin(0.52, 0.56, 0.62); p.ball((-0.06, Y + 0.36, -0.02), 0.30, 'paint', G, 22, 15, 0.98, gloss=0.35, k=0.6); p.ball((0.26, Y + 0.38, -0.02), 0.19, 'paint', G, 18, 12, 0.95, gloss=0.35, k=0.6); p.lathe([(0.115, 0), (0, 0.20)], (0.38, Y + 0.35, -0.02), 'paint', G, 16, roll=-94, gloss=0.35); p.ball((0.585, Y + 0.335, -0.02), 0.034, 'plain', PINK, 10, 8, gloss=0.2)
	for s in (-1, 1): p.lathe([(0.0, -0.012), (0.145, -0.010), (0.150, 0.0), (0.145, 0.012), (0, 0.012)], (0.20, Y + 0.66, -0.02 + s * 0.13), 'paint', G, 20, yaw=18 * s, pitch=78 * s, gloss=0.35); p.lathe([(0.10, 0.014), (0, 0.016)], (0.20, Y + 0.66, -0.02 + s * 0.13), 'plain', PINK, 18, yaw=18 * s, pitch=78 * s); p.ball((0.39, Y + 0.45, -0.02 + s * 0.125), 0.030, 'plain', (0.01, 0.01, 0.012), 10, 8, gloss=0.08); [p.tube([(0.54, Y + 0.33, -0.02 + s * 0.03), (0.50, Y + 0.33 + 0.05 * q, -0.02 + s * 0.20)], 0.0025, 'chrome', CHROME, 4) for q in (-1, 0, 1)]
	[p.lathe([(0.085, -0.02), (0.085, 0.02), (0.03, 0.026), (0, 0.026)], (x, Y + 0.085, s * 0.22), 'paint', RED, 18, pitch=90 * s, gloss=0.4) for x in (-0.18, 0.18) for s in (-1, 1)]; p.tube([(-0.33, Y + 0.30, -0.02), (-0.44, Y + 0.22, 0.03), (-0.50, Y + 0.32, 0.08), (-0.56, Y + 0.44, 0.05), (-0.50, Y + 0.56, 0.0)], [0.030, 0.022, 0.018, 0.013, 0.006], 'plain', PINK, 8); p.tube([(-0.10, Y + 0.64, -0.02), (-0.10, Y + 0.84, -0.02)], 0.022, 'brass', (1, 1, 1), 8); [ring(p, (-0.10 + s * 0.085, Y + 0.93, -0.02), 0.080, 0.020, 'brass', (1, 1, 1), 8, 20) for s in (-1, 1)]
	cheese(p, (0.46, Y, 0.17), 0.10, 0.09, (1.0, 0.78, 0.30), 60, 200); p.board('any_mouse', (-0.06, Y + 0.075, 0.262), 0.22, 0.154, 0, -10, 0, 0.008); rat(p, (-0.40, Y, 0.20), 60, 1.2)


@win('any_jungle')
def _f(p):		# somebody forgot to stop watering
	p.box((1.2, 0.05, 0.58), (0, 0.025, 0), 'moss', (0.8, 0.9, 0.6), soft=0.02, k=2.0); [p.thing(n, (x, 0.04, z), a, k=k) for n, x, z, a, k in (('plant_tall', -0.36, -0.10, 20, 0.92), ('plant_bush', 0.30, -0.12, 140, 0.95), ('calathea_a', 0.02, -0.02, 60, 1.1), ('pachira', 0.44, 0.02, 200, 0.8), ('anthurium_a', -0.44, 0.12, 10, 0.95), ('calathea_b', 0.18, 0.16, 90, 0.75), ('plant_small', -0.14, 0.17, 0, 1.0))]
	p.tube([(-0.62, 1.40, -0.12), (-0.2, 1.33, -0.06), (0.2, 1.36, -0.08), (0.62, 1.50, -0.10)], 0.026, 'bark', (1.4, 1.2, 1.0), 8); parrot(p, (0.18, 1.38, -0.08), -18, 1.6, RED); parrot(p, (0.44, 1.44, -0.09), 24, 1.35, BLUE); hat(p, (-0.18, 1.36, -0.05), 'straw', c=CREAM, k=0.8, tilt=10); [p.tube([(x, TOP, z), (x + 0.03, TOP - l * 0.5, z), (x - 0.01, TOP - l, z)], [0.008, 0.008, 0.003], 'plain', lin(0.26, 0.52, 0.22), 5) for x, z, l in ((-0.52, -0.05, 0.9), (-0.30, -0.12, 0.6), (0.02, -0.10, 0.75), (0.56, -0.12, 0.6))]
	p.ball((-0.02, 0.42, 0.10), 0.040, 'plain', (0.95, 0.72, 0.10), 10, 8, 0.8, gloss=0.2); [p.ball((-0.02 + s * 0.018, 0.435, 0.132), 0.012, 'plain', DARK, 7, 6, gloss=0.1) for s in (-1, 1)]; p.board('any_leaves', (0.13, 0.86, 0.02), 0.30, 0.21, -8, 0, 4, 0.010)


@win('any_party')
def _f(p):		# the duck was not invited, and has the best seat
	rug(p, 1.2, 0.6, 0.0); p.lathe([(0.19, 0), (0.19, 0.02), (0.04, 0.05), (0.035, 0.36), (0.12, 0.39)], (0, 0, 0.02), 'slats', WOOD, 16); p.lathe([(0.345, 0.27), (0.325, 0.39), (0.31, 0.405), (0, 0.408)], (0, 0, 0.02), 'gingham', (1.0, 0.45, 0.42), 30, k=2.0)
	bear(p, (-0.44, 0.10, -0.08), 1.45, yaw=42); cube(p, -0.44, -0.08, 0.26, 0.10, 0.26, 'velvet', PLUM); cube(p, 0.45, -0.08, 0.26, 0.24, 0.26, 'velvet', TEAL); duck(p, (0.45, 0.24, -0.08), -48, 1.9); crown(p, (0.41, 0.66, -0.045), 0.055, 0.9); cube(p, 0.0, -0.24, 0.24, 0.20, 0.14, 'velvet', SUN); robot(p, (0.0, 0.20, -0.24), 1.05, lin(0.80, 0.24, 0.20), yaw=0, up=1)
	p.thing('teapot', (0.02, 0.41, 0.06), 30, k=0.95); [cup(p, (0.21 * S(a), 0.41, 0.02 + 0.21 * C(a)), 1.0, a, c, b) for a, c, b in ((-70, CREAM, RED), (60, SUN, CREAM), (170, MINT, CREAM), (14, PINK, CREAM))]; p.board('any_party', (0.0, 0.22, 0.262), 0.30, 0.21, 0, -6, 2, 0.008); y = stand(p, -0.13, 0.41, -0.05, 0.085, 0.10); tiers(p, (-0.13, y, -0.05), (0.075, 0.05), 0.06); [p.thing('cookie_a', (0.10 + 0.05 * i, 0.412, 0.20 - 0.03 * i), i * 50, k=0.8) for i in range(2)]; [balloon(p, x, y_, -0.18, c, 0.12) for x, y_, c in ((-0.50, 1.55, RED), (-0.34, 1.78, SUN), (0.40, 1.68, TEAL), (0.54, 1.46, PINK))]


@win('any_railway')
def _f(p):		# always on time, always here
	u, v = np.meshgrid(np.linspace(-0.61, 0.61, 33), np.linspace(-0.31, 0.31, 15)); f = lambda x, z: 0.06 + 0.58 * np.exp(-((x + 0.10) / 0.24) ** 2 - ((z + 0.12) / 0.16) ** 2) + 0.24 * np.exp(-((x - 0.42) / 0.16) ** 2 - ((z + 0.16) / 0.12) ** 2) + 0.012 * np.sin(x * 21) * np.cos(z * 17); p.add(kit.sheet(np.stack([u, f(u, v), v], 2), P['grass'], (0.72, 0.86, 0.5), 1.0, None, 3.0, False)); p.box((1.22, 0.06, 0.62), (0, 0.03, 0), 'slats', WOOD, soft=0.004)
	track = [(-0.60, 0.085, 0.17), (-0.2, 0.085, 0.20), (0.2, 0.085, 0.20), (0.60, 0.085, 0.16)]; [p.tube([(a, b, c + s * 0.030) for a, b, c in track], 0.004, 'chrome', CHROME, 5) for s in (-1, 1)]; [p.box((0.018, 0.010, 0.095), (x, 0.078, 0.17 + 0.033 * (1 - (x / 0.6) ** 2)), 'planks_dark', (1, 1, 1), soft=0.0) for x in np.linspace(-0.58, 0.58, 26)]; train(p, (0.05, 0.09, 0.20), 90, 0.78)
	p.box((0.20, 0.13, 0.13), (0.42, 0.28, -0.06), 'paint', CREAM, soft=0.004); p.box((0.24, 0.012, 0.17), (0.42, 0.355, -0.06), 'paint', RED, soft=0.0); p.board('any_train', (-0.47, 0.20, 0.10), 0.20, 0.14, 12, 0, 0, 0.008); p.tube([(-0.47, 0.06, 0.095), (-0.47, 0.14, 0.095)], 0.006, 'iron', IRON_, 5); [p.box((0.028, 0.036, 0.004), (0.42 + x, 0.285, 0.007), 'glow', (1.0, 0.80, 0.42), gloss=GLOW + 0.3, soft=0.0) for x in (-0.06, 0.0, 0.06)]
	[(p.lathe([(0.055 * k, 0), (0.0, 0.17 * k)], (x, float(f(x, z)) + 0.03, z), 'moss', (0.45, 0.70, 0.40), 10), p.tube([(x, float(f(x, z)), z), (x, float(f(x, z)) + 0.04, z)], 0.008, 'bark', (1, 1, 1), 5)) for x, z, k in ((-0.50, -0.14, 1.2), (-0.42, -0.02, 0.9), (-0.55, 0.02, 0.8), (0.16, -0.20, 1.1), (0.22, -0.05, 0.8), (0.56, -0.02, 0.9))]; [_sheep(p, (x, float(f(x, z)), z), 0.30, a) for x, z, a in ((-0.30, 0.06, 40), (-0.14, 0.09, 200), (0.10, 0.07, 120))]; snail(p, (0.28, 0.092, 0.27), 250, 0.55)
	[p.ball((x, y, -0.24), r, 'fur', (0.92, 0.94, 0.96), 10, 7, 0.6) for x, y, r in ((-0.42, 1.18, 0.12), (-0.30, 1.21, 0.09), (0.26, 1.42, 0.13), (0.40, 1.39, 0.10), (0.14, 1.40, 0.08))]; [thread(p, x, y, -0.24) for x, y in ((-0.40, 1.24), (0.28, 1.48))]


@win('any_tower')
def _f(p):		# please do not slam the door
	d = p.dice; cube(p, 0, -0.04, 0.46, 0.30, 0.42, 'slats', OAK); y = 0.30; seq = ['teacup', 'bowl', 'teacup', 'jug', 'teacup', 'teacup', 'teapot', 'teacup', 'bowl', 'teacup', 'teacup']
	K = [(CREAM, RED), (SUN, CREAM), (TEAL, CREAM), (PINK, CREAM), (CREAM, BLUE), (MINT, PLUM), (RED, CREAM), (CREAM, GREEN)]
	for i in range(13): k = 2.2 - 0.075 * i; x = 0.015 * math.sin(i * 1.3) * (1 + i * 0.18); r = 2.6 * math.sin(i * 2.0); cup(p, (x, y, -0.04), k, i * 77, *K[i % 8], roll=r); y += 0.058 * k + 0.004
	cat(p, (0.0, y + 0.004, -0.04), 18, 1.0, 1); [cup(p, (x, 0, z), 1.9, a, *K[j], roll=r) for j, (x, z, a, r) in enumerate(((-0.46, 0.08, 20, 0), (-0.32, 0.18, 90, 0), (-0.50, -0.16, 140, 0)))]; [cup(p, (-0.34, 0.125 * i, -0.14), 1.9, i * 50, *K[(i * 3) % 8]) for i in range(4)]; p.tube([(0.42, 0, -0.07), (0.42, 0.50, -0.07)], 0.010, 'slats', OAK, 6); p.board('any_cups', (0.42, 0.56, -0.055), 0.34, 0.238, -6, 0, 2, 0.01)


@win('any_duck')
def _f(p):		# do not ask whose window this is
	drape(p, -0.62, 0.62, 0.0, 1.95, -0.26, 10, 'velvet', RED); cube(p, 0, -0.02, 0.92, 0.14, 0.52, 'velvet', PLUM); cube(p, 0, -0.03, 0.74, 0.10, 0.44, 'velvet', lin(0.70, 0.16, 0.20), y=0.14); k = 0.86 / size('duck')[1]; duck(p, (0, 0.24, -0.02), 14, min(k, 0.80 / size('duck')[0], 0.60 / size('duck')[2])); h = 0.24 + size('duck')[1] * min(k, 0.80 / size('duck')[0], 0.60 / size('duck')[2]); crown(p, (0.075, h - 0.045, 0.10), 0.115, 1.5)
	[p.tube([(s * 0.50, 0, 0.16), (s * 0.50, 0.62, 0.16)], 0.012, 'brass', (1, 1, 1), 8) for s in (-1, 1)]; [p.ball((s * 0.50, 0.64, 0.16), 0.028, 'brass', (1, 1, 1), 10, 8) for s in (-1, 1)]; p.tube([(-0.50, 0.58, 0.16), (-0.25, 0.44, 0.20), (0, 0.39, 0.21), (0.25, 0.44, 0.20), (0.50, 0.58, 0.16)], 0.016, 'velvet', RED, 8); [bulb(p, x, 1.76, 0.12, lin(0.10, 0.10, 0.12), 0.085) for x in (-0.36, 0.36)]; p.board('any_duck', (0.0, 0.115, 0.268), 0.30, 0.21, 0, -8, 0, 0.010, ('gold', (1, 0.85, 0.5)), k=0.03)


@win('any_tvs')
def _f(p):		# nothing on
	shows = ['round_smile', 'round_duck', 'round_snail', 'round_quiet', 'round_cheese', 'round_boots', 'round_nibble', 'round_park']; k = 0.80; w, h = size('tv')[0] * k + 0.01, size('tv')[1] * k * 0.93; i = 0
	for r in range(4):
		for c in range(2 if r < 3 else 1): tv(p, ((c - 0.5) * w * 1.02 if r < 3 else 0.02, h * r, -0.06), [4, -5, 3, -3, 5, -4, 2][i], k, shows[i], 0.16); i += 1
	p.tube([(0.10, h * 4 - 0.01, -0.06), (0.24, h * 4 + 0.28, -0.12)], 0.004, 'chrome', CHROME, 5); p.tube([(-0.06, h * 4 - 0.01, -0.06), (-0.22, h * 4 + 0.24, -0.12)], 0.004, 'chrome', CHROME, 5); cat(p, (0.50, 0, 0.12), -40, 0.8, 0); snail(p, (-0.50, 0.0, 0.16), 60, 0.8)


@win('any_moon')
def _f(p):		# counted twice, came to eleven and a half
	p.box((1.22, 0.05, 0.60), (0, 0.025, 0), 'grass', (0.5, 0.7, 0.6), soft=0.01, k=3.0); [p.box((0.02, 0.26, 0.02), (x, 0.18, -0.02), 'slats', CREAM, soft=0.003) for x in (-0.16, 0.16)]; p.board('any_sheep', (0.0, 0.15, 0.22), 0.26, 0.182, 0, -12, 0, 0.008); [p.box((0.40, 0.03, 0.016), (0, y, -0.02), 'slats', CREAM, soft=0.003) for y in (0.17, 0.26)]
	_sheep(p, (0.02, 0.36, -0.02), 1.0, 90); _sheep(p, (-0.44, 0.05, 0.02), 0.95, 80); _sheep(p, (0.46, 0.05, 0.06), 0.95, 110, (0.13, 0.12, 0.13)); p.ball((0.0, 1.55, -0.12), 0.27, 'plain', (1.0, 0.92, 0.66), 24, 16, gloss=GLOW + 0.22, k=2.0); thread(p, 0.0, 1.8, -0.12)
	for i, (x, y, s) in enumerate(((-0.46, 1.86, 0.055), (0.42, 1.90, 0.045), (-0.36, 1.22, 0.040), (0.44, 1.30, 0.060), (0.24, 1.05, 0.034), (-0.52, 1.52, 0.032), (0.55, 1.62, 0.034))): t = np.arange(10) * np.pi / 5; r = np.where(np.arange(10) % 2 == 0, s, s * 0.45); g = Geo(); q = np.concatenate([[[x, y, -0.10]], np.stack([x + r * np.sin(t), y + r * np.cos(t), np.full(10, -0.10)], 1)]); g.put(q, np.tile([0, 0, 1.0], (11, 1)), q[:, :2] * 4, [[0, 1 + (j + 1) % 10, 1 + j] for j in range(10)], P['glow'], (1.0, 0.84, 0.44), GLOW + 0.3); p.add(g); thread(p, x, y + s, -0.10)


@win('any_octopus')
def _f(p):		# hired for the Christmas rush, and kept
	c = lin(0.86, 0.36, 0.42); L = lin(0.98, 0.70, 0.66); cube(p, 0, -0.04, 0.56, 0.34, 0.42, 'slats', WOOD); p.ball((0, 0.72, -0.05), 0.225, 'plain', c, 20, 14, 1.16, gloss=0.25); p.ball((0, 0.44, -0.04), 0.17, 'plain', c, 18, 10, 0.62, gloss=0.25); [(p.ball((s * 0.082, 0.72, 0.135), 0.056, 'plain', CREAM, 14, 10, gloss=0.15), p.ball((s * 0.076, 0.712, 0.182), 0.026, 'plain', (0.01, 0.01, 0.015), 10, 8, gloss=0.08)) for s in (-1, 1)]; p.tube([(-0.055, 0.585, 0.155), (0, 0.565, 0.172), (0.055, 0.585, 0.155)], 0.009, 'plain', DARK, 6); hat(p, (0.0, 0.945, -0.05), 'bowler', NIGHT, RED, 0.95, 0, -6)
	ends = [(-0.52, 1.18, 0.10), (-0.50, 0.70, 0.16), (-0.44, 0.24, 0.20), (-0.18, 0.12, 0.24), (0.18, 0.12, 0.24), (0.44, 0.26, 0.20), (0.50, 0.72, 0.16), (0.50, 1.22, 0.10)]
	for i, e in enumerate(ends): e = np.array(e); a = np.array([0.13 * np.sign(e[0]) * (0.6 if i in (3, 4) else 1), 0.42, 0.05]); b = (a + e) / 2 + np.array([0.10 * np.sign(e[0]), -0.12 if e[1] > 0.5 else 0.05, 0.03]); t = np.linspace(0, 1, 12)[:, None]; q = (1 - t) ** 2 * a + 2 * t * (1 - t) * b + t ** 2 * e; q[:, 1] += 0.02 * np.sin(t[:, 0] * 9); p.add(kit.tube(q, np.linspace(0.062, 0.020, 12), 10, P['plain'], c, 0.25))
	cup(p, (-0.52, 1.19, 0.12), 1.5, 20); p.thing('ukulele', (-0.50, 0.58, 0.20), 20, -10, 14, 0.8); donut(p, (-0.46, 0.20, 0.23), 0.07, 0.032, pitch=80); p.thing('magnifier', (0.18, 0.12, 0.27), 30, 60, 0, 1.0); p.thing('books_a', (0.46, 0.28, 0.20), 20, k=0.6); fish(p, (0.52, 0.76, 0.19), 0.34, (0.7, 0.85, 1.0), 20, 60); [ring(p, (0.50, 1.26 + 0.03 * i, 0.11), 0.058, 0.010, 'brass', (1, 1, 1), 6, 18, 'y') for i in range(2)]; p.board('any_tills', (0.0, 0.17, 0.262), 0.30, 0.21, 0, -4, 0, 0.010)


@win('any_plop')
def _f(p):		# insured for eleven million
	drape(p, -0.62, 0.62, 0.0, 2.0, -0.26, 12, 'velvet', NIGHT); cube(p, 0, -0.03, 0.54, 0.62, 0.44, 'marble', (0.95, 0.94, 0.92)); cube(p, 0, -0.03, 0.60, 0.04, 0.50, 'marble', (0.95, 0.94, 0.92), y=0.62); p.box((0.40, 0.09, 0.34), (0, 0.705, -0.03), 'velvet', RED, soft=0.04); [p.ball((a * 0.19, 0.70, -0.03 + b * 0.16), 0.020, 'gold', (1, 1, 1), 8, 6) for a in (-1, 1) for b in (-1, 1)]; coil(p, 0, 0.745, -0.03, 0.165, 'gold', (1, 1, 1), 1.0)
	p.board('any_plop', (0, 0.36, 0.20), 0.36, 0.25, 0, 0, 0, 0.012, ('gold', (1, 0.85, 0.5)), k=0.03); [p.tube([(s * 0.48, 0, 0.14), (s * 0.48, 0.66, 0.14)], 0.012, 'brass', (1, 1, 1), 8) for s in (-1, 1)]; [p.ball((s * 0.48, 0.68, 0.14), 0.028, 'brass', (1, 1, 1), 10, 8) for s in (-1, 1)]; [p.tube([(s * 0.48, 0.62, 0.14), (s * 0.40, 0.52, 0.20), (s * 0.30, 0.50, 0.24)], 0.014, 'velvet', RED, 8) for s in (-1, 1)]; [bulb(p, x, 1.70, 0.10, lin(0.10, 0.10, 0.12), 0.085) for x in (-0.30, 0.0, 0.30)]


if __name__ == "__main__": make()
