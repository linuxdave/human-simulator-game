"""A sheet for an advertisement, measured in metres from its upper left corner: grounds, shapes, letters with their lines and their depth. What is written is remembered (lines), so that a test can ask whether it keeps its margins."""
import json, os
import numpy as np
import pen
from ink import *

BRANDS = json.load(open(os.path.join(HERE, "brands.json")))
FRIENDS = json.load(open(os.path.join(ROOT, "data", "friends", "friends.json")))["friends"]


class Paper:
    def __init__(s, W, H, k):
        s.W, s.H, s.k = W, H, k; s.w, s.h = round(W * k), round(H * k); s.a = np.ones((s.h, s.w, 3), np.float32); yy, xx = np.mgrid[0:s.h, 0:s.w].astype(np.float32); s.X = (xx + 0.5) / k; s.Y = (yy + 0.5) / k; s.lines = []; s.up = np.zeros((s.h, s.w), np.float32)      # up: what stands out of it, in metres

    # ---- colour
    def put(s, m, c, k=1.0): c = rgb(c) if isinstance(c, str) else np.asarray(c, np.float32); s.a += (c - s.a) * (m * k)[..., None]; return m
    def dark(s, m, k=0.5, c="000000"): s.a *= 1 - (m * k)[..., None] * (1 - rgb(c)); return m
    def light(s, m, k=0.5): s.a += (1 - s.a) * (m * k)[..., None]; return m
    def fade(s, a, b, x0=0.0, y0=0.0, x1=0.0, y1=1.0, c=None):
        """From one colour to the next, on the way from one point to another (parts of the sheet); c: one more in the middle."""
        x0, x1, y0, y1 = x0 * s.W, x1 * s.W, y0 * s.H, y1 * s.H; dx, dy = x1 - x0, y1 - y0; t = np.clip(((s.X - x0) * dx + (s.Y - y0) * dy) / (dx * dx + dy * dy), 0, 1)[..., None]
        return rgb(a) + (rgb(b) - rgb(a)) * t if c is None else np.where(t < 0.5, rgb(a) + (rgb(c) - rgb(a)) * (t * 2), rgb(c) + (rgb(b) - rgb(c)) * (t * 2 - 1))
    def rays(s, x, y, n, turn=0.0, part=0.5, twist=0.0):
        a = np.arctan2(s.Y - y, s.X - x) / (2 * np.pi) + turn / 360; r = np.hypot(s.X - x, s.Y - y); f = (a * n + twist * r) % 1.0; e = np.maximum(r, 0.02) * 2 * np.pi / n * s.k; return np.clip((part / 2 - np.abs(f - 0.5)) * e + 0.5, 0, 1)
    def disc(s, x, y, r, soft=0.0): d = np.hypot(s.X - x, s.Y - y); return np.clip((r - d) * s.k + 0.5, 0, 1) if not soft else 1 - step(r - soft, r, d)
    def dots(s, field, size, turn=30.0): return pen.halftone(np.clip(field, 0, 1).astype(np.float32), size * s.k, turn, 1.3)

    # ---- shapes, in metres
    def way(s, d, x=0.0, y=0.0, scale=1.0, turn=0.0, about=(0, 0), flip=False): p = pen.path(d, 200.0 * scale) if isinstance(d, str) else d; return pen.moved(pen.moved(p, scale, (x, y), turn, about, flip), s.k)
    def fill(s, d, rule="all", **q): return pen.fill(s.w, s.h, s.way(d, **q), rule)
    def pull(s, d, wide, taper=None, **q): return pen.stroke(s.w, s.h, s.way(d, **q), wide * s.k, taper)
    def move(s, m, dx, dy): return shift(m, dx * s.k, dy * s.k)
    def soft(s, m, r): return blur(m, r * s.k)
    def more(s, m, r): return fat(m, r * s.k) if r > 0 else 1 - fat(1 - m, -r * s.k)
    def thing(s, d, base, light, dark, line=0.04, ink="1a0a12", rim=0.018, deep=0.09, **q):
        """Something painted as the friends are: a dark line, light from the upper left."""
        m = d if isinstance(d, np.ndarray) else s.fill(d, **q)
        if line: s.put(s.more(m, line), ink)
        ys, xs = np.nonzero(m > 0.05)
        if not len(ys): return m
        t = np.clip(((s.X * s.k - xs.min()) / max(1, xs.max() - xs.min()) + (s.Y * s.k - ys.min()) / max(1, ys.max() - ys.min())) / 2, 0, 1)[..., None]; c = np.where(t < 0.5, rgb(light) + (rgb(base) - rgb(light)) * step(0.0, 0.5, t), rgb(base) + (rgb(dark) - rgb(base)) * step(0.5, 1.2, t)); s.put(m, c)
        if deep: s.put(m * step(0.2, 0.8, 1 - s.soft(s.move(m, -deep, -deep), deep * 0.25)), dark, 0.75)
        if rim: s.put(m * s.move(m, rim * 0.6, rim * 0.6) * (1 - s.move(m, rim * 1.7, rim * 1.7)).clip(0, 1), "ffffff", 0.9)
        return m
    def sheet(s, t, x, y, scale):
        """Lays a painted thing (toon.Sheet) down: `scale` metres to its point."""
        a = place(t.a, s.w, s.h, (x * s.k, y * s.k), scale * s.k / t.k, 0.0, (-t.reach[0] * t.k, -t.reach[1] * t.k)); s.put(a[..., 3], a[..., :3]); return a[..., 3]

    # ---- letters
    def write(s, text, hand, x, y, w, h, how="left", gap=46.0, squeeze=0.80, turn=0.0, bend=None, note=True, space=230.0):
        """Letters made to fit a box, as large as they go. bend: what is done to their points (metres in, metres out). -> their outlines, in dots"""
        p = pen.line(text, hand, gap, space); tall = pen.cap(hand); p, _ = pen.fit(p, x, y, w, h, tall, how, squeeze)
        if bend: p = pen.warp(p, bend, 0.03)
        if turn: p = pen.moved(p, 1.0, (x + w / 2, y + h / 2), turn, (x + w / 2, y + h / 2))
        if note: s.note(p)
        return pen.moved(p, s.k)
    def note(s, p): b = pen.box(p); s.lines.append([round(float(v), 4) for v in (b[0], b[1], b[2] - b[0], b[3] - b[1])])
    def body(s, p, wide=0.0): return pen.both(s.w, s.h, p, 2 * wide * s.k) if wide else pen.fill(s.w, s.h, p)
    def drop(s, m, dx, dy, c, k=1.0):
        """What a shape leaves behind when it is pulled out of the paper."""
        n = max(2, int(np.hypot(dx, dy) * s.k / 1.2)); out = m.copy()
        for i in range(1, n + 1): np.maximum(out, shift(m, round(dx * s.k * i / n), round(dy * s.k * i / n)), out=out)
        s.put(out, c, k); return out
    def span(s, m, a, b, c=None):
        """A colour that changes from the top of a shape to its foot."""
        r = np.nonzero(m.max(1) > 0.3)[0]; t = np.clip((s.Y * s.k - r[0]) / max(1, r[-1] - r[0]), 0, 1)[..., None]; return rgb(a) + (rgb(b) - rgb(a)) * t if c is None else np.where(t < 0.5, rgb(a) + (rgb(c) - rgb(a)) * (t * 2), rgb(c) + (rgb(b) - rgb(c)) * (t * 2 - 1))


def curtain(x0, x1, y, drips, up=-0.4, f=0.07):
    """Something that runs down from above: its lower edge at y, with drips (where, half as wide as, down to). A path."""
    d = "M%f %fL%f %f" % (x0, up, x0, y); at = x0
    for c, r, b in sorted(drips): n = r * 0.80; d += "L%f %fQ%f %f %f %f" % (max(at, c - r - f), y, c - n, y, c - n, y + f * 1.5) + "L%f %fC%f %f %f %f %f %f" % (c - n, max(y + f * 1.5, b - r * 2.4), c - n, b - r * 1.7, c - r, b - r * 1.5, c - r, b - r) + "A%f %f 0 0 0 %f %fC%f %f %f %f %f %fL%f %fQ%f %f %f %f" % (r, r, c + r, b - r, c + r, b - r * 1.5, c + n, b - r * 1.7, c + n, max(y + f * 1.5, b - r * 2.4), c + n, y + f * 1.5, c + n, y, c + r + f, y); at = c + r + f
    return d + "L%f %fL%f %fZ" % (x1, y, x1, up)
