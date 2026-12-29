"""What the bridge to New Nibbling wears: a road with paint on it, kerbs, railings, girders below and proper piers; span by span, laid exactly over what is solid there (expansions/muse_city/scripts/bridge.gd).
Blender -b --factory-startup -P tools/drive/dress.py -- [span_0 ... span_11 span_7b lamp ...], then tools/drive/pack.gd"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *

BLACK_OPS = os.path.join(FONTS, 'blackopsone', 'BlackOpsOne-Regular.ttf')
YEL, WHI = (0.95, 0.74, 0.18), (0.94, 0.93, 0.88)
GRIT = np.array((0.74, 0.84, 0.97))            # the asphalt
DECK, FACE, EDGE_ = 6.0, 6.26, 6.70            # the road is solid to here, the rail begins here, the edge of it all
RAIL_FROM = {0: (-70.0, -78.6)}; RAIL_TO = {11: (-283.4, -280.2)}          # where the rail begins and ends: left, right
STREET = 24.0                                  # a lamp every so many metres, left and right in turn


def curve(c, r, a0, a1, n): a = np.radians(np.linspace(a0, a1, n)); return [(c[0] + r * math.cos(q), c[1] + r * math.sin(q)) for q in a]
def depth(i, s, w):          # how deep the girders go: more over a pier
    return 1.0 + (0.95 * np.clip(1 - np.abs(np.asarray(s) - 0.5) * w.long / 13.0, 0, 1) ** 2 if i % 2 == 0 else np.zeros_like(np.asarray(s, float)))


def frame(w, s, x, y=0.0):
    """A place on the span whose x is right, y up, z back along the road."""
    o = w.at(s, x, y); d = w.at(min(s + 0.002, 1.0), x) - w.at(max(s - 0.002, 0.0), x); z = -unit(d); r = unit(np.cross([0, 1.0, 0], z)); u = np.cross(z, r); T = np.eye(4); T[:3, 0] = r; T[:3, 1] = u; T[:3, 2] = z; T[:3, 3] = o; return T


def road(m, w, s0, s1, seed, bare=()):
    """The surface: worn where wheels go, patched here and there."""
    r = np.random.default_rng(seed); n = max(int(w.long * (s1 - s0) / 1.7), 2); half = [0.0, 0.5, 1.4, 1.95, 2.35, 3.0, 3.65, 4.05, 4.7, 5.6, FACE]; xs = np.array([-x for x in half[:0:-1]] + half); S = np.linspace(s0, s1, n + 1); G = np.array([[w.at(s, x) for x in xs] for s in S]); at = START[w.i] + S * w.long
    track = np.array([0.5 if abs(abs(x) - 2.35) < 0.05 or abs(abs(x) - 3.65) < 0.05 else 0.2 if abs(abs(x) - 3) < 1.2 else 0.0 for x in xs]); edge = np.array([1.0 if abs(x) > 5.5 else 0.0 for x in xs]); big = np.interp(at, np.linspace(at[0], at[-1], 9), r.random(9)); c = (0.94 + 0.14 * big[:, None] + 0.05 * r.random((n + 1, len(xs))) - 0.16 * track[None])[..., None] * GRIT * (1 - edge[None, :, None] * np.array([0.10, 0.16, 0.26])); uv = np.stack([np.broadcast_to(xs[None], G.shape[:2]), np.broadcast_to(-at[:, None], G.shape[:2])], 2) * 0.30
    g = Geo(); a, b = G.shape[:2]; i = (np.arange(a - 1)[:, None] * b + np.arange(b - 1)[None]).ravel(); N = np.tile([0, 1.0, 0], (a * b, 1)); g.put(G.reshape(-1, 3), N, uv.reshape(-1, 2), np.vstack([np.stack([i, i + 1, i + b + 1], 1), np.stack([i, i + b + 1, i + b], 1)]), P_('asphalt'), c.reshape(-1, 3), 1.0 - 0.0); m.add(g)
    for _ in range(int(w.long * (s1 - s0) / 11)):          # patches, with tar round them
        s = s0 + r.random() * (s1 - s0); x = r.uniform(-5.0, 5.0); l, q = r.uniform(0.6, 2.6) / w.long, r.uniform(0.35, 1.0)
        if s - l < s0 or s + l > s1 or abs(x) + q > 5.55 or abs(x) < q + 0.35 or any(a < s < b for a, b in bare): continue
        d = 0.05; flatly(m, w, [(s - l, x - q), (s - l, x + q), (s + l, x + q), (s + l, x - q)], 'asphalt', GRIT * r.uniform(0.62, 0.80), 0.0025, 0.6)
        for x0, x1, a, b in ((x - q - d, x - q, s - l, s + l), (x + q, x + q + d, s - l, s + l), (x - q - d, x + q + d, s - l - d / w.long, s - l), (x - q - d, x + q + d, s + l, s + l + d / w.long)): flatly(m, w, [(a, x0), (a, x1), (b, x1), (b, x0)], 'plain', (0.045, 0.045, 0.05), 0.0035, 0.6, 0.5)


def skin(m, L, page, tint, k, **o): loft(m, L[::-1], page, tint[::-1] if isinstance(tint, list) else tint, k, **o)          # the lines run forwards here: their front is on the other side


def flatly(m, w, q, page, tint, y=0.004, k=0.4, gloss=1.0): quads(m, [[w.at(s, x, y) for s, x in q]], page, tint, [[(x * k, -(s * w.long) * k) for s, x in q]], gloss=gloss)
def line(m, w, x, wide, s0, s1, tint, y=0.005):
    n = max(int((s1 - s0) * w.long / 2.0), 1); S = np.linspace(s0, s1, n + 1)
    for a, b in zip(S[:-1], S[1:]): flatly(m, w, [(a, x - wide / 2), (a, x + wide / 2), (b, x + wide / 2), (b, x - wide / 2)], 'paint', tint, y)
def text(m, w, s, x, what, high, tint=WHI, wide=None, side=1, stretch=1.0):
    """Painted on the road, to be read by whoever drives to the city (side 1) or home (side -1)."""
    F = frame(w, s, x, 0.006); R = np.eye(4); R[:3, :3] = np.array([[side, 0, 0], [0, 0, 1.0], [0, -side, 0]]); words(m, what, BLACK_OPS, high, F @ R, 'paint', tint, stretch, wide)


def paint(m, w, s0, s1, skip=()):
    """Yellow down the middle, broken; white along both edges."""
    a0 = START[w.i]; k = 7.2
    for j in range(int((a0 + s0 * w.long) / k) - 1, int((a0 + s1 * w.long) / k) + 2):
        a, b = (j * k - a0) / w.long, (j * k + 3.2 - a0) / w.long; a, b = max(a, s0 + 0.3 / w.long), min(b, s1 - 0.3 / w.long)
        if b - a > 0.4 / w.long and not any(p < b and a < q for p, q in skip): line(m, w, 0.0, 0.16, a, b, YEL)
    for x in (-5.72, 5.72): line(m, w, x, 0.16, s0 + 0.3 / w.long, s1 - 0.3 / w.long, WHI)


def joint(m, w, s, wide=0.30):
    """A strip of steel over the gap between two spans, with fingers in it."""
    T = frame(w, s, 0.0); d = wide / 2; m.add(box((FACE * 2 - 0.02, 0.012, wide), 0.003, P_('chequer'), (0.62, 0.64, 0.68), 1.0, 1.0), T @ mat((0, 0.0, 0)))
    zig = np.array([[(x, 0.0075, (0.055 if i % 2 else -0.055) + q) for i, x in enumerate(np.arange(-FACE + 0.06, FACE - 0.04, 0.11))] for q in (0.014, -0.014)]); loft_ = Model('_'); loft(loft_, zig, 'plain', (0.03, 0.03, 0.035), 0.5); m.add(loft_.g, T)


def edge(m, w, side, s0, s1, open_=None):
    """The kerb and the edge of the deck: poured stone, seen from the road, from the water and from the ship."""
    prof = [(FACE, -0.002), (FACE, 0.155), (FACE + 0.035, 0.19), (EDGE_ - 0.03, 0.19), (EDGE_, 0.16), (EDGE_, -0.30), (EDGE_ - 0.05, -0.34), (EDGE_ - 0.05, -0.58), (FACE - 0.36, -0.58)]; pieces = [(s0, s1)] if open_ is None else [(s0, open_[0]), (open_[1], s1)]
    for a, b in pieces:
        n = max(int((b - a) * w.long / 3.0), 1); S = np.linspace(a, b, n + 1); L = [[w.at(s, side * x, y) for s in S] for x, y in prof]; skin(m, L if side > 0 else L[::-1], 'boards', [(0.90, 0.89, 0.84), (0.95, 0.94, 0.88), STONE, (0.95, 0.94, 0.88), (0.86, 0.85, 0.80), (0.74, 0.73, 0.69), (0.70, 0.70, 0.66), (0.62, 0.62, 0.58)] if side > 0 else [(0.62, 0.62, 0.58), (0.70, 0.70, 0.66), (0.74, 0.73, 0.69), (0.86, 0.85, 0.80), (0.95, 0.94, 0.88), STONE, (0.95, 0.94, 0.88), (0.90, 0.89, 0.84)], 0.30, ends=True)
    if open_ is not None:          # the yellow step across the way down to the water
        a, b = open_; T = frame(w, (a + b) / 2, side * (FACE + 0.09), -0.02); m.add(box((0.18, 0.52, 3.0), 0.014, P_('hazard'), (1, 1, 1), 1.0, 0.9), T); q = [[w.at(s, side * x, -0.01) for s in (a, b)] for x in (FACE + 0.1, EDGE_)]; loft(m, q if side < 0 else q[::-1], 'boards', STONE, 0.3); q = [[w.at(s, side * x, y) for s in (a, b)] for x, y in ((EDGE_, -0.01), (EDGE_, -0.30), (EDGE_ - 0.05, -0.34), (EDGE_ - 0.05, -0.58), (FACE - 0.36, -0.58))]; skin(m, q if side > 0 else q[::-1], 'boards', (0.74, 0.73, 0.69), 0.3)


def railing(m, w, side, s0, s1, open_=None):
    """Posts, a round rail on top, and between the posts a cross with a ring in it."""
    x = side * 6.47; dark = tuple(np.array(SAGE) * 0.86); pieces = [(s0, s1)] if open_ is None else [(s0, open_[0]), (open_[1], s1)]; ring = lathe([(0.115, -0.011), (0.145, -0.011), (0.145, 0.011), (0.115, 0.011), (0.115, -0.011)], 16, P_('paint'), CREAM, 1.0, 0.8, 30)
    for a, b in pieces:
        l = (b - a) * w.long
        if l < 0.5: continue
        n = max(int(round(l / 2.45)), 1); S = np.linspace(a + 0.10 / w.long, b - 0.10 / w.long, n + 1); m.tube([w.at(s, x, 1.115) for s in S], 0.042, 'paint', CREAM, 10, k=0.6)
        for y in (0.98, 0.32): m.add(ribbon([w.at(s, x, y) for s in S], 0.045, 0.05, SAGE))
        for j, s in enumerate(S):
            end = j in (0, n); T = frame(w, s, x); T[:3, 1] = [0, 1, 0]; T[:3, 0] = unit(np.cross([0, 1.0, 0], T[:3, 2])); T[:3, 2] = np.cross(T[:3, 0], [0, 1.0, 0]); q = 0.13 if end else 0.075; m.add(box((q, 0.90, q), 0.010, P_('paint'), SAGE, 1.0, 0.6), T @ mat((0, 0.64, 0))); m.add(box((q + 0.09, 0.022, q + 0.09), 0.004, P_('paint'), dark, 1.0, 0.6), T @ mat((0, 0.20, 0)))
            if end: m.add(box((0.17, 0.05, 0.17), 0.012, P_('paint'), CREAM, 1.0, 0.6), T @ mat((0, 1.115, 0))); m.add(ball(0.075, P_('paint'), CREAM, 1.0, 0.6, 8, 14), T @ mat((0, 1.205, 0))) if open_ is not None and (j == 0) == (a != s0) else None
            if j == n: continue
            A, B = w.at(s, x), w.at(S[j + 1], x); lo, hi = 0.345, 0.955; e = 0.05 / np.linalg.norm(B - A); A, B = A + (B - A) * e, B - (B - A) * e; c = (A + B) / 2 + [0, 0.65, 0]; out = unit(np.cross(B - A, [0, 1.0, 0]))
            for p, q in ((A + [0, lo, 0], B + [0, hi, 0]), (A + [0, hi, 0], B + [0, lo, 0])):
                d = unit(q - p); f = 0.13; m.add(ribbon([p, c - d * f], 0.012, 0.045, SAGE)); m.add(ribbon([c + d * f, q], 0.012, 0.045, SAGE))
            R = np.eye(4); R[:3, 1] = out; R[:3, 0] = unit(B - A); R[:3, 2] = np.cross(R[:3, 0], out); R[:3, 3] = c; m.add(ring, R)


def ribbon(path, wide, high, tint, page='paint'):
    """A flat bar along a line, `high` upright."""
    p = np.array(path, float); d = np.gradient(p, axis=0) if len(p) > 2 else np.tile(p[1] - p[0], (2, 1)); d /= np.linalg.norm(d, axis=1, keepdims=True); o = np.cross(d, [0, 1.0, 0]); o /= np.linalg.norm(o, axis=1, keepdims=True); u = np.cross(o, d); b = Model('_'); loft(b, [p + o * (sx * wide / 2) + u * (sy * high / 2) for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1))], page, tint, 0.6, close=True, ends=True); return b.g


def girders(m, w, i, s0, s1):
    """Steel below: two deep plates that swell over the piers, beams across, and the underside of the deck."""
    dark = tuple(np.array(SAGE) * 0.82); n = max(int((s1 - s0) * w.long / 1.6), 2); S = np.linspace(s0, s1, n + 1); D = depth(i, S, w); m_ = [[w.at(s, x, -0.57) for s in S] for x in (6.0, 0.0, -6.0)]; skin(m, m_, 'boards', (0.62, 0.61, 0.58), 0.22)
    for x in (-5.75, 5.75):
        for q in (-1, 1): L = [[w.at(s, x + q * 0.015, -0.58) for s in S], [w.at(s, x + q * 0.015, -0.58 - d) for s, d in zip(S, D)]]; skin(m, L if q > 0 else L[::-1], 'paint', SAGE, 0.42)
        for a, b, y in ((x + 0.20, x - 0.20, 0.0), (x - 0.20, x + 0.20, -0.034)): skin(m, [[w.at(s, a, -0.58 - d + y) for s, d in zip(S, D)], [w.at(s, b, -0.58 - d + y) for s, d in zip(S, D)]][::-1], 'paint', SAGE, 0.42)
        for e in (x - 0.20, x + 0.20): L = [[w.at(s, e, -0.58 - d) for s, d in zip(S, D)], [w.at(s, e, -0.614 - d) for s, d in zip(S, D)]]; skin(m, L if e > x else L[::-1], 'paint', dark, 0.42)
        k = max(int(round((s1 - s0) * w.long / 2.4)), 1)
        for s in np.linspace(s0, s1, k + 1)[1:-1]:
            d = float(depth(i, s, w)); T = frame(w, s, x, -0.58 - d / 2); T[:3, 1] = [0, 1, 0]
            for q in (-1, 1): m.add(box((0.15, d - 0.02, 0.018), 0.003, P_('paint'), dark, 1.0, 0.5), T @ mat((q * 0.09, 0, 0)))
            for y in np.arange(-d / 2 + 0.16, d / 2 - 0.08, 0.30): rivet(m, (T @ np.array([math.copysign(0.017, x), y, 0.055, 1.0]))[:3], T[:3, 0] * math.copysign(1, x), 0.022, 'paint', dark, 5)
    k = max(int(round((s1 - s0) * w.long / 6.0)), 1)
    for s in (np.linspace(s0, s1, k + 1)[:-1] + (s1 - s0) / k / 2): m.beam(w.at(s, -5.72, -0.90), w.at(s, 5.72, -0.90), 0.56, 0.26, 'paint', dark, 0.03)
    for x in (-2.0, 2.0): m.beam(w.at(s0, x, -0.76), w.at(s1, x, -0.76), 0.34, 0.20, 'paint', dark, 0.026)


def pier(m, w, i):
    """Round-nosed, on a foot, with a head as wide as the bridge. What is solid there is a plain block of 2.6 by 9 metres."""
    wet, damp = (0.40, 0.47, 0.36), (0.62, 0.64, 0.54); top_ = -0.614 - float(depth(i, 0.5, w)); sea = SEA - w.mid[1]; bed = -16.5 - w.mid[1]; a, b = 1.42, 4.62; r = 1.05; out = [(a - r + r * math.cos(t), b - r + r * math.sin(t)) for t in np.radians(np.linspace(0, 90, 7))]; out += [(-x, z) for x, z in out[::-1]]; out += [(-x, -z) for x, z in out]
    neck = top_ - 1.55; rows = [(bed, 0.75, wet), (sea - 1.0, 0.50, wet), (sea + 0.2, 0.46, damp), (sea + 0.75, 0.42, STONE), (sea + 0.95, 0.10, STONE)]; rows += [(neck - 0.35, 0.0, STONE), (neck - 0.25, 0.08, STONE), (neck, 0.08, STONE)] if neck - 0.5 > sea + 1.0 else [(max(neck, sea + 1.0), 0.05, STONE)]; prism(m, out, rows, 'boards', k=0.24, top=True)
    across = unit(np.array([w.na[0] + w.nb[0], 0, w.na[2] + w.nb[2]])); along = np.cross([0, 1.0, 0], across); lengthwise = abs(across[0]) > abs(across[2]); foot = 1.25 if lengthwise else 4.35; R = np.eye(4); R[:3, 0] = across; R[:3, 2] = along; g = Model('_'); half = 1.25
    q = [(-5.98, top_), (5.98, top_), (6.02, top_ - 0.08), (6.02, top_ - 0.62), (foot + 0.25 if foot > 2 else foot + 0.1, neck - 0.02)]; q += [(-x, y) for x, y in q[2:][::-1]]; P0 = [[(x, y, z) for z in (half, -half)] for x, y in q]; loft(g, P0[::-1], 'boards', STONE, 0.24, close=True, ends=True); m.add(g.g, R)
    for x in (-5.75, 5.75): m.add(box((0.55, 0.12, 0.8), 0.02, P_('plate'), (0.35, 0.36, 0.38)), R @ mat((x, top_ + 0.02, 0)))


def shelf(m, w, s, side, wide=0.62, deep=0.62):
    """A bracket on the edge of the deck, for whatever stands outside the railing; its top is 0.30 below the road."""
    T = frame(w, s, side * EDGE_); T[:3, 1] = [0, 1, 0]; m.add(box((deep, 0.05, wide), 0.01, P_('paint'), SAGE), T @ mat((side * deep / 2 - side * 0.05, -0.325, 0))); m.add(box((0.03, 0.44, wide), 0.006, P_('paint'), SAGE), T @ mat((side * 0.012, -0.42, 0)))
    for z in (-wide / 2 + 0.06, wide / 2 - 0.06):
        g = Geo(); a, b, c = np.array([side * 0.02, -0.35, z]), np.array([side * 0.02, -0.64, z]), np.array([side * (deep - 0.10), -0.35, z])
        for o, f in ((0.012, 1), (-0.012, -1)): q = np.array([a, b, c]) + [0, 0, o]; n = np.cross(q[1] - q[0], q[2] - q[0])[2]; g.put(q, np.tile([0, 0, f], (3, 1)), q[:, :2] * 0.6, [[0, 1, 2]] if n * f > 0 else [[0, 2, 1]], P_('paint'), SAGE)
        m.add(g, T)


def lamps():
    """Where they stand: span, how far along, side."""
    out = []; j = 0
    for d in np.arange(20.0, START[-1] - 24.0, STREET):
        i = int(np.searchsorted(START, d) - 1); s = (d - START[i]) / long_(i); side = 1 if j % 2 == 0 else -1; j += 1
        if i == DRAW and abs((s - 0.5) * long_(i)) < 27.0: continue          # there are other lights at the drawbridge
        if i in GAPS and abs((s - 0.5) * long_(i)) < 3.5: s += 4.0 / long_(i)
        out.append((i, s, side))
    return out


def bounds(i, side):
    """From where to where a railing runs on this span."""
    w = Way(i); k = 0 if side < 0 else 1; s0, s1 = 0.0, 1.0; e = lambda s, x: w.at(s, side * x) + w.mid
    if i in RAIL_FROM: a, b = e(0, 6.35)[2], e(1, 6.35)[2]; s0 = (RAIL_FROM[i][k] - a) / (b - a)
    if i in RAIL_TO: a, b = e(0, 6.35)[0], e(1, 6.35)[0]; s1 = (RAIL_TO[i][k] - a) / (b - a)
    return s0, s1


def span(i, part=None):
    """One span; the one that opens has two parts: 'a' towards the town, 'b' towards the city."""
    w = Way(i); m = Deck('span_%d%s' % (i, part or '')); s0, s1 = 0.0, 1.0; cut = LEAF / w.long
    if part == 'a': s1 = 0.5 - cut
    if part == 'b': s0 = 0.5 + cut
    me = lambda z: 0.5 - z / w.long          # metres back from the middle of this span
    bare = [] if part is None else [(me(29.5), me(LEAF))] if part == 'a' else [(me(-LEAF), me(-29.5))]
    road(m.top, w, s0, s1, 100 + i * 7 + (part == 'b'), bare); paint(m.top, w, s0, s1, bare)
    if part != 'b': joint(m.top, w, 0.0) if i else None
    for side in (-1, 1):
        a, b = bounds(i, side); a, b = max(a, s0), min(b, s1); gap = 1.5 / w.long; open_ = (0.5 - gap, 0.5 + gap) if i in GAPS else None
        edge(m, w, side, a, b, open_); f = 0.35 / w.long; n = 7.42 / w.long          # beside the tail of the leaf there is another rail
        railing(m, w, side, a + (n if part == 'b' else 0), b - (n if part == 'a' else 0), open_)
    n = 6.45 / w.long; girders(m, w, i, s0 + (n if part == 'b' else 0), s1 - (n if part == 'a' else 0))
    if part:          # the end that the leaf turns against, a line to stop at and a word about it
        side = 1 if part == 'a' else -1; e = s1 if part == 'a' else s0; T = frame(w, e, 0, 0); d = side * 1.0
        m.add(box((12.5, 0.54, 0.03), 0.004, P_('plate'), (0.55, 0.57, 0.60), 1.0, 0.5), T @ mat((0, -0.275, d * 0.017))); m.top.add(box((12.0, 0.012, 0.40), 0.003, P_('chequer'), (0.66, 0.68, 0.72), 1.0, 1.0), T @ mat((0, 0.0, d * 0.215)))
        for x in np.arange(-5.7, 5.8, 0.6): rivet(m, (T @ np.array([x, 0.006, d * 0.12, 1]))[:3], (0, 1, 0), 0.026, 'plate', (0.5, 0.5, 0.52)); rivet(m, (T @ np.array([x, 0.006, d * 0.32, 1]))[:3], (0, 1, 0), 0.026, 'plate', (0.5, 0.5, 0.52))
        z = 10.0 + LEAF; a, b = me(side * (z + 0.45)), me(side * z); flatly(m.top, w, [(min(a, b), side * 0.15 if side > 0 else -5.65), (min(a, b), 5.65 if side > 0 else -0.15), (max(a, b), 5.65 if side > 0 else -0.15), (max(a, b), side * 0.15 if side > 0 else -5.65)], 'paint', WHI, 0.0055)
        text(m.top, w, me(side * (z + 5.4)), side * 2.95, 'STOP', 1.75, WHI, 4.2, side, 2.4)
        for q in (0.11, -0.11): line(m.top, w, q, 0.11, min(me(side * 29.0), me(side * (LEAF + 0.5))), max(me(side * 29.0), me(side * (LEAF + 0.5))), YEL)
        for zz in (LEAF + 8.5, LEAF + 9.8, LEAF + 10.9): shelf(m, w, me(side * zz), side, 0.72, 0.62)
        shelf(m, w, me(side * 24.5), -side, 0.62, 0.62)
    elif i % 2 == 0: pier(m, w, i)
    for j, s, side in lamps():
        if j == i and s0 < s < s1: shelf(m, w, s, side, 0.5, 0.55)
    return m


def lamp():
    """Stands on its bracket outside the railing (0 is the road's height) and leans over the road along -x; light comes out at (-1.52, 5.02, 0)."""
    m = Model('lamp'); iron = tuple(np.array(SAGE) * 0.92); m.lathe([(0, -0.30), (0.21, -0.30), (0.21, -0.255), (0.15, -0.20), (0.135, 0.10), (0.15, 0.14), (0.115, 0.22), (0.095, 0.80), (0.115, 0.85), (0.075, 0.95), (0.062, 3.70), (0.085, 3.74), (0.085, 3.80), (0.055, 3.86), (0.050, 4.4)], (0, 0, 0), 'paint', iron, 20)
    a = np.linspace(0, math.pi * 0.62, 15); arc = [(-0.95 + 0.95 * math.cos(t), 4.4 + 0.95 * math.sin(t), 0) for t in a]; end = arc[-1]; arc += [(end[0] - 0.12, end[1] - 0.045, 0), (-1.50, end[1] - 0.115, 0)]; m.tube(arc, np.linspace(0.050, 0.034, len(arc)), 'paint', iron, 12)
    s = [(-0.02, 4.05, 0), (-0.25, 4.12, 0), (-0.45, 4.32, 0), (-0.55, 4.60, 0), (-0.50, 4.86, 0), (-0.36, 4.93, 0), (-0.27, 4.82, 0), (-0.33, 4.70, 0), (-0.42, 4.71, 0)]; q = np.array(s); t = np.linspace(0, len(q) - 1, 40); k = np.clip(t.astype(int), 0, len(q) - 2); f = (t - k)[:, None]; g = lambda i: q[np.clip(i, 0, len(q) - 1)]; m.tube(0.5 * (2 * g(k) + (g(k + 1) - g(k - 1)) * f + (2 * g(k - 1) - 5 * g(k) + 4 * g(k + 1) - g(k + 2)) * f ** 2 + (-g(k - 1) + 3 * g(k) - 3 * g(k + 1) + g(k + 2)) * f ** 3), 0.017, 'paint', iron, 8)
    at = (-1.52, end[1] - 0.12, 0); m.lathe([(0, 0.06), (0.04, 0.05), (0.05, 0.0), (0.10, -0.03), (0.22, -0.10), (0.285, -0.17), (0.29, -0.195), (0.275, -0.19), (0.20, -0.105), (0.0, -0.05)][::-1], at, 'paint', CREAM, 24)
    for j in range(4): b = j * math.pi / 2 + 0.785; m.tube([(at[0] + 0.23 * math.cos(b), at[1] - 0.15, 0.23 * math.sin(b)), (at[0] + 0.17 * math.cos(b), at[1] - 0.42, 0.17 * math.sin(b))], 0.010, 'paint', iron, 6)
    m.lathe([(0, -0.475), (0.03, -0.46), (0.05, -0.44), (0.18, -0.43), (0.19, -0.41), (0.0, -0.405)], at, 'paint', iron, 20)
    for j in range(5): b = j * 1.2566; m.tube([(0.175 * math.cos(b), -0.262, 0.175 * math.sin(b)), (0.175 * math.cos(b), -0.215, 0.175 * math.sin(b))], 0.018, 'plate', (0.45, 0.45, 0.47), 6)
    m.drum((0, 2.0, 0), 0.09, 4.6); return m


def lamp_glass(): m = Model('lamp_glass'); m.lathe([(0.165, -0.42), (0.20, -0.30), (0.215, -0.20), (0.20, -0.125)], (-1.52, 4.4 + 0.95 * math.sin(math.pi * 0.62) - 0.12, 0), 'plain', (1, 1, 1), 20); return m


ALL = {**{'span_%d' % i: (span, (i,), {}) for i in range(12) if i != DRAW}, 'span_7a': (span, (7, 'a'), {}), 'span_7b': (span, (7, 'b'), {}), 'lamp': (lamp, (), dict(floor=None, reach=0.6)), 'lamp_glass': (lamp_glass, (), dict(floor=None, reach=0.3))}
if __name__ == '__main__':
    only = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for k, (f, a, how) in ALL.items():
        if not only or k in only: f(*a).out(**how)
    json.dump([[i, round(s, 5), side] for i, s, side in lamps()], open(os.path.join(kit.BUILD, 'lamps.json'), 'w'))
