"""What is made of steel on the fronts of the six shops of Otto's friends (expansions/friends/friend_fronts.gd). fr_case_<id>: the case that carries the sign over the door, and the trough of light that shines up at it; 0 is the wall behind the middle of the sign.
fr_arm: the iron arm for the round sign; 0 is where it leaves the wall, it reaches out along +z. fr_frame: the frame for a poster beside the door; 0 is the middle of its back.
Colours and sizes come from the painter (data/friends/ads.json): run it again after a change there.
Blender -b --factory-startup -P tools/city_dress/pieces_fronts.py [-- name name* ...]"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_shore import ring
ALL.clear()
SAYS = json.load(open(os.path.join(ROOT, 'data', 'friends', 'ads.json'))); FRONT = 0.40        # so far from the wall is the front of the case
def lin(h): return tuple(((int(h[i:i + 2], 16) / 255.0 + 0.055) / 1.055) ** 2.4 for i in (0, 2, 4))
def bolt(p, x, y, z, r=0.013, tint=(0.62, 0.64, 0.66), pitch=90): p.lathe([(r * 1.5, 0), (r * 1.5, 0.002), (r, 0.003), (r, 0.009), (r * 0.7, 0.011), (0, 0.011)], (x, y, z), 'plate', tint, 8, pitch=pitch)


def case(who, w, h, wood, cloth):
	@piece(300, 120, name='fr_case_' + who)
	def _f(p):
		c = lin(wood); edge = lin(cloth); m = FRONT / 2
		p.box((w + 0.09, h + 0.09, FRONT - 0.02), (0, 0, m + 0.01), 'paint', c, soft=0.014, k=0.7, gloss=0.55); p.box((w + 0.13, 0.022, FRONT + 0.05), (0, h / 2 + 0.056, m + 0.02), 'plate', (0.42, 0.44, 0.46), soft=0.004, k=0.6)
		for y in (-1, 1): p.box((w + 0.13, 0.046, 0.070), (0, y * (h / 2 + 0.022), FRONT + 0.018), 'paint', edge, soft=0.010, k=0.7, gloss=0.45)
		for x in (-1, 1): p.box((0.046, h + 0.002, 0.070), (x * (w / 2 + 0.042), 0, FRONT + 0.018), 'paint', edge, soft=0.010, k=0.7, gloss=0.45)
		for x in (-1, 1):		# how it is held: angles at the wall, and four stays that take its weight
			for y in (-0.30, 0.30): p.box((0.030, 0.11, 0.09), (x * (w / 2 + 0.060), y * h, 0.045), 'iron', (0.10, 0.105, 0.11), soft=0.003); p.box((0.10, 0.11, 0.010), (x * (w / 2 + 0.100), y * h, 0.005), 'iron', (0.10, 0.105, 0.11), soft=0.002); [bolt(p, x * (w / 2 + 0.115), y * h + s * 0.032, 0.010) for s in (-1, 1)]
			p.tube([(x * w * 0.36, h / 2 + 0.06, FRONT - 0.05), (x * w * 0.36, h / 2 + 0.44, 0.02)], 0.009, 'iron', (0.12, 0.125, 0.13), 8); p.lathe([(0.045, 0), (0.045, 0.008), (0.020, 0.012), (0.014, 0.030), (0, 0.030)], (x * w * 0.36, h / 2 + 0.445, 0.0), 'iron', (0.12, 0.125, 0.13), 14, pitch=90); ring(p, (x * w * 0.36, h / 2 + 0.072, FRONT - 0.05), 0.016, 0.0055, 'plate', (0.6, 0.62, 0.64), 7, 14, 'x')
		# the trough of light, below and in front; it looks up
		y, z, l = -h / 2 - 0.115, FRONT + 0.30, w * 0.94; p.box((l, 0.012, 0.085), (0, y - 0.022, z), 'paint', c, soft=0.003, k=0.7); p.box((l, 0.052, 0.010), (0, y, z + 0.040), 'paint', c, soft=0.003, k=0.7); p.box((l, 0.040, 0.010), (0, y - 0.006, z - 0.040), 'paint', c, soft=0.003, k=0.7)
		for x in (-1, 1): p.box((0.012, 0.056, 0.092), (x * l / 2, y, z), 'paint', edge, soft=0.003)
		p.tube([(-l / 2 + 0.02, y - 0.002, z), (l / 2 - 0.02, y - 0.002, z)], 0.014, 'glow', (1.0, 0.92, 0.78), 9, gloss=GLOW + 0.9)
		for x in np.linspace(-l * 0.44, l * 0.44, 4): p.tube([(x, -h / 2 - 0.045, FRONT - 0.06), (x, -h / 2 - 0.115, FRONT - 0.02), (x, y - 0.034, FRONT + 0.10), (x, y - 0.034, z)], 0.0095, 'iron', (0.12, 0.125, 0.13), 8)
for _q, _s in SAYS['fronts'].items(): case(_q, *SAYS['sheets']['shop_' + _q]['size'], _s['wood'], _s['cloth'])


@piece(170, 60)
def fr_arm(p):
	I = (0.055, 0.058, 0.062); p.box((0.085, 0.50, 0.016), (0, -0.13, 0.008), 'iron', I, soft=0.004)
	for y in (0.09, -0.02, -0.24, -0.35): bolt(p, 0, y, 0.016, 0.011, I)
	p.tube([(0, 0, 0.01), (0, 0, 1.44)], 0.0165, 'iron', I, 12); p.ball((0, 0, 1.455), 0.030, 'iron', I, 14, 10); p.lathe([(0.024, 0), (0.024, 0.018), (0.018, 0.024)], (0, 0, 1.415), 'iron', I, 12, pitch=90)
	a = np.linspace(0, math.pi / 2, 14); p.tube([(0, -0.32 + 0.30 * math.sin(t), 0.02 + 0.46 * (1 - math.cos(t))) for t in a], 0.0125, 'iron', I, 9)		# the brace, and the curl in it, for beauty
	t = np.linspace(0, 1, 40); q = 2 * math.pi * 1.6 * t; r = 0.105 * (1 - t) ** 0.8 + 0.012; p.tube([(0, -0.125 + r_ * math.sin(b) - 0.0, 0.135 - r_ * math.cos(b)) for r_, b in zip(r, q)], [0.0095 - 0.004 * u for u in t], 'iron', I, 8)
	for z in (0.53, 1.13):		# two shackles with three links each
		ring(p, (0, 0.004, z), 0.024, 0.0055, 'iron', I, 7, 16, 'z')
		for i in range(4): ring(p, (0, -0.036 - i * 0.045, z), 0.0275, 0.0052, 'plate', (0.36, 0.37, 0.39), 7, 14, 'x' if i % 2 == 0 else 'z')


@piece(70, 25)
def fr_frame(p):
	w, h, b = 0.34, 0.51, 0.030; c = (0.062, 0.065, 0.07); p.box((w + 0.02, h + 0.02, 0.018), (0, 0, 0.009), 'planks_dark', (0.6, 0.5, 0.42), soft=0.0)
	for y in (-1, 1): p.box((w + 2 * b, b, 0.036), (0, y * (h + b) / 2, 0.018), 'paint', c, soft=0.006, k=1.6, gloss=0.4); p.box((w + 0.004, 0.005, 0.030), (0, y * (h / 2 - 0.001), 0.018), 'gold', (1.0, 0.86, 0.55), soft=0.001, k=2.0)
	for x in (-1, 1): p.box((b, h, 0.036), (x * (w + b) / 2, 0, 0.018), 'paint', c, soft=0.006, k=1.6, gloss=0.4); p.box((0.005, h + 0.004, 0.030), (x * (w / 2 - 0.001), 0, 0.018), 'gold', (1.0, 0.86, 0.55), soft=0.001, k=2.0)
	for x in (-1, 1): [p.lathe([(0.008, 0), (0.008, 0.002), (0, 0.004)], (x * (w + b) / 2, y * (h + b) / 2, 0.036), 'gold', (1.0, 0.86, 0.55), 10, pitch=90) for y in (-1, 1)]


if __name__ == '__main__': make()
