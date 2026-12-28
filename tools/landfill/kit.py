"""The workbench for everything that stands in the landfill: shapes with soft edges, pictures by page number, shadows in the corners, and the way out to Godot.
Everything is in the game's own space: metres, y up. A Geo is a heap of triangles; each corner has a place, a normal, a place in a picture, a page, a gloss and a tint."""
import json, math, os
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
BUILD = os.path.join(ROOT, '.godot', 'landfill_build')          # raw meshes on their way to tools/landfill/pack.gd; not part of the game
os.makedirs(BUILD, exist_ok=True)


def mat(at=(0, 0, 0), yaw=0.0, pitch=0.0, roll=0.0, k=1.0):
    """A place: first rolled (round z), then pitched (round x), then turned (round y); degrees."""
    cy, sy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); cx, sx = math.cos(math.radians(pitch)), math.sin(math.radians(pitch)); cz, sz = math.cos(math.radians(roll)), math.sin(math.radians(roll))
    R = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    M = np.eye(4); M[:3, :3] = R @ np.diag(np.ones(3) * k if np.isscalar(k) else np.array(k, float)); M[:3, 3] = at; return M


class Geo:
    def __init__(g): g.p = np.zeros((0, 3)); g.n = np.zeros((0, 3)); g.uv = np.zeros((0, 2)); g.page = np.zeros(0); g.gloss = np.zeros(0); g.c = np.zeros((0, 3)); g.ao = np.zeros(0); g.t = np.zeros((0, 3), int)

    def put(g, p, n, uv, t, page=0, tint=(1, 1, 1), gloss=1.0, ao=None):
        """More corners and triangles. Counter-clockwise from outside."""
        p = np.asarray(p, float).reshape(-1, 3); k = len(p); g.t = np.vstack([g.t, np.asarray(t, int).reshape(-1, 3) + len(g.p)]); g.p = np.vstack([g.p, p]); g.n = np.vstack([g.n, np.asarray(n, float).reshape(-1, 3)]); g.uv = np.vstack([g.uv, np.asarray(uv, float).reshape(-1, 2)])
        g.page = np.concatenate([g.page, np.broadcast_to(np.asarray(page, float), k)]); g.gloss = np.concatenate([g.gloss, np.broadcast_to(np.asarray(gloss, float), k)]); g.c = np.vstack([g.c, np.broadcast_to(np.asarray(tint, float), (k, 3))]); g.ao = np.concatenate([g.ao, np.ones(k) if ao is None else ao]); return g

    def add(g, o, M=None, tint=None):
        """Another heap, moved to where it belongs."""
        if M is None: M = np.eye(4)
        A = M[:3, :3]; p = o.p @ A.T + M[:3, 3]; N = np.linalg.inv(A).T; n = o.n @ N.T; n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); t = o.t if np.linalg.det(A) > 0 else o.t[:, ::-1]
        k = len(g.p); g.p = np.vstack([g.p, p]); g.n = np.vstack([g.n, n]); g.uv = np.vstack([g.uv, o.uv]); g.page = np.concatenate([g.page, o.page]); g.gloss = np.concatenate([g.gloss, o.gloss]); g.c = np.vstack([g.c, o.c if tint is None else o.c * np.asarray(tint)]); g.ao = np.concatenate([g.ao, o.ao]); g.t = np.vstack([g.t, t + k]); return g

    def moved(g, M, tint=None): return Geo().add(g, M, tint)
    def copy(g): return Geo().add(g)
    def box(g): return g.p.min(0), g.p.max(0)
    def tris(g): return len(g.t)

    def bake(g, rays=22, reach=1.6, power=1.15, floor=None, against=None, darkest=0.12):
        """How much of the sky each corner sees, looked up by rays."""
        from mathutils.bvhtree import BVHTree
        v = [tuple(x) for x in g.p]; t = [tuple(int(i) for i in x) for x in g.t]
        if against is not None: k = len(v); v += [tuple(x) for x in against.p]; t += [tuple(int(i) + k for i in x) for x in against.t]
        if floor is not None: k = len(v); r = 60.0; v += [(-r, floor, -r), (r, floor, -r), (r, floor, r), (-r, floor, r)]; t += [(k, k + 2, k + 1), (k, k + 3, k + 2)]
        tree = BVHTree.FromPolygons(v, t); r = np.random.default_rng(5); u1 = (np.arange(rays) + 0.5) / rays; a = np.arange(rays) * 2.399963; s = np.sqrt(u1); local = np.stack([s * np.cos(a), s * np.sin(a), np.sqrt(1 - u1)], 1)
        key = np.round(np.hstack([g.p * 200, g.n * 8])).astype(int); _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); out = np.ones(len(first)); cast = tree.ray_cast
        for j, i in enumerate(first):
            n = g.n[i]; o = g.p[i] + n * 0.012; h = np.array([0.0, 1.0, 0.0]) if abs(n[1]) < 0.9 else np.array([1.0, 0.0, 0.0]); x = np.cross(h, n); x /= np.linalg.norm(x); y = np.cross(n, x); d = local @ np.stack([x, y, n]); dark = 0.0; oo = (o[0], o[1], o[2])
            for q in d.tolist():
                e = cast(oo, q, reach)[3]
                if e is not None: dark += 1.0 - e / reach
            out[j] = 1.0 - dark / rays
        g.ao = np.maximum(out[back.ravel()] ** power, darkest) * 1.0; return g


# --- shapes ----------------------------------------------------------------------------------------------------------------------
def _flat(n, p, k):
    """A picture laid on from the side a face looks to, k times to the metre."""
    a = int(np.argmax(np.abs(n))); return {0: np.stack([-np.sign(n[0]) * p[:, 2], -p[:, 1]], 1), 1: np.stack([p[:, 0], np.sign(n[1]) * p[:, 2]], 1), 2: np.stack([np.sign(n[2]) * p[:, 0], -p[:, 1]], 1)}[a] * k


def box(size, soft=0.012, page=0, tint=(1, 1, 1), gloss=1.0, k=1.0, cut=0.0, at=(0, 0, 0), skip=(), turn=False, shift=None):
    """A box about its middle. Its edges are taken off and shaded round. cut: no square larger than this, so that shadows have corners to sit in. skip: sides nobody sees, such as '-y'."""
    g = Geo(); h = np.array(size, float) / 2; s = min(soft, h.min() * 0.7); axes = [(0, 1), (0, -1), (1, 1), (1, -1), (2, 1), (2, -1)]; names = ['+x', '-x', '+y', '-y', '+z', '-z']; where = {}; off = np.array(shift if shift is not None else [0.0, 0.0])
    for (a, sg), nm in zip(axes, names):
        b, c = (a + 1) % 3, (a + 2) % 3; n = np.zeros(3); n[a] = sg; nb = max(int(math.ceil(2 * h[b] / cut)), 1) if cut else 1; nc = max(int(math.ceil(2 * h[c] / cut)), 1) if cut else 1
        u = np.linspace(-(h[b] - s), h[b] - s, nb + 1); v = np.linspace(-(h[c] - s), h[c] - s, nc + 1); U, V = np.meshgrid(u, v, indexing='ij'); p = np.zeros((U.size, 3)); p[:, a] = sg * h[a]; p[:, b] = U.ravel(); p[:, c] = V.ravel(); i = np.arange(nb)[:, None] * (nc + 1) + np.arange(nc)[None, :]; i = i.ravel(); q = np.stack([i, i + nc + 1, i + nc + 2, i, i + nc + 2, i + 1], 1).reshape(-1, 3)
        if sg < 0: q = q[:, ::-1]
        base = len(g.p); uv = _flat(n, p + np.asarray(at), k); uv = uv[:, ::-1] if turn else uv
        if nm not in skip: g.put(p, np.tile(n, (len(p), 1)), uv + off, q, page, tint, gloss)
        else: g.put(p, np.tile(n, (len(p), 1)), uv + off, np.zeros((0, 3), int), page, tint, gloss)
        for x, y in ((0, 0), (0, nc), (nb, 0), (nb, nc)): where[(a, sg, b, 1 if x else -1, c, 1 if y else -1)] = base + x * (nc + 1) + y
    def corner(a, signs):
        b, c = (a + 1) % 3, (a + 2) % 3; return where[(a, signs[a], b, signs[b], c, signs[c])]
    if s > 0:
        t = []
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            for sb in (1, -1):
                for sc in (1, -1):
                    if names[b * 2 + (sb < 0)] in skip or names[c * 2 + (sc < 0)] in skip: continue
                    lo = {a: -1, b: sb, c: sc}; hi = {a: 1, b: sb, c: sc}; q = [corner(b, lo), corner(b, hi), corner(c, hi), corner(c, lo)]; q = q if sb * sc < 0 else q[::-1]; t += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
        for sx in (1, -1):
            for sy in (1, -1):
                for sz in (1, -1):
                    if names[sx < 0] in skip or names[2 + (sy < 0)] in skip or names[4 + (sz < 0)] in skip: continue
                    e = {0: sx, 1: sy, 2: sz}; q = [corner(0, e), corner(1, e), corner(2, e)]; t.append(q if sx * sy * sz > 0 else q[::-1])
        g.t = np.vstack([g.t, np.array(t, int).reshape(-1, 3)])
    g.p += np.asarray(at, float); return g


def lathe(profile, sides=24, page=0, tint=(1, 1, 1), gloss=1.0, k=1.0, sharp=35.0, at=(0, 0, 0), arc=360.0, around=None, start=0.0):
    """Turned on the wheel: (radius, height) from the bottom up on the outside. Corners sharper than `sharp` stay corners."""
    q = np.array(profile, float); g = Geo(); d = np.diff(q, axis=0); L = np.maximum(np.linalg.norm(d, axis=1), 1e-9); nn = np.stack([d[:, 1] / L, -d[:, 0] / L], 1); m = len(q); rows = []; s = np.concatenate([[0], np.cumsum(L)])
    for i in range(m - 1):
        a = nn[i]; b = nn[i]
        if i > 0 and nn[i] @ nn[i - 1] > math.cos(math.radians(sharp)): a = nn[i] + nn[i - 1]
        if i < m - 2 and nn[i] @ nn[i + 1] > math.cos(math.radians(sharp)): b = nn[i] + nn[i + 1]
        rows.append((q[i], a / np.linalg.norm(a), s[i], q[i + 1], b / np.linalg.norm(b), s[i + 1]))
    th = np.radians(start + np.linspace(0, arc, sides + 1)); ct, st = np.cos(th), np.sin(th); rmax = q[:, 0].max(); turns = around if around is not None else max(round(2 * math.pi * rmax * k * arc / 360), 1); u = np.linspace(0, turns, sides + 1)
    for p0, n0, s0, p1, n1, s1 in rows:
        P = np.vstack([np.stack([p0[0] * ct, np.full_like(ct, p0[1]), p0[0] * st], 1), np.stack([p1[0] * ct, np.full_like(ct, p1[1]), p1[0] * st], 1)]); N = np.vstack([np.stack([n0[0] * ct, np.full_like(ct, n0[1]), n0[0] * st], 1), np.stack([n1[0] * ct, np.full_like(ct, n1[1]), n1[0] * st], 1)])
        level = abs(nn[[r[2] for r in rows].index(s0)][1]) > 0.8; uv = P[:, [0, 2]] * k if level else np.vstack([np.stack([u, np.full_like(u, -s0 * k)], 1), np.stack([u, np.full_like(u, -s1 * k)], 1)]); i = np.arange(sides); w = sides + 1; t = []
        if p0[0] > 1e-6: t.append(np.stack([i, i + w + 1, i + 1], 1))
        if p1[0] > 1e-6: t.append(np.stack([i, i + w, i + w + 1], 1))
        if t: g.put(P, N, uv, np.vstack(t), page, tint, gloss)
    g.p += np.asarray(at, float); return g


def tube(path, r, sides=12, page=0, tint=(1, 1, 1), gloss=1.0, k=1.0, caps=True, around=None, closed=False, flat=False):
    """A pipe along a line. r may be a number or one for each point."""
    p = np.array(path, float); m = len(p); r = np.broadcast_to(np.asarray(r, float), m).copy(); g = Geo(); d = np.gradient(p, axis=0) if m > 2 else np.tile(p[1] - p[0], (m, 1))
    if closed: d = np.roll(p, -1, 0) - np.roll(p, 1, 0); d[0] = d[-1] = p[1] - p[-2]
    d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); x = np.cross([0, 1, 0], d[0]); x = np.array([1.0, 0, 0]) if np.linalg.norm(x) < 0.05 else x / np.linalg.norm(x); X = []
    for i in range(m): x = x - d[i] * (x @ d[i]); x /= max(np.linalg.norm(x), 1e-9); X.append(x)
    X = np.array(X); Y = np.cross(d, X); th = np.linspace(0, 2 * math.pi, sides + 1); c, s = np.cos(th), np.sin(th); N = X[:, None] * c[None, :, None] + Y[:, None] * s[None, :, None]; P = p[:, None] + N * r[:, None, None]; dr = np.gradient(r, np.maximum(np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]), 0)) if m > 1 and np.ptp(r) > 0 else np.zeros(m)
    NN = N - d[:, None] * np.nan_to_num(dr)[:, None, None]; NN /= np.linalg.norm(NN, axis=2, keepdims=True); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]) * k; turns = around if around is not None else max(round(2 * math.pi * r.max() * k), 1); uv = np.stack(np.broadcast_arrays(np.linspace(0, turns, sides + 1)[None, :], L[:, None]), 2)
    i = (np.arange(m - 1)[:, None] * (sides + 1) + np.arange(sides)[None, :]).ravel(); w = sides + 1; t = np.vstack([np.stack([i, i + 1, i + w + 1], 1), np.stack([i, i + w + 1, i + w], 1)]); g.put(P.reshape(-1, 3), NN.reshape(-1, 3), uv.reshape(-1, 2), t, page, tint, gloss)
    if caps and not closed:
        for e, sg in ((0, -1), (m - 1, 1)):
            ring = P[e, :-1]; n = d[e] * sg; q = np.vstack([ring, p[e]]); j = np.arange(sides); tt = np.stack([j, (j + 1) % sides, np.full(sides, sides)], 1); tt = tt if sg > 0 else tt[:, ::-1]; g.put(q, np.tile(n, (len(q), 1)), np.vstack([np.stack([c[:-1], s[:-1]], 1), [[0, 0]]]) * r[e] * k, tt, page, tint, gloss)
    return g


def sheet(P, page=0, tint=(1, 1, 1), gloss=1.0, uv=None, k=1.0, both=False, thick=0.0):
    """A curved surface from a grid of points [rows, columns, 3]; its front is where rows x columns point."""
    P = np.asarray(P, float); a, b = P.shape[:2]; du = np.gradient(P, axis=0); dv = np.gradient(P, axis=1); n = np.cross(du, dv); n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
    if uv is None: uv = np.stack(np.meshgrid(np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[:, b // 2], axis=0), axis=1))]) * k, np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[a // 2], axis=0), axis=1))]) * k, indexing='ij'), 2)
    i = (np.arange(a - 1)[:, None] * b + np.arange(b - 1)[None, :]).ravel(); t = np.vstack([np.stack([i, i + b, i + b + 1], 1), np.stack([i, i + b + 1, i + 1], 1)]); g = Geo(); g.put(P.reshape(-1, 3), n.reshape(-1, 3), np.asarray(uv).reshape(-1, 2), t, page, tint, gloss)
    if both or thick: g.put((P - n * max(thick, 0.002)).reshape(-1, 3), -n.reshape(-1, 3), np.asarray(uv).reshape(-1, 2), t[:, ::-1], page, tint, gloss)
    if thick > 0.01:          # and an edge all round, so that nobody looks in between the two
        Q = P - n * thick
        for A, B, o in ((P[0], Q[0], P[0] - P[1]), (P[-1], Q[-1], P[-1] - P[-2]), (P[:, 0], Q[:, 0], P[:, 0] - P[:, 1]), (P[:, -1], Q[:, -1], P[:, -1] - P[:, -2])):
            m = len(A); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(A, axis=0), axis=1))]); l = np.linalg.norm(o, axis=1, keepdims=True)
            if s[-1] < 1e-4 or l.max() < 1e-6 or np.allclose(P[0], P[-1]) and (A is P[0] or np.shares_memory(A, P[-1]) and len(A) == b): continue
            o = np.where(l > 1e-6, o / np.maximum(l, 1e-9), o[l.argmax()] / l.max()); q = np.vstack([A, B]); j = np.arange(m - 1); e = np.vstack([np.stack([j, j + 1, j + m + 1], 1), np.stack([j, j + m + 1, j + m], 1)]); f = np.cross(q[e[:, 1]] - q[e[:, 0]], q[e[:, 2]] - q[e[:, 0]])
            g.put(q, np.vstack([o, o]), np.vstack([np.stack([s * k, s * 0], 1), np.stack([s * k, s * 0 + thick * k], 1)]), e if (f * o[e[:, 0] % m]).sum() > 0 else e[:, ::-1], page, tint, gloss)
    return g


def ball(r, page=0, tint=(1, 1, 1), gloss=1.0, k=1.0, rings=10, sides=16, at=(0, 0, 0), squash=1.0):
    a = np.linspace(-math.pi / 2, math.pi / 2, rings + 1); return lathe([(max(r * math.cos(x), 0.0), r * squash * math.sin(x)) for x in a], sides, page, tint, gloss, k, sharp=80, at=at)


# --- out to Godot ----------------------------------------------------------------------------------------------------------------
def tangents(g):
    a, b, c = g.t.T; e1 = g.p[b] - g.p[a]; e2 = g.p[c] - g.p[a]; u1 = g.uv[b] - g.uv[a]; u2 = g.uv[c] - g.uv[a]; r = u1[:, 0] * u2[:, 1] - u2[:, 0] * u1[:, 1]; r = np.where(np.abs(r) < 1e-12, 1e-12, r); T = (e1 * u2[:, 1:2] - e2 * u1[:, 1:2]) / r[:, None]; B = (e2 * u1[:, 0:1] - e1 * u2[:, 0:1]) / r[:, None]
    T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); B /= np.maximum(np.linalg.norm(B, axis=1, keepdims=True), 1e-9); s = np.zeros_like(g.p); q = np.zeros_like(g.p)
    for i in (a, b, c): np.add.at(s, i, T); np.add.at(q, i, B)
    s -= g.n * (s * g.n).sum(1, keepdims=True); l = np.linalg.norm(s, axis=1, keepdims=True); alt = np.cross(g.n, [0.0, 0.0, 1.0]); alt = np.where(np.linalg.norm(alt, axis=1, keepdims=True) < 0.1, np.cross(g.n, [1.0, 0, 0]), alt); alt /= np.linalg.norm(alt, axis=1, keepdims=True); s = np.where(l > 1e-6, s / np.maximum(l, 1e-9), alt)
    w = np.where((np.cross(g.n, s) * q).sum(1) < 0, 1.0, -1.0); return np.hstack([s, w[:, None]])          # v runs down the picture, so the sign is the other way about


_index = {}


def write(name, levels, errors=None, dir=None):
    """One mesh with its plainer copies. levels: Geos from fine to plain; errors: metres by which each of them is off (the first is 0)."""
    p = os.path.join(dir or BUILD, name + '.bin'); head = {'name': name, 'levels': []}; body = []; base = 0; n = sum(len(g.p) for g in levels)
    P = np.vstack([g.p for g in levels]); N = np.vstack([g.n for g in levels]); T = np.vstack([tangents(g) for g in levels]); UV = np.vstack([g.uv for g in levels]); U2 = np.vstack([np.stack([g.page, g.gloss], 1) for g in levels]); C = np.vstack([np.hstack([g.c, g.ao[:, None]]) for g in levels])
    for a in (P, N, T, UV, U2, np.clip(C, 0, 1)): body.append(a.astype('<f4').tobytes())
    for i, g in enumerate(levels): t = (g.t[:, ::-1] + base).astype('<i4'); body.append(t.tobytes()); head['levels'].append({'error': float(errors[i]) if errors else 0.0, 'index': int(t.size)}); base += len(g.p)
    head['vertices'] = n; h = json.dumps(head).encode(); open(p, 'wb').write(len(h).to_bytes(4, 'little') + h + b''.join(body)); return n, [len(g.t) for g in levels]


def save(path, g): np.savez_compressed(path, p=g.p.astype(np.float32), n=g.n.astype(np.float32), uv=g.uv.astype(np.float32), page=g.page.astype(np.float32), gloss=g.gloss.astype(np.float32), c=g.c.astype(np.float32), ao=g.ao.astype(np.float32), t=g.t.astype(np.int32))
def load(path):
    z = np.load(path); g = Geo(); g.p = z['p'].astype(float); g.n = z['n'].astype(float); g.uv = z['uv'].astype(float); g.page = z['page'].astype(float); g.gloss = z['gloss'].astype(float); g.c = z['c'].astype(float); g.ao = z['ao'].astype(float); g.t = z['t'].astype(int); return g
