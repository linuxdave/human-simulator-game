"""What moves in a friend's face: eyes, lids with their black lashes, brows, teeth and tongue, and where everything goes when he blinks, talks or is surprised."""
from kit import *
from boy import EY, Head, Grin


def ribbon(line, wide, thick, up, sides=10, ends=True):
    """A long flat pebble along a line: line (m, 3); half width and half thickness at each place; up: which way its flat side looks. -> p, t, n, (across, along)"""
    c = np.asarray(line, float); m = len(c); d = np.gradient(c, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]; u = np.asarray(up, float); u = np.broadcast_to(u, c.shape); s = np.cross(u, d); s /= np.maximum(np.linalg.norm(s, axis=1), 1e-9)[:, None]; u = np.cross(d, s); a = np.linspace(0, 2 * np.pi, sides, endpoint=False); w, h = np.asarray(wide, float)[:, None], np.asarray(thick, float)[:, None]; w = np.broadcast_to(w, (m, 1)); h = np.broadcast_to(h, (m, 1))
    p = c[:, None] + s[:, None] * (np.cos(a)[None] * w)[..., None] + u[:, None] * (np.sin(a)[None] * h)[..., None]; i = np.arange(m - 1)[:, None] * sides + np.arange(sides)[None]; j = np.arange(m - 1)[:, None] * sides + (np.arange(sides)[None] + 1) % sides; t = np.vstack([np.stack([i, i + sides, j], -1).reshape(-1, 3), np.stack([j, i + sides, j + sides], -1).reshape(-1, 3)]); p = p.reshape(-1, 3); k = len(p); p = np.vstack([p, c[0] - d[0] * w[0], c[-1] + d[-1] * w[-1]]); r = np.arange(sides); t = np.vstack([t, np.stack([r, (r + 1) % sides, np.full(sides, k)], 1), np.stack([(r + 1) % sides + k - sides, r + k - sides, np.full(sides, k + 1)], 1)])
    q = np.vstack([np.stack([np.tile(np.cos(a), m), np.repeat(np.linspace(0, 1, m), sides)], 1), [[0, 0], [0, 1]]]); n = normals(p.astype(F), t)
    if np.einsum('ij,ij->i', n[:k], p[:k] - np.repeat(c, sides, 0)).sum() < 0: t = t[:, ::-1]; n = -n
    return p.astype(F), t, n, q.astype(F)


class Eye:
    """side: -1 his right eye, 1 his left. at: where, from the middle between the eyes. upper, lower: the edge of the opening from the nose outwards, as (outwards, up) in units of half its width. look: where the iris is in the picture, same units."""
    UPPER = [(-1.0, -0.42), (-0.93, 0.05), (-0.66, 0.46), (-0.22, 0.68), (0.28, 0.70), (0.72, 0.48), (0.97, 0.05), (1.0, -0.22)]; LOWER = [(-1.0, -0.42), (-0.55, -0.60), (0.0, -0.64), (0.55, -0.58), (0.86, -0.42), (1.0, -0.22)]
    def __init__(s, head, side, at=(0.090, 0.0), half=0.054, upper=None, lower=None, look=(-0.18, 0.0), turn=23, iris=0.60, lash=1.45, R=0.112):
        s.head = head; s.side = side; s.half = half; s.up = np.array(upper or s.UPPER, float); s.low = np.array(lower or s.LOWER, float); s.look = look; s.iris = iris; s.lash = lash; s.R = R; a = math.radians(turn * side); b = math.radians(3); s.w = V(math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)); s.v = V(0, 1, 0) - s.w * s.w[1]; s.v /= F(np.linalg.norm(s.v)); s.u = np.cross(s.v, s.w).astype(F) * F(side); z = float(head.front([at[0] * side], [at[1]])[0]); s.c = V(at[0] * side, EY + at[1], z + 0.0015); s.o = s.c - s.w * F(R)
        s.U = curve(s.up * half, 8).astype(float); s.L = curve(s.low * half, 8).astype(float); s.edge = np.vstack([s.U, s.L[::-1][1:-1]])
    def flat(s, p): q = p - s.c; return q @ s.u, q @ s.v, q @ s.w
    def at(s, u, v, lift=0.0):
        """The place on the eyeball under (outwards, up), lift metres over it."""
        u, v = np.asarray(u, float), np.asarray(v, float); r = s.R + lift; k = np.sqrt(np.maximum(r * r - u * u - v * v, 1e-9)); return (np.asarray(s.o, float) + u[..., None] * s.u + v[..., None] * s.v + k[..., None] * s.w).astype(F)
    def skin(s, u, v):
        """How high the skin is there, over the plane through the eye."""
        w = np.full(len(u), 0.03, F); a = (s.c + np.asarray(u, F)[:, None] * s.u + np.asarray(v, F)[:, None] * s.v).astype(F)
        for _ in range(30): w = w - np.clip(s.head.skull(a + w[:, None] * s.w), -0.02, 0.02) * F(0.9)
        return w
    def far(s, u, v): return sharp(u, v, s.edge)
    def socket(s, p, d):
        """Makes room for the eye in the head, with a soft rim."""
        u, v, w = s.flat(p); n = np.flatnonzero((np.abs(u) < s.half + 0.03) & (np.abs(v) < s.half + 0.03) & (w > -0.07) & (w < 0.06))
        if len(n) == 0: return d
        f = s.far(u[n], v[n]); d = d.copy(); e = d[n] - F(0.0022) * np.exp(-(np.maximum(f - 0.001, 0) / 0.006) ** 2); d[n] = cut(e, np.maximum(f, F(-0.045) - w[n]), 0.0030); return d
    def ball(s, n=40):
        """The eyeball: only what one sees of it, with a flat map of itself."""
        g = np.linspace(-1.16, 1.16, n) * s.half; u, v = np.meshgrid(g, g); k = 1 - 0.05 * 0; p = s.at(u.ravel(), v.ravel()); i = np.arange(n * n).reshape(n, n); a, b, c, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(); t = np.vstack([np.stack([a, b, d], 1), np.stack([a, d, c], 1)]); q = np.stack([u.ravel(), v.ravel()], 1); inside_ = s.far(q[:, 0].astype(F), q[:, 1].astype(F)) < 0.010; t = t[inside_[t].any(1)]; use, inv = np.unique(t, return_inverse=True); t = inv.reshape(-1, 3); p = p[use]; q = q[use]; nn = (p - s.o) / F(s.R)
        if s.side < 0: t = t[:, ::-1]
        return p, t, nn.astype(F), np.stack([(q[:, 0] - s.look[0] * s.half) / s.half * 0.38 + 0.5, 0.5 - (q[:, 1] - s.look[1] * s.half) / s.half * 0.38], 1).astype(F)
    def lids(s, shut=(0.0, 1.0), n=26, m=9):
        """Upper lid with lashes, lower lid. Each: mesh and its places when the eye is half and quite shut, and when he screws it up."""
        x = np.linspace(0, 1, n); e = np.abs(np.linspace(-1, 1, n)); half = s.half; U = np.stack([np.interp(x, np.linspace(0, 1, len(s.U)), s.U[:, i]) for i in (0, 1)], 1); L = np.stack([np.interp(U[:, 0], s.L[:, 0], s.L[:, i]) for i in (0, 1)], 1); L[:, 0] = U[:, 0]; r = np.linspace(0, 1, m)
        def upper(k):		# k: 0 open, 1 shut
            rim = U + (L - U) * k; rim[:, 1] -= 0.0012 * k; top = U + np.array([0, 0.007]) * (1 - e[:, None] ** 4) + U * 0.05; q = top[None] + (rim[None] - top[None]) * r[:, None, None] + (np.array([0, 0.0012]) * (1 - k))[None, None]; lift = 0.0016 + 0.0022 * r[:, None] * np.ones(n)[None]; return s.at(q[..., 0], q[..., 1], lift).reshape(-1, 3)
        def lower(k):
            rim = L + (U - L) * k; low = L - np.array([0, 0.007]) * (1 - e[:, None] ** 4) + L * 0.05; q = low[None] + (rim[None] - low[None]) * r[:, None, None] - (np.array([0, 0.0012]) * (1 - min(k * 8, 1)))[None, None]; lift = 0.0010 + 0.0016 * r[:, None] * np.ones(n)[None]; return s.at(q[..., 0], q[..., 1], lift).reshape(-1, 3)
        def lashes(k):
            rim = U + (L - U) * k; rim[:, 1] -= 0.0012 * k; g = np.gradient(rim, axis=0); g /= np.maximum(np.linalg.norm(g, axis=1), 1e-9)[:, None]; nrm = np.stack([-g[:, 1], g[:, 0]], 1); w = s.lash * half * (0.028 + 0.072 * np.sin(np.pi * np.clip(x * 0.93 + 0.05, 0, 1)) ** 0.8 + 0.020 * ss(0.55, 0.95, x)); w = w * ss(-0.02, 0.12, x) * (1 - 0.75 * ss(0.93, 1.0, x)); line = rim + nrm * (w * (0.80 - 0.5 * k))[:, None]; tip = line[-1] + np.array([half * 0.05, half * 0.03 * (1 - 2 * k)]); line = np.vstack([line, tip]); w = np.append(w, half * 0.012); lift = np.append(0.0030 + 0.0030 * np.sin(np.pi * x) ** 0.5 * (1 - 0.35 * k), 0.0030); q = s.at(line[:, 0], line[:, 1], lift); high = s.skin(line[:, 0], line[:, 1]) + F(0.0016) - (q - s.c) @ s.w; q = q + (np.maximum(high, 0) * F(max(1 - k * 1.6, 0)))[:, None] * s.w; return ribbon(q, w, np.maximum(w * 0.42, 0.0011), s.w, 8)
        i = np.arange(n * m).reshape(m, n); a, b, c, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(); t = np.vstack([np.stack([a, c, b], 1), np.stack([b, c, d], 1)]); out = []
        for fn, half_, full, tight in ((upper, 0.5, 1.0, 0.36), (lower, 0.0, 0.0, 0.26)):
            p = fn(0.0); q = t if np.einsum('ij,j->', normals(fn(0.9), t), s.w) > 0 else t[:, ::-1]; out.append((p, q, normals(fn(0.5), q), dict(half=fn(half_), blink=fn(full), squint=fn(tight))))
        p, t, n_, q = lashes(0.0); out.append((p, t, n_, dict(half=lashes(0.5)[0], blink=lashes(1.0)[0], squint=lashes(0.36)[0]))); return out


def eyes_picture(size=512, brown=('#1c0a04', '#6a3208', '#c87a18'), white='#f4f2f4', pupil=0.40):
    """One picture for both eyes: white, a shade under the lid, the iris with its rays, the pupil and two lights in it. 0.38 of the picture is half an eye."""
    y, x = np.mgrid[0:size, 0:size].astype(F); u = ((x + 0.5) / size - 0.5) / 0.38; v = (0.5 - (y + 0.5) / size) / 0.38; r = np.hypot(u, v); a = np.arctan2(v, u); f = 2.0 / (size * 0.38); R = 0.60; dark, mid, light = [ink(c) for c in brown]; c = np.broadcast_to(ink(white), (size, size, 3)).copy()
    def on(c, new, m): return c * (1 - m[..., None]) + np.asarray(new, F) * m[..., None]
    c = on(c, ink('#c9bfd6'), 0.55 * ss(0.10, 0.75, v)); c = on(c, ink('#e7b8a8'), 0.30 * ss(1.0, 1.5, r)); g = ss(0.42, -0.50, v / R + 0.10 * np.sin(a * 3)); iris = dark + (mid - dark) * ss(0.10, 0.55, g)[..., None]; rng = np.random.default_rng(5); ray = sum(np.sin(a * k + rng.uniform(0, 6.3)) for k in (11, 17, 23, 31, 43)) / 5; iris = iris + (light - iris) * (np.clip(ss(0.52, 1.0, g) * (0.75 + 0.45 * ray), 0, 1) * ss(0.95, 0.75, r / R) * ss(0.40, 0.60, r / R))[..., None]; iris = iris * (0.86 + 0.16 * ray * ss(0.5, 0.8, r / R))[..., None]
    c = on(c, iris, ss(R + f, R - f, r)); c = on(c, ink('#120603'), ss(R + f, R - f, r) * ss(R - 0.085, R - 0.045, r)); c = on(c, ink('#060203'), ss(pupil + f, pupil - f, r)); c = on(c, ink('#0a0404'), ss(R + f, R - f, r) * ss(0.12, 0.50, v / R - 0.18) * 0.9)
    for q, w in (((-0.20, 0.235), 0.125), ((0.215, 0.12), 0.068)): c = on(c, (1, 1, 1), ss(w + f, w - f, np.hypot(u - q[0], v - q[1])))
    return c


class Brow:
    """A tapered band of hair on the forehead. line: (x, y, half width) from the nose outwards, in metres from the middle between the eyes (x always outwards)."""
    def __init__(s, head, side, line, thick=0.0042): s.head = head; s.side = side; s.line = np.array(line, float); s.thick = thick
    def mesh(s, moved=None, n=26):
        """moved(x, y) -> x, y: the brow somewhere else on the forehead."""
        c = curve(s.line, 10).astype(float); c = np.stack([np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(c)), c[:, i]) for i in range(3)], 1); w = c[:, 2]; x, y = c[:, 0], c[:, 1]
        if moved: x, y = moved(x, y)
        p, g = s.head.out(x * s.side, y); return ribbon(p + g * F(0.0012), w, np.minimum(w * 0.55, s.thick), g, 10)
    def piece(s, paint, up=(0.020, 0.012), down=(-0.010, -0.020)):
        """up, down: how far the inner and the outer end go."""
        p, t, n, q = s.mesh(); x0, x1 = s.line[0][0], s.line[-1][0]; go = lambda a, b, sx=0.0: (lambda x, y: (x + sx, y + a + (b - a) * np.clip((x - x0) / (x1 - x0), 0, 1))); z = dict(brow_up=s.mesh(go(*up))[0], brow_down=s.mesh(go(down[0], down[1] * 0.2, -0.006))[0]); return p, t, n, q, z


class Teeth:
    """A row of teeth that follows the curve of the face, a little behind the lips. y: (edge, gum) from the eyes; half: how far to the sides; upper: the edge looks down."""
    def __init__(s, head, y, half, upper=True, back=0.012, each=0.0155, arch=0.0, thick=0.0045): s.head = head; s.y = y; s.half = half; s.upper = upper; s.back = back; s.each = each; s.arch = arch; s.thick = thick
    def form(s, p):
        x = p[:, 0]; y = p[:, 1] - F(EY) - F(s.arch) * (x / F(s.half)) ** 2; d = np.abs(s.head.skull(p) + F(s.back)) - F(s.thick); k = (np.abs(x) / F(s.each)) % 1.0; gap = np.minimum(k, 1 - k) * F(s.each); lo, hi = min(s.y), max(s.y); e = F(0.0022) * np.exp(-gap / 0.0016); mid, half = F((lo + hi) / 2), F((hi - lo) / 2); d = d + F(0.0011) * np.exp(-(gap / 0.0011) ** 2); u = (k - F(0.5)) * 2; e = e + F(0.0048) * u ** 4 * ss(mid, lo if s.upper else hi, y) + F(0.0065) * (x / F(s.half)) ** 4; return inside(inside(np.maximum(d, -p[:, 2]), np.abs(y - mid) - half + e, 0.004), np.abs(x) - F(s.half), 0.006)


class Tongue:
    """Out of the mouth, over the lip and down. path: (y from the eyes, z, half width), from the inside to the tip, which is a half circle; lean: how far the tip is to his left."""
    def __init__(s, path, thick=0.0085, lean=0.0): s.path = np.array(path, float); s.thick = thick; s.lean = lean; c = s.path; s.line = [(a, b, 0.0) for a, b, _ in c]; s.long = float(np.linalg.norm(np.diff(c[:, :2], axis=0), axis=1).sum()); s.tip = float(c[-1, 2])		# the end is as round as the last half width
    def way(s, p): d, a = stroke(p[:, 1] - F(EY), p[:, 2], s.line, n=8); return d, a
    def pulled(s, p, much=0.38, slim=0.72, down=0.004):
        """The same tongue inside the mouth: everything slides back along its way."""
        d, a = s.way(p); c = curve(s.line, 12).astype(float)[:, :2]; far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]; far /= far[-1]; at = lambda k: np.stack([np.interp(k, far, c[:, 0]), np.interp(k, far, c[:, 1])], 1); go = lambda k: (lambda e: e / np.maximum(np.linalg.norm(e, axis=1), 1e-9)[:, None])(at(np.clip(k + 0.02, 0, 1)) - at(np.clip(k - 0.02, 0, 1))); b = a * much; q = np.stack([p[:, 1] - EY, p[:, 2]], 1) - at(a); e, g = go(a), go(b); along_, out = (q * e).sum(1), q[:, 0] * -e[:, 1] + q[:, 1] * e[:, 0]; new = at(b) + g * (along_ * slim)[:, None] + np.stack([-g[:, 1], g[:, 0]], 1) * (out * slim)[:, None]; x = (p[:, 0] - s.lean * a ** 2) * slim + s.lean * b ** 2; return np.stack([x, new[:, 0] + EY - down, new[:, 1]], 1).astype(F)
    def form(s, p):
        d, a = s.way(p); w = np.interp(a, np.linspace(0, 1, len(s.path)), s.path[:, 2]).astype(F); far = F(s.long) * (1 - a); w = np.minimum(w, np.sqrt(np.maximum(s.tip * s.tip - np.maximum(F(s.tip) - far, 0) ** 2, 1e-8))); x = np.abs(p[:, 0] - F(s.lean) * a ** 2); r = F(s.thick); e = np.hypot(np.maximum(x - (w - r), 0), d) - r * (0.75 + 0.25 * np.sqrt(np.clip(1 - (x / np.maximum(w, 1e-4)) ** 2, 0, 1))); return e + F(0.0030) * np.exp(-(x / 0.0035) ** 2) * ss(1.0, 0.72, a)
