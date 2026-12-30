"""Hair in single locks. Each one is a long flat pebble that starts on the skull, is combed along it and ends in a point (or goes round and round, if it is a ringlet). All locks share one picture of strands: root at the top, tip at the bottom,
four different ones underneath each other; round the lock it repeats. The scalp under them is painted in the colour of the hair (friends.py), so that no skin shines through."""
from kit import *
from boy import EY

MID = V(0, EY + 0.05, -0.01)


def strands(tones, size=(512, 2048), seed=3, count=26, shine=((0.30, 0.10, 0.8),), wave=0.012, fine=1.0, gaps=0.85):
    """tones: colours of the gaps, the shadow, the hair and its light. shine: (where along the lock, how wide, how strong). count: how many partings; each wanders, opens and closes again on its way. fine: how much one sees of the single hairs. -> colour (light), surface, bumps"""
    w, h = size; rng = np.random.default_rng(seed); C = np.zeros((h, w, 3), F); S = np.zeros((h, w, 3), F); H = np.zeros((h, w), F); T = [ink(t) for t in tones]; band = h // 4
    def streaks(n, m, x, W, soft=True):
        """Noise that is drawn out along the hair: n streaks side by side, m values along each."""
        g = rng.uniform(-1, 1, (m + 1, n)).astype(F); a = x * n; i = np.floor(a).astype(int); f = (a - i).astype(F); f = f * f * (3 - 2 * f) if soft else (f > 0.5).astype(F); b = np.clip(W * m, 0, m - 1e-4); j = b.astype(int); e = (b - j).astype(F); e = e * e * (3 - 2 * e); q = lambda k: g[j, k % n] * (1 - e) + g[j + 1, k % n] * e; return q(i) * (1 - f) + q(i + 1) * f
    for b in range(4):
        v = (np.arange(band) + 0.5) / band; u = (np.arange(w) + 0.5) / w; U, W = np.meshgrid(u, v); shift = sum(wave * rng.uniform(0.4, 1.0) * np.sin(W * 2 * np.pi * k + rng.uniform(0, 6.3)) for k in (0.5, 1.0, 1.7)); x = (U + shift) % 1.0; gap = np.zeros_like(x, F)
        for j in range(count):
            at = (j + rng.uniform(-0.4, 0.4)) / count + rng.uniform(0.2, 0.9) * wave * np.sin(W * 2 * np.pi * rng.uniform(0.3, 0.9) + rng.uniform(0, 6.3)); from_, to = rng.uniform(-0.5, 0.45), rng.uniform(0.45, 1.5); on = ss(from_, from_ + 0.25, W) * ss(to, to - 0.30, W); d = np.abs((x - at + 0.5) % 1.0 - 0.5); wide = rng.uniform(0.0035, 0.0085) * (0.5 + 0.5 * on); gap = np.maximum(gap, (on * rng.uniform(0.45, 1.0) * np.exp(-(d / wide) ** 2)).astype(F))
        broad, mid, thin = streaks(11, 2, x, W), streaks(47, 3, x, W), streaks(150, 4, x, W); side = np.abs(np.cos(np.pi * 2 * U)) ** 6; tone = 0.52 + 0.20 * broad + (0.17 * mid + 0.11 * thin) * fine; col = T[1] + (T[2] - T[1]) * ss(0.20, 0.80, tone)[..., None]; col = col * (1 + 0.10 * fine * thin)[..., None]
        light = np.zeros_like(x, F)
        for at, wd, k in shine: a, l = streaks(38, 1, x, W * 0), streaks(38, 1, (x + 0.37) % 1, W * 0); light = np.maximum(light, k * np.exp(-((W - at - a * wd * 0.8) / (wd * (0.85 + 0.55 * l))) ** 2) * ss(-0.75, 0.35, mid + 0.5 * thin + 0.25))
        col = col + (T[3] - col) * np.clip(light, 0, 1)[..., None]; col = col + (T[0] - col) * np.clip(gap * gaps + side * 0.35, 0, 0.95)[..., None]; col = col * (0.72 + 0.28 * ss(0.0, 0.16, W))[..., None]; k = slice(b * band, (b + 1) * band); C[k] = col; H[k] = 0.35 * broad + (0.22 * mid + 0.13 * thin) * fine - 0.75 * gap; S[k] = np.stack([1 - 0.55 * gap, 0.46 - 0.08 * light + 0.25 * gap - 0.05 * mid, np.zeros_like(gap)], -1)
    d = 14.0; gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * 0.5 * d * w / 512; gy = np.zeros_like(gx); gy[1:-1] = (H[2:] - H[:-2]) * 0.5 * d; n = np.stack([-gx, gy, np.ones_like(gx) * 5.0], -1); return C, S, (n / np.linalg.norm(n, axis=-1, keepdims=True)).astype(F)


def lock(line, up, wide, thick, sides=8, turns=1.0, band=0, tip=True):
    """One lock along a line. up: which way its flat side looks at each place. -> p, t, n, uv"""
    c = np.asarray(line, float); m = len(c); d = np.gradient(c, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]; u = np.asarray(up, float); s = np.cross(u, d); s /= np.maximum(np.linalg.norm(s, axis=1), 1e-9)[:, None]; u = np.cross(d, s); a = np.linspace(0, 2 * np.pi, sides + 1); w = np.broadcast_to(np.asarray(wide, float), (m,))[:, None]; h = np.broadcast_to(np.asarray(thick, float), (m,))[:, None]; ca, sa = np.cos(a)[None], np.sin(a)[None]
    p = c[:, None] + s[:, None] * (ca * w)[..., None] + u[:, None] * (sa * h)[..., None]; g = s[:, None] * (ca * h)[..., None] + u[:, None] * (sa * w)[..., None]; slope = np.gradient(w[:, 0]) / np.maximum(np.linalg.norm(np.gradient(c, axis=0), axis=1), 1e-6); g = g / np.maximum(np.linalg.norm(g, axis=-1), 1e-9)[..., None] - d[:, None] * np.clip(slope, -0.8, 0.8)[:, None, None]; n = g / np.maximum(np.linalg.norm(g, axis=-1), 1e-9)[..., None]
    k = sides + 1; i = (np.arange(m - 1)[:, None] * k + np.arange(sides)[None]).ravel(); t = np.vstack([np.stack([i, i + 1, i + k], 1), np.stack([i + 1, i + k + 1, i + k], 1)]); far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]; v = far / max(far[-1], 1e-9); uv = np.stack([np.tile(a / (2 * np.pi) * turns, m), (np.repeat(v, k) * 0.94 + 0.03 + band) / 4], 1); p = p.reshape(-1, 3); q = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]); n = n.reshape(-1, 3)
    if np.einsum('ij,ij->i', q, n[t[:, 0]]).sum() < 0: t = t[:, ::-1]
    return p.astype(F), t, n.astype(F), uv.astype(F)


class Wig:
    """All the hair of one head. grows: (degrees from the front, lowest height over the eyes) of the hairline."""
    def __init__(s, head, grows, seed=1): s.head = head; s.grows = np.array(grows, float); s.rng = np.random.default_rng(seed); s.locks = []; s.tints = []; s.base = head.skull; s.inner = [head.skull]		# what the hair lies on; what nobody can look into
    def over_line(s, p):
        """How far over the hairline a place is, in metres."""
        a = np.degrees(np.abs(np.arctan2(p[:, 0], p[:, 2] + 0.01))); return p[:, 1] - F(EY) - np.interp(a, s.grows[:, 0], s.grows[:, 1]).astype(F)
    def up(s, p): g = gradient(s.base, p.astype(F), 0.004); return g / np.maximum(length(g), 1e-6)[:, None]
    def settle(s, p, h):
        """On to the skull, and h over it."""
        p = p.astype(F)
        for _ in range(4): p = p - s.up(p) * (s.base(p) - np.asarray(h, F))[:, None]
        return p
    def from_mid(s, az, el):
        """Where a line from the middle of the head comes out: degrees round from the front to his left, degrees up."""
        a, e = np.radians(az), np.radians(el); return s.settle(MID + 0.17 * np.stack([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)], -1).reshape(-1, 3).astype(F), 0.0)
    def comb(s, roots, flow, long_, height, steps=12, bend=0.0):
        """Many locks at once: roots (n, 3); flow(p, up) -> which way it is combed there; long_ (n); height(t) -> over the skull, for each lock; bend (n): degrees it turns to its left on the way. -> lines (n, steps, 3), ups"""
        n = len(roots); long_ = np.broadcast_to(np.asarray(long_, float), (n,)); bend = np.radians(np.broadcast_to(np.asarray(bend, float), (n,))); p = s.settle(roots, height(0.0)); P, U = [p], [s.up(p)]
        for i in range(1, steps):
            u = U[-1]; d = flow(p, u); d = d - u * np.einsum('ij,ij->i', d, u)[:, None]; d /= np.maximum(length(d), 1e-6)[:, None]; a = (bend * (i / steps))[:, None]; d = d * np.cos(a) + np.cross(u, d) * np.sin(a); p = s.settle((p + d * (long_ / (steps - 1))[:, None]).astype(F), height(i / (steps - 1))); P.append(p); U.append(s.up(p))
        return np.stack(P, 1), np.stack(U, 1)
    def drawn(s, points, lift=0.02, steps=30, close=0.0):
        """A lock drawn by hand from the front: (x, y from the eyes[, how much higher]). It lies on whatever is there. -> line, ups"""
        q = np.array([(*k, 0.0)[:3] for k in points], float); c = curve([tuple(k) for k in q], 12).astype(float); far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c[:, :2], axis=0), axis=1))]; c = np.stack([np.interp(np.linspace(0, far[-1], steps), far, c[:, i]) for i in range(3)], 1); z = np.full(steps, 0.34, F); h = (lift + c[:, 2]).astype(F)
        for _ in range(60): z = z - np.clip(s.base(np.stack([c[:, 0].astype(F), c[:, 1].astype(F) + F(EY), z], 1)) - h, -0.02, 0.02) * F(0.8)
        z = np.convolve(np.pad(z, 3, mode='edge'), np.ones(7) / 7, 'valid'); p = np.stack([c[:, 0], c[:, 1] + EY, np.maximum(z, close)], 1); return p[None], s.up(p.astype(F))[None]
    def add(s, lines, ups, wide, thick, tint=1.0, sides=8, twist=0.0, shape=None, band=None):
        """shape(t): how wide along the lock (1 = wide)."""
        shape = shape or (lambda t: (0.55 + 0.45 * ss(0, 0.28, t)) * np.sqrt(np.clip(1 - t ** 2.6, 0, 1))); m = lines.shape[1]; t = np.linspace(0, 1, m); n = len(lines); wide = np.broadcast_to(np.asarray(wide, float), (n,)); thick = np.broadcast_to(np.asarray(thick, float), (n,)); twist = np.broadcast_to(np.asarray(twist, float), (n,)); tint = np.broadcast_to(np.asarray(tint, float), (n,))
        for i in range(n):
            c, u = lines[i], ups[i]
            if twist[i]: d = np.gradient(c, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]; a = math.radians(twist[i]); u = u * math.cos(a) + np.cross(d, u) * math.sin(a)
            q = shape(t); s.locks.append(lock(c, u, np.maximum(wide[i] * q, 0.0002), np.maximum(thick[i] * np.sqrt(np.maximum(q, 0)) * (0.35 + 0.65 * q), 0.0002), sides, band=int(s.rng.integers(4)) if band is None else band)); s.tints.append(tint[i])
    def mesh(s, world=None, dark=0.45, reach=0.030):
        """All locks as one. The deeper one lies under the others, the darker it is. The undersides of locks that lie on others are left out: nobody can ever see them."""
        k = 0; P, T, N, Q, C = [], [], [], [], []
        for (p, t, n, uv), c in zip(s.locks, s.tints): P.append(p); T.append(t + k); N.append(n); Q.append(uv); C.append(np.full(len(p), c)); k += len(p)
        p, t, n, uv, c = np.vstack(P), np.vstack(T), np.vstack(N), np.vstack(Q), np.concatenate(C); o = crowd(p, n, reach); c = c * (dark + (1 - dark) * o); r = p - MID; r = r / np.maximum(length(r), 1e-6)[:, None]; k = len(t); deep = np.min([f((p + n * F(0.012)).astype(F)) for f in s.inner], 0); hid = (np.einsum('ij,ij->i', n, r) < -0.10) & ((o < 0.45) | (deep < 0.001) & (s.over_line(p) > 0.055)) | (s.head.skull(p) < -0.002); t = t[~hid[t].all(1)]; use, inv = np.unique(t, return_inverse=True); t = inv.reshape(-1, 3); p, n, uv, c, o = p[use], n[use], uv[use], c[use], o[use]; print(f'  hair: {len(s.locks)} locks, {k} -> {len(t)} triangles', flush=True); return p, t, n, uv, np.repeat(np.clip(c, 0, 1.6)[:, None], 3, 1).astype(F), o


def ringlets(lines, ups, radius, pitch, phase, hook=8, turn=270, tight=0.020, ramp=0.25, sign=None):
    """Winds each line round itself, like a ribbon round a pencil, and curls its end up. -> lines, ups (away from the pencil)"""
    n, m, _ = lines.shape; f = lambda a: np.broadcast_to(np.asarray(a, float), (n,))[:, None]; unit = lambda a: a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9); d = unit(np.gradient(lines, axis=1)); far = np.concatenate([np.zeros((n, 1)), np.cumsum(np.linalg.norm(np.diff(lines, axis=1), axis=2), 1)], 1); s = unit(np.cross(ups, d)); u = np.cross(d, s); sign = f(1.0 if sign is None else sign); a = f(phase) + sign * 2 * np.pi * far / f(pitch); t = np.linspace(0, 1, m)[None]
    r = np.cos(a)[..., None] * u + np.sin(a)[..., None] * s; p = lines + (f(radius) * ss(0, ramp, t))[..., None] * r; P, U = [p], [r]; q = p[:, -1]; d = unit(p[:, -1] - p[:, -2]); r = unit(r[:, -1] - d * np.einsum('ij,ij->i', d, r[:, -1])[:, None]); w = np.radians(f(turn)) / max(hook, 1); c, z = np.cos(w), np.sin(w)
    for j in range(hook): d2 = d * c - r * z; r = r * c + d * z; q = q + (d + d2) * 0.5 * f(tight) * (1 - 0.55 * j / hook) * w; d = d2; P.append(q[:, None]); U.append(r[:, None])
    return np.concatenate(P, 1), np.concatenate(U, 1)


def crowd(p, n, reach, cell=0.010):
    """How free each corner is of others outside of it, 0..1, by counting corners in a coarse grid along the way out."""
    lo = p.min(0) - 0.05; g = np.floor((p - lo) / cell).astype(int); size = g.max(0) + 12; full = np.zeros(size, F); np.add.at(full, tuple(g.T), 1.0); full = np.minimum(full / max(np.percentile(full[full > 0], 60), 1), 1.0); o = np.zeros(len(p), F); w = 0.0
    for i, d in enumerate((0.010, 0.018, 0.028, 0.040)):
        k = np.clip(np.floor((p + n * d - lo) / cell).astype(int), 0, size - 1); out = p + n * d; a = 1.0 / (1 + i * 0.6); o += a * full[tuple(k.T)]; w += a
    return np.clip(1.15 - 1.05 * o / w, 0, 1)
