"""The little helicopter of New Nibbling: every form and every paint of it, as functions of a place in space. Metres, y up, the nose towards -z, the ground at y = 0.
It is as large as the boxes and balls it replaces, and people sit in it where they always sat. It has two lamps for eyes, a grille that smiles, a duck on the dashboard, and somebody has had a nibble at its tail.
tools/city_heli/make.py turns this into assets/city/helicopter."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..', 'friends'), os.path.join(HERE, '..', 'unplace')]
from kit import *
from turtle import C, lay, unit, mir
from ottobot import lathe, disc, tube, frame, plate, shrink, poly as poly2, screws, rivets, scratches, enamel, steel, rubber


def remember(f):
    """Asked twice about the same places in a row, it answers from memory. (Whoever moves places about has to hand over a copy.)"""
    last = []
    def g(p):
        for q, r in last:
            if q is p: return r
        r = f(p); last.insert(0, (p, r)); del last[2:]; return r
    return g


# ---- the skin -----------------------------------------------------------------------------------------------------------------------
NOSE, NR = V(0, 1.50, -0.62), V(1.20, 1.10, 1.66); THICK = 0.045; FLOOR, BACKWALL = 0.72, -0.36
MAST = V(0, 3.05, 0.0); TAIL = V(0, 1.68, 2.36); TROTOR = V(0.16, 2.30, 6.00)
@remember
def hull(p):
    """The whole outside without any opening: an egg in front, a smaller one behind it, a flat belly, and the hump of the engine."""
    m = mir(p); d = egg(p, NOSE, NR); d = both(d, egg(p, (0, 1.62, 1.05), (0.84, 0.80, 1.60)), 0.45); d = both(d, box(p, (0, 2.26, 0.70), (0.50, 0.33, 0.98), 0.26), 0.16); return inside(d, 0.44 - p[:, 1], 0.16)
@remember
def cabin(p): return inside(hull(p) + THICK, np.maximum(FLOOR - p[:, 1], p[:, 2] - BACKWALL), 0.05)        # the air people breathe in there
@remember
def on_nose(p):
    """Where on the big egg: round it from the front (metres), and up from its middle (metres)."""
    q = (p - NOSE) / NR; a = np.arctan2(np.abs(q[:, 0]), -q[:, 2]); e = np.arctan2(q[:, 1], np.hypot(q[:, 0], q[:, 2])); return a * 1.36, e * 1.10
def rrect(x, y, x0, x1, y0, y1, r): a = np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 + r; b = np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + r; return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - r
@remember
def shield(p):
    """The windscreen, left and right of a post in the middle: below nothing inside of it."""
    a, e = on_nose(p); k = (a / 1.4) ** 2; return (rrect(a, e - 0.13 * k, 0.034, 1.40, -0.31, 0.97 - 0.34 * k, 0.30) * 0.92).astype(F)
@remember
def door(p):
    """The outline of the doors, seen from the side."""
    z, y = p[:, 2], p[:, 1]; return np.maximum(rrect(z - 0.10 * (y - 1.4), y, -1.36, -0.42, 0.64, 2.17, 0.20), 0.35 - np.abs(p[:, 0])).astype(F)
@remember
def pane(p): z, y = p[:, 2], p[:, 1]; return np.maximum(rrect(z - 0.10 * (y - 1.4), y, -1.275, -0.505, 1.24, 2.085, 0.15), 0.35 - np.abs(p[:, 0])).astype(F)
def skylight(p): x, z = np.abs(p[:, 0]), p[:, 2]; return np.maximum(rrect(x, z, 0.060, 0.56, -1.02, -0.52, 0.12), 2.2 - p[:, 1]).astype(F)
def wall(p): return cut(hull(p), cabin(p), 0.004)
UPHILL = np.array([(1.90, 0), (1.96, 0.07), (2.02, 0.14), (2.08, 0.21), (2.14, 0.29), (2.20, 0.37), (2.26, 0.45), (2.32, 0.515), (2.38, 0.575), (2.44, 0.64), (2.50, 0.71)], F)        # height, and how far one has walked up the side of the engine by then
def louvres(p):
    """Four slots on each side of the engine, for the warm air: measured along the skin, so that all are equally high however it bends."""
    a = np.interp(p[:, 1], UPHILL[:, 0], UPHILL[:, 1]).astype(F); d = np.full(len(p), 1.0, F)
    for i in range(4): c = 0.150 + 0.092 * i; z = 0.86 - 0.035 * i; d = np.minimum(d, rrect(p[:, 2], a, z - 0.32, z + 0.32, c - 0.021, c + 0.021, 0.020))
    return np.maximum(d, 0.30 - np.abs(p[:, 0]))
SMILE = curve([(-0.275, 0.985, 0.010), (-0.18, 0.915, 0.026), (0.0, 0.880, 0.036), (0.18, 0.915, 0.026), (0.275, 0.985, 0.010)], 8)
def smile(p):
    """The grille under the nose. It means well."""
    q = p[:, :2]; best = np.full(len(p), 1e3, F)
    for a, b in zip(SMILE[:-1], SMILE[1:]): d = b[:2] - a[:2]; w = q - a[:2]; t = np.clip((w @ d) / max(float(d @ d), 1e-12), 0, 1); best = np.minimum(best, length(w - t[:, None] * d) - (a[2] + (b[2] - a[2]) * t))
    return np.maximum(best, p[:, 2] + 0.9)
def scoop(p): return egg(p, (0, 2.50, -0.30), (0.26, 0.080, 0.20))
def skin_at(x, y, z0, dz, f=None):
    """Where the skin is on a line along z (or x, if z0 is given as a pair). -> place, normal"""
    f = f or hull; p = V(x, y, z0)[None].copy()
    for _ in range(60): p[:, 2] -= dz * f(p.copy()) * 0.8
    n = gradient(f, p, 0.004)[0]; return p[0], n / np.linalg.norm(n)
def skin_side(z, y, s=1, f=None):
    f = f or hull; p = V(1.6, y, z)[None].copy()
    for _ in range(60): p[:, 0] -= f(p.copy()) * 0.8
    n = gradient(f, p, 0.004)[0]; return p[0] * V(s, 1, 1), n / np.linalg.norm(n) * V(s, 1, 1)
EYE, EYE_N = skin_at(0.47, 1.045, -2.6, -1.0)
def eye_wells(p): return lathe(mir(p), EYE, EYE_N, [(0, -0.09), (0.128, -0.09), (0.128, 0.10), (0, 0.10)], 0.004)
def body(p):
    """All that is painted and does not come off: walls, floor, the wall behind the seats, the engine's hump, with the openings."""
    m = mir(p); d = wall(p); deep = -(hull(p) + THICK + 0.03); d = cut(d, np.maximum(np.maximum(shield(p), -(hull(p) + 0.10)), p[:, 2] + 0.50), 0.004); d = cut(d, np.maximum(skylight(p), -(hull(p) + 0.10)), 0.004); d = cut(d, np.maximum(door(p) - 0.004, -(hull(p) + THICK + 0.05)), 0.004)
    d = cut(d, np.maximum(louvres(p), -(hull(p) + 0.09)), 0.006); d = cut(d, np.maximum(smile(p), -(hull(p) + 0.055)), 0.006); d = cut(d, eye_wells(p), 0.004); lip = inside(scoop(p), -0.40 - p[:, 2], 0.01); d = both(d, lip, 0.03); d = cut(d, egg(p, (0, 2.50, -0.42), (0.21, 0.055, 0.22)), 0.006)
    d = both(d, np.maximum(plate(hull(p), 0.010, np.abs(shield(p)) - 0.026, 0.006), -(hull(p) + THICK)), 0.004); d = np.maximum(d, -np.maximum(shield(p), -(hull(p) + 0.10))); return cut(d, np.maximum(2.38 - p[:, 2], hull(p) - 0.2), 0.004)
def door_wall(p): d = np.maximum(hull(p), -(hull(p) + THICK * 0.9)); d = inside(d, door(p) + 0.005, 0.010); d = both(d, np.maximum(plate(hull(p), 0.009, np.abs(pane(p) - 0.012) - 0.022, 0.006), -(hull(p) + THICK * 0.9)), 0.004); return cut(d, pane(p), 0.004)
def glass_of(region, out=0.012, bulge=0.0):
    def f(p): h = hull(p); r = region(p); k = F(bulge) * np.clip(-r / 0.20, 0, 1) ** 0.6 if bulge else 0.0; return inside(np.abs(h + out - k) - 0.0035, r - 0.014, 0.001)
    return f


# ---- inside ------------------------------------------------------------------------------------------------------------------------
SEAT = V(0.50, 0, -1.02)
def seat(p):
    """Two good chairs: a cushion, a back with wings, a roll for the head."""
    m = mir(p) - SEAT; T = turned(0, -8, 0); b = turned(0, 11, 0); d = box(m, (0, 1.075, -0.06), (0.235, 0.062, 0.265), 0.055, T); d = both(d, box(m, (0, 1.105, -0.29), (0.215, 0.050, 0.055), 0.045), 0.05)
    k = box(m, (0, 1.43, 0.225), (0.215, 0.330, 0.055), 0.050, b); k = both(k, rod(np.stack([np.abs(m[:, 0]), m[:, 1], m[:, 2]], 1), (0.215, 1.20, 0.150), (0.205, 1.62, 0.205), 0.050, 0.044), 0.03); k = both(k, rod(m, (-0.11, 1.845, 0.275), (0.11, 1.845, 0.275), 0.066, 0.066), 0.012); d = both(d, k, 0.02)
    x, y, z = m[:, 0], m[:, 1], m[:, 2]; tuck = np.minimum(np.abs(np.abs(x) - 0.105), np.abs(x)); d = d + F(0.0085) * np.exp(-(tuck / 0.010) ** 2) * (((y > 1.09) & (z < 0.14) & (z > -0.29)) | ((z < 0.24) & (y > 1.18) & (y < 1.72))); return d
def seat_box(p): m = mir(p) - SEAT; return box(m, (0, 0.86, -0.04), (0.200, 0.150, 0.225), 0.030)
def console(p):
    d = box(p, (0, 0.92, -1.74), (0.085, 0.24, 0.10), 0.045); q = p - V(0, 1.262, -1.87); e = 1.262 + 0.125 * (1 - (p[:, 0] / 0.40) ** 2); hood = inside(inside(box(p, (0, 1.262, -1.87), (0.335, 0.135, 0.150), 0.085), p[:, 1] - e, 0.05), p[:, 2] + 1.745, 0.014); d = both(d, hood, 0.05); lip = rope(p, [(-0.318, 1.20, -1.752, 0.017), (-0.295, 1.325, -1.752, 0.020), (-0.17, 1.372, -1.750, 0.022), (0, 1.388, -1.748, 0.023), (0.17, 1.372, -1.750, 0.022), (0.295, 1.325, -1.752, 0.020), (0.318, 1.20, -1.752, 0.017)], 6); d = both(d, lip, 0.012)
    return cut(d, inside(box(p, (0, 1.255, -1.735), (0.296, 0.104, 0.070), 0.050), -p[:, 2] - 1.786, 0.004), 0.004)
DIALS = [(-0.185, 1.268, 0.060), (0.0, 1.276, 0.076), (0.185, 1.268, 0.060), (-0.100, 1.190, 0.032), (0.100, 1.190, 0.032)]
def dials(p):
    d = np.full(len(p), 1.0, F)
    for x, y, r in DIALS: d = np.minimum(d, tube(p, (x, y, -1.788), (0, 0, 1), r - 0.008, r, -0.01, 0.018, 0.003))
    return d
def faces(p):
    d = np.full(len(p), 1.0, F)
    for x, y, r in DIALS: d = np.minimum(d, disc(p, (x, y, -1.788), (0, 0, 1), r - 0.006, -0.01, 0.006, 0.001))
    return d
def sticks(p):
    """What one steers with: a stick between the knees, a lever beside the seat, two pedals. For both; they never agree."""
    m = mir(p); d = rope(m, [(0.50, 0.70, -1.52, 0.013), (0.50, 0.90, -1.51, 0.013), (0.50, 1.09, -1.45, 0.013), (0.50, 1.24, -1.43, 0.013)], 6); d = np.minimum(d, lathe(m, (0.50, 0.715, -1.52), (0, 1, 0), [(0, 0), (0.050, 0), (0.034, 0.030), (0.018, 0.060), (0, 0.060)], 0.004)); d = np.minimum(d, rod(m, (0.215, 0.80, -0.86), (0.215, 1.07, -1.30), 0.012, 0.012))
    for x in (0.41, 0.57): d = np.minimum(d, rod(m, (x, 0.74, -1.58), (x, 0.91, -1.64), 0.011, 0.011)); d = np.minimum(d, box(m, (x, 0.925, -1.645), (0.040, 0.050, 0.010), 0.008, turned(0, 24, 0)))
    return d
def grips(p): m = mir(p); d = rod(m, (0.50, 1.215, -1.440), (0.50, 1.325, -1.425), 0.0215, 0.0185); d = both(d, rod(m, (0.50, 1.33, -1.43), (0.50, 1.325, -1.46), 0.016, 0.014), 0.012); d = np.minimum(d, rod(m, (0.215, 1.045, -1.26), (0.215, 1.115, -1.375), 0.019, 0.019)); return d
DUCK = V(0.150, 1.392, -1.845)
def duck(p):
    """It has never flown by itself, and is very proud all the same."""
    q = (p - DUCK) @ turned(-24, 0, 0); d = egg(q, (0, 0.026, 0), (0.040, 0.030, 0.052)); d = both(d, egg(q, (0, 0.046, -0.044), (0.016, 0.016, 0.022), turned(0, 30, 0)), 0.018); d = both(d, egg(q, (0, 0.076, 0.026), (0.0275, 0.0270, 0.0275)), 0.010); return d
def beak(p): q = (p - DUCK) @ turned(-24, 0, 0); return egg(q, (0, 0.072, 0.056), (0.0150, 0.0055, 0.0140))


# ---- what is screwed on ------------------------------------------------------------------------------------------------------------
def lamp_rings(p): return lathe(mir(p), EYE, EYE_N, [(0.100, -0.06), (0.150, -0.012), (0.150, 0.016), (0.138, 0.030), (0.120, 0.030), (0.108, 0.010), (0.100, -0.03)], 0.004)
def lamp_glass(p): return egg(mir(p), EYE - EYE_N * 0.014, (0.112, 0.112, 0.040), frame(EYE_N))
def lamp_bowl(p): return lathe(mir(p), EYE, EYE_N, [(0, -0.088), (0.122, -0.088), (0.122, -0.040), (0, -0.040)], 0.002)
def eyelids(p):
    """A tin hood over each headlight. It keeps the rain off, and makes the machine look as if it had just got up."""
    q = (mir(p) - EYE) @ frame(EYE_N); m = mir(p) - EYE; d = np.abs(egg(q, (0, 0, 0.004), (0.160, 0.160, 0.118))) - 0.0060; return inside(inside(d, 0.030 - m[:, 1] - 0.16 * m[:, 0], 0.004), -0.02 - q[:, 2], 0.002)
def smile_bars(p):
    d = np.full(len(p), 1.0, F); x = p[:, 0]; k = np.round(x / 0.040) * 0.040; k = np.clip(k, -0.240, 0.240); y = np.interp(k, SMILE[:, 0], SMILE[:, 1]).astype(F); return np.maximum(np.maximum(np.abs(x - k) - 0.0060, np.abs(hull(p) + 0.018) - 0.010), np.abs(p[:, 1] - y) - 0.050) + F(0.0)
PIPE = [(0.30, 2.24, 1.30, 0.072), (0.32, 2.26, 1.62, 0.074), (0.36, 2.34, 1.86, 0.074), (0.43, 2.47, 2.02, 0.078), (0.46, 2.53, 2.08, 0.084)]
def pipes(p): m = mir(p); d = rope(m, PIPE, 8); a = V(*PIPE[-1][:3]); w = unit(a - V(*PIPE[-2][:3])); d = np.minimum(d, lathe(m, a - w * 0.02, w, [(0.074, -0.02), (0.096, -0.02), (0.096, 0.014), (0.074, 0.014)], 0.005)); hole = rope(m, [(*(V(*PIPE[-2][:3])), 0.060), (*a, 0.066), (*(a + w * 0.10), 0.070)], 6); return cut(cut(d, hole, 0.004), 0.016 - (m - a) @ w, 0.004)
def collars(p): m = mir(p); w = unit(V(0.02, 0.02, 0.32)); return tube(m, (0.315, 2.255, 1.58), w, 0.070, 0.112, -0.02, 0.02, 0.006)
def mast_boot(p): d = lathe(p, (0, 2.50, 0), (0, 1, 0), [(0, -0.06), (0.250, -0.06), (0.245, 0.040), (0.170, 0.110), (0.130, 0.175), (0, 0.175)], 0.012); return d + F(0.004) * np.sin(p[:, 1] * 170) * ss(2.56, 2.60, p[:, 1]) * ss(2.68, 2.64, p[:, 1])
GREEN, GREEN_N = skin_side(0.10, 1.30, 1); AROUND = lambda s: (tuple(GREEN * V(s, 1, 1) - 0.11), tuple(GREEN * V(s, 1, 1) + 0.11))
def nav_feet(p): return lathe(mir(p), GREEN, GREEN_N, [(0, -0.02), (0.058, -0.02), (0.058, 0.010), (0.046, 0.022), (0, 0.022)], 0.004)
def nav_glass(p): return egg(mir(p), GREEN + GREEN_N * 0.022, (0.040, 0.040, 0.050), frame(GREEN_N))
def beacon(p): return egg(p, (0, 2.625, 1.10), (0.052, 0.075, 0.052))
def beacon_foot(p): return lathe(p, (0, 2.590, 1.10), (0, 1, 0), [(0, -0.03), (0.072, -0.03), (0.072, 0.012), (0.058, 0.024), (0, 0.024)], 0.004)
HANDLE, HANDLE_N = skin_side(-0.555, 1.10)
def handles(p): m = mir(p); w = V(0, 0, 1); d = rod(m, HANDLE + HANDLE_N * 0.030 - w * 0.065, HANDLE + HANDLE_N * 0.030 + w * 0.055, 0.0105, 0.0125); d = both(d, rod(m, HANDLE - HANDLE_N * 0.01 + w * 0.05, HANDLE + HANDLE_N * 0.030 + w * 0.05, 0.013, 0.013), 0.008); return np.minimum(d, lathe(m, HANDLE + w * 0.05, HANDLE_N, [(0, -0.01), (0.028, -0.01), (0.028, 0.004), (0.022, 0.009), (0, 0.009)], 0.002))
HINGES = [skin_side(-1.372 + 0.10 * (y - 1.4), y) for y in (0.98, 1.72)]
def hinges(p):
    m = mir(p); d = np.full(len(p), 1.0, F)
    for a, n in HINGES: d = np.minimum(d, rod(m, a + n * 0.010 - V(0, 0.050, 0), a + n * 0.010 + V(0, 0.050, 0), 0.0125, 0.0125)); d = np.minimum(d, box(m, a + V(0, 0, 0.040), (0.007, 0.036, 0.045), 0.005, frame(n)[:, [2, 1, 0]]))
    return d


# ---- the tail ------------------------------------------------------------------------------------------------------------------------
BOOM = curve([(0, 1.66, 2.10, 0.415), (0, 1.68, 2.40, 0.375), (0, 1.735, 3.40, 0.285), (0, 1.80, 4.60, 0.215), (0, 1.85, 5.60, 0.170), (0, 1.88, 6.05, 0.140)], 160)
def boom(p):
    """A long cone, as round and smooth as a turned one."""
    z = np.clip(p[:, 2], 2.10, 6.05); y, r = np.interp(z, BOOM[:, 2], BOOM[:, 1]).astype(F), np.interp(z, BOOM[:, 2], BOOM[:, 3]).astype(F); return (np.hypot(np.hypot(p[:, 0], p[:, 1] - y), np.maximum(p[:, 2] - 6.05, 0)) - r) * F(0.985)
FIN = [(5.28, 1.86), (5.52, 2.24), (5.80, 2.78), (5.96, 2.97), (6.18, 3.05), (6.42, 3.04), (6.47, 2.94), (6.40, 2.52), (6.30, 2.10), (6.18, 1.72), (6.02, 1.46), (5.86, 1.40), (5.74, 1.50), (5.60, 1.72)]
FIN = [tuple(v[:2]) for v in curve([(*q, 0) for q in FIN[-2:] + FIN + FIN[:2]], 7)[14:-14]]
BITE = [(6.505, 2.735, 0.085), (6.440, 2.640, 0.090), (6.445, 2.520, 0.085), (6.510, 2.425, 0.080)]
def fin2(p):
    q = p[:, [2, 1]]; d = poly2(q, shrink(np.array(FIN, F), 0.05)) - F(0.05)
    for z, y, r in BITE: d = np.maximum(d, r - np.hypot(q[:, 0] - z, q[:, 1] - y))
    return d
def fin(p): e = fin2(p); w = 0.044 * np.clip(-e / 0.20, 0, 1) ** 0.5 + 0.004; return inside(np.abs(p[:, 0]) - w, e, 0.006) * 0.8
def stabiliser(p): m = mir(p); z = p[:, 2] - 5.36 - 0.10 * m[:, 0]; e = np.maximum(rrect(m[:, 0], z, -1.2, 1.08, -0.24, 0.24, 0.10), m[:, 0] - 1.08); w = 0.036 * np.clip((0.24 - np.abs(z)) / 0.24, 0, 1) ** 0.5 + 0.004; d = inside(np.abs(p[:, 1] - 1.86) - w, e, 0.006) * 0.8; f = rrect(p[:, 2] - 0.20 * (p[:, 1] - 1.86), p[:, 1], 5.20, 5.76, 1.62, 2.16, 0.12); g = inside(np.abs(m[:, 0] - 1.08) - 0.016, f, 0.008); return both(d, g, 0.02)
def ring(p): return lathe(p, TAIL, (0, 0.055, 1), [(0.360, -0.055), (0.425, -0.055), (0.425, 0.030), (0.360, 0.030)], 0.008)
def tail_skin(p): return cut(both(both(boom(p), fin(p), 0.06), stabiliser(p), 0.035), p[:, 2] - 2.345, 0.004)
def gearbox(p): d = lathe(p, (0, 2.30, 6.00), (1, 0, 0), [(0, -0.105), (0.055, -0.105), (0.098, -0.070), (0.098, 0.060), (0.060, 0.092), (0.034, 0.100), (0.034, 0.150), (0, 0.150)], 0.008); return both(d, egg(p, (0, 2.30, 5.90), (0.062, 0.070, 0.16)), 0.03)
def tail_foot(p): d = rope(p, [(0, 1.50, 5.80, 0.016), (0, 1.33, 5.92, 0.016), (0, 1.27, 6.10, 0.016), (0, 1.32, 6.26, 0.016)], 8); return np.minimum(d, egg(p, (0, 1.32, 6.27), (0.030, 0.030, 0.036)))
def tail_light(p): return egg(p, (0, 3.055, 6.33), (0.032, 0.040, 0.055))
def shaft(p):
    """The long rod on the back of the tail that turns the little rotor, under a cover with clips."""
    d = rope(p, [(0, 2.02, 2.42, 0.052), (0, 2.045, 3.40, 0.046), (0, 2.035, 4.60, 0.042), (0, 2.04, 5.30, 0.038)], 8); z = p[:, 2]; k = np.abs(z / 0.62 - np.round(z / 0.62)) * 0.62; return d - F(0.006) * ss(0.024, 0.018, k)


# ---- skids -------------------------------------------------------------------------------------------------------------------------
LOW = 0.13                       # the machine stands this much above its own nought
def skid(m):
    """The right one; the left one is its mirror. A long tube that looks up in front, two bent struts, and a board to step on."""
    y = LOW + 0.052; d = rope(m, [(1.05, y, 2.02, 0.050), (1.05, y, 1.0, 0.050), (1.05, y, -1.30, 0.050), (1.05, y + 0.02, -1.66, 0.050), (1.045, y + 0.13, -1.98, 0.049), (1.03, y + 0.33, -2.18, 0.046)], 8); d = np.minimum(d, egg(m, (1.03, y + 0.335, -2.183), (0.052, 0.052, 0.052)))
    for z in (-1.02, 1.08): k = rope(m, [(0.42, 0.560, z, 0.047), (0.66, 0.575, z, 0.047), (0.86, 0.500, z, 0.045), (0.985, 0.340, z, 0.043), (1.05, y, z, 0.041)], 8); d = both(d, k, 0.016); d = np.minimum(d, tube(m, (1.05, y, z), (0, 0, 1), 0.046, 0.066, -0.085, 0.085, 0.008))
    return d
def step(m): d = box(m, (1.10, 0.470, -0.72), (0.125, 0.014, 0.27), 0.010); k = rope(m, [(1.00, 0.33, -1.02, 0.016), (1.08, 0.44, -0.92, 0.016), (1.10, 0.462, -0.80, 0.016)], 6); k = np.minimum(k, rope(m, [(1.05, 0.20, -0.46, 0.016), (1.09, 0.36, -0.50, 0.016), (1.10, 0.462, -0.56, 0.016)], 6)); return np.minimum(d, k)
def shoes(m):
    d = np.full(len(m), 1.0, F)
    for z in (-1.02, 0.03, 1.08, 1.84): d = np.minimum(d, box(m, (1.05, LOW + 0.018, z), (0.040, 0.018, 0.17), 0.010))
    return d


# ---- rotors ------------------------------------------------------------------------------------------------------------------------
REACH, CHORD, ROOT = 5.50, 0.36, 0.62
def blade(p):
    """One blade, along +x from the hub: a wing, thick in front and thin behind, that hangs a little when it has nothing to do."""
    x = p[:, 0]; k = np.clip((x - ROOT) / (REACH - ROOT), 0, 1); y = p[:, 1] - 0.03 + 0.20 * k ** 2; z = p[:, 2]; a = 0.12 - 0.10 * k; y, z = y * np.cos(a) - z * np.sin(a), y * np.sin(a) + z * np.cos(a); c = CHORD * (0.62 + 0.38 * ss(ROOT - 0.02, ROOT + 0.40, x)); u = np.clip(z / c + 0.30, 0, 1); w = c * 0.155 * (1.4845 * np.sqrt(u) - 0.63 * u - 1.758 * u ** 2 + 1.4215 * u ** 3 - 0.5075 * u ** 4) + 0.0035; return np.maximum(np.abs(y) - w, rrect(x, z, ROOT - 0.10, REACH, -0.30 * c, 0.70 * c, 0.05)) * 0.72
def grip(p):
    """What holds a blade: a fork with two bolts, and the hinge it flaps on."""
    d = box(p, (0.60, 0.030, 0.012), (0.155, 0.040, 0.070), 0.016); d = both(d, rod(p, (0.16, 0.0, 0), (0.50, 0.020, 0), 0.052, 0.046), 0.03); d = np.minimum(d, rod(p, (0.345, 0.008, -0.105), (0.345, 0.008, 0.105), 0.032, 0.032)); d = np.minimum(d, screws(p, [(V(0.54, 0.068, 0.012), V(0, 1, 0)), (V(0.67, 0.068, 0.012), V(0, 1, 0))], 0.026, 0.016)); d = np.minimum(d, rod(p, (0.30, 0.02, -0.13), (0.62, 0.02, -0.085), 0.018, 0.018)); return np.minimum(d, rod(p, (0.36, 0.02, -0.125), (0.50, 0.02, -0.104), 0.030, 0.030))
def four_times(f):
    def g(p):
        d = np.full(len(p), 1.0, F)
        for i in range(4): a = i * math.pi / 2; q = np.stack([p[:, 0] * math.cos(a) - p[:, 2] * math.sin(a), p[:, 1], p[:, 0] * math.sin(a) + p[:, 2] * math.cos(a)], 1); d = np.minimum(d, f(q))
        return d
    return g
def hub(p): d = lathe(p, (0, 0, 0), (0, 1, 0), [(0, -0.075), (0.170, -0.075), (0.200, -0.045), (0.200, 0.040), (0.160, 0.066), (0.090, 0.072), (0.090, 0.110), (0.062, 0.150), (0, 0.158)], 0.008); return np.minimum(d, lathe(p, (0, -0.32, 0), (0, 1, 0), [(0, -0.24), (0.062, -0.24), (0.062, 0.26), (0, 0.26)], 0.004))
def swash(p):
    d = lathe(p, (0, -0.250, 0), (0, 1, 0), [(0.066, -0.030), (0.180, -0.030), (0.190, -0.010), (0.180, 0.014), (0.105, 0.030), (0.066, 0.030)], 0.005)
    def rods(q): return np.minimum(rod(q, (0.170, -0.245, -0.03), (0.300, -0.010, -0.105), 0.011, 0.011), np.minimum(egg(q, (0.170, -0.245, -0.03), (0.022, 0.022, 0.022)), egg(q, (0.300, -0.010, -0.105), (0.022, 0.022, 0.022))))
    return np.minimum(d, four_times(rods)(p))
T_REACH = 0.75
def tail_blades(p):
    d = np.full(len(p), 1.0, F)
    for i in range(3):
        a = i * 2 * math.pi / 3; y = p[:, 1] * math.cos(a) + p[:, 2] * math.sin(a); z = -p[:, 1] * math.sin(a) + p[:, 2] * math.cos(a); x = p[:, 0] - 0.02; t = 0.28 - 0.16 * np.clip(y / T_REACH, 0, 1); x, z = x * np.cos(t) - z * np.sin(t), x * np.sin(t) + z * np.cos(t); c = 0.125 * (0.60 + 0.40 * ss(0.10, 0.24, y)); u = np.clip(z / c + 0.35, 0, 1); w = 0.016 * np.sqrt(np.clip(4 * u * (1 - u), 0, 1)) + 0.0025; d = np.minimum(d, np.maximum(np.abs(x) - w, rrect(y, z, 0.05, T_REACH, -0.35 * c, 0.65 * c, 0.03)) * 0.72)
    return d
def tail_hub(p): d = lathe(p, (-0.02, 0, 0), (1, 0, 0), [(0, -0.03), (0.062, -0.03), (0.062, 0.050), (0.040, 0.072), (0.024, 0.094), (0, 0.098)], 0.005); return d


# ---- letters, drawn with a brush -----------------------------------------------------------------------------------------------------
def arc(x, y, rx, ry, a, b, n=9): return [(x + rx * math.cos(math.radians(t)), y + ry * math.sin(math.radians(t))) for t in np.linspace(a, b, n)]
LETTERS = {' ': (0.36, []), 'A': (0.60, [[(0, 0), (0.3, 1), (0.6, 0)], [(0.11, 0.34), (0.49, 0.34)]]), 'B': (0.58, [[(0, 0), (0, 1), (0.28, 1)] + arc(0.28, 0.76, 0.24, 0.24, 90, -90) + [(0, 0.52)], [(0.28, 0.52)] + arc(0.30, 0.26, 0.28, 0.26, 90, -90) + [(0, 0)]]), 'C': (0.60, [arc(0.34, 0.5, 0.34, 0.5, 48, 312, 14)]), 'D': (0.60, [[(0, 0), (0, 1), (0.2, 1)] + arc(0.2, 0.5, 0.4, 0.5, 90, -90, 12) + [(0, 0)]]), 'E': (0.50, [[(0.5, 1), (0, 1), (0, 0), (0.5, 0)], [(0, 0.52), (0.42, 0.52)]]),
    'G': (0.66, [arc(0.34, 0.5, 0.34, 0.5, 48, 325, 14) + [(0.65, 0.45), (0.40, 0.45)]]), 'H': (0.55, [[(0, 0), (0, 1)], [(0.55, 0), (0.55, 1)], [(0, 0.52), (0.55, 0.52)]]), 'I': (0.08, [[(0.04, 0), (0.04, 1)]]), 'K': (0.55, [[(0, 0), (0, 1)], [(0.52, 1), (0, 0.42)], [(0.18, 0.61), (0.55, 0)]]), 'L': (0.46, [[(0, 1), (0, 0), (0.46, 0)]]), 'M': (0.74, [[(0, 0), (0.05, 1), (0.37, 0.30), (0.69, 1), (0.74, 0)]]), 'N': (0.56, [[(0, 0), (0, 1), (0.56, 0), (0.56, 1)]]), 'O': (0.70, [arc(0.35, 0.5, 0.35, 0.5, 0, 360, 22)]),
    'P': (0.54, [[(0, 0), (0, 1), (0.27, 1)] + arc(0.27, 0.74, 0.27, 0.26, 90, -90) + [(0, 0.48)]]), 'R': (0.58, [[(0, 0), (0, 1), (0.27, 1)] + arc(0.27, 0.74, 0.27, 0.26, 90, -90) + [(0, 0.48)], [(0.27, 0.48), (0.58, 0)]]), 'S': (0.56, [arc(0.28, 0.745, 0.25, 0.255, 38, 270, 10) + arc(0.28, 0.245, 0.28, 0.245, 90, -142, 10)]), 'T': (0.60, [[(0, 1), (0.6, 1)], [(0.3, 1), (0.3, 0)]]), 'U': (0.56, [[(0, 1), (0, 0.3)] + arc(0.28, 0.3, 0.28, 0.3, 180, 360) + [(0.56, 1)]]), 'W': (0.86, [[(0, 1), (0.21, 0), (0.43, 0.74), (0.65, 0), (0.86, 1)]]), 'Y': (0.60, [[(0, 1), (0.3, 0.47), (0.6, 1)], [(0.3, 0.47), (0.3, 0)]]),
    '-': (0.36, [[(0.02, 0.48), (0.34, 0.48)]]), '.': (0.06, [[(0.03, 0.0), (0.03, 0.02)]]), ',': (0.08, [[(0.05, 0.03), (0.0, -0.14)]]), '1': (0.28, [[(0, 0.78), (0.22, 1), (0.22, 0)]]), '2': (0.55, [arc(0.27, 0.72, 0.26, 0.28, 165, -35, 9) + [(0, 0), (0.55, 0)]]), '3': (0.54, [arc(0.25, 0.75, 0.24, 0.25, 150, -90, 9), arc(0.25, 0.26, 0.29, 0.26, 90, -150, 9)])}
def words(u, v, text, size, thick=0.085, gap=0.20):
    """How far it is to the brush strokes of a line of text of that height, which begins at u = 0 and stands on v = 0; and how long the line is."""
    x = 0.0; d = np.full(len(u), 1.0, F); k = np.flatnonzero((v > -0.4 * size) & (v < 1.3 * size)); q = np.stack([u[k], v[k]], 1); e = np.full(len(k), 1.0, F)
    for ch in text:
        w, S_ = LETTERS[ch]; near_ = np.flatnonzero((q[:, 0] > (x - 0.3) * size) & (q[:, 0] < (x + w + 0.3) * size))
        if len(near_):
            for s in S_:
                P_ = np.array(s, F) * F(size) + V(x * size, 0)
                for a, b in zip(P_[:-1], P_[1:]): c = b - a; r = q[near_] - a; t = np.clip((r @ c) / max(float(c @ c), 1e-12), 0, 1); e[near_] = np.minimum(e[near_], length(r - t[:, None] * c))
        x += w + gap
    d[k] = e; return d - F(thick * size), (x - gap) * size
def side_words(p, text, size, z, y, thick=0.085):
    """The same on both sides of the machine, so that one can read it from either; z is the middle of the line."""
    left = p[:, 0] < 0; long = words(np.zeros(1, F), np.zeros(1, F), text, size)[1]; u = np.where(left, p[:, 2] - z, z - p[:, 2]) + long / 2; return words(u.astype(F), (p[:, 1] - y).astype(F), text, size, thick)[0]


# ---- paint --------------------------------------------------------------------------------------------------------------------------
# three machines: what is above the stripe, what is below it, the stripe, the fine lines, the letters, and its name
LIVERIES = dict(old_town=('#F6D68E', '#B01E12', '#E8A21E', '#5A0E08', '#F8E7C0', 'THE WHISK', 'NOM-1'), harbour=('#EEF1F2', '#103A66', '#F2701A', '#0A2036', '#F4F6F6', 'GULL ENOUGH', 'NOM-2'), east=('#F6B90E', '#1F8A78', '#F7F0DC', '#0C4038', '#FFF3CF', 'MAYBE', 'NOM-3'))
def stripe(z): return 1.115 + 0.475 * ss(-0.5, 2.3, z) + 0.050 * np.maximum(z - 2.4, 0)
RINGS = (0.03, 1.32, 3.05, 3.95, 4.85)
def panels(p):
    """How far it is to the nearest joint between two sheets of metal, and to the nearest rivet."""
    x, y, z = p[:, 0], p[:, 1], p[:, 2]; c = 1.62 + 0.06 * np.maximum(z - 2, 0); R = np.where(z < 2.2, 0.95, 0.30); t = np.arctan2(x, y - c) * R; g = np.full(len(p), 1.0, F); r = g.copy(); step_ = np.where(z < 2.2, 0.062, 0.046); on = (np.abs(x) < 1.0) | (z > -1.0)
    for a in RINGS: s = np.abs(z - a); u = t / step_; g = np.minimum(g, s); r = np.minimum(r, np.hypot(s - 0.024, (u - np.round(u)) * step_))
    s = np.where((z > 0.03) & (z < 2.32), np.abs(y - 0.83), 1.0); u = z / 0.062; g = np.minimum(g, s); r = np.minimum(r, np.hypot(s - 0.024, (u - np.round(u)) * 0.062)); s = np.where((z > -0.30) & (z < 1.32) & (np.abs(x) > 0.3), np.abs(y - 1.93), 1.0); g = np.minimum(g, s); r = np.minimum(r, np.hypot(s - 0.024, (u - np.round(u)) * 0.062))
    e = np.abs(door(p) - 0.040); k = np.where(np.abs(y - 1.4) < 0.62, y, z) / 0.075; r = np.minimum(r, np.hypot(np.where(door(p) > 0, e, 1.0), (k - np.round(k)) * 0.075)); s = np.abs(shield(p) - 0.013); a, el = on_nose(p); k = np.where((a > 0.10) & (np.abs(el - 0.28) > 0.56), a, el) / 0.080; r = np.minimum(r, np.hypot(np.where(p[:, 2] < -0.4, s, 1.0), (k - np.round(k)) * 0.080)); return g.astype(F), r.astype(F)
def outside(p): return hull(p) > -0.022
def quilt(p):
    """How far it is to the nearest seam of the padding, on the walls, the wall behind and the ceiling."""
    x, y, z = p[:, 0], p[:, 1], p[:, 2]; back = z > BACKWALL - 0.035; top = (y > 2.12) & ~back; u = np.where(back | top, x, z); v = np.where(top, z, y); a = (u + v) / 0.085; b = (u - v) / 0.085; return np.minimum(np.abs(a - np.round(a)), np.abs(b - np.round(b))) * F(0.085)
def bump_skin(p):
    """What is too fine for the clay: joints, rivets, the ribs of the rubber mat, the quilting of the walls."""
    g, r = panels(p); o = hull(p); tail = p[:, 2] > 2.335; out = (o > -0.022) | tail; h = F(0.0016) * ss(0.0072, 0.0030, r) - F(0.0016) * np.exp(-(g / 0.0022) ** 2) + F(0.00045) * noise(p, 0.16, 5) + F(0.00005) * noise(p, 0.006, 4)
    q = quilt(p); pad = F(0.0060) * (1 - np.exp(-(q / 0.016) ** 2)) * (p[:, 1] > FLOOR + 0.03); mat = F(0.0022) * (np.abs((p[:, 0] / 0.022) % 1 - 0.5) < 0.27) * (p[:, 1] <= FLOOR + 0.03); return np.where(out, h, pad + mat).astype(F)
def cookie(p, z, y, r):
    """The arms of New Nibbling: a biscuit somebody has already started. -> (how much of the white disc, biscuit, chips)"""
    u = np.where(p[:, 0] < 0, p[:, 2] - z, z - p[:, 2]); v = p[:, 1] - y; d = np.hypot(u, v); b = d - 0.70 * r
    for a, c, k in ((0.62, 0.42, 0.20), (0.48, 0.66, 0.19), (0.74, 0.16, 0.17)): b = np.maximum(b, k * r - np.hypot(u - a * r, v - c * r))
    b = b + 0.012 * r * np.sin(np.arctan2(v, u) * 16); chips = np.full(len(p), 1.0, F)
    for a, c, k in ((-0.30, 0.28, 0.095), (0.05, 0.08, 0.110), (-0.12, -0.36, 0.100), (0.34, -0.22, 0.090), (-0.45, -0.10, 0.075), (0.10, 0.45, 0.070)): chips = np.minimum(chips, np.hypot(u - a * r, (v - c * r) * 1.25) - k * r)
    return d - r, b, chips
def dirt(p, n):
    """Where the weather, boots, oil and smoke have been: 0..1 each. -> grey dust, brown splashes below, soot behind the pipes"""
    a = noise(p, 0.30, 3) * 0.5 + 0.5; b = noise(p, 0.05, 7) * 0.5 + 0.5; low = ss(1.05, 0.50, p[:, 1]) * ss(0.30, 0.75, 0.5 * a + 0.5 * b); m = mir(p); q = m - V(0.42, 2.42, 2.1); z = p[:, 2] - 2.0; soot = np.exp(-((m[:, 0] - 0.12) / 0.30) ** 2 - ((p[:, 1] - 2.05) / 0.22) ** 2) * ss(0.2, 0.9, z) * ss(3.2, 0.9, z) * ss(-0.2, 0.7, n[:, 1]) * (0.55 + 0.45 * b); return 0.35 * a * ss(0.4, 1.0, n[:, 1]), low, soot
def drips(p, r): q = p[:, 1]; s = noise(np.stack([p[:, 2] * 1.0, q * 0.05, p[:, 0] * 0.4], 1).astype(F), 0.011, 9); return ss(0.50, 0.92, s) * ss(0.35, 0.75, noise(p, 0.22, 12) * 0.5 + 0.5)
def paint_skin(p, n, f):
    """All three coats of paint at once: nine columns of colour, three for each machine."""
    N = len(p); x, y, z = p[:, 0], p[:, 1], p[:, 2]; tail = z > 2.335; h = hull(p); out = (h > -0.022) | tail; s = stripe(z); g, r = panels(p); a = noise(p, 0.09, 3) * 0.5 + 0.5; b = noise(p, 0.012, 5) * 0.5 + 0.5; k = np.clip(-hollow(f, p, n, 0.005), 0, 1); deep = np.clip(hollow(f, p, n, 0.008), 0, 1); sc = scratches(p, n, 5, 0.05); dust, low, soot = dirt(p, n); chip = ss(0.40, 0.55, k * (0.35 + 0.9 * b)); chip = np.maximum(chip, ss(0.80, 0.86, b * 0.55 + 0.52 * (noise(p, 0.10, 21) * 0.5 + 0.5)) * ss(1.2, 0.6, y) * 0.9); fin_ = tail & (z > 5.22) & (y > 1.40)
    nibbled = np.zeros(N, F)
    if fin_.any(): q = np.full(N, 1.0, F); [q := np.minimum(q, np.abs(np.hypot(z - bz, y - by) - br)) for bz, by, br in BITE]; nibbled = ss(0.020, 0.012, q) * fin_ * (z > 6.3)
    e = s - 0.095 * tail; band = np.abs(y - e) - 0.050; fine = np.abs(np.abs(y - e) - 0.078) - 0.0075; disc_, bis, chips = cookie(p, 0.70, 1.715, 0.170); gasket = ss(0.0100, 0.0060, np.abs(door(p))) * (~tail & (h > -0.06)); warn = side_words(p, 'HOT. REALLY.', 0.040, 1.62, 2.13); push = np.where(x < 0, side_words(p, 'PULL', 0.034, -0.59, 1.00), side_words(p, 'NO, PULL', 0.034, -0.60, 1.00)); out3 = []
    for top, bottom, mid, line, ink_, name, reg in LIVERIES.values():
        c = lay(np.tile(C(bottom), (N, 1)), C(top), ss(-0.0025, 0.0025, y - e)); c = lay(c, C(mid), ss(0.0025, -0.0025, band)); c = lay(c, C(line), ss(0.0025, -0.0025, fine)); c = np.where(fin_[:, None], lay(np.tile(C(bottom), (N, 1)), C(mid), ss(0.0025, -0.0025, np.abs((z - 0.42 * y) - 4.98) - 0.055)), c); stab = tail & (np.abs(x) > 0.24); c = np.where(stab[:, None], lay(np.tile(C(top), (N, 1)), C(mid), ss(0.0025, -0.0025, 0.95 - np.abs(x))), c)
        t = side_words(p, name, 0.110, 0.72, 1.425, 0.095); c = lay(c, C(line), ss(0.0022, -0.0022, t) * ~tail); t = side_words(p, reg, 0.165, 3.52, 1.725, 0.080); c = lay(c, C(line), ss(0.0022, -0.0022, t) * tail)
        c = lay(c, C('#F7F1E2'), ss(0.0022, -0.0022, disc_) * ~tail); c = lay(c, C(line), ss(0.0022, -0.0022, np.abs(disc_ + 0.016) - 0.007) * ~tail); c = lay(c, C('#C98A45'), ss(0.0022, -0.0022, bis) * ~tail); c = lay(c, C('#8A5522'), ss(0.0022, -0.0022, np.abs(bis) - 0.004) * ~tail); c = lay(c, C('#3A1D0E'), ss(0.0022, -0.0022, np.maximum(chips, bis)) * ~tail)
        c = lay(c, C(line), ss(0.0018, -0.0018, np.minimum(warn, push)) * ~tail); c = c * (0.93 + 0.12 * a)[:, None]; c = lay(c, c * 1.22 + 0.02, 0.5 * ss(0.15, 0.5, k)); c = lay(c, c * 0.72 + 0.03, 0.40 * sc); c = lay(c, C('#8C8578'), 0.55 * dust * (0.4 + 0.6 * b)); c = lay(c, C('#4A3A28'), 0.62 * low); c = lay(c, C('#17130F'), 0.75 * soot); c = lay(c, c * 0.55, 0.30 * drips(p, r) * ss(0.3, -0.3, n[:, 1])); c = lay(c, C('#1A1612'), 0.80 * np.exp(-(g / 0.0030) ** 2)); c = lay(c, C('#2A241E'), 0.45 * np.exp(-((r - 0.0078) / 0.0022) ** 2)); c = lay(c, C('#241D17'), 0.6 * ss(0.12, 0.6, deep)); out3.append(c)
    metal = np.maximum(chip, nibbled); steel_ = np.tile(C('#A9ADB2'), (N, 1)) * (0.85 + 0.25 * b)[:, None]; primer = np.tile(C('#6F8F58'), (N, 1)); wearc = lay(primer, steel_, ss(0.46, 0.60, k * (0.35 + 0.9 * b)) + nibbled); ro = np.clip(0.26 + 0.10 * a + 0.16 * sc + 0.30 * low + 0.35 * soot + 0.22 * dust + 0.12 * metal, 0.05, 1); me = 0.75 * metal
    for i in range(3): out3[i] = lay(out3[i], wearc, metal)
    # indoors: a rubber mat, quilted walls the colour of milk tea, a pale ceiling
    if (~out).any():
        w = lay(np.tile(C('#B79A72'), (N, 1)), C('#DCCFB4'), ss(1.9, 2.3, y)); seam = quilt(p); w = lay(w, w * 0.45, 0.75 * ss(0.0060, 0.0020, seam)); mat = np.tile(C('#2C2B2E'), (N, 1)) * (0.85 + 0.3 * b)[:, None]; mat = lay(mat, C('#7A6A52'), 0.35 * ss(0.4, 0.8, a)); w = lay(w, mat, ss(FLOOR + 0.035, FLOOR + 0.020, y)); behind = (z > 0.2) | (p[:, 1] > 2.62); w = lay(w, C('#16161A'), behind.astype(F)); grille = (y < 0.95) & (z < -1.8) & (h < -0.022) & (y < FLOOR + 0.25) & (cabin(p) > 0.03); w = lay(w, C('#101012'), grille.astype(F)); w = lay(w, C('#241D17'), 0.5 * ss(0.2, 0.7, deep))
        for i in range(3): out3[i] = np.where(out[:, None], out3[i], w)
        ro = np.where(out, ro, 0.72); me = np.where(out, me, 0.0)
    edge = np.minimum(np.minimum(np.where(z < -0.45, np.abs(shield(p)), 1.0), np.abs(door(p))), np.minimum(np.abs(pane(p)), np.where(y > 2.2, np.abs(skylight(p)), 1.0))); rim = np.where(h > -0.036, 0.014, 0.0065); seal = np.maximum(ss(rim + 0.0020, rim - 0.0020, edge) * ((h < -0.004) & (h > -0.060) & ~tail), gasket).astype(F)
    for i in range(3): out3[i] = lay(out3[i], C('#17171A'), 0.92 * seal)
    ro = ro + (0.62 - ro) * seal; me = me * (1 - seal)
    return np.hstack(out3).astype(F), ro.astype(F), me.astype(F), None


def leather(p, n, f):
    m = mir(p) - SEAT; N = len(p); a = noise(p, 0.05, 3) * 0.5 + 0.5; b = noise(p, 0.006, 5) * 0.5 + 0.5; k = np.clip(-hollow(f, p, n, 0.008), 0, 1); d = np.clip(hollow(f, p, n, 0.008), 0, 1); c = lay(np.tile(C('#8E4A1C'), (N, 1)), C('#B9712F'), 0.6 * a); c = lay(c, C('#D9A060'), 0.45 * ss(0.15, 0.6, k)); c = lay(c, C('#2E1407'), 0.8 * ss(0.12, 0.55, d)); return c, np.clip(0.46 + 0.12 * (a - 0.5) + 0.05 * b, 0, 1).astype(F), np.zeros(N, F), None
def paint_faces(p, n, f):
    """What the dials say. All of them are quite sure of it."""
    N = len(p); c = np.tile(C('#F4EBD2'), (N, 1)); g = np.zeros((N, 3), F); x, y = p[:, 0], p[:, 1]
    for i, (u, v, r) in enumerate(DIALS):
        q = np.hypot(x - u, y - v); on = q < r; a = np.degrees(np.arctan2(x - u, y - v)); w = (a + 135) / 270; t = np.abs(w * 10 - np.round(w * 10)) / 10 * 270 * math.pi / 180 * q; tick = ss(0.0014, 0.0008, t) * (q > r * 0.72) * (q < r * 0.88) * (w > -0.02) * (w < 1.02); c = lay(c, C('#1A1512'), tick * on); red = on & (w > 0.80) & (w < 1.0) & (q > r * 0.80) & (q < r * 0.90); c = lay(c, C('#D42A1C'), red.astype(F)); an = math.radians((-60, 25, 80, -95, 40)[i]); d = V(math.sin(an), math.cos(an)); s_ = (x - u) * d[0] + (y - v) * d[1]; o = np.abs((x - u) * d[1] - (y - v) * d[0]); c = lay(c, C('#C4200F'), on * ss(0.0008, -0.0002, o - 0.0032 * np.clip(1 - s_ / (r * 0.8), 0.15, 1)) * (s_ > -r * 0.18) * (s_ < r * 0.78)); c = lay(c, C('#1A1512'), on * ss(0.0008, -0.0002, q - r * 0.10))
        if i == 1: mouth = np.abs(np.hypot(x - u, (y - v) * 1.3 + 0.004) - 0.034) - 0.0022; c = lay(c, C('#1A1512'), on * ss(0.0006, -0.0006, mouth) * (y - v < -0.018)); c = lay(c, C('#1A1512'), on * ss(0.0006, -0.0006, np.hypot(np.abs(x - u) - 0.018, y - v - 0.026) - 0.0042))
    return c, np.full(N, 0.25, F), np.zeros(N, F), c * 0.10
def glassy(col, light=0.0, rough=0.08):
    def go(p, n, f): N = len(p); return np.tile(col, (N, 1)), np.full(N, rough, F), np.zeros(N, F), np.tile(col * light, (N, 1)).astype(F)
    return go
def headlight(p, n, f): m = mir(p); k = n.copy(); k[:, 0] = np.where(p[:, 0] < 0, -n[:, 0], n[:, 0]); t = ss(0.55, 0.98, k @ EYE_N); q = (m - EYE) @ frame(EYE_N); g = np.abs(np.sin(q[:, 0] * 160)) ** 4; c = lay(np.tile(C('#CFE0E8'), (len(p), 1)), C('#FFFDF2'), t); return c * 0.9, np.full(len(p), 0.10, F), np.zeros(len(p), F), (c * V(1.0, 0.93, 0.74) * (0.35 + 0.55 * t - 0.10 * g)[:, None]).astype(F)
def exhaust(p, n, f): N = len(p); m = mir(p); z = p[:, 2]; a = noise(p, 0.03, 4) * 0.5 + 0.5; c = np.tile(C('#A79E94'), (N, 1)); c = lay(c, C('#B98A45'), 0.7 * ss(1.55, 1.75, z)); c = lay(c, C('#7A4E7E'), 0.6 * ss(1.72, 1.88, z)); c = lay(c, C('#46629A'), 0.7 * ss(1.85, 1.98, z)); c = lay(c, C('#1A1614'), 0.9 * ss(1.99, 2.06, z)); c = c * (0.75 + 0.45 * a)[:, None]; inner = np.clip(hollow(f, p, n, 0.02), 0, 1); c = lay(c, C('#0C0A09'), ss(0.02, 0.2, inner)); return c, (0.36 + 0.25 * a).astype(F), np.full(N, 0.85, F), None
def paint_blade(p, n, f, axis=0, reach=REACH, tip=0.32):
    N = len(p); x = p[:, axis]; a = noise(p * (V(0.3, 1, 1) if axis == 0 else V(1, 1, 1)), 0.05, 3) * 0.5 + 0.5; sc = scratches(p, n, 8, 0.06); c = np.tile(C('#34383F'), (N, 1)) * (0.88 + 0.24 * a)[:, None]; k = reach - x; c = lay(c, C('#F4B70C'), ss(0.001, -0.001, np.abs(k - tip * 0.80) - tip * 0.30)); c = lay(c, C('#E9E4D8'), ss(0.001, -0.001, np.abs(k - tip * 0.25) - tip * 0.25)); c = lay(c, C('#C2281A'), ss(0.001, -0.001, np.abs(k - tip * 0.78) - tip * 0.13)); front = ss(0.35, 0.8, -n[:, 2]) * (x > 0.7) if axis == 0 else np.zeros(N); c = lay(c, C('#A6A9AE'), 0.85 * front); c = lay(c, c * 0.65 + 0.05, 0.45 * sc); c = lay(c, C('#5C5143'), 0.30 * ss(0.5, 0.9, a) * ss(0, 1, n[:, 1])); return c, np.clip(0.40 + 0.18 * sc - 0.12 * front + 0.1 * (a - 0.5), 0.05, 1).astype(F), (0.75 * front).astype(F), None
def paint_tail_blade(p, n, f): N = len(p); r = np.hypot(p[:, 1], p[:, 2]); a = noise(p, 0.03, 3) * 0.5 + 0.5; c = np.tile(C('#EDE8DA'), (N, 1)) * (0.92 + 0.12 * a)[:, None]; band_ = np.abs((r - 0.05) / 0.28 % 1 - 0.5) < 0.25; c = lay(c, C('#C2281A'), band_ * (r > 0.30)); return c, np.full(N, 0.35, F), np.zeros(N, F), None
def tread(p, n, f): c, r, m, _ = enamel(C('#2B2D31'), 0.55, 1.6, seed=31)(p, n, f); return c, r, m, None


# ---- the parts: name, form, from, to, grain, triangles, paint, sheet, and how dense it is painted -------------------------------------
SILVER = C('#8E959C'); DARKER = C('#2A2C31')
def Q_(name, f, lo, hi, h, tris, paint, dense=1.0, sheet='works', bump=None, glass=None): return dict(name=name, f=f, lo=lo, hi=hi, h=h, tris=tris, paint=paint, dense=dense, sheet=sheet, bump=bump)
def ribs(p): return F(0.0016) * ss(-0.35, 0.35, np.sin(p[:, 2] * 210)) * (np.abs(np.abs(p[:, 0]) - 1.10) < 0.112) + F(0.00012) * noise(p, 0.05, 6)
def fine(p): return F(0.00004) * noise(p, 0.004, 4) + F(0.00012) * noise(p, 0.05, 6)
def hide(p): return F(0.00012) * noise(p, 0.0035, 4) + F(0.00025) * noise(p, 0.016, 6)
BODY = [Q_('shell', body, (-1.30, 0.38, -2.36), (1.30, 2.70, 2.42), 0.0070, 38000, paint_skin, sheet='skin', bump=bump_skin), Q_('lining', body, (-1.30, 0.38, -2.36), (1.30, 2.70, 2.42), 0.0085, 20000, paint_skin, 0.55, sheet='skin', bump=bump_skin),
    Q_('seats', seat, (-0.82, 0.95, -1.45), (0.82, 1.98, -0.62), 0.0055, 9000, leather, 1.0, bump=hide), Q_('boxes', seat_box, (-0.75, 0.68, -1.32), (0.75, 1.05, -0.80), 0.0055, 900, enamel(C('#3C3F44'), 0.45, 1.0, seed=40), 0.6), Q_('console', console, (-0.36, 0.66, -2.08), (0.36, 1.47, -1.58), 0.0050, 2600, enamel(C('#26282C'), 0.50, 0.7, seed=41), 0.9), Q_('dials', dials, (-0.27, 1.14, -1.81), (0.27, 1.40, -1.75), 0.0022, 2600, steel(C('#C9B27A'), 0.24), 1.0), Q_('faces', faces, (-0.27, 1.14, -1.81), (0.27, 1.40, -1.76), 0.0025, 500, paint_faces, 2.6),
    Q_('sticks', sticks, (-0.66, 0.66, -1.95), (0.66, 1.27, -0.82), 0.0040, 2600, steel(C('#A0A5AC'), 0.32), 0.7), Q_('grips', grips, (-0.55, 1.02, -1.50), (0.55, 1.36, -1.22), 0.0035, 900, rubber(C('#9C2014'), 0.55), 0.9), Q_('duck', duck, (0.085, 1.345, -1.93), (0.215, 1.515, -1.77), 0.0022, 1500, enamel(C('#FFC400'), 0.30, 0.0, seed=42, dirt=0.1), 1.6), Q_('beak', beak, (0.095, 1.435, -1.83), (0.195, 1.495, -1.75), 0.0014, 260, enamel(C('#F06A0A'), 0.32, 0.0, seed=43, dirt=0.0), 1.2),
    Q_('lamp_rings', lamp_rings, (-0.72, 0.85, -2.30), (0.72, 1.25, -1.72), 0.0040, 2400, steel(C('#D5D8DC'), 0.16), 1.0), Q_('eyelids', eyelids, (-0.72, 1.00, -2.34), (0.72, 1.30, -1.74), 0.0042, 3000, enamel(C('#E7DCC0'), 0.30, 1.2, seed=39), 1.0), Q_('lamp_bowls', lamp_bowl, (-0.70, 0.86, -2.24), (0.70, 1.24, -1.70), 0.0060, 300, steel(C('#D5D8DC'), 0.2), 0.4), Q_('smile', smile_bars, (-0.30, 0.80, -2.20), (0.30, 1.03, -1.60), 0.0040, 1800, steel(C('#C3C7CC'), 0.24), 0.8), Q_('pipes', pipes, (-0.62, 2.10, 1.24), (0.62, 2.72, 2.24), 0.0052, 3600, exhaust, 0.9), Q_('collars', collars, (-0.46, 2.12, 1.52), (0.46, 2.40, 1.64), 0.0042, 900, steel(C('#74777C'), 0.40), 0.7),
    Q_('boot', mast_boot, (-0.28, 2.42, -0.28), (0.28, 2.70, 0.28), 0.0055, 1500, rubber(C('#26272B'), 0.6), 0.7), Q_('nav_feet', nav_feet, AROUND(-1)[0], AROUND(1)[1], 0.0035, 700, steel(C('#A8ACB2'), 0.3), 0.8), Q_('beacon_foot', beacon_foot, (-0.09, 2.55, 1.02), (0.09, 2.63, 1.18), 0.0032, 400, steel(C('#A8ACB2'), 0.3), 0.8),
    Q_('red', lambda p: np.where(p[:, 0] < 0, nav_glass(p), 1.0), *AROUND(-1), 0.0035, 300, glassy(C('#FF2414'), 0.8), 0.8, 'lamps'), Q_('green', lambda p: np.where(p[:, 0] > 0, nav_glass(p), 1.0), *AROUND(1), 0.0035, 300, glassy(C('#18E04A'), 0.8), 0.8, 'lamps'), Q_('beacon', beacon, (-0.07, 2.53, 1.03), (0.07, 2.72, 1.17), 0.0038, 400, glassy(C('#FF5A14'), 0.7), 0.8, 'lamps'), Q_('headlights', lamp_glass, (-0.70, 0.88, -2.28), (0.70, 1.22, -1.74), 0.0045, 900, headlight, 1.0, 'lamps')]
DOOR = [Q_('door', door_wall, (0.30, 0.56, -1.55), (1.32, 2.26, -0.28), 0.0062, 9000, paint_skin, 0.9, sheet='skin', bump=bump_skin), Q_('handle', handles, (0.95, 1.02, -0.66), (1.32, 1.18, -0.46), 0.0024, 900, steel(C('#C9CDD2'), 0.2), 1.0), Q_('hinges', hinges, (0.70, 0.88, -1.50), (1.30, 1.82, -1.25), 0.0026, 900, steel(C('#8E9298'), 0.35), 0.8)]
TAIL_ = [Q_('tail', tail_skin, (-1.14, 1.24, 2.28), (1.14, 3.10, 6.56), 0.0080, 20000, paint_skin, sheet='skin', bump=bump_skin), Q_('ring', ring, (-0.46, 1.20, 2.26), (0.46, 2.14, 2.44), 0.0055, 2000, enamel(DARKER, 0.40, 1.4, seed=44), 0.8), Q_('gearbox', gearbox, (-0.13, 2.18, 5.70), (0.17, 2.42, 6.12), 0.0040, 1600, enamel(C('#5C6167'), 0.38, 1.4, seed=45), 0.9), Q_('tail_foot', tail_foot, (-0.05, 1.22, 5.74), (0.05, 1.56, 6.33), 0.0038, 800, enamel(DARKER, 0.45, 2.0, seed=46), 0.8), Q_('shaft', shaft, (-0.08, 1.90, 2.34), (0.08, 2.12, 5.36), 0.0055, 2600, enamel(C('#5C6167'), 0.36, 1.2, seed=47), 0.7), Q_('tail_light', tail_light, (-0.05, 3.00, 6.25), (0.05, 3.11, 6.41), 0.0030, 260, glassy(C('#FFF6E0'), 0.8), 0.8, 'lamps')]
SKID = [Q_('skid', skid, (0.36, 0.10, -2.26), (1.13, 0.64, 2.10), 0.0055, 5200, enamel(SILVER, 0.34, 1.8, seed=48), 0.8), Q_('step', step, (0.94, 0.16, -1.08), (1.25, 0.50, -0.42), 0.0036, 900, tread, 0.9, bump=ribs), Q_('shoes', shoes, (0.99, 0.10, -1.24), (1.11, 0.18, 2.04), 0.0040, 700, tread, 0.6)]
BLADE = [Q_('blade', blade, (0.48, -0.30, -0.16), (5.54, 0.16, 0.30), 0.0060, 3400, paint_blade, 0.75), Q_('grip', grip, (0.10, -0.12, -0.18), (0.78, 0.14, 0.16), 0.0045, 2600, steel(C('#7C8188'), 0.38), 0.8)]
HUB = [Q_('hub', hub, (-0.24, -0.60, -0.24), (0.24, 0.18, 0.24), 0.0045, 2400, enamel(C('#B9BDC2'), 0.30, 1.6, seed=49), 0.9), Q_('swash', swash, (-0.36, -0.32, -0.36), (0.36, 0.04, 0.36), 0.0040, 3400, steel(C('#8A8F96'), 0.34), 0.8)]
TROT = [Q_('tail_blades', tail_blades, (-0.06, -0.78, -0.78), (0.10, 0.78, 0.78), 0.0040, 3000, paint_tail_blade, 0.9), Q_('tail_hub', tail_hub, (-0.07, -0.09, -0.09), (0.10, 0.09, 0.09), 0.0030, 900, steel(C('#9AA0A7'), 0.3), 0.9)]
# the doors hang on their front edge, the skids on the belly
DOOR_AT = V(1.02, 1.36, -1.375); SKID_AT = V(0.62, 0.57, 0.03)
