"""Billy's Turtle and OTTO-BOT, from the bench to the game, with the tools of kit.py: cast, reduced, unwrapped, painted point by point, hung on the bones, and with a face that moves.
   blend -P tools/friends/odd_make.py -- turtle ottobot [--size 2048]"""
import json, os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit, forms
WIDE = 0.235                      # how much of the world the picture of an eye shows, in metres: the iris is then as large in it as FriendFace expects


def near(pieces, extra=()):
    """The form of everything together, asked only where it could matter: for the soft shadows in the corners."""
    L = [(q.form, np.asarray(q.box[0], F), np.asarray(q.box[1], F)) for q in list(pieces) + list(extra) if q.form is not None]
    def world(p):
        d = np.full(len(p), 0.2, F)
        for f, lo, hi in L:
            i = np.flatnonzero(((p > lo - F(0.07)) & (p < hi + F(0.07))).all(1))
            if len(i): d[i] = np.minimum(d[i], f(p[i]))
        return d
    return world


def neighbours(t):
    """For each triangle the ones behind its three edges (-1: nobody)."""
    e = np.sort(np.stack([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]], 1).reshape(-1, 2), 1); k = e[:, 0].astype(np.int64) * (int(t.max()) + 1) + e[:, 1]; o = np.argsort(k, kind='stable'); r = np.full(len(k), -1, np.int64); a = np.flatnonzero(k[o][1:] == k[o][:-1]); r[o[a]] = o[a + 1] // 3; r[o[a + 1]] = o[a] // 3; return r.reshape(-1, 3)
def islands(nb, label):
    """Which patch each triangle belongs to: everything that hangs together and has the same label."""
    top = np.arange(len(nb)); ok = (nb >= 0) & (label[nb] == label[:, None])
    while True:
        new = top.copy()
        for i in range(3): j = ok[:, i]; new[j] = np.minimum(new[j], top[nb[j, i]])
        new = new[new]
        for i in range(3): j = ok[:, i]; np.minimum.at(new, nb[j, i], new[j])
        if (new == top).all(): return np.unique(top, return_inverse=True)[1]
        top = new
WAYS = np.array([v / np.linalg.norm(v) for v in ([1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1])], float)
def patches(p, t, soft=0.34, least=24, cuts=None):
    """Cuts a skin into few large patches that lie nearly flat, with smooth borders: each triangle looks to one of six sides, and rather to the one its neighbours look to."""
    n = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]).astype(float); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]; nb = neighbours(t); own = n @ WAYS.T; label = own.argmax(1)
    for _ in range(14):
        s = own.copy()
        for i in range(3): j = np.flatnonzero(nb[:, i] >= 0); s[j, label[nb[j, i]]] += soft
        s[own < 0.12] -= 5; label = s.argmax(1)
    for _ in range(4):			# what is too small to be worth a cut goes to whoever is next to it
        q = islands(nb, label); c = np.bincount(q); small = c[q] < least
        if not small.any(): break
        votes = np.zeros((len(c), 6))
        for i in range(3): j = np.flatnonzero((nb[:, i] >= 0) & small); k = j[q[nb[j, i]] != q[j]]; np.add.at(votes, (q[k], label[nb[k, i]]), 1)
        best = votes.argmax(1); ok = small & (votes[q].sum(1) > 0); label = np.where(ok, best[q], label)
    own = islands(nb, np.zeros(len(t), int)); many = own.max() + 1; w = np.linalg.norm(np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), axis=1); mean = np.stack([np.bincount(own, n[:, i] * w, many) for i in range(3)], 1) / np.maximum(np.bincount(own, w, many), 1e-12)[:, None]; open_ = np.bincount(own, (nb < 0).any(1), many) > 0; whole = open_ & (np.linalg.norm(mean, axis=1) > 0.42); label = np.where(whole[own], 0, label)			# the head of a screw is one patch
    if cuts is not None: label = label + 6 * np.asarray(cuts(p[t].mean(1).astype(F)), int)			# and what has too many holes in it is cut where the maker says
    return islands(nb, label), nb


def unwrap2(pieces, size, gap=5):
    """Lays the skins flat on one sheet: patches as above, unrolled by Blender, each as large as it is in the world, and packed."""
    import bpy
    out = []; k = 0; Pl, Tl, Ql, Wl = [], [], [], []; many = 0
    for i, q in enumerate(pieces): a, nb = patches(q.p, q.t, cuts=getattr(q, 'cuts', None)); Pl.append(q.p); Tl.append(q.t + k); Ql.append(a + many); Wl.append(np.full(len(q.t), i)); k += len(q.p); many += int(a.max()) + 1
    P, T, Q, W = np.vstack(Pl), np.vstack(Tl), np.concatenate(Ql), np.concatenate(Wl); o = to_blender(P, T); m = o.data; nb = neighbours(T); e = np.empty(len(m.edges) * 2, np.int32); m.edges.foreach_get('vertices', e); e = np.sort(e.reshape(-1, 2), 1).astype(np.int64); key = e[:, 0] * len(P) + e[:, 1]; order = np.argsort(key); f = np.sort(np.stack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]], 1).reshape(-1, 2), 1); cutme = ((nb < 0) | (Q[nb] != Q[:, None])).ravel(); fk = (f[:, 0] * len(P) + f[:, 1])[cutme]; seam = np.zeros(len(e), bool); seam[order[np.searchsorted(key[order], fk)]] = True; m.edges.foreach_set('use_seam', seam)
    m.uv_layers.new(name='uv'); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.unwrap(method='ANGLE_BASED', margin=0.0, correct_aspect=False); bpy.ops.object.mode_set(mode='OBJECT'); uv = np.empty(T.size * 2, np.float32); m.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 3, 2).astype(float)
    a, b = P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]; n = np.cross(a, b).astype(float); size_ = np.linalg.norm(n, axis=1) / 2; a, b = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]; laid = (a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]) / 2; k = np.bincount(Q, np.abs(laid), many) / np.maximum(np.bincount(Q, size_, many), 1e-12); bad = np.abs(laid) < 0.02 * k[Q] * size_; lost = np.bincount(Q, bad * size_, many) / np.maximum(np.bincount(Q, size_, many), 1e-12) > 0.03; lost |= k < 1e-9
    if lost.any():			# where Blender finds no way to unroll a patch, it is photographed from its own side
        way = np.stack([np.bincount(Q, n[:, i], many) for i in range(3)], 1); way /= np.maximum(np.linalg.norm(way, axis=1), 1e-12)[:, None]; u = np.cross(way, np.where(np.abs(way[:, 1:2]) < 0.8, [[0.0, 1.0, 0.0]], [[1.0, 0.0, 0.0]])); u /= np.maximum(np.linalg.norm(u, axis=1), 1e-12)[:, None]; v = np.cross(way, u); on = lost[Q]; q = P[T[on]].astype(float); uv[on] = np.stack([np.einsum('ijk,ik->ij', q, u[Q[on]]), np.einsum('ijk,ik->ij', q, v[Q[on]])], 2); print(f'  {int(lost.sum())} patches photographed instead of unrolled', flush=True)
    a, b = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]; flat = np.abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]) / 2; real = np.linalg.norm(np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), axis=1) / 2; dense = np.array([q.dense for q in pieces]); s = np.sqrt(np.bincount(Q, real, many) / np.maximum(np.bincount(Q, flat, many), 1e-12)); lo = np.full((many, 2), 1e9); np.minimum.at(lo, Q, uv.min(1)); uv = (uv - lo[Q][:, None]) * s[Q][:, None, None] * dense[W][:, None, None]
    uv *= 0.6 / max(math.sqrt(real.sum()), 1e-6); m.uv_layers[0].data.foreach_set('uv', uv.astype(np.float32).ravel()); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=gap / size, shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT'); uv = np.empty(T.size * 2, np.float32); m.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 3, 2).copy(); uv[..., 1] = 1 - uv[..., 1]; bpy.data.objects.remove(o); bpy.data.meshes.remove(m)
    a = uv[:, 1] - uv[:, 0]; b = uv[:, 2] - uv[:, 0]; print(f'  unwrapped {len(T)} triangles in {many} patches, {np.abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]).sum() / 2 * 100:.0f} % of the sheet', flush=True); return [uv[W == i] for i in range(len(pieces))]


def meet(form, p, m, out=0.006, deep=0.009):
    """Where one meets the form when one comes from outside, along m, towards a place p that is only nearly on it."""
    far = np.abs(form(p)) > 0.00012; q = p.copy()
    if not far.any(): return q
    a, w = p[far], m[far]; t = np.full(len(a), out, F); hit = np.zeros(len(a), bool)
    for _ in range(14): d = form(a + w * t[:, None]); hit |= np.abs(d) < 0.00015; t = np.where(hit, t, t - np.clip(d * 0.85, -0.001, 0.004))
    good = np.abs(form(a + w * t[:, None])) < 0.0006; good &= t > -deep; q[far] = np.where(good[:, None], a + w * t[:, None], a); return q


def hidden(parts, tag, margin=0.0012, never=()):
    """For each part a function that is below nothing where the part is buried in another one that moves with it: nobody will ever see that. parts: pieces; tag(q): what moves together."""
    for q in parts:
        if q.form is None or q.name in never: continue
        lo, hi = np.asarray(q.box[0], F), np.asarray(q.box[1], F); near_ = [o for o in parts if o is not q and o.form is not None and o.name not in never and tag(o) == tag(q) and (np.asarray(o.box[0]) < hi).all() and (np.asarray(o.box[1]) > lo).all()]
        if near_: q.keep = lambda p, near_=near_: np.min(np.stack([o.form(p) for o in near_]), 0) + F(margin)


def bake2(sheet, pieces, size, world, reach=0.055, warm=(0.55, 0.40, 0.36), much=0.8, coats=1):
    """Like kit.bake, but each point looks for itself how open to the sky it is, and lamps give light of their own (a fourth picture). A paint may answer with several coats side by side: then the colour comes as a list. -> colour, surface, bumps, glow or None"""
    t0 = time.time(); uvs = unwrap2(pieces, size); n2 = size * size; S, N, E = (np.zeros((n2, 3), F) for _ in range(3)); C = np.zeros((n2, 3 * coats), F); have = np.zeros(n2, bool); K4 = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1]], F); lit = False
    for q, uv in zip(pieces, uvs):
        q.src, q.T, q.uv, q.tan = frames(q.p, q.t, q.n, uv); at, tri, bc = raster(q.uv, q.T, size); k = q.T[tri]; s = q.src[k]
        P = np.einsum('ij,ijk->ik', bc, q.p[s]).astype(F); M = np.einsum('ij,ijk->ik', bc, q.n[s]).astype(F); A = np.einsum('ij,ijk->ik', bc, q.tan[k][..., :3]).astype(F); B = np.cross(M, A) * q.tan[k][:, 0, 3][:, None]
        def job(r, q=q, P=P, M=M, A=A, B=B):
            p, m2 = P[r[0]:r[1]], M[r[0]:r[1]]; m = m2 / np.maximum(length(m2), 1e-9)[:, None]; g = m
            if q.form is not None:
                p = meet(q.form, p, m); e = F(min(q.h * 0.3, 0.0008)); v = [q.form(p + K4[i] * e) for i in range(4)]; g = sum(K4[i][None] * v[i][:, None] for i in range(4)) / F(4 * e); l = np.maximum(length(g), 1e-6); g = g / l[:, None]; ok = np.einsum('ij,ij->i', g, m) > 0.02; g = np.where(ok[:, None], g, m)
            if q.bump is not None: e = F(q.eps); d = sum(K4[i][None] * q.bump(p + K4[i] * e)[:, None] for i in range(4)) / (4 * e); g = g - (d - g * np.einsum('ij,ij->i', d, g)[:, None]); g = g / np.maximum(length(g), 1e-9)[:, None]
            a, b = A[r[0]:r[1]], B[r[0]:r[1]]; det = np.einsum('ij,ij->i', np.cross(a, b), m2); det = np.where(np.abs(det) < 1e-6, 1e-6, det); tn = np.stack([np.einsum('ij,ij->i', g, np.cross(b, m2)) / det, np.einsum('ij,ij->i', g, np.cross(m2, a)) / det, np.einsum('ij,ij->i', g, np.cross(a, b)) / det], 1); tn /= np.maximum(length(tn), 1e-9)[:, None]; tn[:, 2] = np.maximum(tn[:, 2], 0.05)
            o = np.zeros(len(p), F); w = 1.0; t = 1e-6
            for i in range(1, 6 if q.form is not None else 1): h = F(reach * (i / 5) ** 1.4); o += F(w) * np.clip(1 - world(p + m * h) / h, 0, 1); t += w; w *= 0.72
            o = np.clip(1 - o / F(t), 0, 1); c, ro, me, gl = q.paint(p, g, q.form); shadow = 1 - (1 - np.asarray(warm, F))[None] * ((1 - o) * F(much))[:, None]; gl = np.zeros((len(p), 3), F) if gl is None else gl; return np.hstack([np.clip(c * np.tile(shadow, (1, coats)), 0, 1), o[:, None], np.clip(ro, 0.03, 1)[:, None], np.clip(me, 0, 1)[:, None], tn, gl]).astype(F)
        parts = [(i, min(i + 40_000, len(P))) for i in range(0, len(P), 40_000)]; r = np.concatenate(forms._pool(job, parts)) if parts else np.zeros((0, 9 + 3 * coats), F); k = 3 * coats; C[at] = r[:, :k]; S[at] = r[:, k:k + 3]; N[at] = r[:, k + 3:k + 6]; E[at] = r[:, k + 6:]; have[at] = True; lit |= bool(r[:, k + 6:].max(initial=0) > 0.01)
    h = have.reshape(size, size); print(f'  {sheet}: painted {have.mean() * 100:.0f} % of {size} x {size}, {time.time() - t0:.1f} s', flush=True); f = lambda a: spread(a.reshape(size, size, 3), h); return f(C) if coats == 1 else [f(C[:, 3 * i:3 * i + 3]) for i in range(coats)], f(S), f(N), (f(E) if lit else None)


def polar(rings, round_):
    """How the triangles of a round thing lie that is made of rings from the middle outwards."""
    i = (np.arange(rings - 1)[:, None] * round_ + np.arange(round_)[None]).ravel(); j = (np.arange(rings - 1)[:, None] * round_ + (np.arange(round_)[None] + 1) % round_).ravel(); return np.vstack([np.stack([i, j + round_, j], 1), np.stack([i, i + round_, j + round_], 1)])


class Eye2:
    """A flat dome in a round opening, and a lid that waits inside it: where he shuts his eye it comes out through the white from above, so that every place between open and shut looks right.
    m: the module of the figure (EYE, EYE_R, EYE_T, eye_hole and, if there is more that cuts the opening, eye_edge)."""
    def __init__(s, m, side, look=(0.020, 0.004), rim=0.0090): s.m = m; s.side = side; s.look = look; s.rim = rim; s.edge = getattr(m, 'eye_edge', None) or (lambda q: m.eye_hole(q)[0])
    def out(s, xy, lift=0.0):
        R = s.m.EYE_R.astype(float); z = R[2] * np.sqrt(np.clip(1 - (xy[:, 0] / R[0]) ** 2 - (xy[:, 1] / R[1]) ** 2, 0.03, 1)); q = np.stack([xy[:, 0], xy[:, 1], z], 1); n = q / R ** 2; n /= np.linalg.norm(n, axis=1, keepdims=True); q = q + n * np.asarray(lift, float).reshape(-1, 1); p = q @ s.m.EYE_T.T + s.m.EYE; n = n @ s.m.EYE_T.T
        if s.side < 0: p = p * [-1, 1, 1]; n = n * [-1, 1, 1]
        return p.astype(F), n.astype(F)
    def flat(s, xy): return (np.stack([xy[:, 0], xy[:, 1], np.zeros(len(xy))], 1) @ s.m.EYE_T.T + s.m.EYE).astype(F)
    def reach(s, way, over):
        far = np.full(len(way), 0.02); most = 0.94 * min(s.m.EYE_R[0], s.m.EYE_R[1])
        for _ in range(60): far = np.clip(far + np.clip(over - s.edge(s.flat(way * far[:, None])), -0.02, 0.02) * 0.6, 0.01, most)
        return far
    def ball(s, rings=14, round_=56):
        """-> places, triangles, normals, and where in the picture of the eye each place lies."""
        a = np.linspace(0, 2 * np.pi, round_, endpoint=False); way = np.stack([np.cos(a), np.sin(a)], 1); k = np.linspace(0, 1, rings) ** 0.9; xy = (way[None] * (s.reach(way, s.rim)[None] * k[:, None])[..., None]).reshape(-1, 2); p, n = s.out(xy); t = polar(rings, round_); t = t if s.side > 0 else t[:, ::-1]; x = (xy[:, 0] + s.look[0]) * s.side; y = xy[:, 1] + s.look[1]; return p, t, n, np.stack([0.5 + x / WIDE, 0.5 - y / WIDE], 1).astype(F)
    def lid(s, rows=24, cols=40, thick=0.0030):
        """-> a piece without paint. It is painted shut, as one will see it, and then hides (rest_); its shapes bring it out: blink, half, squint. Its rows run along the edge that comes down, so that this edge is a clean line wherever it stops."""
        a = np.linspace(0, 2 * np.pi, 240, endpoint=False); way = np.stack([np.cos(a), np.sin(a)], 1); e = way * s.reach(way, s.rim * 0.75)[:, None]; e = e[np.argsort(e[:, 0])]; l, r = e[0], e[-1]; up = e[:, 1] > np.interp(e[:, 0], [l[0], r[0]], [l[1], r[1]]); x = (l[0] + r[0]) / 2 + (r[0] - l[0]) / 2 * 0.992 * np.sin(np.linspace(-1, 1, cols) * np.pi / 2); top = np.interp(x, np.r_[l[0], e[up, 0], r[0]], np.r_[l[1], e[up, 1], r[1]]); low = np.interp(x, np.r_[l[0], e[~up, 0], r[0]], np.r_[l[1], e[~up, 1], r[1]])
        for _ in range(3): top[1:-1] = (top[:-2] + 2 * top[1:-1] + top[2:]) / 4; low[1:-1] = (low[:-2] + 2 * low[1:-1] + low[2:]) / 4
        w = np.repeat(np.linspace(0, 1, rows), cols); xy = np.stack([np.tile(x, rows), np.tile(top, rows) * (1 - w) + np.tile(low, rows) * w], 1); i = (np.arange(rows - 1)[:, None] * cols + np.arange(cols - 1)[None]).ravel(); t = np.vstack([np.stack([i, i + cols, i + cols + 1], 1), np.stack([i, i + cols + 1, i + 1], 1)]); t = t if s.side > 0 else t[:, ::-1]
        c = np.clip(w, 0, 0.93); hide = -(0.0012 + thick * c / (1 - c)); go = lambda f: s.out(xy, f)[0]; soft = lambda q: np.where(q > 0, thick * np.clip(q * 24, 0, 1), np.maximum(hide, q * 0.10)); p, n = s.out(xy, thick); shapes = dict(blink=p, half=go(soft(0.50 - w)), squint=go(soft(np.maximum(0.23 - w, w - 0.77)))); q = Piece(f'lid{s.side}', bones='head', mesh=(p, t, n), shapes={k: (lambda _, v=v: v) for k, v in shapes.items()}); q.rest_ = go(hide); return q


def slide(p, v, form, times=2):
    """Moves places along a form by v without leaving it or sinking in: a brow on a forehead."""
    d = evaluate(form, p); q = p + np.asarray(v, F)
    for _ in range(times): g, e = gradient(form, q, 0.002, True); q = q - g * ((e - d) / np.maximum(np.einsum('ij,ij->i', g, g), 0.2))[:, None]
    return q.astype(F)


def follows(q, L):
    """Skin that slides over a skull takes its light from the skull where it arrives: the squeezed triangles themselves would say something else each, and then he has a beard."""
    form = getattr(q, 'over', None)
    if form is None: return L
    unit_ = lambda p: (lambda g: g / np.maximum(length(g), 1e-6)[:, None])(gradient(form, p, 0.004)); base = unit_(q.p)[q.src]
    for k in q.shapes:
        for a in L[:1]:
            if k in a['moves']: d = a['moves'][k][0]; far = np.abs(d).max(1) > 1e-6; e = np.zeros_like(d); e[far] = unit_(a['p'][far] + d[far]) - base[far]; a['moves'][k] = (d, e)
    return L


def parted(q):
    """What moves when he makes a face, and what never does: only the first has to carry the shapes."""
    moves = np.zeros(len(q['p']), bool)
    for d, e in q['moves'].values(): moves |= (np.abs(d).max(1) > 1e-6) | (np.abs(e).max(1) > 1e-4)
    k = moves[q['t']].any(1); out = []
    for on in (k, ~k):
        if not on.any(): out.append(None); continue
        u, t = np.unique(q['t'][on], return_inverse=True); c = {a: q[a][u] for a in ('p', 'n', 'uv', 'tan', 'joints', 'weights')}; out.append(dict(c, t=t.reshape(-1, 3), material=q['material'], moves={a: (d[u], e[u]) for a, (d, e) in q['moves'].items()} if on is k else {}))
    return out


def eyes(g, m, look, rim, rough):
    """Both eyes in one mesh, with one picture; the second set of places in it says that for both of them right is right."""
    n = 512; pics = os.path.join(ASSETS, 'textures'); y, x = np.mgrid[0:n, 0:n]; webp(os.path.join(pics, f'{g.name}_eye.webp'), screen(m.eye_paint(((x.ravel() + 0.5) / n - 0.5) * WIDE, (0.5 - (y.ravel() + 0.5) / n) * WIDE).reshape(n, n, 3)), 95); settings(f'{g.name}_eye.webp', 'color'); L = []
    for side in (1, -1): p, t, k, uv = Eye2(m, side, look, rim).ball(); j, w = four(m.boned(p, head=1)); L.append(dict(p=p, t=t, n=k, uv=uv, uv2=np.tile(np.array([1, 0], F), (len(p), 1)), tan=np.tile(np.array([1, 0, 0, 1], F), (len(p), 1)), joints=j, weights=w, moves={}, material=g.material('eye', color=f'{g.name}_eye.webp', rough=rough)))
    return g.mesh('m_eyes', [merged(L)])


def build(who, size=2048):
    m = __import__(who); t0 = time.time(); g = Gltf(who); todo = m.pieces(); sheets = {}; face, body = [], []; pics = os.path.join(ASSETS, 'textures')
    for q in todo: q.make(); sheets.setdefault(q.sheet, []).append(q)
    world = near(todo)
    for name, L in sheets.items():
        C, S, N, E = bake2(name, L, int(size * m.SIZE.get(name, 1.0)), world); save_sheet(who, name, C, S, N); f = f'{who}_{name}_'; k = {}
        if E is not None: webp(os.path.join(pics, f + 'glow.webp'), screen(E), 90); settings(f + 'glow.webp', 'color'); k = dict(glow=(1, 1, 1), glow_map=f + 'glow.webp')
        for q in L: q.p = getattr(q, 'rest_', q.p)
        mat = g.material(name, f + 'color.webp', f + 'surface.webp', f + 'normal.jpg', **k); two = [parted(x) for q in L for x in follows(q, surface(q, m.SHAPES, mat))]
        for i, to in ((0, face), (1, body)):
            part = [x[i] for x in two if x[i] is not None]
            if part: to.append(merged(part))
    top = [g.mesh('m_body', body), g.mesh('m_face', face, m.SHAPES), eyes(g, m, *m.EYES)]; g.skeleton(m.AT, top); g.write(ASSETS); file = os.path.join(ASSETS, 'friends.json'); d = json.load(open(file)) if os.path.exists(file) else {}; d = {**{who: dict(tall=m.TALL, hips=round(float(m.AT['hips'][1]), 4), **m.NOTES)}, **{k: v for k, v in d.items() if k != who}}; open(file, 'w').write(json.dumps(d, indent=1) + '\n')
    print(f'{who}: {sum(len(x["t"]) for x in face)} triangles that make faces, {sum(len(x["t"]) for x in body)} that do not, {time.time() - t0:.0f} s', flush=True)


if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]; size = int(a[a.index('--size') + 1]) if '--size' in a else 2048
    for w in ('turtle', 'ottobot'):
        if w in a: build(w, size)
