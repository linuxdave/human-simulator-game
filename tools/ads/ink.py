"""What the printers of New Nibbling keep in their drawers: how a picture is read and written, made larger and smaller, turned, blurred and laid over another one, and the noise that paper makes.
Blender's own Python runs all of it (numpy and OpenImageIO, nothing from outside):
  /Applications/Blender.app/Contents/Resources/<version>/python/bin/python3 tools/ads/<something>.py
Pictures are arrays of high x wide x 4, from 0 to 1, colours as one sees them (sRGB), not multiplied by their alpha."""
import os
import numpy as np
import OpenImageIO as oiio

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
ART = os.path.join(ROOT, "tools", "signs_art") + os.sep
OUT = os.path.join(ROOT, "assets", "signs") + os.sep


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


def load(path):
    b = oiio.ImageBuf(path)
    if b.has_error: raise IOError(path + ": " + b.geterror())
    s = b.spec(); a = b.get_pixels(oiio.UINT8).astype(np.float32) / 255.0
    if a.shape[2] == 1: a = np.repeat(a, 3, 2)
    if a.shape[2] == 2: a = np.concatenate([np.repeat(a[..., :1], 3, 2), a[..., 1:]], 2)
    if a.shape[2] == 3: a = np.concatenate([a, np.ones(a.shape[:2] + (1,), np.float32)], 2)
    elif s.get_int_attribute("oiio:UnassociatedAlpha", 0) == 0:      # it has been multiplied on the way in
        al = a[..., 3:]; a = np.concatenate([np.where(al > 0, np.clip(a[..., :3] / np.maximum(al, 1e-4), 0, 1), 0), al], 2)
    return a


def save(path, a, quality=95):
    a = (np.clip(a, 0, 1) * 255.0 + 0.5).astype(np.uint8); a = np.ascontiguousarray(a)
    s = oiio.ImageSpec(a.shape[1], a.shape[0], a.shape[2], oiio.UINT8)
    if a.shape[2] == 4: s.attribute("oiio:UnassociatedAlpha", 1)
    if path.endswith(".webp"): s.attribute("Compression", "lossless" if quality >= 100 else "webp:%d" % quality)
    if path.endswith(".jpg"): s.attribute("Compression", "jpeg:%d" % quality)
    o = oiio.ImageOutput.create(path)
    if not o.open(path, s): raise IOError(path + ": " + o.geterror())
    if not o.write_image(a): raise IOError(path + ": " + o.geterror())
    o.close()


def _weights(n, m, a=3.0):
    """Lanczos: how much of each of n old points goes into each of m new ones."""
    k = n / m; r = a * max(k, 1.0); c = (np.arange(m) + 0.5) * k - 0.5; d = (c[:, None] - np.arange(n)[None, :]) / max(k, 1.0)
    w = np.where(np.abs(d) < a, np.sinc(d) * np.sinc(d / a), 0.0); return (w / w.sum(1, keepdims=True)).astype(np.float32)


def premul(a): return np.concatenate([a[..., :3] * a[..., 3:], a[..., 3:]], 2)
def unmul(a): al = np.clip(a[..., 3:], 0, 1); return np.concatenate([np.where(al > 1e-3, np.clip(a[..., :3] / np.maximum(al, 1e-3), 0, 1), 0), al], 2)


def resize(a, w, h):
    flat = a.ndim == 2; a = a[..., None] if flat else a; four = a.shape[2] == 4; p = premul(a) if four else a
    if p.shape[0] != h: p = np.tensordot(_weights(p.shape[0], h), p, (1, 0))
    if p.shape[1] != w: p = np.tensordot(_weights(p.shape[1], w), p, (1, 1)).transpose(1, 0, 2)
    p = unmul(np.clip(p, 0, 1)) if four else p
    return p[..., 0] if flat else p


def sample(a, x, y):
    """Reads a picture between its points (bicubic), nothing outside its edges. `a` ought to be multiplied by its alpha."""
    h, w = a.shape[:2]; x0 = np.floor(x).astype(np.int32); y0 = np.floor(y).astype(np.int32); fx = (x - x0).astype(np.float32); fy = (y - y0).astype(np.float32)
    def wt(t): return [((-0.5 * t + 1.0) * t - 0.5) * t, (1.5 * t - 2.5) * t * t + 1.0, ((-1.5 * t + 2.0) * t + 0.5) * t, (0.5 * t - 0.5) * t * t]
    wx = wt(fx); wy = wt(fy); out = 0.0
    for j in range(4):
        yy = y0 + j - 1; row = 0.0
        for i in range(4):
            xx = x0 + i - 1; ok = (xx >= 0) & (xx < w) & (yy >= 0) & (yy < h); v = a[np.clip(yy, 0, h - 1), np.clip(xx, 0, w - 1)]
            row = row + (v * (wx[i] * ok)[..., None] if a.ndim == 3 else v * wx[i] * ok)
        out = out + (row * wy[j][..., None] if a.ndim == 3 else row * wy[j])
    return out


def place(a, w, h, at, scale=1.0, turn=0.0, pivot=None, flip=False):
    """`a` on an empty sheet of w x h: its `pivot` (its middle, if nothing is said) comes to lie at `at`, `scale` new points for each old one, turned clockwise by `turn` degrees."""
    ah, aw = a.shape[:2]; pivot = pivot or (aw * 0.5, ah * 0.5)
    if scale < 0.75:      # first make it smaller properly, so that nothing glitters
        a = resize(a, max(1, round(aw * scale)), max(1, round(ah * scale))); kx = a.shape[1] / aw; ky = a.shape[0] / ah; pivot = (pivot[0] * kx, pivot[1] * ky); scale = 1.0; ah, aw = a.shape[:2]
    p = premul(a); t = np.deg2rad(turn); c, s = np.cos(t), np.sin(t); r = np.hypot(aw, ah) * scale + 4
    x0 = int(max(0, np.floor(at[0] - r))); x1 = int(min(w, np.ceil(at[0] + r))); y0 = int(max(0, np.floor(at[1] - r))); y1 = int(min(h, np.ceil(at[1] + r))); out = np.zeros((h, w, a.shape[2]), np.float32)
    if x1 <= x0 or y1 <= y0: return out
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32); dx = xx + 0.5 - at[0]; dy = yy + 0.5 - at[1]; u = (c * dx + s * dy) / scale; v = (-s * dx + c * dy) / scale
    if flip: u = -u
    out[y0:y1, x0:x1] = unmul(np.clip(sample(p, u + pivot[0] - 0.5, v + pivot[1] - 0.5), 0, 1)); return out


def blur(a, r):
    """Softened by r points (a true bell curve, done on both axes by the short way through frequencies)."""
    if r <= 0.01: return a
    flat = a.ndim == 2; a = a[..., None] if flat else a; pad = int(min(np.ceil(r * 3), 400)); p = np.pad(a, ((pad, pad), (pad, pad), (0, 0)), "edge")
    for ax in (0, 1):
        n = p.shape[ax]; f = np.fft.rfftfreq(n); g = np.exp(-2.0 * (np.pi * f * r) ** 2).astype(np.float32); sh = [1, 1, 1]; sh[ax] = -1; p = np.fft.irfft(np.fft.rfft(p, axis=ax) * g.reshape(sh), n, axis=ax).astype(np.float32)
    p = p[pad:-pad, pad:-pad]; return p[..., 0] if flat else p


def over(under, top, how_much=1.0):
    """The one laid on the other; both of the same size."""
    a = top[..., 3:] * how_much; ub = under[..., 3:]; al = a + ub * (1 - a); c = (top[..., :3] * a + under[..., :3] * ub * (1 - a)) / np.maximum(al, 1e-5); return np.concatenate([c, al], 2)


def tint(mask, colour):
    c = rgb(colour) if isinstance(colour, str) else np.asarray(colour, np.float32); return np.concatenate([np.broadcast_to(c, mask.shape + (3,)), mask[..., None]], 2).astype(np.float32)


def grow(mask, r):
    """A mask made larger by r points all round, with a soft edge (r < 0: smaller)."""
    if abs(r) < 0.3: return mask
    m = 1.0 - mask if r < 0 else mask; n = abs(r); h, w = m.shape; best = m.copy(); steps = max(12, int(n * 2.2))
    for ring in np.arange(n, 0, -max(1.0, n / 6.0)):
        for i in range(steps):
            t = 2 * np.pi * i / steps; dx = ring * np.cos(t); dy = ring * np.sin(t); best = np.maximum(best, shift(m, dx, dy))
    return 1.0 - best if r < 0 else best


def shift(m, dx, dy):
    """Moved by dx to the right and dy down, also by parts of a point."""
    ix, iy = int(np.floor(dx)), int(np.floor(dy)); fx, fy = dx - ix, dy - iy
    def whole(a, x, y):
        o = np.zeros_like(a); h, w = a.shape[:2]
        if abs(x) >= w or abs(y) >= h: return o
        o[max(0, y):h + min(0, y), max(0, x):w + min(0, x)] = a[max(0, -y):h + min(0, -y), max(0, -x):w + min(0, -x)]; return o
    r = 0.0
    for x, y, k in ((0, 0, (1 - fx) * (1 - fy)), (1, 0, fx * (1 - fy)), (0, 1, (1 - fx) * fy), (1, 1, fx * fy)):
        if k > 1e-4: r = r + whole(m, ix + x, iy + y) * k
    return r


def poly(w, h, pts, soft=4):
    """The inside of a closed line, 0 to 1, with clean edges."""
    p = np.asarray(pts, np.float64) * soft; y = (np.arange(h * soft) + 0.5); acc = np.zeros((h * soft, w * soft + 1), np.int8)
    for i in range(len(p)):
        (xa, ya), (xb, yb) = p[i], p[(i + 1) % len(p)]
        if ya == yb: continue
        lo, hi = min(ya, yb), max(ya, yb); r = np.nonzero((y >= lo) & (y < hi))[0]; x = xa + (y[r] - ya) / (yb - ya) * (xb - xa); np.add.at(acc, (r, np.clip(np.ceil(x - 0.5).astype(int), 0, w * soft)), 1)
    m = (np.cumsum(acc, 1)[:, :-1] % 2).astype(np.float32); return m.reshape(h, soft, w, soft).mean((1, 3))


def noise(w, h, seed, large, octaves=4, stretch=(1.0, 1.0)):
    """Clouds without a seam, about from -1 to 1; `large`: the size of the largest, in points."""
    r = np.random.default_rng(seed); fy = np.fft.fftfreq(h)[:, None] * stretch[1]; fx = np.fft.rfftfreq(w)[None, :] * stretch[0]; f = np.hypot(fx, fy) * large; out = np.zeros((h, w), np.float32)
    white = np.fft.rfft2(r.standard_normal((h, w)))
    for o in range(octaves): k = 2.0 ** o; band = np.exp(-((f / k - 1.0) ** 2) * 2.2); n = np.fft.irfft2(white * band, (h, w)); out += (n / (n.std() + 1e-9) * 0.5 ** o).astype(np.float32)
    return out / (np.abs(out).max() + 1e-6)


def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t


def far(mask, most):
    """How far every point is from a shape (up to `most` points away): 0 inside. Exact, first up and down, then across."""
    h, w = mask.shape; big = float(most + 2); d = np.where(mask >= 0.5, 0.0, big).astype(np.float32)
    for y in range(1, h): np.minimum(d[y], d[y - 1] + 1, out=d[y])
    for y in range(h - 2, -1, -1): np.minimum(d[y], d[y + 1] + 1, out=d[y])
    d *= d; out = d.copy(); n = int(np.ceil(most)) + 1
    for i in range(1, n + 1): np.minimum(out[:, i:], d[:, :-i] + i * i, out=out[:, i:]); np.minimum(out[:, :-i], d[:, i:] + i * i, out=out[:, :-i])
    return np.sqrt(np.minimum(out, big * big))


def fat(mask, r):
    """A shape made larger by r points all round, whatever r is (grow is for small ones)."""
    return np.maximum(mask, np.clip(r + 0.5 - blur(far(mask, r + 2), 0.6), 0, 1))
