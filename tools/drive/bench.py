"""The workbench of the drive to New Nibbling: that of the landfill (tools/landfill/kit.py, build.py) with its book of photographs, and the line the bridge follows.
A frame of the drawbridge: x to the right for whoever drives to the city, y up from the road, z back towards the old town; 0 is the middle of the channel."""
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', 'landfill'))
import kit
kit.BUILD = os.path.join(kit.ROOT, '.godot', 'drive_build'); os.makedirs(os.path.join(kit.BUILD, 'solids'), exist_ok=True)
import build
build.SOLIDS = os.path.join(kit.BUILD, 'solids')
from build import *
ROOT = kit.ROOT; FONTS = os.path.join(ROOT, 'tools', 'city_dress', 'fonts')
SEA = -2.6
SAGE, CREAM, STONE, TAR, YELLOW_, WHITE_ = (0.17, 0.42, 0.38), (0.93, 0.86, 0.68), (0.96, 0.95, 0.90), (0.92, 0.94, 1.0), (0.93, 0.63, 0.10), (0.90, 0.89, 0.83)
REDDISH, BRASS = (0.72, 0.13, 0.08), (1.0, 0.72, 0.28)

# MuseBridge.PATH and what goes with it (expansions/muse_city/scripts/bridge.gd)
PATH = np.array([(25.4, 0.1, -65), (29, 0.55, -105), (30, 1.2, -160), (30, 2.0, -215), (29, 2.9, -255), (22, 3.6, -276), (2, 4.05, -285), (-45, 4.2, -289), (-120, 4.2, -290), (-195, 4.05, -290), (-248, 3.55, -290), (-266, 3.40, -293), (-284, 3.26, -296)], float)
GAPS, GAP = (2, 4, 6, 8), 3.0
DRAW = 7                      # the span that opens
LEAF = 14.0                   # from the hinge to the middle of the channel
flat = lambda v: np.array([v[0], 0.0, v[2]])
unit = lambda v: np.asarray(v, float) / max(float(np.linalg.norm(v)), 1e-9)
def out_(i):
    """What one metre to the right is at one point of the line: longer in a bend, where the spans are mitred."""
    if i == len(PATH) - 1: return np.array([0.0, 0.0, -1.0])
    u = unit(flat(PATH[i + 1] - PATH[i] if i == 0 else PATH[i] - PATH[i - 1])); v = unit(flat(PATH[i + 1] - PATH[i])); n = unit(np.array([-(u[2] + v[2]), 0, u[0] + v[0]])); return n / max(float(n @ np.array([-u[2], 0, u[0]])), 0.5)
def long_(i): return float(np.linalg.norm(PATH[i + 1] - PATH[i]))
START = np.concatenate([[0], np.cumsum([long_(i) for i in range(len(PATH) - 1)])])          # metres from the promenade


class Way:
    """One span: at(s, x, y) is s of the way along it, x to the right of its middle, y above its road; from its own middle."""
    def __init__(w, i): w.i = i; w.mid = (PATH[i] + PATH[i + 1]) / 2; w.a, w.b = PATH[i] - w.mid, PATH[i + 1] - w.mid; w.na, w.nb = out_(i), out_(i + 1); w.long = long_(i); w.dir = unit(PATH[i + 1] - PATH[i]); w.yaw = math.degrees(math.atan2(-w.dir[0], -w.dir[2]))
    def at(w, s, x, y=0.0): p = (w.a + w.na * x) * (1 - s) + (w.b + w.nb * x) * s; p[1] = w.high(p) + y; return p
    def high(w, p):
        """As high as the two flat triangles there that the road is solid as."""
        q = np.array([p[0], p[2]]); g = lambda v: np.array([v[0], v[2]])
        side = 1.0 if float((w.nb + w.na) @ (p - (w.a + w.b) / 2)) > 0 else -1.0; A, B, C, D = w.a, w.b, w.a + w.na * 6 * side, w.b + w.nb * 6 * side
        tri = ((C, A, B), (C, B, D)) if side < 0 else ((A, C, D), (A, D, B)); best = None
        for t in tri:
            M = np.array([g(t[1]) - g(t[0]), g(t[2]) - g(t[0])]).T; u = np.linalg.solve(M, q - g(t[0])); y = t[0][1] + u[0] * (t[1][1] - t[0][1]) + u[1] * (t[2][1] - t[0][1]); off = max(-u[0], -u[1], u[0] + u[1] - 1, 0)
            if best is None or off < best[0]: best = (off, y)
        return best[1]


class Deck(Model):
    """A model with a road on it (top): asphalt, paint and letters stay as they are however far off one is. With fewer corners their lines would fray and their colour would change from one span to the next."""
    def __init__(m, name): super().__init__(name); m.top = Model('_')
    def out(m, floor=None, reach=1.8, rays=22, share=(0.34, 0.10), errors=(0.03, 0.11), power=1.1):
        from mathutils.kdtree import KDTree
        k, j = len(m.g.p), len(m.g.t); g = Geo().add(m.g).add(m.top.g); g.bake(rays, reach, power, floor=floor); rest, top = piece(g, 0, k, 0, j), piece(g, k, None, j, None); L = [g]; t = KDTree(k); [t.insert(tuple(p), i) for i, p in enumerate(rest.p)]; t.balance()
        for s in share: q = build.plainer(rest, max(int(rest.tris() * s), 60), 40); q.ao = np.array([rest.ao[t.find(tuple(p))[1]] for p in q.p]); L.append(q.add(top))
        kit.write(m.name, L, [0, *errors]); json.dump(m.solids, open(os.path.join(build.SOLIDS, m.name + '.json'), 'w'), separators=(',', ':')); print('MODEL %-14s %6d triangles, %s, %d of them road; %d solids' % (m.name, g.tris(), [q.tris() for q in L[1:]], top.tris(), len(m.solids)), flush=True)
def piece(g, a, b, c, d):
    o = Geo(); o.p, o.n, o.uv, o.page, o.gloss, o.c, o.ao = (x[a:b].copy() for x in (g.p, g.n, g.uv, g.page, g.gloss, g.c, g.ao)); o.t = g.t[c:d] - a; return o


def quads(m, P, page, tint=(1, 1, 1), uv=None, k=0.28, gloss=1.0, flip=False):
    """Loose squares: P [n, 4, 3], each counter-clockwise from its front; flat."""
    P = np.asarray(P, float).reshape(-1, 4, 3); n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); c = len(P); i = np.arange(c)[:, None] * 4
    if uv is None:
        a = np.argmax(np.abs(n), 1); uv = np.zeros((c, 4, 2))
        for j in range(c): uv[j] = {0: P[j][:, [2, 1]], 1: P[j][:, [0, 2]], 2: P[j][:, [0, 1]]}[a[j]] * k * np.array([1, -1])
    t = np.vstack([i + [0, 1, 2], i + [0, 2, 3]]); tint = np.repeat(np.broadcast_to(np.asarray(tint, float), (c, 3)), 4, 0); g = Geo(); g.put(P.reshape(-1, 3), np.repeat(n, 4, 0), np.asarray(uv).reshape(-1, 2), t, np.repeat(np.broadcast_to(np.asarray(P_(page), float), c), 4), tint, gloss); m.add(g); return m
def P_(page): return build.P[page] if isinstance(page, str) else np.array([build.P[q] for q in page])


def loft(m, lines, page, tint=(1, 1, 1), k=0.35, close=False, gloss=1.0, ends=False):
    """Strips between lines of points that run side by side; the front is where (along x next line) points. Every strip is flat across. tint: one, or one for each strip."""
    L = [np.asarray(l, float) for l in lines]; L = L + [L[0]] if close else L; s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(L[0], axis=0), axis=1))]); across = 0.0; many = isinstance(tint, list)
    for j in range(len(L) - 1):
        A, B = L[j], L[j + 1]; w = float(np.linalg.norm(B[0] - A[0])); n = np.cross(np.gradient(A, axis=0) if len(A) > 2 else np.tile(A[1] - A[0], (2, 1)), B - A); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); c = len(A); i = np.arange(c - 1); g = Geo()
        g.put(np.vstack([A, B]), np.vstack([n, n]), np.vstack([np.stack([s, np.full(c, across)], 1), np.stack([s, np.full(c, across + w)], 1)]) * k, np.vstack([np.stack([i, i + 1, i + c + 1], 1), np.stack([i, i + c + 1, i + c], 1)]), P_(page), tint[j] if many else tint, gloss); m.add(g); across += w
    if ends:
        for e, sg in ((0, 1), (-1, -1)):
            q = np.array([l[e] for l in L[:len(lines)]]); c = q.mean(0); n = np.cross(q[1] - q[0], q[2] - q[0]) * sg; n = unit(n); g = Geo(); r = len(q); a = np.argmax(np.abs(n)); uv = q[:, [2, 1]] if a == 0 else q[:, [0, 2]] if a == 1 else q[:, [0, 1]]; t = [[0, x, x + 1] if sg > 0 else [0, x + 1, x] for x in range(1, r - 1)]; g.put(q, np.tile(n, (r, 1)), uv * k, t, P_(page), tint[0] if many else tint, gloss); m.add(g)
    return m


def prism(m, outline, rows, page, tint=(1, 1, 1), k=0.4, top=True, soft=40.0, under=False):
    """An upright block from an outline (x, z), counter-clockwise seen from above, and rows from the bottom up: height, how much wider, tint."""
    q = np.array(outline, float); n = len(q); e = np.roll(q, -1, 0) - q; f = np.stack([-e[:, 1], e[:, 0]], 1) * -1.0; f /= np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-9); area = sum(q[i][0] * q[(i + 1) % n][1] - q[(i + 1) % n][0] * q[i][1] for i in range(n)); f = f if area > 0 else -f; per = np.concatenate([[0], np.cumsum(np.linalg.norm(e, axis=1))]); c = math.cos(math.radians(soft)); g = Geo()
    vn = (f + np.roll(f, 1, 0)); vn /= np.maximum((vn * f).sum(1, keepdims=True), 0.3)
    ring = lambda y, w: np.stack([q[:, 0] + vn[:, 0] * w, np.full(n, y), q[:, 1] + vn[:, 1] * w], 1)
    for (y0, w0, t0), (y1, w1, t1) in zip(rows[:-1], rows[1:]):
        A, B = ring(y0, w0), ring(y1, w1); lean = np.arctan2(w0 - w1, max(y1 - y0, 1e-6))
        for i in range(n):
            j = (i + 1) % n; na = f[i] + f[i - 1] if f[i] @ f[i - 1] > c else f[i]; nb = f[i] + f[j] if f[i] @ f[j] > c else f[i]; N = np.array([[na[0], 0, na[1]], [nb[0], 0, nb[1]], [nb[0], 0, nb[1]], [na[0], 0, na[1]]]); N /= np.linalg.norm(N, axis=1, keepdims=True); N[:, 1] = math.tan(lean) if abs(lean) < 1.5 else 50 * np.sign(lean); N /= np.linalg.norm(N, axis=1, keepdims=True)
            u0, u1 = per[i] * k, per[i + 1] * k; quad = np.array([A[i], A[j], B[j], B[i]]); good = np.cross(quad[1] - quad[0], quad[2] - quad[0]) @ N[0] > 0; g.put(quad, N, [[u0, -y0 * k], [u1, -y0 * k], [u1, -y1 * k], [u0, -y1 * k]], [[0, 1, 2], [0, 2, 3]] if good else [[0, 2, 1], [0, 3, 2]], P_(page), np.array([t0, t0, t1, t1], float))
    for on, (y, w, t), sg in ((top, rows[-1], 1.0), (under, rows[0], -1.0)):
        if not on: continue
        T = ring(y, w); c0 = T.mean(0); v = np.vstack([T, c0]); i = np.arange(n); tri = np.stack([i, (i + 1) % n, np.full(n, n)], 1); up = np.cross(v[tri[0][1]] - v[tri[0][0]], v[tri[0][2]] - v[tri[0][0]])[1] * sg > 0; g.put(v, np.tile([0, sg, 0], (n + 1, 1)), v[:, [0, 2]] * k, tri if up else tri[:, ::-1], P_(page), t)
    m.add(g); return m


def rivet(m, at, n, r=0.022, page='worn', tint=(1, 1, 1), sides=6):
    """A round head on a plate that looks along n."""
    n = unit(n); x = np.cross([0, 1, 0], n) if abs(n[1]) < 0.9 else np.array([1.0, 0, 0]); x = unit(x); y = np.cross(n, x); a = np.linspace(0, 2 * math.pi, sides + 1)[:-1]; ring = lambda q, h: np.array([np.asarray(at) + (x * math.cos(b) + y * math.sin(b)) * q + n * h for b in a]); A, B = ring(r, 0.0), ring(r * 0.62, r * 0.62); T = np.asarray(at) + n * r * 0.8; g = Geo(); i = np.arange(sides); j = (i + 1) % sides
    side = np.array([(x * math.cos(b) + y * math.sin(b)) for b in a]); g.put(np.vstack([A, B, T[None]]), np.vstack([side * 0.9 + n * 0.45, side * 0.5 + n * 0.86, n[None]]), np.vstack([A, B, T[None]])[:, :2] * 0.7, np.vstack([np.stack([i, j, j + sides], 1), np.stack([i, j + sides, i + sides], 1), np.stack([i + sides, j + sides, np.full(sides, 2 * sides)], 1)]), P_(page), tint); m.add(g); return m


def words(m, text, font, high, T, page='plain', tint=(1, 1, 1), stretch=1.0, wide=None, deep=0.0):
    """Letters as flat shapes, `high` metres tall, in the plane of T: x to the right, y up, its z towards the reader."""
    import bpy
    c = bpy.data.curves.new('t', 'FONT'); c.body = text; c.font = bpy.data.fonts.load(font, check_existing=True); c.align_x = 'CENTER'; c.fill_mode = 'FRONT' if deep == 0 else 'BOTH'; c.extrude = deep / 2; c.resolution_u = 5; o = bpy.data.objects.new('t', c); bpy.context.scene.collection.objects.link(o); d = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); e = d.to_mesh(); e.calc_loop_triangles()
    v = np.array([q.co[:] for q in e.vertices]); t = np.array([q.vertices[:] for q in e.loop_triangles]); lo, hi = v.min(0), v.max(0); k = high / (hi[1] - lo[1]); v = v - np.array([(lo[0] + hi[0]) / 2, lo[1], 0]); sx = k * (min(1.0, wide / ((hi[0] - lo[0]) * k)) if wide else 1.0); v = v * [sx, k * stretch, k]; bpy.data.objects.remove(o)
    p = v[t].reshape(-1, 3); n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    if deep == 0: flip = n[:, 2] < 0; t = t.copy(); q = p.reshape(-1, 3, 3); q[flip] = q[flip][:, ::-1]; p = q.reshape(-1, 3); n[flip] *= -1
    g = Geo(); g.put(p, np.repeat(n, 3, 0), p[:, :2] * 0.4, np.arange(len(p)).reshape(-1, 3), P_(page), tint); m.add(g, T); return float((hi[0] - lo[0]) * sx)


def ringed(c, x, y, r, n=14, a0=0.0, a1=360.0):          # points of a circle
    a = np.radians(np.linspace(a0, a1, n)); return np.asarray(c) + np.outer(np.cos(a), x) * r + np.outer(np.sin(a), y) * r
