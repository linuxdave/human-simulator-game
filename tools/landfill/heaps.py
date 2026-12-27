"""Heaps of rubbish: the pieces are let fall on a low mound and lie where they come to rest. What nobody can see is taken out again.
Blender -b --factory-startup -P tools/landfill/heaps.py -- name ...      (no names: says which there are)"""
import json, math, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from items import plainer, to_mesh
from pieces import BAGS, pages, piece, size
import bpy
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

K, W_, BL, YE, GR, PI = ((n, BAGS[n]) for n in ('black', 'white', 'blue', 'yellow', 'green', 'pink'))
def bags(k=1.0): return [('bag', int(7 * k), K[1]), ('bag', int(5 * k), W_[1]), ('bag', int(2 * k), BL[1]), ('bag', max(int(1 * k), 1), YE[1]), ('bag', int(2 * k), GR[1]), ('bag', max(int(0.7 * k), 1), PI[1])]
SMALL = [('news_a', 4), ('news_b', 3), ('carrier_a', 3), ('carrier_b', 2), ('carrier_c', 2), ('soda_a', 3), ('soda_b', 3), ('soda_c', 2), ('bottle_a', 2), ('bottle_b', 2), ('wrapper', 4), ('flyer', 3), ('banana', 2), ('can', 2), ('tin_c', 1)]
# name: (radius, height of the mound, what falls first, what falls on top)
HEAPS = {
    'bags_a': (2.3, 0.55, [('carton', 4), ('crate', 1), *bags(2.6)], [*SMALL, ('pizza', 2), ('fishbone', 1), ('swirl', 1)]),
    'bags_b': (2.0, 0.45, [('chair_c', 1), ('basket_b', 2), ('flat_a', 3), *bags(2.0)], [*SMALL, ('jug', 2), ('pizza_shut', 2), ('duck', 1)]),
    'mixed_a': (2.5, 0.80, [('mattress', 1), ('sofa_a', 1), ('tv_a', 1), ('carton', 6), ('drum_a', 1), ('chair_b', 1), ('wheelie_green', 1), *bags(1.5)], [*SMALL, ('flat_a', 2), ('flat_b', 2), ('teddy', 1), ('roll', 2), ('bleach', 2)]),
    'mixed_b': (2.5, 0.75, [('fridge', 1), ('armchair', 1), ('tyre', 2), ('nightstand', 1), ('tray', 2), ('crate', 2), ('pallet', 1), ('suitcase', 1), *bags(1.4)], [*SMALL, ('plank_a', 3), ('plank_b', 3), ('pizza', 1), ('football', 1), ('cone', 1), ('log', 2)]),
    'mixed_c': (2.45, 0.70, [('bathtub', 1), ('washer', 1), ('bike', 1), ('drum_b', 1), ('tub', 1), ('chair_a', 1), ('carton', 4), *bags(1.4)], [*SMALL, ('corrugated', 1), ('plunger', 1), ('jug', 2), ('cleaner', 2), ('cushion', 2), ('swirl', 1)]),
    'furniture': (2.5, 0.55, [('sofa_b', 1), ('sofa_a', 1), ('mattress', 2), ('drawers', 1), ('chair_a', 2), ('chair_d', 2), ('armchair', 1), ('lounge', 1), ('nightstand', 2), ('cabinet', 1), ('daybed', 1), ('shelf', 1)], [('cushion', 5), ('plank_a', 2), ('plank_b', 4), ('chair_b', 1), ('carrier_a', 2), ('news_a', 3), ('teddy', 1)]),
    'appliances': (2.2, 0.45, [('fridge', 2), ('fridge_mint', 1), ('fridge_open', 1), ('washer', 3), ('stove', 2), ('aircon', 2), ('cupboard', 1), ('microwave', 2), ('tv_a', 2), ('tv_b', 3), ('generator', 1)], [('pipe', 2), ('can_water', 1), ('tin_c', 3), ('cone', 1), ('carton', 1), ('carrier_a', 2), ('rim', 2)]),
    'scrap': (2.4, 0.70, [('drum_a', 2), ('drum_b', 2), ('drum_c', 2), ('washer', 1), ('trolley', 1), ('rack', 1), ('bike', 1), ('bike_blue', 1), ('cart', 2), ('aircon', 1), ('stove', 1), ('desk', 1), ('corrugated', 4)], [('rim', 7), ('pipe', 6), ('can_bin', 2), ('oil', 4), ('canister_b', 3), ('can', 7), ('tin_c', 6), ('spade', 2), ('tyre', 1)]),
    'tyres': (1.8, 0.55, [('tyre', 38)], [('tyre', 18), ('rim', 4), ('soda_a', 2), ('carrier_a', 1)]),
    'cartons': (1.9, 0.50, [('carton', 22), ('flat_a', 6), ('flat_b', 6), ('crate', 1)], [('news_a', 12), ('news_b', 12), ('pizza', 4), ('pizza_shut', 5), ('flat_a', 3), ('flyer', 8), ('roll', 3)]),
    'plastics': (1.9, 0.45, [('tub', 3), ('tray', 3), ('basket_b', 5), ('wheelie_blue', 1), ('chair_c', 2), ('canister', 4), ('drum_b', 1), ('bag', 3, W_[1]), ('bag', 2, BL[1])], [('jug', 12), ('bleach', 9), ('cleaner', 7), ('spray', 7), ('bottle_a', 8), ('carrier_a', 4), ('carrier_b', 4), ('carrier_c', 3), ('duck', 2), ('soda_b', 4)]),
    'loos': (1.8, 0.40, [('toilet', 5), ('toilet_pink', 3), ('bathtub', 2)], [('plunger', 5), ('roll', 9), ('swirl', 7), ('log', 5), ('duck', 1), ('pipe', 1), ('news_a', 2)]),
    'wood': (2.0, 0.45, [('pallet', 6), ('crate', 5), ('shelf', 1), ('drawers', 1)], [('plank_a', 14), ('plank_b', 14), ('bucket', 2), ('chair_d', 1), ('carrier_a', 1), ('soda_c', 2)]),
    'spill_a': (2.4, 0.04, [('bag', 2, K[1]), ('carton', 1), ('flat_a', 1)], [('news_a', 5), ('news_b', 4), ('soda_a', 5), ('soda_b', 4), ('wrapper', 7), ('flyer', 5), ('carrier_a', 3), ('bottle_a', 3), ('banana', 2), ('pizza', 1)]),
    'spill_b': (2.4, 0.04, [('tyre', 1), ('jug', 2), ('plank_b', 2)], [('can', 5), ('tin_c', 3), ('bottle_b', 4), ('soda_c', 4), ('wrapper', 7), ('news_a', 4), ('carrier_b', 2), ('carrier_c', 2), ('fishbone', 1), ('bleach', 2), ('roll', 1)]),
    'spill_c': (2.2, 0.04, [('bag', 2, W_[1]), ('bag', 1, BL[1]), ('flat_b', 2), ('crate', 1)], [('news_b', 6), ('flyer', 7), ('wrapper', 5), ('soda_a', 4), ('carrier_a', 3), ('pizza_shut', 2), ('teddy', 1), ('bottle_a', 2)]),
    'spill_d': (1.7, 0.02, [], [('swirl', 3), ('log', 3), ('roll', 2), ('wrapper', 3), ('soda_b', 2), ('news_a', 2), ('banana', 1)]),
}


def dome(R, h, n=22, seed=0):
    """The mound a heap lies on: flat outside, so that the ground takes over there."""
    r = np.random.default_rng(seed); f = r.random(4) * 6.28; u = np.linspace(-1, 1, n + 1) * R * 1.12; X, Z = np.meshgrid(u, u, indexing='ij'); d = np.hypot(X, Z) / R; a = np.arctan2(Z, X); d = d * (1 + 0.10 * np.sin(2 * a + f[0]) + 0.07 * np.sin(3 * a + f[1])); H = h * np.clip(1.06 - d ** 2, 0, 1) ** 0.8 * (1 + 0.18 * np.sin(X * 2.3 + f[2]) * np.cos(Z * 2.1 + f[3])) - 0.30 * np.clip(d - 0.95, 0, 1) - 0.03; return X, H, Z


def mound(name, n=22): R, h, _, _ = HEAPS[name]; X, H, Z = dome(R, h, n, sum(map(ord, name))); return sheet(np.stack([X, H, Z], 2)[::-1], pages()['litter'], (0.9, 0.88, 0.84), uv=(np.stack([X, Z], 2) / 4.0)[::-1])


def fall(name, seconds=2.6):
    R, h, first, top = HEAPS[name]; seed = sum(map(ord, name)); r = np.random.default_rng(seed); bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; base = mound(name)
    floor = np.stack(np.meshgrid(np.linspace(-9, 9, 3), [0.0], np.linspace(-9, 9, 3), indexing='ij'), -1).reshape(3, 3, 3); g = base.copy().add(sheet(floor[::-1] + [0, -0.02, 0])); me = to_mesh(g); o = bpy.data.objects.new('floor', me); s.collection.objects.link(o); Y = lambda v: (v[0], -v[2], v[1])          # to Blender's upright z
    for v in me.vertices: v.co = Y(v.co)
    bpy.ops.rigidbody.world_add(); w = s.rigidbody_world; w.collection = bpy.data.collections.new('rb'); s.collection.children.link(w.collection); w.substeps_per_frame = 8; w.solver_iterations = 12; s.gravity = (0, 0, -9.8); s.render.fps = 30; s.frame_start = 1; s.frame_end = int(seconds * 30) + 75; w.point_cache.frame_end = s.frame_end
    w.collection.objects.link(o); o.rigid_body.type = 'PASSIVE'; o.rigid_body.collision_shape = 'MESH'; o.rigid_body.friction = 0.9; o.rigid_body.collision_margin = 0.0; list_ = []; y = h + 0.5
    for part, share in ((first, 0.62), (top, 0.95)):
        todo = [(q[0], q[2] if len(q) > 2 else (None, False)) for q in part for _ in range(q[1])]; r.shuffle(todo) if part is not first else todo.sort(key=lambda q: -max(size(q[0])) + r.random() * 0.8)
        for i, (n, (tint, pale)) in enumerate(todo):
            sz = np.array(size(n)); big = sz.max(); a = r.random() * 6.283; q = R * share * math.sqrt(r.random()) * max(1 - big * 0.12, 0.6); T = mat((math.cos(a) * q, y, math.sin(a) * q), r.random() * 360, r.normal(0, 28) if big > 0.5 else r.random() * 360, r.normal(0, 28) if big > 0.5 else r.random() * 360); y += max(0.10 + big * 0.42, 0.06) * (0.62 if part is first else 0.20); list_.append((n, tint, pale, T, np.ones(3) * r.uniform(0.80, 1.04)))
    flip = np.array([[1, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1.0]]); obs = []; shapes = {}
    for n, tint, pale, T, shade in list_:
        if n not in shapes:
            p = piece(n, 1 if size(n)[1] > 0.02 else 0).p; m = bpy.data.meshes.new(n); m.from_pydata([Y(v) for v in p], [], piece(n, 1).t.tolist() if len(piece(n, 1).p) == len(p) else [[0, 1, 2]]); shapes[n] = m
        o = bpy.data.objects.new(n, shapes[n]); s.collection.objects.link(o); from mathutils import Matrix
        o.matrix_world = Matrix((flip @ T @ flip.T).tolist()); w.collection.objects.link(o); b = o.rigid_body; b.type = 'ACTIVE'; b.collision_shape = 'BOX' if min(size(n)) < 0.05 else 'CONVEX_HULL'; b.mass = max(float(np.prod(size(n))) * 60, 0.4); b.friction = 0.85; b.restitution = 0.0; b.linear_damping = 0.12; b.angular_damping = 0.35; b.use_margin = True; b.collision_margin = 0.004; b.use_deactivation = False; obs.append(o)
    a = np.linspace(0, 2 * math.pi, 33); q = R * 0.90; ring = np.stack([np.stack([np.cos(a) * q, np.full(33, -1.0), np.sin(a) * q], 1), np.stack([np.cos(a) * q * 1.1, np.full(33, 40.0), np.sin(a) * q * 1.1], 1)]); fm = to_mesh(sheet(ring, both=True, thick=0.15)); fence = bpy.data.objects.new('fence', fm)
    for v in fm.vertices: v.co = Y(v.co)
    s.collection.objects.link(fence); w.collection.objects.link(fence); fence.rigid_body.type = 'PASSIVE'; fence.rigid_body.collision_shape = 'MESH'; fence.rigid_body.friction = 0.1; fence.rigid_body.collision_margin = 0.01
    for f in range(1, s.frame_end + 1): s.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); now = [np.array(o.evaluated_get(dg).matrix_world) for o in obs]; s.frame_set(1); bpy.data.objects.remove(fence)
    for o, M in zip(obs, now): o.matrix_world = Matrix(M.tolist())
    w.point_cache.frame_end = 45; s.frame_end = 45; w.time_scale = 1.0
    for f in range(1, 46): s.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); out = []
    for o, (n, tint, pale, T, shade) in zip(obs, list_):
        M = flip.T @ np.array(o.evaluated_get(dg).matrix_world) @ flip; d = math.hypot(M[0, 3], M[2, 3])
        if M[1, 3] < -0.5 or d > R * 1.45: continue          # what rolled away
        out.append((n, tint, pale, M, shade))
    return base, out, R


def seen(g, floor=-0.05, rays=26):
    """Which triangles anybody could ever see from above or from the side."""
    tree = BVHTree.FromPolygons(g.p.tolist(), g.t.tolist()); A, B, C = (g.p[g.t[:, k]] for k in range(3)); n = np.cross(B - A, C - A); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12); r = np.random.default_rng(3); d = r.normal(size=(rays, 3)); d[:, 1] = np.abs(d[:, 1]) + 0.05; d /= np.linalg.norm(d, axis=1, keepdims=True); ok = np.zeros(len(g.t), bool); spots = [(A + B + C) / 3, A * 0.8 + (B + C) * 0.1, B * 0.8 + (A + C) * 0.1, C * 0.8 + (A + B) * 0.1]; cast = tree.ray_cast
    for i in range(len(g.t)):
        for k in range(rays):
            q = d[k]
            if q @ n[i] < 0.02: continue
            o = spots[k & 3][i] + n[i] * 0.003
            if o[1] > floor and cast(o.tolist(), q.tolist(), 12.0)[2] is None: ok[i] = True; break
    return ok


def only(g, ok):
    t = g.t[ok]; u, b = np.unique(t, return_inverse=True); o = Geo(); o.p, o.n, o.uv, o.page, o.gloss, o.c, o.ao = g.p[u], g.n[u], g.uv[u], g.page[u], g.gloss[u], g.c[u], g.ao[u]; o.t = b.reshape(-1, 3); return o


def tones(g, spots):
    """What colour the topmost piece has at each spot: from far away that is all one sees of it."""
    global _mean
    if _mean is None:
        from litter import book_pages
        a = book_pages()[0][:, ::4, ::4].reshape(99, -1, 3) / 255.0; _mean = np.where(a > 0.04045, ((a + 0.055) / 1.055) ** 2.4, a / 12.92).mean(1)
    tree = BVHTree.FromPolygons(g.p.tolist(), g.t.tolist()); out = np.zeros((len(spots), 3)); white = _mean[pages()['general']['cloth']]
    for i, p in enumerate(spots):
        q = tree.ray_cast((p[0], 6.0, p[2]), (0, -1, 0))[2]; t = g.t[q][0] if q is not None else 0; k = int(round(g.page[t])); out[i] = (_mean[k] if q is not None else _mean[pages()['litter']]) * (g.c[t] if q is not None else 1.0) / white
    return np.clip(out, 0.03, 1.0)
_mean = None


def skin(g, R, step=0.42):
    """The top of a heap as a field of heights one can walk on: gaps closed, spikes taken off."""
    n = int(math.ceil(R * 1.25 / step)) * 2 + 1; u = (np.arange(n) - (n - 1) / 2) * step; tree = BVHTree.FromPolygons(g.p.tolist(), g.t.tolist()); f = 3; H = np.full((n * f, n * f), -0.25)
    for i in range(n * f):
        for j in range(n * f):
            q = tree.ray_cast((u[0] + (i - 1) * step / f, 6.0, u[0] + (j - 1) * step / f), (0, -1, 0))
            if q[2] is not None: H[i, j] = max(q[0][1], -0.25)
    B = H.reshape(n, f, n, f).transpose(0, 2, 1, 3).reshape(n, n, f * f); B = np.quantile(B, 0.62, axis=2); P = np.pad(B, 1, mode='edge'); S = np.zeros_like(B)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1): S += P[1 + a:n + 1 + a, 1 + b:n + 1 + b] * (0.28 if a == b == 0 else 0.12 if a == 0 or b == 0 else 0.06)
    S = S * 0.96 - 0.05
    for _ in range(60):          # nowhere steeper than one can climb
        Q = np.pad(S, 1, mode='edge'); lo = np.minimum.reduce([Q[2:, 1:-1], Q[:-2, 1:-1], Q[1:-1, 2:], Q[1:-1, :-2]]); S = np.minimum(S, lo + step * 0.85)
    return u, S


if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    if not a: print('HEAPS ' + ' '.join(HEAPS))
    for name in a:
        t0 = time.time(); base, lot, R = fall(name); t1 = time.time(); levels = []
        for l in range(3):
            g = base.copy() if l == 0 else mound(name, (14, 8)[l - 1])
            for n, tint, pale, M, shade in lot: q = piece(n, l, tint, pale); q.c = q.c * shade; g.add(q, M)
            levels.append(g)
        full = levels[0].tris(); fine = only(levels[0], seen(levels[0])); fine.bake(24, 0.9, floor=-0.02); tree = KDTree(len(fine.p)); [tree.insert(tuple(p), i) for i, p in enumerate(fine.p)]; tree.balance(); L = [fine]
        for g in levels[1:]: g = only(g, seen(g, rays=14)); g.ao = np.array([min(x[1] for x in [(0, fine.ao[tree.find(tuple(p))[1]])]) for p in g.p]); L.append(g)
        u, S = skin(fine, R); X, Z = np.meshgrid(u, u, indexing='ij'); far = sheet(np.stack([X, S + 0.10, Z], 2)[::-1], pages()['spots'], uv=(np.stack([X + sum(map(ord, name)) % 7 * 0.6, Z], 2) / 3.4)[::-1]); far.c = tones(fine, far.p); far.c = np.clip(far.c * _mean[pages()['general']['cloth']].mean() / _mean[pages()['spots']].mean() * 0.95, 0.03, 1.0); near = [tree.find(tuple(p + np.array([0, 0.3, 0])))[1] for p in far.p]; far.ao = np.clip(fine.ao[near] * 1.05, 0.3, 1); keep_ = (S[::-1].ravel()[far.t] > -0.16).any(1); far = only(far, keep_); L.append(far)
        write('heap_' + name, L, [0, 0.016, 0.060, 0.17]); json.dump({'n': len(u), 'step': float(u[1] - u[0]), 'h': [round(float(v), 3) for v in S.ravel()], 'r': R}, open(os.path.join(BUILD, 'skin_%s.json' % name), 'w')); print('HEAP %-11s %3d pieces, %6d triangles, seen %6d, then %s; top %.2f; fell %.1f s, all %.1f s' % (name, len(lot), full, fine.tris(), [g.tris() for g in L[1:]], fine.p[:, 1].max(), t1 - t0, time.time() - t0), flush=True)
