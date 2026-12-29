"""Bodies, clothes, hands and hats for everybody in The Unplace (the faces are in faces.py). A doll is a heap of parts; each part knows what it is made of, and they are cast in one piece.
   Blender -b --factory-startup -P tools/unplace/folk.py -- [name ...] [--look] [--h 1.0]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forms import *
from book import P as PAGE

INK, GOLD, BONE = (0.035, 0.03, 0.045), (0.80, 0.55, 0.20), (0.80, 0.74, 0.62)


class Doll:
    def __init__(s, lo, hi, h, reach=0.12): s.parts = []; s.lo = lo; s.hi = hi; s.h = h; s.reach = reach
    def add(s, f, page='skin', tint=(0.8, 0.8, 0.8), gloss=1.0, k=0.008, wear=0.35, paint=None): s.parts.append((f, PAGE[page], np.array(tint, F), gloss, k, wear, paint)); return s
    def form(s, p):
        d = None
        for f, _, _, _, k, *_ in s.parts: e = f(p); d = e if d is None else both(d, e, k)
        return d
    def cast(s, name='', h=None):
        """-> dict for out.raw: colour with openness, and in uv the page and how dull it is."""
        p, t, n = cast(s.form, s.lo, s.hi, h or s.h, 1.9, 0.017, say=name); D = np.stack([evaluate(q[0], p) for q in s.parts]); who = D.argmin(0); o = shade(s.form, p, n, s.reach); f = np.clip(hollow(s.form, p, n, s.reach * 0.09), -1, 1); c = np.stack([q[2] for q in s.parts])[who]; wear = np.array([q[5] for q in s.parts], F)[who]
        for i, q in enumerate(s.parts):
            if q[6] is not None and (who == i).any(): j = who == i; c[j] = q[6](p[j], n[j])
        u = s.h / 0.012; big = noise(p, 0.30 * u, 3) * 0.5 + 0.5; small = noise(p, 0.06 * u, 5) * 0.5 + 0.5; c = c * (0.82 + 0.24 * big + 0.10 * small)[:, None]; c = c * (1 - (0.55 * ss(0.05, 0.7, f) * wear)[:, None]); c = c + (np.minimum(c * 1.5 + 0.05, 1) - c) * (0.55 * ss(0.10, 0.6, -f) * wear)[:, None]; c = c * (0.62 + 0.38 * o)[:, None]
        return dict(vertex=p, index=t, normal=n, color=np.hstack([np.clip(c, 0, 1), (0.2 + 0.8 * o)[:, None]]), uv=np.stack([np.array([q[1] for q in s.parts], F)[who], np.array([q[3] for q in s.parts], F)[who]], 1), uv2=np.stack([np.zeros(len(p), F), ss(0.0, 1.0, (p[:, 1] - s.lo[1]) / (s.hi[1] - s.lo[1]))], 1))


# ---- how cloth falls -------------------------------------------------------------------------------------------------------------
def lathe(p, profile, wide=1.0, deep=1.0, at=(0, 0, 0), r=0.01, thick=None, wave=None):
    """Something round about an upright line: (height, radius) from below upwards. thick: only its skin."""
    q = p - V(*at); y = q[:, 1]; Y, R = curve([(a, b) for a, b in profile], 7).T.astype(float) if len(profile) > 2 else np.array(profile, float).T; a = np.interp(y, Y, R).astype(F) + (0 if wave is None else wave(q).astype(F)); g = np.interp(y, (Y[1:] + Y[:-1]) / 2, np.diff(R) / np.maximum(np.diff(Y), 1e-4)); d = (np.hypot(q[:, 0] / F(wide), q[:, 2] / F(deep)) - a) * F(min(wide, deep)) / np.sqrt(1 + g * g).astype(F)
    if thick: d = np.abs(d) - F(thick)
    return inside(d, np.abs(y - F((Y[0] + Y[-1]) / 2)) - F((Y[-1] - Y[0]) / 2), r)
def angle(p): return np.arctan2(p[:, 0], p[:, 2])
def folds(p, much, across=0.10, along=0.7, seed=0, axis=1):
    """Soft creases that run along one axis."""
    k = np.full(3, 1 / across, F); k[axis] = 1 / along; return F(much) * (noise(p * k, 1.0, seed) * 0.65 + (1 - np.abs(noise(p * k * F(0.55), 1.0, seed + 9))) ** 3 * 0.6 - 0.22)
def rumple(p, much, size, seed=0): return F(much) * (ridges(bent(p, size * 1.6, size * 0.5, seed), size, 2, seed + 2) - 0.4)
def sleeve(p, line, seed=0, much=0.010, size=1.0): d, a = rope(p, line, 14, True); return d + F(much) * (np.sin(a * 60 + 3.0 * noise(p, 0.07 * size, seed)) * 0.5 + noise(p, 0.05 * size, seed + 3)) * (0.35 + 0.65 * np.exp(-((a - 0.5) / 0.16) ** 2))
def beads(p, n, R, r, at=(0, 0, 0), squash=1.0, sag=0.0, tilt=None):
    """Pearls or buttons in a ring."""
    q = p - V(*at); q = q if tilt is None else q @ tilt; a = np.round(np.arctan2(q[:, 0], q[:, 2] / squash) / (2 * np.pi / n)) * (2 * np.pi / n); c = np.stack([np.sin(a) * R, -F(sag) * np.maximum(np.cos(a), 0) ** 2, np.cos(a) * R * squash], 1); return length(q - c.astype(F)) - F(r)
def row(p, a, b, n, r, flat=1.0):
    """Buttons in a line."""
    a, b = V(*a), V(*b); t = np.round(np.clip(((p - a) @ (b - a)) / float((b - a) @ (b - a)), 0, 1) * (n - 1)) / (n - 1); q = p - a - t[:, None].astype(F) * (b - a); q[:, 2] /= flat; return (length(q) - F(r)) * F(min(flat, 1.0))


# ---- hands -----------------------------------------------------------------------------------------------------------------------
def hand(p, at, turn, k, pose='rest', left=False, glove=False):
    """Four fingers and a thumb, as rubber hands are. It hangs down from the wrist, -y; its palm looks to -z. k: from the wrist to the finger tips."""
    q = (p - V(*at)) @ turn / F(k); q = q * V(-1, 1, 1) if left else q; bend = dict(rest=(18, 30, 26), hold=(48, 62, 44), flat=(3, 6, 5), point=(60, 85, 60), grip=(66, 82, 56))[pose]; d = both(egg(q, (0.0, -0.24, 0.0), (0.185, 0.245, 0.085)), rod(q, (0, 0.06, 0), (0, -0.12, 0), 0.105, 0.12), 0.09); d = both(d, egg(q, (0.10, -0.20, -0.045), (0.085, 0.15, 0.07)), 0.06)
    for i in range(4):
        x = -0.135 + 0.090 * i; L = (0.40, 0.50, 0.53, 0.45)[i]; b = bend if not (pose == 'point' and i == 3) else (2, 4, 4); w = V(x, -0.415 + 0.02 * abs(i - 1.6), 0.0); dirx = (i - 1.6) * 0.05; a = 0.0; pts = [(*w, 0.062)]
        for j, s in enumerate((0.45, 0.31, 0.24)): a += math.radians(b[j]); w = w + V(dirx * (1 - j * 0.3), -math.cos(a), -math.sin(a)) * F(L * s); pts.append((*w, (0.060, 0.054, 0.046)[j]))
        f = rope(q, pts, 5); f = both(f, np.minimum(ball(q, pts[1][:3], 0.066), ball(q, pts[2][:3], 0.059)), 0.03); d = both(d, f, 0.035)
        if not glove: tip, pre = V(*pts[3][:3]), V(*pts[2][:3]); u = (tip - pre) / np.linalg.norm(tip - pre); back = np.cross(V(1, 0, 0), u); d = both(d, egg(q, tuple(tip + back * 0.036 - u * 0.004), (0.036, 0.040, 0.020), np.stack([V(1, 0, 0), u, back], 1).astype(F)), 0.006)
    th = dict(rest=[(0.16, -0.10, -0.02, 0.075), (0.26, -0.22, -0.07, 0.066), (0.29, -0.34, -0.11, 0.052)], hold=[(0.16, -0.10, -0.03, 0.075), (0.22, -0.24, -0.14, 0.066), (0.13, -0.36, -0.20, 0.052)], flat=[(0.16, -0.10, 0, 0.075), (0.30, -0.18, 0, 0.066), (0.38, -0.28, 0, 0.052)]); d = both(d, rope(q, th.get(pose, th['hold']), 6), 0.055)
    if glove: d = d + F(0.004) * noise(q, 0.10, 4); [d := d + F(0.012) * np.exp(-((q[:, 0] - x) / 0.012) ** 2) * ss(0.02, 0.05, q[:, 2]) * ss(-0.36, -0.30, q[:, 1]) * ss(-0.08, -0.14, q[:, 1]) for x in (-0.07, 0.0, 0.07)]
    else: d = d + F(0.010) * np.exp(-((q[:, 1] + 0.44) / 0.02) ** 2) * ss(0.0, 0.05, q[:, 2]) + F(0.008) * (ridges(bent(q, 0.2, 0.06, 2), 0.15, 2, 4) - 0.35)
    return d * F(k)


# ---- everybody --------------------------------------------------------------------------------------------------------------------
def M(p): m = p.copy(); m[:, 0] = np.abs(m[:, 0]); return m
WINE, PLUM, CREAM = (0.33, 0.035, 0.065), (0.085, 0.055, 0.11), (0.78, 0.70, 0.56)


def usher():
    """Mr. Presently from the neck down, 1.95 to the collar. His right arm is made by itself: it points at things."""
    D = Doll((-0.56, -0.02, -0.50), (0.56, 2.12, 0.50), 0.0068); C = [(0.52, 0.350), (0.62, 0.345), (0.85, 0.265), (1.08, 0.196), (1.22, 0.190), (1.45, 0.215), (1.66, 0.225), (1.78, 0.150), (1.86, 0.088)]
    def coat(p): a = angle(p); low = ss(1.10, 0.55, p[:, 1]); return lathe(p, C, 1.12, 0.80, r=0.02) + low * F(0.022) * np.sin(a * 9 + 1.2 * noise(p, 0.3, 2)) + folds(p, 0.012, 0.10, 0.55, 4) * (0.4 + low) + rumple(p, 0.006, 0.10, 3) * ss(1.45, 1.10, p[:, 1]) + F(0.012) * np.exp(-((p[:, 0] - 0.005) / 0.006) ** 2) * (p[:, 2] > 0)
    D.add(coat, 'velvet', WINE, 1.0); D.add(lambda p: inside(coat(p) - 0.009, np.abs(p[:, 1] - 0.548) - 0.014, 0.008), 'satin', GOLD, 0.8, 0.003)
    D.add(lambda p: egg(M(p), (0.115, 0.055, 0.065), (0.078, 0.066, 0.175)), 'hide', INK, 0.28); D.add(lambda p: box(M(p), (0.115, 0.012, 0.055), (0.072, 0.014, 0.165), 0.012), 'hide', (0.06, 0.04, 0.035), 0.6)
    D.add(lambda p: rope(M(p), [(0.112, 0.08, 0.0, 0.066), (0.115, 0.35, 0.012, 0.070), (0.105, 0.66, 0.0, 0.086)], 8) + folds(p, 0.010, 0.05, 0.25, 7) + F(0.007) * np.sin(p[:, 1] * 70 + 4 * noise(p, 0.1, 6)) * ss(0.24, 0.10, p[:, 1]), 'linen', PLUM); D.add(lambda p: rope(M(p), [(0.181, 0.10, 0.004, 0.012), (0.188, 0.35, 0.014, 0.012), (0.190, 0.62, 0.0, 0.012)], 6), 'satin', GOLD, 0.8, 0.003)
    D.add(lambda p: row(M(p), (0.066, 1.14, 0.158), (0.078, 1.66, 0.176), 6, 0.0165, 0.62), 'brass', GOLD, 0.45, 0.002); D.add(lambda p: lathe(p, [(1.055, 0.205), (1.115, 0.201)], 1.12, 0.82, r=0.012), 'satin', GOLD, 0.7, 0.004); D.add(lambda p: box(p, (0, 1.085, 0.170), (0.034, 0.036, 0.012), 0.008), 'brass', GOLD, 0.35, 0.002)
    D.add(lambda p: lathe(p, [(1.80, 0.112), (1.90, 0.096)], 1.0, 1.0, r=0.014), 'velvet', (0.22, 0.02, 0.05)); D.add(lambda p: ring(p, (0, 1.905, 0), 0.094, 0.010), 'brass', GOLD, 0.6, 0.002); D.add(lambda p: lathe(p, [(1.90, 0.080), (1.925, 0.078)], r=0.008), 'linen', BONE, 1.0, 0.002)
    D.add(lambda p: egg(M(p), (0.215, 1.725, 0.0), (0.105, 0.034, 0.088)), 'brass', GOLD, 0.7, 0.006)
    def fringe(p): q = M(p) - V(0.225, 1.722, 0); a = np.arctan2(q[:, 2], q[:, 0]); b = np.clip(np.round(a / 0.205), -8, 8) * F(0.205); e = q - np.stack([np.cos(b) * 0.098, np.zeros(len(p)), np.sin(b) * 0.088], 1).astype(F); e[:, 1] = e[:, 1] - np.clip(e[:, 1], -0.100, 0); return length(e) - F(0.0108) + F(0.0022) * np.sin(q[:, 1] * 330 + a * 3)
    D.add(lambda p: length(np.stack([(np.hypot((M(p)[:, 0] - 0.225) / 0.098, p[:, 2] / 0.088) - 1) * 0.092, p[:, 1] - 1.726], 1)) - F(0.0145) + F(0.003) * np.sin(np.arctan2(p[:, 2], M(p)[:, 0] - 0.225) * 40 + p[:, 1] * 200), 'satin', GOLD, 0.7, 0.003)
    D.add(fringe, 'satin', (0.86, 0.64, 0.26), 0.8, 0.002); D.add(lambda p: rope(p, [(0, 1.84, 0.0, 0.066), (0, 1.97, 0.012, 0.060), (0, 2.09, 0.03, 0.062)], 8) + F(0.0045) * np.sin(p[:, 1] * 120 + noise(p, 0.05, 3)), 'skin', (0.74, 0.62, 0.52))
    D.add(lambda p: sleeve(p, [(-0.215, 1.690, 0.0, 0.082), (-0.300, 1.50, -0.05, 0.075), (-0.325, 1.34, -0.12, 0.070), (-0.235, 1.22, -0.22, 0.064), (-0.09, 1.17, -0.262, 0.060)], 5), 'velvet', WINE); D.add(lambda p: rod(p, (-0.10, 1.172, -0.262), (-0.066, 1.163, -0.268), 0.066), 'satin', GOLD, 0.8, 0.003); D.add(lambda p: hand(p, (-0.045, 1.158, -0.272), np.stack([V(0, 0, 1), V(-1, 0.12, 0), V(-0.12, -1, 0)], 1), 0.30, 'hold', True, True), 'linen', (0.85, 0.83, 0.78)); return D


def usher_arm():
    """From the shoulder down; in its hand is the lamp with which one is shown to one's seat."""
    D = Doll((-0.22, -1.02, -0.30), (0.24, 0.12, 0.34), 0.0046); D.add(lambda p: sleeve(p, [(0, 0, 0, 0.084), (0.012, -0.20, -0.02, 0.078), (0.008, -0.34, -0.015, 0.070), (0, -0.50, 0.03, 0.062), (0, -0.62, 0.075, 0.058)], 8), 'velvet', WINE)
    D.add(lambda p: rod(p, (0, -0.60, 0.068), (0, -0.665, 0.092), 0.070), 'satin', GOLD, 0.8, 0.003); D.add(lambda p: row(p, (-0.02, -0.56, -0.002), (0.02, -0.56, -0.002), 2, 0.010), 'brass', GOLD, 0.4, 0.002); D.add(lambda p: hand(p, (0, -0.660, 0.090), turned(180, 0, 0) @ turned(0, 20, 0), 0.31, 'grip', False, True), 'linen', (0.85, 0.83, 0.78))
    D.add(lambda p: many(0.006, rod(p, (-0.13, -0.778, 0.185), (0.085, -0.778, 0.185), 0.025), rod(p, (0.085, -0.778, 0.185), (0.150, -0.778, 0.185), 0.026, 0.048), ring(p, (0.156, -0.778, 0.185), 0.046, 0.008, 0)), 'brass', (0.62, 0.60, 0.58), 0.5, 0.003); return D


def usher_hat():
    D = Doll((-0.30, -0.10, -0.32), (0.30, 0.26, 0.32), 0.0036); T = turned(0, 0, 9); D.add(lambda p: lathe(p @ T, [(0.0, 0.196), (0.02, 0.200), (0.125, 0.186), (0.145, 0.168)], r=0.016) + folds(p, 0.004, 0.06, 0.2, 3), 'velvet', WINE); D.add(lambda p: many(0.0, ring(p @ T, (0, 0.020, 0), 0.202, 0.009), ring(p @ T, (0, 0.040, 0), 0.200, 0.006), ring(p @ T, (0, 0.128, 0), 0.186, 0.006)), 'brass', GOLD, 0.6, 0.002)
    D.add(lambda p: beads(p @ T, 34, 0.193, 0.0105, (0, 0.085, 0)), 'brass', GOLD, 0.5, 0.002); D.add(lambda p: egg(p @ T, (0, 0.150, 0), (0.024, 0.016, 0.024)), 'brass', GOLD, 0.4, 0.003); return D


def patches(p, n):
    """Patchwork: somebody has used up a great many curtains."""
    a = np.floor((angle(p) + np.pi) / (2 * np.pi) * 13 + 0.35 * noise(p, 0.6, 5)); b = np.floor(p[:, 1] / 0.135 + 0.25 * noise(p, 0.5, 7) + (a % 2) * 0.5); h = (np.sin(a * 12.9898 + b * 78.233) * 43758.5453) % 1; C = np.array([(0.80, 0.52, 0.38), (0.72, 0.36, 0.36), (0.46, 0.58, 0.50), (0.86, 0.74, 0.52), (0.52, 0.42, 0.60), (0.62, 0.68, 0.70), (0.84, 0.60, 0.56), (0.36, 0.44, 0.50)], F); return C[(h * len(C)).astype(int) % len(C)]


def tuffet():
    """Old Tuffet's poncho, made of quilts, down to his slippers; 1.22 to where the neck comes out."""
    D = Doll((-0.70, -0.02, -0.66), (0.70, 1.36, 0.66), 0.0074); C = [(0.075, 0.500), (0.14, 0.505), (0.35, 0.460), (0.62, 0.395), (0.88, 0.320), (1.04, 0.235), (1.14, 0.140)]
    def poncho(p): a = angle(p); low = ss(1.05, 0.15, p[:, 1]); w = noise(p, 0.45, 2); return lathe(p, C, 1.0, 0.92, r=0.03) + low * F(0.052) * np.sin(a * 8 + 1.6 * w) + low * F(0.015) * np.sin(a * 19 + 2.0 * w + 1) + F(0.007) * np.cos((a + np.pi) / (2 * np.pi) * 13 * 2 * np.pi * 2) ** 16 + F(0.007) * np.cos(p[:, 1] / 0.135 * np.pi * 2) ** 16 + rumple(p, 0.007, 0.13, 6)
    D.add(poncho, 'quilt', (0.7, 0.6, 0.5), 1.0, paint=patches)
    def tassel(p): a = np.round((angle(p)) / (2 * np.pi / 64)) * (2 * np.pi / 64); R = 0.497 - 0.048 * np.sin(a * 8 + 1.6 * noise(p, 0.45, 2)); q = p - np.stack([np.sin(a) * R, np.full(len(p), 0.085), np.cos(a) * R * 0.92], 1).astype(F); q[:, 1] = q[:, 1] - np.clip(q[:, 1], -0.055, 0.0); return length(q) - F(0.0125)
    D.add(tassel, 'curly', (0.84, 0.72, 0.54), 1.0, 0.004); D.add(lambda p: egg(M(p), (0.165, 0.060, 0.40), (0.115, 0.085, 0.185)) + F(0.016) * noise(p, 0.035, 3), 'curly', (0.58, 0.40, 0.52), 1.0); D.add(lambda p: egg(M(p), (0.165, 0.135, 0.500), (0.038, 0.034, 0.034)) + F(0.010) * noise(p, 0.02, 3), 'curly', (0.88, 0.80, 0.62), 1.0, 0.004)
    D.add(lambda p: lathe(p, [(1.09, 0.200), (1.145, 0.215), (1.20, 0.165)], r=0.03) + F(0.014) * np.sin(angle(p) * 22), 'knit', (0.80, 0.46, 0.28), 1.0, 0.02); D.add(lambda p: rope(p, [(0, 1.12, 0, 0.125), (0, 1.22, 0.01, 0.118), (0, 1.34, 0.03, 0.125)], 8) + F(0.007) * np.sin(p[:, 1] * 85), 'skin', (0.74, 0.50, 0.36)); return D


def tuffet_arm():
    """His arm and his crook. The crook has been a curtain rail."""
    D = Doll((-0.42, -1.42, -0.16), (0.24, 1.02, 0.42), 0.0052); D.add(lambda p: sleeve(p, [(0, 0.0, -0.02, 0.095), (0.02, -0.12, 0.05, 0.088), (0.02, -0.22, 0.14, 0.076), (0.0, -0.25, 0.22, 0.070)], 3), 'knit', (0.80, 0.46, 0.28)); D.add(lambda p: rod(p, (0, -0.25, 0.215), (-0.002, -0.252, 0.245), 0.078), 'knit', (0.62, 0.30, 0.20), 1.0, 0.004)
    D.add(lambda p: hand(p, (0.012, -0.25, 0.235), np.stack([V(0, 1, 0), V(0, 0, -1), V(-1, 0, 0)], 1), 0.32, 'grip', True), 'skin', (0.74, 0.50, 0.36)); bend = [(-0.045, -1.38, 0.335, 0.020), (-0.045, -0.5, 0.335, 0.019), (-0.045, 0.55, 0.335, 0.018), (-0.045, 0.80, 0.335, 0.018), (-0.10, 0.94, 0.335, 0.018), (-0.22, 0.97, 0.335, 0.018), (-0.31, 0.88, 0.335, 0.018), (-0.30, 0.76, 0.335, 0.017), (-0.245, 0.725, 0.335, 0.016)]; D.add(lambda p: rope(p, bend, 10) + F(0.003) * np.sin(angle(p - V(-0.045, 0, 0.335)) * 10), 'brass', (0.72, 0.50, 0.22), 0.8, 0.003)
    D.add(lambda p: many(0.004, ball(p, (-0.240, 0.722, 0.335), 0.030), ring(p, (-0.045, 0.42, 0.335), 0.024, 0.009), ring(p, (-0.045, -0.92, 0.335), 0.026, 0.009)), 'brass', GOLD, 0.45, 0.003); D.add(lambda p: many(0.004, *[rope(p, [(-0.045 + 0.028 * math.cos(a), 0.40, 0.335 + 0.028 * math.sin(a), 0.010), (-0.045 + 0.055 * math.cos(a), 0.30, 0.335 + 0.055 * math.sin(a), 0.011), (-0.045 + 0.045 * math.cos(a), 0.19, 0.335 + 0.045 * math.sin(a), 0.006)], 4) for a in (0.3, 1.5, 2.8, 4.1, 5.3)]), 'satin', (0.76, 0.24, 0.24), 0.9, 0.004); return D


def shade_hat():
    """A lampshade. In the sun it still tries."""
    D = Doll((-0.50, -0.16, -0.50), (0.50, 0.34, 0.50), 0.0047); C = [(0.0, 0.410), (0.30, 0.215)]; T = turned(0, 4, -6)
    D.add(lambda p: lathe(p @ T, C, r=0.006, thick=0.0105, wave=lambda q: F(0.010) * np.abs(np.sin(angle(q) * 30))), 'satin', (0.86, 0.58, 0.44), 1.0); D.add(lambda p: many(0.0, ring(p @ T, (0, 0, 0), 0.412, 0.013), ring(p @ T, (0, 0.30, 0), 0.216, 0.012)), 'velvet', (0.56, 0.16, 0.20), 1.0, 0.004)
    def fringe(p): q = p @ T; a = np.round(angle(q) / (2 * np.pi / 76)) * (2 * np.pi / 76); e = q - np.stack([np.sin(a) * 0.412, np.full(len(p), -0.01), np.cos(a) * 0.412], 1).astype(F); e[:, 1] = e[:, 1] - np.clip(e[:, 1], -0.070, 0); return np.minimum(length(e) - F(0.0062), length(q - np.stack([np.sin(a) * 0.412, np.full(len(p), -0.090), np.cos(a) * 0.412], 1).astype(F)) - F(0.0125))
    D.add(fringe, 'satin', (0.88, 0.70, 0.36), 0.9, 0.002); return D


def blots(p, n):
    """A smock on which one can read what the weather has been."""
    c = np.tile(V(0.70, 0.64, 0.54), (len(p), 1)); q = bent(p, 0.10, 0.035, 2); C = [(0.90, 0.52, 0.38), (0.46, 0.66, 0.68), (0.66, 0.50, 0.70), (0.90, 0.78, 0.50), (0.30, 0.38, 0.56), (0.88, 0.60, 0.62)]
    for i, k in enumerate(C): c = c + (V(*k) - c) * (ss(0.50, 0.56, noise(q, 0.11 + 0.03 * i, 11 + i * 3)) * ss(1.35, 0.75, p[:, 1] - 0.2 * p[:, 2]) * (p[:, 2] > -0.12))[:, None]
    return c


def paint():
    """Madame Undercoat's smock and boots; 1.62 to the collar. Both arms are made by themselves."""
    D = Doll((-0.52, -0.02, -0.46), (0.52, 1.80, 0.50), 0.0068); C = [(0.42, 0.335), (0.52, 0.330), (0.80, 0.270), (1.02, 0.225), (1.22, 0.235), (1.40, 0.225), (1.52, 0.150), (1.60, 0.092)]
    def smock(p): a = angle(p); low = ss(1.05, 0.45, p[:, 1]); return lathe(p, C, 1.10, 0.86, r=0.02) + low * F(0.030) * np.sin(a * 7 + 1.5 * noise(p, 0.35, 8)) + folds(p, 0.016, 0.10, 0.5, 14) * (0.5 + 0.8 * low) + rumple(p, 0.008, 0.11, 9)
    D.add(smock, 'linen', (0.7, 0.64, 0.54), 1.0, paint=blots); D.add(lambda p: lathe(p, [(0.985, 0.238), (1.030, 0.236)], 1.10, 0.86, r=0.012) + folds(p, 0.008, 0.05, 0.05, 2), 'sack', (0.62, 0.48, 0.34), 1.0, 0.006)
    D.add(lambda p: both(box(p, (0.115, 0.80, 0.262), (0.085, 0.080, 0.030), 0.024, turned(20, -12, 0)), box(p, (-0.115, 0.80, 0.262), (0.085, 0.080, 0.030), 0.024, turned(-20, -12, 0)), 0.0) + rumple(p, 0.006, 0.06, 4), 'linen', (0.7, 0.64, 0.54), 1.0, 0.012, paint=blots)
    for i, (x, y, r, c) in enumerate(((0.075, 1.02, -8, (0.90, 0.52, 0.38)), (0.115, 1.05, 3, (0.46, 0.66, 0.68)), (0.155, 1.00, 12, (0.90, 0.78, 0.50)))): D.add(lambda p, x=x, y=y, r=r: rod(p, (x, 0.80, 0.275), (x + math.sin(math.radians(r)) * 0.2, y - 0.06, 0.30), 0.0085), 'ply', (0.76, 0.52, 0.30), 0.8, 0.002); D.add(lambda p, x=x, y=y, r=r: egg(p, (x + math.sin(math.radians(r)) * 0.24, y, 0.303), (0.021, 0.045, 0.012)) + F(0.002) * np.sin(p[:, 0] * 900), 'curly', c, 1.0, 0.004)
    D.add(lambda p: both(rope(M(p), [(0.125, 0.06, -0.01, 0.075), (0.125, 0.22, -0.02, 0.078), (0.122, 0.46, -0.01, 0.092)], 8), egg(M(p), (0.128, 0.060, 0.085), (0.085, 0.072, 0.165)), 0.05) + F(0.006) * np.sin(p[:, 1] * 60 + 3 * noise(p, 0.2, 3)) * ss(0.12, 0.2, p[:, 1]), 'skin', (0.80, 0.60, 0.16), 0.55); D.add(lambda p: many(0.0, ring(M(p), (0.122, 0.40, -0.012), 0.090, 0.010)), 'skin', (0.62, 0.20, 0.16), 0.5, 0.003)
    D.add(lambda p: lathe(p, [(1.555, 0.128), (1.60, 0.150), (1.625, 0.150)], r=0.012) + F(0.020) * np.sin(angle(p) * 13), 'linen', BONE, 1.0, 0.01); D.add(lambda p: rope(p, [(0, 1.54, 0, 0.074), (0, 1.66, 0.012, 0.068), (0, 1.78, 0.03, 0.070)], 8) + F(0.0045) * np.sin(p[:, 1] * 105), 'skin', (0.80, 0.56, 0.44)); return D


def paint_arm():
    D = Doll((-0.20, -1.20, -0.20), (0.24, 0.12, 0.42), 0.0046); D.add(lambda p: sleeve(p, [(0, 0, 0, 0.090), (0.01, -0.15, -0.015, 0.088), (0.008, -0.27, -0.01, 0.080)], 8, 0.014), 'linen', (0.7, 0.64, 0.54), paint=blots); D.add(lambda p: ring(p, (0.008, -0.275, -0.01), 0.066, 0.026) + rumple(p, 0.008, 0.05, 2), 'linen', (0.7, 0.64, 0.54), 1.0, 0.01)
    D.add(lambda p: rope(p, [(0.008, -0.22, -0.01, 0.052), (0.004, -0.34, 0.0, 0.055), (0, -0.47, 0.035, 0.050), (0, -0.58, 0.075, 0.040)], 8) + F(0.004) * noise(p, 0.05, 2), 'skin', (0.80, 0.56, 0.44)); D.add(lambda p: hand(p, (0, -0.56, 0.068), turned(180, 0, 0) @ turned(0, 20, 0), 0.29, 'grip'), 'skin', (0.80, 0.56, 0.44))
    D.add(lambda p: rod(p, (-0.15, -0.605, 0.160), (0.02, -0.80, 0.165), 0.016), 'ply', (0.76, 0.52, 0.30), 0.8, 0.002); D.add(lambda p: box(p, (0.045, -0.826, 0.165), (0.062, 0.040, 0.018), 0.008, turned(0, 0, 46)), 'brass', (0.7, 0.7, 0.7), 0.5, 0.003); D.add(lambda p: box(p, (0.098, -0.880, 0.165), (0.066, 0.052, 0.017), 0.012, turned(0, 0, 46)) + F(0.004) * np.sin((p[:, 0] - p[:, 1]) * 520), 'curly', (0.90, 0.52, 0.38), 0.7, 0.003); return D


def scarf():
    """Knotted on top, as one does before painting a ceiling."""
    D = Doll((-0.40, -0.30, -0.40), (0.40, 0.52, 0.42), 0.0050)
    def cloth(p): q = p - V(0, 0.0, -0.012); d = egg(q, (0, 0, 0), (0.300, 0.330, 0.268)); hem = q[:, 1] - 0.075 - 0.50 * q[:, 2]; return inside(d + folds(p, 0.012, 0.05, 0.22, 4, 0) + rumple(p, 0.006, 0.07, 6) - F(0.010) * np.exp(-((hem - 0.014) / 0.012) ** 2), -hem, 0.010)
    D.add(cloth, 'gingham', (0.62, 0.30, 0.34)); D.add(lambda p: many(0.02, egg(p, (0, 0.345, 0.125), (0.062, 0.048, 0.050)), egg(p, (0.125, 0.400, 0.115), (0.105, 0.034, 0.052), turned(0, 0, 24)), egg(p, (-0.120, 0.415, 0.115), (0.105, 0.034, 0.050), turned(0, 0, -30))) + folds(p, 0.010, 0.03, 0.12, 3, 0), 'gingham', (0.62, 0.30, 0.34), 1.0, 0.02); return D


# ---- the Aunts. One of these is a head wide to each side; the middle of the head is at 0 --------------------------------------------
def aunt(cardigan, dress, seed, wide=1.0, stitch='knit'):
    D = Doll((-2.7, -5.0, -1.6), (2.7, -0.55, 2.3), 0.021, 0.45); e = lambda p, *a: egg(p, *a)
    def bust(p): m = M(p); d = both(e(p, (0, -2.15, -0.15), (1.62 * wide, 0.86, 0.86)), e(m, (0.60 * wide, -2.85, 0.52), (0.82 * wide, 0.74, 0.70)), 0.45); d = both(d, lathe(p, [(-5.2, 1.75 * wide), (-4.2, 1.62 * wide), (-3.3, 1.32 * wide), (-2.6, 1.20 * wide)], 1.0, 0.72, r=0.1), 0.6); return d
    def cloth(p): return bust(p) + folds(p, 0.050, 0.30, 1.3, seed) + rumple(p, 0.030, 0.42, seed + 4)
    edge = lambda p: np.abs(p[:, 0]) - 0.20 - 0.18 * ss(-2.6, -1.4, p[:, 1])
    D.add(lambda p: cut(cloth(p) - 0.045, np.maximum(edge(p), -p[:, 2]), 0.05), stitch, cardigan, 1.0, 0.02); D.add(lambda p: cloth(p) + 0.010, 'floral', dress, 1.0, 0.02); D.add(lambda p: np.maximum(np.abs(cloth(p) - 0.055) - 0.028, np.abs(edge(p) - 0.030) - 0.065) * F(0.8) + 1.0 * (p[:, 2] < 0) + F(0.010) * np.sin(p[:, 1] * 60), stitch, np.array(cardigan) * 0.72, 1.0, 0.012)
    def button(p): i = np.clip(np.round((p[:, 1] + 4.3) / 0.42), 0, 5); y = -4.3 + i * 0.42; q = p.copy(); q[:, 1] -= y.astype(F); q[:, 0] -= 0.225; return np.maximum(np.abs(cloth(p) - 0.105) - 0.03, np.hypot(q[:, 0], q[:, 1]) - 0.075) + 1.0 * (p[:, 2] < 0)
    D.add(button, 'candy', (0.85, 0.80, 0.72), 0.4, 0.004); D.add(lambda p: rope(p, [(0, -2.0, -0.12, 0.44), (0, -1.5, -0.06, 0.385), (0, -1.0, 0.04, 0.40), (0, -0.70, 0.08, 0.42)], 8) + F(0.022) * np.sin(p[:, 1] * 17 + 1.5 * noise(p, 0.5, 2)), 'skin', (0.80, 0.66, 0.60), 1.0, 0.06)
    D.add(lambda p: lathe(p, [(-1.74, 0.80), (-1.58, 0.60), (-1.44, 0.47)], 1.08, 1.0, (0, 0, -0.06), 0.03, 0.030, lambda q: F(0.050) * np.sin(angle(q) * 21) * ss(-1.45, -1.70, q[:, 1])), 'linen', BONE, 1.0, 0.02)
    D.add(lambda p: beads(p, 30, 0.70, 0.074, (0, -1.72, -0.02), 1.0, 0.36), 'skin', (0.88, 0.80, 0.74), 0.25, 0.004); D.add(lambda p: many(0.01, egg(p, (0, -2.12, 0.87), (0.11, 0.14, 0.05)), beads(p @ turned(0, 0, 0), 10, 0.0, 0.0)) if False else egg(p, (0, -2.19, 0.84), (0.10, 0.13, 0.06)), 'brass', GOLD, 0.4, 0.004)
    A = [(-1.42 * wide, -1.98, -0.12, 0.46), (-1.92 * wide, -2.75, -0.02, 0.44), (-1.86 * wide, -3.50, 0.25, 0.40), (-1.35, -3.88, 1.00, 0.33), (-0.98, -3.93, 1.40, 0.27)]; D.add(lambda p: sleeve(p, A, seed + 6, 0.060, 6.0), stitch, cardigan, 1.0, 0.12); D.add(lambda p: rod(p, (-1.06, -3.92, 1.31), (-0.90, -3.94, 1.49), 0.285) + F(0.018) * np.sin((p[:, 0] - p[:, 2]) * 45), stitch, np.array(cardigan) * 0.72, 1.0, 0.02)
    D.add(lambda p: hand(p, (-0.92, -3.94, 1.47), np.stack([V(0.7071, 0, -0.7071), V(-0.7071, 0, -0.7071), V(0, 1, 0)], 1), 1.05, 'flat', True), 'skin', (0.80, 0.66, 0.60)); D.add(lambda p: sleeve(p, [(1.42 * wide, -1.98, -0.12, 0.46), (1.92 * wide, -2.75, -0.02, 0.44), (1.90 * wide, -3.42, 0.20, 0.42)], seed + 8, 0.060, 6.0), stitch, cardigan, 1.0, 0.12); return D


def aunt_arm(cardigan=(0.7, 0.7, 0.7), skin=(0.80, 0.66, 0.60)):
    """From the elbow (0) forwards, with the fingers round a cup's ear. Dyed in the game to go with each cardigan."""
    D = Doll((-0.75, -0.75, -0.55), (0.65, 0.85, 2.45), 0.0175, 0.30); D.add(lambda p: sleeve(p, [(0, 0.05, -0.05, 0.42), (0, 0, 0.35, 0.40), (0, 0, 0.80, 0.33), (0, 0.02, 1.18, 0.27)], 5, 0.060, 6.0), 'knit', cardigan); D.add(lambda p: rod(p, (0, 0.02, 1.12), (0, 0.02, 1.34), 0.285) + F(0.018) * np.sin(p[:, 2] * 50), 'knit', np.array(cardigan) * 0.72, 1.0, 0.02); D.add(lambda p: hand(p, (0, 0.02, 1.32), np.stack([V(0, 1, 0), V(0, 0, -1), V(-1, 0, 0)], 1), 1.0, 'hold', True), 'skin', skin); return D


def comb(p, d, k, seed): return d + F(k) * (noise(p * V(22, 3.0, 5.0), 1.0, seed) * 0.6 + np.sin(angle(p) * 34 + 5 * noise(p, 0.5, seed)) * 0.5)
def hair_hem():
    """A bun, put up in the year in which nothing happened."""
    D = Doll((-1.1, -0.8, -1.2), (1.1, 2.1, 1.1), 0.0135, 0.20); S = (0.90, 1.14, 0.88); hem = lambda p: p[:, 1] - 0.30 - 0.95 * (p[:, 2] - 0.28)
    D.add(lambda p: inside(comb(p, egg(p, (0, 0.02, -0.04), S), 0.022, 3), -hem(p), 0.10), 'satin', (0.56, 0.52, 0.56), 0.8); D.add(lambda p: (lambda q: both(egg(q, (0, 0, 0), (0.48, 0.40, 0.46)) + F(0.030) * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 5 + q[:, 1] * 11 + 1.2 * noise(q, 0.4, 3)) + F(0.010) * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 40 + q[:, 1] * 50), ring(q, (0, -0.28, 0), 0.40, 0.13), 0.08))(p - V(0, 1.40, -0.12)), 'satin', (0.60, 0.56, 0.60), 0.8, 0.06)
    D.add(lambda p: np.minimum(rod(p, (-0.78, 1.72, 0.16), (0.74, 1.16, -0.30), 0.030, 0.018), ball(p, (-0.80, 1.73, 0.17), 0.075)), 'ply', (0.60, 0.24, 0.16), 0.4, 0.004); D.add(lambda p: np.minimum(rod(p, (0.76, 1.76, 0.10), (-0.70, 1.14, -0.32), 0.030, 0.018), ball(p, (0.78, 1.77, 0.11), 0.075)), 'ply', (0.60, 0.24, 0.16), 0.4, 0.004); return D
def hair_haw():
    """Curlers. She has been about to go out since before there was an outside."""
    D = Doll((-1.6, -0.8, -1.4), (1.6, 1.9, 1.3), 0.0150, 0.20); S = (1.22, 1.02, 0.96); hem = lambda p: p[:, 1] - 0.36 - 0.95 * (p[:, 2] - 0.30); D.add(lambda p: inside(comb(p, egg(p, (0, 0.0, -0.04), S), 0.022, 5), -hem(p), 0.10), 'satin', (0.74, 0.42, 0.24), 0.8); R = []
    for j, (el, n, off) in enumerate(((80, 1, 0), (52, 5, 0), (24, 6, 0))):
        for i in range(n):
            a = off + (i - (n - 1) / 2) * (45 if j == 1 else 38) + (180 if j == 2 else 0)
            if j == 1 or n == 3 or True: e_ = math.radians(el); b = math.radians(a); u = np.array([math.sin(b) * math.cos(e_), math.sin(e_), math.cos(b) * math.cos(e_)]); at = u * np.array(S) * 1.09 + [0, 0, -0.04]; ax = np.array([math.cos(b), 0, -math.sin(b)]); R.append((at, ax))
    def rolls(p, r, L, wave): return many(0.02, *[(lambda q, s: length(np.stack([np.maximum(np.abs(s) - L, 0), length(q - s[:, None] * ax.astype(F))], 1)) - F(r) + (F(0.014) * np.sin(s * 70) if wave else 0))(p - V(*at), (p - V(*at)) @ ax.astype(F)) for at, ax in R])
    D.add(lambda p: rolls(p, 0.190, 0.165, True), 'satin', (0.76, 0.44, 0.25), 0.8, 0.02); D.add(lambda p: rolls(p, 0.130, 0.290, False), 'candy', (0.88, 0.56, 0.66), 0.5, 0.004); return D
def hair_um():
    """A tea cosy. She put it on for a moment."""
    D = Doll((-1.35, -0.6, -1.25), (1.35, 2.05, 1.25), 0.0145, 0.20); T = turned(0, 6, -5); S = (1.10, 1.24, 1.00)
    def dome(p): q = p @ T; a = angle(q); d = egg(q, (0, 0.05, -0.02), S); return inside(d + F(0.040) * np.abs(np.sin(a * 11)) ** 0.7 - 0.02 + F(0.012) * np.sin(q[:, 1] * 62), -(q[:, 1] - 0.36 - 0.30 * (q[:, 2])), 0.06)
    D.add(dome, 'knit', (0.72, 0.56, 0.30)); D.add(lambda p: length(np.stack([(np.hypot((p @ T)[:, 0] / 1.05, (p @ T)[:, 2] / 0.96) - 1.0), (p @ T)[:, 1] - 0.36 - 0.30 * (p @ T)[:, 2]], 1)) - F(0.095) + F(0.018) * np.sin(angle(p @ T) * 64), 'knit', (0.42, 0.52, 0.50), 1.0, 0.02); D.add(lambda p: ball(p @ T, (0, 1.52, -0.02), 0.27) + F(0.055) * noise(p, 0.075, 4) + F(0.03) * noise(p, 0.03, 5), 'curly', (0.86, 0.50, 0.44), 1.0, 0.02)
    for x in (-1, 1): D.add(lambda p, x=x: (lambda q: np.minimum(*(np.abs(rod(q, (0, 0, 0), (0, 0.0001, 0), 0.10)) - 0.02, ball(q, (0, 0, 0), 0.05))))(p @ T - V(x * 0.96, 0.72, 0.30)), 'knit', (0.42, 0.52, 0.50), 1.0, 0.02)
    return D


# ---- what the moon has on ----------------------------------------------------------------------------------------------------------
def moon_cap():
    D = Doll((-2.6, -0.4, -1.5), (1.7, 2.7, 1.5), 0.0180, 0.30); T = turned(0, -24, 0); L = [(0, 0.10, -0.05, 1.06), (0.02, 0.62, -0.12, 0.98), (-0.08, 1.15, -0.26, 0.72), (-0.42, 1.62, -0.34, 0.48), (-1.00, 1.78, -0.26, 0.34), (-1.55, 1.52, -0.08, 0.24), (-1.88, 1.02, 0.08, 0.17)]
    D.add(lambda p: (lambda d: d[0] + F(0.045) * np.sin(d[1] * 58 + 2.0 * noise(p, 0.5, 3)) * ss(0.25, 0.6, d[1]) + folds(p, 0.035, 0.22, 0.9, 5) + 0)(rope(p, L, 12, True)) if True else 0, 'velvet', (0.075, 0.13, 0.26), 1.0); D.parts[0] = (lambda p, f=D.parts[0][0]: inside(f(p), -((p @ T)[:, 1] - 0.44), 0.05),) + D.parts[0][1:]
    D.add(lambda p: length(np.stack([np.hypot((p @ T)[:, 0] / 1.05, ((p @ T)[:, 2] + 0.02) / 0.93) - 1.0, ((p @ T)[:, 1] - 0.45) * 0.9], 1)) - F(0.165) + F(0.040) * noise(p, 0.085, 4) + F(0.022) * noise(p, 0.035, 6), 'curly', (0.86, 0.82, 0.74), 1.0, 0.03); D.add(lambda p: ball(p, (-1.96, 0.78, 0.12), 0.31) + F(0.050) * noise(p, 0.085, 7) + F(0.026) * noise(p, 0.035, 8), 'curly', (0.86, 0.82, 0.74), 1.0, 0.03); return D


STARS = [(x, z, r, a) for x, z, r, a in ((-0.95, 0.55, 0.15, 10), (-0.35, 0.95, 0.19, 40), (0.45, 0.62, 0.13, 5), (1.02, 1.05, 0.17, 25), (-1.15, 1.45, 0.12, 60), (0.10, 1.62, 0.21, 15), (0.80, 1.90, 0.13, 50), (-0.62, 2.05, 0.16, 33), (-1.22, 2.55, 0.18, 8), (0.30, 2.50, 0.14, 21), (1.15, 2.75, 0.19, 44), (-0.25, 3.05, 0.17, 2), (0.70, 3.35, 0.12, 30), (-0.95, 3.40, 0.13, 55), (1.45, 1.65, 0.11, 12), (-1.50, 2.0, 0.11, 70), (0.0, 0.42, 0.10, 0), (1.42, 0.50, 0.12, 18), (-1.48, 0.86, 0.11, 28))]
def star(x, y, r):
    """Five points, as they are cut out of felt."""
    a = np.arctan2(x, y); b = np.abs(((a / (2 * np.pi / 5)) % 1) - 0.5) * 2; e = np.hypot(x, y); R = r * (0.46 + 0.54 * b ** 1.35); return (e - R) * F(0.62)
def moon_night():
    """The moon's blanket is the night. The stars are sewn on by hand. It lies from the chin (z 0.2) to the toes; the bed is at y 0.
    One can stand on it, so the stars are only a little cushion each in here: their edges and stitches are drawn by the shader (un_cast, `star`), from the same list."""
    D = Doll((-2.05, -0.62, -0.05), (2.05, 1.35, 4.15), 0.0190, 0.35)
    def stars(x, z):
        d = np.full(len(x), 9.0, F)
        for sx, sz, r, a in STARS: a = math.radians(a); X, Z = x - F(sx), z - F(sz); d = np.minimum(d, star(X * F(math.cos(a)) + Z * F(math.sin(a)), Z * F(math.cos(a)) - X * F(math.sin(a)), F(r * 1.25)))
        return d.astype(F)
    def top(p): x, z = p[:, 0], p[:, 2]; body = 0.98 * np.exp(-(np.abs(x) / 0.98) ** 2.6) * (0.55 + 0.45 * ss(3.5, 1.2, z)) * ss(3.95, 3.0, z); toes = 0.40 * np.exp(-((np.abs(x) - 0.30) / 0.24) ** 2 - ((z - 3.10) / 0.26) ** 2); knee = 0.34 * np.exp(-((x - 0.36) / 0.40) ** 2 - ((z - 2.05) / 0.52) ** 2); return (0.10 + body + toes + knee - 0.75 * ss(1.55, 1.95, np.abs(x)) - 0.4 * ss(3.75, 4.05, z)).astype(F)
    def sheet(p): q = p * V(1, 0, 1); c = F(0.042) * (noise(q * V(3.2, 1, 1.0), 1.0, 3) + 0.8 * (1 - np.abs(noise(bent(q, 0.6, 0.2, 5) * V(1.7, 1, 0.9), 1.0, 8))) ** 3 - 0.3) + F(0.020) * noise(q, 0.20, 9); g = top(p); s = stars(p[:, 0], p[:, 2]); u = F(0.024) * (np.cos(p[:, 0] * np.pi * 2 / 0.36) ** 12 + np.cos(p[:, 2] * np.pi * 2 / 0.36) ** 12) * ss(-0.03, 0.03, s) - F(0.022) * ss(0.004, -0.050, s); return (p[:, 1] - g - c + u) * F(0.62)
    def cover(p): return inside(np.abs(sheet(p)) - 0.040, both(np.abs(p[:, 0]) - 1.92, np.abs(p[:, 2] - 2.10) - 1.92) * F(1.0) if False else np.maximum(np.abs(p[:, 0]) - 1.92, np.abs(p[:, 2] - 2.12) - 1.90), 0.05)
    D.add(cover, 'quilt', (0.055, 0.075, 0.21), 0.9)
    D.add(lambda p: (lambda d: length(np.stack([d, np.minimum(p[:, 2] - 0.42, 0) - np.minimum(p[:, 2] - 0.20, 0)], 1)) - 0.0)(sheet(p) - 0.075) * 0 + inside(np.abs(sheet(p) - 0.085) - 0.050 + folds(p, 0.03, 0.10, 0.5, 6, 2), np.maximum(np.abs(p[:, 0]) - 1.90, np.abs(p[:, 2] - 0.46) - 0.28), 0.07), 'linen', (0.82, 0.78, 0.74), 1.0, 0.02); return D


def moon_hand(left=False):
    """Holds on to the edge of the night. Origin at the wrist, fingers over the hem towards +z."""
    D = Doll((-0.55, -0.55, -0.55), (0.55, 0.45, 0.95), 0.0085, 0.16); D.add(lambda p: hand(p, (0, 0, 0), np.stack([V(-1, 0, 0), V(0, 0, -1), V(0, 1, 0)], 1) if not left else np.stack([V(-1, 0, 0), V(0, 0, -1), V(0, 1, 0)], 1), 0.80, 'hold', left), 'skin', (0.86, 0.76, 0.56)); D.add(lambda p: sleeve(p, [(0, -0.10, -0.50, 0.26), (0, -0.02, -0.25, 0.22), (0, 0.0, -0.06, 0.155)], 3, 0.036, 4.0), 'velvet', (0.30, 0.10, 0.17), 1.0, 0.02); D.add(lambda p: length(np.stack([np.hypot(p[:, 0], p[:, 1]) - 0.150, p[:, 2] + 0.05], 1)) - F(0.055) + F(0.022) * noise(p, 0.05, 3), 'curly', (0.86, 0.82, 0.74), 1.0, 0.01); return D


LIST = dict(usher=usher, usher_arm=usher_arm, usher_hat=usher_hat, tuffet=tuffet, tuffet_arm=tuffet_arm, shade_hat=shade_hat, paint=paint, paint_arm=paint_arm, scarf=scarf, aunt_hem=lambda: aunt((0.42, 0.54, 0.62), (0.80, 0.70, 0.72), 3, 0.92), aunt_haw=lambda: aunt((0.78, 0.40, 0.38), (0.90, 0.78, 0.60), 8, 1.10), aunt_um=lambda: aunt((0.60, 0.50, 0.68), (0.72, 0.80, 0.72), 13, 1.02),
            aunt_arm=aunt_arm, hair_hem=hair_hem, hair_haw=hair_haw, hair_um=hair_um, moon_cap=moon_cap, moon_night=moon_night, moon_hand_r=moon_hand, moon_hand_l=lambda: moon_hand(True))


if __name__ == '__main__':
    from out import raw
    from look import look
    a = sys.argv[sys.argv.index('--') + 1:]; see = '--look' in a; h = float(a[a.index('--h') + 1]) if '--h' in a else 1.0; names = [q for q in a if not q.startswith('--') and not q.replace('.', '').isdigit()] or list(LIST)
    for n in names:
        D = LIST[n](); q = D.cast(n, D.h * h)
        if see: look(f"{os.environ['S']}/{n}.png", [(q['vertex'], q['index'], q['normal'], q['color'][:, :3])], [(0, 4, 1.62, 0), (-40, 8, 1.62, 0), (150, 10, 1.62, 0)], (400, 520), 20, 0.6, 0.0)
        else: raw(n, [q])
