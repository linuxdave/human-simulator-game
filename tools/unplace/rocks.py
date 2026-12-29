"""What the land of The Unplace grew by itself: rock with bands in it like marzipan, the five mouths of the choir, and hedges that listen.
   Blender -b --factory-startup -P tools/unplace/rocks.py -- [name ...] [--look] [--h 1.0]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forms import *
from book import P as PAGE
from faces import Face, tone, lerp
from folk import Doll, lathe, folds, angle, M


# ---- cliffs ------------------------------------------------------------------------------------------------------------------------
BANDS = [(-9, (0.62, 0.42, 0.40)), (0, (0.78, 0.55, 0.47)), (3, (0.86, 0.72, 0.60)), (5, (0.74, 0.48, 0.46)), (8, (0.52, 0.47, 0.56)), (10, (0.82, 0.62, 0.56)), (13, (0.90, 0.80, 0.66)), (15, (0.62, 0.62, 0.62)), (18, (0.76, 0.46, 0.44)), (22, (0.86, 0.66, 0.58)), (26, (0.56, 0.52, 0.62)), (30, (0.88, 0.76, 0.66)), (36, (0.74, 0.54, 0.54)), (50, (0.8, 0.7, 0.66))]
def band(y): Y = [b[0] for b in BANDS]; return np.stack([np.interp(y, Y, [b[1][i] for b in BANDS]) for i in range(3)], 1).astype(F)
def tilt(p): return p[:, 1] + 1.6 * noise(p, 26, 3) + 0.10 * p[:, 0]
def layers(p, much=0.9):
    """Hard bands stick out, soft ones have been washed away."""
    y = tilt(p); r = np.sin(y * 1.55 + 0.6 * noise(p, 7, 5)) * 0.55 + np.sin(y * 0.62 + 1.3) * 0.8 + np.sin(y * 4.3 + noise(p, 4, 8)) * 0.16; return F(-much) * r + F(0.55) * noise(p, 5.0, 11) + F(0.22) * noise(p, 1.6, 12) + F(0.07) * noise(p, 0.6, 13)
def cliff(seed, towers, lo, hi, h=0.30, caps=True):
    """Towers that have melted together: (x, z, how thick, how high, how much thinner on top)."""
    D = Doll(lo, hi, h, 5.0)
    def rock(p):
        q = p + np.stack([1.8 * noise(p * V(1, 0.35, 1), 11, seed), np.zeros(len(p), F), 1.8 * noise(p * V(1, 0.35, 1), 11, seed + 1)], 1).astype(F); d = None
        for x, z, r, t, k in towers:
            y = np.clip(p[:, 1] / t, 0, 1); a = r * (1.12 - k * y - 0.18 * np.sin(y * np.pi * 1.5)); e = np.hypot(q[:, 0] - x, (q[:, 2] - z) * 1.15) - a.astype(F); e = np.maximum(e, 0) * 0 + e; top = p[:, 1] - t; g = length(np.maximum(np.stack([e + 2.2, top + 2.2], 1), 0)) + np.minimum(np.maximum(e + 2.2, top + 2.2), 0) - F(2.2); d = g if d is None else both(d, g, 3.6)
        return (d + layers(p)) * F(0.72)
    D.add(rock, 'onyx', (0.8, 0.6, 0.55), 1.0, 0.05, 0.25, lambda p, n: lerp(band(tilt(p) + 0.9 * noise(p, 3, 4)), tone(0.42, 0.56, 0.40), 0.75 * ss(0.62, 0.86, n[:, 1] + 0.18 * noise(p, 2.5, 6)) * ss(1.0, 4.0, p[:, 1])))
    return D


# ---- the choir ---------------------------------------------------------------------------------------------------------------------
class Mouth(Face):
    """A mouth that came with the rock. One of these is about two metres to a side of the lips; made larger in the game."""
    def rock(s, p): q = bent(p, 0.9, 0.07, s.seed); d = egg(q, (0, s.mouth[1] - 0.02, 0.02), (s.mouth[0] * 1.85 + 0.05, 0.64, 0.86)); y = p[:, 1] * 16 + 1.3 * noise(p, 0.8, 3 + s.seed); return d + F(0.020) * np.sin(y * 1.55) + F(0.012) * np.sin(y * 4.1) + F(0.026) * noise(p, 0.24, 4) + F(0.010) * noise(p, 0.07, 5)
    def head(s, p, fine=True):
        w, my, up = s.mouth; M_ = p.copy(); M_[:, 0] = np.abs(M_[:, 0]); d = s.rock(p); d = both(d, egg(p, (0, my, 0.62), (w * 1.06, 0.250, s.muzzle * 1.25)), 0.26); d = both(d, s._lips(p), 0.050); g = np.zeros(len(p), F)
        for i in range(9): a = -1.25 + 2.5 * i / 8; x = w * 1.02 * math.sin(a); g = g + F(0.012) * np.exp(-((p[:, 0] - x - 0.30 * x * (np.abs(p[:, 1] - my) - 0.10)) / 0.016) ** 2) * ss(0.075, 0.13, np.abs(p[:, 1] - my)) * ss(0.34, 0.20, np.abs(p[:, 1] - my)) * ss(0.45, 0.6, p[:, 2])
        d = d + g + F(0.030) * np.exp(-(rope(M_, [(w + 0.02, my + up + 0.04, 0.70, 0), (w + 0.06, my + up - 0.02, 0.66, 0), (w + 0.03, my + up - 0.10, 0.66, 0)], 8, reach=0.12) / 0.030) ** 2); d = cut(d, s._slit(p), 0.012); z = float(s.line(0)[1]); d = both(d, rope(p, [(0, my + 0.200, z - 0.40, 0.060), (0, my + 0.095, z - 0.38, 0.026), (0, my + 0.010, z - 0.37, 0.044), (0, my - 0.020, z - 0.37, 0.036)], 8, reach=0.3), 0.045); near = np.abs(d) < 0.05; e = p[near]        # what one says aah for
        if len(e): d = d.copy(); d[near] += F(0.0048) * fbm(e, 0.11, 3, 7 + s.seed)
        return d
    def parts(s, h=0.0125):
        out = {}; w, my, up = s.mouth; big = np.array([w * 1.85 + 0.25, 0.85, 1.18]); p, t, n = cast(s.head, (-big[0], my - 0.84, -0.30), (big[0], my + 0.84, 1.24), h, 1.9, say=s.name); o = shade(s.head, p, n, 0.30); f = hollow(s.head, p, n, 0.026); L = s._lips(p); k = 1 - ss(0.010, 0.075, L + 0.022 * noise(p, 0.09, 6)); z = s.line(np.clip(p[:, 0], -w, w))[1]; bulb = (np.abs(p[:, 0]) < 0.09) * (np.abs(p[:, 2] - z + 0.38) < 0.10) * (p[:, 1] < my + 0.12) * (p[:, 1] > my - 0.09); inn = ss(0.03, 0.12, z - p[:, 2]) * np.maximum(ss(0.055, 0.025, np.abs(s._slit(p))), bulb); o = o * (1 - 0.72 * inn * ss(0.10, 0.34, z - p[:, 2]))
        c = band((p[:, 1] - my) * 14 + 12 + 1.2 * noise(p, 0.3, 4)) * (0.86 + 0.24 * (noise(p, 0.12, 3) * 0.5 + 0.5))[:, None]; c = lerp(c, tone(*s.lip) * (0.84 + 0.30 * (noise(p, 0.06, 5) * 0.5 + 0.5))[:, None], k); c = lerp(c, lerp(np.tile(tone(0.44, 0.10, 0.14), (len(p), 1)), tone(0.20, 0.025, 0.05), ss(0.12, 0.42, z - p[:, 2])), np.clip(inn, 0, 1)); c = lerp(c, tone(0.62, 0.20, 0.24), 0.85 * bulb * inn); c = lerp(c, c * 0.45, 0.75 * ss(0.05, 0.7, f)); c = lerp(c, np.minimum(c * 1.35 + 0.03, 1), 0.6 * ss(0.1, 0.6, -f)); page = np.where((k > 0.5) | (inn > 0.4), PAGE['skin'], PAGE['onyx']).astype(F)
        out['skin'] = dict(vertex=p, index=t, normal=n, color=np.hstack([np.clip(c, 0, 1), (0.25 + 0.75 * o)[:, None]]), uv=np.stack([page, np.where(page == PAGE['skin'], 0.8, 1.0)], 1), uv2=np.stack([s.jaw(p), np.zeros(len(p))], 1))
        z = float(s.line(0)[1]); p, t, n = cast(s.tooth_form, (-w * 1.1, my - 0.2, z - 0.42), (w * 1.1, my + 0.34, z + 0.05), h * 0.75, 1.5); gum = ss(0.055, 0.075, p[:, 1] - s.line(np.clip(p[:, 0], -w, w))[0] - s.gap - s.teeth[2] * 0.35); c = lerp(np.tile(tone(0.86, 0.78, 0.60), (len(p), 1)) * (0.90 + 0.12 * noise(p, 0.05, 2))[:, None], tone(0.62, 0.26, 0.28), gum); out['teeth'] = dict(vertex=p, index=t, normal=n, color=np.hstack([c, np.full((len(p), 1), 0.8)]), uv=np.tile([PAGE['skin'], 0.45], (len(p), 1)), uv2=np.zeros((len(p), 2)))
        p, t, n = cast(s.tongue_form, (-0.42, my - 0.34, z - 0.75), (0.42, my + 0.1, z + 0.02), h, 1.8); c = np.tile(tone(0.74, 0.32, 0.36), (len(p), 1)) * (0.85 + 0.2 * (noise(p, 0.04, 6) * 0.5 + 0.5))[:, None]; out['tongue'] = dict(vertex=p, index=t, normal=n, color=np.hstack([c, np.full((len(p), 1), 0.75)]), uv=np.tile([PAGE['skin'], 0.5], (len(p), 1)), uv2=np.tile([1.0, 0.0], (len(p), 1))); return out


MOUTHS = dict(
    mouth_wide=dict(mouth=(0.46, -0.430, 0.115), up=0.070, low=0.092, gap=0.050, lip=(0.78, 0.30, 0.33), teeth=(10, 0.0, 0.095), muzzle=0.240),
    mouth_round=dict(mouth=(0.25, -0.430, -0.010), up=0.082, low=0.094, gap=0.105, lip=(0.72, 0.34, 0.44), teeth=(5, 0.0, 0.090), muzzle=0.270),
    mouth_glad=dict(mouth=(0.40, -0.430, 0.200), up=0.060, low=0.084, gap=0.070, lip=(0.82, 0.24, 0.26), teeth=(8, 1.0, 0.120), muzzle=0.235),
)


# ---- hedges that listen ------------------------------------------------------------------------------------------------------------
def ear(p, fat=1.0):
    """A left ear, one high, standing on its lobe; it listens to +z."""
    shell = egg(p, (0, 0.56, 0), (0.315, 0.440, 0.125 * fat)); shell = cut(shell, egg(p, (0.020, 0.575, 0.130 * fat), (0.235, 0.340, 0.115 * fat)), 0.05); rim = rope(p, [(0.03, 0.47, 0.060, 0.038), (-0.10, 0.52, 0.075, 0.046), (-0.245, 0.66, 0.060, 0.052), (-0.215, 0.865, 0.062, 0.055), (-0.02, 0.965, 0.066, 0.058), (0.185, 0.885, 0.062, 0.057), (0.270, 0.70, 0.055, 0.054), (0.250, 0.48, 0.045, 0.050), (0.150, 0.27, 0.035, 0.052)], 9); d = both(shell, rim, 0.05)
    d = both(d, rope(p, [(0.110, 0.80, 0.045, 0.034), (0.125, 0.66, 0.060, 0.042), (0.110, 0.50, 0.066, 0.046), (0.040, 0.36, 0.062, 0.046), (-0.055, 0.345, 0.062, 0.040)], 9), 0.05); d = both(d, egg(p, (-0.150, 0.445, 0.075), (0.060, 0.075, 0.055)), 0.05); d = both(d, egg(p, (0.010, 0.180, 0.015), (0.150, 0.165, 0.080 * fat)), 0.09); d = cut(d, egg(p, (-0.035, 0.460, 0.075), (0.060, 0.080, 0.110)), 0.05)
    return d
def hedge_ear(bend=0.0, fat=1.25, seed=0):
    D = Doll((-0.55, -0.06, -0.34), (0.55, 1.12, 0.36), 0.0085, 0.12)
    def f(p): q = p.copy(); q[:, 0] = q[:, 0] - F(bend) * p[:, 1] ** 2; return both(ear(q, fat), egg(p, (0, 0.02, 0), (0.22, 0.10, 0.17)), 0.10) + F(0.010) * noise(p, 0.055, seed) + F(0.006) * noise(p, 0.022, seed + 3)
    D.add(f, 'moss', (0.26, 0.36, 0.20), 1.0, 0.02, 0.6); return D
def hedge_ball(seed=0):
    """A bush that has been cut into a spiral, or tried to."""
    D = Doll((-0.55, -0.05, -0.55), (0.55, 1.30, 0.55), 0.0095, 0.12)
    def f(p): y = p[:, 1]; a = angle(p); r = np.interp(y, [0, 0.10, 0.5, 0.9, 1.22], [0.34, 0.42, 0.33, 0.20, 0.03]).astype(F); w = np.sin(a + y * 21.0); return (np.hypot(p[:, 0], p[:, 2]) - r + F(0.060) * ss(-0.2, 0.75, w) * ss(1.2, 1.0, y) + F(0.012) * noise(p, 0.06, seed) + F(0.006) * noise(p, 0.022, seed + 3)) * F(0.70)
    D.add(lambda p: inside(f(p), np.abs(p[:, 1] - 0.6) - 0.62, 0.05), 'moss', (0.26, 0.36, 0.20), 1.0, 0.02, 0.6); return D


# ---- small things --------------------------------------------------------------------------------------------------------------------
def lump():
    """A lump of sugar, a hand wide."""
    D = Doll((-0.16, -0.16, -0.16), (0.16, 0.16, 0.16), 0.0032, 0.05); D.add(lambda p: box(p, (0, 0, 0), (0.105, 0.085, 0.105), 0.020) + F(0.005) * noise(p, 0.020, 3) + F(0.0035) * noise(p, 0.009, 4) + F(0.012) * ss(0.4, 0.8, noise(p, 0.10, 5)), 'coral', (0.93, 0.89, 0.85), 0.8, 0.002, 0.2); return D
def bell():
    D = Doll((-0.34, -0.42, -0.34), (0.34, 0.34, 0.34), 0.0052, 0.10); C = [(-0.30, 0.285), (-0.26, 0.262), (-0.16, 0.205), (0.0, 0.172), (0.12, 0.150), (0.19, 0.100), (0.22, 0.040)]; D.add(lambda p: lathe(p, C, r=0.008, thick=0.012) + F(0.004) * np.exp(-((p[:, 1] + 0.12) / 0.006) ** 2) + F(0.004) * np.exp(-((p[:, 1] + 0.22) / 0.006) ** 2), 'brass', (0.80, 0.55, 0.20), 0.5); D.add(lambda p: many(0.01, ring(p, (0, 0.27, 0), 0.040, 0.013, 2), rod(p, (0, 0.18, 0), (0, 0.235, 0), 0.03)), 'brass', (0.80, 0.55, 0.20), 0.5); D.add(lambda p: many(0.01, rod(p, (0, 0.18, 0), (0, -0.30, 0), 0.010), ball(p, (0, -0.33, 0), 0.052)), 'brass', (0.5, 0.36, 0.18), 0.8, 0.002); return D


LIST = dict(
    cliff_a=lambda: cliff(3, [(-15, 1, 8.5, 26, 0.35), (-4, -2, 9.0, 34, 0.42), (8, 0, 8.0, 29, 0.38), (17, 2, 6.5, 19, 0.30), (-22, 3, 5.5, 14, 0.25), (2, 6, 5.0, 12, 0.2)], (-32, -3, -16), (30, 38, 16)),
    cliff_b=lambda: cliff(17, [(-9, 0, 7.5, 20, 0.30), (2, -1, 8.5, 38, 0.50), (12, 1, 6.5, 24, 0.36), (-17, 2, 5.0, 10, 0.2)], (-27, -3, -14), (24, 42, 14)), cliff_c=lambda: cliff(29, [(0, 0, 6.0, 17, 0.34), (8, 1, 4.6, 11, 0.24), (-7, 1, 4.2, 8, 0.2)], (-16, -3, -10), (17, 21, 11), 0.21),
    hedge_ear_a=lambda: hedge_ear(0.05, 1.25, 2), hedge_ear_b=lambda: hedge_ear(-0.16, 1.5, 7), hedge_ball=hedge_ball, lump=lump, bell=bell)


if __name__ == '__main__':
    from out import raw
    from look import look
    a = sys.argv[sys.argv.index('--') + 1:]; see = '--look' in a; h = float(a[a.index('--h') + 1]) if '--h' in a else 1.0; names = [q for q in a if not q.startswith('--') and not q.replace('.', '').isdigit()] or list(LIST) + list(MOUTHS)
    for i, n in enumerate(names):
        if n in MOUTHS: m = Mouth(n, 3 + i, **MOUTHS[n]); q = m.parts(0.0110 * h); S = [q['skin'], q['teeth'], q['tongue']]
        else: D = LIST[n](); S = [D.cast(n, D.h * h)]
        if see: look(f"{os.environ['S']}/{n}.png", [(q['vertex'], q['index'], q['normal'], q['color'][:, :3]) for q in S], [(0, 4, 1.62, 0), (-40, 8, 1.62, 0), (75, 10, 1.62, 0)], (400, 520), 20, 0.6, 0.0)
        elif n in MOUTHS: raw(n, [dict(S[0], name='skin')]); raw(n + '_teeth', [S[1]]); raw(n + '_tongue', [S[2]])
        else: raw(n, S)
