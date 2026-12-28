"""What New Nibbling does not show its guests: loading bays, back doors, washing, pipes; and what stands on its roofs. Blender -b --factory-startup -P tools/city_dress/pieces_yard.py [-- name name* ...]
Everything called back_ hangs on or stands before a wall whose face is z = 0; everything called line_ goes from wall to wall along x; everything called roof_ stands on a flat roof."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
from pieces_street import S, C, bag, carton, crumbs, cone, wheelie, pallet
ALL.clear()
IRON_, ZINC, DARK, RUST_ = (0.30, 0.31, 0.32), (0.62, 0.65, 0.66), (0.055, 0.058, 0.062), (0.34, 0.17, 0.09)
def pipe(p, path, r=0.03, page='plate', tint=(0.75, 0.78, 0.80), sides=8, clips=True): p.tube(path, r, page, tint, sides); [p.box((r * 3.2, 0.03, r * 3.2), (q[0], q[1], q[2]), 'iron', IRON_, soft=0.004) for q in path[1:-1]] if clips else None


# ---- on the walls of the alleys -------------------------------------------------------------------------------------------------------------------------
def fan(p, at, r):
	"""A dark hole with a fan in it and a grille of wire before it, looking to +z."""
	M = p.M; p.M = M @ mat(at); D = (0.045, 0.048, 0.05); p.lathe([(r, 0.0), (0, 0.0005)], (0, 0, 0), 'plain', D, 18, pitch=90, gloss=0.9); p.lathe([(r * 1.10, 0), (r * 1.08, 0.022), (r, 0.024), (r * 0.98, 0.002)], (0, 0, 0), 'plain', (0.60, 0.60, 0.57), 18, pitch=90, gloss=0.6)
	for i in range(5): p.box((r * 0.36, r * 0.86, 0.004), (0.46 * r * math.sin(i * 1.2566), 0.46 * r * math.cos(i * 1.2566), 0.008), 'plain', (0.19, 0.20, 0.21), roll=-72.0 * i, yaw=0, soft=0.0, gloss=0.5, skip='')
	p.lathe([(r * 0.20, 0.010), (r * 0.16, 0.022), (0, 0.024)], (0, 0, 0), 'plain', (0.30, 0.31, 0.32), 10, pitch=90, gloss=0.5)
	for q in (0.36, 0.60, 0.82): p.lathe([(r * q + 0.006, 0.026), (r * q - 0.006, 0.026)], (0, 0, 0), 'plain', (0.66, 0.66, 0.63), 18, pitch=90, gloss=0.5)
	for i in range(4): p.box((0.011, r * 2.0, 0.003), (0, 0, 0.025), 'plain', (0.66, 0.66, 0.63), roll=45.0 * i + 10, soft=0.0, gloss=0.5)
	p.M = M
def cooler(p, x, y, z=0.0, k=1.0, tint=(0.80, 0.80, 0.76)):
	"""One of those that drip on people: a box with a fan, on two brackets."""
	w, h, d = 0.86 * k, 0.62 * k, 0.34 * k; p.box((w, h, d), (x, y, z + d / 2 + 0.10), 'paint', tint, soft=0.02, k=1.0); p.box((w * 0.98, h * 0.94, 0.012), (x, y, z + d + 0.104), 'paint', np.array(tint) * 0.8, soft=0.0); fan(p, (x - 0.12 * k, y, z + d + 0.112), 0.245 * k); p.box((w * 0.20, h * 0.80, 0.014), (x + w * 0.37, y, z + d + 0.112), 'louvre', (0.8, 0.8, 0.78), soft=0.0, k=1.5)
	for s in (-1, 1): p.tube([(x + s * w * 0.34, y - h / 2 - 0.02, z), (x + s * w * 0.34, y - h / 2 - 0.02, z + d + 0.10)], 0.018, 'iron', IRON_, 5); p.tube([(x + s * w * 0.34, y - h / 2 - 0.26, z + 0.01), (x + s * w * 0.34, y - h / 2 - 0.03, z + d)], 0.014, 'iron', IRON_, 5)
	p.tube([(x + w * 0.44, y - h * 0.3, z + 0.10), (x + w * 0.52, y - h * 0.34, z + 0.05), (x + w * 0.54, y - h * 0.9, z + 0.035), (x + w * 0.54, y - h * 1.9, z + 0.035)], 0.016, 'plain', (0.72, 0.70, 0.64), 6)
@piece(75, 40)
def back_coolers_a(p): cooler(p, -0.55, 0.0); cooler(p, 0.62, 0.34, k=0.9)
@piece(75, 40)
def back_coolers_b(p): [cooler(p, (-1) ** i * 0.12 + p.dice.uniform(-0.1, 0.1), i * 1.75, k=0.95) for i in range(3)]; pipe(p, [(0.85, -1.6, 0.05), (0.85, 0.4, 0.05), (0.85, 2.2, 0.05), (0.85, 4.4, 0.05)], 0.028)
@piece(80, 40)
def back_pipes_a(p):		# water, gas and somebody's idea
	for i, (x, r, t) in enumerate(((-0.42, 0.055, (0.55, 0.56, 0.55)), (-0.22, 0.035, (0.80, 0.62, 0.20)), (0.0, 0.028, (0.65, 0.30, 0.18)), (0.16, 0.022, ZINC))): p.tube([(x, 0, r + 0.02), (x, 2.4 + i * 0.3, r + 0.02), (x + (0.5 if i == 2 else 0.0), 2.9 + i * 0.3, r + 0.02), (x + (0.5 if i == 2 else 0.0), 5.6, r + 0.02)], r, 'plate', t, 8); [p.box((r * 3, 0.035, r * 2 + 0.03), (x, y, r + 0.01), 'iron', IRON_, soft=0.004) for y in (0.6, 1.7, 2.3)]
	for i in range(3): y = 0.75 + i * 0.52; p.box((0.34, 0.40, 0.18), (0.62, y, 0.10), 'paint', (0.29, 0.30, 0.29), soft=0.02); p.lathe([(0.10, 0), (0.105, 0.02), (0.09, 0.03)], (0.62, y + 0.06, 0.19), 'brass', (1, 1, 1), 14, pitch=90); p.lathe([(0.088, 0), (0, 0)], (0.62, y + 0.06, 0.215), 'plain', (0.85, 0.84, 0.78), 14, pitch=90); p.box((0.012, 0.07, 0.004), (0.62 + 0.015 * i, y + 0.08, 0.218), 'plain', (0.7, 0.05, 0.05), roll=-30 + i * 40, soft=0.0); p.tube([(0.45, y - 0.1, 0.06), (0.30, y - 0.1, 0.05), (0.16, y - 0.2, 0.04)], 0.012, 'plate', ZINC, 5)
	p.ball((-0.22, 1.15, 0.12), 0.05, 'plain', (0.8, 0.1, 0.05), 10, 6, 0.5)
@piece(80, 40)
def back_pipes_b(p):
	p.tube([(-0.5, 0.0, 0.10), (-0.5, 3.2, 0.10), (-0.1, 3.9, 0.10), (-0.1, 6.4, 0.10)], 0.085, 'plate', (0.60, 0.62, 0.62), 10); [p.lathe([(0.098, 0), (0.098, 0.05)], (-0.5, y, 0.10), 'iron', IRON_, 12) for y in (0.4, 1.7, 2.9)]; p.tube([(0.3, 0.3, 0.05), (0.3, 1.2, 0.05), (0.7, 1.2, 0.05), (0.7, 2.6, 0.05), (0.2, 2.6, 0.05), (0.2, 5.2, 0.05)], 0.026, 'plate', (0.72, 0.34, 0.20), 7); p.thing('box_power', (0.55, 0.42, 0.0), 0); p.lathe([(0.02, 0), (0.09, 0.012), (0.10, 0.03), (0.02, 0.04)], (0.3, 0.95, 0.10), 'plain', (0.65, 0.07, 0.05), 12, pitch=90); [p.tube([(0.3 + 0.08 * C(a), 0.95 + 0.08 * S(a), 0.115), (0.3, 0.95, 0.115)], 0.008, 'plain', (0.65, 0.07, 0.05), 4) for a in range(0, 360, 72)]
@piece(85, 40)
def back_ducts(p):		# from a kitchen that fries everything
	for i in range(3): p.thing('duct_long', (0.0, 1.0 + i * 1.75, 0.36), 0, -90, 0, 1.0)
	p.thing('duct_vent', (0, 0.62, 0.62), 0, k=1.0); p.box((0.52, 0.70, 0.40), (0, 0.66, 0.36), 'paint', (0.32, 0.33, 0.33), soft=0.012); [p.box((0.95, 0.04, 0.05), (0, y, 0.05), 'iron', IRON_, soft=0.004) for y in (1.1, 2.8, 4.5)]; p.tube([(0.5, 0.2, 0.04), (0.5, 5.4, 0.04)], 0.018, 'plate', ZINC, 6)
def shutter(p, w, h, tint=(0.8, 0.8, 0.78), open_=0.0, page='louvre'):
	"""A roller shutter in a frame; open_ says how much of it is up."""
	p.box((w + 0.24, 0.34, 0.30), (0, h + 0.12, 0.15), 'plate', np.array(tint) * 0.9, soft=0.03); [p.box((0.10, h, 0.14), (s * (w / 2 + 0.05), h / 2, 0.07), 'iron', IRON_, soft=0.008) for s in (-1, 1)]; low = h * open_; p.sheet((-w / 2, low, 0.05), (w, 0, 0), (0, h - low, 0), page, tint, hi=(w * 0.7, (h - low) * 0.7)); p.box((w, 0.07, 0.06), (0, low + 0.03, 0.06), 'iron', IRON_, soft=0.01); 
	if open_ > 0.05: p.sheet((-w / 2, 0.0, 0.012), (w, 0, 0), (0, low, 0), 'plain', (0.02, 0.02, 0.022), gloss=1.0)
@piece(95, 50)
def back_dock(p):		# where the lorries put their noses: a platform, a shutter that sticks, rubber buffers
	w, d, h = 4.2, 1.5, 0.95; p.box((w, h, d), (0, h / 2, d / 2), 'concrete', (0.72, 0.71, 0.68), soft=0.02, k=0.5, solid=True); [p.box((0.16, 0.42, 0.12), (x, h - 0.26, d + 0.06), 'plain', (0.03, 0.03, 0.03), soft=0.02) for x in (-1.2, -0.4, 0.4, 1.2)]; p.box((w + 0.02, 0.10, 0.02), (0, h - 0.05, d + 0.005), 'check', (1.0, 0.72, 0.08), soft=0.0, k=3.0); M = p.M; p.M = M @ mat((0, h, 0)); shutter(p, 2.6, 2.7, (0.55, 0.62, 0.60), 0.22); p.M = M
	for i in range(4): p.box((0.75, 0.05, 0.28), (w / 2 + 0.42, h - 0.12 - i * 0.24, 0.20 + i * 0.29), 'grate', (0.5, 0.5, 0.5), soft=0.004, k=3.0)
	p.wall((0.8, 0.05, 1.5), (w / 2 + 0.42, h * 0.46, 0.62), 0, 39.5); [p.box((0.03, 0.22, 1.42), (w / 2 + 0.42 + s * 0.38, h * 0.42, 0.62), 'iron', IRON_, pitch=39.5, soft=0.004) for s in (-1, 1)]; p.tube([(w / 2 + 0.78, 0.95, 1.10), (w / 2 + 0.78, 1.85, 0.05), (w / 2 + 0.78, 0.95, 0.05)], 0.02, 'iron', (0.9, 0.6, 0.1), 6); p.tube([(w / 2 + 0.78, 0.0, 1.10), (w / 2 + 0.78, 0.95, 1.10)], 0.02, 'iron', (0.9, 0.6, 0.1), 6)
	p.board('sign_works', (-1.75, h + 1.75, 0.03), 0.62, 0.44); carton(p, (-1.5, h, 0.45), (0.55, 0.42, 0.42), 12, False); carton(p, (-1.45, h + 0.42, 0.42), (0.42, 0.30, 0.34), -8); p.thing('trolley', (1.62, h, 0.35), -160); p.wall((0.6, 0.8, 0.5), (-1.5, h + 0.4, 0.45)); p.thing('wlamp_a', (1.62, h + 2.05, 0.07), 0); p.light((1.62, h + 2.27, 0.08), 0.045)
@piece(80, 40)
def back_door_a(p): p.box((1.18, 2.24, 0.06), (0, 1.12, 0.03), 'iron', (0.25, 0.26, 0.26), soft=0.012); p.box((1.0, 2.10, 0.05), (0, 1.05, 0.07), 'paint', lin(0.24, 0.34, 0.32), soft=0.012, k=0.6); p.box((0.80, 0.28, 0.012), (0, 0.24, 0.10), 'chrome', (0.6, 0.6, 0.6), soft=0.0); p.tube([(-0.40, 0.98, 0.10), (-0.40, 0.98, 0.17), (-0.22, 0.98, 0.17)], 0.014, 'chrome', (0.8, 0.8, 0.8), 6); p.box((1.35, 0.10, 0.55), (0, 0.05, 0.28), 'concrete', (0.7, 0.69, 0.66), soft=0.015, k=0.8, solid=True); p.thing('wlamp_b', (0, 2.42, 0.13)); p.light((0, 2.478, 0.19), 0.042); p.board('sign_crumbs', (0.0, 1.55, 0.10), 0.42, 0.30); p.thing('broom', (0.80, 0, 0.10), 0, -5); p.thing('bucket', (0.85, 0, 0.42), 40)
@piece(80, 40)
def back_door_b(p): shutter(p, 2.1, 2.35, lin(0.52, 0.60, 0.66), 0.0); p.print_('dino_night', (-0.55, 0.75, 0.056), (0.62, 0.02, 0), (-0.02, 0.88, 0)); p.print_('gnomes', (0.18, 0.62, 0.057), (0.60, -0.03, 0), (0.03, 0.85, 0)); p.thing('wlamp_a', (1.35, 1.95, 0.07)); p.light((1.35, 2.17, 0.08), 0.045)
@piece(80, 40)
def back_vent(p): p.box((0.92, 0.72, 0.10), (0, 0, 0.05), 'iron', IRON_, soft=0.012); p.sheet((-0.40, -0.30, 0.104), (0.80, 0, 0), (0, 0.60, 0), 'louvre', (0.6, 0.6, 0.58), hi=(0.8, 0.6))
@piece(70, 30)
def back_mouse(p):		# number 0, Skirting Board Lane
	p.box((0.34, 0.40, 0.03), (0, 0.20, 0.015), 'planks_paint', lin(0.86, 0.30, 0.24), soft=0.01, k=4.0); p.lathe([(0.17, 0), (0.17, 0.03), (0.0, 0.03)], (0, 0.40, 0.0), 'planks_paint', lin(0.86, 0.30, 0.24), 16, pitch=90, k=4.0); p.lathe([(0.10, 0), (0.0, 0)], (0, 0.40, 0.034), 'glow', (1.0, 0.72, 0.36), 14, pitch=90, gloss=GLOW + 0.5); [p.box((0.012, 0.18, 0.008), (0, 0.40, 0.038), 'plain', (0.9, 0.9, 0.85), roll=r, soft=0.0) for r in (0, 90)]; p.ball((0.11, 0.20, 0.045), 0.014, 'brass', (1, 1, 1), 8, 6); p.box((0.42, 0.04, 0.16), (0, 0.02, 0.10), 'stone_white', (0.9, 0.9, 0.88), soft=0.008, k=4.0); p.box((0.24, 0.008, 0.11), (0, 0.044, 0.12), 'hessian', (0.75, 0.52, 0.32), soft=0.0, k=4.0)
	p.tube([(0.30, 0, 0.12), (0.30, 0.42, 0.12)], 0.008, 'iron', DARK, 6); p.lathe([(0.03, 0), (0.035, 0.07), (0.0, 0.09)], (0.30, 0.42, 0.12), 'glow', (1.0, 0.78, 0.45), 8, gloss=GLOW + 0.9); p.box((0.07, 0.05, 0.10), (-0.29, 0.30, 0.06), 'plain', lin(0.75, 0.10, 0.08), soft=0.012); p.tube([(-0.29, 0, 0.06), (-0.29, 0.28, 0.06)], 0.008, 'slats', (0.8, 0.6, 0.4), 5); p.thing('rat', (0.18, 0.0, 0.30), 200, k=0.8); [p.ball((x, 0.05, 0.05), 0.045, 'moss', (0.7, 1.0, 0.5), 8, 6) for x in (-0.20, 0.215)]; p.thing('bun', (-0.10, 0.045, 0.24), 30, k=0.5)

# ---- from wall to wall ----------------------------------------------------------------------------------------------------------------------------------
def shirt(p, x, y, k, tint, z=0.0, code=FLAG):		# a T shirt, pegged by its shoulders
	q = [(-0.22, 0), (0.22, 0), (0.22, -0.38), (0.36, -0.32), (0.42, -0.46), (0.24, -0.60), (0.09, -0.62), (0, -0.57), (-0.09, -0.62), (-0.24, -0.60), (-0.42, -0.46), (-0.36, -0.32), (-0.22, -0.38)]; g = Geo(); v = np.array([(x - a * k, y - (0.62 + b) * k, z) for a, b in q]); n = len(q); g.put(v, np.tile([0, 0, 1.0], (n, 1)), v[:, :2] * 2.0, [[0, 2, 1], [0, 12, 2], [12, 3, 2], [12, 11, 3], [11, 4, 3], [11, 10, 4], [10, 5, 4], [10, 9, 5], [9, 6, 5], [9, 8, 6], [8, 7, 6]], P['cloth'], tint, code + np.clip(-v[:, 1] + y, 0, 1) * 0.6 / k); b = g.copy(); b.n = -b.n; b.t = b.t[:, ::-1]; g.add(b); p.add(g)
def trousers(p, x, y, k, tint, z=0.0):
	q = [(-0.19, 0), (0.19, 0), (0.24, -0.92), (0.05, -0.92), (0, -0.30), (-0.05, -0.92), (-0.24, -0.92)]; g = Geo(); v = np.array([(x + a * k, y + b * k, z) for a, b in q]); g.put(v, np.tile([0, 0, 1.0], (7, 1)), v[:, :2] * 2.0, [[0, 4, 1], [1, 4, 2], [2, 4, 3], [0, 6, 4], [6, 5, 4]], P['cloth'], tint, FLAG + np.clip(-v[:, 1] + y, 0, 1) * 0.6); b = g.copy(); b.n = -b.n; b.t = b.t[:, ::-1]; g.add(b); p.add(g)
def linen(p, x, y, w, h, tint, page='cloth', z=0.0): p.cloth([(x - w / 2, y - h, z), (x + w / 2, y - h, z), (x + w / 2, y, z), (x - w / 2, y, z)], page, tint, FLAG, (0.75, 0.75, 0.0, 0.0), 0.02, 4, 4, k=2.0)
TONES = [lin(0.86, 0.22, 0.18), lin(0.95, 0.75, 0.25), lin(0.22, 0.45, 0.62), lin(0.93, 0.92, 0.88), lin(0.35, 0.58, 0.38), lin(0.82, 0.45, 0.60), lin(0.93, 0.92, 0.88), lin(0.25, 0.28, 0.42)]
def washing(w, seed):
	@piece(90, 45, 'line_wash_%d%s' % (w, 'ab'[seed]))
	def f(p):
		d = p.dice; sag = 0.05 * w; at = lambda x: -4 * sag * (0.25 - (x / w) ** 2)
		p.string((-w / 2, 0, 0), (w / 2, 0, 0), sag, 12, 0.006, (0.75, 0.74, 0.70)); [p.lathe([(0.05, -0.02), (0.05, 0.02)], (s * (w / 2 - 0.06), 0, 0), 'iron', IRON_, 10, pitch=90) for s in (-1, 1)]; x = -w / 2 + 0.55; i = seed * 3
		while x < w / 2 - 0.55:
			c = TONES[(i * 5 + seed) % 8]; q = (i + seed) % 7; y = at(x)
			if q in (0, 4): shirt(p, x, y, d.uniform(0.85, 1.05), c); u = 0.62
			elif q == 1: linen(p, x + 0.28, at(x + 0.28), 1.15, 1.25, TONES[3], 'cloth' if seed else 'gingham'); u = 1.40
			elif q == 2: trousers(p, x, y, 0.95, lin(0.25, 0.35, 0.55)); u = 0.58
			elif q == 3: [linen(p, x - 0.12 + j * 0.16, y, 0.10, 0.30, TONES[(i + j) % 8], 'stripes') for j in range(3)]; u = 0.60
			elif q == 5: linen(p, x, y, 0.55, 0.62, c, 'knit'); u = 0.70
			else: trousers(p, x, y, 0.50, lin(0.95, 0.93, 0.90)); trousers(p, x + 0.36, at(x + 0.36), 0.50, TONES[(i * 3) % 8]); u = 0.85		# long johns, one pair with hearts
			[p.box((0.012, 0.06, 0.02), (x + e, at(x + e) + 0.01, 0), 'slats', (0.9, 0.7, 0.45), soft=0.0) for e in (-0.12, 0.12)]; x += u + d.uniform(0.05, 0.25); i += 1
for _w in (3, 4, 5, 6, 8): washing(_w, 0); washing(_w, 1)
def cables(w):
	@piece(80, 0, 'line_cables_%d' % w)
	def f(p): [p.string((-w / 2, 0.3 * i, 0.05 * i), (w / 2, 0.22 * i - 0.1, -0.08 * i), 0.10 * w * (0.5 + 0.25 * i), 10, 0.010 - 0.002 * i, (0.03, 0.03, 0.03)) for i in range(3)]; p.string((w * 0.18, -0.06 * w, 0), (w * 0.18, -0.06 * w - 0.02, 0), 0, 2); p.tube([(w * 0.18, -0.052 * w, 0), (w * 0.18, -0.052 * w - 0.35, 0.0)], 0.005, 'plain', (0.6, 0.55, 0.5), 4); [p.thing('boots', (w * 0.18, -0.052 * w - 0.55, 0.0), 30, 0, 160, 0.40)]
for _w in (4, 6, 8): cables(_w)
def duct_over(w):
	@piece(90, 45, 'line_duct_%d' % w)
	def f(p): p.box((w, 0.46, 0.52), (0, 0, 0), 'paint', (0.34, 0.35, 0.35), soft=0.012, k=0.6); [p.box((0.05, 0.52, 0.58), (x, 0, 0), 'paint', (0.27, 0.28, 0.28), soft=0.006) for x in np.arange(-w / 2 + 0.4, w / 2, 1.1)]; [p.tube([(x, 0.26, z), (x, 1.2, z)], 0.010, 'iron', IRON_, 4) for x in (-w * 0.3, w * 0.3) for z in (-0.2, 0.2)]
duct_over(5)
@piece(110, 60)
def gate_alley(p):		# an iron bow over the way in, 3 m wide, with a lamp
	for s in (-1, 1): p.tube([(s * 1.55, 0, 0), (s * 1.55, 3.0, 0)], 0.045, 'iron', DARK, 8, solid=True)
	a = np.linspace(0, math.pi, 17); [p.tube([(-1.55 * math.cos(t) * q, 3.0 + 0.75 * math.sin(t) * q, 0) for t in a], r, 'iron', DARK, 6) for q, r in ((1.0, 0.035), (0.84, 0.02))]; [p.tube([(-1.55 * math.cos(t) * 0.84, 3.0 + 0.75 * math.sin(t) * 0.84, 0), (-1.55 * math.cos(t), 3.0 + 0.75 * math.sin(t), 0)], 0.012, 'iron', DARK, 4) for t in a]; p.thing('lamp_ceiling', (0, 2.62, 0), 0, k=1.25); p.light((0, 2.68, 0), 0.07)


# ---- on the ground in the yards -------------------------------------------------------------------------------------------------------------------------
@piece(90, 45)
def yard_kegs(p): [p.thing('barrel_a', (x, y, z), a, k=0.72, solid=y == 0) for x, y, z, a in ((-0.42, 0, 0, 10), (0.18, 0, 0.05, 70), (0.76, 0, -0.06, 130), (-0.12, 0.66, 0.02, 40), (0.47, 0.66, 0.0, 190))]; p.thing('trolley', (1.45, 0, 0.1), -25, solid=True)
@piece(90, 45)
def yard_shed(p):		# a lean-to of doors and hope
	p.box((2.2, 0.05, 1.5), (0, 2.02, 0.75), 'iron_worn', (0.8, 0.75, 0.70), pitch=9, soft=0.0, k=0.8); [p.box((0.08, 1.95 + (0.16 if z < 0.5 else -0.05), 0.08), (x, 0.97 + (0.08 if z < 0.5 else 0), z), 'slats', (0.42, 0.28, 0.18), soft=0.004) for x in (-1.0, 1.0) for z in (0.06, 1.38)]; p.box((0.95, 1.80, 0.05), (-0.55, 0.9, 1.40), 'planks_blue', (1, 1, 1), soft=0.004, k=0.8); p.box((0.05, 1.80, 1.3), (-1.0, 0.92, 0.72), 'planks_rough', (0.8, 0.75, 0.7), soft=0.0, k=0.8, turn=True); p.box((0.05, 1.80, 1.3), (1.0, 0.92, 0.72), 'planks_paint', lin(0.6, 0.75, 0.62), soft=0.0, k=0.8, turn=True); p.box((2.1, 1.9, 0.03), (0, 0.95, 0.03), 'planks_rough', (0.7, 0.65, 0.6), soft=0.0, k=0.8, turn=True); p.wall((2.2, 2.05, 1.45), (0, 1.02, 0.72)); p.thing('spinning_wheel', (0.45, 0, 0.75), 20, k=0.9); p.board('sign_goat', (-0.55, 1.45, 1.44), 0.56, 0.40)
@piece(95, 45)
def yard_garden(p):		# tomatoes, officially
	for x, z in ((-0.95, 0), (0.95, 0)):
		p.box((1.5, 0.42, 0.75), (x, 0.21, z), 'slats', (0.50, 0.34, 0.22), soft=0.012, k=1.0, solid=True); p.box((1.38, 0.03, 0.63), (x, 0.42, z), 'earth', (0.8, 0.75, 0.7), soft=0.0, k=1.0)
		for i in range(4): u = x - 0.52 + i * 0.35; p.tube([(u, 0.4, z), (u + 0.02, 1.45, z)], 0.010, 'slats', (0.8, 0.62, 0.4), 4); p.thing('plant_small' if i % 2 else 'nettle', (u, 0.43, z), i * 70, k=1.1 if i % 2 else 1.3, plain=1); p.pile(['apple_c'], (u, 0.85, z + 0.05), 0.12, 0.05, 2, 1, 0.55)
	p.thing('can_water', (0.0, 0, 0.35), 40); p.thing('gnome', (0.05, 0, -0.15), 15); p.board('card_onion', (-0.95, 0.62, 0.40), 0.26, 0.16, pitch=-15); p.thing('hose', (1.95, 0, 0.1), 60); p.thing('soil_bag', (-2.0, 0, 0.0), 80, solid=True)
@piece(90, 45)
def yard_rest(p):		# where the cooks sit
	pallet(p, (0, 0, 0), 0); pallet(p, (0, 0.15, 0), 4); p.wall((1.2, 0.30, 0.9), (0, 0.15, 0)); p.thing('stool_round', (-1.0, 0, 0.1), 0, k=0.8, solid=True); p.thing('crate', (1.05, 0, 0.1), 10, solid=True); p.thing('teapot', (0.1, 0.30, 0.05), 40); p.thing('teacup', (-0.25, 0.30, 0.15), 10); p.thing('radio', (0.32, 0.30, -0.15), -10, k=0.7); p.seat((-1.0, 0, 0.1), 90, 0); p.seat((1.05, 0, 0.1), -90, 0); p.thing('bucket', (1.6, 0, -0.1), 0); crumbs(p, 6, 1.4, 0.8)
@piece(90, 45)
def yard_wood(p): [[p.tube([(-0.62, 0.11 + r * 0.17, -0.42 + (i + 0.5 * (r % 2)) * 0.20), (0.62, 0.11 + r * 0.17, -0.42 + (i + 0.5 * (r % 2)) * 0.20)], 0.098, 'bark', (0.8, 0.68, 0.55), 9) for i in range(5 - r % 2)] for r in range(5)]; p.wall((1.25, 0.95, 1.0), (0, 0.47, 0)); p.thing('basket_b', (1.05, 0, 0.1), 20)


# ---- on the roofs ---------------------------------------------------------------------------------------------------------------------------------------
def tank(p, r=1.05, tint=(0.62, 0.42, 0.28), leg=1.9):
	for a in (45, 135, 225, 315): x, z = 0.74 * r * S(a) * 1.35, 0.74 * r * C(a) * 1.35; p.box((0.12, leg, 0.12), (x, leg / 2, z), 'iron', RUST_, soft=0.01); b = a + 90; u, v = 0.74 * r * S(b) * 1.35, 0.74 * r * C(b) * 1.35; p.tube([(x, 0.15, z), (u, leg - 0.1, v)], 0.02, 'iron', RUST_, 5); p.tube([(u, 0.15, v), (x, leg - 0.1, z)], 0.02, 'iron', RUST_, 5); p.box((0.30, 0.06, 0.30), (x, 0.03, z), 'concrete', (0.7, 0.7, 0.68), soft=0.0)
	[p.box((2.3 * r, 0.12, 0.10), (0, leg + 0.03, z * r), 'slats', (0.4, 0.28, 0.2), soft=0.004) for z in (-0.75, -0.25, 0.25, 0.75)]; p.lathe([(r, leg + 0.09), (r * 0.985, leg + 2.35)], (0, 0, 0), 'planks_worn', tint, 26, k=0.8); [p.lathe([(r * 1.006 + 0.012, leg + y), (r * 1.006 + 0.012, leg + y + 0.05)], (0, 0, 0), 'iron', RUST_, 26) for y in (0.25, 0.62, 1.05, 1.55, 2.08)]; p.lathe([(r + 0.16, leg + 2.30), (r + 0.17, leg + 2.36), (0.10, leg + 3.05), (0, leg + 3.08)], (0, 0, 0), 'roof_slate', (0.75, 0.70, 0.66), 22, k=1.0); p.ball((0, leg + 3.12, 0), 0.08, 'iron', RUST_, 8, 6); p.tube([(0.2, leg, 0), (0.2, 0, 0)], 0.05, 'plate', ZINC, 8)
	[p.tube([(r + 0.10, 0.1, s * 0.2), (r + 0.10, leg + 2.4, s * 0.2)], 0.018, 'iron', RUST_, 5) for s in (-1, 1)]; [p.tube([(r + 0.10, y, -0.2), (r + 0.10, y, 0.2)], 0.012, 'iron', RUST_, 4) for y in np.arange(0.35, leg + 2.3, 0.32)]; p.drum((0, leg / 2 + 1.5, 0), r * 0.95, leg + 3.0)
@piece(220, 120)
def roof_tank_a(p): tank(p)
@piece(220, 120)
def roof_tank_b(p):		# with a face: the children of the house insisted
	tank(p, 1.25, (0.45, 0.50, 0.46), 2.2); p.wrap('take_a_bite', 1.292, 0, 3.0, 2.72, 1.5, 14)
@piece(130, 60)
def roof_vents(p):		# two mushrooms, a bent pipe and a box that hums
	for x, z, r, h in ((-0.9, 0.3, 0.17, 0.85), (-0.35, -0.4, 0.13, 0.62)): p.lathe([(r * 1.5, 0), (r * 1.4, 0.06), (r, 0.10), (r, h), (r * 0.9, h)], (x, 0, z), 'plate', ZINC, 14); p.lathe([(r * 1.9, h + 0.02), (r * 1.85, h + 0.08), (r * 0.9, h + 0.24), (0, h + 0.28)], (x, 0, z), 'plate', ZINC, 16); [p.tube([(x + r * 0.95 * S(a), h - 0.02, z + r * 0.95 * C(a)), (x + r * 1.1 * S(a), h + 0.10, z + r * 1.1 * C(a))], 0.010, 'iron', IRON_, 4) for a in (0, 120, 240)]
	p.tube([(0.25, 0, 0.35), (0.25, 0.75, 0.35), (0.30, 0.95, 0.42), (0.38, 1.0, 0.62), (0.42, 0.86, 0.74)], 0.11, 'plate', (0.55, 0.57, 0.56), 12); p.box((1.0, 0.75, 0.75), (1.25, 0.47, -0.1), 'paint', (0.37, 0.38, 0.36), soft=0.03, k=0.8, solid=True); p.box((0.9, 0.10, 0.65), (1.25, 0.05, -0.1), 'slats', (0.4, 0.3, 0.2)); p.sheet((0.85, 0.20, 0.279), (0.80, 0, 0), (0, 0.55, 0), 'louvre', (0.7, 0.7, 0.68), hi=(0.8, 0.55)); p.thing('fan_box', (1.25, 0.87, -0.35), 0, -90, k=1.05, plain=1); p.tube([(0.75, 0.3, 0.0), (0.5, 0.06, 0.0), (-0.9, 0.05, -0.1), (-1.6, 0.05, -0.1)], 0.035, 'plate', (0.72, 0.34, 0.20), 7)
@piece(150, 60)
def roof_aerials(p):		# for seven channels, all of them weather
	for x, h, a in ((-0.5, 2.9, 20), (0.35, 2.2, -50)):
		p.tube([(x, 0, 0), (x, h, 0)], 0.022, 'plate', ZINC, 6); [p.tube([(x + u * S(a) - (0.52 - 0.05 * j) * C(a), h - 0.12, u * C(a) + (0.52 - 0.05 * j) * S(a)), (x + u * S(a) + (0.52 - 0.05 * j) * C(a), h - 0.12, u * C(a) - (0.52 - 0.05 * j) * S(a))], 0.008, 'plate', ZINC, 4) for j, u in enumerate(np.linspace(-0.5, 0.55, 6))]; p.tube([(x - 0.55 * S(a), h - 0.12, -0.55 * C(a)), (x + 0.6 * S(a), h - 0.12, 0.6 * C(a))], 0.012, 'plate', ZINC, 5)
	p.tube([(1.15, 0, 0.1), (1.15, 0.8, 0.1)], 0.035, 'plate', ZINC, 8); p.lathe([(0.0, 0.0), (0.22, 0.03), (0.38, 0.10), (0.48, 0.19), (0.485, 0.20), (0.38, 0.125), (0.20, 0.05), (0.0, 0.025)], (1.15, 0.92, 0.12), 'paint', (0.85, 0.85, 0.83), 22, yaw=25, pitch=52); p.tube([(1.15, 0.85, 0.12), (1.33, 1.22, 0.50)], 0.010, 'iron', IRON_, 4); p.box((0.07, 0.07, 0.10), (1.33, 1.22, 0.50), 'plain', (0.6, 0.6, 0.6), 25, soft=0.01); p.thing('lamp_pipe', (-1.15, 0, 0.2), 30, k=1.2)
@piece(130, 60)
def roof_garden(p):		# beds, a parasol made of four planks and ambition
	p.box((4.2, 0.07, 3.0), (0, 0.035, 0), 'slats', (0.60, 0.42, 0.28), soft=0.004, k=1.0); p.wall((4.2, 0.07, 3.0), (0, 0.035, 0)); p.plain = 1
	for x, z, w, d in ((-1.8, 0, 0.55, 2.7), (1.8, -0.4, 0.55, 1.9), (0, -1.25, 2.6, 0.45)): p.box((w, 0.45, d), (x, 0.29, z), 'slats', (0.42, 0.27, 0.17), soft=0.01, k=1.0, solid=True); p.box((w - 0.08, 0.02, d - 0.08), (x, 0.51, z), 'earth', (0.8, 0.75, 0.7), soft=0.0)
	L = ['calathea_a', 'heather_a', 'gazania_a', 'plant_bush', 'anthurium_a', 'periwinkle_a', 'calathea_b', 'heather_b']; [p.thing(L[i % 8], (-1.8 + p.dice.uniform(-0.1, 0.1), 0.5, -1.15 + i * 0.33), i * 60, k=[1.1, 1.6, 1.3, 0.9, 0.9, 1.3, 1.1, 1.6][i % 8]) for i in range(8)]; [p.thing(L[(i * 3 + 1) % 8], (1.8, 0.5, -1.2 + i * 0.36), i * 80, k=[1.1, 1.6, 1.3, 0.9, 0.9, 1.3, 1.1, 1.6][(i * 3 + 1) % 8]) for i in range(5)]; [p.thing(L[(i * 5 + 2) % 8], (-1.1 + i * 0.37, 0.5, -1.25), i * 50, k=[1.1, 1.6, 1.3, 0.9, 0.9, 1.3, 1.1, 1.6][(i * 5 + 2) % 8]) for i in range(7)]
	p.plain = 0; p.thing('round_table_b', (0.1, 0.07, 0.3), 0, k=0.9, solid=True); [p.thing('cafe_chair', (0.1 + 0.8 * S(a), 0.07, 0.3 + 0.8 * C(a)), a + 180, solid=True) for a in (70, 200, 310)]; [p.seat((0.1 + 0.8 * S(a), 0.07, 0.3 + 0.8 * C(a)), a + 180, -0.75) for a in (70, 200, 310)]; p.string((-1.95, 2.3, 1.4), (1.95, 2.3, 1.4), 0.25, 12, bulbs=9); [p.tube([(x, 0, 1.4), (x, 2.35, 1.4)], 0.025, 'slats', (0.6, 0.42, 0.28), 6) for x in (-1.95, 1.95)]
@piece(130, 60)
def roof_loft(p):		# pigeons live here by appointment
	p.box((2.0, 1.35, 1.2), (0, 1.0, 0), 'slats', lin(0.42, 0.66, 0.60), soft=0.01, k=0.9, solid=True); [p.box((0.10, 0.5, 0.10), (x, 0.2, z), 'slats', (0.5, 0.35, 0.25)) for x in (-0.9, 0.9) for z in (-0.5, 0.5)]; [p.box((2.3, 0.05, 0.86), (0, 1.92, s * 0.36), 'iron_corr', lin(0.80, 0.42, 0.32), pitch=s * 24, soft=0.0, k=1.0) for s in (-1, 1)]
	for r in range(2):
		for i in range(5): x, y = -0.76 + i * 0.38, 0.78 + r * 0.52; p.box((0.22, 0.28, 0.02), (x, y, 0.605), 'plain', (0.02, 0.02, 0.02), soft=0.0); p.lathe([(0.11, 0), (0, 0)], (x, y + 0.14, 0.614), 'plain', (0.02, 0.02, 0.02), 12, pitch=90); p.box((0.32, 0.03, 0.20), (x, y - 0.15, 0.70), 'slats', (0.8, 0.62, 0.45), soft=0.004)
	p.print_('vote_pigeon', (1.006, 0.70, 0.25), (0, 0, -0.5), (0, 0.72, 0)); [p.ball((x, 0.02, z), 0.03, 'plain', (0.9, 0.9, 0.88), 6, 4, 0.2) for x, z in ((0.4, 0.9), (-0.3, 1.0), (0.1, 0.8), (-0.7, 0.85), (0.8, 1.1))]
@piece(130, 60)
def roof_sun(p):		# for sunbathing, or for finding the one hour of it
	def chair(x, z, yaw, tint): M = p.M; p.M = M @ mat((x, 0, z), yaw); [p.tube([(s * 0.29, 0.02, 0.62), (s * 0.29, 0.86, -0.42)], 0.018, 'slats', (0.85, 0.66, 0.46), 5) for s in (-1, 1)]; [p.tube([(s * 0.26, 0.02, -0.45), (s * 0.26, 0.42, 0.30)], 0.018, 'slats', (0.85, 0.66, 0.46), 5) for s in (-1, 1)]; p.cloth([(-0.25, 0.38, 0.34), (0.25, 0.38, 0.34), (0.25, 0.86, -0.42), (-0.25, 0.86, -0.42)], 'stripes', tint, FLAG, (0, 0, 0, 0), 0.16, 3, 5, k=1.0); p.wall((0.6, 0.45, 0.9), (0, 0.22, 0)); p.seat((0, 0, 0), 0, -0.6); p.M = M
	chair(-0.8, 0, 14, lin(0.95, 0.45, 0.40)); chair(0.35, 0.1, -10, lin(0.40, 0.72, 0.80)); p.thing('stool_round', (-0.2, 0, 0.35), 0, k=0.62); p.thing('jug', (-0.2, 0.42, 0.35), 10, k=0.8); p.thing('goblet', (-0.12, 0.42, 0.24), 0, k=0.6); p.thing('duck', (1.1, 0, 0.5), 200, k=1.5); p.thing('radio', (-1.55, 0, 0.3), 30, k=0.8); p.thing('hat_fisher', (0.95, 0, -0.3), 0)
@piece(140, 60)
def roof_solar(p):
	for i in range(3): x = -1.45 + i * 1.45; p.box((1.30, 0.05, 1.05), (x, 0.62, 0), 'paint', (0.31, 0.32, 0.33), pitch=32, soft=0.0); p.sheet((x - 0.61, 0.62 - 0.49 * S(32) + 0.028, 0.49 * C(32) + 0.018), (1.22, 0, 0), (0, 0.98 * S(32), -0.98 * C(32)), 'solar', hi=(1.22, 0.98), gloss=1.0); [p.tube([(x + s * 0.5, 0, -0.42), (x + s * 0.5, 0.90, -0.42)], 0.02, 'plate', ZINC, 5) for s in (-1, 1)]; [p.tube([(x + s * 0.5, 0, 0.42), (x + s * 0.5, 0.36, 0.42)], 0.02, 'plate', ZINC, 5) for s in (-1, 1)]
	p.wall((4.3, 0.9, 0.95), (0, 0.45, 0))
@piece(140, 60)
def roof_hut(p):		# the head of the stairs
	p.box((2.3, 2.4, 2.4), (0, 1.2, 0), 'brick_old', (0.85, 0.80, 0.76), soft=0.0, k=0.6, solid=True); p.box((2.6, 0.10, 2.7), (0, 2.45, 0), 'bitumen', (0.9, 0.9, 0.9), soft=0.01); p.box((1.0, 2.05, 0.06), (0, 1.03, 1.215), 'planks_blue', (0.8, 0.9, 0.9), soft=0.006, k=0.8); p.ball((0.36, 1.02, 1.27), 0.03, 'brass', (1, 1, 1), 8, 6); p.thing('wlamp_b', (0, 2.12, 1.33)); p.light((0, 2.178, 1.39), 0.042); p.thing('plant_bush', (0.85, 0, 1.45), 30, plain=1); p.box((0.8, 0.02, 0.5), (0, 0.01, 1.55), 'hessian', (0.7, 0.5, 0.3), soft=0.0); p.thing('duct_long', (0.2, 2.5, -0.4), 90, k=0.8, plain=1)
@piece(130, 60)
def roof_ducts(p): [p.thing('duct_long', (-1.7 + i * 1.72, 0.16, 0.0), 90, plain=1) for i in range(2)]; p.thing('duct_bend', (1.0, 0.16, 0.0), 90, plain=1); p.box((0.95, 0.9, 0.95), (-3.0, 0.5, 0.0), 'paint', (0.36, 0.37, 0.36), soft=0.03, k=0.8, solid=True); p.thing('fan_box', (-3.0, 0.98, -0.3), 0, -90, k=1.2, plain=1); [p.box((0.9, 0.16, 0.08), (x, 0.08, 0), 'slats', (0.45, 0.32, 0.22)) for x in (-1.9, -0.7, 0.5)]; p.wall((3.4, 0.6, 0.7), (-0.9, 0.36, 0.0))
@piece(130, 50)
def roof_skylight(p):
	p.box((2.4, 0.35, 1.6), (0, 0.175, 0), 'paint', (0.23, 0.25, 0.25), soft=0.01, solid=True)
	for s in (-1, 1): p.sheet((-1.15 * s, 0.35, 0.75 * s), (2.3 * s, 0, 0), (0, 0.62, -0.75 * s), 'plain', (0.115, 0.105, 0.085), gloss=GLOW + 0.95); [p.tube([(x, 0.36, 0.75 * s), (x, 0.99, 0.0)], 0.02, 'iron', IRON_, 4) for x in np.linspace(-1.15, 1.15, 6)]
	p.tube([(-1.17, 0.99, 0), (1.17, 0.99, 0)], 0.03, 'iron', IRON_, 6)
	for s in (-1, 1): g = Geo(); g.put([(s * 1.15, 0.35, 0.75), (s * 1.15, 0.35, -0.75), (s * 1.15, 0.97, 0)], np.tile([s * 1.0, 0, 0], (3, 1)), [(0, 0), (1, 0), (0.5, 0.6)], [[0, 2, 1]] if s < 0 else [[0, 1, 2]], P['paint'], (0.24, 0.26, 0.26), 1.0); p.add(g)
@piece(150, 70)
def roof_stage(p):		# where the band rehearses, to the regret of the fourth floor
	p.box((3.4, 0.22, 2.4), (0, 0.11, 0), 'slats', (0.55, 0.38, 0.26), soft=0.01, k=1.0, solid=True); p.thing('boombox', (-1.2, 0.22, -0.5), 10); p.thing('stool_b', (0.6, 0.22, -0.3), 0, solid=True); p.thing('ukulele', (1.1, 0.22, -0.7), -12, -14); p.thing('megaphone', (-0.2, 0.22, 0.3), 40); p.thing('tv', (-0.6, 0.22, -0.8), 5); p.string((-1.7, 2.1, 1.1), (1.7, 2.1, 1.1), 0.2, 10, bulbs=8, colours=((1, 0.35, 0.25), (1, 0.8, 0.3), (0.4, 0.8, 1.0), (0.5, 1.0, 0.5))); [p.tube([(x, 0, 1.1), (x, 2.15, 1.1)], 0.025, 'slats', (0.6, 0.42, 0.28), 6) for x in (-1.7, 1.7)]; p.board('jelly', (1.35, 0.72, 0.6), 0.5, 0.71, -20, -10)


if __name__ == '__main__': make()
