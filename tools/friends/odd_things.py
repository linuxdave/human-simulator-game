"""What Billy's Turtle has besides himself: the small shell in his left hand, and for the bakery a flat white cap and an apron with flour on it. Without them he looks as in his drawing.
   blend -P tools/friends/odd_things.py -- [--size 1024]
In the game: FriendHand.give(him, "shell", true)   FriendWear.put_on(him, "cap")   FriendWear.put_on(him, "apron")"""
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit
import turtle as T
from turtle import C, lay, unit, mir, J, FORE, BACK, SIDE, cushion, box_bones
from odd_make import bake2, near


# ---- the shell in his hand: as brown and as shiny as his own, with a cream rim -----------------------------------------------------------
R = 0.088; TOP = unit(-BACK * F(0.97) + FORE * F(0.10) + SIDE * F(0.10)); X_ = unit(FORE - TOP * float(FORE @ TOP)); Z_ = np.cross(X_, TOP); TURN = np.stack([X_, TOP, Z_], 1).astype(F); MID = J['handL'] + FORE * F(0.052) + TOP * F(0.060)
SIX = [(0, 1, 0)] + [(math.sin(0.93) * math.cos(a), math.cos(0.93), math.sin(0.93) * math.sin(a)) for a in np.arange(6) * math.pi / 3] + [(math.sin(1.62) * math.cos(a), math.cos(1.62), math.sin(1.62) * math.sin(a)) for a in np.arange(6) * math.pi / 3 + math.pi / 6] + [(math.sin(1.62) * math.cos(a), math.cos(1.62), math.sin(1.62) * math.sin(a)) for a in np.arange(6) * math.pi / 3]
SIX = np.array([np.asarray(v) / np.linalg.norm(v) for v in SIX], F)
def in_hand(p): return (p - MID) @ TURN
def plates(q):
    """How far it is to the next groove between two plates, and which plate it is."""
    u = q / np.maximum(length(q), 1e-6)[:, None]; a = np.arccos(np.clip(u @ SIX.T, -1, 1)); o = np.sort(a, 1); return ((o[:, 1] - o[:, 0]) * 0.5 * R).astype(F), a.argmin(1)
def bowl(p): q = in_hand(p); g, _ = plates(q); d = inside(egg(q, (0, 0, 0), (R, R * 0.96, R)), -0.004 - q[:, 1], 0.006); return d - F(0.0085) * (1 - np.exp(-(g / 0.011) ** 2)) + F(0.0030) * np.exp(-(g / 0.0026) ** 2)
def band(p): q = in_hand(p); return length(np.stack([(np.hypot(q[:, 0], q[:, 2]) - R * 1.00) * 0.92, (q[:, 1] + 0.010) * 0.80], 1)) - F(0.0155)
def under(p): q = in_hand(p); d = inside(egg(q, (0, -0.008, 0), (R * 0.93, 0.034, R * 0.93)), q[:, 1] + 0.010, 0.004); g = np.minimum(np.abs(q[:, 0]), np.abs(np.abs(q[:, 2]) - 0.030)); return d + F(0.0032) * np.exp(-(g / 0.0030) ** 2)
def paint_bowl(p, n, f):
    q = in_hand(p); g, i = plates(q); N = len(p); c = np.array([C('#A8430C'), C('#B24D10'), C('#9C3A0A'), C('#B85412')], F)[i % 4]; a = noise(p, 0.022, 3) * 0.5 + 0.5; c = lay(c, C('#E27C1E'), 0.75 * ss(0.006, 0.026, g) * (0.55 + 0.45 * a)); c = lay(c, C('#3A1405'), 0.95 * ss(0.0052, 0.0022, g)); return c, np.clip(0.24 + 0.10 * (a - 0.5), 0, 1).astype(F), np.zeros(N, F)
def paint_band(p, n, f): q = in_hand(p); a = np.arctan2(q[:, 2], q[:, 0]); s = np.abs(np.sin(a * 6)); c = lay(np.tile(C('#FFF0BE'), (len(p), 1)), C('#E3B763'), 0.8 * ss(-0.004, -0.022, q[:, 1])); return lay(c, C('#C79748'), 0.5 * ss(0.06, 0.02, s)), np.full(len(p), 0.30, F), np.zeros(len(p), F)
def paint_under(p, n, f): q = in_hand(p); g = np.minimum(np.abs(q[:, 0]), np.abs(np.abs(q[:, 2]) - 0.030)); return lay(np.tile(C('#FFBE2E'), (len(p), 1)), C('#A8650C'), 0.9 * ss(0.0050, 0.0020, g)), np.full(len(p), 0.32, F), np.zeros(len(p), F)


# ---- the cap: flat, white, a little to one side ------------------------------------------------------------------------------------------
CAP = V(0.052, 1.118, -0.035); UPW = unit((0.26, 1.0, 0.10)); CX = unit(np.cross(UPW, unit((0, 0, 1)))); CT = np.stack([CX, UPW, np.cross(CX, UPW)], 1).astype(F); BAND = 0.088
def on_cap(p): return (p - CAP) @ CT
def cap(p):
    """A firm band, and on it a soft flat top, gathered into the band all round."""
    q = on_cap(p); r = np.hypot(q[:, 0], q[:, 2]); a = np.arctan2(q[:, 2], q[:, 0]); y = q[:, 1]
    band_ = inside(np.abs(r - BAND) - 0.0042, np.abs(y - 0.016) - 0.044, 0.003); pleat = np.cos(a * 19 + 0.9 * np.sin(a * 3)); gather = F(0.0056) * pleat * np.exp(-((y - 0.068) / 0.013) ** 2); crease = F(0.0016) * np.cos(a * 8 + 2 * np.sin(a * 2 + 1)) * np.exp(-((r - 0.060) / 0.030) ** 2) * ss(0.08, 0.10, y)
    top = egg(q, (0.012, 0.088, 0.005), (0.132, 0.036, 0.130)); top = both(top, inside(egg(q, (0, 0.066, 0), (BAND + 0.006, 0.030, BAND + 0.006)), 0.060 - y, 0.003), 0.020); top = top + F(0.0075) * np.exp(-(r / 0.055) ** 2) * ss(0.09, 0.11, y)
    d = np.minimum(both(top + gather + crease, band_, 0.0025), egg(q, (0.012, 0.1165, 0.005), (0.0125, 0.0075, 0.0125))); return cut(d, T.skull(mir(p)) - 0.0005, 0.002)
def weave(p): return F(0.00006) * (np.sin(p[:, 0] * 2900) * np.sin(p[:, 1] * 2900) + np.sin(p[:, 2] * 2900) * np.sin(p[:, 1] * 2900 + 1)) + F(0.0004) * noise(p, 0.022, 3) + F(0.0002) * noise(p, 0.008, 5)
def linen(col, stitch=None):
    def go(p, n, f): a = noise(p, 0.035, 4) * 0.5 + 0.5; c = np.tile(col, (len(p), 1)) * (0.93 + 0.09 * a)[:, None]; c = c if stitch is None else stitch(p, c); c = lay(c, c * 0.58, 0.8 * np.clip(hollow(f, p, n, 0.006), 0, 1)); return c, np.full(len(p), 0.86, F), np.zeros(len(p), F)
    return go
BLUE = C('#2B62AE'); CREAM = C('#F6EFDF')
def cap_stitch(p, c):
    q = on_cap(p); a = np.arctan2(q[:, 2], q[:, 0]); y = q[:, 1]; out = np.hypot(q[:, 0], q[:, 2]) > BAND - 0.001; low = out & (y < 0.058); c = lay(c, BLUE, ss(0.0052, 0.0046, np.abs(y - 0.034)) * low); s = np.minimum(np.abs(y - 0.0445), np.abs(y - 0.0235)); return lay(c, C('#A9A08E'), 0.8 * ss(0.0011, 0.0004, s) * (np.sin(a * 130) > -0.2) * low)


# ---- the apron: a blue one with fine stripes, hanging straight from the middle, with a pocket and the marks of two floury hands -------------
WAIST = 0.352; HEM = 0.162; WIDE = 1.24; ROUND = 0.200
def around(p): return np.arctan2(p[:, 0], p[:, 2])        # where round him: nought in front
def hang(p):
    """The cloth: it touches him where he is widest and falls from there, in folds that grow downwards."""
    y = p[:, 1]; a = around(p); low = np.clip((WAIST - y) / (WAIST - HEM), -0.1, 1.1); r = F(ROUND + 0.0015) + F(0.024) * low + F(0.0085) * np.clip(low, 0, 1) ** 1.3 * np.sin(a * 8.5 + 0.8 * np.sin(a * 3) + 1.5) + F(0.0022) * np.sin(a * 34) * np.exp(-((y - WAIST + 0.030) / 0.018) ** 2); return (np.hypot(p[:, 0], p[:, 2]) - r) * 0.96
def cloth_edge(p): return rrect(around(p) * F(0.205), p[:, 1], WIDE * 0.205, HEM, WAIST, 0.052)
def rrect(x, y, w, y0, y1, r):
    """A cloth with square corners above and round ones below."""
    q = np.where(y < y0 + r, np.hypot(np.maximum(np.abs(x) - w + r, 0), y0 + r - y) - r, -1.0); return np.maximum(np.maximum(np.abs(x) - w, y - y1), np.maximum(y0 - y, np.where(np.abs(x) > w - r, q, -1.0))).astype(F)
POCKET = (0.056, 0.248, 0.036)
def in_pocket(p): return np.maximum(np.abs(around(p) * F(0.21)) - POCKET[0], np.abs(p[:, 1] - POCKET[1]) - POCKET[2]).astype(F)
def apron(p):
    d = hang(p); e = cloth_edge(p); c = np.maximum(np.abs(d) - 0.0022 - F(0.0010) * np.exp(-((e + 0.004) / 0.004) ** 2), e); front = F(0.05) - p[:, 2]; k = np.maximum(np.abs(d - 0.0042) - 0.0020, np.maximum(in_pocket(p), front)); band_ = np.maximum(np.abs(d - 0.0010) - 0.0045, np.maximum(np.abs(p[:, 1] - WAIST + 0.006) - 0.0125, np.abs(around(p)) - WIDE - 0.03)); return both(both(c, k, 0.0015), band_, 0.0015)
def girdle(p): return np.minimum(T.rim(p), np.minimum(T.carapace(p), np.minimum(T.plastron(p), hang(p) + 0.002)))
def string(p): d = girdle(p) - 0.004; return inside(np.abs(d) - 0.0032, np.abs(p[:, 1] - WAIST + 0.006) - 0.0115, 0.002)
BOW = V(0.0, WAIST - 0.006, -0.262)
def bow(p):
    m = mir(p) - BOW; d = rope(m, [(0.0, 0.0, 0.0, 0.010), (0.030, 0.022, -0.012, 0.0085), (0.062, 0.024, -0.010, 0.0100), (0.066, -0.006, -0.004, 0.0100), (0.034, -0.012, -0.002, 0.0080), (0.0, 0.0, 0.0, 0.009)], 8); t = rope(m, [(0.004, 0.0, -0.002, 0.0080), (0.022, -0.040, -0.006, 0.0095), (0.030, -0.088, 0.000, 0.0110)], 8); d = np.minimum(d, inside(t, -0.090 - m[:, 1], 0.002)); return both(d, egg(m, (0, 0, -0.004), (0.014, 0.013, 0.012)), 0.004)
def floury_hand(x, y):
    """The print of a hand that has been in the flour: three fingers and a thumb, as he has them."""
    d = np.hypot(x / 0.0205, y / 0.0185) - 1; d = d * 0.019
    for a, l in ((-0.42, 0.037), (0.0, 0.041), (0.42, 0.037), (1.45, 0.031)): u = math.sin(a), math.cos(a); t = np.clip(x * u[0] + y * u[1], 0.012, l); d = np.minimum(d, np.hypot(x - t * u[0], y - t * u[1]) - 0.0072)
    return d
def apron_stitch(p, c):
    e = cloth_edge(p); k = in_pocket(p); s = around(p) * F(0.205); x, y = around(p) * F(0.21), p[:, 1]; front = p[:, 2] > 0.02; up = y > WAIST - 0.0195; line = np.abs(s / 0.0235 - np.round(s / 0.0235)) * 0.0235; c = lay(c, CREAM, 0.85 * ss(0.0016, 0.0008, line)); hem = ss(0.0100, 0.0092, np.abs(e + 0.0135) + 0.0055); c = lay(c, CREAM, hem); a = np.sin((s + y * 1.3) * 900) > -0.2; c = lay(c, C('#16345F'), 0.7 * ss(0.0009, 0.0003, np.abs(e + 0.0035)) * a)
    pocket = ss(0.0006, -0.0006, k) * front; c = lay(c, CREAM * F(0.96), pocket); c = lay(c, BLUE, 0.9 * pocket * ss(0.0014, 0.0007, np.abs(k + 0.0045)) * a); c = lay(c, CREAM, up.astype(F)); c = lay(c, C('#A9A08E'), 0.7 * up * ss(0.0009, 0.0003, np.abs(y - WAIST + 0.0165)) * a)
    # a roll with three cuts, on the pocket
    q = np.stack([x, y - POCKET[1]], 1); b = np.hypot(q[:, 0] / 0.034, q[:, 1] / 0.020) - 1; bread = ss(0.03, -0.03, b) * front; c = lay(c, C('#D98A2B'), bread); c = lay(c, C('#7A4312'), ss(0.055, 0.0, np.abs(b)) * front); cuts = np.minimum(np.minimum(np.abs(q[:, 0] - 0.35 * q[:, 1]), np.abs(q[:, 0] - 0.35 * q[:, 1] - 0.014)), np.abs(q[:, 0] - 0.35 * q[:, 1] + 0.014)); c = lay(c, C('#FBE3AE'), bread * ss(0.0022, 0.0012, cuts) * (np.abs(q[:, 1]) < 0.0125))
    g = noise(p, 0.016, 21) * 0.6 + noise(p, 0.0045, 22) * 0.4
    for hx, hy, turn in ((0.128, 0.245, 0.50), (-0.122, 0.258, -0.62)): u, v = s - hx, y - hy; w = floury_hand((u * math.cos(turn) - v * math.sin(turn)) * (1 if hx > 0 else -1), u * math.sin(turn) + v * math.cos(turn)); c = lay(c, C('#FFFFFF'), 0.92 * ss(0.0016, -0.0022, w + 0.0035 * g) * ss(-0.75, -0.25, g) * front)
    return lay(c, C('#FFFFFF'), 0.55 * ss(0.34, 0.72, g + 0.10 * ss(0.30, 0.20, y)) * front)
def apron_bones(p):
    """The band goes with the middle of him, and so does the cloth between his legs; at the sides it follows whichever leg is under it."""
    w = F(0.48) * ss(WAIST - 0.02, 0.190, p[:, 1]) * (p[:, 2] > 0.0) * ss(0.0, 0.17, np.abs(p[:, 0])); left = p[:, 0] > 0; r = box_bones(p) * (1 - w)[:, None]; r = r + T.boned(p, thighL=w * left, thighR=w * (1 - left)); return r


FIST = np.stack([np.cross(V(-0.657140, 0.324192, 0.680490), V(0.505087, -0.480736, 0.716784)), V(-0.657140, 0.324192, 0.680490), V(0.505087, -0.480736, 0.716784)], 1); HOLE = V(0.017875, -0.039647, 0.036150)        # what FriendHand does with a thing: undone here, so that it lands where it was made
def pieces():
    h = tuple(MID - 0.125), tuple(MID + 0.125); four_ = lambda f: (lambda p, n, g: (*f(p, n, g)[:3], None)); S = dict(sheet='things')
    L = [Piece('bowl', bowl, h, 0.0022, 4600, four_(paint_bowl), T.rub, 'handL', dense=1.3, **S), Piece('band', band, h, 0.0022, 1500, four_(paint_band), T.rub, 'handL', dense=1.1, **S), Piece('under', under, h, 0.0022, 1100, four_(paint_under), T.rub, 'handL', dense=0.8, **S)]
    for q in L: q.thing = 'shell'
    L.append(Piece('cap', cap, (tuple(CAP - V(0.20, 0.10, 0.20)), tuple(CAP + V(0.20, 0.14, 0.20))), 0.0028, 5200, four_(linen(CREAM, cap_stitch)), weave, 'head', eps=0.0005, **S)); L[-1].thing = 'cap'
    for n, f, lo, hi, t, paint, w, bones in (('apron', apron, (-0.25, 0.14, 0.03), (0.25, 0.38, 0.26), 9000, linen(BLUE, apron_stitch), 1.25, apron_bones), ('string', string, (-0.32, 0.31, -0.32), (0.32, 0.38, 0.26), 3000, linen(CREAM), 0.8, box_bones), ('bow', bow, (-0.10, 0.24, -0.30), (0.10, 0.40, -0.23), 1800, linen(CREAM), 0.9, box_bones)): L.append(Piece(n, f, (lo, hi), 0.0018, t, four_(paint), weave, bones, dense=w, eps=0.0005, **S)); L[-1].thing = 'apron'
    return L


if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]; size = int(a[a.index('--size') + 1]) if '--size' in a else 1024; t0 = time.time(); L = pieces()
    for q in L: q.make()
    C_, S_, N_, _ = bake2('things', L, size, near(L)); save_sheet('turtle', 'things', C_, S_, N_); f = 'turtle_things_'
    for thing in ('shell', 'cap', 'apron'):
        g = Gltf(f'turtle_{thing}'); m = g.material('cloth' if thing != 'shell' else 'shell', f + 'color.webp', f + 'surface.webp', f + 'normal.jpg'); q = merged([s for q in L if q.thing == thing for s in surface(q, (), m)])
        if thing == 'apron': g.skeleton(T.AT, [g.mesh('m_apron', [q])])
        else:
            at = J['handL'] if thing == 'shell' else J['head']; q['p'] = q['p'] - at
            if thing == 'shell': q['p'] = (q['p'] - HOLE) @ FIST; q['n'] = q['n'] @ FIST; q['tan'] = np.hstack([q['tan'][:, :3] @ FIST, q['tan'][:, 3:]])
            g.mesh('m_' + thing, [q], skin=False)
        g.write(ASSETS); print(f'turtle_{thing}: {len(q["t"])} triangles', flush=True)
    print(f'{time.time() - t0:.0f} s')
