"""What has been sorted: the piles behind the belt, and the cubes the baler makes of them.
Blender -b --factory-startup -P tools/landfill/sorted.py [-- name ...]      after litter.py and items.py have made and bound the pictures"""
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Model, SOLIDS
from kit import *
from pieces import pages, piece, size

ACROSS_ = {'tins': 1.5, 'card': 2.4, 'plastic': 1.6, 'glass': 1.5, 'paper': 2.2, 'cans': 1.5}          # metres one picture covers, see litter.py
BALES = {'bale_tins': ('tins', ['soda_a', 'soda_b', 'soda_c', 'can'], 0.30), 'bale_card': ('card', ['flat_a', 'flat_b', 'news_a', 'carton'], 0.10), 'bale_plastic': ('plastic', ['jug', 'bleach', 'carrier_a', 'spray', 'carrier_b'], 0.28)}
PILES = {'pile_paper': ('paper', ['news_a', 'news_b', 'news_a', 'news_b', 'flyer', 'carton', 'roll'], 80), 'pile_glass': ('glass', ['bottle_a', 'bottle_b'], 130), 'pile_cans': ('cans', ['soda_a', 'soda_b', 'soda_c', 'can', 'tin_c'], 170), 'pile_card': ('card', ['carton', 'carton', 'flat_a', 'flat_b', 'pizza_shut'], 46), 'pile_plastic': ('plastic', ['jug', 'bleach', 'cleaner', 'spray', 'carrier_a', 'carrier_c', 'canister', 'jug'], 110)}


def high(name):
    """The height of the picture at a place, 0..1, softened."""
    a = np.load(os.path.join(BUILD, 'sorted_%s.npz' % name))['high'].astype(float)[::8, ::8]
    for ax in (0, 1): a = (np.roll(a, 1, ax) + 2 * a + np.roll(a, -1, ax)) / 4
    return lambda u, v: a[(np.asarray(v) % 1 * a.shape[0]).astype(int) % a.shape[0], (np.asarray(u) % 1 * a.shape[1]).astype(int) % a.shape[1]]


def smooth(g):
    """Normals from the shape itself; corners that share a place share one."""
    key = np.unique(np.round(g.p * 500).astype(int), axis=0, return_inverse=True)[1].ravel(); f = np.cross(g.p[g.t[:, 1]] - g.p[g.t[:, 0]], g.p[g.t[:, 2]] - g.p[g.t[:, 0]]); s = np.zeros((key.max() + 1, 3)); [np.add.at(s, key[g.t[:, j]], f) for j in range(3)]; n = s[key]; g.n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); return g


def cube(S, page, M, cells, rough, H, seed, straps):
    """A block with bulges between its wires."""
    g = Geo(); h = np.array(S) / 2; r = np.random.default_rng(seed); shift = r.random((6, 2))
    for i, (a, sg) in enumerate(((0, 1), (0, -1), (1, 1), (2, 1), (2, -1), (1, -1))):
        b, c = (a + 1) % 3, (a + 2) % 3; nb, nc = max(int(round(S[b] / cells)), 1), max(int(round(S[c] / cells)), 1); U, V = np.meshgrid(np.linspace(-1, 1, nb + 1), np.linspace(-1, 1, nc + 1), indexing='ij'); q = np.zeros((nb + 1, nc + 1, 3)); q[..., a] = sg; q[..., b] = U; q[..., c] = V
        e = 1 - 0.055 * (np.abs(q) ** 6).sum(2, keepdims=True).clip(1, 3) + 0.055; p = q * h * e; uv = np.stack([(p[..., c] if a != 2 else p[..., b]) / M, (p[..., b] if a != 2 else p[..., c]) / M], 2) + shift[i]
        bulge = rough * 1.6 * np.abs(np.cos((p[..., 0] - straps[0]) / (straps[1] - straps[0]) * math.pi)) if a else 0.0; out = (H(uv[..., 0], uv[..., 1]) - 0.5) * 2 * rough + (rough * 1.6 - bulge if a else 0) * (1 - np.maximum(np.abs(U), np.abs(V)) ** 8); p[..., a] += sg * out * (np.maximum(np.abs(U), np.abs(V)) < 0.999)
        P0 = p if sg > 0 else p[:, ::-1]; uv = uv if sg > 0 else uv[:, ::-1]; g.add(sheet(P0, page, (1, 1, 1), 0.95, uv=uv))
    return smooth(g)


def bale(name):
    kind, bits, much = BALES[name]; S = (1.50, 1.05, 1.05); r = np.random.default_rng(sum(map(ord, name))); page = pages()['sorted'][kind]; M = ACROSS_[kind]; H = high(kind); straps = np.linspace(-0.55, 0.55, 5); wire = pages()['general']['foil']; levels = []
    loose = []
    for i in range(int(much * 90)):          # what would not go in
        a, sg = ((1, 1), (2, 1), (2, -1), (0, 1), (0, -1))[r.integers(0, 5)]; q = np.array([r.uniform(-0.9, 0.9) * S[k] / 2 for k in range(3)]); q[a] = sg * S[a] / 2; n = bits[r.integers(0, len(bits))]; ax = np.zeros(3); ax[a] = sg; loose.append((n, q + ax * 0.004, a, sg, r.random() * 360, r.uniform(-24, 24), r.uniform(0.75, 1.1), r.uniform(0.7, 1.05)))
    for l, cells in enumerate((0.115, 0.27, 0.8)):
        g = cube(S, page, M, cells, (0.030, 0.026, 0.0)[l], H, 5, straps)
        if l < 2:
            for x in straps:
                a, b = S[1] / 2 + 0.006, S[2] / 2 + 0.006; c = 0.06; ring = [(x, a, -b + c), (x, a, b - c), (x, a - c, b), (x, -a + c, b), (x, -a, b - c), (x, -a, -b + c), (x, -a + c, -b), (x, a - c, -b), (x, a, -b + c)]; g.add(tube(ring, 0.0065 if l == 0 else 0.009, 5 if l == 0 else 3, wire, (0.42, 0.40, 0.38), 0.7, caps=False))
            for n, at, a, sg, yaw, tilt, k, shade in loose[:: 1 if l == 0 else 2]:
                o = piece(n, 1 if l == 0 else 2); long = max(size(n)); o.p *= k * min(1.0, 0.42 / long); o = o.moved(mat((0, 0, 0), 0, 0, 90 if n not in ('flat_a', 'flat_b', 'news_a') else 0)); lo, hi = o.box(); o.p[:, 1] -= (lo[1] + hi[1]) / 2; o.p[:, 1] *= 0.45; turn = {1: mat((0, 0, 0)), 2: mat((0, 0, 0), 0, 90 * sg), 0: mat((0, 0, 0), 0, 0, -90 * sg)}[a]; T = mat(at) @ turn @ mat((0, 0, 0), yaw, tilt); g.add(o, T, np.ones(3) * shade)
        levels.append(g)
    fine = levels[0]; fine.bake(18, 0.5, 1.2); from mathutils.kdtree import KDTree; t = KDTree(len(fine.p)); [t.insert(tuple(p), i) for i, p in enumerate(fine.p)]; t.balance()
    for g in levels[1:]: g.ao = np.array([fine.ao[t.find(tuple(p))[1]] for p in g.p])
    write(name, levels, [0, 0.018, 0.05]); json.dump([['box', 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, *S]], open(os.path.join(SOLIDS, name + '.json'), 'w'), separators=(',', ':')); print('BALE %-13s %s triangles' % (name, [g.tris() for g in levels]), flush=True)


def heap_shape(x, z, W, D, H, bumps):
    """Three walls round it: highest under the chute, and running out to the front (-z)."""
    d = np.clip((D / 2 - z) / D, 0, 1); front = np.clip(1 - np.maximum(d - 0.34, 0) / 0.60, 0, 1); front = front * front * (3 - 2 * front); sag = 1 - 0.30 * np.clip((z - D * 0.22) / (D * 0.28), 0, 1) - 0.24 * (np.abs(x) / (W / 2)) ** 2; return H * front * sag + bumps(x, z) * np.clip(front * 3, 0, 1) - 0.05


def pile(name):
    """Lies between two walls, 2.5 metres apart, and 3.4 deep. Origin: ground, middle; the open side is at -z."""
    kind, bits, n = PILES[name]; seed = sum(map(ord, name)); r = np.random.default_rng(seed); page = pages()['sorted'][kind]; M = ACROSS_[kind]; pic = high(kind); W, D, H = 2.5, 3.4, 1.55; f = r.random(4) * 6.28
    bumps = lambda x, z: 0.09 * np.sin(x * 2.9 + f[0]) * np.cos(z * 2.5 + f[1]) + 0.05 * np.sin(x * 5.3 + f[2]) * np.cos(z * 6.1 + f[3]); shape = lambda x, z: heap_shape(x, z, W, D, H, bumps); levels = []; lot = []
    for i in range(n):
        x, z = r.uniform(-W / 2 + 0.05, W / 2 - 0.05), r.uniform(-D / 2 - 0.15, D / 2 - 0.05); lot.append((bits[r.integers(0, len(bits))], x, z, r.random() * 360, r.uniform(-20, 20), r.random(), r.uniform(0.75, 1.05), r.uniform(0.95, 1.25)))
    for l, step in enumerate((0.125, 0.30, 0.62)):
        nx, nz = int(round((W + 0.1) / step)), int(round((D + 0.5) / step)); X, Z = np.meshgrid(np.linspace(-W / 2 - 0.05, W / 2 + 0.05, nx + 1), np.linspace(-D / 2 - 0.45, D / 2 + 0.05, nz + 1), indexing='ij'); Y = shape(X, Z); on = Y > 0.02; uv = np.stack([X / M + 0.3, Z / M * 1.12 + 0.1], 2); Y = Y + (pic(uv[..., 0], uv[..., 1]) - 0.45) * 0.10 * on * (l == 0); g = smooth(sheet(np.stack([X, Y, Z], 2)[::-1], page, (1, 1, 1), 1.0, uv=uv[::-1]))
        if g.n[:, 1].mean() < 0: g.t = g.t[:, ::-1]; g.n = -g.n
        if l < 2:
            for q, (b, x, z, yaw, tilt, up, shade, k) in enumerate(lot[:: 1 if l == 0 else 2]):
                y = float(shape(x, z)); o = piece(b, 1 if l == 0 else 2); o.p *= k; lie = max(size(b)) == size(b)[1] and up < 0.86; o = o.moved(mat((0, 0, 0), yaw) @ mat((0, 0, 0), 0, tilt, 90 + tilt * 0.5 if lie else tilt * 0.6)); lo, hi = o.box(); e = 0.15; s = np.array([-(shape(x + e, z) - shape(x - e, z)) / 2 / e, 1.0, -(shape(x, z + e) - shape(x, z - e)) / 2 / e]) if y > 0 else np.array([0, 1.0, 0]); s /= np.linalg.norm(s); g.add(o, mat((x, max(y, 0) + (hi[1] - lo[1]) * 0.22, z), 0, math.degrees(math.asin(np.clip(s[2], -1, 1))) * 0.9, -math.degrees(math.asin(np.clip(s[0], -1, 1))) * 0.9) @ mat((0, -(hi[1] + lo[1]) / 2 * 0, 0)), np.ones(3) * shade)
        levels.append(g)
    fine = levels[0]; fine.bake(18, 0.7, 1.1, floor=-0.02); from mathutils.kdtree import KDTree; t = KDTree(len(fine.p)); [t.insert(tuple(p), i) for i, p in enumerate(fine.p)]; t.balance()
    for g in levels[1:]: g.ao = np.array([fine.ao[t.find(tuple(p))[1]] for p in g.p])
    write(name, levels, [0, 0.025, 0.08]); m = Model(name); X, Z = np.meshgrid(np.linspace(-W / 2, W / 2, 7), np.linspace(-D / 2 - 0.4, D / 2, 10), indexing='ij'); q = np.stack([X, shape(X, Z) + 0.03, Z], 2)[::-1]; g = sheet(q); m.mesh(g if g.n[:, 1].mean() > 0 else sheet(q[::-1])); json.dump(m.solids, open(os.path.join(SOLIDS, name + '.json'), 'w'), separators=(',', ':')); print('PILE %-13s %s triangles, top %.2f' % (name, [g.tris() for g in levels], fine.p[:, 1].max()), flush=True)


if __name__ == '__main__':
    for n in (sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [*BALES, *PILES]): (bale if n in BALES else pile)(n)
