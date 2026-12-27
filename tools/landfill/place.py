"""Where everything that was built stands. Writes data/landfill/works.json: the places, what is solid about each thing, the pools of goo and the lamps.
Blender -b --factory-startup -P tools/landfill/place.py"""
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import ROOT, BUILD, load
from layout import height, normal, clear, PLAN, WAYS, HALF
from pieces import SINGLE, size

Y = PLAN['flat']; AT = {}; THINGS = {}; LAMPS = []


def put(name, x, z, yaw=0.0, y=None, k=1.0, pitch=0.0, roll=0.0): AT.setdefault(name, []).append([round(float(v), 3) for v in (x, Y if y is None else y, z, yaw, k, pitch, roll)])
ROW = []          # twelve fridges, one behind the other
def thing(name, x, z, yaw=0.0, y=None, k=1.0, pitch=0.0, roll=0.0, solid=True, sink=0.0):
    """One piece of rubbish by itself; y None: on the ground, on its feet."""
    h = size(SINGLE[name][0]); g = height(x, z) if y is None else y; THINGS.setdefault(name, []).append([round(float(v), 3) for v in (x, g + h[1] * k / 2 - sink, z, yaw, k, pitch, roll, 1 if solid else 0)])


def yards():
    """What fills the yards: every corner has its own heap of something that somebody meant to use."""
    r = np.random.default_rng(404); g = lambda x, z: height(x, z)
    def on(name, x, z, yaw=0.0, k=1.0, sink=0.0, **a): put(name, x, z, yaw, g(x, z) - sink, k, **a)
    def stack(kind, x, z, yaw, across, high, step=False, y=None):
        """Bales in a row, two or three high; step: like stairs, for whoever likes to climb."""
        c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); base = g(x, z) if y is None else y
        for i in range(across):
            for j in range(high if not step else min(i + 1, high)): d = (i - (across - 1) / 2) * 1.58 + r.normal(0, 0.03); e = r.normal(0, 0.05); put(kind if isinstance(kind, str) else kind[(i + j) % len(kind)], x + c * d + s * e, z - s * d + c * e, yaw + r.normal(0, 2.2), base + 0.515 + j * 1.035, 1.0)
    T, C, L = 'bale_tins', 'bale_card', 'bale_plastic'; F = Y + 0.05
    # the hall: three bunkers under the belt, a mountain by the west wall for the belt to eat, bales wherever the forklift got tired
    for x, n in ((-356.8, 'pile_paper'), (-354.0, 'pile_glass'), (-351.2, 'pile_cans')): put(n, x, -201.15, 0, F - 0.03)
    for i, (x, z, yaw, n) in enumerate(((-369.9, -207.6, -90, 'pile_card'), (-369.8, -204.9, -90, 'pile_plastic'), (-369.9, -202.2, -90, 'pile_paper'))): put(n, x, z, yaw, F - 0.03, 1.0)
    stack(C, -362.0, -209.9, 0, 4, 3, y=F); stack(T, -352.6, -209.9, 0, 3, 2, y=F); stack([L, C], -340.6, -209.9, 0, 2, 2, y=F); stack(L, -330.2, -207.4, 90, 3, 3, y=F); stack(T, -330.2, -201.6, 90, 2, 2, y=F); stack([C, T, L], -330.4, -193.8, 90, 2, 1, y=F); put(C, -333.0, -205.0, 90, F + 0.52); put('forklift', -335.4, -199.6, 118, F)
    # and in front of it
    stack([T, L], -340.8, -181.0, 8, 4, 3, True); stack(C, -331.6, -181.6, 94, 2, 2); on(L, -334.2, -178.4, 40, sink=-0.515); on('loader', -322.8, -187.0, 205); stack([L, T, C], -379.6, -183.2, 92, 4, 3, True); stack(T, -377.4, -181.0, 90, 2, 1); on('cable_drum', -386.8, -181.4, 24); on('puddle_a', -348.0, -177.0, 30, 1.6); on('puddle_a', -384.0, -187.2, 100, 1.3); on('container_b', -316.4, -203.0, 96); on('puddle_c', -319.5, -196.0, 0, 1.4)
    # left of the gate, where everybody comes in: pipes, reels, and the big yellow one with nobody in it
    on('pipe_stack', -431.4, -213.6, 78); on('pipe_stack', -424.6, -214.8, 84); on('cable_drum', -419.4, -212.6, 130); on('cable_drum', -417.6, -210.4, 60); on('loader', -424.0, -201.6, 62); on('sewer_pipe', -417.6, -220.6, 12); on('puddle_a', -415.0, -204.0, 200, 1.8); on('puddle_b', -431.6, -205.6, 40, 1.2); on('pump_set', -450.6, -207.2, 90)
    # over the road, for whoever drives in: look up
    on('pipe_gantry', -400, -141.5, 0, sink=0.02)
    # the works: what they clean it with, where the gas goes, and why everybody notices
    on('chem_tanks', -467.4, -167.4, 0); on('gas_bag', -461.6, -123.4, 200); on('stink_pipe', -538.4, -205.0, 90); on('pump_set', -487.6, -172.2, 180); on('pump_set', -521.4, -181.6, 90); on('pump_set', -475.6, -108.6, 0)
    on('container_a', -535.6, -121.6, 24); on('container_b', -538.2, -112.4, -14); on('container_a', -536.8, -112.9, 80, sink=-2.62); on('sewer_pipe', -541.0, -177.6, 96); on('sewer_pipe', -541.4, -174.4, 100); on('sewer_pipe', -540.6, -170.7, 84); on('pipe_stack', -532.6, -188.8, 6); on('cable_drum', -536.0, -183.6, 75); on('cable_drum', -543.0, -183.0, 160); on('pipe_stack', -530.0, -103.6, 95)
    for i in range(3): on('sewer_pipe', -428.2 + i * 3.14, -112.6 + i * 0.18, 183.3)          # a tunnel
    on('pipe_stack', -416.6, -118.6, 12); on('cable_drum', -430.6, -118.4, 200); on('cable_drum', -409.6, -104.8, 40)
    # puddles: brown ones, worse ones, green ones
    for n, x, z, k in (('puddle_b', -515.8, -140.5, 1.5), ('puddle_b', -484.6, -143.0, 1.3), ('puddle_c', -474.8, -118.6, 1.5), ('puddle_c', -452.6, -118.6, 1.2), ('puddle_b', -447.6, -193.0, 1.4), ('puddle_a', -528.6, -168.6, 2.0), ('puddle_c', -524.6, -207.0, 1.7), ('puddle_a', -492.0, -100.4, 1.8), ('puddle_b', -470.0, -153.0, 1.2), ('puddle_c', -421.8, -122.6, 1.4), ('puddle_a', -437.4, -121.0, 1.9), ('puddle_c', -488.0, -209.0, 1.2), ('puddle_a', -404.4, -176.6, 1.3), ('puddle_a', -396.4, -150.8, 1.6), ('puddle_a', -402.8, -118.0, 1.8), ('puddle_c', -405.2, -94.6, 1.4), ('puddle_a', -397.0, -60.0, 1.6), ('puddle_a', -402.4, -24.0, 1.7), ('puddle_a', -396.6, 14.0, 1.8), ('puddle_a', -410.0, 52.6, 1.7), ('puddle_a', -452.4, 74.0, 2.2), ('puddle_c', -390.0, 66.6, 1.8), ('puddle_a', -366.6, 78.8, 2.0), ('puddle_b', -424.4, 53.4, 1.3), ('puddle_a', -358.0, -166.4, 1.7), ('puddle_a', -330.0, -166.0, 1.5)): on(n, x, z, r.uniform(0, 360), k, sink=0.004)
    # planks for clean feet: to the beds, and to the pond, which does not help
    for x, z, yaw in ((-452.3, -107.6, 90), (-449.2, -107.7, 92), (-446.0, -107.6, 88), (-442.8, -107.4, 91), (-430.0, -100.2, 40), (-432.2, -97.9, 47), (-434.6, -95.8, 50), (-436.9, -93.8, 48)): on('duckboard', x, z, yaw)
    # the scrap yard: boxes with a door open, and what does not fit into them
    on('container_b', -446.4, 71.4, 8); on('container_a', -446.0, 74.4, 6); on('container_b', -446.6, 72.6, 14, sink=-2.62); on('container_a', -367.4, 60.4, 100); on('cable_drum', -361.0, 63.4, 30); on('cable_drum', -359.4, 61.2, 100); on('pipe_stack', -375.6, 61.4, 4); on('sewer_pipe', -326.4, 66.6, 40); on('loader', -409.8, 69.4, 300); on('sewer_pipe', -431.0, 73.0, 85)
    # somebody lives in the blue box by the sea
    a = math.radians(24); c, s = math.cos(a), math.sin(a)
    for i in range(16): u, v = r.uniform(-2.5, 1.6), r.uniform(-0.9, 0.9); thing('duck', -535.6 + c * u + s * v, -121.6 - s * u + c * v, r.uniform(0, 360), g(-535.6, -121.6) + 0.17, r.uniform(0.8, 1.7), solid=False)
    # what somebody has made of it: a museum, a very old circle, a castle, a cinema, a parade, and twelve fridges in a row (works_fun.py; dump_fun.gd plays with them)
    on('museum', -520.5, -99.0, 95); put('pile_henge', -545.5, -95.0, 0, 3.12); on('pile_beds', -457.0, -95.0, 180); on('pile_cinema', -381.4, -148.0, -90)
    for i in range(15): u, v = i % 5 - 2, i // 5 - 1; thing(('wheelie_green', 'wheelie_blue', 'wheelie_brown')[i // 5], -303.6 + v * 1.5, -202.0 + u * 1.25 + (0.5 if i == 13 else 0), -90 + r.normal(0, 2.5), k=1.0, pitch=88 if i == 13 else 0, y=g(-303.6, -202.0) - (0.18 if i == 13 else 0))
    thing('wheelie_blue', -308.6, -202.0, 90, k=1.35); thing('cone', -308.6, -202.0, 0, y=g(-308.6, -202.0) + size('wheelie_blue')[1] * 1.35 - 0.04, k=0.9, solid=False)
    way = lambda t: (-373.0 + 21.0 * t, 42.0 + 2.6 * math.sin(t * 5.4)); t = 0.0
    while len(ROW) < 12:
        x, z = way(t); u, v = way(t + 0.001); yaw = math.degrees(math.atan2(-(v - z), u - x)); ROW.append([round(x, 3), round(g(x, z), 3), round(z, 3), round(yaw, 1)]); u = t
        while math.hypot(way(u)[0] - x, way(u)[1] - z) < 1.86: u += 0.0005
        t = u
    thing('car', -338.0, 39.6, 96); thing('car', -338.4, 39.9, 82, y=g(-338, 39.6) + 1.16); thing('car', -331.6, 41.6, 12); thing('washer', -331.8, 41.2, 30, y=g(-331.6, 41.6) + 1.30); thing('duck', -331.8, 41.2, 200, y=g(-331.6, 41.6) + 2.13, k=1.8, solid=False)
    # the corners of the works: what was ordered, delivered and forgotten
    on('pipe_stack', -480.4, -226.6, 82); on('cable_drum', -475.2, -224.6, 20); on('pump_set', -485.4, -224.2, 0); on('container_b', -547.6, -133.4, 84); on('cable_drum', -543.6, -131.0, 140); on('pipe_stack', -545.4, -198.6, 14); on('sewer_pipe', -551.0, -161.4, 20); on('pump_set', -484.6, -150.8, 90); on('puddle_b', -548.0, -128.4, 60, 1.3); on('puddle_c', -482.4, -221.6, 10, 1.4)
    # green things: reeds round the pond, weeds wherever nobody treads
    P = PLAN['pond']
    for i in range(150):
        a = r.random() * 6.283; k = next(q for q in np.arange(0.5, 2.0, 0.01) if g(P['at'][0] + math.cos(a) * P['r'][0] * q, P['at'][1] + math.sin(a) * P['r'][1] * q) > P['top'] + 0.02) + abs(r.normal(-0.015, 0.05)); x, z = P['at'][0] + math.cos(a) * P['r'][0] * k, P['at'][1] + math.sin(a) * P['r'][1] * k
        if math.sin(a * 3 + 1) + math.sin(a * 7) > -0.35: put('reeds', x, z, r.uniform(0, 360), g(x, z) - 0.06, r.uniform(0.65, 1.3))
    big = [(*q[:1], *q[2:3], R) for n_, R in (('clarifier', 14.6), ('gas_bag', 6.9), ('hall', 0), ('king', 3.6)) for q in AT.get(n_, []) if R]; edges = []          # along walls and rims
    for x, z, R in big: edges += [(x + math.cos(t) * (R + 0.25), z + math.sin(t) * (R + 0.25)) for t in r.random(int(R * 5)) * 6.283]
    B = PLAN['basin']; edges += [(B[0] + s * (B[2] + 0.7), B[1] + r.uniform(-1, 1) * B[3]) for s in (-1, 1) for _ in range(12)] + [(B[0] + r.uniform(-1, 1) * B[2], B[1] + s * (B[3] + 0.7)) for s in (-1, 1) for _ in range(26)]
    edges += [(-350 + r.uniform(-22, 22), -200 - 11.5) for _ in range(44)] + [(-350 + s * 22.5, -200 + r.uniform(-11, 11)) for s in (-1, 1) for _ in range(22)]
    for q in AT['fence']: edges += [(q[0] + r.normal(0, 1.2), q[2] + r.normal(0, 0.5)) for _ in range(3)]
    for q in AT['lamp']: edges += [(q[0] + r.normal(0, 0.4), q[2] + r.normal(0, 0.4)) for _ in range(3)]
    for n_ in ('container_a', 'container_b', 'pipe_stack', 'sewer_pipe', 'cable_drum', 'chem_tanks', 'stink_pipe', 'pump_set', 'skip_red', 'skip_blue', 'skip_green', 'skip_yellow'):
        for q in AT.get(n_, []): R = {'chem_tanks': 4.0, 'container_a': 3.0, 'container_b': 3.0, 'pipe_stack': 2.6, 'stink_pipe': 1.6}.get(n_, 1.9); edges += [(q[0] + math.cos(t) * R, q[2] + math.sin(t) * R) for t in r.random(9) * 6.283]
    wild = []
    while len(wild) < 900:
        x, z = r.uniform(-548, -210), r.uniform(-225, 100); v = 0.5 + 0.25 * (math.sin(x * 0.19) * math.cos(z * 0.23) + math.sin((x + z) * 0.11 + 2) * math.cos((x - z) * 0.17))
        if r.random() < v ** 3 * 1.6: wild.append((x, z))
    slab = lambda x, z: any(x0 - 0.1 < x < x1 + 0.1 and z0 - 0.1 < z < z1 + 0.1 for x0, x1, z0, z1 in PLAN['paved'])
    for i, (x, z) in enumerate(edges + wild):
        h = g(x, z)
        if clear(x, z) < 0.35 or h < 1.2 or slab(x, z) and r.random() < 0.75 or any(math.hypot(x - a, z - b) < q for a, b, q in ((-520.5, -99, 7.5), (-457, -95, 4.2), (-304, -202, 3.6), (-381.4, -148, 1.8))): continue
        if any(math.hypot(x - a, z - b) < 14.45 for a, b in PLAN['tanks']) or abs(x - B[0]) < B[2] + 0.4 and abs(z - B[1]) < B[3] + 0.4 or abs(x + 350) < 22 and abs(z + 200) < 11 or math.hypot((x - P['at'][0]) / (P['r'][0] + 2), (z - P['at'][1]) / (P['r'][1] + 2)) < 1: continue
        put('weed_a' if r.random() < 0.36 else 'weed_b', x, z, r.uniform(0, 360), h - 0.015, r.uniform(0.7, 1.5) if i < len(edges) else r.uniform(0.6, 1.25))
    # manholes in a bad mood; the lids are moved by the game
    for x, z in ((-433.4, -148.6), (-416.2, -168.6), (-479.6, -176.4), (-386.6, -184.6)): on('manhole', x, z, r.uniform(0, 360)); q = AT['manhole'][-1]; put('manhole_lid', x, z, r.uniform(0, 360), q[1] + 0.225)


def on_the_road(solids):
    """Nothing solid may stand where the lorries go. Says what does."""
    out = []
    for n, list_ in AT.items():
        if n in ('bridge', 'gate', 'weigh', 'fence', 'slab_a', 'slab_b', 'slab_c', 'duckboard') or not solids.get(n): continue
        p = []
        for q in solids[n]:
            if q[0] == 'box': B = np.array(q[1:10]).reshape(3, 3).T; p += [B @ (np.array(q[13:16]) * [a, b, c] / 2) + q[10:13] for a in (-1, 0, 1) for b in (-1, 1) for c in (-1, 0, 1)]
            elif q[0] == 'pole': d = np.array(q[4:7]) * q[7] / 2; p += [np.array(q[1:4]) + d * s + np.array([math.cos(a) * q[8], 0, math.sin(a) * q[8]]) for s in (-1, 0, 1) for a in np.arange(0, 6.28, 0.8)]
            else: p += list(np.array(q[1]).reshape(-1, 3)[::3])
        p = np.array(p)
        for x, y, z, yaw, k, *_ in list_:
            c, s = math.cos(math.radians(yaw)) * k, math.sin(math.radians(yaw)) * k; X, Z = x + p[:, 0] * c + p[:, 2] * s, z - p[:, 0] * s + p[:, 2] * c; low = [clear(a, b) for a, b, h in zip(X, Z, y + p[:, 1] * k) if h < height(a, b) + 3.6 and h > height(a, b) + 0.06]
            if low and min(low) < 0.35: out.append('%s at (%.1f, %.1f): %.1f m from the edge' % (n, x, z, min(low)))
    return out


def main():
    r = np.random.default_rng(77)
    put('bridge', -400, -263, y=0.0); put('gate', -400, -229); put('weigh', -403.1, -203); put('scale_house', -390.2, -203)
    # the works
    for x, z in PLAN['tanks']: put('clarifier', x, z, {-196: 0, -160: 90}[z])
    put('eggs', -461, -146, 236.3); put('basin', *PLAN['basin'][:2]); put('headworks', -440, -203); put('control', -440, -178, 90); put('meter', -437.5, -167.2, 90); put('king', -421, -179, 90); put('hopper', -427, -160, 90); put('spout', -427, -149, 90); put('outfall', -557.5, -140, 0, 1.75); put('pipes', -480, -160)
    # what somebody can use: four loos, the shower, the beds where the finished article dries, the wheels on the pipes, and under every golden plunger a stand
    for i, yaw in enumerate((90, 88.5, 91.5, 90)): put('loo', -413.6, -134.6 + i * 2.5, yaw)
    put('flume', 0, 0, 0, 0.0); put('express', -461.0, -135.2, -48)          # up in one go, down in one go
    put('stream', 0, 0, 0, 0.0); put('shower', -418.5, -136.6, 90); put('beds', -446, -104.5); put('beds', -446, -110.8, 180); put('beds', -460.5, -104.5)
    for x, y, z in ((-489.0, 4.69, -180.5), (-488.0, 4.94, -216.6), (-533.0, 4.69, -150.0)): put('wheel', x, z, 0, y)
    a = math.radians(236.3); put('stand', -387.2, -212.5, -90); put('stand', -348.7, -196.65, -90, 5.83); put('stand', -470, -196, 0, 5.47); put('stand', -446, -81, 60, 2.72); put('stand', -461 + 10.4 * math.sin(a), -146 + 10.4 * math.cos(a), 236.3, 16.78); put('stand', -456, -14, 45, height(-456, -14)); put('stand', -335.0, 56.2, 200, height(-343, 55.5) + 2.32 + size('car')[1] * 0.97)
    for i in range(6): thing('pallet', -446 + (i % 2 - 0.5) * 1.22, -81 + (i // 2 - 1) * 0.87, 90 * 0, 2.61)
    # the hall and its yard
    put('hall', -350, -200); put('conveyor', -367, -198.2); put('baler', -338.5, -205); put('squasher', -340, -117, 205, height(-340, -117)); put('lorry', -312, -127.5, 250, height(-312, -127.5)); put('lorry', -379.5, -198, 8); put('digger', -395.5, 77, 0, height(-395.5, 77)); put('throne', -316, -52, 180, height(-316, -52))
    for n, x in (('skip_blue', -368), ('skip_green', -364.4), ('skip_yellow', -360.8), ('skip_red', -357.2)): put(n, x, -184.2)
    put('skip_red', -432, -126, 70); put('skip_blue', -416, 50.5, 95, height(-416, 50.5)); put('skip_green', -318, -181.5, 80)
    # the slabs: most of them whole, some cracked, some gone, and here and there a drain that bubbles
    for x0, x1, z0, z1 in PLAN['paved']:
        for x in np.arange(x0 + 2, x1, 4):
            for z in np.arange(z0 + 2, z1, 4):
                if any(np.hypot(x - a, z - b) < 15.2 for a, b in PLAN['tanks']): continue
                q = r.random(); put('slab_c' if q < 0.09 else 'slab_b' if q < 0.36 else 'slab_a', x, z, int(r.integers(0, 4)) * 90 + r.normal(0, 0.35), Y + 0.066, 1.0, r.normal(0, 0.18), r.normal(0, 0.18)) if q < 0.965 else None
    # fences: both sides of the gate, behind the tipping edge, and what is left of one round the scrap yard
    def fence(a, b, wild=0.0):
        a, b = np.array(a, float), np.array(b, float); d = b - a; l = np.hypot(*d); n = int(round(l / 4)); yaw = math.degrees(math.atan2(d[0], d[1]))
        for i in range(n):
            p = a + d * (i + 0.5) / n
            if r.random() < wild * 0.35: continue
            put('fence', p[0], p[1], yaw + r.normal(0, 4 * wild), height(*p) + 0.02, 1.0, 0, r.normal(0, 9) * wild if r.random() < wild else 0)
    fence((-408.2, -229), (-436, -226.5)); fence((-391.8, -229), (-368, -221)); fence((-368, -221), (-318, -218)); fence((-318, -218), (-308, -190), 0.4); fence((-372, -160.5), (-318, -160.8), 0.7); fence((-448, 97), (-404, 101), 0.9); fence((-396, 101), (-340, 98), 0.8); fence((-540, -86), (-516, -84), 0.6); fence((-436, -226.5), (-452, -222)); fence((-492, -221.5), (-532, -220), 0.3)
    # lamps along the way and round the works
    def lamp(x, z, yaw):
        while clear(x, z) < 0.6: x -= math.sin(math.radians(yaw)) * 0.2; z -= math.cos(math.radians(yaw)) * 0.2          # it looks over the road and does not stand in it
        put('lamp', x, z, yaw, height(x, z)); a = math.radians(yaw); LAMPS.append([round(x + math.sin(a) * 1.3, 2), round(height(x, z) + 6.0, 2), round(z + math.cos(a) * 1.3, 2)])
    for x, z, yaw in ((-393.6, -221, -90), (-406.6, -190, 90), (-393.4, -172, -90), (-406.4, -146, 90), (-391.5, -108, -90), (-403, -72, 90), (-386.6, -8, -90), (-398, 34, 90), (-384, 52, 0), (-440, 54.5, 0), (-490, 53.5, 0), (-519, -20, -90), (-516, -72, -90), (-344, -163.8, 180), (-303, -157.5, 200), (-414, -196, -90), (-414, -166, -90), (-430, -141, 180), (-455, -178, 90), (-488, -178, 0), (-488, -213, 0), (-523, -178, 90), (-480, -134, 180), (-524, -128, 90), (-452, -112, 0)): lamp(x, z, yaw)
    # vents: the hills have gas
    for h, n in (('stinkmore', 9), ('smelly', 5)):
        q = PLAN['hills'][h]; a = r.random() * 6.28; got = 0
        while got < n:
            a += 2.399963; u = r.uniform(0.30, 0.82); x, z = q['at'][0] + math.cos(a) * u * q['r'][0], q['at'][1] + math.sin(a) * u * q['r'][1]
            if x < -215 and clear(x, z) > 1.4: put('vent', x, z, r.uniform(0, 360), height(x, z)); got += 1
            elif x >= -215: got += 0
    # odds and ends that somebody put down carefully
    for i, (x, z) in enumerate(((-405.8, -236.5), (-394.2, -236.5), (-406.2, -217), (-393.8, -214))): thing('barrier', x, z, 90 if i < 2 else 0)
    for x, z, yaw in ((-330, -132.5, 0), (-326, -133.6, 8), (-321.6, -134.2, 4), (-317.4, -134.6, -6), (-313.2, -134.4, 3)): thing('barrier', x, z, yaw)
    for x, z in ((-398.3, -195.0), (-398.3, -199.2), (-398.3, -207.2), (-398.3, -211.4), (-406.6, -224), (-393.5, -224)): thing('cone', x, z, r.uniform(0, 90), solid=False)
    cars = [(-346.5, 55.5, 86, 0), (-341.0, 54.8, 92, 0), (-343.6, 55.3, 84, 1), (-335.2, 56.0, 95, 0), (-335.6, 55.6, 88, 1), (-335.0, 56.2, 91, 2), (-352.6, 56.4, 80, 0)]
    for x, z, yaw, up in cars: thing('car', x, z, yaw, height(-343, 55.5) + up * 1.16, k=1.0, roll=0)
    for i, (n, x, z, yaw) in enumerate((('wheelie_green', -386.0, -198.2, 90), ('wheelie_blue', -386.0, -197.2, 90), ('wheelie_brown', -386.0, -196.2, 90), ('wheelie_green', -433.2, -184.8, 90), ('wheelie_brown', -433.2, -183.9, 95), ('chair_c', -386.2, -207.6, 60), ('chair_c', -385.4, -209.0, 200), ('sofa_b', -384.4, -193.2, 70), ('tv_a', -382.6, -190.6, 230), ('gnome', -393.3, -198.0, -90), ('gnome', -432.0, -170.9, 90), ('can_bin', -391.6, -196.6, 0), ('armchair', -322.6, -121.5, 200), ('tv_b', -323.4, -124.0, 20), ('duck', -499, -103.6, 10), ('generator', -384.2, -202.8, 10), ('trolley', -374.0, -190.6, 30), ('pallet', -375.6, -207.6, 0), ('pallet', -375.6, -207.6, 4), ('pallet', -375.5, -207.7, -3), ('drum_b', -433.6, -188.2, 0), ('drum_b', -433.7, -187.6, 40), ('drum_a', -433.1, -188.8, 10), ('bathtub', -424.0, -141.2, 40), ('rack', -333, -209.6, 0), ('shelf', -345.0, -209.8, 0), ('cart', -396.6, 48.2, 30), ('cart', -409.6, -181.0, 210), ('barrier', -409, -176.4, 0), ('barrier', -409, -157.0, 90), ('spade', -432.6, -146.0, 0))):
        thing(n, x, z, yaw, None if n != 'pallet' else height(x, z) + 0.12 * (i - 17), solid=n not in ('gnome', 'duck', 'tv_b', 'spade'))
    yards()
    goo = [{'id': 'big_stinky', 'shape': 'round', 'at': [x, z], 'r': 12.62, 'top': Y + 0.75, 'bed': Y - 2.15, 'kind': k} for (x, z), k in zip(PLAN['tanks'], ('brown', 'green', 'brown'))]; goo.append({'id': 'foam', 'shape': 'box', 'at': PLAN['basin'][:2], 'half': PLAN['basin'][2:], 'top': Y + 0.50, 'bed': Y - 2.0, 'kind': 'tan'}); goo.append({'id': 'pond', 'shape': 'oval', 'at': PLAN['pond']['at'], 'half': [PLAN['pond']['r'][0] + 4.0, PLAN['pond']['r'][1] + 3.0], 'top': PLAN['pond']['top'], 'bed': None, 'kind': 'green'})
    solids = {}
    for n in [*AT, 'skimmer']: solids[n] = json.load(open(os.path.join(BUILD, 'solids', n + '.json')))
    bad = on_the_road(solids); print('PLACE on the road: %s' % ('; '.join(bad) if bad else 'nothing'))
    json.dump({'at': AT, 'things': THINGS, 'solids': solids, 'sizes': {n: size(SINGLE[n][0]) for n in THINGS}, 'goo': goo, 'lamps': LAMPS, 'row': ROW}, open(os.path.join(ROOT, 'data/landfill/works.json'), 'w'), separators=(',', ':')); print('PLACE %d models, %d pieces, %d lamps; %.0f KB' % (sum(map(len, AT.values())), sum(map(len, THINGS.values())), len(LAMPS), os.path.getsize(os.path.join(ROOT, 'data/landfill/works.json')) / 1024))


if __name__ == '__main__': main()
