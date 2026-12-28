"""The workbench for whatever stands in the streets of New Nibbling: photographed things (things.py) and shapes of our own (tools/landfill/build.py) joined into one piece, in three grades, with its solid parts and its seats.
A piece stands with its middle at 0, its foot at y = 0 and its front to +z. In a set of pieces:    from bench import *;    with Piece('bags_a') as p: p.thing('bag', (0, 0, 0), yaw=20)
Pages: names in P (surfaces to use for anything), LEAF (cut out), PRINTS + n (printed sheets: paint_prints.gd). gloss: 0-1 how dull; CLOTH + f: takes the colour of its copy, f of it hangs free; FLAG + f: keeps its own; GLOW + f: shines at night; NEON + f: day and night."""
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(1, os.path.join(HERE, '..', 'landfill'))
import kit, items, build
from kit import *
from items import plainer
from build import Model, GREEN, OLIVE, BROWN, YELLOW, ORANGE, RED, BLUE, TEAL, CREAM, WHITE, GREY, DARK, BLACK
MADE = os.path.join(ROOT, '.godot', 'city_build'); RAW = os.path.join(MADE, 'pieces'); os.makedirs(RAW, exist_ok=True); ITEMS = os.path.join(MADE, 'items')
_book = json.load(open(os.path.join(MADE, 'pages.json'))); P = dict(_book['general']); P.update(_book['leaf']); OWN = _book['own']; PRINTS = 2000
class _Pages(dict):
    def __missing__(s, k):
        if isinstance(k, (int, np.integer)): return int(k)
        raise KeyError(k)
P = _Pages(P); build.P = P
CLOTH, FLAG, GLOW, NEON = 2.02, 3.02, 4.02, 5.02
PINK, LILAC, MINT, SKY, STONE, SAND_, WOOD, WOOD_D, SKIN_, LEAF = (0.86, 0.36, 0.46), (0.50, 0.34, 0.66), (0.42, 0.74, 0.58), (0.36, 0.62, 0.84), (0.66, 0.63, 0.57), (0.80, 0.69, 0.50), (0.62, 0.43, 0.26), (0.34, 0.21, 0.12), (0.86, 0.62, 0.46), (0.22, 0.42, 0.13)
_kept = {}


_prints = os.path.join(HERE, 'prints.json'); _prints = json.load(open(_prints)) if os.path.exists(_prints) else {}
def printed(name):
    """Which page of the printed sheets, and from where to where on it."""
    i = int(_prints[name])
    if i >= 1000: return PRINTS + i - 1000, (0.002, 0.002), (0.998, 0.998)
    x, y = (i % 2) * 0.5, (i // 2 % 2) * 0.5; e = 0.003; return PRINTS + i // 4, (x + e, y + e), (x + 0.5 - e, y + 0.5 - e)
def size(name): return json.load(open(os.path.join(ITEMS, name + '.json')))['size']
OPEN = set('plant_tall plant_bush plant_small pachira calathea_a calathea_b anthurium_a anthurium_b shrub_a shrub_b shrub_c heather_a heather_b periwinkle_a periwinkle_b weed_a weed_b nettle dandelion_a dandelion_b gazania_a gazania_b gazania_c empodium_a empodium_b empodium_c duct_long duct_bend duct_vent'.split())
def both_ways(g):
    """A leaf is as thin as paper and was photographed from one side: whatever is open at its edges gets a back, too. What is closed, such as a pot, stays as it is, and so does what is cut out (it has a shader of its own)."""
    _, w = np.unique(np.round(g.p * 5000).astype(int), axis=0, return_inverse=True); w = w.ravel(); t = w[g.t]; up = np.arange(w.max() + 1)
    while True:          # which triangles hang together
        lo = up[t].min(1); new = up.copy(); [np.minimum.at(new, t[:, i], lo) for i in range(3)]; new = new[new]
        if (new == up).all(): break
        up = new
    part = up[t[:, 0]]; e = np.sort(np.vstack([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), axis=1); key = e[:, 0].astype(np.int64) * (len(up) + 1) + e[:, 1]; _, back, n = np.unique(key, return_inverse=True, return_counts=True); free = (n[back.ravel()] == 1).reshape(3, -1).sum(0); share = np.bincount(part, free, len(up)) / np.maximum(np.bincount(part, minlength=len(up)) * 3, 1)
    a = g.t[(share[part] > 0.06) & (g.page[g.t[:, 0]] < 1000)]
    if not len(a): return g
    u, b = np.unique(a, return_inverse=True); n = -g.n[u] + (0, 0.45, 0); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); q = Geo(); q.p, q.uv, q.page, q.gloss, q.c, q.ao, q.n, q.t = g.p[u], g.uv[u], g.page[u], g.gloss[u], g.c[u], g.ao[u], n, b.reshape(-1, 3)[:, ::-1]; o = g.copy(); o.add(q); return o
def thing(name, grade=0):
    """A photographed thing as it stands on the shelf."""
    k = (name, grade)
    if k not in _kept:
        g = load(os.path.join(ITEMS, '%s_%d.npz' % k)); own = np.array(OWN[name], float); i = g.page.astype(int); g.page = own[i, 0]; g.c = g.c * own[i, 1:4]; g.uv = g.uv * own[i, 6:7] + own[i, 4:6]; g.gloss[:] = 1.0; _kept[k] = both_ways(g) if name in OPEN else g
    return _kept[k]


def lin(*c): return tuple(x ** 2.2 for x in c)          # a colour as one picks it by eye, for the shader, which counts light


def finer(g, most):
    """No side of a triangle longer than this, so that shadows have corners to sit in."""
    while True:
        a = g.p[g.t]; e = np.stack([np.linalg.norm(a[:, (i + 1) % 3] - a[:, i], axis=1) for i in range(3)], 1); far = e.max(1) > most
        if not far.any(): return g
        i = np.nonzero(far)[0]; r = np.arange(len(i)); w = e[i].argmax(1); t = g.t[i]; u, v, o = t[r, w], t[r, (w + 1) % 3], t[r, (w + 2) % 3]; m = len(g.p) + r; n = g.n[u] + g.n[v]; n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        g.p = np.vstack([g.p, (g.p[u] + g.p[v]) / 2]); g.n = np.vstack([g.n, n]); g.uv = np.vstack([g.uv, (g.uv[u] + g.uv[v]) / 2]); g.page = np.concatenate([g.page, g.page[u]]); g.gloss = np.concatenate([g.gloss, (g.gloss[u] + g.gloss[v]) / 2]); g.c = np.vstack([g.c, (g.c[u] + g.c[v]) / 2]); g.ao = np.concatenate([g.ao, (g.ao[u] + g.ao[v]) / 2]); g.t = np.vstack([g.t[~far], np.stack([u, m, o], 1), np.stack([m, v, o], 1)])
def between(g, lo, hi):
    """Of a heap only what lies between x = lo and x = hi, cut off clean."""
    for side, at in ((1, lo), (-1, hi)):
        x = (g.p[:, 0] - at) * side; ok = x[g.t] >= -1e-6; n = ok.sum(1); new = []; T = []; k = len(g.p)
        for t, f in zip(g.t[(n > 0) & (n < 3)], ok[(n > 0) & (n < 3)]):
            q = []
            for j in range(3):
                a, b = t[j], t[(j + 1) % 3]
                if f[j]: q.append(a)
                if f[j] != f[(j + 1) % 3]: q.append(k + len(new)); new.append((a, b, x[a] / (x[a] - x[b])))
            T += [(q[0], q[j], q[j + 1]) for j in range(1, len(q) - 1)]
        if new:
            a, b = np.array([q[0] for q in new]), np.array([q[1] for q in new]); s = np.array([q[2] for q in new]); m = lambda v: v[a] + (v[b] - v[a]) * (s[:, None] if v.ndim == 2 else s); g.p, g.n, g.uv, g.c, g.gloss, g.ao, g.page = np.vstack([g.p, m(g.p)]), np.vstack([g.n, m(g.n)]), np.vstack([g.uv, m(g.uv)]), np.vstack([g.c, m(g.c)]), np.concatenate([g.gloss, m(g.gloss)]), np.concatenate([g.ao, m(g.ao)]), np.concatenate([g.page, g.page[a]])
        g.t = np.vstack([g.t[n == 3], np.array(T, int).reshape(-1, 3)])
    u, back = np.unique(g.t, return_inverse=True); q = Geo(); q.p, q.n, q.uv, q.page, q.gloss, q.c, q.ao, q.t = g.p[u], g.n[u], g.uv[u], g.page[u], g.gloss[u], g.c[u], g.ao[u], back.reshape(-1, 3); return q


class Piece(Model):
    def __init__(p, name, reach=95, shade=60, floor=0.0, share=(0.34, 0.10), rays=16, dark=1.0): super().__init__(name); p.things = []; p.plain = 0; p.seats = []; p.reach = reach; p.shade = shade; p.floor = floor; p.share = share; p.rays = rays; p.dark = dark; p.slope = 0.0; p.most = 0.0; p.spots = []; p.posts = []; p.dice = np.random.default_rng(sum(map(ord, name)) * 7919)
    def __enter__(p): return p
    def __exit__(p, a, b, c):
        if a is None: p.done()
    def thing(p, name, at=(0, 0, 0), yaw=0, pitch=0, roll=0, k=1.0, tint=None, solid=False, least=2, plain=None):
        """least: the plainest grade in which it is still there. plain: 1 takes the next plainer one from the start."""
        M = p.M @ mat(at, yaw, pitch, roll, k); p.things.append((name, M, tint, least, p.plain if plain is None else plain))
        if solid: s = np.array(size(name)) * k; M0 = p.M @ mat(at, yaw, pitch, roll); T = M0.copy(); T[:3, 3] = M0[:3, :3] @ (0, s[1] / 2, 0) + M0[:3, 3]; p.solids.append(['box', *[round(float(v), 4) for v in T[:3, :3].T.ravel()], *[round(float(v), 3) for v in T[:3, 3]], *[round(float(v), 3) for v in s * (0.94, 1.0, 0.94)]])
        return p
    def tube(p, path, r, page='paint', tint=(1, 1, 1), sides=12, solid=False, gloss=1.0, k=0.5, caps=True):
        """As on the landfill's bench; but round wood has its grain along it. Around it, it looks like twisted rope."""
        n = len(p.g.p); super().tube(path, r, page, tint, sides, solid, gloss, k, caps)
        if page == 'slats': p.g.uv[n:] = p.g.uv[n:, ::-1].copy()
        return p
    def geo(p, g, at=(0, 0, 0), yaw=0, pitch=0, roll=0, k=1.0, tint=None): p.add(g, mat(at, yaw, pitch, roll, k), tint); return p
    def ball(p, at, r, page='plain', tint=(1, 1, 1), sides=12, rows=8, squash=1.0, gloss=1.0, k=1.0, yaw=0, pitch=0, roll=0): p.add(ball(r, P[page], tint, gloss, k, rows, sides), mat(at, yaw, pitch, roll, (1, squash, 1))); return p
    def sheet(p, a, right, up, page, tint=(1, 1, 1), gloss=0.9, lo=(0, 0), hi=(1, 1), back=None, thick=0.0):
        """Something flat with a picture on it: from its lower left corner, as whoever looks at it sees it. back: the page of its other side (None: nothing there)."""
        a, r, u = (np.array(q, float) for q in (a, right, up)); n = np.cross(r, u); n /= np.linalg.norm(n); q = [a, a + r, a + r + u, a + u]; uv = [(lo[0], hi[1]), (hi[0], hi[1]), (hi[0], lo[1]), (lo[0], lo[1])]
        g = Geo(); g.put(q, np.tile(n, (4, 1)), uv, [[0, 1, 2], [0, 2, 3]], P[page], tint, gloss)
        if back is not None: b = [v - n * thick for v in q]; g.put(b, np.tile(-n, (4, 1)), [(uv[1][0], uv[0][1]), (uv[0][0], uv[0][1]), (uv[0][0], uv[2][1]), (uv[1][0], uv[2][1])], [[0, 2, 1], [0, 3, 2]], P[back], tint, gloss)
        p.add(g); return p
    def print_(p, name, a, right, up, tint=(1, 1, 1), gloss=0.75, back=None, thick=0.0):
        """One of the printed sheets (prints.gd), by name, from its lower left corner."""
        n, lo, hi = printed(name); return p.sheet(a, right, up, n, tint, gloss, lo, hi, back, thick)
    def canopy(p, at, r, low, high, n=8, drop=0.15, one=(CLOTH, (0.95, 0.95, 0.95)), two=(FLAG, (0.95, 0.93, 0.86)), page='canvas'):
        """The cloth of a parasol: hollow between its ribs, with a scalloped edge that moves in the wind. low, high: its rim and its top over `at`."""
        u, v = np.linspace(0, 1, 6), np.linspace(1, 0, 9); w = 4 * v * (1 - v)
        for i in range(n):
            a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n; code, tint = one if i % 2 == 0 else two; x, z = (1 - v) * math.cos(a) + v * math.cos(b), (1 - v) * math.sin(a) + v * math.sin(b); f = r * u[:, None] * (1 - 0.055 * w * u[:, None]); y = (high - (high - low) * (0.62 * u + 0.38 * u * u))[:, None] - 0.045 * r * w * u[:, None]
            top = np.stack([x * f, y, z * f], 2) + at; g = sheet(top, P[page], tint, (code + 0.35 * np.repeat(u[:, None] ** 2, len(v), 1)).ravel(), both=True, thick=0.004); rim = top[-1]; low_ = rim - np.stack([0 * v, drop * (0.62 + 0.38 * w), 0 * v], 1); g.add(sheet(np.stack([rim, (rim + low_) / 2, low_]), P[page], tint, np.repeat([code + 0.35, code + 0.6, code + 0.9], len(v)), both=True, thick=0.004)); p.add(g)
    def board(p, name, at, wide, high, yaw=0, pitch=0, roll=0, thick=0.02, frame=None, back='paint', btint=(0.10, 0.115, 0.11), tint=(1, 1, 1), gloss=0.55, both=False, k=0.03):
        """A printed sheet on a board, its middle at `at`, looking to +z turned by yaw. frame: (page, tint) of a strip all round, k wide. both: painted on its other side as well."""
        old = p.M; p.M = old @ mat(at, yaw, pitch, roll); p.print_(name, (-wide / 2, -high / 2, thick / 2 + 0.001), (wide, 0, 0), (0, high, 0), tint, gloss)
        if both: p.print_(name, (wide / 2, -high / 2, -thick / 2 - 0.001), (-wide, 0, 0), (0, high, 0), tint, gloss)
        p.box((wide + 0.004, high + 0.004, thick), (0, 0, 0), back, btint, soft=0.002)
        if frame:
            f, t = frame
            for x in (-1, 1): p.box((k, high + k * 2, thick + 0.022), (x * (wide + k) / 2, 0, 0), f, t, soft=0.005, k=1.0)
            for y in (-1, 1): p.box((wide, k, thick + 0.022), (0, y * (high + k) / 2, 0), f, t, soft=0.005, k=1.0)
        p.M = old; return p
    def disc(p, name, at, r, yaw=0, tint=(1, 1, 1), gloss=0.5, both=False, sides=24, rim=GREY, thick=0.012):
        """A round printed sign on a plate of tin."""
        old = p.M; p.M = old @ mat(at, yaw); n, lo, hi = printed(name); a = np.linspace(0, 2 * np.pi, sides, endpoint=False); c, d = np.cos(a), np.sin(a); q = np.stack([c * r, d * r, np.full(sides, thick / 2 + 0.001)], 1); uv = np.stack([lo[0] + (hi[0] - lo[0]) * (0.5 + c / 2), lo[1] + (hi[1] - lo[1]) * (0.5 - d / 2)], 1); t = np.array([[0, i, i + 1] for i in range(1, sides - 1)])
        for side in range(2 if both else 1): g = Geo(); g.put(q * (1, 1, 1) if side == 0 else q * (-1, 1, -1), np.tile([0, 0, 1.0 - 2 * side], (sides, 1)), uv, t, n, tint, gloss); p.add(g)
        p.lathe([(0, -thick / 2), (r * 1.01, -thick / 2), (r * 1.01, thick / 2), (r * 0.985, thick / 2), (0, thick / 2 - 0.001)], (0, 0, 0), 'plate', rim, sides, pitch=90); p.M = old; return p
    def wrap(p, name, r, mid, wide, y, high, n=8, tint=(1, 1, 1), gloss=0.8):
        """A sheet pasted round a column of radius r. mid: the direction it looks to, in degrees."""
        k, lo, hi = printed(name); a = np.radians(mid) + np.linspace(-wide / 2, wide / 2, n + 1) / r; c = np.stack([np.sin(a), np.zeros(n + 1), np.cos(a)], 1); q = np.vstack([c * r + (0, y, 0), c * r + (0, y + high, 0)]); u = np.linspace(lo[0], hi[0], n + 1); uv = np.vstack([np.stack([u, np.full(n + 1, hi[1])], 1), np.stack([u, np.full(n + 1, lo[1])], 1)]); i = np.arange(n); w = n + 1
        g = Geo(); g.put(q, np.vstack([c, c]), uv, np.vstack([np.stack([i, i + 1, i + w + 1], 1), np.stack([i, i + w + 1, i + w], 1)]), k, tint, gloss); p.add(g); return p
    def taper(p, bottom, top, h, at=(0, 0, 0), page='paint', tint=(1, 1, 1), yaw=0, pitch=0, roll=0, k=0.7, gloss=1.0, lid=True, solid=False):
        """A box that is wider above than below, or the other way about. bottom, top: (width, depth)."""
        old = p.M; p.M = old @ mat(at, yaw, pitch, roll); (a, b), (c, d) = np.array(bottom) / 2, np.array(top) / 2; B = np.array([(-a, 0, b), (a, 0, b), (a, 0, -b), (-a, 0, -b)], float); T = np.array([(-c, h, d), (c, h, d), (c, h, -d), (-c, h, -d)], float); g = Geo()
        for i in range(4):
            j = (i + 1) % 4; q = [B[i], B[j], T[j], T[i]]; n = np.cross(q[1] - q[0], q[3] - q[0]); n /= np.linalg.norm(n); w = np.linalg.norm(q[1] - q[0]); W = np.linalg.norm(q[2] - q[3]); g.put(q, np.tile(n, (4, 1)), np.array([(-w / 2, 0), (w / 2, 0), (W / 2, -h), (-W / 2, -h)]) * k + (i * 0.37, 0), [[0, 1, 2], [0, 2, 3]], P[page], tint, gloss)
        if lid: g.put(T, np.tile([0, 1.0, 0], (4, 1)), T[:, [0, 2]] * k, [[0, 1, 2], [0, 2, 3]], P[page], tint, gloss)
        p.add(g)
        if solid: s = np.maximum((a, b), (c, d)) * 2; p.wall((s[0], h, s[1]), (0, h / 2, 0))
        p.M = old; return p
    def pile(p, names, at, wide, deep, n, layers=1, k=1.0, lift=None, wild=1.0, yaw=0, least=1, up=None):
        """Things poured into a box: names, over how much ground, how many in the lowest layer. up: so many degrees at most are they turned over."""
        old = p.M; p.M = old @ mat(at, yaw); d = p.dice; s = size(names[0]); h = lift if lift else min(s) * k * 0.80
        for l in range(layers):
            m = max(int(n * (1 - 0.30 * l)), 1); a = max(int(round(math.sqrt(m * wide / deep))), 1); b = max(int(math.ceil(m / a)), 1)
            for i in range(m): x = ((i % a + 0.5 + (l % 2) * 0.25) / a - 0.5) * wide * (1 - 0.12 * l) + d.uniform(-1, 1) * wide / a * 0.18; z = ((i // a + 0.5) / b - 0.5) * deep * (1 - 0.12 * l) + d.uniform(-1, 1) * deep / b * 0.18; t = 180 * wild if up is None else up; p.thing(names[int(d.integers(len(names)))], (x, l * h, z), d.uniform(0, 360) * wild, d.uniform(-t, t) * (0.25 if up is None else 1), 0, k * d.uniform(0.92, 1.08), least=least)
        p.M = old; return p
    def string(p, a, b, sag=0.4, n=12, r=0.006, tint=BLACK, bulbs=0, code=GLOW + 0.95, colours=((1.0, 0.80, 0.50),), size_=0.042, drop=0.05):
        """A wire between two points with lights on it."""
        a, b = np.array(a, float), np.array(b, float); at = lambda t: a + (b - a) * t - np.array([0, sag * 4 * t * (1 - t), 0]); p.tube([at(t) for t in np.linspace(0, 1, n + 1)], r, 'plain', tint, 4, caps=False)
        for i in range(bulbs): q = at((i + 0.5) / bulbs) - (0, drop, 0); p.tube([q + (0, drop, 0), q + (0, size_ * 0.6, 0)], 0.010, 'plain', BLACK, 5); p.ball(q, size_, 'glow', colours[i % len(colours)], 8, 6, 1.25, code)
        return p
    def cloth(p, corners, page='canvas', tint=(1, 1, 1), code=CLOTH, free=(0, 0, 0, 0), sag=0.0, n=6, m=4, k=1.0, both=True, stripes=None):
        """A piece of cloth between four corners (lower left, lower right, upper right, upper left), hanging through a little. free: how much each corner may move. stripes: (how many, colour) down it."""
        c = np.array(corners, float); u, v = np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(0, 1, m + 1)); W = np.stack([(1 - u) * (1 - v), u * (1 - v), u * v, (1 - u) * v], 2); q = W @ c; q[..., 1] -= sag * np.sin(np.pi * u) * np.sin(np.pi * v); f = np.clip(W @ np.array(free, float), 0, 0.99); wide, high = np.linalg.norm(c[1] - c[0]), np.linalg.norm(c[3] - c[0])
        du, dv = np.gradient(q, axis=1), np.gradient(q, axis=0); N = np.cross(du, dv); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9)
        if stripes is None: i = np.arange(n * (m + 1)).reshape(m + 1, n)[:-1].ravel() + np.repeat(np.arange(m), n); w = n + 1; t = np.vstack([np.stack([i, i + 1, i + w + 1], 1), np.stack([i, i + w + 1, i + w], 1)]); g = Geo(); g.put(q.reshape(-1, 3), N.reshape(-1, 3), np.stack([u.ravel() * wide * k, -v.ravel() * high * k], 1), t, P[page], tint, code + f.ravel())
        else:
            g = Geo(); count, other = stripes
            for s in range(n):
                on = int(s * count / n) % 2; i = np.arange(m + 1); a, b = q[:, s], q[:, s + 1]; pts = np.vstack([a, b]); nn = np.vstack([N[:, s], N[:, s + 1]]); uv = np.vstack([np.stack([u[:, s] * wide * k, -v[:, s] * high * k], 1), np.stack([u[:, s + 1] * wide * k, -v[:, s + 1] * high * k], 1)]); j = np.arange(m); w = m + 1; t = np.vstack([np.stack([j, j + w, j + w + 1], 1), np.stack([j, j + w + 1, j + 1], 1)]); g.put(pts, nn, uv, t, P[page], other if on else tint, (FLAG if on or code == FLAG else code) + np.concatenate([f[:, s], f[:, s + 1]]))
        if both: b = g.copy(); b.n = -b.n; b.t = b.t[:, ::-1]; g.add(b)
        p.add(g); return p
    def seat(p, at, yaw=0.0, before=0.75): a = math.radians(yaw); q = p.at(at); d = p.M[:3, :3] @ (math.sin(a), 0, math.cos(a)); p.seats.append([round(float(v), 3) for v in (*q, math.atan2(d[0], d[2]), q[0] + d[0] * before, q[2] + d[2] * before)]); return p
    def spot(p, kind, at, yaw=0.0):
        """Where somebody finds something to do: what (data/city_dress/hand.json), and which way it looks."""
        a = math.radians(yaw); d = p.M[:3, :3] @ (math.sin(a), 0, math.cos(a)); p.spots.append([kind, *[round(float(v), 3) for v in p.at(at)], round(math.atan2(d[0], d[2]), 3)]); return p
    def post(p, at, yaw=0.0, who=0):
        """Where somebody of the city stands and works."""
        a = math.radians(yaw); d = p.M[:3, :3] @ (math.sin(a), 0, math.cos(a)); p.posts.append([*[round(float(v), 3) for v in p.at(at)], round(math.atan2(d[0], d[2]), 3), who]); return p
    def light(p, at, r=0.05, tint=(1.0, 0.80, 0.52), code=GLOW + 0.9): p.add(ball(r, P['glow'], tint, code, 1.0, 6, 8), mat(at)); return p
    def done(p):
        own = p.g; L = []
        for grade in range(3):
            g = Geo()
            if own.tris(): g.add(own if grade == 0 else plainer(own, max(int(own.tris() * p.share[grade - 1]), 40), 40))
            for name, M, tint, least, plain in p.things:
                if grade <= least: g.add(thing(name, min(grade + plain, 2)), M, tint)
            L.append(g)
        if p.most: finer(L[0], p.most)
        fine = L[0]; fine.bake(p.rays, 1.4, 1.1, floor=p.floor, against=None, darkest=0.22)
        from mathutils.kdtree import KDTree
        t = KDTree(len(fine.p)); [t.insert(tuple(q), i) for i, q in enumerate(fine.p)]; t.balance()
        for g in L[1:]: g.ao = np.array([fine.ao[t.find(tuple(q))[1]] for q in g.p]) if len(g.p) else g.ao
        if p.slope:		# made for a slope: whatever lies further to the front lies lower, and what stands still stands upright
            for g in L:
                if len(g.p): g.p[:, 1] -= p.slope * g.p[:, 2]; g.n[:, 2] += p.slope * g.n[:, 1]; g.n /= np.maximum(np.linalg.norm(g.n, axis=1, keepdims=True), 1e-9)
            for s in p.solids: i = 11 if s[0] == 'box' else 2; s[i] = round(s[i] - p.slope * s[i + 1], 3)
            for s in p.seats: s[1] = round(s[1] - p.slope * s[2], 3)
        head = {'name': p.name, 'surfaces': []}; body = []; lo, hi = fine.box()
        for part, a, b in (('book', 0, 1000), ('leaf', 1000, 2000), ('print', 2000, 9000)):
            Q = []
            for g in L:
                keep_ = (g.page[g.t[:, 0]] >= a) & (g.page[g.t[:, 0]] < b); tri = g.t[keep_]; u, back = np.unique(tri, return_inverse=True); q = Geo(); q.p, q.n, q.uv, q.page, q.gloss, q.c, q.ao, q.t = g.p[u], g.n[u], g.uv[u], g.page[u] - a, g.gloss[u], g.c[u], g.ao[u], back.reshape(-1, 3); Q.append(q)
            if not len(Q[0].t): continue
            Q = [q for i, q in enumerate(Q) if i == 0 or 0 < len(q.t) < len(Q[i - 1].t) * 0.9]; h = {'part': part, 'vertices': sum(len(q.p) for q in Q), 'levels': []}; base = 0
            for A in (np.vstack([q.p for q in Q]), np.vstack([q.n for q in Q]), np.vstack([tangents(q) for q in Q]), np.vstack([q.uv for q in Q]), np.vstack([np.stack([q.page, q.gloss], 1) for q in Q]), np.clip(np.vstack([np.hstack([q.c, q.ao[:, None]]) for q in Q]), 0, 1)): body.append(A.astype('<f4').tobytes())
            for q in Q: body.append((q.t[:, ::-1] + base).astype('<i4').tobytes()); h['levels'].append(int(q.t.size)); base += len(q.p)
            head['surfaces'].append(h)
        span = float(max(hi - lo)); head['errors'] = [0.0, 0.010 + span * 0.006, 0.05 + span * 0.022]; head['info'] = {'reach': p.reach, 'shade': p.shade, 'size': [round(float(v), 2) for v in (*lo, *hi)], 'solid': p.solids, 'seats': p.seats, 'tris': [g.tris() for g in L]}
        if p.spots: head['info']['spots'] = p.spots
        if p.posts: head['info']['posts'] = p.posts
        j = json.dumps(head).encode(); open(os.path.join(RAW, p.name + '.bin'), 'wb').write(len(j).to_bytes(4, 'little') + j + b''.join(body)); print('PIECE %-18s %s triangles, %d solid, %d seats, %.1f x %.1f x %.1f' % (p.name, [g.tris() for g in L], len(p.solids), len(p.seats), *(hi - lo)), flush=True)


ALL = {}
def piece(reach=95, shade=60, name=None, **k):
    """Before a function that builds a piece: its name is the piece's."""
    def w(f):
        def go():
            with Piece(name or f.__name__, reach, shade, **k) as p: f(p)
        go.f = f; ALL[name or f.__name__] = go; return f
    return w
def wanted():
    """Names after --, or none: then all of them."""
    return sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
def make(all_=None):
    """all_: name -> function that builds it. One that fails does not stop the others."""
    import traceback
    only = wanted(); all_ = ALL if all_ is None else all_
    for n, f in all_.items():
        if only and not any(n == o or o.endswith('*') and n.startswith(o[:-1]) for o in only): continue
        try: f()
        except Exception: print('PIECE FAILED %s\n%s' % (n, traceback.format_exc()[-900:]), flush=True)
