"""Where every heap of rubbish lies: thick at the foot of the hills and below the tipping edge, thinner on the slopes, in rows on the scrap yard, and never on a road.
Writes data/landfill/heaps.json.      Blender -b --factory-startup -P tools/landfill/layout.py [-- picture.png]"""
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import ROOT, BUILD

PLAN = json.load(open(os.path.join(ROOT, 'data/landfill/plan.json'))); I = json.load(open(os.path.join(ROOT, 'data/terrain/landfill.json'))); N, SP, (OX, OZ) = I['size'], I['spacing'], I['origin']; H = np.fromfile(os.path.join(ROOT, 'data/terrain/landfill.i16'), '<i2').reshape(N, N) * I['height_scale']
import OpenImageIO as oiio
C = oiio.ImageBuf(os.path.join(ROOT, 'assets/terrain/landfill_control.png')).get_pixels(oiio.FLOAT)
WAYS = {k: np.array(v['way']) for k, v in PLAN['roads'].items()}; HALF = {k: v['half'] for k, v in PLAN['roads'].items()}
RADIUS = {'bags_a': 2.3, 'bags_b': 2.0, 'mixed_a': 2.6, 'mixed_b': 2.6, 'mixed_c': 2.6, 'furniture': 2.6, 'appliances': 2.3, 'scrap': 2.6, 'tyres': 1.9, 'cartons': 2.0, 'plastics': 2.0, 'loos': 2.1, 'wood': 2.1, 'spill_a': 2.4, 'spill_b': 2.4, 'spill_c': 2.2, 'spill_d': 1.7}


def height(x, z):
    u = min(max((x - OX) / SP, 0), N - 1.001); v = min(max((z - OZ) / SP, 0), N - 1.001); i, j = int(u), int(v); f, g = u - i, v - j
    return (H[j, i] * (1 - f) + H[j, i + 1] * f) * (1 - g) + (H[j + 1, i] * (1 - f) + H[j + 1, i + 1] * f) * g


def normal(x, z, e=1.6): n = np.array([height(x - e, z) - height(x + e, z), 2 * e, height(x, z - e) - height(x, z + e)]); return n / np.linalg.norm(n)
def cover(x, z): return C[min(max(int((z - OZ) / SP + 0.5), 0), N - 1), min(max(int((x - OX) / SP + 0.5), 0), N - 1)]
def clear(x, z):          # metres to the edge of the nearest road
    return min(np.hypot(w[:, 0] - x, w[:, 1] - z).min() - HALF[k] for k, w in WAYS.items())


def noise(x, z, k, s): return 0.5 + 0.25 * (math.sin(x * k + s) * math.cos(z * k * 1.13 + s * 2.1) + math.sin((x + z) * k * 0.71 + s * 3.7) * math.cos((x - z) * k * 0.83 + s))


# places that are to stay free: x, z, radius
FREE = [(-316, -52, 11.5), (-456, -14, 10.0), (-326, -126, 9.5), (-446, -81, 20.0), (-400, -200, 16), (-506, -196, 14.6), (-470, -196, 14.6), (-506, -160, 14.6), (-509, -118, 8.8), (-500, -118, 8.8), (-491, -118, 8.8), (-424, -178, 13), (-424, -164, 14), (-424, -150, 13), (-466, -149, 6.5), (-456, -142, 6.5), (-440, -203, 6.5), (-461.6, -123.4, 7.4), (-467.4, -167.4, 4.2), (-446, -107.6, 5.6), (-460.5, -104.5, 4.0),
	(-354, -201.4, 5.4), (-369, -205, 4.0), (-362, -209.9, 3.4), (-352.6, -209.9, 2.6), (-330.2, -205, 4.2), (-340.8, -181, 3.4), (-379.6, -183.2, 3.6), (-322.8, -187, 4.0), (-316.4, -203, 3.6), (-424, -201.6, 4.0), (-428, -214.2, 5.2), (-446.2, 72.6, 4.2), (-431, 73, 2.4), (-367.4, 60.4, 3.4), (-409.8, 69.4, 4.0), (-535.6, -121.6, 3.6), (-538, -112.6, 3.6), (-425, -112.4, 5.0), (-541, -174.4, 5.0), (-433.4, -148.6, 1.6), (-416.2, -168.6, 1.6), (-479.6, -176.4, 1.6), (-386.6, -184.6, 1.6), (-428, -166, 13), (-453, -119.6, 2.0), (-467.4, -163, 3.0), (-450.6, -207.2, 2.5), (-487.6, -172.2, 2.5), (-521.4, -181.6, 2.5), (-475.6, -108.6, 2.5),
	(-520.5, -99, 8.2), (-545.5, -95, 7.6), (-457, -95, 5.2), (-384.4, -148, 5.2), (-305, -202, 5.0), *[(-373 + 2.1 * i, 42.0, 3.4) for i in range(11)]]
HEAPS = []


def put(kind, x, z, yaw=None, k=1.0, sink=0.0, lean=0.8, rng=None):
    n = normal(x, z); y = height(x, z); HEAPS.append([kind, round(x, 2), round(float(y) - sink, 2), round(z, 2), round(float(yaw if yaw is not None else rng.uniform(0, 360)), 1), round(float(k), 3), round(float(n[0] * lean), 3), round(float(n[2] * lean), 3)])


def scatter(rng, box, tries, dense, choose, spills=False):
    """Darts: a heap where the last one leaves room, closer together where it is dense."""
    x0, x1, z0, z1 = box; got = 0
    for _ in range(tries):
        x, z = rng.uniform(x0, x1), rng.uniform(z0, z1); d = dense(x, z)
        if d <= 0.02 or rng.random() > d * 1.6: continue
        kind = choose(x, z, rng); r = RADIUS[kind]; k = rng.uniform(0.85, 1.22)
        if any((x - a) ** 2 + (z - b) ** 2 < (q + r * k * 0.8) ** 2 for a, b, q in FREE) or clear(x, z) < r * k * (0.55 if spills else 1.02) + 0.25: continue
        gap = (r * k) * (2.05 - 1.10 * d) if not spills else r * 1.5
        if any((x - h[1]) ** 2 + (z - h[3]) ** 2 < (gap + (0 if spills else 0.2) * RADIUS[h[0]]) ** 2 for h in HEAPS if abs(h[1] - x) < 7 and abs(h[3] - z) < 7): continue
        put(kind, x, z, None, k, sink=0.05 if spills else rng.uniform(0.10, 0.34), lean=0.85, rng=rng); got += 1
    return got


def main():
    rng = np.random.default_rng(2212); hills = PLAN['hills']; s, o = hills['stinkmore'], hills['smelly']; F = PLAN['face']['edge']; face = np.array(F).mean(0)
    q = lambda h, x, z: math.hypot((x - h['at'][0]) / h['r'][0], (z - h['at'][1]) / h['r'][1])
    def dense(x, z):
        c = cover(x, z)
        if c[0] > 0.42 or x > -206: return 0.0
        a, b = q(s, x, z), q(o, x, z); n = normal(x, z); f = math.hypot((x - face[0]) / 46, (z - face[1]) / 34); on = c[3]
        if min(a, b, f) > 1.12: return 0.0
        foot = max(math.exp(-((a - 0.97) / 0.10) ** 2), math.exp(-((b - 0.97) / 0.10) ** 2) * 0.8); edge = 0.9 * max(0.0, 1 - abs(f - 0.92) / 0.30); return min(1.0, max(0.20 + 0.45 * noise(x, z, 0.16, 1.0), foot, edge) * (0.55 + 0.75 * on) * (1.0 if n[1] > 0.62 else 0.5))
    def choose(x, z, r):
        a, b = q(s, x, z), q(o, x, z); f = math.hypot((x - face[0]) / 50, (z - face[1]) / 38); v = r.random(); m = noise(x, z, 0.075, 4.0)
        if f < 1.15: return r.choice(['bags_a', 'bags_b', 'mixed_a', 'mixed_b', 'mixed_c', 'cartons', 'plastics'], p=[0.27, 0.20, 0.15, 0.12, 0.08, 0.10, 0.08])
        if b < a: return r.choice(['mixed_c', 'scrap', 'wood', 'tyres', 'appliances', 'bags_b', 'mixed_b'], p=[0.22, 0.22, 0.18, 0.10, 0.08, 0.10, 0.10])
        if m > 0.60: return r.choice(['furniture', 'appliances', 'mixed_a', 'mixed_b'], p=[0.34, 0.26, 0.20, 0.20])
        if m < 0.36: return r.choice(['plastics', 'cartons', 'bags_b', 'loos', 'wood'], p=[0.28, 0.26, 0.24, 0.12, 0.10])
        return r.choice(['mixed_a', 'mixed_b', 'mixed_c', 'bags_a', 'bags_b', 'scrap', 'tyres'], p=[0.24, 0.20, 0.18, 0.16, 0.10, 0.07, 0.05])
    # the scrap yard, sorted by somebody who has given up since
    for x in np.arange(-440, -404, 5.2): put('scrap', x, 84 + rng.normal(0, 0.8), None, rng.uniform(1.0, 1.25), 0.05, 0, rng)
    for x in np.arange(-384, -352, 4.6): put('appliances', x, 72.5 + rng.normal(0, 0.6), None, rng.uniform(0.95, 1.15), 0.05, 0, rng)
    for a in np.arange(0, 2 * math.pi, 2 * math.pi / 7): put('tyres', -337 + 4.6 * math.cos(a), 78 + 4.6 * math.sin(a), None, 1.25, 0.05, 0, rng)
    HEAPS.append(['tyres', -337.0, height(-337, 78) + 1.0, 78.0, 40.0, 1.45, 0.0, 0.0]); HEAPS.append(['tyres', -336.4, height(-337, 78) + 2.3, 78.3, 170.0, 1.05, 0.0, 0.0])
    for x, z in ((-430, 47.5), (-425.5, 48.5), (-421, 47.2), (-427.8, 51.0)): put('loos', x, z, None, 1.1, 0.05, 0, rng)
    for x in np.arange(-378, -346, 5.0): put('wood', x, 86.5, None, 1.1, 0.05, 0, rng)
    # where it had thinned out: the far south, and the corner behind Old Smelly that nobody has been to since
    for n, x, z, k in (('mixed_c', -331.5, 97.0, 1.25), ('wood', -326.2, 99.2, 1.1), ('scrap', -329.0, 101.8, 1.05), ('furniture', -495.0, 77.5, 1.2), ('appliances', -490.6, 75.4, 1.05), ('bags_b', -497.6, 74.0, 1.0), ('scrap', -303.0, 75.5, 1.15), ('mixed_b', -307.4, 78.0, 1.0), ('tyres', -532.0, 27.0, 1.35), ('scrap', -528.4, 30.6, 1.2), ('wood', -534.6, 32.0, 1.0), ('appliances', -521.0, 48.6, 1.15), ('mixed_c', -517.0, 51.6, 1.1), ('furniture', -406.0, 30.8, 1.0), ('mixed_a', -335.5, 45.6, 0.95)): put(n, x, z, None, k, 0.06, 0.5, rng)
    # and what lies in the hall, for the belt to eat
    for n, x, z, yaw, k in (('mixed_b', -366.0, -206.6, 20, 1.0), ('bags_a', -366.4, -203.1, 200, 0.95), ('mixed_c', -362.9, -205.2, 110, 0.85), ('spill_a', -362.0, -201.4, 40, 1.0), ('spill_c', -364.6, -193.6, 130, 0.9), ('spill_b', -341.4, -195.6, 220, 0.9), ('spill_a', -334.4, -196.0, 10, 0.8), ('spill_d', -357.6, -193.0, 300, 1.0)): HEAPS.append([n, x, PLAN['flat'] + 0.05 + (0.0 if n[:5] == 'spill' else -0.12), z, yaw, k, 0.0, 0.0])
    n0 = len(HEAPS); n1 = scatter(rng, (-392, -206, -160, 45), 9000, dense, choose); n2 = scatter(rng, (-512, -396, -76, 50), 4500, dense, choose)
    def thin(x, z):
        c = cover(x, z)
        if c[0] > 0.42 or x > -204 or height(x, z) < 2.6: return 0.0
        r = clear(x, z); p = PLAN['pads']['plant']; inside = p[0] < x < p[1] and p[2] < z < p[3]; return 0.10 + 0.16 * noise(x, z, 0.14, 3.0) ** 2 if inside else 0.10 + 0.25 * math.exp(-(max(r, 0) / 4.0) ** 2) + 0.25 * noise(x, z, 0.11, 9.0) ** 2
    n3 = scatter(rng, (-545, -204, -232, 104), 5200, thin, lambda x, z, r: r.choice(['spill_a', 'spill_b', 'spill_c', 'spill_d'], p=[0.36, 0.32, 0.26, 0.06]), True)
    out = {}
    for h in HEAPS: out.setdefault(h[0], []).append(h[1:])
    skins = {k: json.load(open(os.path.join(BUILD, 'skin_%s.json' % k))) for k in out if not k.startswith('spill')}
    json.dump({'heaps': out, 'skins': {k: {'n': v['n'], 'step': round(v['step'], 4), 'h': v['h']} for k, v in skins.items()}}, open(os.path.join(ROOT, 'data/landfill/heaps.json'), 'w'), separators=(',', ':')); print('LAYOUT %d heaps: yard %d, Stinkmore %d, Smelly %d; %d spills; %s' % (len(HEAPS), n0, n1, n2, n3, {k: len(v) for k, v in out.items()}))


if __name__ == '__main__': main()
