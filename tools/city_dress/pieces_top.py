"""What ends up on the roofs of New Nibbling: what was thrown, what blew away, what is hung out to dry. The flat ones lie on the felt.
Blender -b --factory-startup -P tools/city_dress/pieces_top.py [-- name name* ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_street import S, C
from pieces_window import hat, balloon, kite, plane, shoe, RED, BLUE, SUN, CREAM, GREEN, TEAL, PINK, ORANGE, DARK, WOOD, OAK, IRON_
from pieces_yard import shirt, trousers, linen, TONES
from pieces_shore import ring
from pieces_place import bird
from pieces_alley import duck
ALL.clear()


def patch(p, x, z, w, d, yaw=0, tint=(0.62, 0.62, 0.66), y=0.004, page='bitumen'):
	"""A strip of felt with its seams of tar."""
	p.box((w, 0.010, d), (x, y, z), page, tint, yaw=yaw, soft=0.0, k=0.8); M = p.M; p.M = M @ mat((x, 0, z), yaw); [p.box((w + 0.05, 0.007, 0.07), (0, y + 0.005, s * d / 2), 'plain', (0.016, 0.016, 0.018), soft=0.0, gloss=0.35) for s in (-1, 1)]; [p.box((0.07, 0.007, d + 0.05), (s * w / 2, y + 0.005, 0), 'plain', (0.016, 0.016, 0.018), soft=0.0, gloss=0.35) for s in (-1, 1)]; p.M = M
def puddle(p, x, z, r, seed=0):
	d = np.random.default_rng(seed); a = np.linspace(0, 2 * np.pi, 17)[:-1]; q = r * (1 + 0.22 * np.sin(a * 2 + d.uniform(0, 6)) + 0.14 * np.sin(a * 3 + d.uniform(0, 6))); g = Geo(); v = np.concatenate([[[x, 0.012, z]], np.stack([x + q * np.sin(a) * 1.4, np.full(16, 0.010), z + q * np.cos(a)], 1)]); g.put(v, np.tile([0, 1.0, 0], (17, 1)), v[:, [0, 2]], [[0, 1 + i, 1 + (i + 1) % 16] for i in range(16)], P['plain'], (0.030, 0.034, 0.038), 0.05); p.add(g)
@piece(60, 0)
def roof_felt_a(p): patch(p, -0.7, 0.1, 1.0, 3.2, 0, (0.55, 0.55, 0.58)); patch(p, 0.9, -0.6, 1.5, 1.1, 8, (0.80, 0.78, 0.76)); puddle(p, 0.7, 1.1, 0.62, 3)
@piece(60, 0)
def roof_felt_b(p): patch(p, 0.0, -0.9, 3.4, 1.0, 0, (0.72, 0.72, 0.76)); patch(p, 0.6, 0.6, 0.9, 1.3, -12, (0.50, 0.50, 0.54)); puddle(p, -0.9, 0.7, 0.50, 5); p.box((0.32, 0.02, 0.32), (-0.2, 0.012, 1.4), 'iron', (0.42, 0.42, 0.44), soft=0.0); [p.box((0.30, 0.022, 0.020), (-0.2, 0.014, 1.28 + 0.06 * i), 'plain', (0.02, 0.02, 0.02), soft=0.0) for i in range(5)]
@piece(60, 25)
def roof_lost_a(p):		# the football that ended the summer of the whole street, and what was thrown to get it down
	p.thing('football', (0.2, 0.0, 0.1), 40); shoe(p, (-0.35, 0.0, 0.45), 70, 'canvas', RED); shoe(p, (0.75, 0.03, -0.35), 200, 'leather', (0.40, 0.24, 0.16)); [p.ball((x, 0.033, z), 0.033, 'fur', lin(0.82, 0.94, 0.30), 10, 7) for x, z in ((-0.1, -0.7), (1.05, 0.5), (0.55, 0.85))]; p.thing('baseball', (-0.95, 0.0, 0.7), 0)
@piece(60, 25)
def roof_lost_b(p):		# it flew beautifully
	M = p.M; p.M = M @ mat((0.1, 0.10, 0.0), 24, -78, 0, 1.0); kite(p, 0, 0, 0, 0.55, RED, SUN, 14, 0.1); p.M = M; p.tube([(-0.2, 0.02, 0.5), (-0.7, 0.015, 0.7), (-1.0, 0.015, 0.3), (-0.6, 0.015, -0.1), (-1.1, 0.015, -0.6)], 0.004, 'rope', (1, 1, 1), 4); p.M = M @ mat((0.95, 0.05, -0.55), 40, 0, 0); p.sheet((-0.10, 0.0, 0.16), (0.10, 0.03, 0.0), (0, 0, -0.34), 'plain', (0.93, 0.93, 0.90), back='plain'); p.sheet((0.0, 0.03, 0.16), (0.10, -0.03, 0.0), (0, 0, -0.34), 'plain', (0.86, 0.86, 0.84), back='plain'); p.M = M; duck(p, (0.85, 0, 0.55), 210, 0.8)
@piece(60, 25)
def roof_lost_c(p):		# one umbrella, inside out; one hat, which was sorry to go
	M = p.M; p.M = M @ mat((0.0, 0.42, 0.0), 20, 118, 0); a = np.linspace(0, 2 * np.pi, 17); g = np.array([[(r * math.sin(t), -h, r * math.cos(t)) for t in a] for r, h in ((0.02, 0.0), (0.22, 0.05), (0.42, 0.02), (0.55, -0.10))]); p.add(kit.sheet(g, P['cloth'], TEAL, 1.0, None, 2.0, True)); [p.tube([(0, 0, 0), (0.42 * math.sin(t), -0.02, 0.42 * math.cos(t)), (0.55 * math.sin(t), 0.10, 0.55 * math.cos(t))], 0.004, 'iron', IRON_, 4) for t in a[:-1:2]]; p.tube([(0, 0.02, 0), (0, -0.62, 0), (0.05, -0.68, 0), (0.09, -0.62, 0)], 0.009, 'slats', WOOD, 6); p.M = M
	hat(p, (0.95, 0.0, 0.30), 'straw', yaw=20); p.thing('notebook', (-0.8, 0.0, -0.4), 30)
@piece(80, 40)
def roof_wash(p):		# the wind is free, and up here it is clean
	W_ = 4.2; [p.tube([(s * W_ / 2, 0, 0), (s * W_ / 2, 2.05, 0)], 0.035, 'slats', (0.62, 0.40, 0.26), 8) for s in (-1, 1)]; [p.tube([(s * W_ / 2, 1.95, -0.42), (s * W_ / 2, 1.95, 0.42)], 0.025, 'slats', (0.62, 0.40, 0.26), 6) for s in (-1, 1)]; [p.wall((0.10, 2.0, 0.10), (s * W_ / 2, 1.0, 0)) for s in (-1, 1)]; d = p.dice; f = lambda x: 1.95 - 0.20 * (1 - (2 * x / W_) ** 2)
	for z in (-0.38, 0.38): p.string((-W_ / 2, 1.95, z), (W_ / 2, 1.95, z), 0.20, 14, 0.005, CREAM)
	x = -1.75; i = 0
	while x < 1.6:
		w = float(d.uniform(0.55, 0.95)); m = x + w / 2; z = -0.38 if i % 2 else 0.38; c = TONES[int(d.integers(len(TONES)))]; (shirt(p, m, f(m), 0.95, c, z) if i % 3 == 0 else trousers(p, m, f(m), 0.92, c, z) if i % 3 == 1 else linen(p, m, f(m), w, 1.05, c, 'gingham' if i % 2 else 'cloth', z)); x += w * 0.62; i += 1
	p.thing('basket_b', (0.4, 0, 0.0), 14, solid=True); p.pile(['sack'], (0.4, 0.16, 0.0), 0.05, 0.05, 1, 1, 0.42)
@piece(60, 30)
def roof_stars(p):		# whoever sits here knows where the moon keeps the cheese
	p.thing('chair_school', (0.0, 0, 0.35), 180, solid=True); p.seat((0.0, 0.44, 0.35), 180, 0.8); M = p.M; p.M = M @ mat((0.0, 1.10, -0.55), 28, -38, 0); p.tube([(0, 0, -0.42), (0, 0, 0.55)], 0.060, 'brass', (1, 1, 1), 16); p.tube([(0, 0, 0.55), (0, 0, 0.72)], 0.078, 'brass', (0.9, 0.85, 0.8), 16); p.tube([(0, 0, -0.56), (0, 0, -0.42)], 0.030, 'plain', DARK, 10); p.M = M
	[p.tube([(0.0, 1.05, -0.55), (0.42 * S(a), 0, -0.55 + 0.42 * C(a))], 0.018, 'slats', (0.60, 0.38, 0.24), 6) for a in (0, 120, 240)]; p.wall((0.7, 1.2, 0.7), (0, 0.6, -0.55)); p.thing('crate', (0.85, 0, 0.1), 12, solid=True); p.thing('lantern_oil', (0.62, 0.33, 0.1), 0, k=1.1); p.light((0.62, 0.47, 0.1), 0.035); p.board('round_nibble', (1.05, 0.55, 0.10), 0.36, 0.36, -30, -14, 0, 0.01); p.thing('teapot', (0.88, 0.33, 0.16), 60); p.thing('notebook', (0.30, 0.0, 0.62), 20)
@piece(60, 25)
def roof_gulls(p): bird(p, (-0.3, 0, 0.1), 30, 1.0, True); bird(p, (0.35, 0, -0.2), 210, 0.9, True); bird(p, (0.1, 0, 0.55), 120, 1.0, False); [p.lathe([(0.03, 0), (0, 0.004)], (x, 0.006, z), 'plain', (0.85, 0.85, 0.80), 9) for x, z in ((-0.6, 0.3), (0.0, -0.4), (0.7, 0.4), (-0.2, 0.7), (0.5, 0.1), (-0.8, -0.3))]; p.thing('croissant', (0.0, 0.0, 0.12), 40)


if __name__ == "__main__": make()
