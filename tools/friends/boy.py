"""A small boy with a large head, in clay: skull, ears, nose, mouth, neck, shirt, arms, fists, shorts, legs, socks and shoes. What makes one of them himself is in friends.py; the hair is in hair.py, the eyes, lids and brows are in face.py.
Metres, y up, +z is where he looks, his left hand is at +x. He stands the way the people of assets/people stand in their files (arms half down, forearms a little forward), because the recorded movements turn the bones from there."""
from kit import *

EY = 0.875					# as high as the eyes
AT = dict(hips=(0, 0.402, 0.002), spine=(0, 0.432, -0.008), chest=(0, 0.480, -0.010), neck=(0, 0.655, -0.004), head=(0, 0.705, 0.004), shoulderL=(0.012, 0.622, 0.006), armL=(0.096, 0.613, 0.0), thighL=(0.058, 0.394, 0.0))
def _go(a, d, l): d = np.array(d, float); return tuple(np.array(AT[a]) + d / np.linalg.norm(d) * l)
AT['foreL'] = _go('armL', (0.172, -0.190, 0.008), 0.128); AT['handL'] = _go('foreL', (0.1286, -0.1224, 0.1825), 0.102); AT['shinL'] = _go('thighL', (0.0376, -0.4180, 0.0331), 0.155); AT['footL'] = _go('shinL', (0.0352, -0.4672, -0.0238), 0.149); AT['toesL'] = tuple(np.array(AT['footL']) + (-0.001, -0.047, 0.072))
for b in list(AT):
    if b.endswith('L'): AT[b[:-1] + 'R'] = (-AT[b][0], AT[b][1], AT[b][2])
J = {b: V(*AT[b]) for b in AT}
FWD = V(0.1286, -0.1224, 0.1825) / F(np.linalg.norm((0.1286, -0.1224, 0.1825)))		# where the left forearm points
BACK = V(0.55, 0.80, 0.15); BACK = BACK - FWD * F(BACK @ FWD); BACK /= F(np.linalg.norm(BACK)); THUMB = np.cross(FWD, BACK).astype(F)
HAND = np.stack([THUMB, BACK, FWD], 1).astype(F)		# p @ HAND: thumb side, back of the hand, fingers


def loft(p, rows, k=0.0):
    """Something round about an upright line: rows of y, half width, half depth, middle z, from below upwards."""
    r = curve([tuple(q) for q in rows], 6).astype(float); y = p[:, 1]; Y = r[:, 0]; a = np.interp(y, Y, r[:, 1]).astype(F); b = np.interp(y, Y, r[:, 2]).astype(F); c = np.interp(y, Y, r[:, 3]).astype(F); mid = (Y[1:] + Y[:-1]) / 2; ga = np.interp(y, mid, np.diff(r[:, 1]) / np.maximum(np.diff(Y), 1e-5)).astype(F); x, z = p[:, 0], p[:, 2] - c
    q = np.sqrt((x / a) ** 2 + (z / b) ** 2) + F(1e-6); gx = x / (a * a) / q; gz = z / (b * b) / q; g = np.sqrt(gx * gx + gz * gz); gy = q * ga / a; d = (q - 1) / np.sqrt(np.maximum(g * g + gy * gy, 1e-6)); d = np.maximum(d, -np.minimum(a, b)); return inside(d, np.abs(y - F((Y[0] + Y[-1]) / 2)) - F((Y[-1] - Y[0]) / 2), k)
def along(p, a, b):
    """How far along a line from a to b (0..1 and beyond), and how far from it."""
    a, b = V(*a), V(*b); d = b - a; t = ((p - a) @ d) / F(d @ d); return t, length(p - a - t[:, None] * d)


# ---- the head ----------------------------------------------------------------------------------------------------------------------
class Head:
    """cheek: how round the cheeks are. eyes: [(x, y, tilt)], his right one first. The rest is set by friends.py."""
    def __init__(s, cheek=1.0, jaw=1.0, mouth=None, nose=1.0, scrunch=0.0, ear=1.0): s.cheek = cheek; s.jaw = jaw; s.mouth = mouth; s.nose = nose; s.scrunch = scrunch; s.ear = ear; s.eyes = []; s.dents = []
    def skull(s, p):
        """Full and a little square: wide in the cheeks, a high forehead, a small chin."""
        x, y, z = p[:, 0], p[:, 1] - F(EY), p[:, 2]; bump = lambda at, w: np.exp(-((y - F(at)) / F(w)) ** 2)
        a = F(0.176) + F(0.018 * s.cheek) * bump(-0.085, 0.060) + F(0.006) * bump(0.08, 0.07); f = F(0.166) + F(0.012 * s.cheek) * bump(-0.080, 0.050) + F(0.008) * bump(0.10, 0.06) + F(0.012 * s.jaw) * bump(-0.140, 0.035); b = F(0.150) + F(0.040) * ss(-0.10, 0.06, y); c = np.where(z > 0, f, b); low = ss(0.034, -0.050, y); n = F(2.32) + F(0.26 * s.jaw) * low; k = F(0.206) + F(0.013) * low; u, v, w = np.abs(x) / a, np.abs(y - F(0.034)) / k, np.abs(z) / c
        q = (u ** n + v ** n + w ** n); m = q ** (1 / n); e = np.maximum(m, F(1e-4)) ** (1 - n); g = np.sqrt((u ** (n - 1) * e / a) ** 2 + (v ** (n - 1) * e / k) ** 2 + (w ** (n - 1) * e / c) ** 2); return (m - 1) / np.maximum(g, F(3.0))
    def front(s, x, y, start=0.30):
        """Where the face is (z) at this place, seen from the front; y from the eyes."""
        x = np.asarray(x, F).ravel(); y = np.asarray(y, F).ravel(); z = np.full(len(x), start, F)
        for _ in range(40): d = s.skull(np.stack([x, y + F(EY), z], 1)); z = z - np.clip(d, -0.03, 0.03) * F(0.9)
        return z
    def out(s, x, y):
        """Which way is out there."""
        z = s.front(x, y); p = np.stack([np.asarray(x, F).ravel(), np.asarray(y, F).ravel() + F(EY), z], 1); return p, gradient(s.skull, p, 0.004)
    # -- ears
    def ear_axes(s): a = math.radians(38); return np.stack([V(math.cos(a), 0.10, -math.sin(a)), V(-0.10, 1, 0.05), V(math.sin(a), 0, math.cos(a))], 1).astype(F)
    def ear_at(s, p): q = (np.abs(p[:, 0:1]) * V(1, 0, 0) + p * V(0, 1, 1) - V(0.212, EY - 0.046, -0.012)) @ s.ear_axes(); return q / F(s.ear)
    def ears(s, q):
        d = egg(q, (0.0, 0.0, -0.004), (0.055, 0.061, 0.017)); r = np.hypot(q[:, 0] / 0.045, (q[:, 1]) / 0.051); rim = np.hypot((r - 1) * 0.046, q[:, 2] - 0.007) - F(0.0105); d = both(d, rim, 0.010); d = cut(d, egg(q, (0.000, 0.004, 0.014), (0.036, 0.041, 0.0165)), 0.006)
        x, y = q[:, 0], q[:, 1]; f, _ = stroke(x, y, [(0.006, 0.030, 0.004), (0.017, 0.012, 0.0055), (0.014, -0.008, 0.006), (0.000, -0.022, 0.005), (-0.014, -0.025, 0.004)], n=5); d = both(d, np.hypot(np.maximum(f, 0), q[:, 2] - 0.002) - F(0.0055), 0.006); d = both(d, egg(q, (-0.030, -0.006, 0.010), (0.010, 0.013, 0.012)), 0.010); return both(d, egg(q, (-0.012, -0.050, 0.002), (0.026, 0.017, 0.014)), 0.018) * F(s.ear)
    # -- the middle of the face
    def snout(s, p):
        q = p - V(0, EY, 0); k = F(s.nose); z = F(s.tip); a = np.abs(q[:, 0:1]) * V(1, 0, 0) + q * V(0, 1, 1); d = egg(q, (0, -0.043, z + 0.004), (0.0250 * k, 0.0200 * k, 0.022)); d = both(d, egg(a, (0.0205 * k, -0.0495, z - 0.002), (0.0135 * k, 0.0125 * k, 0.017)), 0.010); return both(d, egg(q, (0, -0.027, z - 0.014), (0.011, 0.016, 0.010)), 0.018)
    def form(s, p):
        q = p - V(0, EY, 0); d = s.skull(p); n = np.flatnonzero(d < 0.14)
        if len(n) == 0: return d
        e = d[n]; w = p[n]; r = q[n]; e = both(e, s.ears(s.ear_at(w)), 0.016); e = both(e, s.snout(w), 0.016); e = both(e, both(rod(w, (0, 0.62, -0.006), (0, 0.76, 0.0), 0.044, 0.050), egg(w, (0, 0.636, 0.002), (0.076, 0.028, 0.064)), 0.020), 0.03); x, y, z = r[:, 0], r[:, 1], r[:, 2]; face = ss(0.04, 0.08, z)
        for (g, much, wide, *soft) in s.dents:			# wrinkles and corners pressed in with a round tool; soft: which part of it at each end runs out
            f, a = stroke(x, y, g, n=6); e = e + face * F(much) * np.exp(-(np.maximum(f, 0) / wide) ** 2) * ss(0, soft[0] if soft else 0.12, a) * ss(1, 1 - (soft[0] if soft else 0.12), a)
        for eye in s.eyes: e = eye.socket(w, e)
        e = cut(e, egg(np.abs(r[:, 0:1]) * V(1, 0, 0) + r * V(0, 1, 1), (0.0125 * s.nose, -0.0565, s.tip + 0.004), (0.0062, 0.0042, 0.012)), 0.004)
        if s.mouth is not None: e = s.mouth.cut(w, e)
        d = d.copy(); d[n] = e; return d
    def ready(s): s.tip = float(s.front([0.0], [-0.043])[0]) + 0.010; return s


# ---- mouths -------------------------------------------------------------------------------------------------------------------------
class Grin:
    """An open mouth. edge: its outline, seen from the front, x and y from the eyes."""
    def __init__(s, head, edge, deep=0.05, lip=0.0016): s.head = head; s.edge = np.array(edge, float); s.deep = deep; s.lip = lip; s.lo = s.edge.min(0); s.hi = s.edge.max(0); s.mid = (s.lo + s.hi) / 2; s.half = (s.hi - s.lo) / 2
    def far(s, x, y): return poly(x, y, s.edge)
    def cut(s, p, d):
        x, y, z = p[:, 0], p[:, 1] - F(EY), p[:, 2]; n = np.flatnonzero((z > 0.02) & (np.abs(x - s.mid[0]) < s.half[0] + 0.03) & (np.abs(y - s.mid[1]) < s.half[1] + 0.03))
        if len(n) == 0: return d
        x, y, z, e = x[n], y[n], z[n], d[n]; f = s.far(x, y); e = e - F(s.lip) * np.exp(-(np.maximum(f - 0.002, 0) / 0.005) ** 2) * ss(0.05, 0.09, z); hole = np.maximum(f, F(0.09) - z); bag = egg(p[n] - V(0, EY, 0), (s.mid[0], s.mid[1] - 0.004, 0.090), (s.half[0] * 0.98, s.half[1] * 1.15 + 0.004, s.deep)); bag = np.maximum(bag, s.head.skull(p[n]) + F(0.013)); d = d.copy(); d[n] = cut(e, both(hole, bag, 0.005), 0.0035); return d


# ---- cloth ------------------------------------------------------------------------------------------------------------------------------
def crease(p, lines, much, wide, front=1):
    """Folds drawn on the front (1) or the back (-1): a valley with a soft hill on either side."""
    r = np.zeros(len(p), F); z = p[:, 2] * front; x, y = p[:, 0], p[:, 1]; m = ss(-0.01, 0.03, z)
    if not (m > 0).any(): return r
    for l in lines: f, a = stroke(x, y, l[0], n=5, w=0.0); k = l[1] if len(l) > 1 else 1.0; e = ss(0, 0.25, a) * ss(1, 0.6, a) * F(k); u = f / F(wide * (l[2] if len(l) > 2 else 1.0)); r += e * (np.exp(-u * u) - F(0.55) * np.exp(-((u - 1.7) / 0.9) ** 2))
    return r * m * F(much)
def both_sides(lines): return lines + [([(-x, y) for x, y in l[0]], *l[1:]) for l in lines]


SHIRT = [(0.395, 0.146, 0.114, 0.008), (0.415, 0.1465, 0.1145, 0.008), (0.45, 0.141, 0.111, 0.008), (0.50, 0.131, 0.105, 0.006), (0.55, 0.121, 0.097, 0.002), (0.60, 0.110, 0.088, -0.003), (0.632, 0.097, 0.078, -0.004), (0.652, 0.081, 0.068, -0.004), (0.668, 0.068, 0.062, -0.003), (0.690, 0.060, 0.058, -0.002), (0.72, 0.054, 0.054, -0.002)]
HEM = 0.408
FOLDS = both_sides([([(0.112, 0.575), (0.090, 0.545), (0.050, 0.524)], 1.0), ([(0.118, 0.555), (0.100, 0.515), (0.064, 0.488), (0.024, 0.476)], 1.0), ([(0.128, 0.505), (0.104, 0.468), (0.064, 0.446)], 0.8), ([(0.080, 0.632), (0.076, 0.604), (0.062, 0.580)], 0.7)]) + [([(-0.120, 0.462), (-0.060, 0.434), (0.020, 0.426), (0.085, 0.442)], 0.9, 1.3), ([(0.130, 0.480), (0.074, 0.442), (0.012, 0.418)], 0.7, 1.2)]
SLEEVE = (tuple(J['armL'] + (J['foreL'] - J['armL']) * F(-0.30)), tuple(J['armL'] + (J['foreL'] - J['armL']) * F(0.66)))


class Shirt:
    def __init__(s, folds=FOLDS, much=0.0042, wide=1.0): s.folds = folds; s.much = much; s.wide = wide
    def sleeve(s, a):
        """a: a place with x made positive. Round about the joint of the shoulder, so that it stays where it is when the arm goes up or down."""
        t, r = along(a, *SLEEVE); L = F(np.linalg.norm(np.subtract(SLEEVE[1], SLEEVE[0]))); t0 = F(0.30 / 0.96); out = np.maximum(t0 - t, 0) * L; d = np.hypot(r, out) - (F(0.0375) + F(0.0205) * ss(0.30, 0.90, t)) - F(0.0022) * np.sin(t * 17 + 2.2 * noise(a, 0.05, 7)) * ss(0.42, 0.6, t) * ss(1.0, 0.75, t); d = inside(d, (t - 1) * L, 0.006); hole = np.maximum(r - F(0.0525), (0.80 - t) * L); return cut(d, hole, 0.003)
    def body(s, p):
        d = loft(p, SHIRT if s.wide == 1.0 else [(y, a * s.wide, b * s.wide, c) for y, a, b, c in SHIRT]); d = d + crease(p, s.folds, s.much, 0.0085, 1) + crease(p, s.folds, s.much * 0.8, 0.0095, -1) + F(0.0016) * noise(p * V(1.6, 0.6, 1.6), 0.10, 21); return d
    def form(s, p):
        a = p * V(0, 1, 1) + np.abs(p[:, 0:1]) * V(1, 0, 0); d = s.body(p); y = p[:, 1]; d = both(d, s.sleeve(a), 0.034); t = s.throat(p); ring = np.hypot(np.maximum(np.abs(d + F(0.0010)) - F(0.0022), 0), np.maximum(np.abs(t - F(0.0060)) - F(0.0044), 0)) - F(0.0030); d = cut(d, np.maximum(t, F(0.610) - y), 0.002); d = np.where(y > 0.59, both(d, ring, 0.0012), d); d = np.maximum(d, F(HEM) + F(0.004) * np.sin(p[:, 0] * 30) - y); d = np.where(y < HEM + 0.03, cut(d, np.maximum(loft(p, SHIRT) + F(0.0085), y - F(HEM + 0.018)), 0.003), d); return d
    def bump(s, p):
        """Knitted, with a double seam at the hems."""
        a = p * V(0, 1, 1) + np.abs(p[:, 0:1]) * V(1, 0, 0); t, _ = along(a, *SLEEVE); y = p[:, 1]; u = np.arctan2(p[:, 0], p[:, 2]) * F(0.125); arm = p[:, 0] ** 2 > 0.115 ** 2; L = F(0.13); h = F(0.00016) * np.sin(u * F(2 * np.pi / 0.0030)) * np.where(arm, 0, 1) + F(0.00022) * noise(p, 0.0032, 5); g = lambda v, at, w=0.0011: np.exp(-((v - at) / w) ** 2)
        seam = (g(y, HEM + 0.0135) + g(y, HEM + 0.0175)) * np.where(arm, 0, 1) + (g(t * L, 0.868 * L) + g(t * L, 0.900 * L)) * np.where(arm, 1, 0); return h - F(0.0007) * seam.astype(F)
    def seams(s, p): a = p * V(0, 1, 1) + np.abs(p[:, 0:1]) * V(1, 0, 0); t, _ = along(a, *SLEEVE); arm = p[:, 0] ** 2 > 0.115 ** 2; L = 0.13; y = p[:, 1]; k = np.where(arm, np.minimum(np.abs(t - 0.868), np.abs(t - 0.900)) * L, np.minimum(np.abs(y - HEM - 0.0135), np.abs(y - HEM - 0.0175))); return ss(0.0014, 0.0004, k)
    def edge(s):
        """The edge of the hole for the neck: low in front, high at the sides. For every direction from the neck: where it is (outwards, up), and which way the shirt goes up there."""
        if getattr(s, 'neck', None) is None:
            f = np.linspace(-np.pi, np.pi, 97); c = np.clip(np.cos(f), 0, 1); y = 0.6560 - 0.0300 * c ** 1.7 - 0.004 * np.clip(-np.cos(f), 0, 1); far = []
            for up in (0.0, 0.004):
                lo, hi = np.full(97, 0.02), np.full(97, 0.17)
                for _ in range(18): r = (lo + hi) / 2; p = np.stack([r * np.sin(f), y + up, r * np.cos(f)], 1).astype(F); d = both(loft(p, SHIRT), s.sleeve(p * V(0, 1, 1) + np.abs(p[:, 0:1]) * V(1, 0, 0)), 0.034); lo, hi = np.where(d < 0, r, lo), np.where(d < 0, hi, r)
                far.append((lo + hi) / 2)
            g = np.stack([far[1] - far[0], np.full(97, 0.004)], 1); g /= np.linalg.norm(g, axis=1)[:, None]; k = np.ones(9) / 9; smooth = lambda v: np.convolve(np.r_[v[-5:-1], v, v[1:5]], k, 'valid'); s.neck = (f, smooth(far[0]), y, smooth(g[:, 0]), smooth(g[:, 1]))
        return s.neck
    def throat(s, p):
        """How far from the edge of the hole for the neck a place is, along the cloth; below nothing: in the hole."""
        f, r, y, a, b = s.edge(); q = np.arctan2(p[:, 0], p[:, 2]); g = lambda v: np.interp(q, f, v).astype(F); return -((np.hypot(p[:, 0], p[:, 2]) - g(r)) * g(a) + (p[:, 1] - g(y)) * g(b))
    def collar(s, p): return ss(0.0150, 0.0138, s.throat(p)) * (p[:, 1] > 0.58)


def shirt_bones(p):
    """The shirt goes with the back, and its sleeves with the arms. The armpit is at (0.125, 0.504): what lies outside of a line through it belongs to the arm."""
    w = np.zeros((len(p), 21), F); y = p[:, 1]; a = ss(0.415, 0.465, y); b = ss(0.47, 0.55, y); w[:, 0] = 1 - a; w[:, 1] = a * (1 - b); w[:, 2] = a * b; x = np.abs(p[:, 0]); d = (x - F(0.125)) * F(0.94) + (y - F(0.504)) * F(0.335); r = F(0.012) + F(0.22) * np.maximum(y - F(0.504), 0); m = ss(-1, 1, d / r); up = ss(0.66, 0.70, y) * 0.5; w[:, 2] *= 1 - up; w[:, 3] = up; k = ss(0.035, 0.08, x) * ss(0.57, 0.62, y) * (1 - m) * 0.6
    for i, side in enumerate('LR'): on = p[:, 0] > 0 if side == 'L' else p[:, 0] <= 0; w[on, I['arm' + side]] = m[on]; w[on, I['shoulder' + side]] = k[on]
    rest = 1 - m - k; w[:, [0, 1, 2, 3]] *= rest[:, None]; return w


# ---- arms and fists --------------------------------------------------------------------------------------------------------------------------
FIST = 1.20
def fist(p):
    """His left hand, half shut round something thin (0.012 m): thumb side, back, fingers."""
    q = (p - J['handL']) @ HAND / F(FIST); d = box(q, (0.002, -0.001, 0.030), (0.036, 0.023, 0.032), 0.021)
    for i in range(4):
        x = 0.0300 - 0.0200 * i; r = (0.0128, 0.0134, 0.0130, 0.0116)[i]; o = (0.000, 0.004, 0.002, -0.004)[i]; f = rope(q, [(x, 0.011, 0.050 + o, r), (x * 0.98, 0.004, 0.073 + o, r), (x * 0.95, -0.020, 0.078 + o, r * 0.98), (x * 0.93, -0.036, 0.062 + o, r * 0.95), (x * 0.93, -0.034, 0.044 + o, r * 0.88)], 5); d = both(d, f, 0.0045)
    d = both(d, rope(q, [(0.026, -0.006, 0.008, 0.0165), (0.045, -0.010, 0.026, 0.0150), (0.046, -0.022, 0.050, 0.0135), (0.034, -0.034, 0.066, 0.0122)], 6), 0.008); return d * F(FIST)
def arm(p):
    d = rope(p, [(*(J['armL'] + (J['foreL'] - J['armL']) * F(0.2)), 0.034), (*J['foreL'], 0.0335), (*(J['foreL'] + FWD * F(0.05)), 0.0335), (*(J['handL'] - FWD * F(0.004)), 0.0285), (*(J['handL'] + FWD * F(0.02)), 0.029)], 7); d = both(d, fist(p), 0.016); q = (p - J['handL']) @ HAND; f, _ = stroke(q[:, 0], q[:, 2], [(-0.030, 0.0), (0.0, -0.004), (0.030, 0.0)], n=4, w=0.0); return d + F(0.0022) * np.exp(-(f / 0.004) ** 2) * ss(0.045, 0.02, np.abs(q[:, 1]))
def arm_bones(p):
    w = np.zeros((len(p), 21), F); a, _ = along(p, tuple(J['armL']), tuple(J['foreL'])); b, _ = along(p, tuple(J['foreL']), tuple(J['handL'])); e = ss(-0.03, 0.03, ((p - J['foreL']) @ (FWD + (J['foreL'] - J['armL']) / F(np.linalg.norm(J['foreL'] - J['armL'])))) / 2); h = ss(-0.022, 0.014, (p - J['handL']) @ FWD); w[:, I['armL']] = 1 - e; w[:, I['foreL']] = e * (1 - h); w[:, I['handL']] = e * h; return w
def nails(p):
    """Under 0 where a nail is."""
    q = (p - J['handL']) @ HAND / F(FIST); return np.maximum(egg(q, (0.0315, -0.046, 0.066), (0.0085, 0.0085, 0.0105)), F(-1))


# ---- shorts, legs, socks -----------------------------------------------------------------------------------------------------------------------------
LEG = ((0.060, 0.415, 0.004), (0.0850, 0.256, 0.014))
class Shorts:
    """pockets: 'cargo' (big ones at the sides), 'jeans' (a curved seam and a rivet) or 'patch' (one at his left side)."""
    def __init__(s, pockets='cargo', much=0.0034, long=0.0): s.pockets = pockets; s.much = much; s.leg = (LEG[0], tuple(np.array(LEG[1]) + (0, -long, 0)))
    def tube(s, a, r): t, d = along(a, *s.leg); L = F(np.linalg.norm(np.subtract(s.leg[1], s.leg[0]))); return t, d - (F(0.070 + r) + F(0.013) * np.clip(t, 0, 1.2)), L
    def lines(s): return both_sides([([(0.018, 0.362), (0.055, 0.350), (0.100, 0.362)], 1.0), ([(0.016, 0.350), (0.050, 0.322), (0.085, 0.308)], 0.9), ([(0.030, 0.292), (0.070, 0.284), (0.115, 0.297)], 0.6), ([(0.122, 0.392), (0.112, 0.350), (0.092, 0.318)], 0.7)])
    def solid(s, p, r=0.0):
        a = p * V(0, 1, 1) + np.abs(p[:, 0:1]) * V(1, 0, 0); t, d, L = s.tube(a, r); d = np.maximum(d, (t - 1) * L); d = np.maximum(d, -(a[:, 0] - F(0.004) + F(0.0)) * F(0.98)) if r < 0 else d; hip = loft(p, [(0.325, 0.090 + r, 0.074 + r, 0.004), (0.352, 0.123 + r, 0.096 + r, 0.004), (0.39, 0.1355 + r, 0.104 + r, 0.006), (0.43, 0.1345 + r, 0.103 + r, 0.006), (0.46, 0.129 + r, 0.099 + r, 0.006)]); return d, hip, t, L
    def form(s, p):
        d, hip, t, L = s.solid(p); d = both(d, hip, 0.018); d = d + crease(p, s.lines(), s.much, 0.0075, 1) + crease(p, s.lines(), s.much, 0.0075, -1); a = p * V(0, 1, 1) + np.abs(p[:, 0:1]) * V(1, 0, 0); _, r = along(a, *s.leg); inn = np.maximum(r - F(0.0735), (0.80 - t) * L); d = cut(d, inn, 0.003); f = np.abs(a[:, 0]) < 0.03; d = np.where(f & (p[:, 1] < 0.350) & (p[:, 1] > 0.2), np.maximum(d, F(0.0025) - a[:, 0]), d)
        if s.pockets == 'cargo': d = both(d, s.pocket(a), 0.0022)
        if s.pockets == 'patch': d = both(d, np.where(p[:, 0] > 0, s.pocket(p), F(1.0)), 0.0022)
        return d
    def frame(s, a):
        """Sideways round the leg, up, and out of it: the side pocket's own place."""
        q = a - V(0.073, 0.330, 0.012); ang = np.arctan2(q[:, 2], q[:, 0]); r = np.hypot(q[:, 0], q[:, 2]); return ang * F(0.080), q[:, 1], r
    def pocket(s, a):
        u, v, r = s.frame(a); t, d, L = s.tube(a, 0.0); w = F(0.031); out = d; b = np.maximum(np.maximum(np.abs(u) - w, np.abs(v + 0.004) - F(0.033)), out - F(0.0085)); b = np.maximum(b, -out - F(0.012)); b = b + F(0.0014) * np.exp(-((np.abs(u) - 0.011) / 0.003) ** 2) * (v < 0.010); flap = np.maximum(np.maximum(np.abs(u) - w - F(0.0025), np.abs(v - 0.0225) - F(0.0125) - F(0.004) * (1 - np.abs(u) / 0.035)), out - F(0.0125)); flap = np.maximum(flap, -out - F(0.01)); return np.minimum(b, flap) * F(0.8)
    def bump(s, p):
        a = p * V(0, 1, 1) + np.abs(p[:, 0:1]) * V(1, 0, 0); t, _ = along(a, *s.leg); h = F(0.00022) * np.sin((p[:, 0] + p[:, 1] * 1.0 + p[:, 2]) * F(2 * np.pi / 0.0030)) + F(0.0002) * noise(p, 0.004, 3); return h - F(0.0008) * s.stitch(p)
    def stitch(s, p):
        """Where the thread is, 0..1."""
        a = p * V(0, 1, 1) + np.abs(p[:, 0:1]) * V(1, 0, 0); t, d, L = s.tube(a, 0.0); L = float(L); m = ss(0.0012, 0.0003, np.abs((1 - t) * L - 0.014))
        if s.pockets != 'jeans':
            u, v, r = s.frame(a); q = np.where((a[:, 0] > 0.09) & ((p[:, 0] > 0) | (s.pockets == 'cargo')), 1, 0) * (d > 0.004); m = np.maximum(m, q * ss(0.0011, 0.0003, np.abs(np.maximum(np.abs(u) - 0.0275, np.abs(v + 0.004) - 0.0295)))); m = np.maximum(m, q * ss(0.0011, 0.0003, np.abs(np.maximum(np.abs(u) - 0.030, np.abs(v - 0.0225) - 0.0095))))
        else:
            f, _ = stroke(a[:, 0], a[:, 1], [(0.070, 0.412), (0.078, 0.385), (0.124, 0.372)], n=6, w=0.0); m = np.maximum(m, np.maximum(ss(0.0012, 0.0003, np.abs(f - 0.003)), ss(0.0012, 0.0003, np.abs(f - 0.007))) * (p[:, 2] > 0.0)); m = np.maximum(m, ss(0.0011, 0.0003, np.abs(np.abs(p[:, 0]) - 0.007)) * (p[:, 1] > 0.345) * (p[:, 2] > 0)); side = np.arctan2(a[:, 2] - 0.006, a[:, 0] - 0.07); m = np.maximum(m, ss(0.0011, 0.0003, np.abs(side) * 0.08 - 0.002) * (a[:, 0] > 0.1))
        return m.astype(F)


def shorts_bones(p):
    w = np.zeros((len(p), 21), F); y = p[:, 1]; l = ss(-0.022, 0.022, p[:, 0]); m = ss(0.412, 0.325, y); w[:, 0] = 1 - m; w[:, I['thighL']] = m * l; w[:, I['thighR']] = m * (1 - l); return w
def leg(p):
    k, a = J['shinL'], J['footL']; d = rope(p, [(0.059, 0.39, 0.002, 0.056), (*(k + V(-0.004, 0.060, 0.001)), 0.049), (*k, 0.0435), (*(k + V(0.004, -0.050, -0.004)), 0.0415), (*(a + V(0, 0.040, 0)), 0.0360), (*(a + V(0, -0.02, 0.0)), 0.034)], 6); d = both(d, egg(p, tuple(k + V(0.001, 0.004, 0.026)), (0.024, 0.026, 0.020)), 0.018); return both(d, egg(p, tuple(k + V(0, -0.055, -0.022)), (0.028, 0.040, 0.024)), 0.02)
SOCK = 0.168
def sock(p):
    a = J['footL']; x = p[:, 0] - F(a[0] - 0.002); z = p[:, 2] - F(a[2]); y = p[:, 1]; an = np.arctan2(x, z); r = np.hypot(x, z); rib = F(0.0011) * np.abs(np.sin(an * 17)); d = r - (F(0.0335) + F(0.0100) * ss(0.095, 0.128, y) + rib) + F(0.0016) * np.sin((y - 0.1) * 190) * ss(0.145, 0.12, y); d = inside(d, np.abs(y - F(0.108)) - F(SOCK - 0.108), 0.005); return cut(d, np.maximum(r - F(0.0385), F(SOCK - 0.006) - y), 0.002)
def leg_bones(p):
    w = np.zeros((len(p), 21), F); k = ss(0.026, -0.026, p[:, 1] - J['shinL'][1]); f = ss(0.018, -0.018, p[:, 1] - J['footL'][1] - 0.012); w[:, I['thighL']] = 1 - k; w[:, I['shinL']] = k * (1 - f); w[:, I['footL']] = k * f; return w


# ---- shoes ---------------------------------------------------------------------------------------------------------------------------------------
TOE = math.radians(7)
SHOE = np.array([[math.cos(TOE), 0, -math.sin(TOE)], [0, 1, 0], [math.sin(TOE), 0, math.cos(TOE)]], F).T		# p @ SHOE: sideways, up, ahead
OUTLINE = [(0.000, -0.066), (0.028, -0.058), (0.038, -0.028), (0.041, 0.015), (0.050, 0.062), (0.050, 0.100), (0.036, 0.134), (0.006, 0.149), (-0.026, 0.142), (-0.045, 0.112), (-0.047, 0.070), (-0.038, 0.018), (-0.036, -0.026), (-0.027, -0.057)]
def shoe_at(p): return (p - V(J['footL'][0] - 0.001, 0, J['footL'][2] + 0.002)) @ SHOE
def slant(q):
    """How far along the laces a place is, from the ankle down to the toes, and how high over them."""
    a = V(0, 0.105, 0.030); d = V(0, -0.50, 0.866); r = q - a; return r @ d, r @ V(0, 0.866, 0.50)
class Shoe:
    """high: how far up the collar goes. straps: how many, how wide, from where. sole: how thick."""
    def __init__(s, high=0.118, straps=3, wide=0.0085, first=0.012, step=0.0245, sole=0.031, cap=0.0): s.high = high; s.straps = straps; s.wide = wide; s.first = first; s.step = step; s.sole = sole; s.cap = cap
    def foot(s, q): return poly(q[:, 0], q[:, 2], OUTLINE, 5)
    def lift(s, q): return F(0.013) * ss(0.075, 0.150, q[:, 2]) ** 2
    def upper(s, q, f, r=0.0):
        y = q[:, 1] - s.lift(q); d = egg(q, (0.001, 0.036, 0.084), (0.0495 + r, 0.043 + r, 0.063 + r)); d = both(d, egg(q, (0.000, 0.052, 0.030), (0.0445 + r, 0.060 + r, 0.062 + r)), 0.03); d = both(d, rope(q, [(0, 0.030, -0.022, 0.041 + r), (0, 0.070, -0.014, 0.0425 + r), (0, s.high - 0.006, -0.006, 0.0465 + r)], 5), 0.024); d = inside(d, f + F(0.0035 - r) - F(0.45) * np.maximum(q[:, 1] - F(0.045), 0), 0.010); return np.maximum(d, F(0.018) - y)
    def rim(s, q): return q[:, 1] - F(s.high) - F(0.10) * (q[:, 2] + 0.006) + F(0.012) * np.exp(-((q[:, 2] + 0.045) / 0.02) ** 2) * 0
    def strap(s, q, u, i):
        a, h = slant(q); at = s.first + s.step * i; return np.maximum(np.maximum(np.abs(a - F(at)) - F(s.wide), u - F(0.0052)), np.maximum(-u - 0.004, F(0.050) - q[:, 1]))
    def tongue(s, q): a, h = slant(q); return box(np.stack([q[:, 0], a, h], 1), (0, -0.018, 0.006 + (s.high - 0.118) * 0.4), (0.0245, 0.030, 0.0085), 0.0075)
    def form(s, p):
        q = shoe_at(p); f = s.foot(q); y = q[:, 1] - s.lift(q); so = inside(f - F(0.0042) - F(0.0012) * np.cos(np.clip((y - 0.015) / 0.016, -1, 1) * 3.1), np.abs(y - F(s.sole / 2)) - F(s.sole / 2), 0.007); so = so + F(0.0012) * np.exp(-((y - s.sole * 0.70) / 0.0016) ** 2); u = s.upper(q, f); d = np.maximum(u, s.rim(q)); r = np.hypot(q[:, 0], q[:, 2] + 0.006 - (q[:, 1] - s.high) * 0.12); d = cut(d, np.maximum(r - F(0.0385), F(s.high - 0.040) - q[:, 1]), 0.004); pad = np.hypot(np.hypot(q[:, 0], q[:, 2] + 0.006) - F(0.0430), s.rim(q) + F(0.006)) - F(0.0068); d = both(d, np.maximum(pad, q[:, 2] - F(0.026)), 0.005); d = both(d, s.tongue(q), 0.004); d = both(d, so, 0.0025)
        for i in range(s.straps): d = both(d, inside(u - F(0.0052), np.maximum(np.abs(slant(q)[0] - F(s.first + s.step * i)) - F(s.wide), F(0.046) - q[:, 1] + F(0.10) * np.abs(q[:, 0])), 0.0034), 0.0012)
        if s.cap: d = both(d, inside(u - F(0.0026), np.maximum(F(s.cap) - q[:, 2] + F(0.35) * (q[:, 1] - 0.045), q[:, 1] - F(0.2)), 0.002), 0.0012)
        return d
def shoe_bones(p):
    w = np.zeros((len(p), 21), F); q = shoe_at(p); t = ss(0.050, 0.092, q[:, 2]); s = ss(0.098, 0.140, q[:, 1]) * 0.55; w[:, I['toesL']] = t * (1 - s); w[:, I['footL']] = (1 - t) * (1 - s); w[:, I['shinL']] = s; return w
