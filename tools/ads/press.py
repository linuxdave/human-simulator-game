"""The press and the weather. What leaves the studio is a drawing; what hangs beside a road was printed in fine dots on ten or twelve sheets, pasted up side by side by somebody on a ladder, and then the sun and the rain have had a look at it.
It stays new enough to be read: letters and colours lose very little, and nothing is torn where something is written."""
import numpy as np
from ink import *


def wander(n, seed, large, k): return noise(n, 4, seed, large, 3)[1] * k


def weather(a, up, k, seed, across=6, seam=0.5, keep=(), torn=None, age=1.0):
    """a: the drawing, up: what stands out of it (metres), k: dots to the metre. across: sheets side by side; seam: where the upper row ends (part of the height).
    keep: boxes (x, y, wide, high; metres) that were lucky. torn: (x, y, how far; metres) where one sees what hung there before. -> the picture, and its relief"""
    h, w = a.shape[:2]; r = np.random.default_rng(seed); Y, X = np.mgrid[0:h, 0:w].astype(np.float32); out = a.copy(); tall = up * k; light = np.ones((h, w), np.float32)
    broad = 0.5 + 0.5 * noise(w, h, seed + 1, 900 * k / 256, 3); cloud = 0.5 + 0.5 * noise(w, h, seed + 2, 130 * k / 256, 4); fine = r.normal(0, 1, (h, w)).astype(np.float32); fine = (fine + shift(fine, 1, 0) + shift(fine, 0, 1)) * 0.45
    lucky = np.zeros((h, w), np.float32)
    for x, y, bw, bh in keep: lucky[max(0, int(y * k)):int((y + bh) * k), max(0, int(x * k)):int((x + bw) * k)] = 1
    lucky = blur(lucky, 0.10 * k) if len(keep) else lucky; harsh = 1 - 0.85 * lucky
    # ---- each sheet has a tone of its own, and lies a hair beside its neighbour
    rows = [0, round(seam * h), h]; sx = w / across; tone = np.zeros((h, w), np.float32)
    for j in range(2):
        for i in range(across):
            x0, x1, y0, y1 = round(i * sx), round((i + 1) * sx), rows[j], rows[j + 1]; tone[y0:y1, x0:x1] = r.uniform(-0.020, 0.016); dx, dy = r.uniform(-1.0, 1.0) * k / 256, r.uniform(-1.0, 1.0) * k / 256; pad = 4; b = a[max(0, y0 - pad):y1 + pad, max(0, x0 - pad):x1 + pad]
            s = shift(b, dx, dy); e = 3; s[:e], s[-e:], s[:, :e], s[:, -e:] = b[:e], b[-e:], b[:, :e], b[:, -e:]; out[y0:y1, x0:x1] = s[y0 - max(0, y0 - pad):, x0 - max(0, x0 - pad):][:y1 - y0, :x1 - x0]
    light += tone
    # ---- printed in dots: seen from the pavement, gone from the road
    grey = out @ np.array([0.3, 0.55, 0.15], np.float32); mid = 1 - np.abs(grey * 2 - 1) ** 2
    for c, t in enumerate((15.0, 75.0, 45.0)):
        q = np.deg2rad(t); f = 2 * np.pi / 3.4; d = np.cos((X * np.cos(q) + Y * np.sin(q)) * f) * np.cos((-X * np.sin(q) + Y * np.cos(q)) * f); out[..., c] += d * mid * 0.030
    # ---- the sun takes some of the ink, most of it along the top and the edges
    edge = np.minimum(np.minimum(X, w - 1 - X), np.minimum(Y * 1.3, (h - 1 - Y) * 1.6)) / k; pale = age * (0.018 + 0.030 * np.clip(broad * 2 - 1, 0, 1) + 0.035 * (1 - Y / h) ** 2 + 0.15 * np.exp(-edge / 0.10)) * (0.5 + 0.5 * harsh)
    out += (0.52 + 0.46 * grey[..., None] * np.array([1.0, 0.985, 0.95], np.float32) - out) * pale[..., None]
    # ---- the paste has left creases: a few long ones across a sheet, and small ones round the joints
    folds = np.zeros((h, w), np.float32)
    for n in range(int(9 * w / h)):
        x, y = r.uniform(0, w), r.uniform(0, h); t = r.normal(np.pi / 2 if r.random() < 0.7 else 0.3, 0.35); long = r.uniform(0.25, 1.1) * k; c, s = np.cos(t), np.sin(t); u = (X - x) * c + (Y - y) * s; near = np.abs(u) < long
        ys = np.nonzero(near.any(1))[0]; xs = np.nonzero(near.any(0))[0]
        if not len(ys) or not len(xs): continue
        b = np.s_[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1]; uu = u[b]; v = -(X[b] - x) * s + (Y[b] - y) * c + 0.035 * k * np.sin(uu / (0.21 * k) + n) * np.sin(uu / (0.09 * k)); wide = r.uniform(0.006, 0.013) * k; folds[b] = np.maximum(folds[b], np.exp(-(v / wide) ** 2) * np.clip(1 - np.abs(uu) / long, 0, 1) ** 0.7 * r.uniform(0.35, 1.0))
    folds *= harsh; tall = tall + folds * 0.0042 * k * age; light += (shift(folds, -1.2, -1.2) - shift(folds, 1.2, 1.2)) * 0.10 * age
    tall += (cloud - 0.5) * 0.0022 * k
    # ---- the joints: the right one lies on the left one, the upper one on the lower one, so that the rain runs off
    for i in range(1, across):
        at = i * sx + wander(h, seed + 20 + i, 260 * k / 256, 0.010 * k); off = np.clip(wander(h, seed + 40 + i, 300 * k / 256, 1.6) - 0.35, 0, 1)[:, None]; d = X - at[:, None]; right = d >= 0; q = d * 256 / k
        tall += np.where(right, 0.45 + off * 2.6 * np.exp(-np.abs(q) / 9), 0) * k / 256; light += np.where(right, 0.045 * off * np.exp(-np.abs(q) / 7) + 0.09 * (q < 1.6), -(0.15 + 0.24 * off) * np.exp(-np.abs(q) / (1.6 + 6 * off)))
    at = rows[1] + wander(w, seed + 60, 260 * k / 256, 0.010 * k); off = np.clip(wander(w, seed + 61, 300 * k / 256, 1.6) - 0.35, 0, 1)[None, :]; d = Y - at[None, :]; low = d >= 0; q = np.abs(d) * 256 / k
    tall += np.where(low, 0, 0.45 + off * 2.6 * np.exp(-q / 9)) * k / 256; light += np.where(low, -(0.18 + 0.26 * off) * np.exp(-q / (1.6 + 7 * off)), 0.035 * off * np.exp(-q / 7))
    # ---- rain: thin streaks from the upper edge, and what splashes up below
    run = noise(w, h, seed + 5, 34 * k / 256, 2, (1.0, 0.03)); light -= np.clip(run - 0.22, 0, 1) * 0.30 * (0.25 + 0.75 * Y / h) * harsh * age; light -= 0.11 * step(0.93, 1.0, Y / h + (cloud - 0.5) * 0.05) * age; light -= 0.07 * step(0.988, 1.0, 1 - Y / h)
    # ---- where a ladder has leaned on it, and where the wind had a corner of it
    scuff = step(0.735, 0.80, cloud * 0.72 + broad * 0.22 + fine * 0.012) * 0.38 * harsh * age; out += (np.array([0.94, 0.92, 0.86], np.float32) - out) * scuff[..., None]
    if torn:
        x, y, far = torn; d = 1 - np.hypot(X - x * k, Y - y * k) / (far * k) + (cloud - 0.5) * 0.75 + noise(w, h, seed + 7, 26 * k / 256, 3) * 0.10; hole = np.clip((d - 0.52) * 90, 0, 1); rim = np.clip((d - 0.45) * 90, 0, 1); stripes = step(-0.05, 0.05, np.sin((X + Y) / k * 11))[..., None]
        old = rgb("4d7f86") + (rgb("cbb58c") - rgb("4d7f86")) * stripes + (cloud - 0.5)[..., None] * 0.16; out += (rgb("eee8da") - out) * rim[..., None]; out += (old - out) * hole[..., None]; light = light * (1 - rim) + rim * (1 - 0.40 * hole * step(0.70, 0.52, d)); tall = tall * (1 - rim) + (0.8 * rim - 2.2 * hole) * k / 256
    light += fine * 0.0085 + (broad - 0.5) * 0.045 + (cloud - 0.5) * 0.030; out = np.clip(out * light[..., None], 0, 1)
    return out, relief(tall)


def enamel(a, up, k, seed, age=1.0):
    """A sign painted on tin: no joints and no creases, only a little dust along the edges, what the rain leaves, and a surface that is never quite flat. -> the picture, and its relief"""
    h, w = a.shape[:2]; r = np.random.default_rng(seed); Y, X = np.mgrid[0:h, 0:w].astype(np.float32); broad = noise(w, h, seed + 1, w / 3, 3); cloud = noise(w, h, seed + 2, w / 14, 4); run = 0.5 + 0.5 * noise(w, h, seed + 5, w / 60, 2, (1.0, 0.03)); edge = np.minimum(np.minimum(X, w - 1 - X), np.minimum(Y, h - 1 - Y)) / h
    light = 1 + age * (0.022 * broad + 0.014 * cloud - 0.10 * np.exp(-edge / 0.022) - np.clip(run - 0.66, 0, 1) * 0.16 * (0.3 + 0.7 * Y / h)) + r.normal(0, 0.004, (h, w)).astype(np.float32); return np.clip(a * light[..., None], 0, 1), relief(up * k + 0.35 * cloud + 0.10 * r.normal(0, 1, (h, w)).astype(np.float32))


def relief(tall):
    """A normal map, half as wide and high, green upwards. tall: in dots."""
    t = np.pad(tall, 1, "edge"); p = (t[1:-1, :-2] - t[1:-1, 2:]) * 0.5; q = (t[2:, 1:-1] - t[:-2, 1:-1]) * 0.5; n = 1 / np.sqrt(p * p + q * q + 1); m = np.stack([p * n, q * n, n], 2) * 0.5 + 0.5; h, w = m.shape[:2]; return m[:h // 2 * 2, :w // 2 * 2].reshape(h // 2, 2, w // 2, 2, 3).mean((1, 3))
