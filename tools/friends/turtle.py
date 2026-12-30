"""Billy's Turtle, sculpted after the character-selection illustration of Binding of Otto (family-approved in-game artwork; no photographs).
Everything here is a function of a place in space, in metres, y up, looking towards +z: how far away the skin is (form), what colour it has there (paint), which bones it follows (weights). tools/friends/bake… turns that into a mesh and pictures.
He stands as the people of assets/people stand when nobody has told them what to do: arms half down, elbows bent a little."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'unplace'))
from forms import *


def C(h):
    """A colour as one writes it, turned into light."""
    h = h.lstrip('#'); c = np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], F) / 255; return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4).astype(F)
def lay(c, d, t):
    """Lays paint d over c where t says so."""
    t = np.clip(np.asarray(t, F), 0, 1); return c + (d - c) * (t[:, None] if t.ndim else t)
def unit(v): v = np.asarray(v, F); return v / np.linalg.norm(v)
def mir(p): m = p.copy(); m[:, 0] = np.abs(m[:, 0]); return m


TALL = 1.15
ARM, FORE = unit((0.76, -0.65, 0.05)), unit((0.56, -0.45, 0.69))      # a little further out than people hold them: there is a shell in the way
J = dict(hips=(0, 0.285, 0.0), spine=(0, 0.335, -0.012), chest=(0, 0.415, -0.008), neck=(0, 0.555, 0.0), head=(0, 0.620, 0.004), shoulderL=(0.050, 0.520, 0.010), armL=(0.176, 0.512, 0.014), thighL=(0.094, 0.272, 0.016), shinL=(0.110, 0.168, 0.028), footL=(0.122, 0.068, 0.012), toesL=(0.128, 0.030, 0.095))
J = {k: V(*v) for k, v in J.items()}; J['foreL'] = J['armL'] + ARM * 0.112; J['handL'] = J['foreL'] + FORE * 0.100
BACK = unit(V(0.57, 0.81, 0.12) - FORE * float(V(0.57, 0.81, 0.12) @ FORE)); SIDE = np.cross(FORE, BACK)      # the back of the left hand, and where its thumb is


# ---- the head ------------------------------------------------------------------------------------------------------------------
EYE = V(0.136, 0.874, 0.158); EYE_R = V(0.119, 0.126, 0.075); EYE_T = turned(20, -6, 0)
MW, MY = 0.122, 0.752                     # half the width of the grin, and how high the middle of its upper edge lies


def eye_at(m): return (m - EYE) @ EYE_T.T.T
def eye_hole(m):
    """The opening of the lids, seen from the front of the eye: an egg, cut off below by the cheek that is pushed up by all that grinning."""
    q = eye_at(m); x, y = q[:, 0], q[:, 1]; e = np.sqrt((x / 0.086) ** 2 + ((y - 0.002) / 0.095) ** 2 + 1e-9); d = (e - 1) * 0.087; low = -0.049 - 0.16 * x - 1.5 * (x - 0.01) ** 2; return inside(d, low - y, 0.012), q
def grin(p, x=None):
    """The upper and the lower edge of the open mouth there."""
    u = np.clip(np.abs(p[:, 0] if x is None else x) / MW, 0, 1.4); top = MY + 0.026 * u ** 2.2; low = MY + 0.026 - 0.148 * np.sqrt(np.clip(1 - np.minimum(u, 1) ** 2.3, 0, 1)); return top, low
def mouth_hole(p):
    top, low = grin(p); y = p[:, 1]; u = np.abs(p[:, 0]) / MW; d = np.maximum(y - top, low - y); return np.maximum(d, (u - 1) * MW)


def skull(m):
    d = egg(m, (0, 0.876, -0.062), (0.288, 0.262, 0.246)); d = both(d, egg(m, (0, 0.920, 0.036), (0.262, 0.228, 0.218)), 0.036)
    d = both(d, egg(m, (0.186, 0.757, 0.080), (0.130, 0.098, 0.128)), 0.075); d = both(d, egg(m, (0, 0.772, 0.135), (0.185, 0.092, 0.132)), 0.070); d = both(d, egg(m, (0, 0.676, 0.076), (0.256, 0.094, 0.176)), 0.060)
    return d


def head(p):
    m = mir(p); d = skull(m)
    d = both(d, egg(m, (0, 0.829, 0.243), (0.058, 0.032, 0.033)), 0.060)                       # the snout
    hole, q = eye_hole(m); front = 0.06 - p[:, 2]; lid = np.maximum(egg(q, (0, 0, 0), EYE_R + F(0.0062)), np.maximum(np.abs(hole - 0.0085) - 0.0085, 0.01 - q[:, 2])); d = both(d, lid, 0.014)          # the rim of the lids lies on the eyeball
    d = cut(d, np.maximum(hole, -q[:, 2] - 0.01), 0.006)
    # the grin: a room behind it, soft lips round it, and a dimple at each end
    f = mouth_hole(p); d = both(d, inside(d - 0.0045, np.maximum(f - 0.013, front), 0.010), 0.014); room = np.maximum(f, 0.105 - p[:, 2]); d = cut(d, room, 0.007)
    r = rope(m, [(MW - 0.004, MY + 0.040, 0.250, 0.0045), (MW + 0.010, MY + 0.026, 0.240, 0.0060), (MW + 0.018, MY + 0.004, 0.225, 0.0040)], 8, reach=0.06); d = cut(d, r, 0.012)
    for x, y in ((0.0, 0.0),): d = d + F(0.0055) * np.exp(-((p[:, 1] - 0.594 - 1.6 * p[:, 0] ** 2) / 0.0075) ** 2) * np.exp(-(p[:, 0] / 0.050) ** 4) * ss(0.10, 0.18, p[:, 2])      # under the lower lip
    # nostrils, and two folds over them because he means it
    d = cut(d, rope(m, [(0.0165, 0.8335, 0.300, 0.0025), (0.0250, 0.8390, 0.288, 0.0052), (0.0335, 0.8335, 0.272, 0.0030)], 8, reach=0.05), 0.005)
    for y, w, a in ((0.866, 0.050, 0.0050), (0.879, 0.036, 0.0035)): d = d + F(a) * np.exp(-((p[:, 1] - y + 5.0 * p[:, 0] ** 2) / 0.0055) ** 2) * np.exp(-(p[:, 0] / w) ** 4) * ss(0.1, 0.2, p[:, 2])
    return d


BROW = curve([(0.034, 0.938, 0.0030), (0.056, 0.946, 0.0120), (0.096, 0.975, 0.0175), (0.146, 1.007, 0.0195), (0.193, 1.013, 0.0165), (0.228, 0.994, 0.0090), (0.254, 0.957, 0.0020)], 6)
def brow2(m):
    """The brow as it is drawn: how far one is from its edge, seen from the front."""
    best = np.full(len(m), 1e3, F); q = m[:, :2]
    for a, b in zip(BROW[:-1], BROW[1:]): d = b[:2] - a[:2]; w = q - a[:2]; t = np.clip((w @ d) / max(float(d @ d), 1e-12), 0, 1); best = np.minimum(best, length(w - t[:, None] * d) - (a[2] + (b[2] - a[2]) * t))
    return best
def brows(p): m = mir(p); return inside(skull(m) - 0.0085, np.maximum(brow2(m), 0.02 - p[:, 2]), 0.007)


# ---- the rest of him -----------------------------------------------------------------------------------------------------------
def along(at, *a): return [at + FORE * F(f) + SIDE * F(s) + BACK * F(b) for f, s, b in a]
def arm(m):
    a, b, c = J['armL'], J['foreL'], J['handL']; d = rope(m, [(*(a - ARM * 0.060), 0.050), (*a, 0.0520), (*(a + ARM * 0.06), 0.0505), (*(b + V(-0.004, -0.004, -0.004)), 0.0500), (*(b + FORE * 0.055), 0.0535), (*c, 0.0500), (*(c + FORE * 0.03), 0.047)], 26)
    e = along(c, (0.046, 0.002, 0.004))[0]; T = np.stack([FORE, SIDE, BACK], 1); d = both(d, egg(m, e, (0.058, 0.058, 0.046), T), 0.022)
    for s, l in ((0.034, 0.054), (0.0, 0.061), (-0.033, 0.052)):
        q = along(c, (0.066, s, 0.004), (0.066 + l * 0.55, s * 1.06, 0.000), (0.066 + l * 0.92, s * 1.05, -0.018)); d = both(d, rope(m, [(*q[0], 0.0265), (*q[1], 0.0262), (*q[2], 0.0230)], 16), 0.010)
    q = along(c, (0.018, 0.030, -0.006), (0.044, 0.062, -0.012), (0.070, 0.076, -0.024)); d = both(d, rope(m, [(*q[0], 0.029), (*q[1], 0.0295), (*q[2], 0.0265)], 16), 0.012)
    for k, w, z in ((J['foreL'], ARM, 0.0045), (J['handL'] + FORE * 0.004, FORE, 0.0030)): t = (m - k) @ w; o = (m - k) @ BACK; d = d + F(z) * np.exp(-(t / 0.007) ** 2) * ss(0.02, -0.03, o) * (length(m - k) < 0.09)      # where he bends
    return d
def leg(m):
    a, b, c = J['thighL'], J['shinL'], J['footL']; d = rope(m, [(*(a + V(-0.012, 0.045, 0)), 0.080), (*a, 0.0865), (*b, 0.0740), (*(c + V(0, 0.012, 0)), 0.0685)], 34)
    f = m - V(0.126, 0, 0); f = np.stack([f[:, 0] * math.cos(0.17) - f[:, 2] * math.sin(0.17), f[:, 1], f[:, 0] * math.sin(0.17) + f[:, 2] * math.cos(0.17)], 1)
    foot = egg(f, (0, 0.046, 0.052), (0.088, 0.060, 0.106))
    for x, z in TOES: foot = both(foot, egg(f, (x, 0.040, z - 0.022), (0.036, 0.043, 0.045)), 0.012)
    d = both(d, foot, 0.036); d = cut(d, p_below(m, 0.0), 0.008); return d
def p_below(m, y): return m[:, 1] - F(y)
TOES = ((-0.054, 0.128), (0.0, 0.146), (0.054, 0.128))
def claws(m):
    f = m - V(0.126, 0, 0); f = np.stack([f[:, 0] * math.cos(0.17) - f[:, 2] * math.sin(0.17), f[:, 1], f[:, 0] * math.sin(0.17) + f[:, 2] * math.cos(0.17)], 1); d = None
    for x, z in TOES:
        q = f - V(x * 1.02, 0.019, z + 0.004); w = 1 - 0.34 * np.clip(q[:, 1] / 0.045, -0.2, 1); e = np.stack([q[:, 0] / w, q[:, 1], q[:, 2] / w], 1); k = egg(e @ turned(0, 14, 0), (0, 0, 0), (0.0315, 0.0470, 0.0370)); d = k if d is None else np.minimum(d, k)
    return cut(d, p_below(m, 0.001), 0.006)
def trunk(p): d = egg(p, (0, 0.390, -0.010), (0.176, 0.190, 0.135)); return both(d, rod(p, (0, 0.50, -0.004), (0, 0.65, 0.006), 0.082, 0.078), 0.05)


def skin(p):
    m = mir(p); h = head(p); d = both(h, trunk(p), 0.020); d = both(d, arm(m), 0.028); d = both(d, leg(m), 0.030); return d


# ---- what he wears, always ---------------------------------------------------------------------------------------------------
ROWS = (0.532, 0.398, 0.272)
def plastron(p):
    m = mir(p); x, y = p[:, 0], p[:, 1]; d = egg(p, (0, 0.380, 0.000), (0.198, 0.200, 0.180)); d = both(d, egg(p, (0, 0.450, 0.024), (0.168, 0.130, 0.142)), 0.05); d = inside(d, 0.030 - p[:, 2], 0.014)
    L = lines(p); g = L.min(0); return d + F(0.0070) * np.exp(-(g / 0.0042) ** 2) - F(0.0100) * cushion(L, 0.034)
def cushion(L, wide): return np.prod(1 - np.exp(-(np.minimum(L, 1) / F(wide)) ** 2), 0)
def lines(p):
    """How far it is to each of the lines between the plates of his belly."""
    x, y = p[:, 0], p[:, 1]; u = np.abs(x); far = F(1e3); L = [np.where(y > ROWS[0], far, np.abs(x - 0.10 * (y - 0.40) ** 2 * np.sign(0.4 - y)))]
    for i, h in enumerate(ROWS): L.append(np.abs(y - (h + (0.75 if i == 0 else 0.35 if i == 1 else 0.55) * u * u)))
    L.append(np.where((y > ROWS[2] + 0.02) & (y < ROWS[0]) & (u > 0.10), np.abs(length(np.stack([u / 0.180, (y - 0.385) / 0.225], 1)) - 1) * 0.18, far)); return np.stack(L).astype(F)
def groove(p): return lines(p).min(0)


# the plates of the shell: each point belongs to the nearest of these, seen from behind
SCUTES = [(0, 0.555), (0, 0.415), (0, 0.270), (0.118, 0.500), (0.128, 0.350), (0.075, 0.180), (0.052, 0.640), (0.205, 0.590), (0.225, 0.425), (0.205, 0.250), (0.150, 0.150)]
SCUTES = V(*[s for a, b in SCUTES for s in ([(a, b)] if a == 0 else [(a, b), (-a, b)])])
def dome(p): return inside(egg(p, (0, 0.392, -0.070), (0.236, 0.246, 0.178)), p[:, 2] + 0.052, 0.012)
def scutes(p):
    """How far to the next groove, and which plate it is."""
    q = p[:, :2] * V(1, 1); z = np.clip((p[:, 2] + 0.07) / -0.178, 0, 1); q = (q - V(0, 0.392)) * (1 + 0.16 * (1 - z))[:, None] + V(0, 0.392); d = np.stack([length(q - s) for s in SCUTES]); i = np.argsort(d, 0)[:2]; a = np.take_along_axis(d, i, 0); s = SCUTES[i[0]] - SCUTES[i[1]]; return ((a[1] ** 2 - a[0] ** 2) / (2 * np.maximum(length(s), 1e-4))).astype(F), i[0], a[0]
def edges(p, many=7):
    """How far it is to the grooves between its own plate and each of the next ones."""
    z = np.clip((p[:, 2] + 0.07) / -0.178, 0, 1); q = (p[:, :2] - V(0, 0.392)) * (1 + 0.16 * (1 - z))[:, None] + V(0, 0.392); d = np.stack([length(q - s) for s in SCUTES]); i = np.argsort(d, 0)[:many]; a = np.take_along_axis(d, i, 0); return np.stack([(a[j] ** 2 - a[0] ** 2) / (2 * np.maximum(length(SCUTES[i[0]] - SCUTES[i[j]]), 1e-4)) for j in range(1, many)]).astype(F)
def carapace(p): L = edges(p); g = L.min(0); return dome(p) - F(0.020) * cushion(L, 0.034) + F(0.006) * np.exp(-(g / 0.0042) ** 2)
def ringline(): return [(0.226 * math.sin(a), 0.388 + 0.238 * math.cos(a) , -0.052 - 0.010 * math.cos(a), 0.027 - 0.002 * abs(math.sin(a))) for a in np.linspace(-0.25, 2 * math.pi + 0.25, 27)]
def joints(t, n, deep=0.0042, wide=0.045): q = t * n; q = np.abs(q - np.round(q)); return F(deep) * np.exp(-(q / wide) ** 2)
def rim(p):
    d, t = rope(p, ringline(), 6, True); return d + joints(t, 15.0)
STRAP = [(0.112, 0.600, -0.070, 0.0225), (0.122, 0.612, -0.010, 0.0225), (0.130, 0.590, 0.066, 0.0220), (0.145, 0.528, 0.124, 0.0220), (0.172, 0.448, 0.136, 0.0220), (0.204, 0.392, 0.100, 0.0220), (0.226, 0.372, 0.036, 0.0225), (0.232, 0.372, -0.050, 0.0230)]
def straps(p): d, t = rope(mir(p), STRAP, 8, True, reach=0.08); return d + joints(t, 7.0, 0.0024, 0.045)
def armour(p): return np.minimum(np.minimum(plastron(p), carapace(p)), np.minimum(rim(p), straps(p)))


# ---- inside the mouth ----------------------------------------------------------------------------------------------------------
def teeth(p):
    """One bright band under the upper lip, with a small fang at each end, as it is drawn."""
    m = mir(p); top, low = grin(p); u = m[:, 0]; z = 0.247 - 2.6 * u * u; y = p[:, 1]; h = 0.0245 - 0.005 * (u / MW) ** 2; h = h + 0.0115 * np.clip(1 - np.abs(u - 0.079) / 0.0125, 0, 1) ** 0.8; e = np.stack([np.maximum(top - h - y, y - top - 0.02), np.abs(p[:, 2] - z) - 0.009, u - MW * 0.93], 1); r = 0.005; e = e + F(r); return length(np.maximum(e, 0)) + np.minimum(e.max(1), 0) - F(r)
def tongue(p):
    m = mir(p); d = both(egg(m, (0.030, 0.664, 0.174), (0.060, 0.038, 0.080)), egg(p, (0, 0.644, 0.130), (0.088, 0.040, 0.090)), 0.030); return d + F(0.006) * np.exp(-(p[:, 0] / 0.008) ** 2) * ss(0.655, 0.69, p[:, 1])


# ---- paint ----------------------------------------------------------------------------------------------------------------------
LIME, LIT, YELLOW, SHADE, SPOT, SPOT2 = C('#98D400'), C('#B4E608'), C('#E6E60C'), C('#68A804'), C('#468412'), C('#5E9A10'); BLUSH = C('#FF9408'); BROW_D, BROW_L = C('#0E4A14'), C('#2C8A1C'); MAROON = C('#C41C32')
def on_head(yaw, pitch):
    a, b = math.radians(yaw), math.radians(pitch); return V(0, 0.885, -0.02) + V(math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)) * 0.262
HEAD_SPOTS = [(-12, 66, 0.052, 1.5), (18, 70, 0.032, 1.4), (-36, 52, 0.036, 1.4), (-12, 48, 0.026, 1.3), (11, 52, 0.021, 1.3), (30, 58, 0.013, 1.1), (3, 42, 0.009, 1.0), (-56, 62, 0.018, 1.2),
    (-112, 20, 0.040, 1.0), (-134, 2, 0.032, 1.0), (-104, -8, 0.034, 1.0), (-92, 36, 0.015, 1.0), (-88, 24, 0.011, 1.0), (-120, -22, 0.017, 1.0), (-96, -24, 0.010, 1.0), (118, 26, 0.040, 1.0), (100, 6, 0.028, 1.0), (134, 4, 0.034, 1.0), (94, 38, 0.015, 1.0), (112, -16, 0.018, 1.0), (92, -8, 0.010, 1.0), (160, 40, 0.044, 1.2), (-160, 44, 0.032, 1.0), (180, 14, 0.036, 1.1), (178, 66, 0.030, 1.3), (-152, 18, 0.018, 1.0), (152, 14, 0.015, 1.0)]
def limb_spots():
    a, b, w = J['armL'], J['foreL'], J['handL']; out = []
    for t, s, o, r in ((0.010, 0.4, 0.92, 0.022), (0.040, -0.25, 0.97, 0.017), (0.036, 0.75, 0.66, 0.011)): out.append((a + ARM * t + (BACK * o + SIDE * s) * 0.052, r))
    for t, s, o, r in ((0.030, -0.35, 0.93, 0.024), (0.066, 0.25, 0.97, 0.017), (0.060, -0.70, 0.7, 0.012), (0.022, 0.45, 0.9, 0.012)): out.append((b + FORE * t + (BACK * o + SIDE * s) * 0.053, r))
    for y, an, r in ((0.262, 40, 0.026), (0.212, 62, 0.030), (0.226, 18, 0.013), (0.172, 40, 0.012), (0.268, 74, 0.014), (0.190, 96, 0.018), (0.250, 118, 0.024), (0.286, 14, 0.012)): q = math.radians(an); out.append((V(0.104 + 0.078 * math.sin(q), y, 0.020 + 0.078 * math.cos(q)), r))
    return out
LIMB_SPOTS = limb_spots()


def paint_skin(p, n):
    """-> colour (as light), how dull, how metallic."""
    m = mir(p); y = p[:, 1]; N = len(p); c = np.tile(LIME, (N, 1)); big = noise(p, 0.14, 3) * 0.5 + 0.5; fine = noise(p, 0.018, 5); hd = ss(0.575, 0.620, y) if True else 1
    c = lay(c, LIT, 0.35 * ss(0.2, 0.9, n[:, 1]) + 0.12 * big); c = lay(c, SHADE, 0.42 * ss(0.05, 0.9, -n[:, 1])); c = c * (1 + 0.035 * fine)[:, None]
    # the lower face, the throat and the insides of the arms are lighter
    f = np.exp(-(length((m - V(0.0, 0.712, 0.22)) / V(0.285, 0.140, 0.24))) ** 2.4); c = lay(c, YELLOW, 0.95 * f * hd); c = lay(c, YELLOW, 0.75 * ss(0.045, 0.02, np.abs(p[:, 0])) * ss(0.02, 0.06, p[:, 2]) * ss(0.64, 0.60, y) * ss(0.52, 0.56, y))
    b = m - V(0.196, 0.795, 0.175); b = np.exp(-((b[:, 0] / 0.085) ** 2 + ((b[:, 1] - 0.12 * b[:, 0]) / 0.043) ** 2 + (b[:, 2] / 0.13) ** 2) ** 1.25); c = lay(c, BLUSH, 0.92 * b)
    # spots
    s = np.full(N, 1e3, F); size = np.zeros(N, F)
    for a, e, r, w in HEAD_SPOTS:
        k = on_head(a, e); u = unit(k - V(0, 0.885, -0.02)); side = unit(np.cross(V(0, 1, 0), u) if abs(u[1]) < 0.98 else V(1, 0, 0)); up = np.cross(u, side); q = p - k; d = np.sqrt((q @ side / w) ** 2 + (q @ up) ** 2 + (0.5 * (q @ u)) ** 2) - r; d = np.where(y > 0.60, d, 1e3); s = np.minimum(s, d); size = np.where(d < 0, r, size)
    for k, r in LIMB_SPOTS: d = length(m - k) - F(r); s = np.minimum(s, d); size = np.where(d < 0, r, size)
    k = ss(0.0012, -0.0012, s + 0.0010 * fine); c = lay(c, lay(np.tile(SPOT, (N, 1)), SPOT2, 0.45 * ss(-0.002, -0.022, s) + 0.2 * big), 0.94 * k)
    # what is drawn in ink: the rims of the lids, thick above; the lips
    hole, q = eye_hole(m); ink = ss(0.0135, 0.0115, hole) * ss(-0.050, -0.030, q[:, 1] - 0.25 * q[:, 0]) * (q[:, 2] > -0.02) * (y > 0.7); wide = 0.0045 + 0.0085 * ss(-0.03, 0.06, q[:, 1]); ink = ss(wide + 0.0012, wide - 0.0012, hole) * (q[:, 2] > -0.03) * (y > 0.7); c = lay(c, C('#120A0A'), ink)
    f = mouth_hole(p); lip = ss(0.0050, 0.0030, f) * (p[:, 2] > 0.09) * (y > 0.58) * (y < 0.80); c = lay(c, C('#5E1016'), lip); deep = ss(0.225, 0.150, p[:, 2] + 1.5 * p[:, 0] ** 2) * ss(0.004, -0.001, f) * (p[:, 2] > 0.05) * (y > 0.58) * (y < 0.80); c = lay(c, lay(np.tile(MAROON, (N, 1)), C('#8A1024'), ss(0.17, 0.11, p[:, 2])), np.maximum(deep, ss(0.0015, -0.0005, f) * (p[:, 2] > 0.05) * (y > 0.58) * (y < 0.80)))
    nos = rope(m, [(0.0165, 0.8335, 0.300, 0.0025), (0.0250, 0.8390, 0.288, 0.0052), (0.0335, 0.8335, 0.272, 0.0030)], 8, reach=0.05); c = lay(c, C('#16200A'), ss(0.0020, 0.0, nos))
    rough = 0.36 + 0.04 * fine + 0.10 * ink - 0.04 * k; return c, rough.astype(F), np.zeros(N, F)
def paint_brow(p, n): m = mir(p); e = brow2(m); c = lay(np.tile(BROW_D, (len(p), 1)), BROW_L, ss(-0.2, 0.9, n[:, 1]) * ss(0.0, -0.010, e)); c = lay(c, C('#0B2410'), ss(-0.0035, -0.0010, e) * ss(0.35, -0.2, n[:, 1])); return c, np.full(len(p), 0.45, F), np.zeros(len(p), F)
def paint_claw(p, n): c = lay(np.tile(C('#FCDF92'), (len(p), 1)), C('#FFF6D8'), ss(0.02, 0.06, p[:, 1])); c = lay(c, C('#D9B573'), 0.55 * ss(0.022, 0.0, p[:, 1])); return c, np.full(len(p), 0.26, F), np.zeros(len(p), F)
def paint_plastron(p, n):
    g = groove(p); y = p[:, 1]; c = lay(np.tile(C('#FFD21C'), (len(p), 1)), C('#FFAA00'), 0.80 * ss(0.50, 0.20, y) + 0.12 * noise(p, 0.05, 2)); c = lay(c, C('#FFEC6A'), 0.8 * np.exp(-((g - 0.0125) / 0.0042) ** 2) * ss(-0.3, 0.5, n[:, 1])); c = lay(c, C('#DC7C08'), 0.6 * ss(0.010, 0.004, g)); c = lay(c, C('#6E3004'), ss(0.0050, 0.0032, g)); return c, 0.30 + 0.25 * ss(0.007, 0.004, g), np.zeros(len(p), F)
def paint_carapace(p, n):
    g, i, r = scutes(p); rings = 0.5 + 0.5 * np.sin(g * 900 + 3 * noise(p, 0.05, 4)); streak = noise(np.stack([np.arctan2(p[:, 1] - SCUTES[i][:, 1], p[:, 0] - SCUTES[i][:, 0]) * 0.05, r * 0.15, i.astype(F)], 1), 0.012, 7) * 0.5 + 0.5
    c = lay(np.tile(C('#B23E04'), (len(p), 1)), C('#6A2004'), 0.75 * ss(0.3, -0.9, n[:, 1])); c = lay(c, C('#E86C0C'), 0.55 * ss(0.2, 0.9, n[:, 1]) + 0.18 * streak); c = lay(c, C('#8A3209'), 0.05 * rings); c = lay(c, C('#F79A3A'), 0.55 * np.exp(-((g - 0.0125) / 0.0045) ** 2)); c = lay(c, C('#2A0D05'), ss(0.0068, 0.0042, g)); return c, 0.20 + 0.35 * ss(0.007, 0.004, g) + 0.02 * rings, np.zeros(len(p), F)
def paint_rim(p, n, t=None, k=15.0):
    if t is None: _, t = rope(p, ringline(), 6, True)
    q = np.abs(t * k - np.round(t * k)); c = lay(np.tile(C('#FFB010'), (len(p), 1)), C('#E27C00'), 0.75 * ss(0.3, -0.8, n[:, 1])); c = lay(c, C('#FFCE40'), 0.45 * ss(0.4, 0.95, n[:, 1])); c = lay(c, C('#8A4A0E'), ss(0.055, 0.030, q)); return c, 0.28 + 0.25 * ss(0.055, 0.030, q), np.zeros(len(p), F)
def paint_strap(p, n): _, t = rope(mir(p), STRAP, 8, True, reach=0.08); return paint_rim(p, n, t, 7.0)
def paint_teeth(p, n): return lay(np.tile(C('#FFFFFF'), (len(p), 1)), C('#C9CEDC'), 0.5 * ss(0.0, 0.03, p[:, 1] - grin(p)[0] + 0.012)), np.full(len(p), 0.18, F), np.zeros(len(p), F)
def paint_tongue(p, n): c = lay(np.tile(C('#FF4A66'), (len(p), 1)), C('#C22844'), 0.8 * np.exp(-(p[:, 0] / 0.006) ** 2) * ss(0.655, 0.69, p[:, 1])); return c, 0.24 + 0.05 * noise(p, 0.006, 3), np.zeros(len(p), F)
def eyeball(s=1, rings=36, round_=96):
    """One eyeball: a flat dome cut off a little behind the edge of the lids, so that nothing of it can look out anywhere. -> places, triangles, normals, and where on the eye (metres) each place lies"""
    a = np.linspace(0, 2 * np.pi, round_, endpoint=False); way = np.stack([np.cos(a), np.sin(a)], 1); far = np.full(round_, 0.02); Q = lambda xy: V(0, 0, 0) + np.stack([xy[:, 0], xy[:, 1], np.zeros(len(xy))], 1).astype(F) @ EYE_T.T + EYE
    for _ in range(40): far = np.clip(far + np.clip(0.0095 - eye_hole(Q(way * far[:, None]))[0], -0.02, 0.02) * 0.6, 0.01, 0.104)
    k = np.linspace(0, 1, rings) ** 0.85; xy = (way[None] * (far[None] * k[:, None])[..., None]).reshape(-1, 2); z = EYE_R[2] * np.sqrt(np.clip(1 - (xy[:, 0] / EYE_R[0]) ** 2 - (xy[:, 1] / EYE_R[1]) ** 2, 0.02, 1)); q = np.stack([xy[:, 0], xy[:, 1], z], 1).astype(F); n = q / EYE_R ** 2; n /= length(n)[:, None]
    i = (np.arange(rings - 1)[:, None] * round_ + np.arange(round_)[None]).ravel(); j = (np.arange(rings - 1)[:, None] * round_ + (np.arange(round_)[None] + 1) % round_).ravel(); t = np.vstack([np.stack([i, j + round_, j], 1), np.stack([i, i + round_, j + round_], 1)]); p = q @ EYE_T.T + EYE; n = n @ EYE_T.T
    if s < 0: p = p * V(-1, 1, 1); n = n * V(-1, 1, 1); t = t[:, ::-1]
    return p.astype(F), t, n.astype(F), xy * [s, 1] + [s * 0.020, 0.004]
def eye_paint(x, y):
    """The eye as it is drawn, in metres from its middle: a brown iris with a dark ring, black pupil, an ember of orange below, and two lights that never leave it."""
    x, y = x / 1.07, y / 1.07; N = len(x); r = np.hypot(x, y); c = np.tile(C('#FFFFFF'), (N, 1)); c = lay(c, C('#B9C0D0'), 0.65 * ss(0.045, 0.080, y)); R = 0.0530
    i = lay(np.tile(C('#6B2A0A'), (N, 1)), C('#F08A1C'), ss(0.012, -0.044, y) * ss(0.022, 0.040, r)); i = lay(i, C('#2A0D04'), ss(0.0, 0.040, y)); i = lay(i, C('#FFC05A'), 0.7 * np.exp(-((x - 0.018) ** 2 + (y + 0.035) ** 2) / 0.007 ** 2)); i = lay(i, C('#050202'), ss(0.0325, 0.0310, r)); i = lay(i, C('#0C0504'), ss(R - 0.0055, R - 0.0035, r)); c = lay(c, i, ss(R + 0.0007, R - 0.0007, r))
    for a, b, s in ((-0.023, 0.022, 0.0150), (0.024, 0.029, 0.0085)): c = lay(c, C('#FFFFFF'), ss(s + 0.0006, s - 0.0006, np.hypot(x - a, (y - b) * 0.9)))
    return c


# ---- bones and faces -----------------------------------------------------------------------------------------------------------------
AT = {**{k: v for k, v in J.items()}, **{k[:-1] + 'R': v * V(-1, 1, 1) for k, v in J.items() if k.endswith('L')}}
SHAPES = ['blink', 'half', 'squint', 'talk', 'smile', 'oh', 'tongue', 'brow_up', 'brow_down']; SIZE = dict(skin=1.0, shell=1.0)
BOX = dict(hips=0.26, spine=0.36, chest=0.38)        # his box moves as one, half with the hips and half with the chest: a shell does not bend


def boned(p, **w):
    from kit import I
    r = np.zeros((len(p), 21), F)
    for k, v in w.items(): r[:, I[k]] = v
    return r
def box_bones(p): return boned(p, **BOX)
def arm_bones(m, side):
    a = ss(-0.030, 0.030, (m - J['armL']) @ ARM); b = ss(-0.026, 0.026, (m - J['foreL']) @ unit(ARM + FORE)); c = ss(-0.020, 0.020, (m - J['handL']) @ FORE); s = (1 - a) * 0.6; return boned(m, **{'shoulder' + side: s, 'arm' + side: a * (1 - b), 'fore' + side: a * b * (1 - c), 'hand' + side: a * b * c, **{k: v * (1 - a) * 0.4 for k, v in BOX.items()}})
def foot_way(m): f = m - V(0.126, 0, 0); return f[:, 0] * math.sin(0.17) + f[:, 2] * math.cos(0.17)
def leg_bones(m, side):
    a = ss(0.040, -0.035, (m - J['thighL']) @ unit((0.1, 1, 0)) - 0.02); b = ss(0.034, -0.034, m[:, 1] - J['shinL'][1]); c = ss(0.022, -0.022, m[:, 1] - J['footL'][1] - 0.008); t = ss(0.080, 0.118, foot_way(m)) * c; return boned(m, **{'hips': 1 - a, 'thigh' + side: a * (1 - b), 'shin' + side: a * b * (1 - c), 'foot' + side: a * b * c * (1 - t), 'toes' + side: a * b * c * t})
def skin_bones(p):
    """Whatever part of him is nearest says which bones a place follows; where two meet they share it."""
    m = mir(p); d = np.stack([skull(m) - 0.004, trunk(p), arm(m), leg(m)]); w = np.exp(-np.clip(d - d.min(0), 0, 0.2) / 0.009); w = w / w.sum(0); n = ss(0.545, 0.600, p[:, 1]); r = boned(p, head=ss(0.592, 0.615, p[:, 1]), neck=1 - ss(0.592, 0.615, p[:, 1])) * w[0][:, None] + (box_bones(p) * (1 - n)[:, None] + boned(p, neck=n)) * w[1][:, None]; left = p[:, 0] >= 0
    for side, on in (('L', left), ('R', ~left)):
        if on.any(): r[on] += arm_bones(m[on], side) * w[2][on][:, None] + leg_bones(m[on], side) * w[3][on][:, None]
    return r / r.sum(1, keepdims=True)
def claw_bones(p):
    m = mir(p); r = np.zeros((len(p), 21), F)
    for side, on in (('L', p[:, 0] >= 0), ('R', p[:, 0] < 0)):
        if on.any(): r[on] = leg_bones(m[on], side)
    return r


CY, CZ = 0.80, 0.02        # round this his jaw turns
def shut(p, k):
    """The jaw comes up round an axis from ear to ear: what lies between the lips gets nearer to the upper one by k, and the skin below follows, less and less, from as far away as the throat; so none of it is stretched much."""
    u = np.abs(p[:, 0]); top, low = grin(p, np.minimum(u, MW)); wide = np.clip(top - low, 0, 1); y, z = p[:, 1], p[:, 2]; deep = ss(-0.006, -0.018, skull(mir(p))); a = np.arctan2(y - CY, z - CZ); r = np.maximum(np.hypot(y - CY, z - CZ), 0.10); lip = np.arctan2(low - CY, 0.235 - CZ); t = np.clip((lip - a) / 1.55, 0, 1); below = (1 - t) ** 2 * (1 + 2 * t); go = k * np.where(y > low, np.clip(top - y, 0, wide), wide * below) * (1 - ss(MW - 0.030, MW + 0.080, u)) * (1 - deep * ss(0.16, 0.06, z)) * ss(0.020, 0.007, skull(mir(p))) / np.clip(np.cos(np.clip(a, lip, 0.6)), 0.72, 1); go = np.where((z < -0.02) & (y > CY - 0.12), 0, go); b = a + go / r; q = p.copy(); R = np.hypot(y - CY, z - CZ); q[:, 1] = (CY + R * np.sin(b)).astype(F); q[:, 2] = (CZ + R * np.cos(b)).astype(F); return q
def lips(p, wide=0.0, up=0.0, out=0.0):
    """wide: how much wider the mouth gets. up: how far its corners go up."""
    m = mir(p); r = p.copy(); y = p[:, 1]; k = np.exp(-((y - 0.705) / 0.085) ** 4) * ss(0.05, 0.12, p[:, 2]); u = np.exp(-(np.maximum(m[:, 0] - MW, 0) / 0.055) ** 2); r[:, 0] += p[:, 0] * F(wide) * k * u; c = np.exp(-((m[:, 0] - MW) / 0.050) ** 2 - ((y - MY - 0.015) / 0.050) ** 2) * ss(0.05, 0.12, p[:, 2]); r[:, 1] += F(up) * c; r[:, 2] += F(out) * k * np.exp(-(p[:, 0] / 0.10) ** 2); return r.astype(F)
def cheeks(p, k): m = mir(p); r = p.copy(); r[:, 1] += F(k) * np.exp(-((m[:, 0] - 0.165) / 0.075) ** 2 - ((p[:, 1] - 0.785) / 0.030) ** 2) * ss(0.05, 0.12, p[:, 2]); return r
def staying(go):
    """Skin slides over the skull; it does not sink into it."""
    from odd_make import slide
    return lambda p: slide(p, go(p) - p, lambda q: skull(mir(q)))
FACE = dict(talk=staying(lambda p: shut(p, 0.68)), smile=staying(lambda p: cheeks(lips(p, 0.07, 0.014), 0.006)), oh=staying(lambda p: lips(shut(p, 0.22), -0.34, -0.010, 0.0)), squint=staying(lambda p: cheeks(p, 0.010)))


def lid_paint(p, n, f):
    """His lids are as green as he is; along the edge that comes down last there are lashes, one dark line."""
    m = mir(p); q = (m - EYE) @ EYE_T; h = eye_hole(m)[0]; c = lay(np.tile(C('#8FC018'), (len(p), 1)), C('#B4DE22'), ss(0.02, -0.05, q[:, 1])); low = -0.049 - 0.16 * q[:, 0] - 1.5 * (q[:, 0] - 0.01) ** 2; e = ss(0.0125, 0.0095, q[:, 1] - low) * ss(0.098, 0.077, np.abs(q[:, 0])); return lay(c, C('#120A0A'), e), np.full(len(p), 0.42, F), np.zeros(len(p), F), None
def grain(p):
    """Skin like fine leather: small round scales with soft furrows between them."""
    q = p / F(0.0060); q = q + F(0.35) * np.stack([noise(p, 0.02, 1), noise(p, 0.02, 2), noise(p, 0.02, 3)], 1); i = np.floor(q); best = np.full(len(p), 9.0, F); two = best.copy(); s = i.astype(np.int64)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                k = s + [a, b, c]; h = (k[:, 0] * 73856093) ^ (k[:, 1] * 19349663) ^ (k[:, 2] * 83492791); o = np.stack([(h >> 3) % 1009, (h >> 7) % 1013, (h >> 11) % 1019], 1).astype(F) / F(1010); d = length(q - (k + 0.15 + 0.7 * o).astype(F)); two = np.where(d < best, best, np.minimum(two, d)); best = np.minimum(best, d)
    return F(0.00010) * ss(0.0, 0.40, two - best) + F(0.00003) * noise(p, 0.0022, 8)
def rub(p, size=0.0045): return F(0.00004) * noise(p, size, 6) + F(0.00012) * noise(p, 0.020, 9)
def horn(p): g, i, r = scutes(p); return F(0.00004) * np.sin(g * 900 + 3 * noise(p, 0.05, 4)) * ss(0.008, 0.014, g) + rub(p)
def worn(paint, seed=1, rough=0.10):
    """What has been carried through hedges for years: hair-fine scratches and a little dust in the grooves."""
    def go(p, n, f):
        c, r, m = paint(p, n)[:3]; s = np.zeros(len(p), F)
        for i in range(3): w = unit(np.random.default_rng(seed * 5 + i).normal(size=3)); u = unit(np.cross(w, unit((0.3, 0.9, 0.2)))); v = np.cross(w, u); q = np.stack([p @ u / 0.0010, p @ w / 0.032, p @ v / 0.0010], 1).astype(F); s = np.maximum(s, ss(0.66, 0.95, np.abs(noise(q, 1.0, seed + i * 3))) * ss(0.1, 0.55, noise(p, 0.05, seed + i + 9)))
        d = np.clip(hollow(f, p, n, 0.006), 0, 1); c = lay(c, c * 1.18 + 0.01, 0.22 * s); c = lay(c, C('#3A2408'), 0.35 * ss(0.15, 0.7, d)); return c, np.clip(r + rough * s + 0.2 * ss(0.2, 0.7, d), 0.05, 1).astype(F), m, None
    return go
def plain(paint): return lambda p, n, f: (*paint(p, n)[:3], None)


def pieces():
    from kit import Piece
    from odd_make import Eye2, slide
    M = sys.modules[__name__]; fine = lambda p: np.clip(0.80 * ss(0.10, 0.17, p[:, 2]) * ss(0.60, 0.66, p[:, 1]) * ss(1.0, 0.95, p[:, 1]) * ss(0.26, 0.20, np.abs(p[:, 0])) + 0.10, 0, 0.9); up = lambda a, b: (lambda p: slide(p, np.stack([np.zeros(len(p)), a + (b - a) * np.clip(np.abs(p[:, 0]) / 0.24, 0, 1), np.zeros(len(p))], 1), lambda q: skull(mir(q))))
    L = [Piece('skin', skin, ((-0.45, -0.02, -0.34), (0.45, 1.20, 0.36)), 0.0030, 29000, plain(paint_skin), grain, skin_bones, FACE, sheet='skin', cares=fine),
         Piece('brows', brows, ((-0.30, 0.90, 0.05), (0.30, 1.06, 0.32)), 0.0022, 1800, plain(paint_brow), rub, 'head', dict(brow_up=up(0.020, 0.012), brow_down=up(-0.013, 0.002), smile=up(0.006, 0.004)), sheet='skin'),
         Piece('teeth', teeth, ((-0.15, 0.68, 0.12), (0.15, 0.83, 0.30)), 0.0020, 1000, plain(paint_teeth), None, 'head', dict(oh=FACE['oh'], smile=FACE['smile']), sheet='shell'),
         Piece('tongue', tongue, ((-0.12, 0.58, 0.0), (0.12, 0.73, 0.28)), 0.0026, 1200, plain(paint_tongue), lambda p: F(0.0002) * noise(p, 0.0035, 5), 'head', dict(talk=lambda p: (p - V(0, 0.640, 0.10)) * V(0.95, 0.46, 0.66) + V(0, 0.684, 0.092), oh=lambda p: (p - V(0, 0.65, 0.1)) * V(0.70, 0.9, 0.86) + V(0, 0.655, 0.095), tongue=lambda p: p + np.stack([np.zeros(len(p)), -0.050 * ss(0.18, 0.27, p[:, 2]) - 0.004, 0.055 * ss(0.05, 0.24, p[:, 2])], 1).astype(F)), sheet='shell'),
         Piece('plastron', plastron, ((-0.25, 0.15, -0.02), (0.25, 0.62, 0.22)), 0.0022, 6000, worn(paint_plastron, 2), rub, box_bones, sheet='shell'), Piece('carapace', carapace, ((-0.30, 0.10, -0.30), (0.30, 0.68, 0.0)), 0.0026, 8000, worn(paint_carapace, 3), horn, box_bones, sheet='shell'),
         Piece('rim', rim, ((-0.30, 0.10, -0.12), (0.30, 0.68, 0.02)), 0.0024, 4600, worn(paint_rim, 4), rub, box_bones, sheet='shell'), Piece('straps', straps, ((-0.30, 0.30, -0.12), (0.30, 0.68, 0.20)), 0.0022, 3600, worn(paint_strap, 5), rub, box_bones, sheet='shell'),
         Piece('claws', lambda p: claws(mir(p)), ((-0.26, -0.01, 0.05), (0.26, 0.10, 0.26)), 0.0020, 2400, worn(paint_claw, 6, 0.05), None, claw_bones, sheet='shell')]
    L[0].over = lambda q: skull(mir(q))
    for side in (1, -1): L.append(Eye2(M, side).lid()); L[-1].paint = lid_paint; L[-1].sheet = 'skin'
    return L
EYES = ((0.020, 0.004), 0.0090, 0.07)            # where the iris sits in its eye, how far the eye goes on behind the lids, how wet it is
NOTES = dict(tongue_out=False, head=[0.355, 0.30, 0.305], tummy=[0.285, 0.30, 0.235])			# how wide he is where a fist may come too near (FriendPose)
