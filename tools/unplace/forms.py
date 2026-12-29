"""The sculptor's bench for The Unplace. A form is a function that says how far away its skin is (less than nothing: inside). Forms melt into each other like clay, get wrinkles pressed into them, and are then cast:
only the thin layer around the skin is worked out, on as many cores as there are, and OpenVDB makes a mesh of it. Everything is in metres, y up, +z is where a face looks.
Runs in Blender's own Python, which brings numpy and openvdb: Blender -b --factory-startup -P script.py"""
import math, multiprocessing, os, time
import numpy as np

F = np.float32
CORES = 8


def V(*a): return np.array(a, F)
def length(p): return np.sqrt(np.einsum('ij,ij->i', p, p))
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t


# ---- clay ----------------------------------------------------------------------------------------------------------------------
def both(a, b, k=0.0):
    """Two forms as one; k is how far away they begin to melt into each other."""
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * h * k / 6
def cut(a, b, k=0.0):
    """a without b."""
    if k <= 0: return np.maximum(a, -b)
    h = np.maximum(k - np.abs(a + b), 0) / k; return np.maximum(a, -b) + h * h * h * k / 6
def inside(a, b, k=0.0): return cut(a, -b, k)
def many(k, *d):
    r = d[0]
    for q in d[1:]: r = both(r, q, k)
    return r


def ball(p, at, r): return length(p - V(*at)) - F(r)
def egg(p, at, r, turn=None):
    """An ellipsoid; near enough to a real distance."""
    q = p - V(*at); q = q if turn is None else q @ turn; r = V(*r); a = length(q / r); b = length(q / (r * r)); return a * (a - 1) / np.maximum(b, 1e-6)
def rod(p, a, b, ra, rb=None):
    """A round stick, thicker at one end if one likes."""
    a, b = V(*a), V(*b); d = b - a; t = np.clip(((p - a) @ d) / max(float(d @ d), 1e-9), 0, 1); return length(p - a - t[:, None] * d) - (F(ra) if rb is None else ra + (rb - ra) * t)
def box(p, at, half, r=0.0, turn=None):
    q = p - V(*at); q = q if turn is None else q @ turn; q = np.abs(q) - (V(*half) - F(r)); return length(np.maximum(q, 0)) + np.minimum(q.max(1), 0) - F(r)
def ring(p, at, R, r, axis=1):
    q = p - V(*at); o = [i for i in range(3) if i != axis]; return np.hypot(np.hypot(q[:, o[0]], q[:, o[1]]) - F(R), q[:, axis]) - F(r)
def cone(p, at, r0, r1, h, r=0.0):
    """A stump from at upwards: r0 below, r1 on top."""
    q = p - V(*at); x = np.hypot(q[:, 0], q[:, 2]); y = q[:, 1]; t = np.clip(y / h, 0, 1); a = r0 + (r1 - r0) * t; s = math.cos(math.atan2(r0 - r1, h)); d = np.stack([(x - a) * s, np.abs(y - h / 2) - h / 2], 1) + F(r); return length(np.maximum(d, 0)) + np.minimum(d.max(1), 0) - F(r)


def curve(points, n=24):
    """A smooth line through these places (and whatever else is in the columns, such as how thick it is)."""
    q = np.asarray(points, float); q = np.vstack([2 * q[0] - q[1], q, 2 * q[-1] - q[-2]]); out = []; m = len(q) - 3
    for i in range(m):
        t = np.linspace(0, 1, n, endpoint=i == m - 1)[:, None]; a, b, c, d = q[i:i + 4]; out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(out).astype(F)
def rope(p, line, n=12, more=False, reach=None):
    """A round thing along a smooth line; each place on it is x, y, z, thickness. reach: from this far away it is enough to know about how far it is."""
    c = curve(line, n)
    if reach is not None:
        lo, hi = c[:, :3].min(0) - c[:, 3].max(), c[:, :3].max(0) + c[:, 3].max(); far = length(np.maximum(np.maximum(lo - p, p - hi), 0)); near = np.flatnonzero(far < reach); best = np.maximum(far, F(reach)); along = np.zeros(len(p), F)
        if len(near): b, a = rope(p[near], line, n, True); best[near] = b; along[near] = a
        return (best, along) if more else best
    best = np.full(len(p), 1e9, F); along = np.zeros(len(p), F); m = len(c) - 1
    for i in range(m):
        a, b = c[i, :3], c[i + 1, :3]; d = b - a; w = p - a; t = np.clip((w @ d) / max(float(d @ d), 1e-12), 0, 1); e = length(w - t[:, None] * d) - (c[i, 3] + (c[i + 1, 3] - c[i, 3]) * t); q = e < best; best = np.where(q, e, best); along = np.where(q, (i + t) / m, along)
    return (best, along) if more else best


def turned(yaw=0.0, pitch=0.0, roll=0.0):
    """Rows are the axes of the thing, so that p @ turned() is p in its own space."""
    a, b, c = (math.radians(v) for v in (yaw, pitch, roll)); ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
    return (np.array([[ca, 0, sa], [0, 1, 0], [-sa, 0, ca]]) @ np.array([[1, 0, 0], [0, cb, -sb], [0, sb, cb]]) @ np.array([[cc, -sc, 0], [sc, cc, 0], [0, 0, 1]])).astype(F)


# ---- grain ---------------------------------------------------------------------------------------------------------------------
_r = np.random.default_rng(1979); _perm = _r.permutation(256).astype(np.int32); _perm = np.concatenate([_perm, _perm, _perm]); _g = _r.normal(size=(256, 3)); _g = (_g / np.linalg.norm(_g, axis=1, keepdims=True)).astype(F)


def noise(p, size=1.0, seed=0):
    """Smooth hills and hollows, about -1..1, `size` metres from one to the next."""
    q = p * F(1.0 / size) + F(seed * 17.31); i = np.floor(q); f = (q - i).astype(F); i = i.astype(np.int32) & 255; u = f * f * f * (f * (f * 6 - 15) + 10); r = 0.0
    a = _perm[i[:, 0]]; b = _perm[i[:, 0] + 1]
    for dx, h in ((0, a), (1, b)):
        wx = u[:, 0] if dx else 1 - u[:, 0]
        for dy in (0, 1):
            wy = wx * (u[:, 1] if dy else 1 - u[:, 1]); h2 = _perm[h + i[:, 1] + dy]
            for dz in (0, 1):
                g = _g[_perm[h2 + i[:, 2] + dz] & 255]; r = r + wy * (u[:, 2] if dz else 1 - u[:, 2]) * (g[:, 0] * (f[:, 0] - dx) + g[:, 1] * (f[:, 1] - dy) + g[:, 2] * (f[:, 2] - dz))
    return (r * F(1.7)).astype(F)
def fbm(p, size=1.0, octaves=4, seed=0, keep=0.5):
    r = 0.0; a = 1.0; t = 0.0
    for o in range(octaves): r = r + noise(p, size / 2 ** o, seed + o * 3) * F(a); t += a; a *= keep
    return r / F(t)
def ridges(p, size=1.0, octaves=3, seed=0):
    """Thin raised lines that wander about, 0..1: veins and wrinkles."""
    r = 0.0; a = 1.0; t = 0.0
    for o in range(octaves): r = r + (1 - np.abs(noise(p, size / 2 ** o, seed + o * 5))) ** 4 * F(a); t += a; a *= 0.5
    return r / F(t)
def bent(p, size, much, seed=0): return p + np.stack([noise(p, size, seed + 31), noise(p, size, seed + 47), noise(p, size, seed + 59)], 1) * F(much)


# ---- casting ---------------------------------------------------------------------------------------------------------------------
_job = None
def _go(q): return _job(q)
def _pool(job, parts):
    """Real workers, each with a copy of the bench. Threads would only wait for each other. Has to happen before anything is drawn."""
    global _job
    if len(parts) < 2: return [job(q) for q in parts]
    _job = job
    with multiprocessing.get_context('fork').Pool(min(CORES, len(parts))) as pool: return pool.map(_go, parts, chunksize=1)


def evaluate(f, p, step=60_000):
    parts = [p[i:i + step] for i in range(0, len(p), step)]; return np.concatenate(_pool(lambda q: f(q).astype(F), parts)) if parts else np.zeros(0, F)


def cast(f, lo, hi, h, steep=1.5, flat=0.011, say='', polish=2):
    """The mesh of a form: places, triangles, normals. h: the size of the clay's grain. steep: how much faster than one metre a metre the form may change. flat: how much OpenVDB may save where nothing happens."""
    import openvdb as vdb
    t0 = time.time(); N = 16; lo = np.floor(np.asarray(lo, float) / h / N).astype(int); hi = np.ceil(np.asarray(hi, float) / h / N).astype(int); g = np.stack(np.meshgrid(*[np.arange(a, b) for a, b in zip(lo, hi)], indexing='ij'), -1).reshape(-1, 3)
    mid = evaluate(f, ((g + 0.5) * N * h).astype(F)); half = N * h * 0.5 * math.sqrt(3) * steep + 2 * h; near = np.abs(mid) < half; todo = g[near]; bg = 3.0 * h; grid = vdb.FloatGrid(float(bg))
    o = np.stack(np.meshgrid(*[np.arange(N)] * 3, indexing='ij'), -1).reshape(-1, 3)
    for b in g[(mid < 0) & ~near]: a = b * N; grid.fill(tuple(int(v) for v in a), tuple(int(v) for v in a + N - 1), -float(bg), False)
    def job(q): return np.clip(f(((q[:, None] * N + o[None]).reshape(-1, 3) * h).astype(F)), -bg, bg).reshape(len(q), N, N, N).astype(F)
    parts = [todo[i:i + 32] for i in range(0, len(todo), 32)]
    for q, a in zip(parts, _pool(job, parts)):
        for b, d in zip(q, a): grid.copyFromArray(d, ijk=tuple(int(v) for v in b * N))
    grid.transform = vdb.createLinearTransform(voxelSize=h); p, t, q = grid.convertToPolygons(isovalue=0.0, adaptivity=flat); p = np.asarray(p, F); q = np.asarray(q, np.int64).reshape(-1, 4); t = np.asarray(t, np.int64).reshape(-1, 3)
    t = np.vstack([t, q[:, [0, 1, 2]], q[:, [0, 2, 3]]]) if len(q) else t
    for _ in range(polish):
        n, d = gradient(f, p, h * 0.5, True); p = p - n * np.clip(d / np.maximum(length(n), 0.35)[:, None][:, 0] / np.maximum(length(n), 1e-6), -h * 0.7, h * 0.7)[:, None]
    n = gradient(f, p, h * 0.45); n /= np.maximum(length(n), 1e-9)[:, None]
    a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]; w = np.cross(b - a, c - a); m = n[t[:, 0]] + n[t[:, 1]] + n[t[:, 2]]
    if np.einsum('ij,ij->i', w, m).sum() < 0: t = t[:, ::-1]
    if say: print(f'{say}: {len(p)} corners, {len(t)} triangles, {time.time() - t0:.1f} s', flush=True)
    return p, t, n.astype(F)


def gradient(f, p, e, middle=False):
    """Which way out is, by looking a little to four sides."""
    k = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1]], F); m = len(p); s = evaluate(f, np.concatenate([p + k[i] * F(e) for i in range(4)])).reshape(4, m); n = sum(k[i][None] * s[i][:, None] for i in range(4)) / F(4 * e)
    return (n, sum(s) / 4) if middle else n


def shade(f, p, n, reach, steps=5):
    """How open to the sky each corner is: how far one gets straight out before something else is near. 0..1."""
    r = np.zeros(len(p), F); w = 1.0; t = 0.0
    d = [reach * (i / steps) ** 1.4 for i in range(1, steps + 1)]; k = len(p); all_ = evaluate(f, np.concatenate([p + n * F(e) for e in d]))
    for i, e in enumerate(d): r += F(w) * np.clip(1 - all_[i * k:(i + 1) * k] / F(e), 0, 1); t += w; w *= 0.72
    return np.clip(1 - r / F(t), 0, 1)
def hollow(f, p, n, size):
    """Where the skin is folded in (above nothing) or sticks out (below)."""
    return np.clip((evaluate(f, p + n * F(size)) - F(size)) / F(size), -1, 1) * F(-1)


def joined(*parts):
    """Several casts as one: (p, t, n, more...) each; whatever else there is per corner is stacked as well."""
    k = 0; T = []
    for q in parts: T.append(q[1] + k); k += len(q[0])
    return tuple(np.vstack(T) if i == 1 else np.concatenate([q[i] for q in parts]) for i in range(len(parts[0])))
