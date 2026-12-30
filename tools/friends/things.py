"""What Otto's friends hold in their hands: a wand, a game pad, a comb, scissors with round ends, a lollipop. Small models of their own:
     blend -P tools/friends/things.py -- [wand pad comb scissors lolli] [--look file.png] [--clay]
Each stands in the place of a fist: it goes through the hand at 0, +y comes out beside the thumb, +z is where the forearm points, +x is the back of the left hand. scripts/play/friend_hand.gd puts it there."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

GOLD, DARK_GOLD = '#e8a92c', '#7a4a12'


def round_(p, y0, y1, r, soft=0.001): return inside(np.hypot(p[:, 0], p[:, 2]) - np.asarray(r, F), np.abs(p[:, 1] - F((y0 + y1) / 2)) - F((y1 - y0) / 2), soft)


# ---- Ciaran's wand -----------------------------------------------------------------------------------------------------------------------
class Wand:
    name = 'ciaran_wand'; TOP = 0.205; size = 1024
    def twist(s, p): a = np.arctan2(p[:, 0], p[:, 2]); return np.cos(1.5 * (a - p[:, 1] * F(2 * np.pi / 0.105)) * 2 / 1)
    def shaft(s, p):
        y = p[:, 1]; k = s.twist(p); r = F(0.0112) + F(0.0016) * ss(-0.08, 0.20, y) + F(0.0017) * np.abs(k) ** 0.6 * np.sign(k) * 0.9; d = round_(p, -0.080, s.TOP, r, 0.002); return np.minimum(d, both(egg(p, (0, -0.094, 0), (0.0165, 0.0175, 0.0165)), round_(p, -0.086, -0.076, 0.0160, 0.003), 0.003))
    def gold(s, p):
        d = round_(p, s.TOP - 0.006, s.TOP + 0.016, F(0.0192) + F(0.0016) * np.cos((p[:, 1] - s.TOP - 0.005) * 560), 0.002); d = np.minimum(d, ring(p, (0, s.TOP - 0.006, 0), 0.0165, 0.0042)); d = np.minimum(d, ring(p, (0, s.TOP + 0.016, 0), 0.0180, 0.0040)); d = both(d, egg(p, (0, s.TOP + 0.020, 0), (0.0200, 0.0120, 0.0200)), 0.004)
        for i in range(5):
            a = 2 * np.pi * i / 5 + 0.3; c, z = math.cos(a), math.sin(a); f = lambda r, y, w: (r * c, s.TOP + y, r * z, w); d = both(d, rope(p, [f(0.017, 0.012, 0.0062), f(0.0305, 0.026, 0.0062), f(0.0335, 0.044, 0.0052), f(0.0265, 0.060, 0.0036), f(0.0285, 0.068, 0.0022)], 6), 0.003)
        return d
    def crystal(s, p):
        q = p - V(0, s.TOP + 0.072, 0); y = q[:, 1]; d = np.full(len(p), -1.0, F)
        for i in range(6):
            a = 2 * np.pi * i / 6 + 0.26; n = q[:, 0] * F(math.cos(a)) + q[:, 2] * F(math.sin(a)); tilt = F(0.05 * (i % 2)); d = np.maximum(d, n - F(0.0325) + tilt * y); up = 0.62 + 0.05 * (i % 3); d = np.maximum(d, n * F(math.cos(up * 0.75)) * 0.90 + (y - F(0.018)) * F(0.46) - F(0.0295)); d = np.maximum(d, n * F(0.88) - (y + F(0.006)) * F(0.47) - F(0.0285))
        return d
    def pieces(s):
        def rope_(l): k = s.twist(l.p); knob = l.y < -0.084; l.fill(ink('#b9791f'), 0.42); l.on(0.85 * ss(0.15, -0.55, k), ink('#4a2609')); l.on(0.8 * ss(0.45, 0.95, k), ink('#f0bd4c')); l.metal[:] = 0.35; l.on(knob * 1.0, ink(GOLD), 0.24, 0.9)
        def gold(l): l.fill(ink(GOLD), 0.24); l.metal[:] = 0.9; l.on(0.6 * ss(0.05, 0.4, l.fold), ink(DARK_GOLD)); l.on(0.5 * ss(-0.1, -0.5, l.fold), ink('#ffe08a'))
        def violet(l): y = l.y - F(s.TOP + 0.072); q = l.n; l.fill(ink('#8a35e0'), 0.10); f = 0.5 + 0.5 * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 3 + 0.8); l.on(0.70 * f, ink('#c77dff')); l.on(0.55 * ss(0.0, 0.075, y), ink('#e7b9ff')); l.on(0.75 * ss(-0.005, -0.050, y), ink('#5a14b8')); l.on(0.8 * ss(0.05, 0.35, -l.fold), ink('#f3e2ff')); l.open[:] = 1.0
        return [Piece('shaft', s.shaft, ((-0.022, -0.118, -0.022), (0.022, s.TOP + 0.004, 0.022)), 0.0010, 6000, rope_), Piece('gold', s.gold, ((-0.044, s.TOP - 0.016, -0.044), (0.044, s.TOP + 0.076, 0.044)), 0.0011, 7000, gold), Piece('crystal', s.crystal, ((-0.046, s.TOP + 0.0, -0.046), (0.046, s.TOP + 0.165, 0.046)), 0.0012, 1400, violet, sheet='glow')]
    glow = (0.62, 0.62, 0.62)


# ---- Dax's game pad --------------------------------------------------------------------------------------------------------------------------
class Pad:
    name = 'dax_pad'; size = 1024
    # it lies between both fists: its middle at 0, +x to his left, its face up, +z away from him; the fists are round the two grips (FriendHand.GRIP). a: to his right, b: away from him, c: out of its face
    BIG = 1.35
    def here(s, p): q = p / F(s.BIG); return -q[:, 0], q[:, 2], q[:, 1]
    def flat(s, a, b):
        x = np.abs(a); body = np.maximum(x - F(0.052), 0) ** 2 + np.maximum(np.abs(b - F(0.006)) - F(0.014), 0) ** 2; d = np.sqrt(body) - F(0.026); g, _ = stroke(x, b, [(0.050, 0.010, 0.030), (0.064, -0.018, 0.024), (0.070, -0.046, 0.0185)], n=6); d = both(d.astype(F), g, 0.012); return cut(d, np.hypot(a, b + F(0.066)) - F(0.036), 0.012)
    def form(s, p):
        a, b, c = s.here(p); f = s.flat(a, b); thick = F(0.0150) + F(0.0050) * ss(0.0, -0.05, b) * ss(0.03, 0.06, np.abs(a)); k = np.clip(-f / F(0.018), 0, 1); d = np.maximum(f, np.abs(c) - thick * np.sqrt(k * (2 - k)) - F(0.0015)) * F(0.8); d = np.where(np.abs(np.abs(c) - F(0.0)) < 0.0009, d + F(0.0006), d)
        for i in (-1, 1): u, v = a - F(i * 0.024), b + F(0.014); r = np.hypot(u, v); d = cut(d, np.maximum(r - F(0.0135), F(0.0120) - c), 0.0015); d = np.minimum(d, inside(r - F(0.0052), np.abs(c - F(0.016)) - F(0.008), 0.001)); d = np.minimum(d, inside(r - F(0.0105), np.abs(c - F(0.0245)) - F(0.0026), 0.0016))
        u, v = a + F(0.054), b - F(0.012); cross = np.minimum(np.maximum(np.abs(u) - F(0.0042), np.abs(v) - F(0.0125)), np.maximum(np.abs(v) - F(0.0042), np.abs(u) - F(0.0125))); d = np.minimum(d, inside(cross, np.abs(c - F(0.0155)) - F(0.0040), 0.0014))
        for x, y in ((0.0535, 0.0245), (0.0535, -0.0005), (0.0410, 0.012), (0.0660, 0.012)): r = np.hypot(a - F(x), b - F(y)); d = np.minimum(d, inside(r - F(0.0058), np.abs(c - F(0.0155)) - F(0.0045), 0.0018))
        for i in (-1, 1): d = both(d, box(np.stack([a, b, c], 1), (i * 0.055, 0.036, -0.004), (0.017, 0.0045, 0.0075), 0.0035), 0.001); d = np.minimum(d, box(np.stack([a, b, c], 1), (i * 0.0125, 0.0165, 0.0155), (0.0048, 0.0022, 0.0020), 0.0015))
        return d * F(s.BIG)
    def pieces(s):
        def paint(l):
            a, b, c = s.here(l.p); f = s.flat(a, b); l.fill(ink('#2a50c8'), 0.42); l.on(0.35 * ss(-0.05, -0.4, l.fold), ink('#6f93ff')); back = c < 0.0008; l.on(back * 1.0, ink('#25283a'), 0.6); l.on(ss(0.0012, 0.0004, np.abs(c)), ink('#0c0e18')); grip = ss(-0.022, -0.030, b) * ss(0.045, 0.05, np.abs(a)); l.on(grip * 0.9, ink('#25283a'), 0.7); l.on(0.7 * ss(0.0010, 0.0003, np.abs(b + F(0.026))) * (np.abs(a) > 0.045), ink('#e01f26'))
            for i in (-1, 1): r = np.hypot(a - F(i * 0.024), b + F(0.014)); l.on(ss(0.0148, 0.0140, r) * (c > 0.004), ink('#14151f'), 0.6); l.on(ss(0.0112, 0.0106, r) * (c > 0.0205), ink('#3a3d50'), 0.75); l.on(ss(0.0009, 0.0003, np.abs(r - F(0.0082))) * (c > 0.0225), ink('#14151f'))
            u, v = a + F(0.054), b - F(0.012); cross = np.minimum(np.maximum(np.abs(u) - F(0.0042), np.abs(v) - F(0.0125)), np.maximum(np.abs(v) - F(0.0042), np.abs(u) - F(0.0125))); l.on(ss(0.0012, 0.0006, cross) * (c > 0.004), ink('#1b1d2a'), 0.45)
            for (x, y), k in zip(((0.0535, 0.0245), (0.0535, -0.0005), (0.0410, 0.012), (0.0660, 0.012)), ('#ffd23a', '#35c759', '#4aa3ff', '#ff4438')): r = np.hypot(a - F(x), b - F(y)); l.on(ss(0.0068, 0.0062, r) * (c > 0.004), ink('#14151f')); l.on(ss(0.0060, 0.0055, r) * (c > 0.0142), ink(k), 0.20)
            for i in (-1, 1): e = np.maximum(np.abs(a - F(i * 0.0125)) - F(0.0050), np.abs(b - F(0.0165)) - F(0.0024)); l.on(ss(0.0006, 0.0, e) * (c > 0.0146), ink('#e9ecf7'), 0.4); l.on((np.abs(a - F(i * 0.055)) < 0.018) * (b > 0.0325) * (np.abs(c + F(0.004)) < 0.009), ink('#e01f26'), 0.35)
        return [Piece('pad', s.form, ((-0.138, -0.037, -0.104), (0.138, 0.048, 0.072)), 0.0014, 12000, paint, lambda p: F(0.00005) * noise(p, 0.0016, 3), cares=lambda p: ss(0.012, 0.016, s.here(p)[2]))]


# ---- Roland's comb and scissors ------------------------------------------------------------------------------------------------------------------
class Comb:
    name = 'roland_comb'; size = 512
    def flat(s, y, z):
        """Seen from the side: the tail in the fist, the back of the comb, and its teeth, first the wide ones, then the fine ones."""
        tail, _ = stroke(z, y, [(0.000, -0.062, 0.0070), (0.000, -0.020, 0.0095), (0.002, 0.030, 0.0085), (-0.004, 0.056, 0.0100)], n=6); back = np.maximum(np.abs(y - F(0.126)) - F(0.080), np.abs(z + F(0.010)) - F(0.0100)); back = back.astype(F); k = np.where(y < 0.118, F(0.0062), F(0.0040)); w = np.where(y < 0.118, F(0.0019), F(0.0012)); u = (y - F(0.052)) / k; t = np.abs(u - np.round(u)) * k; end = F(0.030) - F(0.004) * ss(0.19, 0.206, y); tooth = np.maximum(np.maximum(t - w * (1 - F(0.45) * ss(0.0, 0.030, z)), z - end), np.maximum(-z - F(0.004), np.maximum(F(0.0505) - y, y - F(0.202)))); side = np.maximum(np.minimum(np.abs(y - F(0.0485)), np.abs(y - F(0.2035))) - F(0.0030), np.maximum(z - F(0.029), -z - F(0.004))); return np.minimum(np.minimum(both(tail, back, 0.008), tooth), side)
    def form(s, p): y, z = p[:, 1], p[:, 2]; f = s.flat(y, z); thick = F(0.0034) + F(0.0030) * ss(0.045, 0.02, y) - F(0.0017) * ss(0.0, 0.028, z) * (y > 0.045); return inside(f, np.abs(p[:, 0]) - thick, 0.0014)
    def pieces(s):
        def paint(l): l.fill(ink('#c3121c'), 0.28); l.c *= (1 + 0.10 * noise(l.p * V(1, 0.4, 1), 0.012, 3))[:, None]; l.on(0.4 * ss(-0.05, -0.4, l.fold), ink('#ff6a5c')); l.on(0.6 * ss(0.1, 0.5, l.fold), ink('#5a0509')); f, _ = stroke(l.z, l.y, [(-0.0125, 0.062), (-0.0125, 0.190)], w=0.0007); l.on(0.8 * pen(f, 0.0004) * (np.abs(l.n[:, 0]) > 0.7), ink('#ffd9a0'))
        return [Piece('comb', s.form, ((-0.013, -0.075, -0.028), (0.013, 0.212, 0.036)), 0.00075, 16000, paint, steep=1.6)]


class Scissors:
    name = 'roland_scissors'; size = 512
    def blade(s, p, i):
        """i: -1 or 1. Short, and round at the end like a spoon."""
        a = math.radians(5.0) * i; y, z = p[:, 1] - F(0.075), p[:, 2]; u = y * F(math.cos(a)) + z * F(math.sin(a)); v = -y * F(math.sin(a)) + z * F(math.cos(a)); f, _ = stroke(v, u, [(0.000, -0.020, 0.0085), (i * 0.001, 0.010, 0.0105), (i * 0.002, 0.050, 0.0095), (i * 0.002, 0.082, 0.0088)], n=6); f = np.maximum(f, -i * v - F(0.0035)); return inside(f, np.abs(p[:, 0] - F(i * 0.0017)) - F(0.0016), 0.0010), u, v
    def metal(s, p): d = np.minimum(s.blade(p, -1)[0], s.blade(p, 1)[0]); return np.minimum(d, inside(np.hypot(p[:, 1] - F(0.075), p[:, 2]) - F(0.0062), np.abs(p[:, 0]) - F(0.0052), 0.0016))
    def grip(s, p):
        d = np.full(len(p), 1.0, F)
        for i, long in ((-1, 0.0), (1, 0.010)):
            q = p - V(i * 0.0017, 0, 0); e = np.hypot(q[:, 1] + F(0.012 + long * 0.5), (q[:, 2] - F(-i * 0.0205)) * F(1.0) / F(1.0)); y = np.abs(q[:, 1] + F(0.012 + long * 0.5)); o = np.hypot(np.maximum(y - F(0.008 + long * 0.6), 0), q[:, 2] - F(-i * 0.0205)); d = np.minimum(d, np.hypot(o - F(0.0160), q[:, 0]) - F(0.0050)); d = both(d, rope(q, [(0, 0.012, -i * 0.0145, 0.0052), (0, 0.040, -i * 0.0070, 0.0056), (0, 0.062, i * 0.0005, 0.0062)], 6), 0.003)
        return d
    def pieces(s):
        def steel(l): l.fill(ink('#cfd6df'), 0.24); l.metal[:] = 0.95; l.on(0.5 * ss(0.1, 0.5, l.fold), ink('#6d7683')); r = np.hypot(l.y - F(0.075), l.z); l.on(ss(0.0070, 0.0064, r) * (np.abs(l.x) > 0.003), ink('#e6ebf2'), 0.2); l.on(0.8 * (np.abs(l.z) < 0.0007) * (r < 0.0045) * (np.abs(l.x) > 0.0045), ink('#4b525c'))
        def red(l): l.fill(ink('#e3211f'), 0.30); l.on(0.4 * ss(-0.05, -0.4, l.fold), ink('#ff8a76')); l.on(0.5 * ss(0.1, 0.5, l.fold), ink('#7a0a0c'))
        return [Piece('blades', s.metal, ((-0.009, 0.045, -0.026), (0.009, 0.172, 0.026)), 0.0007, 5000, steel), Piece('grip', s.grip, ((-0.012, -0.050, -0.046), (0.012, 0.072, 0.046)), 0.0009, 7000, red)]


# ---- Otto's lollipop ----------------------------------------------------------------------------------------------------------------------------------
class Lolli:
    name = 'otto_lollipop'; size = 512; AT = V(0, 0.150, 0)
    def candy(s, p):
        q = p - s.AT; r = np.hypot(q[:, 1], q[:, 2]); a = np.arctan2(q[:, 1], q[:, 2]); w = np.cos((r / F(0.0135) - a / F(2 * np.pi)) * F(2 * np.pi)); d = np.hypot(np.maximum(r - F(0.036), 0), q[:, 0]) - F(0.0135) + F(0.0012) * ss(-0.4, -1.0, w) * (np.abs(q[:, 0]) > 0.004); return d * F(0.9)
    def stick(s, p): return round_(p, -0.072, 0.130, 0.0046, 0.0015)
    def pieces(s):
        def paint(l): q = l.p - s.AT; r = np.hypot(q[:, 1], q[:, 2]); a = np.arctan2(q[:, 1], q[:, 2]); u = (r / F(0.0135) - a / F(2 * np.pi)); w = np.cos(u * F(2 * np.pi)); l.fill(ink('#9be015'), 0.12); l.on(ss(-0.15, 0.15, w), ink('#fff7e6')); l.on(ss(-0.80, -0.92, w), ink('#4f9a0a')); l.on(0.35 * ss(0.040, 0.052, r), ink('#5fae1b'))
        def white(l): l.fill(ink('#f6f3ec'), 0.6)
        return [Piece('candy', s.candy, ((-0.020, 0.090, -0.056), (0.020, 0.210, 0.056)), 0.0010, 7000, paint), Piece('stick', s.stick, ((-0.008, -0.078, -0.008), (0.008, 0.135, 0.008)), 0.0008, 900, white, dense=0.6)]


ALL = dict(wand=Wand, pad=Pad, comb=Comb, scissors=Scissors, lolli=Lolli)


def build(w):
    P = w.pieces(); print(w.name, flush=True); [q.make() for q in P]; C, S, N = bake('thing', P, w.size, lambda p: np.min([q.form(p) for q in P], 0), reach=0.02); who, what = w.name.split('_'); save_sheet(who, what, C, S, N); g = Gltf(w.name); m = g.material('thing', color=f'{who}_{what}_color.webp', surface=f'{who}_{what}_surface.webp', normal=f'{who}_{what}_normal.jpg'); parts = [merged([a for q in P if q.sheet != 'glow' for a in surface(q, (), m)])]
    if any(q.sheet == 'glow' for q in P): c = g.material('crystal', color=f'{who}_{what}_color.webp', rough=0.08, normal=f'{who}_{what}_normal.jpg', glow=w.glow, glow_map=f'{who}_{what}_color.webp'); parts.append(merged([a for q in P if q.sheet == 'glow' for a in surface(q, (), c)]))
    for q in parts: q.pop('joints'); q.pop('weights')
    g.mesh('m_' + what, parts, skin=False); g.write(); print(f"{w.name}: {sum(len(q['t']) for q in parts)} triangles", flush=True)


def look(who, to, clay):
    """All of them beside each other, from the front and from the side."""
    T = []; x = 0.0
    for w in who:
        at = np.array([x, 0, 0], F); m = turned(65); x += 0.24
        if clay: P = w.pieces(); [q.make() for q in P]; parts = [a for q in P for a in painted(q)]
        else: import make; parts = make.read(w.name)
        for q in parts: T.append(dict(q, p=(q['p'] @ m.T if False else q['p'][:, [2, 1, 0]] * V(1, 1, -1)) + at, n=q['n'][:, [2, 1, 0]] * V(1, 1, -1)))
    c = (x - 0.24) / 2; studio(to, T, [((c, 0.10, 2.2), (c, 0.08, 0), 70), ((c + 1.2, 0.55, 1.9), (c, 0.08, 0), 70)], (1100, 520), 24)


if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; who = [ALL[k]() for k in a if k in ALL] or [k() for k in ALL.values()]; to = a[a.index('--look') + 1] if '--look' in a else None
    if '--clay' not in a: [build(w) for w in who]
    if to: look(who, to, '--clay' in a)
