"""Looks straight down on four metres of rubbish and takes its picture: the ground of the dump, seamless on all sides.
Blender -b --factory-startup -P tools/landfill/litter.py [-- tins card plastic glass paper cans]          (with names: what has been sorted, for sorted.py)"""
import math, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from items import ACROSS, DOWN, TILE, GENERAL, grain
from pieces import BAGS, pages, piece, size

M, N = 4.0, 1024          # metres and dots


def book_pages():
    """The picture book as numbers from 0 to 255: [page, row, column, ...]."""
    import OpenImageIO as oiio
    out = []
    for f in ('things_color.webp', 'things_surface.webp'): a = oiio.ImageBuf(os.path.join(ROOT, 'assets', 'landfill', f)).get_pixels(oiio.UINT8); c = a.shape[2]; out.append(a.reshape(DOWN, TILE, ACROSS, TILE, c).transpose(0, 2, 1, 3, 4).reshape(DOWN * ACROSS, TILE, TILE, c))
    return out


def sample(book, page, uv):
    x = (uv[:, 0] % 1) * TILE - 0.5; y = (uv[:, 1] % 1) * TILE - 0.5; i = np.floor(x).astype(int); j = np.floor(y).astype(int); f = (x - i)[:, None]; g = (y - j)[:, None]; i0, i1, j0, j1 = i % TILE, (i + 1) % TILE, j % TILE, (j + 1) % TILE; p = page.astype(int)
    return (book[p, j0, i0] * (1 - f) * (1 - g) + book[p, j0, i1] * f * (1 - g) + book[p, j1, i0] * (1 - f) * g + book[p, j1, i1] * f * g) / 255.0


def heap():
    r = np.random.default_rng(22); P = pages()['general']; g = Geo(); ground = grain(5, 77, 4, 128) * 0.10; n = 96; u = np.linspace(0, M, n + 1); X, Z = np.meshgrid(u, u, indexing='ij'); h = lambda x, z: ground[np.floor(np.asarray(x) / M * 128).astype(int) % 128, np.floor(np.asarray(z) / M * 128).astype(int) % 128]
    g.add(sheet(np.stack([X, h(X, Z), Z], 2)[::-1], P['earth'], (0.92, 0.85, 0.75), uv=np.stack([X / M * 2, Z / M * 2], 2)[::-1]))
    white, blue, green, yellow = BAGS['white'], BAGS['blue'], BAGS['green'], BAGS['yellow']; lots = [('bag', 9, 'flat', None, False), ('bag', 5, 'flat', *white), ('bag', 2, 'flat', *blue), ('bag', 2, 'flat', *green), ('bag', 1, 'flat', *yellow), ('carton', 6, 'flat', None, False), ('flat_a', 9, 'flat', None, False), ('flat_b', 9, 'flat', None, False), ('plank_b', 7, 'flat', None, False), ('corrugated', 1, 'flat', None, False), ('news_a', 22, 'flat', None, False), ('news_b', 20, 'flat', None, False), ('pizza', 3, 'flat', None, False), ('pizza_shut', 3, 'flat', None, False), ('carrier_a', 12, 'any', None, False), ('carrier_b', 7, 'any', None, False), ('carrier_c', 6, 'any', None, False), ('jug', 5, 'lie', None, False), ('bleach', 4, 'lie', None, False), ('cleaner', 2, 'lie', None, False), ('spray', 3, 'lie', None, False), ('bottle_a', 9, 'lie', None, False), ('bottle_b', 9, 'lie', None, False), ('soda_a', 18, 'lie', None, False), ('soda_b', 17, 'lie', None, False), ('soda_c', 9, 'lie', None, False), ('can', 9, 'lie', None, False), ('tin_c', 8, 'lie', None, False), ('oil', 2, 'lie', None, False), ('wrapper', 40, 'flat', None, False), ('flyer', 26, 'flat', None, False), ('banana', 6, 'flat', None, False), ('fishbone', 3, 'flat', None, False), ('roll', 4, 'lie', None, False), ('football', 1, 'any', None, False), ('rim', 1, 'lie', None, False), ('tyre', 1, 'lie', None, False), ('cushion', 1, 'any', None, False), ('log', 4, 'flat', None, False), ('chair_c', 1, 'lie', None, False), ('tray', 1, 'any', None, False)]
    todo = [(n, pose, tint, pale) for n, k, pose, tint, pale in lots for _ in range(k)]; order = sorted(range(len(todo)), key=lambda i: -max(size(todo[i][0])) + r.random() * 0.25)
    for q, i in enumerate(order):
        n, pose, tint, pale = todo[i]; x, z = r.random(2) * M; yaw = r.random() * 360; o = piece(n, 0 if max(size(n)) < 0.7 else 0, tint, pale); T = mat((0, 0, 0), yaw) @ (mat((0, 0, 0), 0, r.uniform(-7, 7), r.uniform(-7, 7)) if pose == 'flat' else mat((0, 0, 0), 0, r.uniform(-12, 12), 90 + r.uniform(-12, 12)) if pose == 'lie' else mat((0, 0, 0), r.random() * 360, r.random() * 360, r.random() * 360)); o = o.moved(T @ mat(k=r.uniform(0.32, 0.72) if n.startswith('flat') else r.uniform(0.7, 1.0) if n.startswith('news') else 1.0), np.ones(3) * r.uniform(0.72, 1.05)); lo, hi = o.box(); tall = hi[1] - lo[1]; sq = min(1.0, 0.24 / max(tall, 0.01)); o.p[:, 1] = (o.p[:, 1] - lo[1]) * sq; sink = r.uniform(0.05, 0.45) * tall * sq if tall > 0.05 else -0.004 - 0.03 * r.random() * (q / len(order)); o.p += [x, float(h(x, z)) - sink, z]; lo, hi = o.box()
        for a in (-M, 0, M):
            for b in (-M, 0, M):
                if hi[0] + a > -0.02 and lo[0] + a < M + 0.02 and hi[2] + b > -0.02 and lo[2] + b < M + 0.02: g.add(o, mat((a, 0, b)))
    return g


# what has been sorted, seen from above: metres across, how flat it has been pressed (metres; 0: not at all), what lies under it, how muddy, and what lies there
SORTED = {
    'tins': (1.5, 0.035, 'foil', 0.25, [('soda_a', 230, None), ('soda_b', 230, None), ('soda_c', 190, None), ('can', 45, None), ('tin_c', 45, None)]),
    'card': (2.4, 0.040, 'cardboard', 0.40, [('flat_a', 75, None), ('flat_b', 75, None), ('carton', 50, None), ('pizza_shut', 12, None), ('news_a', 8, None)]),
    'plastic': (1.6, 0.050, 'film', 0.25, [('jug', 60, None), ('bleach', 75, None), ('cleaner', 45, None), ('spray', 50, None), ('carrier_a', 22, None), ('carrier_b', 18, None), ('carrier_c', 14, None), ('bottle_a', 50, (1.5, 1.7, 1.9))]),
    'glass': (1.5, 0.0, 'label', 0.20, [('bottle_a', 190, None), ('bottle_b', 190, None), ('bottle_a', 60, (0.55, 1.5, 0.6))]),
    'paper': (2.2, 0.0, 'newspaper', 0.30, [('news_a', 85, None), ('news_b', 85, None), ('flyer', 70, None)]),
    'cans': (1.5, 0.0, 'foil', 0.20, [('soda_a', 190, None), ('soda_b', 190, None), ('soda_c', 150, None), ('can', 60, None), ('tin_c', 60, None)]),
}


def lot(name):
    M, flat, under, _, lots = SORTED[name]; r = np.random.default_rng(sum(map(ord, name))); g = Geo(); g.add(sheet(np.array([[(x, -0.02, z) for z in (0, M)] for x in (0, M)])[::-1], pages()['general'][under], (0.5, 0.48, 0.45), uv=np.array([[(0, 0), (0, 2)], [(2, 0), (2, 2)]], float)[::-1])); todo = [(n, tint) for n, k, tint in lots for _ in range(k)]; r.shuffle(todo); todo.sort(key=lambda q: -max(size(q[0])) + r.random() * 0.4)
    for q, (n, tint) in enumerate(todo):
        a, b = r.random(2) * M; thin = min(size(n)) > 0.3 * max(size(n)) or n.startswith(('soda', 'bottle', 'can', 'tin', 'jug', 'bleach', 'cleaner', 'spray')); turn = mat((0, 0, 0), 0, r.uniform(-16, 16), 90 + r.uniform(-16, 16)) if thin and r.random() < 0.9 else mat((0, 0, 0), 0, r.uniform(-8, 8), r.uniform(-8, 8)) if not n.startswith('carrier') else mat((0, 0, 0), *(r.random(3) * 360)); o = piece(n, 0 if max(size(n)) < 0.45 else 1, tint).moved(mat((0, 0, 0), r.random() * 360) @ turn @ mat(k=r.uniform(0.45, 0.9) if n.startswith('flat') else 1.0), np.ones(3) * r.uniform(0.72, 1.12)); lo, hi = o.box(); tall = hi[1] - lo[1]; sq = min(1.0, flat / tall) if flat else 1.0; o.p[:, 1] = (o.p[:, 1] - lo[1]) * sq
        if flat: o.p[:, 1] += 0.012 * np.sin(o.p[:, 0] * 41 + q) * np.sin(o.p[:, 2] * 37 + q * 2)          # trodden on
        o.p += [a, 0.10 * q / len(todo) + r.uniform(-0.02, 0.02), b]; lo, hi = o.box()
        for i in (-M, 0, M):
            for j in (-M, 0, M):
                if hi[0] + i > -0.02 and lo[0] + i < M + 0.02 and hi[2] + j > -0.02 and lo[2] + j < M + 0.02: g.add(o, mat((i, 0, j)))
    return g


def shoot(g, M=M, N=N):
    """What a camera high above sees: for each dot the triangle and the place on it."""
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons(g.p.tolist(), g.t.tolist()); cast = tree.ray_cast; c = ((np.arange(N) + 0.5) / N * M).tolist(); tri = np.zeros((N, N), int); y = np.zeros((N, N)); down = (0, -1, 0)
    for j, z in enumerate(c):
        for i, x in enumerate(c):
            q = cast((x, 5.0, z), down)
            if q[2] is not None: tri[j, i] = q[2]; y[j, i] = q[0][1]
    return tri, y


def blur(a, k):
    for ax in (0, 1):
        s = np.zeros_like(a); w = 0
        for i in range(-k, k + 1, max(k // 6, 1)): e = math.exp(-2.5 * (i / k) ** 2); s += np.roll(a, i, ax) * e; w += e
        a = s / w
    return a


def develop(g, tri, y, M, N, muddy, deep=1.0):
    """From the triangles to the pictures: colour, normal, roughness, height."""
    T = g.t[tri.ravel()]; A, B, C = (g.p[T[:, k]] for k in range(3)); c = (np.arange(N) + 0.5) / N * M; X = np.tile(c, N); Z = np.repeat(c, N); d = (B[:, 0] - A[:, 0]) * (C[:, 2] - A[:, 2]) - (C[:, 0] - A[:, 0]) * (B[:, 2] - A[:, 2]); d = np.where(np.abs(d) < 1e-12, 1e-12, d); v = ((X - A[:, 0]) * (C[:, 2] - A[:, 2]) - (C[:, 0] - A[:, 0]) * (Z - A[:, 2])) / d; w = ((B[:, 0] - A[:, 0]) * (Z - A[:, 2]) - (X - A[:, 0]) * (B[:, 2] - A[:, 2])) / d; W3 = np.clip(np.stack([1 - v - w, v, w], 1), 0, 1)
    bc, bs = book_pages(); mix = lambda a: (a[T] * W3[..., None]).sum(1); uv = mix(g.uv); page = np.round(g.page[T[:, 0]]); col = sample(bc, page, uv) * mix(g.c); s = sample(bs, page, uv); tan = tangents(g); n = mix(g.n); n /= np.linalg.norm(n, axis=1, keepdims=True); t = mix(tan[:, :3]); t -= n * (t * n).sum(1, keepdims=True); t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-6); b = np.cross(n, t) * tan[T[:, 0], 3:4]; nx = s[:, 3] * 2 - 1; ny = s[:, 1] * 2 - 1; q = n + t * nx[:, None] * 0.8 + b * ny[:, None] * 0.8; q[:, 1] = np.abs(q[:, 1]) + 0.25; q /= np.linalg.norm(q, axis=1, keepdims=True)
    ao = np.clip(1.0 - np.maximum(blur(y, 14) - y, 0) * 9 * deep - np.maximum(blur(y, 50) - y, 0) * 3.5 * deep, 0.22, 1); dirt = np.clip((grain(9, 5, 5, N) - 0.36) * 3.2, 0, 1) * muddy; col = col.reshape(N, N, 3); mud = np.array([0.30, 0.225, 0.145]); col = col * (1 - dirt[..., None]) + mud * dirt[..., None]; col *= (0.30 + 0.70 * ao)[..., None]; ro = np.clip(s[:, 0] * mix(g.gloss[:, None])[:, 0], 0.1, 1).reshape(N, N) * (1 - dirt) + 0.95 * dirt; hh = np.clip((y - np.quantile(y, 0.01)) / (np.quantile(y, 0.99) - np.quantile(y, 0.01)), 0, 1); q = q.reshape(N, N, 3)
    return dict(color=np.clip(col, 0, 1).astype(np.float16), nx=(q[..., 0] * 0.5 + 0.5).astype(np.float16), ny=(-q[..., 2] * 0.5 + 0.5).astype(np.float16), rough=ro.astype(np.float16), high=hh.astype(np.float16), metal=s[:, 2].reshape(N, N).astype(np.float16) * (1 - dirt).astype(np.float16)), col


if __name__ == '__main__':
    from items import webp
    for name in sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['litter']:
        t0 = time.time(); m, g, muddy, deep = (M, heap(), 0.62, 1.0) if name == 'litter' else (SORTED[name][0], lot(name), SORTED[name][3], 1.6); tri, y = shoot(g, m); d, col = develop(g, tri, y, m, N, muddy, deep); np.savez_compressed(os.path.join(BUILD, 'litter.npz' if name == 'litter' else 'sorted_%s.npz' % name), **d); webp(os.path.join(BUILD, ('litter' if name == 'litter' else 'sorted_' + name) + '.webp'), col, 90); print('LITTER %s: %d triangles, %.1f s, mean colour %s' % (name, g.tris(), time.time() - t0, np.round(col.mean((0, 1)), 3)), flush=True)
