"""Faces for everybody who lives in The Unplace, made the way rubber puppets were made: a skin with holes for the eyes, real eyeballs behind them, lids that slide over those, a jaw that takes the skin along, and teeth and a tongue inside.
A face is a list of measures (see Face.PLAIN); whatever somebody does not say stays plain. The head is about one metre from the middle to the side, looks towards +z, and is made smaller or larger afterwards."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forms import *


def tone(*c): return np.array(c, F)
def lerp(c, d, t): t = np.asarray(t, F); return c + (d - c) * (t[:, None] if t.ndim else t)


class Face:
    PLAIN = dict(
        skull=(1.06, 1.06, 0.86), fore=(0.44, 0.36, 0.68, 0.42, 0.44), jowl=0.0,
        brow=(0.335, 0.080, 0.0),                    # how high, how thick, and how worried (the inner ends go up) or cross (down)
        eye=(0.345, 0.095, 0.640, 0.215), slit=(0.98, 0.60, -0.05), deep=0.20,      # where, how large; the hole in the skin: wide, high, and where its middle is (in eye sizes)
        nose=[(0.27, 0.77, 0.060), (0.12, 0.85, 0.068), (-0.02, 0.95, 0.094), (-0.12, 1.02, 0.138)], tip=(0.172, 0.142, 0.138), wing=(0.145, 0.088),
        cheek=(0.53, -0.235, 0.545, 0.35, 0.29, 0.30),
        mouth=(0.40, -0.430, 0.105), up=0.050, low=0.066, gap=0.018, muzzle=0.215, bow=0.020,      # half as wide as it is; how high; how much its corners go up; the lips; how far open; how far it sticks out
        chin=(-0.80, 0.50, 0.25, 0.165, 0.20), ears=0.0, ear=(1.02, -0.02, 0.0), age=1.0, rough=1.0, tilt=0.0,
        wide=0.80, mask=None, skin=(0.80, 0.66, 0.50), blush=(0.80, 0.36, 0.33), shadow=(0.42, 0.26, 0.36), lip=(0.66, 0.27, 0.29), lid=(0.66, 0.50, 0.60), vein=(0.50, 0.46, 0.66), spots=(0.52, 0.34, 0.24), dents=[], teeth=(9, 0.0, 0.075), iris=(0.24, 0.42, 0.44), stretch=(1.0, 1.0, 1.0))

    def __init__(s, name, seed=0, **q): s.name = name; s.seed = seed; s.q = {**Face.PLAIN, **q}; s.__dict__.update(s.q); s.at = V(*s.eye[:3]); s.R = s.eye[3]

    # ---- where things are
    def line(s, x):
        """How high the middle of the mouth is there, and how far out it lies."""
        w, y, up = s.mouth; u = np.asarray(x) / w; return y + up * (u * u) * 0.9 - 0.012, 0.965 + (s.muzzle - 0.215) - 0.235 * np.abs(u) ** 2.2
    def _lips(s, p):
        w, y, up = s.mouth; T, L = s.up, s.low; g = s.gap; X = np.array([-1.0, -0.74, -0.44, -0.18, 0, 0.18, 0.44, 0.74, 1.0]); a = []; b = []
        for i, u in enumerate(X):
            m, z = s.line(u * w); m, z = float(m), float(z); e = 1 - abs(u) ** 2.4; bow = s.bow * (1 if abs(u) in (0.18,) else -0.25 if u == 0 else 0.3 * (1 - abs(u))); a.append((u * w, m + (T * 0.80 + g) * (0.16 + 0.84 * e) + bow, z - 0.030 - 0.010 * e, 0.018 + (T - 0.018) * (0.10 + 0.90 * e))); b.append((u * w * 0.97, m - (L * 0.82 + g) * (0.16 + 0.84 * e), z - 0.045 - 0.006 * e, 0.018 + (L - 0.018) * (0.08 + 0.92 * e)))
        return both(rope(p, a, 8, reach=0.3), rope(p, b, 8, reach=0.3), 0.012)
    def _slit(s, p):
        """The gap between the lips, and the room behind it."""
        w = s.mouth[0]; m, z = s.line(np.clip(p[:, 0], -w, w)); u = np.abs(p[:, 0]) / w; open_ = s.gap * np.clip(1 - u ** 3, 0, 1); d = np.abs(p[:, 1] - m) - open_; d = np.maximum(d, (u - 1.0) * w); d = np.maximum(d, 0.62 - p[:, 2])
        room = egg(p, (0, s.mouth[1] - 0.02, z.max() - 0.36), (w * 0.86, 0.17, 0.25)); return both(d.astype(F), room, 0.02)

    def _press(s, p, m):
        g = np.zeros(len(p), F); a = s.age; front = ss(0.02, 0.32, p[:, 2]); flat = p.copy(); flat[:, 2] = 0; fm = m.copy(); fm[:, 2] = 0; ex, ey, R = s.eye[0], s.eye[1], s.R; w, my, up = s.mouth; nx, nr = s.wing; ny = s.nose[-1][0] - 0.045
        def press(line, deep, wide, whole=False): nonlocal g; r, a_ = rope(flat if whole else fm, [(x, y, 0, 0) for x, y in line], 10, True, reach=wide * 3.2); k = np.sqrt(np.clip(np.sin(np.pi * np.clip(a_, 0.012, 0.988)), 0, 1)); g = g + F(deep) * k * np.exp(-(r / (F(wide) * (0.55 + 0.45 * k))) ** 2) * front      # it begins and ends as nothing
        cy = float(s.line(w)[0]); press([(nx + nr * 0.5, ny + 0.06), (nx + nr + 0.06, ny - 0.03), (w * 0.72 + 0.10, (ny + cy) / 2 + 0.01), (w + 0.055, cy + 0.02), (w + 0.045, cy - 0.14)], 0.040 * a, 0.030)      # from the nose round the mouth
        press([(w + 0.005, cy + 0.055), (w + 0.040, cy + 0.005), (w + 0.015, cy - 0.050)], 0.026 * a, 0.024)
        press([(ex - R * 1.02, ey - R * 0.42), (ex - R * 0.45, ey - R * 0.86), (ex + R * 0.2, ey - R * 0.98), (ex + R * 0.86, ey - R * 0.72), (ex + R * 1.22, ey - R * 0.2)], 0.022 * a, 0.022)      # under the eyes
        press([(ex - R * 0.8, ey - R * 0.86), (ex - R * 0.3, ey - R * 1.20), (ex + R * 0.35, ey - R * 1.30), (ex + R * 1.0, ey - R * 1.02)], 0.017 * a, 0.020)
        press([(ex - R * 1.08, ey + R * 0.42), (ex - R * 0.55, ey + R * 0.90), (ex + R * 0.1, ey + R * 1.04), (ex + R * 0.75, ey + R * 0.84), (ex + R * 1.20, ey + R * 0.32)], 0.026, 0.020)      # over the lids
        by = s.brow[0]
        for i in range(4):
            y = by + 0.165 + 0.085 * i; q = s.skull[0] * (0.44 + (0.05 if i == 1 else 0) - 0.05 * max(i - 1, 0)); k = s.brow[2] * 0.06
            press([(-q, y - 0.035), (-q * 0.62, y + 0.024), (-q * 0.18, y - 0.004 + k), (q * 0.22, y - 0.010 + 0.012 * (i % 2) + k), (q * 0.64, y + 0.026), (q, y - 0.022)], (0.021 - 0.002 * i) * a, 0.022, True)
        for v in (0.42, 0.08, -0.26): c, z = math.cos(v), math.sin(v); x0 = ex + R * 1.30; press([(x0, ey + 0.05 * v), (x0 + 0.09 * c, ey + 0.12 * z), (x0 + 0.19 * c, ey + 0.01 + 0.22 * z)], 0.016 * a, 0.016)      # everybody here has laughed a good deal
        cy2 = my - 0.20 - s.low; press([(-0.26, cy2 - 0.030), (-0.10, cy2), (0.10, cy2), (0.26, cy2 - 0.030)], 0.026, 0.045, True)
        press([(0.040, ny - 0.05), (0.036, my + 0.11)], -0.008, 0.016); press([(0.0, ny - 0.045), (0.0, my + 0.10)], 0.020, 0.020, True); press([(0.058, by - 0.085), (0.048, by), (0.066, by + 0.09)], 0.016 * a, 0.016)
        for x in (0.16, 0.30, 0.44): press([(x * w / 0.4, my + 0.075 + s.up), (x * w / 0.4 * 0.96, my + 0.028 + s.up)], 0.008 * a, 0.012)
        return g

    def _dents(s, p):
        r = np.zeros(len(p), F); a, b, c = s.skull
        for x, y, w in s.dents:
            z = c * math.sqrt(max(1 - (x / a) ** 2 - (y / b) ** 2, 0.02)); d = np.sqrt((p[:, 0] - F(x)) ** 2 + (p[:, 1] - F(y)) ** 2 + ((p[:, 2] - F(z)) * 0.55) ** 2) / F(w); r = r + F(w) * (0.34 * np.exp(-(d / 0.62) ** 4) - 0.12 * np.exp(-((d - 1.0) / 0.26) ** 2))
        return r

    def head(s, p, fine=True):
        """The skin."""
        q = bent(p, 0.60, 0.016, 3 + s.seed); m = q.copy(); m[:, 0] = np.abs(m[:, 0]); M = p.copy(); M[:, 0] = np.abs(M[:, 0]); d = egg(q, (0, 0, 0), s.skull); y, z, *r = s.fore; d = both(d, egg(q, (0, y, z), r), 0.50); ex, ey, ez, R = s.eye
        if s.jowl: d = both(d, egg(m, (s.cheek[0] * 0.95, s.mouth[1] - 0.22, 0.34), (0.35 * s.jowl, 0.31 * s.jowl, 0.36 * s.jowl)), 0.46)
        h, k, w = s.brow; d = both(d, rope(m, [(ex + 0.30, h - 0.165 - 0.05 * w, ez - 0.09, k * 0.6), (ex + 0.155, h - 0.05 * w, ez + 0.045, k), (ex - 0.065, h + 0.030 + 0.03 * w, ez + 0.145, k * 1.08), (0.10, h - 0.065 + 0.11 * w, ez + 0.170, k * 0.72)], 10, reach=0.5), 0.26)
        d = cut(d, egg(m, (ex, ey + 0.02, ez + 0.245), (R * 1.18, R * 0.80, R * 0.80)), s.deep); d = both(d, egg(m, s.cheek[:3], s.cheek[3:]), 0.24)
        n = s.nose; d = both(d, rope(q, [(0, a, b, c) for a, b, c in n], 10, reach=0.5), 0.16); tx, ty, tz = n[-1][0] - 0.015, n[-1][1] + 0.012, 0; d = both(d, egg(q, (0, tx, ty), s.tip), 0.08); wx, wr = s.wing; d = both(d, egg(m, (wx, tx - 0.030, ty - 0.110), (wr * 1.05, wr * 0.95, wr * 1.28)), 0.075)
        w, my, up = s.mouth; d = both(d, egg(q, (0, my - 0.04, 0.68), (w * 1.02, 0.235, s.muzzle)), 0.18); a, b, *r = s.chin; d = both(d, egg(q, (0, a, b), r), 0.36)
        if s.ears:
            e = s.ears; T = turned(-38, 0, -8); x, y, z = s.ear; x *= s.skull[0]; u = (m - V(x, y, z)) @ T / F(e); shell = egg(u, (0, 0, 0), (0.30, 0.40, 0.085)); shell = cut(shell, egg(u, (0.015, 0.02, 0.085), (0.215, 0.305, 0.085)), 0.05)
            shell = both(shell, rope(u, [(-0.10, 0.20, 0.03, 0.028), (0.04, 0.26, 0.04, 0.034), (0.16, 0.12, 0.04, 0.034), (0.13, -0.08, 0.035, 0.030), (0.02, -0.20, 0.03, 0.026)], 8, reach=0.3), 0.045); shell = both(shell, egg(u, (-0.07, -0.33, 0.015), (0.12, 0.13, 0.055)), 0.07); d = both(d, shell * F(e), 0.10 * e)
        d = both(d, ball(M, s.at, R * 1.30), 0.055); d = both(d, s._lips(p), 0.036); d = cut(d, egg(m, (wx * 0.55, tx - 0.092, ty - 0.060), (0.046, 0.036, 0.080)), 0.030); d = d + s._press(p, M) + s._dents(p)
        a, b, c = s.slit; d = cut(d, egg(M, (ex, ey + c * R, ez + R * 0.95), (R * a, R * b, R * 0.95)), 0.020); d = cut(d, ball(M, s.at, R * 1.150), 0.008); d = cut(d, s._slit(p), 0.012)
        if s.mask is not None: d = inside(d, F(s.mask) - p[:, 2], 0.07)
        if fine:
            near = np.abs(d) < 0.05; e = p[near]; d = d.copy()
            if len(e): d[near] += F(0.0052 * s.rough) * fbm(e, 0.13, 3, 7 + s.seed) + F(0.0040 * s.rough) * (ridges(bent(e, 0.2, 0.05, 2), 0.11, 2, 4 + s.seed) - 0.35)
        return d

    def lid_form(s, p):
        """The upper lid of one eye, about the middle of that eye: half a shell with folds in it, and lashes like the fringe of a lampshade. Its edge lies where the eye looks: turning it round x opens and closes it."""
        R = s.R; r = length(p); shell = np.abs(r - R * 1.062) - R * 0.050; f = F(0.006) * np.exp(-((p[:, 1] - R * 0.45 + 0.16 * p[:, 0] ** 2) / 0.012) ** 2) + F(0.004) * np.exp(-((p[:, 1] - R * 0.62 + 0.10 * p[:, 0] ** 2) / 0.010) ** 2) + F(0.0020) * noise(p, 0.05, 5)
        d = inside(shell + f, -p[:, 1] - 0.0, 0.010); hem = rope(p, [(R * 1.080 * math.cos(a), 0.0, R * 1.080 * math.sin(a), R * 0.066) for a in np.linspace(-0.15, math.pi + 0.15, 9)], 6); d = both(d, hem, 0.012)
        for i in range(11): a = 0.52 + 2.10 * i / 10; c, z = math.cos(a), math.sin(a); L = 0.26 + 0.07 * math.sin(math.pi * i / 10); d = both(d, rope(p, [(R * 1.09 * c, -0.002, R * 1.09 * z, R * 0.046), (R * (1.09 + L * 0.55) * c * 1.02, -R * 0.105, R * (1.09 + L * 0.55) * z, R * 0.036), (R * (1.09 + L) * c * 1.06, -R * 0.03, R * (1.09 + L) * z, R * 0.016)], 5, reach=0.08), 0.008)
        return d

    def tooth_form(s, p):
        n, missing, h = s.teeth; w = s.mouth[0]; d = np.full(len(p), 1e3, F); rng = np.random.default_rng(s.seed + 4)
        for i in range(n):
            u = (i + 0.5) / n * 2 - 1; a, b, c = rng.normal(size=3)
            if missing and abs(u) < 0.25 and i % 2 == 0 and u > 0: continue
            x = u * w * s.wide; m, z = s.line(x); k = 1 - 0.28 * abs(u); d = np.minimum(d, box(p, (x, float(m) + s.gap * 0.9 + 0.022 + 0.006 * a, float(z) - 0.140 - 0.010 * b), (w * s.wide / n * 0.90 * k, h * k * (0.86 + 0.12 * c), 0.030), 0.024, turned(-34 * u + 4 * a, 0, 5 * b)))
        return both(d, rope(p, [(u * w * (s.wide + 0.04), float(s.line(u * w * s.wide)[0]) + s.gap + h * 0.78, float(s.line(u * w * s.wide)[1]) - 0.200, 0.040) for u in np.linspace(-1, 1, 7)], 6), 0.018)
    def tongue_form(s, p):
        w, my, _ = s.mouth; z = float(s.line(0)[1]); d = rope(p, [(0, my - 0.12, z - 0.56, 0.12), (0, my - 0.075, z - 0.36, 0.125), (0, my - 0.075, z - 0.20, 0.105), (0, my - 0.085, z - 0.13, 0.075)], 8); q = p.copy(); q[:, 0] *= 0.62; d = rope(q, [(0, my - 0.12, z - 0.56, 0.10), (0, my - 0.085, z - 0.36, 0.105), (0, my - 0.080, z - 0.21, 0.092), (0, my - 0.088, z - 0.14, 0.066)], 8)
        return d + F(0.016) * np.exp(-(p[:, 0] / 0.022) ** 2) * ss(my - 0.09, my - 0.02, p[:, 1]) + F(0.0030) * noise(p, 0.022, 9)

    # ---- how much of the skin goes along with the jaw (0..1) and with a breath
    def jaw(s, p):
        w = s.mouth[0]; x = np.clip(p[:, 0], -w * 1.5, w * 1.5); m, _ = s.line(np.clip(p[:, 0], -w, w)); wide = 0.012 + 0.16 * ss(w * 0.82, w * 1.35, np.abs(p[:, 0])); return ss(-wide, wide, m - p[:, 1]) * ss(-0.10, 0.42, p[:, 2]) * (1 - ss(w * 1.25, w * 2.2, np.abs(p[:, 0]))) * (1 - 0.65 * ss(0.62, 1.05, -p[:, 1] - 0.12))

    # ---- paint, put on with a sponge and an airbrush
    def paint(s, p, n, open_, fold):
        M = p.copy(); M[:, 0] = np.abs(M[:, 0]); c = np.tile(tone(*s.skin), (len(p), 1)); k = s.seed; ex, ey, ez, R = s.eye; big = noise(p, 0.55, 11 + k) * 0.5 + 0.5; mid = noise(p, 0.17, 12 + k) * 0.5 + 0.5; small = noise(p, 0.05, 13 + k) * 0.5 + 0.5; blush, dark, lip, lid, vein, spots = (tone(*q) for q in (s.blush, s.shadow, s.lip, s.lid, s.vein, s.spots))
        c = c * (0.90 + 0.12 * big + 0.08 * mid + 0.05 * small)[:, None]; c = lerp(c, blush, 0.20 * ss(0.45, 0.85, mid) + 0.10 * ss(0.5, 0.8, small)); c = lerp(c, vein, 0.22 * ss(0.55, 0.95, 1 - big) + 0.30 * ss(0.62, 0.90, ridges(bent(p, 0.3, 0.10, 6 + k), 0.34, 2, 8 + k)) * ss(0.35, 0.75, big))
        spot = lambda x, y, z, r: np.exp(-((M[:, 0] - x) ** 2 + (p[:, 1] - y) ** 2 + (p[:, 2] - z) ** 2) / (r * r)); c = lerp(c, blush, np.clip(0.75 * spot(s.cheek[0] * 0.98, s.cheek[1] + 0.02, 0.80, 0.30) + 0.85 * spot(0, s.nose[-1][0] - 0.03, s.nose[-1][1] + 0.12, 0.185) + 0.45 * spot(0, s.chin[0], s.chin[1] + 0.25, 0.20) + (0.6 * spot(s.ear[0] * s.skull[0] + 0.12 * s.ears, s.ear[1], 0, 0.34 * s.ears) if s.ears else 0), 0, 1) * (0.75 + 0.5 * (small - 0.5)))
        c = lerp(c, lid, 0.62 * np.exp(-((length(M - V(ex, ey + R * 0.2, ez)) - R * 1.3) / (R * 0.55)) ** 2) * ss(ey - R * 0.3, ey + R * 0.5, p[:, 1])); c = lerp(c, spots, 0.55 * ss(0.66, 0.80, noise(p, 0.085, 21 + k) * 0.5 + 0.5) * ss(0.4, 0.7, big))
        L = s._lips(p); c = lerp(c, lip * (0.86 + 0.28 * small)[:, None], 0.90 * (1 - ss(0.004, 0.030, L))); c = lerp(c, dark, np.clip(0.85 * ss(0.05, 0.75, fold) + 0.62 * (1 - ss(0.25, 0.80, open_)), 0, 0.92)); c = lerp(c, c * 1.16 + 0.02, ss(0.10, 0.55, -fold) * 0.7)
        w, my, _ = s.mouth; m, z = s.line(np.clip(p[:, 0], -w, w)); deep = ss(0.03, 0.14, z - p[:, 2]) * (1 - ss(0.0, 0.05, np.abs(p[:, 1] - my) - 0.19)) * ss(-0.02, 0.02, egg(p, (0, my - 0.02, 0.60), (w * 0.86, 0.17, 0.25)) * -1 + 0.03) * (np.abs(p[:, 0]) < w); c = lerp(c, tone(0.30, 0.07, 0.10), deep * 0.95); return np.clip(c, 0, 1)

    def parts(s, h=0.010):
        """Everything that is cast, ready to be packed: name -> (p, t, n, colour with how open it is, [jaw, breath])."""
        out = {}; k = V(*s.stretch); big = np.array(s.skull) * 1.25 + [0.35 * s.ears + 0.1, 0.12, 0.45]; p, t, n = cast(s.head, -big, big, h, 1.9, say=s.name); o = shade(s.head, p, n, 0.34); f = hollow(s.head, p, n, 0.030); c = s.paint(p, n, o, f); out['skin'] = [p, t, n, np.hstack([c, (0.25 + 0.75 * o)[:, None]]), np.stack([s.jaw(p), ss(-0.9, 0.4, -p[:, 1])], 1)]
        R = s.R; p, t, n = cast(s.lid_form, (-R * 1.6, -R * 0.5, -R * 1.3), (R * 1.6, R * 1.3, R * 1.7), R * 0.034, 2.0); a = ss(0.0, -R * 0.05, p[:, 1]) * ss(R * 1.14, R * 1.20, length(p)); c = np.tile(tone(*s.skin) * 0.95, (len(p), 1)); c = lerp(c, tone(*s.lid), 0.75); c *= (0.86 + 0.22 * (noise(p, 0.06, 3) * 0.5 + 0.5))[:, None]; c = lerp(c, tone(*s.shadow), 0.7 * np.clip(hollow(s.lid_form, p, n, 0.02), 0, 1)); hem = np.exp(-((p[:, 1]) / (R * 0.05)) ** 2); c = lerp(c, tone(0.16, 0.10, 0.13), np.maximum(a, 0.65 * hem)); out['lid'] = [p, t, n, np.hstack([c, np.ones((len(p), 1))]), np.zeros((len(p), 2))]
        z = float(s.line(0)[1]); my = s.mouth[1]; w = s.mouth[0]; p, t, n = cast(s.tooth_form, (-w * 1.1, my - 0.2, z - 0.42), (w * 1.1, my + 0.32, z + 0.05), h * 0.75, 1.5); gum = ss(0.055, 0.075, p[:, 1] - s.line(np.clip(p[:, 0], -w, w))[0] - s.gap - s.teeth[2] * 0.35); c = lerp(np.tile(tone(0.86, 0.78, 0.60), (len(p), 1)) * (0.90 + 0.12 * noise(p, 0.05, 2))[:, None], tone(0.62, 0.26, 0.28), gum); out['teeth'] = [p, t, n, np.hstack([c, np.full((len(p), 1), 0.8)]), np.zeros((len(p), 2))]
        p, t, n = cast(s.tongue_form, (-0.35, my - 0.32, z - 0.75), (0.35, my + 0.1, z + 0.02), h, 1.8); c = np.tile(tone(0.74, 0.32, 0.36), (len(p), 1)) * (0.85 + 0.2 * (noise(p, 0.04, 6) * 0.5 + 0.5))[:, None]; out['tongue'] = [p, t, n, np.hstack([c, np.full((len(p), 1), 0.7)]), np.stack([np.ones(len(p), F), np.zeros(len(p), F)], 1)]; return out


FACES = dict(
    # the Understudy, who is the moon if anybody asks
    moon=dict(skull=(1.10, 1.10, 0.86), fore=(0.44, 0.38, 0.70, 0.44, 0.46), dents=[(-0.55, 0.70, 0.16), (0.26, 0.86, 0.12), (0.68, 0.50, 0.10), (-0.88, 0.12, 0.11), (0.90, -0.20, 0.13), (-0.62, -0.66, 0.13), (0.52, -0.80, 0.09), (0.05, 0.64, 0.055), (-0.24, 1.0, 0.07), (0.95, 0.18, 0.055), (-0.80, -0.36, 0.05)],
              mouth=(0.42, -0.440, 0.135), chin=(-0.79, 0.47, 0.24, 0.15, 0.19), cheek=(0.55, -0.225, 0.56, 0.36, 0.29, 0.30), skin=(0.86, 0.76, 0.54), blush=(0.86, 0.45, 0.40), shadow=(0.42, 0.31, 0.50), lip=(0.74, 0.36, 0.38), lid=(0.62, 0.54, 0.74), slit=(0.98, 0.66, -0.02), teeth=(8, 0.0, 0.085)),
    # Mr. Presently, usher: long, thin, extremely correct
    usher=dict(skull=(0.74, 1.12, 0.78), fore=(0.62, 0.30, 0.52, 0.46, 0.44), brow=(0.30, 0.050, 0.9), eye=(0.265, 0.095, 0.610, 0.150), slit=(0.98, 0.52, -0.10), nose=[(0.24, 0.74, 0.042), (0.06, 0.86, 0.052), (-0.14, 1.02, 0.066), (-0.34, 1.12, 0.090)], tip=(0.105, 0.120, 0.100), wing=(0.066, 0.058), cheek=(0.40, -0.16, 0.56, 0.17, 0.24, 0.20),
               mouth=(0.205, -0.610, -0.035), up=0.036, low=0.046, muzzle=0.190, chin=(-1.02, 0.46, 0.15, 0.20, 0.17), ears=0.92, ear=(0.98, -0.02, -0.05), age=1.15, skin=(0.76, 0.70, 0.60), blush=(0.74, 0.38, 0.36), shadow=(0.34, 0.28, 0.38), lip=(0.60, 0.30, 0.32), lid=(0.52, 0.50, 0.62), iris=(0.40, 0.30, 0.16), teeth=(5, 0.0, 0.070)),
    # Old Tuffet, who minds the chairs, and has begun to look like one
    tuffet=dict(skull=(1.26, 0.86, 0.92), fore=(0.30, 0.34, 0.86, 0.34, 0.46), jowl=1.15, brow=(0.335, 0.120, 0.2), eye=(0.330, 0.125, 0.725, 0.130), slit=(0.98, 0.56, -0.05), nose=[(0.24, 0.80, 0.070), (0.12, 0.90, 0.090), (0.0, 1.02, 0.130), (-0.09, 1.08, 0.170)], tip=(0.245, 0.185, 0.175), wing=(0.205, 0.105), cheek=(0.64, -0.16, 0.60, 0.40, 0.29, 0.30),
                mouth=(0.46, -0.420, 0.120), up=0.046, low=0.070, chin=(-0.72, 0.52, 0.34, 0.17, 0.22), ears=0.60, ear=(1.00, 0.02, 0.0), age=1.25, skin=(0.78, 0.55, 0.40), blush=(0.80, 0.28, 0.24), shadow=(0.38, 0.20, 0.22), lip=(0.64, 0.27, 0.25), lid=(0.62, 0.40, 0.36), iris=(0.22, 0.34, 0.20), teeth=(7, 1.0, 0.090)),
    # Madame Undercoat, who paints tomorrow's sky and is not to be hurried
    paint=dict(skull=(0.92, 0.98, 0.84), fore=(0.48, 0.32, 0.60, 0.38, 0.42), brow=(0.400, 0.052, 0.35), eye=(0.330, 0.115, 0.640, 0.190), slit=(1.0, 0.68, 0.0), nose=[(0.26, 0.76, 0.050), (0.14, 0.92, 0.060), (0.0, 1.10, 0.066), (-0.16, 1.14, 0.080)], tip=(0.092, 0.090, 0.090), wing=(0.066, 0.056), cheek=(0.50, -0.15, 0.58, 0.26, 0.21, 0.24),
               mouth=(0.46, -0.445, 0.170), up=0.042, low=0.056, gap=0.030, chin=(-0.86, 0.60, 0.17, 0.15, 0.20), ears=0.62, ear=(0.98, 0.0, 0.0), age=1.05, skin=(0.84, 0.62, 0.50), blush=(0.88, 0.36, 0.34), shadow=(0.40, 0.24, 0.34), lip=(0.80, 0.20, 0.24), lid=(0.28, 0.62, 0.62), iris=(0.16, 0.30, 0.50), teeth=(8, 1.0, 0.095)),
    # Nobody's Aunts: Hem, who worries, Haw, who laughs, and Um, who has forgotten why
    hem=dict(skull=(0.84, 1.08, 0.82), fore=(0.52, 0.32, 0.58, 0.42, 0.44), brow=(0.350, 0.052, 1.5), eye=(0.310, 0.100, 0.625, 0.180), slit=(0.98, 0.70, 0.0), nose=[(0.25, 0.75, 0.046), (0.10, 0.86, 0.054), (-0.06, 0.98, 0.066), (-0.20, 1.04, 0.088)], tip=(0.110, 0.095, 0.095), wing=(0.102, 0.066), cheek=(0.44, -0.18, 0.56, 0.20, 0.26, 0.23),
             mouth=(0.235, -0.540, -0.060), up=0.048, low=0.058, chin=(-0.92, 0.50, 0.17, 0.17, 0.18), ears=0.55, ear=(0.98, -0.05, 0.0), age=1.3, skin=(0.84, 0.72, 0.66), blush=(0.88, 0.44, 0.50), shadow=(0.40, 0.28, 0.44), lip=(0.74, 0.24, 0.36), lid=(0.46, 0.60, 0.78), iris=(0.30, 0.46, 0.60)),
    haw=dict(skull=(1.18, 0.98, 0.90), fore=(0.38, 0.36, 0.76, 0.40, 0.46), jowl=0.9, brow=(0.400, 0.066, 0.4), eye=(0.360, 0.120, 0.690, 0.165), slit=(1.0, 0.46, -0.05), nose=[(0.25, 0.80, 0.056), (0.13, 0.88, 0.066), (0.02, 0.98, 0.096), (-0.07, 1.04, 0.130)], tip=(0.165, 0.135, 0.130), wing=(0.140, 0.084), cheek=(0.60, -0.13, 0.64, 0.38, 0.30, 0.31),
             mouth=(0.50, -0.420, 0.230), up=0.044, low=0.060, gap=0.050, chin=(-0.82, 0.55, 0.26, 0.17, 0.21), ears=0.50, ear=(0.98, -0.05, 0.0), age=1.1, skin=(0.88, 0.68, 0.56), blush=(0.92, 0.36, 0.38), shadow=(0.42, 0.22, 0.32), lip=(0.84, 0.16, 0.24), lid=(0.40, 0.70, 0.58), iris=(0.34, 0.24, 0.12), teeth=(9, 1.0, 0.105)),
    um=dict(skull=(0.98, 1.10, 0.86), fore=(0.54, 0.34, 0.66, 0.40, 0.44), brow=(0.385, 0.070, 0.1), eye=(0.350, 0.075, 0.650, 0.230), slit=(0.98, 0.58, -0.12), nose=[(0.24, 0.76, 0.062), (0.08, 0.86, 0.078), (-0.10, 0.98, 0.104), (-0.24, 1.03, 0.134)], tip=(0.150, 0.150, 0.125), wing=(0.142, 0.080), cheek=(0.52, -0.28, 0.54, 0.31, 0.33, 0.28),
            mouth=(0.300, -0.570, 0.020), up=0.058, low=0.076, chin=(-0.92, 0.48, 0.22, 0.17, 0.19), jowl=0.8, ears=0.60, ear=(0.99, -0.05, 0.0), age=1.2, skin=(0.80, 0.70, 0.74), blush=(0.82, 0.42, 0.52), shadow=(0.36, 0.26, 0.46), lip=(0.66, 0.24, 0.42), lid=(0.72, 0.58, 0.30), iris=(0.42, 0.36, 0.52)),
    # those who are waiting
    first=dict(skull=(0.90, 0.96, 0.80), brow=(0.330, 0.062, 0.8), eye=(0.315, 0.110, 0.615, 0.170), nose=[(0.25, 0.74, 0.056), (0.12, 0.84, 0.070), (-0.02, 0.96, 0.100), (-0.12, 1.02, 0.140)], tip=(0.170, 0.150, 0.140), wing=(0.150, 0.078), mouth=(0.30, -0.470, -0.010), chin=(-0.80, 0.50, 0.22, 0.16, 0.19), ears=0.85, ear=(1.0, 0.0, 0.0), age=1.0, skin=(0.62, 0.72, 0.60), blush=(0.80, 0.52, 0.46), shadow=(0.26, 0.32, 0.36), lip=(0.66, 0.40, 0.38), lid=(0.42, 0.52, 0.56), iris=(0.52, 0.34, 0.12)),
    # faces for things that have none of their own
    mask_a=dict(mask=0.46, skull=(0.92, 0.84, 0.82), fore=(0.34, 0.34, 0.60, 0.34, 0.44), eye=(0.330, 0.110, 0.630, 0.180), nose=[(0.25, 0.76, 0.060), (0.12, 0.86, 0.080), (-0.01, 0.99, 0.116), (-0.10, 1.05, 0.160)], tip=(0.205, 0.168, 0.158), wing=(0.176, 0.092), mouth=(0.34, -0.430, 0.060), chin=(-0.66, 0.52, 0.22, 0.13, 0.18), age=1.1, skin=(0.80, 0.62, 0.52), blush=(0.86, 0.36, 0.36), lid=(0.50, 0.58, 0.66), iris=(0.46, 0.30, 0.10), teeth=(7, 1.0, 0.085)),
    mask_b=dict(mask=0.46, skull=(0.80, 0.94, 0.80), fore=(0.42, 0.32, 0.54, 0.40, 0.44), brow=(0.345, 0.055, 1.1), eye=(0.295, 0.110, 0.620, 0.200), slit=(0.98, 0.72, 0.0), nose=[(0.25, 0.74, 0.046), (0.08, 0.88, 0.054), (-0.10, 1.06, 0.066), (-0.26, 1.14, 0.088)], tip=(0.108, 0.104, 0.102), wing=(0.078, 0.060), mouth=(0.22, -0.520, -0.040), up=0.050, low=0.060, chin=(-0.76, 0.52, 0.17, 0.13, 0.17), age=1.2, skin=(0.74, 0.68, 0.66), blush=(0.80, 0.44, 0.48), lid=(0.66, 0.46, 0.50), iris=(0.26, 0.44, 0.30))
)


def ready(name, h):
    """All the parts of a face, as out.raw wants them."""
    s = Face(name, seed=sum(map(ord, name)) % 40, **FACES[name]); q = s.parts(h); r = {}
    for k, dull in (('skin', 0.72), ('lid', 0.70), ('teeth', 0.42), ('tongue', 0.45)): p, t, n, c, w = q[k]; r[k] = dict(vertex=p, index=t, normal=n, color=c, uv=np.tile([0.0, dull], (len(p), 1)), uv2=w)
    return s, r


if __name__ == '__main__':
    import time
    from look import look
    a = sys.argv[sys.argv.index('--') + 1:]; h = float(a[1]) if len(a) > 1 else 0.014
    if '--cast' in a:
        import json
        from out import raw, ROOT
        f = os.path.join(ROOT, 'data', 'unplace_faces.json'); known = json.load(open(f)) if os.path.exists(f) else {}
        for n in a[0].split(','):
            s, r = ready(n, h); [raw(f'{n}_{k}', [v]) for k, v in r.items()]; z = float(s.line(0)[1]); known = json.load(open(f)) if os.path.exists(f) else {}; known[n] = dict(eye=[float(v) for v in s.at], r=float(s.R), iris=list(s.iris), hinge=[0.0, float(s.mouth[1]) + 0.22, -0.10], mouth=[0.0, float(s.mouth[1]), z]); json.dump(dict(sorted(known.items())), open(f, 'w'), indent=1)
        sys.exit()
    for n in a[0].split(','):
        s = Face(n, seed=sum(map(ord, n)) % 40, **FACES[n]); t0 = time.time(); q = s.parts(h); print(n, f'{time.time() - t0:.1f} s'); T = turned(0, float(a[2]) if len(a) > 2 else 26, 0); L = []
        for k in ('skin', 'teeth', 'tongue'): p, t, m, c, _ = q[k]; L.append((p, t, m, c))
        for x in (-1, 1):
            p, t, m, c, _ = q['lid']; e = s.at * V(x, 1, 1); L.append((p @ T.T + e, t, m @ T.T, c)); u = np.linspace(0, np.pi, 40); v = np.linspace(0, 2 * np.pi, 81); U, W = np.meshgrid(u, v, indexing='ij'); b = np.stack([np.sin(U) * np.cos(W), np.cos(U), np.sin(U) * np.sin(W)], -1).reshape(-1, 3); i = np.arange(39)[:, None] * 81 + np.arange(80)[None]; i = i.ravel(); L.append((b * s.R * 0.985 + e, np.vstack([np.stack([i, i + 1, i + 82], 1), np.stack([i, i + 82, i + 81], 1)]), b, np.where((b[:, 2:] > 0.93), 0.05, np.where(b[:, 2:] > 0.80, np.array([s.iris]), 0.86)) * np.ones(3)))
        look(f"{os.environ['S']}/{n}.png", L, [(0, 3, 1.75, 0), (-36, 6, 1.75, 0), (80, 0, 1.75, 0)])
