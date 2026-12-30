"""The workshop for Otto's friends: from forms (tools/unplace/forms.py) to a finished body for the game, on the bones of assets/people.
A figure is a heap of pieces. Each piece is a form (how far away is the skin?) or a ready mesh, and brings along how it is painted, what fine bumps it has, which bones carry it and how the face moves it.
What happens to them: cast finely with OpenVDB, reduced to a clean mesh, pressed back on to the form, unwrapped, and then every point of the picture asks the paint at its own place in space what colour it is. So a stitch is a stitch
and not a smear, whatever the triangles are like. See README.md in this folder.
Runs in Blender's own Python:  Blender -b --factory-startup -P tools/friends/make.py -- dax"""
import hashlib, json, math, os, sys, time
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, '..', '..')); sys.path.insert(0, os.path.join(ROOT, 'tools', 'unplace'))
import forms
from forms import *
forms.CORES = 6
ASSETS = os.path.join(ROOT, 'assets', 'friends')
BONES = ['hips', 'spine', 'chest', 'neck', 'head', 'shoulderL', 'armL', 'foreL', 'handL', 'thighL', 'shinL', 'footL', 'toesL', 'shoulderR', 'armR', 'foreR', 'handR', 'thighR', 'shinR', 'footR', 'toesR']
UP = dict(hips=None, spine='hips', chest='spine', neck='chest', head='neck', shoulderL='chest', armL='shoulderL', foreL='armL', handL='foreL', thighL='hips', shinL='thighL', footL='shinL', toesL='footL', shoulderR='chest', armR='shoulderR', foreR='armR', handR='foreR', thighR='hips', shinR='thighR', footR='shinR', toesR='footR')
I = {b: i for i, b in enumerate(BONES)}
TWIN = [I[b[:-1] + ('R' if b[-1] == 'L' else 'L')] if b[-1] in 'LR' else I[b] for b in BONES]		# the same bone on the other side


# ---- colours ---------------------------------------------------------------------------------------------------------------------
def linear(c): c = np.asarray(c, float); return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
def screen(c): c = np.clip(c, 0, 1); return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)
def ink(h):
    """'#rrggbb' as one sees it on a screen -> how much light it throws back."""
    h = h.lstrip('#'); return linear([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]).astype(F)
def over(c, new, m):
    """Paint: `new` where m is 1, the old colour where it is 0."""
    m = np.broadcast_to(np.clip(np.asarray(m, F), 0, 1), (len(c),))[:, None]; return c * (1 - m) + np.asarray(new, F) * m


# ---- lines on the skin, in two dimensions ------------------------------------------------------------------------------------------
def stroke(x, y, pts, w=0.002, n=10):
    """How far a place is from a pen stroke along these points; each is x, y and, if one likes, half the width there. Below nothing: under the pen. Second: how far along, 0..1."""
    q = np.asarray(pts, float); q = q if q.shape[1] > 2 else np.hstack([q, np.full((len(q), 1), w)]); c = curve(q, n) if len(q) > 2 else q.astype(F); best = np.full(len(x), 1e3, F); along = np.zeros(len(x), F); m = len(c) - 1
    for i in range(m):
        ax, ay, aw = c[i]; bx, by, bw = c[i + 1]; dx, dy = bx - ax, by - ay; t = np.clip(((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-12), 0, 1); d = np.hypot(x - ax - t * dx, y - ay - t * dy) - (aw + (bw - aw) * t); k = d < best; best = np.where(k, d, best); along = np.where(k, (i + t) / m, along)
    return best.astype(F), along.astype(F)
def pen(d, soft=0.0006): return ss(soft, -soft, d)
def blob(x, y, at, r): return np.exp(-(((x - at[0]) / r[0]) ** 2 + ((y - at[1]) / r[1]) ** 2)).astype(F)
def poly(x, y, pts, n=8):
    """How far inside (below nothing) or outside a closed smooth outline."""
    q = np.asarray(pts, float); m = len(q); c = np.vstack([q[-2:], q, q[:3]]); out = []
    for i in range(1, m + 1):
        t = np.linspace(0, 1, n, endpoint=False)[:, None]; a, b, d, e = c[i:i + 4]; out.append(0.5 * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t ** 3))
    return sharp(x, y, np.vstack(out))
def sharp(x, y, c):
    """The same with straight edges."""
    c = np.asarray(c, F); best = np.full(len(x), 1e9, F); odd = np.zeros(len(x), bool); m = len(c)
    for i in range(m):
        ax, ay = c[i]; bx, by = c[(i + 1) % m]; dx, dy = bx - ax, by - ay; t = np.clip(((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-12), 0, 1); best = np.minimum(best, (x - ax - t * dx) ** 2 + (y - ay - t * dy) ** 2)
        if ay != by: odd ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay) + ax)
    return np.where(odd, -1, 1).astype(F) * np.sqrt(best)


# ---- pieces ----------------------------------------------------------------------------------------------------------------------
class Look:
    """What the paint gets to know about the places it paints."""
    def __init__(s, p, n, open_, fold): s.p = p; s.n = n; s.x, s.y, s.z = p[:, 0], p[:, 1], p[:, 2]; s.open = open_; s.fold = fold; s.c = np.zeros((len(p), 3), F); s.rough = np.full(len(p), 0.6, F); s.metal = np.zeros(len(p), F); s.glow = np.zeros(len(p), F)
    def fill(s, colour, rough=0.6): s.c[:] = np.asarray(colour, F); s.rough[:] = rough; return s
    def on(s, m, colour, rough=None, metal=None):
        s.c = over(s.c, colour, m); m = np.clip(m, 0, 1)
        if rough is not None: s.rough = s.rough * (1 - m) + rough * m
        if metal is not None: s.metal = s.metal * (1 - m) + metal * m
        return s


class Piece:
    """form(p): the form. box: where it is (lowest corner, highest corner). h: the grain of the clay. tris: how many triangles stay.
    paint(look): fills look.c (light, not screen colours), look.rough, look.metal. bump(p): fine hills in metres, only for the light. bones: the name of one bone, or a function p -> weights (a column for each of BONES).
    shapes: {name: p -> where p goes, or the places themselves}. rest(p): where the clay goes before anything else (a mouth is modelled open and shut afterwards). mirror: make a second one on the other side of x = 0 that shares the picture. mesh: (p, t, n) instead of a form. grow: (place, how much): made larger round that place at the very end. dense: how much sharper than the others it is painted.
    cares(p): 0..1, where the mesh has to stay fine. keep(p): below nothing where nobody will ever see it (those triangles go)."""
    def __init__(s, name, form=None, box=None, h=0.0025, tris=4000, paint=None, bump=None, bones='head', shapes=None, mirror=False, mesh=None, dense=1.0, sheet='body', cares=None, keep=None, steep=1.6, node=None, fold=0.006, eps=0.0008, rest=None, grow=None):
        s.__dict__.update({k: v for k, v in locals().items() if k != 's'}); s.shapes = shapes or {}; s.node = node or sheet
    def make(s):
        t0 = time.time()
        if s.mesh is not None: p, t = np.asarray(s.mesh[0], F), np.asarray(s.mesh[1], np.int64); n = np.asarray(s.mesh[2], F) if len(s.mesh) > 2 and s.mesh[2] is not None else normals(p, t)
        else:
            p, t, n = cast(s.form, s.box[0], s.box[1], s.h, s.steep, 0.0, polish=1)
            if s.keep is not None: p, t, n = without(p, t, n, evaluate(s.keep, p) >= 0)
            k = len(t)
            if s.tris and s.tris < len(t):
                p, t = reduce(p, t, s.tris, None if s.cares is None else evaluate(s.cares, p))
                for _ in range(2):
                    g, d = gradient(s.form, p, s.h * 0.4, True); l = np.maximum(length(g), 0.35); p = p - g * (np.clip(d / l, -s.h * 0.5, s.h * 0.5) / np.maximum(length(g), 1e-6))[:, None]
                n = gradient(s.form, p, s.h * 0.4); n /= np.maximum(length(n), 1e-9)[:, None]
            print(f'  {s.name}: {k} -> {len(t)} triangles, {time.time() - t0:.1f} s', flush=True)
        s.p, s.t, s.n = p.astype(F), t, n.astype(F); return s


def without(p, t, n, good):
    t = t[good[t].any(1)]; u, inv = np.unique(t, return_inverse=True); return p[u], inv.reshape(-1, 3), n[u]
def normals(p, t):
    a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]; w = np.cross(b - a, c - a); n = np.zeros_like(p, dtype=np.float64)
    for i in range(3): np.add.at(n, t[:, i], w)
    return (n / np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]).astype(F)


def to_blender(p, t, name='m'):
    import bpy
    m = bpy.data.meshes.new(name); m.vertices.add(len(p)); m.vertices.foreach_set('co', p.astype(np.float32).ravel()); m.loops.add(t.size); m.loops.foreach_set('vertex_index', t.ravel().astype(np.int32)); m.polygons.add(len(t)); m.polygons.foreach_set('loop_start', np.arange(0, t.size, 3, dtype=np.int32)); m.update(calc_edges=True); o = bpy.data.objects.new(name, m); bpy.context.scene.collection.objects.link(o); return o
def from_blender(m):
    m.calc_loop_triangles(); p = np.empty(len(m.vertices) * 3, np.float32); m.vertices.foreach_get('co', p); t = np.empty(len(m.loop_triangles) * 3, np.int32); m.loop_triangles.foreach_get('vertices', t); return p.reshape(-1, 3), t.reshape(-1, 3).astype(np.int64)


CARE = 2e-5
def reduce(p, t, want, cares=None):
    """Fewer triangles where the form is quiet."""
    import bpy
    o = to_blender(p, t); d = o.modifiers.new('d', 'DECIMATE'); d.ratio = want / len(t); d.use_collapse_triangulate = True
    if cares is not None:
        g = o.vertex_groups.new(name='g'); w = np.clip(1 - cares, 0.0, 1); k = np.maximum(np.round(w * 20).astype(int), 1)
        for i in np.unique(k): g.add(np.flatnonzero(k == i).tolist(), float(i) / 20, 'REPLACE')
        d.vertex_group = 'g'; d.vertex_group_factor = CARE		# (more, and it would only ever thin out the quiet places)
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); q, u = from_blender(e.to_mesh()); e.to_mesh_clear(); m = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(m); return q, u


# ---- the picture ---------------------------------------------------------------------------------------------------------------------
def charts(p, t, small=0.012):
    """Cuts a skin into a few large patches, each looking more or less one way; small folds do not count. -> the number of the patch for every triangle"""
    n = normals(p, t)
    for _ in range(14): f = n[t].sum(1); m = np.zeros_like(n); [np.add.at(m, t[:, i], f) for i in range(3)]; n = m / np.maximum(np.linalg.norm(m, axis=1), 1e-9)[:, None]
    f = n[t].sum(1); f /= np.maximum(np.linalg.norm(f, axis=1), 1e-9)[:, None]; ways = np.array([[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1.12], [0, 0, -1.12]], F); label = (f @ ways.T).argmax(1); e = np.sort(np.vstack([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1); who = np.tile(np.arange(len(t)), 3); key = e[:, 0].astype(np.int64) * len(p) + e[:, 1]; o = np.argsort(key, kind='stable'); key, who = key[o], who[o]; same = np.flatnonzero(key[1:] == key[:-1]); A, B = who[same], who[same + 1]; area = np.linalg.norm(np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), axis=1); part = np.arange(len(t))
    # what hangs together
    while True:
        r = part.copy(); np.minimum.at(r, A, part[B]); np.minimum.at(r, B, part[A]); r = r[r]
        if (r == part).all(): break
        part = r
    whole = np.bincount(part, area, len(t))
    def islands(label):
        k = np.arange(len(t)); g = label[A] == label[B]; a, b = A[g], B[g]
        while True:
            r = k.copy(); np.minimum.at(r, a, k[b]); np.minimum.at(r, b, k[a]); r = r[r]
            if (r == k).all(): return k
            k = r
    for _ in range(12):
        k = islands(label); size = np.bincount(k, area, len(t)); tiny = size[k] < small * whole[part]
        if not tiny.any(): break
        g = (k[A] != k[B]); a = np.r_[A[g], B[g]]; b = np.r_[B[g], A[g]]; h = tiny[a]; a, b = a[h], b[h]
        if len(a) == 0: break
        pair = k[a].astype(np.int64) * len(t) + k[b]; u, c = np.unique(pair, return_counts=True); src, dst = u // len(t), u % len(t); w = c * (1 + 3 * (size[dst] > size[src])); o = np.lexsort((-w, src)); src, dst = src[o], dst[o]; first = np.r_[True, src[1:] != src[:-1]]; go = np.arange(len(t)); ok = size[dst[first]] >= size[src[first]]; go[src[first][ok]] = dst[first][ok]; label = go[k] + 6
    return islands(label)


def unwrap(pieces, size, gap=6):
    """Lays the skin of all these pieces flat on one sheet. -> for each piece an array: triangle, corner, (u, v), v from the top."""
    import bpy
    k = 0; P, T, W, K = [], [], [], []
    for i, q in enumerate(pieces): P.append(q.p); T.append(q.t + k); W.append(np.full(len(q.t), i)); K.append(charts(q.p, q.t) + len(np.concatenate(K)) if K else charts(q.p, q.t)); k += len(q.p)
    P, T, W, K = np.vstack(P), np.vstack(T), np.concatenate(W), np.concatenate(K); o = to_blender(P, T); m = o.data; m.uv_layers.new(name='uv'); e = np.empty(len(m.edges) * 2, np.int32); m.edges.foreach_get('vertices', e); e = np.sort(e.reshape(-1, 2), 1); key = e[:, 0].astype(np.int64) * len(P) + e[:, 1]; order = np.argsort(key); f = np.sort(np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1); fk = f[:, 0].astype(np.int64) * len(P) + f[:, 1]; at = order[np.searchsorted(key[order], fk)]; lo = np.full(len(e), 1 << 60, np.int64); hi = np.full(len(e), -1, np.int64); kk = np.tile(K, 3); np.minimum.at(lo, at, kk); np.maximum.at(hi, at, kk); m.edges.foreach_set('use_seam', lo != hi)
    bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.unwrap(method='ANGLE_BASED', margin=0.0); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT'); uv = np.empty(T.size * 2, np.float32); m.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 3, 2)
    dense = np.array([1.0 if callable(q.dense) else q.dense for q in pieces], np.float32)[W]
    for i, q in enumerate(pieces):
        if callable(q.dense): w = W == i; d = q.dense(P[T[w]].mean(1).astype(F)); kk = K[w]; u, inv = np.unique(kk, return_inverse=True); dense[w] = (np.bincount(inv, d) / np.bincount(inv))[inv]
    uv = uv * dense[:, None, None]; a = uv[:, 1] - uv[:, 0]; b = uv[:, 2] - uv[:, 0]; uv = uv * math.sqrt(0.6 / max(float(np.abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]).sum() / 2), 1e-12)); m.uv_layers[0].data.foreach_set('uv', uv.ravel()); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='ADD', margin=gap / size, shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT'); uv = np.empty(T.size * 2, np.float32); m.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 3, 2).copy(); uv[..., 1] = 1 - uv[..., 1]; bpy.data.objects.remove(o); bpy.data.meshes.remove(m)
    a = uv[:, 1] - uv[:, 0]; b = uv[:, 2] - uv[:, 0]; print(f'  unwrapped {len(T)} triangles in {len(np.unique(K))} patches, {np.abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]).sum() / 2 * 100:.0f} % of the sheet, {uv.min():.2f} .. {uv.max():.2f}', flush=True); return [uv[W == i] for i in range(len(pieces))]


def frames(p, t, n, uv):
    """Corners that carry their own place in the picture, and which way the picture runs there. -> which corner of the mesh, triangles, uv, tangents (x, y, z, hand)"""
    key = np.empty((t.size, 3), np.int64); key[:, 0] = t.ravel(); key[:, 1:] = np.round(uv.reshape(-1, 2) * 262144).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); src = t.ravel()[first]; T = inv.reshape(-1, 3); U = uv.reshape(-1, 2)[first]
    e1, e2 = p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]; d1, d2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]; det = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]; sg = np.where(det < 0, -1.0, 1.0)[:, None]; a = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) * sg; b = -(e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) * sg; A = np.zeros((len(src), 3)); B = np.zeros((len(src), 3))
    for i in range(3): np.add.at(A, T[:, i], a); np.add.at(B, T[:, i], b)
    N = n[src]; A -= N * np.einsum('ij,ij->i', A, N)[:, None]; l = np.linalg.norm(A, axis=1); bad = l < 1e-12; A[bad] = np.cross(N[bad], [0.31, 0.95, 0.02]); A /= np.maximum(np.linalg.norm(A, axis=1), 1e-12)[:, None]; w = np.where(np.einsum('ij,ij->i', np.cross(N, A), B) < 0, -1.0, 1.0); return src, T, U.astype(F), np.hstack([A, w[:, None]]).astype(F)


def raster(uv, t, size):
    """Which triangle each point of the picture belongs to, and where in it. -> point (row * size + column), triangle, (b0, b1, b2)"""
    q = uv[t] * size - 0.5; lo = np.floor(q.min(1)).astype(int); hi = np.ceil(q.max(1)).astype(int); lo = np.clip(lo, 0, size - 1); hi = np.clip(hi, 0, size - 1); w = hi - lo + 1; c = w[:, 0] * w[:, 1]; out = []
    order = np.arange(len(t)); step = 4_000_000; ends = np.cumsum(c); a = 0
    while a < len(t):
        b = max(int(np.searchsorted(ends, (ends[a - 1] if a else 0) + step)), a + 1); i = order[a:b]; k = np.repeat(i, c[i]); s = np.arange(len(k)) - np.repeat(np.cumsum(c[i]) - c[i], c[i]); x = lo[k, 0] + s % w[k, 0]; y = lo[k, 1] + s // w[k, 0]; A, B, C = q[k, 0], q[k, 1], q[k, 2]; det = (B[:, 0] - A[:, 0]) * (C[:, 1] - A[:, 1]) - (B[:, 1] - A[:, 1]) * (C[:, 0] - A[:, 0]); det = np.where(np.abs(det) < 1e-12, 1e-12, det)
        b1 = ((x - A[:, 0]) * (C[:, 1] - A[:, 1]) - (y - A[:, 1]) * (C[:, 0] - A[:, 0])) / det; b2 = ((B[:, 0] - A[:, 0]) * (y - A[:, 1]) - (B[:, 1] - A[:, 1]) * (x - A[:, 0])) / det; b0 = 1 - b1 - b2; ok = (b0 > -0.02) & (b1 > -0.02) & (b2 > -0.02); out.append((y[ok] * size + x[ok], k[ok], np.stack([b0, b1, b2], 1)[ok].astype(F))); a = b
    at = np.concatenate([o[0] for o in out]); tri = np.concatenate([o[1] for o in out]); bc = np.concatenate([o[2] for o in out]); m = bc.min(1); o = np.lexsort((-m, at)); at, tri, bc = at[o], tri[o], bc[o]; keep = np.r_[True, at[1:] != at[:-1]]; return at[keep], tri[keep], bc[keep]


def spread(a, have):
    """Fills what lies between the pieces with the colours next to it, so that nothing foreign shines in from far away."""
    h, w = have.shape; levels = [(a * have[..., None], have.astype(F))]
    while levels[-1][0].shape[0] > 1:
        c, m = levels[-1]; c = c[0::2, 0::2] + c[1::2, 0::2] + c[0::2, 1::2] + c[1::2, 1::2]; m = m[0::2, 0::2] + m[1::2, 0::2] + m[0::2, 1::2] + m[1::2, 1::2]; levels.append((c, m))
    c, m = levels[-1]; low = c / np.maximum(m, 1e-9)[..., None]
    for c, m in levels[-2::-1]:
        up = np.repeat(np.repeat(low, 2, 0), 2, 1); k = np.clip(m, 0, 1)[..., None]; low = np.where(m[..., None] > 0, (c / np.maximum(m, 1e-9)[..., None]) * k + up * (1 - k), up)
    return np.where(have[..., None], a, low).astype(F)


def bake(sheet, pieces, size, world=None, reach=0.06, warm=(0.55, 0.40, 0.36)):
    """Paints one sheet. world(p): the form of everything, for how open to the sky each place is. warm: what colour the soft shadows in the corners have. -> colour (light), surface (openness, dullness, metal), bumps"""
    t0 = time.time(); uvs = unwrap(pieces, size); C = np.zeros((size * size, 3), F); S = np.zeros((size * size, 3), F); N = np.zeros((size * size, 3), F); have = np.zeros(size * size, bool)
    for q, uv in zip(pieces, uvs):
        q.src, q.T, q.uv, q.tan = frames(q.p, q.t, q.n, uv); q.open = shade(world or q.form, grown(q.p, q.grow) if world else q.p, q.n, reach, 5) if (world or q.form) is not None else np.ones(len(q.p), F); at, tri, bc = raster(q.uv, q.T, size); k = q.T[tri]; s = q.src[k]
        P = np.einsum('ij,ijk->ik', bc, q.p[s]).astype(F); M = np.einsum('ij,ijk->ik', bc, q.n[s]).astype(F); A = np.einsum('ij,ijk->ik', bc, q.tan[k][..., :3]).astype(F); H = q.tan[k][:, 0, 3]; O = np.einsum('ij,ij->i', bc, q.open[s]).astype(F); B = np.cross(M, A) * H[:, None]
        def job(r, q=q, P=P, M=M, A=A, B=B, O=O):
            p, m = P[r[0]:r[1]], M[r[0]:r[1]]; m = m / np.maximum(length(m), 1e-9)[:, None]; k4 = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1]], F); g = m; fold = np.zeros(len(p), F)
            if q.form is not None:
                g = sum(k4[i][None] * q.form(p + k4[i] * F(q.h * 0.35))[:, None] for i in range(4)); g = g / np.maximum(length(g), 1e-9)[:, None]; g = np.where((np.einsum('ij,ij->i', g, m) > 0.2)[:, None], g, m); fold = np.clip((F(q.fold) - q.form(p + m * F(q.fold))) / F(q.fold), -1, 1)
            if q.bump is not None: e = F(q.eps); d = sum(k4[i][None] * q.bump(p + k4[i] * e)[:, None] for i in range(4)) / (4 * e); g = g - (d - g * np.einsum('ij,ij->i', d, g)[:, None]); g = g / np.maximum(length(g), 1e-9)[:, None]
            a, b, m2 = A[r[0]:r[1]], B[r[0]:r[1]], M[r[0]:r[1]]; det = np.einsum('ij,ij->i', np.cross(a, b), m2); det = np.where(np.abs(det) < 1e-6, 1e-6, det); tn = np.stack([np.einsum('ij,ij->i', g, np.cross(b, m2)) / det, np.einsum('ij,ij->i', g, np.cross(m2, a)) / det, np.einsum('ij,ij->i', g, np.cross(a, b)) / det], 1); tn /= np.maximum(length(tn), 1e-9)[:, None]; tn[:, 2] = np.maximum(tn[:, 2], 0.05)
            l = Look(p, g, O[r[0]:r[1]], fold); q.paint(l); o = l.open; shadow = 1 - (1 - np.asarray(warm, F))[None] * ((1 - o) * 0.75)[:, None]; return np.hstack([np.clip(l.c * shadow, 0, 1), o[:, None], np.clip(l.rough, 0.03, 1)[:, None], np.clip(l.metal, 0, 1)[:, None], tn]).astype(F)
        parts = [(i, min(i + 50_000, len(P))) for i in range(0, len(P), 50_000)]; r = np.concatenate(forms._pool(job, parts)) if parts else np.zeros((0, 9), F); C[at] = r[:, :3]; S[at] = r[:, 3:6]; N[at] = r[:, 6:9]; have[at] = True
    h = have.reshape(size, size); print(f'  {sheet}: painted {have.mean() * 100:.0f} % of {size} x {size}, {time.time() - t0:.1f} s', flush=True); return spread(C.reshape(size, size, 3), h), spread(S.reshape(size, size, 3), h), spread(N.reshape(size, size, 3), h)


# ---- files ---------------------------------------------------------------------------------------------------------------------------
def webp(path, a, q=93):
    import bpy
    h, w, c = a.shape; full = np.ones((h, w, 4), np.float32); full[..., :c] = np.clip(a, 0, 1); o = bpy.data.images.new('out', w, h, alpha=True); o.alpha_mode = 'CHANNEL_PACKED'; o.pixels.foreach_set(full[::-1].ravel()); o.file_format = 'WEBP'; os.makedirs(os.path.dirname(path), exist_ok=True); o.save(filepath=path, quality=q); bpy.data.images.remove(o)
def picture(path, a, q=95):
    """png or jpg, whatever the name says; the colour of a jpg is as sharp as its light, which bumps need."""
    import OpenImageIO as oiio
    h, w, c = a.shape; s = oiio.ImageSpec(w, h, c, 'uint8'); s.attribute('compression', f'jpeg:{q}'); s.attribute('jpeg:subsampling', '4:4:4'); o = oiio.ImageBuf(s); o.set_pixels(oiio.ROI(), np.ascontiguousarray(np.clip(a, 0, 1).astype(np.float32))); os.makedirs(os.path.dirname(path), exist_ok=True); o.write(path)
def load(path):
    import OpenImageIO as oiio
    return oiio.ImageBuf(path).get_pixels(oiio.FLOAT)


def settings(name, kind):
    """How Godot takes a picture in, so that already the first import is the right one: colours as BC7, bumps as two exact channels."""
    p = os.path.join(ASSETS, 'textures', name + '.import'); keys = {'compress/mode': 2, 'compress/high_quality': 'true', 'compress/normal_map': 1 if kind == 'normal' else 2, 'mipmaps/generate': 'true', 'mipmaps/limit': -1, 'roughness/mode': 0, 'process/fix_alpha_border': 'false', 'detect_3d/compress_to': 0}
    if kind == 'cut': keys.update({'mipmaps/preserve_alpha_test_coverage': 'true', 'mipmaps/alpha_test_threshold': 0.4, 'process/fix_alpha_border': 'true'})
    if os.path.exists(p): return
    with open(p, 'w') as f: f.write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/friends/textures/{name}"\n\n[params]\n\n' + ''.join(f'{k}={v}\n' for k, v in keys.items()))


def save_sheet(who, sheet, C, S, N):
    d = os.path.join(ASSETS, 'textures'); webp(os.path.join(d, f'{who}_{sheet}_color.webp'), screen(C), 94); webp(os.path.join(d, f'{who}_{sheet}_surface.webp'), S, 92); picture(os.path.join(d, f'{who}_{sheet}_normal.jpg'), N * 0.5 + 0.5, 95)
    for k, e, w in (('color', 'webp', 'color'), ('surface', 'webp', 'color'), ('normal', 'jpg', 'normal')): settings(f'{who}_{sheet}_{k}.{e}', w)


def four(w):
    """At most four bones for a corner."""
    j = np.argsort(-w, axis=1)[:, :4]; v = np.take_along_axis(w, j, 1); v = np.where(v < 0.004, 0, v); v = v / np.maximum(v.sum(1, keepdims=True), 1e-9); j = np.where(v > 0, j, 0); return j.astype(np.uint16), v.astype(np.float32)


class Gltf:
    """Writes what Godot reads: name.gltf and name.bin."""
    def __init__(s, name): s.name = name; s.d = dict(asset=dict(version='2.0', generator='tools/friends/kit.py'), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], materials=[], accessors=[], bufferViews=[], buffers=[], samplers=[dict(magFilter=9729, minFilter=9987, wrapS=10497, wrapT=10497)], images=[], textures=[]); s.b = b''; s.mats = {}; s.tex = {}
    def acc(s, a, kind, target=None, box=False):
        a = np.ascontiguousarray(a); ct = {np.dtype(np.float32): 5126, np.dtype(np.uint16): 5123, np.dtype(np.uint32): 5125}[a.dtype]; s.b += b'\0' * (-len(s.b) % 4); v = dict(buffer=0, byteOffset=len(s.b), byteLength=a.nbytes)
        if target: v['target'] = target
        s.b += a.tobytes(); s.d['bufferViews'].append(v); q = dict(bufferView=len(s.d['bufferViews']) - 1, componentType=ct, count=int(a.size if kind == 'SCALAR' else len(a)), type=kind)
        if box: q['min'] = [float(x) for x in a.min(0)]; q['max'] = [float(x) for x in a.max(0)]
        s.d['accessors'].append(q); return len(s.d['accessors']) - 1
    def texture(s, file):
        if file not in s.tex: s.d['images'].append(dict(uri='textures/' + file)); s.d['textures'].append(dict(source=len(s.d['images']) - 1, sampler=0)); s.tex[file] = len(s.d['textures']) - 1
        return dict(index=s.tex[file])
    def material(s, name, color=None, surface=None, normal=None, rough=1.0, metal=None, tint=None, blend=False, glow=None, glow_map=None, cut=None, both=False):
        if name in s.mats: return s.mats[name]
        m = dict(name=name, pbrMetallicRoughness=dict(metallicFactor=(1 if surface else 0) if metal is None else metal, roughnessFactor=rough)); q = m['pbrMetallicRoughness']
        if tint is not None: q['baseColorFactor'] = [float(v) for v in tint]
        if color: q['baseColorTexture'] = s.texture(color)
        if surface: q['metallicRoughnessTexture'] = s.texture(surface); m['occlusionTexture'] = s.texture(surface)
        if normal: m['normalTexture'] = s.texture(normal)
        if glow is not None: m['emissiveFactor'] = [float(v) for v in glow]
        if glow_map: m['emissiveTexture'] = s.texture(glow_map)
        if blend: m['alphaMode'] = 'BLEND'
        if cut: m['alphaMode'] = 'MASK'; m['alphaCutoff'] = cut
        if both: m['doubleSided'] = True
        s.d['materials'].append(m); s.mats[name] = len(s.d['materials']) - 1; return s.mats[name]
    def mesh(s, name, surfaces, shapes=(), skin=True):
        """surfaces: dicts with p, n, t, uv, tan, material, and joints + weights, colour, moves ({shape: (dp, dn)})."""
        prims = []
        for q in surfaces:
            at = dict(POSITION=s.acc(q['p'].astype(np.float32), 'VEC3', 34962, True), NORMAL=s.acc(q['n'].astype(np.float32), 'VEC3', 34962))
            if q.get('tan') is not None: at['TANGENT'] = s.acc(q['tan'].astype(np.float32), 'VEC4', 34962)
            if q.get('uv') is not None: at['TEXCOORD_0'] = s.acc(q['uv'].astype(np.float32), 'VEC2', 34962)
            if q.get('uv2') is not None: at['TEXCOORD_1'] = s.acc(q['uv2'].astype(np.float32), 'VEC2', 34962)
            if q.get('colour') is not None: at['COLOR_0'] = s.acc(q['colour'].astype(np.float32), 'VEC4' if q['colour'].shape[1] == 4 else 'VEC3', 34962)
            if skin: at['JOINTS_0'] = s.acc(q['joints'], 'VEC4', 34962); at['WEIGHTS_0'] = s.acc(q['weights'], 'VEC4', 34962)
            r = dict(attributes=at, indices=s.acc(q['t'].ravel().astype(np.uint32 if len(q['p']) > 65535 else np.uint16), 'SCALAR', 34963), material=q['material'])
            if shapes: z = np.zeros_like(q['p'], np.float32); r['targets'] = [dict(POSITION=s.acc(q['moves'].get(k, (z, z))[0].astype(np.float32), 'VEC3', 34962, True), NORMAL=s.acc(q['moves'].get(k, (z, z))[1].astype(np.float32), 'VEC3', 34962)) for k in shapes]
            prims.append(r)
        m = dict(name=name, primitives=prims)
        if shapes: m['weights'] = [0.0] * len(shapes); m['extras'] = dict(targetNames=list(shapes))
        s.d['meshes'].append(m); s.d['nodes'].append(dict(name=name, mesh=len(s.d['meshes']) - 1, **(dict(skin=0) if skin else {}))); return len(s.d['nodes']) - 1
    def skeleton(s, at, top):
        """at: where each joint is, in metres from the ground. top: the nodes that hang on it."""
        k = len(s.d['nodes'])
        for b in BONES:
            u = UP[b]; n = dict(name=b, translation=[float(v) for v in np.asarray(at[b], float) - (np.asarray(at[u], float) if u else 0)]); c = [k + I[x] for x in BONES if UP[x] == b]
            if c: n['children'] = c
            s.d['nodes'].append(n)
        m = np.tile(np.eye(4, dtype=np.float32), (21, 1, 1)); m[:, 3, :3] = -np.array([at[b] for b in BONES], np.float32); s.d['skins'] = [dict(inverseBindMatrices=s.acc(m.reshape(21, 16), 'MAT4'), skeleton=k, joints=list(range(k, k + 21)))]; s.d['nodes'].append(dict(name=s.name, children=top + [k])); s.d['scenes'][0]['nodes'] = [len(s.d['nodes']) - 1]
    def write(s, folder=ASSETS):
        if not s.d['scenes'][0]['nodes']: s.d['nodes'].append(dict(name=s.name, children=list(range(len(s.d['nodes']))))); s.d['scenes'][0]['nodes'] = [len(s.d['nodes']) - 1]
        # the sum of the .bin stands in the .gltf: Godot looks only at that one, and would miss it when nothing but weights has changed
        s.d['buffers'] = [dict(uri=s.name + '.bin', byteLength=len(s.b), extras=dict(sum=hashlib.md5(bytes(s.b)).hexdigest()))]; d = {k: v for k, v in s.d.items() if v != []}; os.makedirs(folder, exist_ok=True)
        with open(os.path.join(folder, s.name + '.gltf'), 'w') as f: json.dump(d, f, separators=(',', ':'))
        with open(os.path.join(folder, s.name + '.bin'), 'wb') as f: f.write(s.b)
        i = os.path.join(folder, s.name + '.gltf.import')
        if not os.path.exists(i):
            with open(i, 'w') as f: f.write(f'[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[deps]\n\nsource_file="res://assets/friends/{s.name}.gltf"\n\n[params]\n\nnodes/root_type=""\nnodes/root_name=""\nnodes/apply_root_scale=true\nnodes/root_scale=1.0\nmeshes/ensure_tangents=true\nmeshes/generate_lods=true\nmeshes/create_shadow_meshes=false\nmeshes/light_baking=0\nskins/use_named_skins=true\nanimation/import=false\nimport_script/path="res://scripts/import/tidy.gd"\ngltf/naming_version=2\ngltf/embedded_image_handling=1\n')


# ---- a whole figure -------------------------------------------------------------------------------------------------------------------
def grown(p, g): return p if not g else (V(*g[0]) + (p - V(*g[0])) * F(g[1])).astype(F)
def weights(q, p):
    if callable(q.bones): return q.bones(p)
    w = np.zeros((len(p), len(BONES)), F); w[:, I[q.bones]] = 1; return w


def surface(q, shapes, material):
    """A painted piece (and its twin) as it goes into the file."""
    s = q.src; at = q.p if q.rest is None else q.rest(q.p.copy()).astype(F); base = normals(q.p, q.t); now = normals(at, q.t); n = q.n if q.rest is None else q.n + now - base; n = (n / np.maximum(length(n), 1e-9)[:, None]).astype(F); p, n = at[s], n[s]; w = weights(q, q.p)[s]; moves = {}; tan = q.tan.copy(); a = tan[:, :3]; a -= n * np.einsum('ij,ij->i', a, n)[:, None]; tan[:, :3] = a / np.maximum(length(a), 1e-9)[:, None]
    for k in shapes:
        if k not in q.shapes: continue
        to = q.shapes[k]; to = (to(q.p.copy()) if callable(to) else to).astype(F); m = normals(to, q.t) - now; moves[k] = ((to - at)[s], m[s])
    if q.grow: p = grown(p, q.grow); moves = {k: (v[0] * F(q.grow[1]), v[1]) for k, v in moves.items()}
    a = dict(p=p, n=n, t=q.T, uv=q.uv, tan=tan, material=material, moves=moves); a['joints'], a['weights'] = four(w); out = [a]
    if q.mirror:
        f = np.array([-1, 1, 1], F); b = dict(p=p * f, n=n * f, t=q.T[:, ::-1], uv=q.uv, tan=tan * np.array([-1, 1, 1, -1], F), material=material, moves={k: (v[0] * f, v[1] * f) for k, v in moves.items()}); b['joints'], b['weights'] = four(w[:, TWIN]); out.append(b)
    return out


def merged(surfaces):
    """Several surfaces with the same material as one."""
    k = 0; T = []; keys = {m for q in surfaces for m in q['moves']}
    for q in surfaces: T.append(q['t'] + k); k += len(q['p'])
    r = {a: np.concatenate([q[a] for q in surfaces]) for a in ('p', 'n', 'uv', 'tan', 'joints', 'weights')}; r['t'] = np.vstack(T); r['material'] = surfaces[0]['material']; r.update({'uv2': np.concatenate([q['uv2'] for q in surfaces])} if 'uv2' in surfaces[0] else {}); z = lambda q: np.zeros_like(q['p']); r['moves'] = {m: tuple(np.concatenate([q['moves'].get(m, (z(q), z(q)))[i] for q in surfaces]) for i in (0, 1)) for m in keys}; return r


# ---- a quick look ---------------------------------------------------------------------------------------------------------------------
def studio(to, things, shots, size=(700, 900), samples=24, sky=(0.52, 0.60, 0.72), sun=3.0, back=(0.30, 0.33, 0.38)):
    """One picture from several sides. things: dicts with p, t, n and colour (a row for each corner, light) or image files (color, surface, normal) with uv, and rough. shots: (from, to, lens in mm)."""
    import bpy, mathutils
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; import addon_utils; addon_utils.enable('cycles'); s.render.engine = 'CYCLES'; c = bpy.context.preferences.addons['cycles'].preferences; c.compute_device_type = 'METAL'; c.get_devices()
    for d in c.devices: d.use = d.type != 'CPU'
    s.cycles.device = 'GPU'; s.cycles.samples = samples; s.cycles.use_denoising = True; s.cycles.max_bounces = 4; Z = lambda v: (float(v[0]), float(-v[2]), float(v[1]))		# Blender's z is up
    for i, q in enumerate(things):
        p, t, n = q['p'], q['t'], q['n']; m = to_blender(np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1), t, f'o{i}').data; m.normals_split_custom_set_from_vertices(np.stack([n[:, 0], -n[:, 2], n[:, 1]], 1).astype(np.float64)); a = bpy.data.materials.new(f'a{i}'); a.use_nodes = True; g = a.node_tree; b = g.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = q.get('rough', 0.5) if np.ndim(q.get('rough', 0.5)) == 0 else 0.5; tint = None
        if q.get('colour') is not None:
            k = m.color_attributes.new('c', 'FLOAT_COLOR', 'POINT'); col = np.ones((len(p), 4), np.float32); col[:, :3] = q['colour'][:, :3]; k.data.foreach_set('color', col.ravel()); v = g.nodes.new('ShaderNodeVertexColor'); v.layer_name = 'c'; tint = v.outputs['Color']; g.links.new(tint, b.inputs['Base Color'])
        if np.ndim(q.get('rough', 0.5)) == 1: k = m.color_attributes.new('r', 'FLOAT_COLOR', 'POINT'); k.data.foreach_set('color', np.repeat(q['rough'].astype(np.float32), 4)); v = g.nodes.new('ShaderNodeVertexColor'); v.layer_name = 'r'; g.links.new(v.outputs['Color'], b.inputs['Roughness'])
        if q.get('uv') is not None:
            l = m.uv_layers.new(name='uv'); u = q['uv'][t.ravel()].astype(np.float32).copy(); u[:, 1] = 1 - u[:, 1]; l.data.foreach_set('uv', u.ravel())
            def tex(path, data): x = g.nodes.new('ShaderNodeTexImage'); x.image = bpy.data.images.load(path, check_existing=True); x.image.colorspace_settings.name = 'Non-Color' if data else 'sRGB'; return x
            if q.get('color'):
                x = tex(q['color'], False)
                if tint is not None: y = g.nodes.new('ShaderNodeMixRGB'); y.blend_type = 'MULTIPLY'; y.inputs[0].default_value = 1; g.links.new(x.outputs['Color'], y.inputs[1]); g.links.new(tint, y.inputs[2]); g.links.new(y.outputs[0], b.inputs['Base Color'])
                else: g.links.new(x.outputs['Color'], b.inputs['Base Color'])
            if q.get('surface'): x = tex(q['surface'], True); y = g.nodes.new('ShaderNodeSeparateColor'); g.links.new(x.outputs['Color'], y.inputs[0]); g.links.new(y.outputs[1], b.inputs['Roughness']); g.links.new(y.outputs[2], b.inputs['Metallic'])
            if q.get('normal'): x = tex(q['normal'], True); y = g.nodes.new('ShaderNodeNormalMap'); y.uv_map = 'uv'; g.links.new(x.outputs['Color'], y.inputs['Color']); g.links.new(y.outputs[0], b.inputs['Normal'])
        if q.get('glass'): b.inputs['Alpha'].default_value = q['glass']
        m.materials.append(a)
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; g = w.node_tree; g.nodes['Background'].inputs[0].default_value = (*sky, 1); g.nodes['Background'].inputs[1].default_value = 0.9; l = bpy.data.lights.new('l', 'SUN'); l.energy = sun; l.angle = 0.05; l.color = (1, 0.95, 0.86); o = bpy.data.objects.new('l', l); s.collection.objects.link(o); o.rotation_euler = mathutils.Vector(Z((-0.55, 0.75, 0.75))).to_track_quat('Z', 'Y').to_euler()
    s.render.film_transparent = False; cam = bpy.data.cameras.new('c'); cam.clip_start = 0.01; co = bpy.data.objects.new('c', cam); s.collection.objects.link(co); s.camera = co; s.render.resolution_x, s.render.resolution_y = size; s.view_settings.view_transform = 'AgX'; s.view_settings.look = 'AgX - Punchy' if 'AgX - Punchy' in [x.name for x in type(s.view_settings).bl_rna.properties['look'].enum_items] else 'None'; s.render.image_settings.file_format = 'PNG'; out = []
    for k, (a, b, lens) in enumerate(shots): cam.lens = lens; co.location = Z(a); co.rotation_euler = mathutils.Vector(Z(np.subtract(a, b))).to_track_quat('Z', 'Y').to_euler(); s.render.filepath = f'{to}.{k}.png'; bpy.ops.render.render(write_still=True); out.append(s.render.filepath)
    pics = [load(f)[..., :3] for f in out]; picture(to, np.concatenate(pics, 1)); [os.remove(f) for f in out]; print('  ', to, flush=True)


def painted(q):
    """A piece with its paint on the corners of its own mesh: enough for a look at the clay."""
    g = q.n
    if q.bump is not None: k = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1]], F); e = F(q.h * 0.4); d = sum(k[i][None] * evaluate(q.bump, q.p + k[i] * e)[:, None] for i in range(4)) / (4 * e); g = g - (d - g * np.einsum('ij,ij->i', d, g)[:, None]); g = g / np.maximum(length(g), 1e-9)[:, None]
    fold = np.zeros(len(q.p), F) if q.form is None else np.clip((F(q.fold) - evaluate(q.form, q.p + q.n * F(q.fold))) / F(q.fold), -1, 1); o = shade(q.form, q.p, q.n, 0.05, 4) if q.form is not None else np.ones(len(q.p), F); l = Look(q.p, g, o, fold); q.paint(l); r = dict(p=grown(q.p if q.rest is None else q.rest(q.p.copy()), q.grow), t=q.t, n=g, colour=np.clip(l.c * (1 - np.array([0.45, 0.6, 0.64], F)[None] * ((1 - o) * 0.75)[:, None]), 0, 1), rough=l.rough, w=weights(q, q.p)); out = [r]
    if q.mirror: f = np.array([-1, 1, 1], F); out.append(dict(r, p=r['p'] * f, n=g * f, t=q.t[:, ::-1], w=r['w'][:, TWIN]))
    return out


def posed(things, at, turns):
    """The clay in another position. turns: bone -> degrees about x, y, z. What brings no weights along (w) goes with the head."""
    M = {}
    for b in BONES:
        a, c, d = [math.radians(v) for v in turns.get(b, (0, 0, 0))]; X = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]]); Y = np.array([[math.cos(c), 0, math.sin(c)], [0, 1, 0], [-math.sin(c), 0, math.cos(c)]]); Z = np.array([[math.cos(d), -math.sin(d), 0], [math.sin(d), math.cos(d), 0], [0, 0, 1]]); m = np.eye(4); m[:3, :3] = Z @ Y @ X; u = UP[b]; m[:3, 3] = np.asarray(at[b], float) - (np.asarray(at[u], float) if u else 0); M[b] = m if u is None else M[u] @ m
    S = [M[b] @ np.block([[np.eye(3), -np.asarray(at[b], float)[:, None]], [np.zeros((1, 3)), np.ones((1, 1))]]) for b in BONES]; S = np.array(S).astype(F); out = []
    for q in things:
        w = q.get('w'); k = S[I['head']][None] if w is None else np.einsum('ij,jkl->ikl', w / np.maximum(w.sum(1), 1e-6)[:, None], S); p = np.einsum('ikl,il->ik', np.broadcast_to(k, (len(q['p']), 4, 4)), np.hstack([q['p'], np.ones((len(q['p']), 1), F)]))[:, :3]; n = np.einsum('ikl,il->ik', np.broadcast_to(k[:, :3, :3], (len(q['p']), 3, 3)), q['n']); out.append(dict(q, p=p.astype(F), n=(n / np.maximum(length(n), 1e-9)[:, None]).astype(F)))
    return out
