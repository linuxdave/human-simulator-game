"""OTTO-BOT, built after the character-selection illustration of Binding of Otto (family-approved in-game artwork; no photographs): enamel, brushed metal, screws, lamps, and a cap that is part of him.
Every plate is a thing of its own with a gap round it. A part is a form (how far away its skin is), a paint, and the bone that carries it; tools/friends/bake… does the rest. Metres, y up, he looks towards +z."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'unplace')); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forms import *
from turtle import C, lay, unit, mir

TALL = 1.25
ARM, FORE = unit((0.76, -0.65, 0.05)), unit((0.54, -0.47, 0.70))
J = dict(hips=(0, 0.355, 0.0), spine=(0, 0.412, -0.004), chest=(0, 0.490, -0.004), neck=(0, 0.618, 0.0), head=(0, 0.662, 0.0), shoulderL=(0.050, 0.580, 0.0), armL=(0.184, 0.566, 0.002), thighL=(0.082, 0.330, 0.0), shinL=(0.097, 0.206, 0.012), footL=(0.106, 0.104, -0.012), toesL=(0.116, 0.036, 0.095))
J = {k: V(*v) for k, v in J.items()}; J['foreL'] = J['armL'] + ARM * 0.112; J['handL'] = J['foreL'] + FORE * 0.118
BACK = unit(V(0.57, 0.81, 0.12) - FORE * float(V(0.57, 0.81, 0.12) @ FORE)); SIDE = np.cross(FORE, BACK); HINGE = unit(np.cross(ARM, FORE))


# ---- the workshop --------------------------------------------------------------------------------------------------------------
def block(p, at, r, n=3.0):
    """Something between an egg and a box."""
    q = np.abs(p - V(*at)) / V(*r) + F(1e-6); k = (q ** n).sum(1) ** (1 / n); g = (q ** (n - 1) / V(*r)) * (np.maximum(k, 0.3) ** (1 - n))[:, None]; return (k - 1) / np.maximum(length(g), 1e-3)
def frame(d):
    """Three axes, of which the last goes along d."""
    d = unit(d); u = unit(np.cross(V(0, 1, 0) if abs(d[1]) < 0.9 else V(1, 0, 0), d)); return np.stack([u, np.cross(d, u), d], 1)
def poly(q, pts):
    """How far to the edge of a drawn shape; less than nothing inside."""
    P = np.asarray(pts, F); d = np.full(len(q), 1e9, F); s = np.ones(len(q), F)
    for i in range(len(P)):
        a, b = P[i], P[i - 1]; e = b - a; w = q - a; t = np.clip((w @ e) / float(e @ e), 0, 1); d = np.minimum(d, ((w - t[:, None] * e) ** 2).sum(1)); c = np.stack([q[:, 1] >= a[1], q[:, 1] < b[1], e[0] * w[:, 1] > e[1] * w[:, 0]]); f = c.all(0) | (~c).all(0); s = np.where(f, -s, s)
    return s * np.sqrt(d)
def lathe(p, at, d, profile, r=0.002):
    """Turned on a lathe: the profile is (radius, how far along d), drawn round once; r rounds its corners."""
    q = (p - V(*at)) @ frame(d); u = np.stack([np.hypot(q[:, 0], q[:, 1]), q[:, 2]], 1); P = np.asarray(profile, F); return poly(u, shrink(P, r)) - F(r)
def shrink(P, r):
    """The same drawing with every edge moved inwards by r, so that rounding it off gives it its size back."""
    n = len(P); a = 0.5 * sum(P[i - 1][0] * P[i][1] - P[i][0] * P[i - 1][1] for i in range(n)); out = []; s = 1 if a > 0 else -1
    for i in range(n):
        e, f = unit(P[i] - P[i - 1]), unit(P[(i + 1) % n] - P[i]); m, k = V(-e[1], e[0]) * s, V(-f[1], f[0]) * s; h = m + k; out.append(P[i] + h * r / max(float(h @ m), 0.3))
    Q = np.array(out, F); on = P[:, 0] <= 1e-6; Q[on, 0] = 0; return Q
def disc(p, at, d, r, a, b, bevel=0.002): return lathe(p, at, d, [(0, a), (r, a), (r, b), (0, b)], bevel)
def tube(p, at, d, r0, r1, a, b, bevel=0.002): return lathe(p, at, d, [(r0, a), (r1, a), (r1, b), (r0, b)], bevel)
def plate(d, h, edge, r=0.003):
    """What lies on a form like a plate: h thick, as wide as edge says."""
    return inside(d - F(h), edge, r)
def seam(d, s, wide=0.0015, deep=0.0045): return d + F(deep) * (1 - ss(wide, wide * 1.9, np.abs(s)))
def spot(f, at, way):
    """Where one hits the form f, coming from at and going way; and which way is out there."""
    p = V(*at)[None].copy(); w = unit(way)
    for _ in range(60): p = p + w * float(f(p)[0]) * 0.8
    e = 0.002; n = unit(V(*[float((f(p + np.eye(3, dtype=F)[i] * e) - f(p - np.eye(3, dtype=F)[i] * e))[0]) for i in range(3)])); return p[0], n
def rivets(p, places, r=0.0042):
    d = np.full(len(p), 1e3, F)
    for a, n in places: d = np.minimum(d, egg(p, a, (r, r, r * 0.62), frame(n)))
    return d
def screws(p, places, r=0.012, h=0.006):
    """Domed heads with a cross cut into them."""
    d = np.full(len(p), 1e3, F)
    for a, n in places:
        T = frame(n); q = (p - a) @ T; u = np.hypot(q[:, 0], q[:, 1]); k = lathe(p, a, n, [(0, -0.004), (r, -0.004), (r, h * 0.55), (r * 0.72, h), (0, h * 1.12)], 0.0010); c = np.minimum(np.maximum(np.abs(q[:, 0]) - r * 0.13, np.abs(q[:, 1]) - r * 0.62), np.maximum(np.abs(q[:, 1]) - r * 0.13, np.abs(q[:, 0]) - r * 0.62)); d = np.minimum(d, cut(k, np.maximum(c, h * 0.45 - q[:, 2]), 0.0006))
    return d
def both_sides(places): return [(a * V(s, 1, 1), n * V(s, 1, 1)) for a, n in places for s in (1, -1)]


# ---- the head ------------------------------------------------------------------------------------------------------------------
SEAM = 0.8055                                # where the lower jaw begins
EYE = V(0.114, 0.862, 0.146); EYE_R = V(0.106, 0.110, 0.072); EYE_T = turned(12, -2, 0); MW, MY = 0.114, 0.772


def skull(p):
    q = p.copy(); y = q[:, 1] - 0.842; q[:, 0] = q[:, 0] / (1 - 0.13 * ss(-0.03, -0.20, y) - 0.02 * ss(0.05, 0.2, y)); return block(q, (0, 0.842, 0.0), (0.236, 0.200, 0.214), 3.1)
def eye_hole(m):
    q = (m - EYE) @ EYE_T; x, y = q[:, 0], q[:, 1]; d = (np.sqrt((x / 0.075) ** 2 + ((y + 0.004) / 0.082) ** 2 + 1e-9) - 1) * 0.078; return d, q
def grin(p):
    u = np.clip(np.abs(p[:, 0]) / MW, 0, 1.4); top = MY + 0.018 * u ** 2.2; low = MY + 0.018 - 0.119 * np.sqrt(np.clip(1 - np.minimum(u, 1) ** 2.4, 0, 1)); return top, low
def mouth_hole(p): top, low = grin(p); d = np.maximum(p[:, 1] - top, low - p[:, 1]); return np.maximum(d, (np.abs(p[:, 0]) / MW - 1) * MW)
def forehead(p):
    """The upper half of his head, with openings for the eyes."""
    m = mir(p); d = inside(skull(p), SEAM + 0.0015 - p[:, 1], 0.004); d = seam(d, m[:, 0] - 0.120 - 0.10 * (p[:, 1] - 0.9), 0.0013); d = seam(d, p[:, 2] + 0.030); hole, q = eye_hole(m); rimmed = np.maximum(egg(q, (0, 0, 0), EYE_R + F(0.0065)), np.maximum(np.maximum(np.abs(hole - 0.0075) - 0.0075, 0.01 - q[:, 2]), SEAM + 0.0015 - p[:, 1])); d = both(d, rimmed, 0.004); d = cut(d, np.maximum(hole, 0.01 - q[:, 2]), 0.003); return cut(d, skull(p) + 0.030, 0.0)
def jaw(p):
    m = mir(p); d = inside(skull(p) - 0.0060, p[:, 1] - SEAM + 0.0015, 0.007); d = seam(d, m[:, 0] - 0.152 + 0.25 * (SEAM - p[:, 1]), 0.0014); d = seam(d, p[:, 2] + 0.030); f = mouth_hole(p); d = both(d, plate(skull(p), 0.0095, np.maximum(f - 0.010, 0.05 - p[:, 2]), 0.006), 0.010); d = cut(d, np.maximum(f, 0.085 - p[:, 2]), 0.004); return cut(d, np.maximum(skull(p) + 0.028, 0.0 - np.maximum(f, 0.085 - p[:, 2]) - 0.004), 0.0)
def core(p):
    """What is behind the gaps, and the back of his mouth."""
    d = skull(p) + 0.0075; hole, q = eye_hole(mir(p)); d = cut(d, np.maximum(hole - 0.02, 0.0 - q[:, 2]), 0.002); return cut(d, np.maximum(mouth_hole(p) - 0.0045, 0.090 - p[:, 2]), 0.002)
def nose(p): m = mir(p); d = both(egg(p, (0, 0.812, 0.222), (0.034, 0.026, 0.034)), egg(m, (0.020, 0.806, 0.217), (0.018, 0.016, 0.024)), 0.014); return cut(d, rope(m, [(0.0100, 0.8010, 0.255, 0.0018), (0.0170, 0.8045, 0.248, 0.0038), (0.0250, 0.8010, 0.237, 0.0020)], 8, reach=0.05), 0.003)
BROW = [(0.034, 0.913), (0.043, 0.950), (0.092, 0.977), (0.146, 0.990), (0.190, 0.956), (0.142, 0.954), (0.092, 0.940)]
def brows(p): m = mir(p); return inside(skull(p) - 0.0065, np.maximum(poly(m[:, :2], shrink(np.array(BROW, F), 0.0025)) - 0.0025, 0.05 - p[:, 2]), 0.0025)
def teeth(p):
    top, low = grin(p); u = np.abs(p[:, 0]); z = 0.212 - 1.15 * u * u; h = 0.031 - 0.012 * (u / MW) ** 3; e = np.stack([np.maximum(top - h - p[:, 1], p[:, 1] - top - 0.012), np.abs(p[:, 2] - z) - 0.008, u - MW * 0.90], 1); r = 0.0045; e = e + F(r); d = length(np.maximum(e, 0)) + np.minimum(e.max(1), 0) - F(r)
    for x in (0.0, 0.034, 0.066): d = d + F(0.0030) * np.exp(-((u - x) / 0.0016) ** 2)
    return d
def tongue(p): m = mir(p); d = both(egg(m, (0.026, 0.701, 0.112), (0.052, 0.030, 0.070)), egg(p, (0, 0.686, 0.084), (0.076, 0.030, 0.076)), 0.028); return d + F(0.0055) * np.exp(-(p[:, 0] / 0.007) ** 2) * ss(0.692, 0.726, p[:, 1])
JAW_RIVETS = both_sides([spot(jaw, (0.168 - 0.25 * (SEAM - y), y, 0.4), (0, 0, -1)) for y in (0.782, 0.764, 0.746, 0.728, 0.708)] + [spot(forehead, (x, y, 0.4), (0, 0, -1)) for x, y in ((0.112, 0.952), (0.134, 0.950), (0.030, 0.828), (0.180, 0.828))])


# ---- the cap -------------------------------------------------------------------------------------------------------------------
def hem(p): return 0.962 + 0.175 * p[:, 2] - p[:, 1]                     # below this there is no cap
def dome(p): return block(p, (0, 0.985, -0.012), (0.264, 0.265, 0.262), 2.55)
def cap(p):
    m = mir(p); d = inside(dome(p), hem(p), 0.005); d = both(d, inside(dome(p) - 0.0050, np.maximum(hem(p), -hem(p) - 0.024), 0.004), 0.002); a = np.arctan2(m[:, 0], p[:, 2] + 0.012); high = p[:, 1]
    d = seam(d, np.where(p[:, 2] > -0.10, m[:, 0] - 0.158, 1), 0.0016, 0.005); d = seam(d, np.where(m[:, 0] > 0.158, p[:, 2] + 0.095, 1), 0.0016, 0.005); d = seam(d, p[:, 0], 0.0009, 0.0018); return d
ASKEW = 0.30                       # he wears it a little to one side, as in the drawing
def brim(p):
    """Long, flat and turned up, so that one sees his face under it."""
    c, s = math.cos(ASKEW), math.sin(ASKEW); x, z = p[:, 0] * c - (p[:, 2] + 0.012) * s, p[:, 0] * s + (p[:, 2] + 0.012) * c; y = 1.004 - 0.36 * x * x + 0.27 * (z - 0.25) - 0.20 * np.maximum(z - 0.30, 0) ** 2; k = ((np.abs(x) / 0.276) ** 2.7 + (np.maximum(z - 0.08, 0) / 0.372) ** 2.7 + 1e-9) ** (1 / 2.7); e = (k - 1) * 0.276; h = 0.0068 + 0.0040 * ss(-0.030, -0.008, e); q = np.stack([e + 0.007, np.abs(p[:, 1] - y) - h + 0.005], 1); d = length(np.maximum(q, 0)) + np.minimum(q.max(1), 0) - 0.006; d = np.maximum(d, 0.10 - z); d = cut(d, dome(p) + 0.018, 0.0); d = seam(d, np.abs(x) - 0.178 - 0.25 * (z - 0.2), 0.0014, 0.0035); return d
def corner(m): T = frame(CORNER[1]); q = (m - CORNER[0]) @ T; e = np.stack([np.abs(q[:, 0]) - 0.031, np.abs(q[:, 1]) - 0.036], 1) + 0.007; return length(np.maximum(e, 0)) + np.minimum(e.max(1), 0) - 0.007
CORNER = spot(dome, (0.50, 1.046, 0.42), (-0.74, 0, -0.67))
def corners(p): return np.maximum(plate(dome(p), 0.0045, corner(mir(p)), 0.0016), hem(p) + 0.018)
def on_corner(x, y): T = frame(CORNER[1]); return spot(lambda q: dome(q) - 0.0045, CORNER[0] + T[:, 0] * x + T[:, 1] * y + CORNER[1] * 0.08, -CORNER[1])
CAP_SCREWS = both_sides([on_corner(0, 0.0)]); CAP_BIG = both_sides([spot(dome, (0.5, 0.985, -0.150), (-1, 0, 0.18))])
CAP_RIVETS = both_sides([on_corner(x, y) for x in (-0.023, 0.023) for y in (-0.027, 0.027)] + [spot(dome, (0.5, y, z), (-1, 0, 0)) for y, z in ((1.115, -0.080), (1.115, -0.110), (1.005, -0.080), (1.005, -0.110))] + [spot(dome, (x, 1.040, 0.5), (0, 0, -1)) for x in (0.146,)] ) + [spot(brim, (0.29 * math.sin(a), 1.2, 0.29 * math.cos(a) - 0.012), (0, -1, 0)) for a in (ASKEW + 0.62, ASKEW + 0.74, ASKEW - 0.62, ASKEW - 0.74)]
def button(p): return lathe(p, (0, 1.244, -0.012), (0, 1, 0), [(0, -0.02), (0.050, -0.02), (0.050, 0.004), (0.044, 0.012), (0.026, 0.021), (0, 0.024)], 0.003)
def strips(p): m = mir(p); e = np.stack([np.abs(p[:, 2] - 0.066 - 0.12 * (p[:, 1] - 0.88)) - 0.030, np.abs(p[:, 1] - 0.895) - 0.093], 1) + 0.008; e = length(np.maximum(e, 0)) + np.minimum(e.max(1), 0) - 0.008; return np.maximum(plate(skull(p), 0.0085, e, 0.004), 0.1 - m[:, 0])
def cactus2(p):
    """The badge as it is drawn, from in front."""
    q = p[:, :2] - V(0.0, 1.108); cap2 = lambda a, b, r: (lambda w, e: length(w - np.clip((w @ e) / float(e @ e), 0, 1)[:, None] * e) - F(r))(q - V(*a), V(*b) - V(*a)); d = np.maximum(cap2((0, -0.045), (0, 0.044), 0.0245), -0.048 - q[:, 1]); l = both(cap2((-0.012, -0.012), (-0.044, -0.008), 0.0125), cap2((-0.046, -0.006), (-0.051, 0.020), 0.0135), 0.004); r = both(cap2((0.012, 0.004), (0.044, 0.008), 0.0125), cap2((0.046, 0.010), (0.052, 0.042), 0.0135), 0.004); return both(d, both(l, r, 0.0), 0.006)
def badge(p): front = 0.05 - p[:, 2]; return plate(dome(p), 0.0055, np.maximum(cactus2(p) - 0.0085, front), 0.0025)
def cactus(p): d = plate(dome(p), 0.0105, np.maximum(cactus2(p), 0.05 - p[:, 2]), 0.0045); return d + F(0.0020) * np.exp(-((np.abs(p[:, 0]) - 0.0085) / 0.0014) ** 2) * (np.abs(p[:, 1] - 1.108) < 0.06)


# ---- the ears ------------------------------------------------------------------------------------------------------------------
EAR = V(0.222, 0.850, -0.010); XX = V(1, 0, -0.06)
def ear_dark(p): m = mir(p); d = lathe(m, EAR, XX, [(0, 0), (0.076, 0), (0.076, 0.030), (0.070, 0.036), (0.070, 0.050), (0, 0.050)], 0.002); return seam(d, ((m - EAR) @ unit(XX)) - 0.020, 0.0014, 0.003)
def ear_ring(p): return lathe(mir(p), EAR, XX, [(0.050, 0.040), (0.082, 0.040), (0.0925, 0.050), (0.0925, 0.070), (0.080, 0.086), (0.060, 0.086), (0.053, 0.078)], 0.0022)
def ear_well(p): return lathe(mir(p), EAR, XX, [(0, 0.045), (0.054, 0.045), (0.054, 0.074), (0.049, 0.074), (0.045, 0.058), (0, 0.058)], 0.001)
def ear_lamp(p): return egg(mir(p), EAR + unit(XX) * 0.056, (0.0415, 0.0415, 0.018), frame(XX))


# ---- the body ------------------------------------------------------------------------------------------------------------------
def barrel(p): q = p.copy(); y = q[:, 1] - 0.505; q[:, 0] = q[:, 0] / (1 - 0.05 * ss(0.0, 0.12, y)); return block(q, (0, 0.505, 0.0), (0.144, 0.128, 0.114), 2.8)
def apron2(p): u = p[:, 0]; return p[:, 1] - 0.4285 - 0.55 * np.maximum(np.abs(u) - 0.070, 0) - 0.02 * np.exp(-((np.abs(u) - 0.108) / 0.010) ** 2) * 0
def torso(p):
    m = mir(p); d = inside(barrel(p), 0.398 - p[:, 1], 0.006); d = seam(d, np.where((p[:, 2] > 0) & (m[:, 0] < 0.122), apron2(p), 1), 0.0014, 0.0045); d = seam(d, np.where(p[:, 2] > 0, m[:, 0] - 0.1215, 1) + 0, 0.0013, 0.004); d = seam(d, p[:, 2] + 0.01, 0.0013, 0.004); d = cut(d, rod(p, (0, 0.62, 0), (0, 0.7, 0), 0.066), 0.006); return cut(d, rod(m, J['armL'] - V(0.045, 0, 0), J['armL'] + V(0.1, 0, 0), 0.056), 0.004)
TORSO_SCREWS = both_sides([spot(barrel, (x, y, 0.4), (0, 0, -1)) for x, y in ((0.092, 0.594), (0.102, 0.4335))]); TORSO_BIG = both_sides([spot(barrel, (0.4, 0.424, 0.32), (-0.68, 0, -0.62))])
def big_screws(p):
    d = np.full(len(p), 1e3, F)
    for a, n in TORSO_BIG: d = np.minimum(d, screws(p, [(a + n * 0.006, n)], 0.0300, 0.0085)); d = np.minimum(d, disc(p, a, n, 0.0345, -0.02, 0.008, 0.002))
    return d
def collar(p): return lathe(p, (0, 0.620, 0.004), (0, 1, 0.12), [(0.050, -0.022), (0.078, -0.022), (0.0800, 0.004), (0.068, 0.020), (0.050, 0.020)], 0.004)
def bellows(p, a, b, r, n, deep=0.004): d = b - a; L = float(np.linalg.norm(d)); t = ((p - a) @ (d / L)) / L; return rod(p, a, b, r) + F(deep) * np.cos(t * n * 2 * np.pi).astype(F)
def neck(p): return bellows(p, V(0, 0.58, 0), V(0, 0.675, 0), 0.046, 6)
def drop2(q, k=1.0):
    """The sour drop, tip up."""
    x, y = np.abs(q[:, 0]) / k, q[:, 1] / k; r = 0.0375; d = np.hypot(x, y + 0.014) - r; t = np.clip((y + 0.002) / 0.066, 0, 1); w = 0.0355 * (1 - t) ** 0.86 * (1 - 0.30 * t); s = (x - w) * 0.80; return np.where(y > -0.004, np.maximum(s, y - 0.064), d) * k
def on_chest(p): return p[:, :2] - V(0.0, 0.497)
def drop_rim(p): return plate(barrel(p), 0.0026, np.maximum(drop2(on_chest(p)) - 0.0042, 0 - p[:, 2]), 0.0012)
def drop(p): return plate(barrel(p), 0.0052, np.maximum(drop2(on_chest(p)), 0 - p[:, 2]), 0.0030)


# ---- shorts, belt ----------------------------------------------------------------------------------------------------------------
LEG0, LEG1 = V(0.066, 0.352, 0.0), V(0.101, 0.244, 0.006)
def shorts(p):
    m = mir(p); ax = unit(LEG1 - LEG0); t = (m - LEG0) @ ax; fold = F(0.0045) * noise(p * V(1, 0.35, 1), 0.045, 3) * ss(0.0, 0.05, t) + F(0.0030) * noise(p, 0.022, 6) * ss(0.02, 0.09, t); d = block(p, (0, 0.350, 0.0), (0.142, 0.052, 0.114), 2.6); l = rod(m, LEG0, LEG1 + ax * 0.03, 0.086, 0.109); d = both(d, l, 0.030) + fold; hemline = t - float((LEG1 - LEG0) @ ax); d = inside(d, hemline, 0.004); d = d - F(0.0022) * np.exp(-((hemline + 0.016) / 0.0100) ** 4); d = seam(d, hemline + 0.027, 0.0009, 0.0016); d = cut(d, rod(m, LEG0 + ax * 0.04, LEG1 + ax * 0.05, 0.074, 0.099), 0.004); d = d + F(0.004) * np.exp(-(p[:, 0] / 0.004) ** 2) * ss(0.36, 0.30, p[:, 1]); return d
def belt(p): return lathe(p * V(1, 1, 1.24), (0, 0.396, 0), (0, 1, 0), [(0.09, -0.013), (0.1405, -0.013), (0.1405, 0.008), (0.09, 0.008)], 0.003)
BUCKLE = V(0, 0.380, 0.1130)
def buckle(p): return lathe(p, BUCKLE, V(0, -0.10, 1), [(0.0235, -0.03), (0.0450, -0.03), (0.0460, 0.004), (0.0400, 0.0155), (0.0290, 0.0155), (0.0235, 0.0080)], 0.0022)
def buckle_lamp(p): return egg(p, BUCKLE + unit((0, -0.10, 1)) * 0.004, (0.0235, 0.0235, 0.0125), frame((0, -0.10, 1)))


# ---- legs and shoes --------------------------------------------------------------------------------------------------------------
KNEE = J['shinL'] + V(0.0, 0.004, 0.0); OUT = unit((1.0, 0, 0.25))
def thigh(p): m = mir(p); return bellows(m, J['thighL'] + V(0, 0.01, 0), KNEE + V(0, 0.03, 0), 0.034, 5, 0.0035)
def knee(p): m = mir(p); d = lathe(m, KNEE, V(0.10, 0.05, 1), [(0, -0.036), (0.034, -0.036), (0.041, -0.026), (0.041, 0.024), (0.036, 0.034), (0.026, 0.034), (0.0235, 0.027), (0, 0.027)], 0.002); return both(d, lathe(m, KNEE - V(0, 0, 0.010), OUT, [(0, -0.046), (0.024, -0.046), (0.024, 0.046), (0, 0.046)], 0.003), 0.003)
def knee_lamp(p): w = unit((0.10, 0.05, 1)); return egg(mir(p), KNEE + w * 0.026, (0.0225, 0.0225, 0.0125), frame(w))
SHIN = J['shinL'] * 0.42 + J['footL'] * 0.58; SHIN_UP = unit(J['shinL'] - J['footL'])
def shin(p): m = mir(p); d = lathe(m, SHIN, SHIN_UP, [(0.030, -0.030), (0.050, -0.030), (0.0590, -0.018), (0.0590, 0.013), (0.052, 0.028), (0.040, 0.028), (0.030, 0.018)], 0.004); return seam(d, np.where((m - SHIN) @ OUT < 0, 1, (m - SHIN) @ np.cross(SHIN_UP, OUT)), 0.0013, 0.003)
def shin_disc(p): m = mir(p); return disc(m, SHIN + V(-0.036, 0.006, 0.040), V(-0.72, 0, 0.70), 0.0205, -0.01, 0.022, 0.003)
SHIN_SCREWS = both_sides([(SHIN + V(-0.036, 0.006, 0.040) + unit((-0.72, 0, 0.70)) * 0.0215, unit((-0.72, 0, 0.70)))])
def ankle(p): m = mir(p); return bellows(m, SHIN, J['footL'] - V(0, 0.03, 0), 0.040, 5, 0.0035)
def in_shoe(m): a = 0.16; f = m - V(0.112, 0, -0.004); return np.stack([f[:, 0] * math.cos(a) - f[:, 2] * math.sin(a), f[:, 1], f[:, 0] * math.sin(a) + f[:, 2] * math.cos(a)], 1)
def out_shoe(v): a = 0.16; return V(v[0] * math.cos(a) + v[2] * math.sin(a), v[1], -v[0] * math.sin(a) + v[2] * math.cos(a))
def last2(f, grow=0.0): q = f[:, [0, 2]]; a, b = V(0.0, -0.030), V(0.004, 0.106); e = b - a; t = np.clip(((q - a) @ e) / float(e @ e), 0, 1); return length(q - a - t[:, None] * e) - (0.0505 + 0.0135 * t ** 0.8) - F(grow)
def sole(p):
    f = in_shoe(mir(p)); q = np.stack([last2(f, 0.0045) + 0.006, np.abs(f[:, 1] - 0.0195) - 0.0195 + 0.006], 1); d = length(np.maximum(q, 0)) + np.minimum(q.max(1), 0) - 0.006; d = seam(d, f[:, 2] - 0.036, 0.0013, 0.0035); return d + F(0.0014) * np.exp(-((f[:, 1] - 0.0315) / 0.0013) ** 2)
def upper0(f): d = egg(f, (0.003, 0.048, 0.098), (0.0615, 0.0500, 0.0705)); d = both(d, egg(f, (0, 0.062, 0.030), (0.0540, 0.0640, 0.0720)), 0.030); d = both(d, rod(f, (0, 0.050, -0.030), (0, 0.126, -0.022), 0.0505, 0.0535), 0.022); return d
def upper(p):
    f = in_shoe(mir(p)); d = np.maximum(upper0(f), 0.030 - f[:, 1]); d = inside(d, f[:, 1] - 0.1330 + 0.10 * f[:, 2], 0.004); d = cut(d, rod(f, (0, 0.105, -0.022), (0, 0.2, -0.020), 0.0425), 0.004); d = both(d, plate(upper0(f), 0.0040, np.maximum(np.abs(f[:, 1] - 0.1165 + 0.10 * f[:, 2]) - 0.0145, f[:, 2] - 0.022), 0.003), 0.002)
    d = seam(d, length(f - V(0.003, 0.030, 0.150)) - 0.0840, 0.0011, 0.0024); d = seam(d, np.where(f[:, 1] < 0.075, f[:, 2] - 0.028 - 0.35 * f[:, 1], 1), 0.0010, 0.0020); return d + F(0.0010) * np.exp(-((length(f - V(0.003, 0.030, 0.150)) - 0.0885) / 0.0010) ** 2)
def lash(p): T = turned(0, 16, 0); f = (in_shoe(mir(p)) - V(0, 0.146, 0.0600)) @ T; d = box(f, (0, 0, 0), (0.0345, 0.0350, 0.0095), 0.0080); return d - F(0.0015) * np.exp(-((np.maximum(np.abs(f[:, 0]) - 0.026, np.abs(f[:, 1]) - 0.0265)) / 0.004) ** 2)
def label(p): T = turned(0, 16, 0); f = (in_shoe(mir(p)) - V(0, 0.146, 0.0600)) @ T; return box(f, (0, 0.004, 0.008), (0.0200, 0.0165, 0.0038), 0.0025)
def bands(p):
    f = in_shoe(mir(p)); d = None
    for z, y in ((0.036, 0.123), (0.077, 0.108)):
        n = unit((0, 0.36, -0.93)); s = np.abs((f - V(0, y, z)) @ n) - 0.0165; q = plate(upper0(f), 0.0100, np.maximum(s, 0.050 - f[:, 1]), 0.0042); d = q if d is None else np.minimum(d, q)
    return d
LAMP = V(0.0540, 0.0830, -0.030)
def shoe_ring(p): f = in_shoe(mir(p)); return lathe(f, LAMP, V(1, 0.05, -0.12), [(0.0180, -0.02), (0.0320, -0.02), (0.0320, 0.0040), (0.0270, 0.0110), (0.0215, 0.0110), (0.0180, 0.0060)], 0.002)
def shoe_lamp(p): f = in_shoe(mir(p)); w = unit((1, 0.05, -0.12)); return egg(f, LAMP + w * 0.003, (0.0185, 0.0185, 0.0085), frame(w))
SHOE_RIVETS = both_sides([(out_shoe(a) + V(0.112, 0, -0.004), out_shoe(n)) for a, n in ((V(0.066, 0.0200, 0.058), V(1, 0, 0.05)), (V(0.0575, 0.1180, 0.006), V(1, 0, 0.25)), (V(-0.0575, 0.1180, 0.006), V(-1, 0, 0.25)))])


# ---- arms and hands ----------------------------------------------------------------------------------------------------------------
A, B_, W = J['armL'], J['foreL'], J['handL']
BIG = 1.16                                   # how much larger his hands are than they need to be
def hand(f, s, b): return W + (FORE * F(f) + SIDE * F(s) + BACK * F(b)) * F(BIG)
def arm_ring(p): return lathe(mir(p), A - V(0.044, -0.002, 0), V(1, 0, 0), [(0.040, -0.004), (0.058, -0.004), (0.0635, 0.004), (0.0635, 0.016), (0.056, 0.022), (0.040, 0.022)], 0.003)
def pad(p): m = mir(p); c = A + V(0.006, 0.004, 0); d = ball(m, c, 0.0605); d = inside(d, (A[0] - 0.020) - m[:, 0], 0.003); d = inside(d, (m - c) @ ARM - 0.034, 0.004); d = seam(d, (m - c) @ ARM - 0.016, 0.0012, 0.0028); return cut(d, ball(m, c, 0.050), 0.0)
PAD_RIVETS = both_sides([(A + V(0.006, 0.004, 0) + w * 0.0610, w) for w in (unit((0.55, 0.10, 0.83)), unit((0.55, 0.10, -0.83)), unit((0.98, 0.20, 0.1)))])
def upper_arm(p): m = mir(p); return bellows(m, A - V(0.03, 0, 0), B_, 0.0310, 9, 0.0030)
def sleeve(p): return lathe(mir(p), A, ARM, [(0.028, 0.040), (0.0440, 0.040), (0.0450, 0.062), (0.0400, 0.078), (0.028, 0.078)], 0.003)
def elbow(p): m = mir(p); d = disc(m, B_, HINGE, 0.0345, -0.034, 0.034, 0.004); return seam(d, (m - B_) @ HINGE, 0.012, 0.003)
ELBOW_SCREWS = both_sides([(B_ + HINGE * s * 0.034, HINGE * s) for s in (1, -1)])
def cuff_white(p): m = mir(p); d = lathe(m, B_, FORE, [(0.026, 0.018), (0.046, 0.016), (0.0655, 0.034), (0.0665, 0.046), (0.026, 0.046)], 0.003); return np.minimum(d, lathe(m, B_, FORE, [(0.026, 0.080), (0.0640, 0.080), (0.0590, 0.098), (0.045, 0.106), (0.026, 0.106)], 0.003))
def cuff_blue(p): return seam(lathe(mir(p), B_, FORE, [(0.026, 0.0475), (0.0665, 0.0475), (0.0680, 0.060), (0.0655, 0.0785), (0.026, 0.0785)], 0.003), np.where((mir(p) - B_) @ BACK < 0, (mir(p) - B_) @ SIDE, 1), 0.0013, 0.003)
CUFF = B_ + FORE * 0.080 + BACK * 0.0600; CUFF_N = unit(BACK * 0.96 + FORE * 0.28)
def oval(p): m = mir(p); T = np.stack([FORE, SIDE, BACK], 1); return m
def cuff_ring(p): m = mir(p); q = (m - CUFF) @ frame(CUFF_N); side = np.abs((m - CUFF) @ SIDE); e = CUFF + SIDE * 0; w = (m - CUFF) - SIDE * (np.sign((m - CUFF) @ SIDE) * np.minimum(side, 0.010))[:, None]; return lathe(w + CUFF, CUFF, CUFF_N, [(0.0155, -0.02), (0.0265, -0.02), (0.0265, 0.005), (0.0220, 0.0105), (0.0175, 0.0105), (0.0155, 0.007)], 0.0018)
def cuff_lamp(p): m = mir(p); side = (m - CUFF) @ SIDE; w = (m - CUFF) - SIDE * (np.sign(side) * np.minimum(np.abs(side), 0.010))[:, None]; return egg(w + CUFF, CUFF + CUFF_N * 0.003, (0.0160, 0.0160, 0.0085), frame(CUFF_N))
def wrist(p): m = mir(p); return bellows(m, B_ + FORE * 0.09, W - FORE * 0.002, 0.033, 3, 0.003)
HT = np.stack([FORE, SIDE, BACK], 1)
def h_box(m, at, half, r): return box(m, hand(*at), tuple(v * BIG for v in half), r * BIG, HT)
# the left one is a fist
def left(p): return p[:, 0] < 0
def far_if(d, no): return np.where(no, np.maximum(d, 0.06), d)
def fist_blue(p):
    d = h_box(p, (0.042, 0.000, 0.006), (0.040, 0.0530, 0.0360), 0.018)
    for s in (0.036, 0.0, -0.036): d = both(d, h_box(p, (0.066, s, 0.022), (0.026, 0.0160, 0.0220), 0.012), 0.005)
    return far_if(both(d, h_box(p, (0.034, 0.052, -0.012), (0.024, 0.014, 0.018), 0.011), 0.008), left(p))
def fist_white(p):
    d = np.full(len(p), 1e3, F)
    for s in (0.036, 0.0, -0.036): d = np.minimum(d, h_box(p, (0.090, s, -0.002), (0.0150, 0.0168, 0.0290), 0.0085)); d = np.minimum(d, h_box(p, (0.064, s, -0.035), (0.0265, 0.0165, 0.0135), 0.0085))
    d = np.minimum(d, h_box(p, (0.070, 0.056, -0.022), (0.0270, 0.0130, 0.0165), 0.0095)); return far_if(d, left(p))
# the right one is open, and something in it hums
FINGERS = [((0.050, 0.034, 0.000), (0.90, 0.50, -0.10), 0.0205, 0.066), ((0.060, 0.000, 0.000), (1.0, -0.03, -0.06), 0.0215, 0.070), ((0.050, -0.034, 0.000), (0.86, -0.56, -0.10), 0.0200, 0.062), ((0.010, 0.046, -0.004), (0.22, 0.94, -0.30), 0.0215, 0.060)]
def finger(i): at, d, r, L = FINGERS[i]; return hand(*at), unit(FORE * F(d[0]) + SIDE * F(d[1]) + BACK * F(d[2])), r * BIG, L * BIG
def flip(p): return p * V(-1, 1, 1)
def open_white(p):
    m = flip(p); d = lathe(m, hand(0.030, 0, 0), BACK, [(r_ * BIG, h_ * BIG) for r_, h_ in ((0, -0.018), (0.027, -0.018), (0.031, -0.024), (0.045, -0.024), (0.0545, -0.012), (0.0545, 0.012), (0.044, 0.024), (0, 0.026))], 0.003)
    for i in range(6): a = i * math.pi / 3 + 0.5; w = FORE * F(math.cos(a)) + SIDE * F(math.sin(a)); o = (m - hand(0.030, 0, 0)) / F(BIG); d = seam(d, np.where((o @ w > 0.028) & (o @ BACK < 0.0), o @ (FORE * F(-math.sin(a)) + SIDE * F(math.cos(a))), 1), 0.0011, 0.0025)
    for i in range(4): a, w, r, L = finger(i); d = np.minimum(d, lathe(m, a, w, [(0, L * 0.46), (r * 0.98, L * 0.46), (r * 1.04, L * 0.60), (r * 1.02, L * 0.82), (r * 0.80, L * 0.985), (r * 0.66, L * 0.985), (r * 0.62, L * 0.94), (0, L * 0.94)], 0.0022))
    return far_if(d, ~left(p))
def open_blue(p):
    m = flip(p); d = np.full(len(p), 1e3, F)
    for i in range(4): a, w, r, L = finger(i); d = np.minimum(d, lathe(m, a, w, [(0, -0.01), (r * 0.94, -0.01), (r * 0.94, L * 0.45), (0, L * 0.45)], 0.002)); d = seam(d, (m - a) @ w - L * 0.22, 0.0012, 0.002)
    return far_if(d, ~left(p))
def open_glow(p):
    m = flip(p); d = egg(m, hand(0.030, 0, -0.0145), (0.0285 * BIG, 0.0285 * BIG, 0.0075 * BIG), HT)
    for i in range(4): a, w, r, L = finger(i); d = np.minimum(d, egg(m, a + w * L * 0.93, (r * 0.66, r * 0.66, r * 0.42), frame(w)))
    return far_if(d, ~left(p))


# ---- paint ---------------------------------------------------------------------------------------------------------------------
WHITE, GREY, DARK, STEEL, BLUE, LIME, LIME2, CYAN, TURQ, GREEN = C('#DEDAD7'), C('#C9C6C6'), C('#33343B'), C('#B9BBC2'), C('#0B62B4'), C('#86D400'), C('#7CC20A'), C('#18D6F2'), C('#00BCD4'), C('#18C268')


def scratches(p, n, seed=0, size=0.030):
    """Fine lines, all sorts of ways, as a cloth with sand in it leaves them: 0..1."""
    r = np.zeros(len(p), F)
    for i in range(3):
        w = unit(np.random.default_rng(seed * 7 + i).normal(size=3)); u = np.cross(w, unit((0.3, 0.9, 0.2))); u = unit(u); v = np.cross(w, u); q = np.stack([p @ u / 0.0011, p @ w / size, p @ v / 0.0011], 1).astype(F); r = np.maximum(r, ss(0.62, 0.95, np.abs(noise(q, 1.0, seed + i * 3))) * ss(0.05, 0.5, noise(p, 0.05, seed + i + 9)))
    return r
def enamel(col, rough=0.24, wear=1.0, metal=0.0, under=STEEL, seed=1, dirt=0.35):
    """Paint on metal: a little uneven, rubbed off where edges are, dull where nobody ever wipes."""
    def go(p, n, f):
        N = len(p); k = np.clip(-hollow(f, p, n, 0.0035), 0, 1); d = np.clip(hollow(f, p, n, 0.0060), 0, 1); a = noise(p, 0.05, seed) * 0.5 + 0.5; b = noise(p, 0.007, seed + 2) * 0.5 + 0.5; c = np.tile(col, (N, 1)) * (0.94 + 0.10 * a)[:, None]; s = scratches(p, n, seed); chip = ss(0.50, 0.66, k * (0.45 + 0.85 * b) * wear); c = lay(c, c * 1.35 + 0.03, 0.45 * ss(0.15, 0.5, k)); c = lay(c, C('#2A2622'), dirt * ss(0.1, 0.7, d)); c = lay(c, under, 0.85 * chip); c = lay(c, c * 0.80 + 0.03, 0.35 * s)
        return c, np.clip(rough + 0.10 * (a - 0.5) + 0.14 * s + 0.25 * ss(0.2, 0.7, d), 0.05, 1).astype(F), np.clip(metal + (1 - metal) * chip * 0.9, 0, 1).astype(F), None
    return go
def steel(col=STEEL, rough=0.30, axis=None, seed=3):
    """Bare metal, brushed."""
    def go(p, n, f):
        N = len(p); d = np.clip(hollow(f, p, n, 0.0045), 0, 1); k = np.clip(-hollow(f, p, n, 0.003), 0, 1); q = p if axis is None else p; b = noise(q * V(30, 500, 30) if axis is None else q @ axis, 1.0, seed); c = np.tile(col, (N, 1)) * (0.93 + 0.10 * b)[:, None]; c = lay(c, C('#221E1C'), 0.55 * ss(0.12, 0.7, d)); c = lay(c, c * 1.25, 0.5 * ss(0.2, 0.6, k)); return c, np.clip(rough + 0.07 * b + 0.3 * ss(0.2, 0.7, d), 0.05, 1).astype(F), np.full(N, 0.95, F) - (0.5 * ss(0.2, 0.7, d)).astype(F), None
    return go
def rubber(col=DARK, rough=0.55):
    def go(p, n, f): d = np.clip(hollow(f, p, n, 0.005), 0, 1); a = noise(p, 0.02, 4) * 0.5 + 0.5; c = np.tile(col, (len(p), 1)) * (0.85 + 0.3 * a)[:, None]; c = lay(c, c * 0.35, ss(0.1, 0.7, d)); return c, np.clip(rough + 0.12 * (a - 0.5), 0, 1).astype(F), np.full(len(p), 0.25, F), None
    return go
def lamp(axis, mid=C('#D6F400'), rim=C('#2CB408'), lo=0.70, hi=0.90):
    """Glass with a light behind it: yellow in the middle, green towards the rim, as seen along the axis."""
    w = unit(axis)
    def go(p, n, f): m = n.copy(); m[:, 0] = np.where(p[:, 0] < 0, -n[:, 0], n[:, 0]); c = lay(np.tile(rim, (len(p), 1)), mid, ss(lo, hi, m @ w)); return c * 0.45, np.full(len(p), 0.08, F), np.zeros(len(p), F), c * 0.85
    return go
def paint_glow(p, n, f):
    """The light in his open hand: white in the middle of each finger tip and of the palm, and cyan round it."""
    m = flip(p); k = n * V(-1, 1, 1); best = np.abs(egg(m, hand(0.030, 0, -0.0145), (0.0285 * BIG, 0.0285 * BIG, 0.0075 * BIG), HT)); c = -(k @ BACK); t = ss(0.90, 0.985, c)
    for i in range(4): a, w, r_, L = finger(i); d = np.abs(egg(m, a + w * L * 0.93, (r_ * 0.66, r_ * 0.66, r_ * 0.42), frame(w))); near = d < best; best = np.where(near, d, best); t = np.where(near, ss(0.80, 0.95, k @ w), t)
    q = lay(np.tile(C('#04C8F0'), (len(p), 1)), C('#E8FFFF'), t); return q * 0.4, np.full(len(p), 0.10, F), np.zeros(len(p), F), q * 0.95
def checker(p, n, f):
    """Black and white squares that go round each leg of his shorts, with threads in them, and grey where they fold."""
    m = mir(p); ax = unit(LEG1 - LEG0); t = (m - LEG0) @ ax; q = m - LEG0 - t[:, None] * ax; a = np.arctan2(q[:, 0], q[:, 2]); u = a * 14 / (2 * np.pi); v = t / 0.0405 + 0.35; u = u + 0.03 * noise(p, 0.03, 2); k = np.sin(np.pi * u) * np.sin(np.pi * v); k = ss(-0.03, 0.03, k); w = np.sin(u * 160) * np.sin(v * 170) * 0.5 + 0.5; d = np.clip(hollow(f, p, n, 0.010), 0, 1); c = lay(np.tile(C('#1D1D28'), (len(p), 1)), C('#F2F2F4'), k); c = c * (0.90 + 0.14 * w)[:, None]; c = lay(c, c * 0.45, 0.8 * ss(0.05, 0.6, d)); stitch = np.exp(-(((m - LEG0) @ ax - float((LEG1 - LEG0) @ ax) + 0.0255) / 0.0010) ** 2) * (np.sin(a * 160) > -0.2); c = lay(c, C('#8A8A94'), 0.8 * stitch); return c, np.full(len(p), 0.82, F) - 0.10 * k, np.zeros(len(p), F), None
def paint_head(col=WHITE):
    base = enamel(col, 0.27, 0.9, 0.0, seed=5, dirt=0.45)
    def go(p, n, f):
        c, r, m, _ = base(p, n, f); M = mir(p); hole, q = eye_hole(M); wide = 0.0035 + 0.0085 * ss(-0.03, 0.06, q[:, 1]); ink = ss(wide + 0.0010, wide - 0.0010, hole) * (q[:, 2] > -0.03) * (p[:, 1] > SEAM); c = lay(c, C('#0B0A0C'), ink); r = r + (0.35 - r) * ink; m = m * (1 - ink); g = mouth_hole(p); lip = ss(0.0045, 0.0028, g) * (p[:, 2] > 0.09); c = lay(c, C('#1A0E10'), lip); return c, r, m, None
    return go
def paint_core(p, n, f): g = mouth_hole(p); k = ss(0.02, 0.004, g) * (p[:, 2] > 0.05); c = lay(np.tile(C('#1B1B20'), (len(p), 1)), lay(np.tile(C('#B4163A'), (len(p), 1)), C('#6A0A20'), ss(0.17, 0.10, p[:, 2])), k); return c, np.full(len(p), 0.42, F), np.zeros(len(p), F), None
def paint_cactus(p, n, f):
    c, r, m, _ = enamel(GREEN, 0.22, 0.7, seed=8)(p, n, f); k = cactus2(p); c = lay(c, C('#C9FFE0'), 0.85 * ss(-0.0045, -0.0022, k) * ss(0.0005, -0.0010, k)); rib = np.exp(-((np.abs(p[:, 0]) - 0.0085) / 0.0011) ** 2) * (np.abs(p[:, 1] - 1.108) < 0.058); c = lay(c, C('#0A6B38'), 0.8 * rib); thorn = np.exp(-((np.abs(p[:, 0]) - 0.0085) / 0.0030) ** 2) * (np.abs((p[:, 1] / 0.0115) % 1 - 0.5) < 0.13) * (np.abs(p[:, 1] - 1.108) < 0.055); c = lay(c, C('#06401F'), 0.75 * thorn); return c, r, m, None
def paint_drop(p, n, f):
    """A sour drop, very pleased with itself."""
    c, r, m, _ = enamel(C('#B4EE12'), 0.20, 0.5, seed=9)(p, n, f); q = on_chest(p); x, y = q[:, 0], q[:, 1]; u = np.abs(x); c = lay(c, C('#E4FF6A'), 0.7 * ss(-0.006, -0.002, drop2(q)) * ss(0.0, 0.03, y + 0.5 * -x)); c = lay(c, C('#6FAE08'), 0.45 * ss(-0.010, 0.0, drop2(q)) * ss(-0.01, -0.04, y))
    e = np.hypot((u - 0.0150) / 0.0088, (y - 0.0010) / 0.0080) - 1; e = np.maximum(e, (y - 0.0035 - 0.55 * (u - 0.015)) / 0.006); c = lay(c, C('#1A0508'), ss(0.05, -0.05, e)); c = lay(c, C('#8E1238'), ss(0.05, -0.05, np.hypot((u - 0.0150) / 0.0050, (y + 0.0022) / 0.0040) - 1)); c = lay(c, C('#FFFFFF'), ss(0.0016, 0.0010, np.hypot(x - 0.0165 * np.sign(x) + 0.0015, y - 0.0005)))
    b = poly(np.stack([u, y], 1), [(0.0045, 0.0050), (0.0050, 0.0092), (0.0250, 0.0165), (0.0262, 0.0125)]); c = lay(c, C('#140A04'), ss(0.0006, -0.0006, b))
    w = u / 0.0165; top = -0.0115 + 0.0028 * w ** 2; low = -0.0088 - 0.0165 * np.sqrt(np.clip(1 - np.minimum(w, 1) ** 2, 0, 1)); g = np.maximum(np.maximum(y - top, low - y), (w - 1) * 0.0165); c = lay(c, C('#140A04'), ss(0.0006, -0.0006, g)); c = lay(c, C('#D8325E'), ss(0.0006, -0.0006, np.maximum(g + 0.0015, np.hypot(x / 0.0095, (y + 0.0265) / 0.0085) - 1))); return c, r, m, None
def paint_torso(p, n, f):
    c, r, m, _ = enamel(BLUE, 0.22, 1.0, seed=2)(p, n, f); q = on_chest(p)
    for x, y, s in ((-0.0530, 0.0220, 0.0034), (-0.0600, 0.0090, 0.0028), (-0.0560, -0.0100, 0.0042), (-0.0520, -0.0330, 0.0050), (0.0480, 0.0230, 0.0030), (0.0550, 0.0120, 0.0018), (0.0580, -0.0020, 0.0032), (0.0590, -0.0110, 0.0032), (0.0520, -0.0330, 0.0046)): k = ss(s + 0.0005, s - 0.0005, np.hypot(q[:, 0] - x, q[:, 1] - y)) * (p[:, 2] > 0); c = lay(c, C('#A6EE1A'), k); m = m * (1 - k)
    return c, r, m, None
def flat(col, rough=0.3, metal=0.0): return lambda p, n, f: (np.tile(col, (len(p), 1)), np.full(len(p), rough, F), np.full(len(p), metal, F), None)
def paint_teeth(p, n, f): return lay(np.tile(C('#FFFFFF'), (len(p), 1)), C('#BFC4D2'), 0.5 * ss(0.0, 0.02, p[:, 1] - grin(p)[0] + 0.012)), np.full(len(p), 0.16, F), np.zeros(len(p), F), None
def paint_tongue(p, n, f): c = lay(np.tile(C('#FF3E5C'), (len(p), 1)), C('#BE2440'), 0.8 * np.exp(-(p[:, 0] / 0.006) ** 2) * ss(0.692, 0.726, p[:, 1])); return c, 0.22 + 0.05 * noise(p, 0.006, 3), np.zeros(len(p), F), None
def paint_shoe(p, n, f): c, r, m, _ = enamel(TURQ, 0.30, 0.6, seed=6)(p, n, f); F_ = in_shoe(mir(p)); s = length(F_ - V(0.003, 0.030, 0.150)) - 0.0885; c = lay(c, C('#0A8FA0'), 0.6 * np.exp(-(s / 0.0009) ** 2)); return c, r, m, None
def paint_brim(p, n, f): return enamel(LIME, 0.24, 1.0, seed=4)(p, n, f)


# name, form, from, to, grain, paint, bone
def P_(name, f, lo, hi, h, paint, bone): return dict(name=name, f=f, lo=lo, hi=hi, h=h, paint=paint, bone=bone)
HL, HH = (-0.30, 0.60, -0.28), (0.30, 1.06, 0.29)
PARTS = [
    P_('forehead', forehead, HL, HH, 0.0030, paint_head(), 'head'), P_('jaw', jaw, HL, (0.30, 0.84, 0.29), 0.0030, paint_head(), 'head'), P_('core', core, HL, HH, 0.0050, paint_core, 'head'),
    P_('nose', nose, (-0.06, 0.76, 0.16), (0.06, 0.86, 0.28), 0.0022, enamel(WHITE, 0.28, 0.4, seed=7), 'head'), P_('brows', brows, (-0.22, 0.90, 0.10), (0.22, 1.04, 0.25), 0.0020, enamel(C('#8A6A52'), 0.38, 1.0, seed=11), 'head'),
    P_('teeth', teeth, (-0.13, 0.72, 0.14), (0.13, 0.81, 0.24), 0.0022, paint_teeth, 'head'), P_('tongue', tongue, (-0.11, 0.62, 0.0), (0.11, 0.74, 0.25), 0.0030, paint_tongue, 'head'), P_('head_rivets', lambda p: rivets(p, JAW_RIVETS), HL, HH, 0.0014, steel(), 'head'),
    P_('cap', lambda p: np.minimum(cap(p), button(p)), (-0.30, 0.86, -0.31), (0.30, 1.30, 0.28), 0.0034, enamel(LIME, 0.22, 1.0, seed=4), 'head'), P_('brim', brim, (-0.33, 0.90, 0.00), (0.40, 1.14, 0.48), 0.0026, paint_brim, 'head'), P_('corners', corners, (-0.28, 0.95, 0.02), (0.28, 1.13, 0.27), 0.0020, enamel(LIME, 0.24, 1.2, seed=12), 'head'), P_('strips', strips, (-0.27, 0.78, 0.0), (0.27, 1.01, 0.14), 0.0026, enamel(LIME, 0.24, 1.0, seed=13), 'head'),
    P_('cap_screws', lambda p: np.minimum(np.minimum(screws(p, CAP_SCREWS, 0.0165, 0.0075), screws(p, CAP_BIG, 0.0215, 0.0095)), rivets(p, CAP_RIVETS, 0.0044)), (-0.30, 0.92, -0.24), (0.30, 1.16, 0.30), 0.0013, steel(), 'head'), P_('badge', badge, (-0.10, 1.02, 0.08), (0.10, 1.22, 0.30), 0.0020, enamel(C('#0B0F0C'), 0.35, 0.6), 'head'), P_('cactus', cactus, (-0.10, 1.02, 0.08), (0.10, 1.22, 0.30), 0.0016, paint_cactus, 'head'),
    P_('ear_dark', ear_dark, (-0.32, 0.74, -0.12), (0.32, 0.96, 0.10), 0.0026, rubber(C('#3A3B42'), 0.45), 'head'), P_('ear_ring', ear_ring, (-0.34, 0.72, -0.13), (0.34, 0.98, 0.11), 0.0024, enamel(WHITE, 0.24, 1.0, seed=15), 'head'), P_('ear_well', ear_well, (-0.34, 0.76, -0.10), (0.34, 0.94, 0.08), 0.0024, enamel(C('#2F6A0A'), 0.35, 0.3), 'head'), P_('ear_lamp', ear_lamp, (-0.34, 0.76, -0.10), (0.34, 0.94, 0.08), 0.0022, lamp(XX), 'head'),
    P_('torso', torso, (-0.17, 0.36, -0.13), (0.17, 0.65, 0.13), 0.0026, paint_torso, 'chest'), P_('torso_screws', lambda p: screws(p, TORSO_SCREWS, 0.0110, 0.0055), (-0.15, 0.40, 0.02), (0.15, 0.63, 0.14), 0.0011, steel(), 'chest'), P_('big_screws', big_screws, (-0.20, 0.36, -0.02), (0.20, 0.49, 0.16), 0.0016, enamel(WHITE, 0.26, 1.0, seed=16), 'chest'), P_('collar', collar, (-0.10, 0.57, -0.10), (0.10, 0.67, 0.10), 0.0020, enamel(WHITE, 0.24, 1.0, seed=17), 'chest'), P_('neck', neck, (-0.06, 0.52, -0.06), (0.06, 0.74, 0.06), 0.0022, rubber(), 'neck'),
    P_('drop_rim', drop_rim, (-0.06, 0.42, 0.05), (0.06, 0.58, 0.14), 0.0014, enamel(C('#0A0C10'), 0.3, 0.2), 'chest'), P_('drop', drop, (-0.06, 0.42, 0.05), (0.06, 0.58, 0.14), 0.0014, paint_drop, 'chest'), P_('arm_ring', arm_ring, (-0.18, 0.49, -0.08), (0.18, 0.65, 0.08), 0.0020, enamel(WHITE, 0.24, 1.0, seed=18), 'chest'),
    P_('shorts', shorts, (-0.24, 0.18, -0.15), (0.24, 0.43, 0.15), 0.0028, checker, 'shorts'), P_('belt', belt, (-0.16, 0.36, -0.13), (0.16, 0.42, 0.13), 0.0022, enamel(C('#4C4A3C'), 0.4, 1.0), 'hips'), P_('buckle', buckle, (-0.06, 0.32, 0.06), (0.06, 0.44, 0.15), 0.0017, enamel(GREY, 0.24, 1.0, seed=19), 'hips'), P_('buckle_lamp', buckle_lamp, (-0.04, 0.34, 0.08), (0.04, 0.42, 0.14), 0.0015, lamp(V(0, -0.10, 1)), 'hips'),
    P_('thigh', thigh, (-0.16, 0.14, -0.06), (0.16, 0.40, 0.08), 0.0024, rubber(), 'thigh'), P_('knee', knee, (-0.18, 0.13, -0.05), (0.18, 0.27, 0.08), 0.0021, rubber(C('#4A4B55'), 0.35), 'shin'), P_('knee_lamp', knee_lamp, (-0.15, 0.15, 0.02), (0.15, 0.25, 0.08), 0.0015, lamp(V(0.10, 0.05, 1)), 'shin'), P_('shin', shin, (-0.20, 0.08, -0.09), (0.20, 0.20, 0.09), 0.0021, enamel(WHITE, 0.24, 1.0, seed=20), 'shin'), P_('shin_disc', shin_disc, (-0.12, 0.10, 0.0), (0.12, 0.20, 0.10), 0.0016, enamel(WHITE, 0.26, 1.0), 'shin'), P_('shin_screws', lambda p: screws(p, SHIN_SCREWS, 0.0085, 0.0040), (-0.12, 0.10, 0.0), (0.12, 0.20, 0.10), 0.0011, steel(), 'shin'), P_('ankle', ankle, (-0.17, 0.04, -0.07), (0.17, 0.20, 0.06), 0.0024, rubber(), 'ankle'),
    P_('sole', sole, (-0.24, -0.01, -0.12), (0.24, 0.05, 0.21), 0.0024, enamel(C('#E6E6EA'), 0.32, 1.0, seed=21), 'foot'), P_('upper', upper, (-0.23, 0.02, -0.11), (0.23, 0.15, 0.20), 0.0024, paint_shoe, 'foot'), P_('lash', lash, (-0.20, 0.09, -0.02), (0.20, 0.20, 0.10), 0.0020, paint_shoe, 'foot'), P_('label', label, (-0.20, 0.10, -0.02), (0.20, 0.19, 0.10), 0.0015, enamel(C('#F4F5F7'), 0.35, 0.3), 'foot'), P_('bands', bands, (-0.23, 0.03, 0.0), (0.23, 0.15, 0.14), 0.0019, enamel(C('#F0F0F2'), 0.42, 0.5, seed=22), 'foot'), P_('shoe_ring', shoe_ring, (-0.24, 0.04, -0.12), (0.24, 0.13, 0.04), 0.0016, enamel(C('#20C86A'), 0.25, 0.8), 'foot'), P_('shoe_lamp', shoe_lamp, (-0.24, 0.05, -0.10), (0.24, 0.12, 0.03), 0.0013, lamp(out_shoe(V(1, 0.05, -0.12))), 'foot'), P_('shoe_rivets', lambda p: rivets(p, SHOE_RIVETS, 0.0052), (-0.24, 0.0, -0.05), (0.24, 0.14, 0.10), 0.0011, steel(), 'foot'),
    P_('pad', pad, (-0.27, 0.48, -0.08), (0.27, 0.66, 0.08), 0.0022, enamel(BLUE, 0.22, 1.0, seed=23), 'pad'), P_('pad_rivets', lambda p: rivets(p, PAD_RIVETS, 0.0068), (-0.28, 0.52, -0.08), (0.28, 0.62, 0.08), 0.0012, steel(), 'pad'), P_('upper_arm', upper_arm, (-0.33, 0.44, -0.06), (0.33, 0.62, 0.07), 0.0022, rubber(), 'upper_arm'), P_('sleeve', sleeve, (-0.30, 0.46, -0.06), (0.30, 0.59, 0.07), 0.0020, enamel(WHITE, 0.24, 1.0, seed=24), 'arm'), P_('elbow', elbow, (-0.33, 0.43, -0.07), (0.33, 0.56, 0.08), 0.0020, rubber(C('#44454F'), 0.35), 'fore'), P_('elbow_screws', lambda p: screws(p, ELBOW_SCREWS, 0.0150, 0.0060), (-0.35, 0.42, -0.08), (0.35, 0.57, 0.09), 0.0012, steel(), 'fore'),
    P_('cuff_white', cuff_white, (-0.42, 0.34, -0.06), (0.42, 0.56, 0.18), 0.0022, enamel(WHITE, 0.24, 1.0, seed=25), 'fore'), P_('cuff_blue', cuff_blue, (-0.42, 0.34, -0.06), (0.42, 0.56, 0.18), 0.0022, enamel(BLUE, 0.22, 1.0, seed=26), 'fore'), P_('cuff_ring', cuff_ring, (-0.42, 0.40, -0.02), (0.42, 0.58, 0.16), 0.0016, enamel(WHITE, 0.24, 1.0, seed=27), 'fore'), P_('cuff_lamp', cuff_lamp, (-0.42, 0.40, -0.02), (0.42, 0.58, 0.16), 0.0014, lamp(CUFF_N), 'fore'), P_('wrist', wrist, (-0.40, 0.34, 0.0), (0.40, 0.52, 0.18), 0.0024, rubber(), 'wrist'),
    P_('fist_blue', fist_blue, (0.20, 0.27, 0.03), (0.48, 0.52, 0.26), 0.0024, enamel(BLUE, 0.22, 1.0, seed=28), 'hand'), P_('fist_white', fist_white, (0.20, 0.24, 0.03), (0.48, 0.52, 0.26), 0.0020, enamel(WHITE, 0.24, 1.0, seed=29), 'hand'), P_('open_white', open_white, (-0.50, 0.27, 0.03), (-0.20, 0.52, 0.28), 0.0019, enamel(WHITE, 0.24, 1.0, seed=30), 'hand'), P_('open_blue', open_blue, (-0.50, 0.27, 0.03), (-0.20, 0.52, 0.28), 0.0019, enamel(BLUE, 0.22, 1.0, seed=31), 'hand'), P_('open_glow', open_glow, (-0.50, 0.27, 0.03), (-0.20, 0.52, 0.28), 0.0014, paint_glow, 'hand')]


def eyeball(s=1, rings=36, round_=96):
    a = np.linspace(0, 2 * np.pi, round_, endpoint=False); way = np.stack([np.cos(a), np.sin(a)], 1); far = np.full(round_, 0.02); Q = lambda xy: np.stack([xy[:, 0], xy[:, 1], np.zeros(len(xy))], 1).astype(F) @ EYE_T.T + EYE
    def edge(xy): q = Q(xy); return np.maximum(eye_hole(q)[0], SEAM + 0.004 - q[:, 1])
    for _ in range(40): far = np.clip(far + np.clip(0.0080 - edge(way * far[:, None]), -0.02, 0.02) * 0.6, 0.01, 0.100)
    k = np.linspace(0, 1, rings) ** 0.85; xy = (way[None] * (far[None] * k[:, None])[..., None]).reshape(-1, 2); z = EYE_R[2] * np.sqrt(np.clip(1 - (xy[:, 0] / EYE_R[0]) ** 2 - (xy[:, 1] / EYE_R[1]) ** 2, 0.02, 1)); q = np.stack([xy[:, 0], xy[:, 1], z], 1).astype(F); n = q / EYE_R ** 2; n /= length(n)[:, None]
    i = (np.arange(rings - 1)[:, None] * round_ + np.arange(round_)[None]).ravel(); j = (np.arange(rings - 1)[:, None] * round_ + (np.arange(round_)[None] + 1) % round_).ravel(); t = np.vstack([np.stack([i, j + round_, j], 1), np.stack([i, i + round_, j + round_], 1)]); p = q @ EYE_T.T + EYE; n = n @ EYE_T.T
    if s < 0: p = p * V(-1, 1, 1); n = n * V(-1, 1, 1); t = t[:, ::-1]
    return p.astype(F), t, n.astype(F), xy * [s, 1] + [s * 0.016, 0.004]
def eye_paint(x, y):
    """Blue, with a light of its own in the lower half."""
    N = len(x); r = np.hypot(x, y); c = np.tile(C('#FFFFFF'), (N, 1)); c = lay(c, C('#AFC6DE'), 0.7 * ss(0.040, 0.075, y)); R = 0.0530; i = lay(np.tile(C('#0B5FA8'), (N, 1)), C('#19B8F2'), ss(0.004, -0.040, y) * ss(0.016, 0.034, r)); i = lay(i, C('#062A55'), ss(0.0, 0.042, y)); i = lay(i, C('#8FF0FF'), 0.8 * np.exp(-((x - 0.017) ** 2 + (y + 0.033) ** 2) / 0.0075 ** 2)); i = lay(i, C('#020305'), ss(0.0290, 0.0277, r)); i = lay(i, C('#050A12'), ss(R - 0.0050, R - 0.0032, r)); c = lay(c, i, ss(R + 0.0007, R - 0.0007, r))
    for a, b, s in ((-0.022, 0.021, 0.0140), (0.023, 0.028, 0.0080)): c = lay(c, C('#FFFFFF'), ss(s + 0.0006, s - 0.0006, np.hypot(x - a, (y - b) * 0.95)))
    return c


# ---- bones and faces -----------------------------------------------------------------------------------------------------------------
AT = {**{k: v for k, v in J.items()}, **{k[:-1] + 'R': v * V(-1, 1, 1) for k, v in J.items() if k.endswith('L')}}
SHAPES = ['blink', 'half', 'squint', 'talk', 'smile', 'oh', 'tongue', 'brow_up', 'brow_down']; SIZE = dict(head=1.0, body=1.0)


def boned(p, **w):
    from kit import I
    r = np.zeros((len(p), 21), F)
    for k, v in w.items(): r[:, I[k]] = v
    return r
def follow(bone):
    """Metal does not bend: nearly every part hangs on one bone. Rubber and cloth lie between two of them."""
    chest = dict(hips=0.15, spine=0.35, chest=0.50)
    def one(m, side):
        a = ss(-0.012, 0.034, (m - J['armL']) @ ARM); e = ss(-0.018, 0.018, (m - J['foreL']) @ unit(ARM + FORE)); w = ss(-0.024, 0.002, (m - J['handL']) @ FORE); k = ss(0.026, -0.020, m[:, 1] - J['shinL'][1]); n = ss(0.030, -0.018, m[:, 1] - J['footL'][1]); f = m - V(0.112, 0, -0.004); t = ss(0.062, 0.100, f[:, 0] * math.sin(0.16) + f[:, 2] * math.cos(0.16)); h = ss(0.350, 0.262, m[:, 1]) * 0.90
        return {'pad': {'arm' + side: 0.62, 'shoulder' + side: 0.38}, 'upper_arm': {'shoulder' + side: 1 - a, 'arm' + side: a * (1 - e), 'fore' + side: a * e}, 'arm': {'arm' + side: 1.0}, 'fore': {'fore' + side: 1.0}, 'wrist': {'fore' + side: 1 - w, 'hand' + side: w}, 'hand': {'hand' + side: 1.0},
                'thigh': {'thigh' + side: 1 - k, 'shin' + side: k}, 'shin': {'shin' + side: 1.0}, 'ankle': {'shin' + side: 1 - n, 'foot' + side: n}, 'foot': {'foot' + side: 1 - t, 'toes' + side: t}, 'shorts': {'hips': 1 - h, 'thigh' + side: h}}[bone]
    def go(p):
        if bone == 'chest': return boned(p, **chest)
        if bone in ('head', 'hips'): return boned(p, **{bone: 1.0})
        if bone == 'neck': h = ss(0.600, 0.660, p[:, 1]); return boned(p, chest=(1 - h) * 0.5, neck=(1 - h) * 0.5 + h * 0.3, head=h * 0.7)
        m = mir(p); r = np.zeros((len(p), 21), F)
        for side, on in (('L', p[:, 0] >= 0), ('R', p[:, 0] < 0)):
            if on.any(): r[on] = boned(m[on], **one(m[on], side))
        if bone == 'shorts': g = ss(0.030, 0.0, m[:, 0])[:, None] * 0.75; r = r * (1 - g) + boned(p, hips=1.0) * g
        return r
    return go


# His mouth is a door: when he talks the lower half of his face slides up behind the teeth, all of a piece.
def shut(p, k, deep=1.0):
    """The rim of the mouth and the plate below it come up by k of the opening; the plate itself is stiff and slides over the chin."""
    u = np.abs(p[:, 0]); top, _ = grin(p); y = p[:, 1]; floor = MY - 0.101; up = np.clip(top - np.maximum(y, floor), 0, 1); t = np.clip((floor - y) / 0.040, 0, 1); side = 1 - ss(MW - 0.030, MW + 0.060, u); r = p.copy(); r[:, 1] += (k * up * (1 - 0.92 * t * t * (3 - 2 * t)) * side * ss(0.06, 0.15, p[:, 2])).astype(F); return r
def lips(p, wide=0.0, up=0.0):
    m = mir(p); r = p.copy(); y = p[:, 1]; k = np.exp(-((y - 0.728) / 0.078) ** 4) * ss(0.05, 0.13, p[:, 2]); u = np.exp(-(np.maximum(m[:, 0] - MW, 0) / 0.042) ** 2); r[:, 0] += p[:, 0] * F(wide) * k * u; c = np.exp(-((m[:, 0] - MW) / 0.040) ** 2 - ((y - MY) / 0.034) ** 2) * ss(0.05, 0.12, p[:, 2]); r[:, 1] += F(up) * c; return r.astype(F)
def staying(go):
    from odd_make import slide
    return lambda p: slide(p, go(p) - p, skull)
FACE = dict(talk=staying(lambda p: shut(p, 0.70)), smile=staying(lambda p: lips(p, 0.05, 0.008)), oh=staying(lambda p: lips(shut(p, 0.20), -0.30, -0.006)))


def eye_edge(q): return np.maximum(eye_hole(q)[0], SEAM + 0.004 - q[:, 1])
def lid_paint(p, n, f):
    """Lids of brushed metal, painted like his face, with a dark line of rubber along the edge that comes down last."""
    m = mir(p); q = (m - EYE) @ EYE_T; h = eye_hole(m)[0]; g = noise(np.stack([q[:, 0] * 6, q[:, 1] * 260, q[:, 0] * 0], 1).astype(F), 1.0, 3); c = np.tile(C('#B4B2B4'), (len(p), 1)) * (1 + 0.07 * g)[:, None]; low = np.maximum(-0.004 - 0.082 * np.sqrt(np.clip(1 - (q[:, 0] / 0.075) ** 2, 0, 1)), -0.0520); d = q[:, 1] - low; e = ss(0.0130, 0.0100, d) * ss(0.080, 0.064, np.abs(q[:, 0])); return lay(c, C('#101116'), e), (0.40 + 0.05 * g + 0.1 * e).astype(F), (0.25 * (1 - e)).astype(F), None
def scratched(p): return F(0.000030) * noise(p, 0.0030, 6) + F(0.00010) * noise(p, 0.026, 9)
def orange_peel(p): return F(0.000022) * noise(p, 0.0042, 4) + F(0.00008) * noise(p, 0.030, 2)


# how many triangles each part keeps, and which of the two sheets it is painted on; what is not in this list keeps 700
TRIS = dict(forehead=5200, jaw=5200, core=1800, nose=900, brows=900, teeth=1300, tongue=1000, head_rivets=1700, cap=4200, brim=1700, corners=900, strips=700, cap_screws=2600, badge=900, cactus=1600, ear_dark=1000, ear_ring=1700, ear_well=700, ear_lamp=700,
    torso=2800, torso_screws=1100, big_screws=1500, collar=700, neck=700, drop_rim=700, drop=1000, arm_ring=1100, shorts=3200, belt=700, buckle=800, buckle_lamp=300, thigh=1300, knee=1200, knee_lamp=400, shin=1500, shin_disc=600, shin_screws=700, ankle=800, sole=1700, upper=1900, lash=700, label=500, bands=1100, shoe_ring=900, shoe_lamp=400, shoe_rivets=400,
    pad=1300, pad_rivets=500, upper_arm=1300, sleeve=800, elbow=1000, elbow_screws=800, cuff_white=1100, cuff_blue=900, cuff_ring=900, cuff_lamp=400, wrist=800, fist_blue=1700, fist_white=2000, open_white=2200, open_blue=1600, open_glow=1700)
def pieces():
    from kit import Piece
    from odd_make import Eye2, hidden
    M = sys.modules[__name__]; L = []; mouth = dict(FACE); up = lambda a, b: (lambda p: p + np.stack([np.zeros(len(p)), a + (b - a) * np.clip(np.abs(p[:, 0]) / 0.19, 0, 1), np.zeros(len(p))], 1).astype(F))
    shapes = dict(jaw=mouth, teeth=dict(oh=FACE['oh'], smile=FACE['smile']), tongue=dict(talk=lambda p: (p - V(0, 0.690, 0.08)) * V(0.95, 0.44, 0.66) + V(0, 0.722, 0.070), oh=lambda p: (p - V(0, 0.69, 0.08)) * V(0.70, 0.9, 0.85) + V(0, 0.695, 0.075), tongue=lambda p: p + np.stack([np.zeros(len(p)), -0.040 * ss(0.13, 0.21, p[:, 2]) - 0.002, 0.062 * ss(0.03, 0.18, p[:, 2])], 1).astype(F)), brows=dict(brow_up=up(0.012, 0.007), brow_down=up(-0.011, 0.003), smile=up(0.004, 0.003)))
    care = {'jaw': lambda p: np.clip(0.75 * ss(0.10, 0.16, p[:, 2]) * ss(MW + 0.05, MW + 0.01, np.abs(p[:, 0])) + 0.1, 0, 0.85), 'forehead': lambda p: np.clip(0.6 * ss(0.10, 0.16, p[:, 2]) + 0.1, 0, 0.7)}
    dense = dict(drop=2.4, drop_rim=1.2, cactus=1.5, torso=1.25, forehead=1.25, jaw=1.35, shorts=1.1, core=0.5, neck=0.6, thigh=0.6, ankle=0.6, upper_arm=0.7, ear_dark=0.7)
    for q in PARTS: n = q['name']; h = q['bone'] == 'head'; L.append(Piece(n, q['f'], (q['lo'], q['hi']), q['h'], int(TRIS.get(n, 700) * 0.74), q['paint'], scratched if n in ('forehead', 'jaw') else orange_peel, follow(q['bone']), shapes.get(n), sheet='head' if h else 'body', cares=care.get(n), eps=0.0006, dense=dense.get(n, 1.0))); L[-1].tag = q['bone']; L[-1].over = skull if n == 'jaw' else None
    hidden(L, lambda o: o.tag, never=('jaw', 'teeth', 'tongue', 'core', 'brows'))
    for side in (1, -1): L.append(Eye2(M, side, *EYES[:2]).lid(thick=0.0026)); L[-1].paint = lid_paint; L[-1].sheet = 'head'
    return L
EYES = ((0.016, 0.004), 0.0080, 0.06)            # where the iris sits in its eye, how far the eye goes on behind the lids, how wet it is
NOTES = dict(tongue_out=False, head=[0.335, 0.30, 0.285], tummy=[0.215, 0.30, 0.180])			# how wide he is where a fist may come too near (FriendPose)
