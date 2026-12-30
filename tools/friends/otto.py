"""Otto himself: the lime green cap with the cactus, and whatever it is that drips from his tongue."""
from friends import *
from ciaran import Ciaran


class Cap:
    """A cap with a high crown of six panels and a large flat peak. In its own place X is sideways, Y up, Z ahead."""
    def __init__(s, at=(0.0, EY + 0.103, -0.006), pitch=11, yaw=13, roll=-3.5, wide=0.218, deep=0.226, high=0.236):
        a, b, c = [math.radians(v) for v in (pitch, yaw, roll)]; X = np.array([[1, 0, 0], [0, math.cos(a), math.sin(a)], [0, -math.sin(a), math.cos(a)]]); Y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]]); Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]]); s.m = (Y @ X @ Z).astype(F); s.at = V(*at); s.wide, s.deep, s.high = wide, deep, high
    def here(s, p): return (p - s.at) @ s.m
    def crown(s, q, r=0.0):
        a, b, c = F(s.wide + r), F(s.high + r), F(s.deep + r); y = q[:, 1]; n = F(2.7) + F(1.9) * ss(-0.10, 0.14, q[:, 2]); u = np.sqrt((q[:, 0] / a) ** 2 + (q[:, 2] / c) ** 2) * (1 - F(0.035) * ss(0.02, -0.03, y)); v = np.maximum(y, 0) / b; m = (u ** n + v ** n) ** (1 / n); e = np.maximum(m, F(1e-4)) ** (1 - n); g = np.sqrt((u ** (n - 1) * e / F(0.226)) ** 2 + (v ** (n - 1) * e / b) ** 2); return (m - 1) / np.maximum(g, F(3.0))
    def seam(s, q):
        """How far from the nearest seam between two panels, along the skin."""
        a = np.arctan2(q[:, 0] / F(s.wide), q[:, 2] / F(s.deep)); k = F(math.pi / 3); d = np.abs((a / k + F(0.5)) % 1.0 - F(0.5)) * k; return d * np.hypot(q[:, 0], q[:, 2])
    def peak(s, q):
        """The plate of the peak: how far outside of its outline, and how far over its middle."""
        x, z = q[:, 0], q[:, 2]; o = (np.sqrt((x / F(0.246)) ** 2 + (np.maximum(z - F(0.075), 0) / F(0.285)) ** 2) - 1) * F(0.246); h = q[:, 1] - (F(0.007) - F(0.30) * x * x + F(0.045) * np.maximum(z - F(0.18), 0)); return o, h
    def patch(s, q):
        """The cactus: how far outside, and which part of it one looks at."""
        x, y = (q[:, 0] + F(0.016)) / F(1.16), (q[:, 1] - F(0.116)) / F(1.16); f = np.hypot(x, np.maximum(np.abs(y + F(0.008)) - F(0.036), 0)) - F(0.0195); f = np.where(y < -0.030, np.maximum(np.abs(x) - F(0.0195), -F(0.052) - y), f); l, _ = stroke(x, y, [(-0.012, -0.012, 0.0095), (-0.032, -0.010, 0.0100), (-0.0425, 0.002, 0.0100), (-0.0435, 0.018, 0.0098)], n=6); r, _ = stroke(x, y, [(0.012, 0.002, 0.0095), (0.032, 0.006, 0.0100), (0.0425, 0.018, 0.0100), (0.0435, 0.036, 0.0098)], n=6); return np.minimum(f, np.minimum(l, r)), f, np.minimum(l, r), x, y
    def form(s, p):
        q = s.here(p); y = q[:, 1]; d = s.crown(q); k = s.seam(q); front = ss(0.06, 0.12, q[:, 2]); d = d + F(0.0012) * np.exp(-(k / 0.0022) ** 2) * ss(0.226, 0.205, y); f = s.patch(q)[0]; d = d - F(0.0028) * ss(0.0095, 0.0070, f) * front; d = np.maximum(d, -F(0.012) - y); d = cut(d, np.maximum(s.crown(q, -0.008), y - F(0.12)), 0.003); d = both(d, egg(q, (0, s.high, 0), (0.0165, 0.0085, 0.0165)), 0.002); o, h = s.peak(q); e = np.hypot(np.maximum(o + F(0.004), 0), np.maximum(np.abs(h) - F(0.0012), 0)) - F(0.0038); e = np.maximum(e, F(0.05) - q[:, 2]); e = np.maximum(e, -s.crown(q, -0.006)); return both(d, e, 0.003)
    def bump(s, p):
        q = s.here(p); a = np.arctan2(q[:, 0], q[:, 2]); k = ss(0.215, 0.150, q[:, 1]) * (s.crown(q) < 0.006); w = F(0.00010) * np.sin(q[:, 1] * F(2 * np.pi / 0.0024) + a * 96) * k + F(0.00012) * noise(p, 0.0022, 4)		# woven; not on top, where the threads would make rings
        return w - F(0.0006) * s.thread(q)
    def thread(s, q):
        k = s.seam(q); o, h = s.peak(q); c = s.crown(q); on = c < 0.006; a = np.arctan2(q[:, 0], q[:, 2]); m = np.where(on, ss(0.0011, 0.0003, np.abs(k - F(0.0068))) * ss(-0.6, 0.2, np.sin(q[:, 1] * 620)) * (q[:, 1] < 0.218), 0); m = np.where(on, np.maximum(m, ss(0.0011, 0.0003, np.abs(q[:, 1] - F(0.012))) * ss(-0.6, 0.2, np.sin(a * 140))), m)
        for i in range(5): m = np.where(on, m, np.maximum(m, ss(0.0011, 0.0003, np.abs(o + F(0.010) + F(0.017 * i))) * ss(-0.6, 0.2, np.sin(a * 190))))
        return m.astype(F)


class Otto(Ciaran):
    who = 'otto'; pockets = 'patch'; shirt = '#1d477c'; shorts = '#f1eff0'
    skin = dict(base='#ffcd9e', shade='#f0a26c', blush='#f0764a', red='#e8553e', line='#6e2414', lip='#d8694e'); hair = ('#7a4511', '#bb7a22', '#e0a437', '#ffe08a'); shine = ((0.34, 0.10, 0.75),); strand = dict(count=30, gaps=0.7, fine=0.9, wave=0.012); brow_tone = ('#8a5312', '#bd7e24', '#d59a3c'); iris = ('#1c0a04', '#6e3809', '#c87a18')
    grows = [(0, 0.160), (20, 0.160), (36, 0.140), (47, 0.100), (57, 0.050), (64, 0.000), (78, -0.004), (86, 0.012), (100, 0.0), (115, -0.06), (135, -0.10), (180, -0.115)]
    def head_is(s): return dict(cheek=1.1, scrunch=1.0, nose=0.96)
    def seed(s): return 31
    def eyes(s):
        u = [(-1.0, -0.46), (-0.95, 0.04), (-0.70, 0.50), (-0.26, 0.74), (0.26, 0.76), (0.70, 0.55), (0.97, 0.12), (1.0, -0.20)]; l = [(-1.0, -0.46), (-0.50, -0.52), (0.05, -0.45), (0.55, -0.35), (0.86, -0.27), (1.0, -0.20)]; k = dict(half=0.0535, upper=u, lower=l, look=(-0.26, 0.06), lash=1.38); return [Eye(s.head, -1, at=(0.094, 0.0), **k), Eye(s.head, 1, at=(0.094, 0.0), **k)]
    def brow(s, side): return Brow(s.head, side, [(0.042, 0.030, 0.0018), (0.066, 0.056, 0.0058), (0.094, 0.080, 0.0078), (0.122, 0.090, 0.0062), (0.148, 0.074, 0.0012)], 0.0046)
    def __init__(s): s.cap = Cap(); super().__init__()
    def mouth_pieces(s): P = super().mouth_pieces(); f = lambda y: float(s.head.front([0.0], [y])[0]); s.tongue.__init__([(-0.130, 0.080, 0.032), (-0.122, f(-0.12) - 0.012, 0.046), (-0.134, f(-0.133) + 0.011, 0.0530), (-0.160, f(-0.155) + 0.020, 0.0545), (-0.200, f(-0.170) + 0.021, 0.0500)], 0.0110, lean=0.014); P[1].box = ((-0.08, EY - 0.225, 0.05), (0.095, EY - 0.09, 0.245)); return P
    def extra(s):
        t, cap = s.tongue, s.cap; tip = t.path[-1]; lime = ink('#a9e81a')
        def slime(p):
            d, a = t.way(p); x = p[:, 0] - F(t.lean) * a ** 2; edge = F(0.835) + F(0.040) * np.sin(x * 118 + 0.9) + F(0.016) * np.sin(x * 205 + 2.0); k = np.clip((a - edge) / F(0.10), 0, 1); e = t.form(p) - F(0.0052) * np.sqrt(k * (2 - k)) + F(0.0022) * ss(0.004, -0.030, a - edge); y0, z0, c = EY + float(tip[0]), float(tip[1]) + 0.001, t.lean
            q = rope(p, [(c + 0.006, y0 + 0.012, z0, 0.0190), (c + 0.005, y0 - 0.004, z0 + 0.001, 0.0120), (c + 0.004, y0 - 0.019, z0 + 0.001, 0.0062), (c + 0.0035, y0 - 0.034, z0, 0.0060), (c + 0.003, y0 - 0.047, z0, 0.0112)], 8); r = rope(p, [(c - 0.030, y0 + 0.014, z0, 0.0130), (c - 0.031, y0 - 0.001, z0, 0.0080), (c - 0.031, y0 - 0.010, z0, 0.0074)], 6); u = rope(p, [(c + 0.033, y0 + 0.018, z0, 0.0110), (c + 0.034, y0 + 0.005, z0, 0.0070), (c + 0.034, y0 - 0.002, z0, 0.0064)], 6); return both(e, both(q, np.minimum(r, u), 0.008), 0.009)
        def green(l): l.fill(lime, 0.10); l.on(0.55 * ss(-0.1, -0.7, l.n[:, 1]), ink('#6fb30c')); l.on(0.5 * ss(0.3, 0.9, l.n[:, 1]), ink('#e2ff6a'))
        gone = lambda p: V(0.0, EY - 0.120, 0.120) + (p - V(0.0, EY - 0.18, 0.18)) * F(0.02); y = EY + float(tip[0])
        return [s.cords('#f6f4f1'), Piece('cap', cap.form, ((-0.34, EY - 0.04, -0.30), (0.36, EY + 0.40, 0.46)), 0.0024, 14000, s.paint_cap, cap.bump, sheet='face', dense=0.9, cares=lambda p: 0.8 * ss(0.012, 0.0, np.abs(cap.patch(cap.here(p))[0] - F(0.0082))) * (cap.here(p)[:, 2] > 0.1)), Piece('slime', slime, ((-0.08, y - 0.075, 0.10), (0.10, y + 0.08, 0.27)), 0.0013, 2600, green, sheet='face', dense=0.6, shapes=dict(tongue=gone, talk=lambda p: p + V(0, -0.012, 0)))]
    def paint_cap(s, l):
        cap = s.cap; q = cap.here(l.p); o, h = cap.peak(q); c = cap.crown(q); on = c < 0.006; base, dark = ink('#7fcf1e'), ink('#4d9c17'); l.fill(base, 0.78); l.c *= (1 + 0.05 * noise(l.p, 0.03, 3))[:, None]; below = (~on) & (h < -0.0012); l.on(below * 0.85, ink('#5fae1b')); l.on(0.30 * ss(0.05, 0.5, l.fold), dark); l.on(0.75 * (on & (q[:, 1] < 0.216)) * ss(0.0018, 0.0006, cap.seam(q)), dark); l.on(0.70 * cap.thread(q), ink('#d9ff8c')); inner = (cap.crown(q, -0.0045) < 0) & (q[:, 2] < 0.21); l.on(inner * 0.9, ink('#3f7d14'))
        f, trunk, arms, x, y = cap.patch(q); z = (q[:, 2] > 0.06) & on; l.on(z * ss(0.0092, 0.0084, f), ink('#101a10'), 0.6); l.on(z * ss(0.0060, 0.0052, f), ink('#d5fbcf'), 0.6); l.on(z * ss(0.0014, 0.0006, f), ink('#1fb257'), 0.55); l.on(z * 0.75 * (f < 0) * ss(0.0014, 0.0005, np.abs(np.abs(x) - F(0.0072))) * (trunk < 0), ink('#0d6e34')); l.on(z * 0.5 * (f < 0) * ss(-0.0035, -0.0010, f), ink('#0f7d3b')); l.on(z * 0.8 * (f < -0.002) * ss(0.35, 0.75, noise(np.stack([x, y, y * 0], 1).astype(F), 0.0075, 5)), ink('#0b5a2a')); l.on(z * 0.55 * (trunk < -0.003) * ss(0.004, 0.0, np.abs(x + F(0.011))), ink('#6fe08d'))
    def print_on(s, l):
        """The drop on his shirt, which looks a little cross."""
        x, y = l.x - F(0.002), l.y - F(0.5130); z = l.z > 0.03; r = F(0.0335); d = np.hypot(x, y) - r; k = np.clip((y - 0.012) / 0.052, 0, 1); d = np.where(y > 0.008, np.maximum(np.abs(x) - r * np.sqrt(np.maximum(1 - (0.008 / r) ** 2, 0)) * (1 - k) ** 1.25 * F(1.0), y - F(0.064)), d); lime, line = ink('#c3e93c'), ink('#0c1420'); l.on(z * ss(0.0030, 0.0022, d), line); l.on(z * ss(0.0006, -0.0006, d), lime, 0.7); l.on(z * 0.6 * (d < -0.002) * ss(0.010, -0.004, np.hypot(x + F(0.014), y - F(0.006)) - F(0.004)), ink('#e8ff86'))
        for i in (-1, 1): e = np.hypot((x - i * F(0.0118)) / F(1.05), y - F(0.0015)) - F(0.0062); e = np.maximum(e, (y - F(0.0045)) - i * (x - i * F(0.0118)) * F(0.55)); l.on(z * ss(0.0004, -0.0004, e), line); l.on(z * ss(0.0004, -0.0004, np.hypot(x - i * F(0.0118) - F(0.002), y - F(0.0008)) - F(0.0014)), ink('#ffffff')); b, _ = stroke(x, y, [(i * 0.0050, 0.0040, 0.0010), (i * 0.0190, 0.0110, 0.0016)], n=3); l.on(z * pen(b), line)
        g = np.maximum(np.hypot(x / F(1.25), y + F(0.0085)) - F(0.0105), y + F(0.0095) - x * F(0.10)); l.on(z * ss(0.0004, -0.0004, g), line); l.on(z * ss(0.0004, -0.0004, np.maximum(g + F(0.0012), np.hypot(x, y + F(0.0200)) - F(0.0055))), ink('#e8566e'))
        for a, b, c in ((-0.045, 0.030, 0.0026), (-0.050, 0.012, 0.0018), (-0.043, -0.016, 0.0022), (0.044, 0.034, 0.0020), (0.050, 0.018, 0.0028), (0.047, 0.002, 0.0016), (0.043, -0.022, 0.0026)): l.on(z * ss(0.0004, -0.0004, np.hypot(x - F(a), y - F(b)) - F(c)), lime)
    def paint_shorts(s, l):
        c = ink('#f1eff0'); l.fill(c, 0.78); a = np.arctan2(l.x, l.z - F(0.006)); u = a * F(24 / (2 * np.pi)); v = (l.y - F(0.262)) / F(0.0315); w = np.maximum(np.abs(np.cos(np.pi * a * 12 / np.pi)) * 0 + 1, 1); on = np.sin(np.pi * u) * np.sin(np.pi * v); hem = l.y < F(0.262) + F(0.004) * np.cos(a * 2) * 0; l.on(ss(-0.06, 0.06, on) * (~hem), ink('#26212c')); l.c *= (1 + 0.05 * noise(l.p, 0.02, 3))[:, None]; l.on(0.30 * ss(0.05, 0.5, l.fold), ink('#5d586c')); m = s.legs.stitch(l.p); l.on(0.55 * m * ss(-0.2, 0.2, np.sin((l.x + l.y * 0.7 + l.z) * 1700)), ink('#8d899a'))
        u2, v2, _ = s.legs.frame(l.p); tag = np.maximum(np.abs(u2) - F(0.0135), np.abs(v2 + F(0.014)) - F(0.0125)); l.on((l.x > 0.10) * ss(0.0006, -0.0006, tag), ink('#fbfafa')); l.on((l.x > 0.10) * 0.8 * ss(0.0012, 0.0004, np.abs(tag)), ink('#26212c'))
    # -- hair: what looks out from under the cap
    def comb(s):
        w = s.wig; w.inner = [s.head.skull, lambda p: s.cap.crown(s.cap.here(p), -0.012) + F(0.02) * (s.cap.here(p)[:, 1] < 0.02)]; rng = w.rng; w.base = s.head.skull; point = lambda t: (0.45 + 0.55 * ss(0, 0.24, t)) * np.clip(1 - t ** 1.5, 0, 1) ** 0.95; K = V(0.0, EY + 0.235, -0.03)
        def flow(yaw):
            y = np.radians(yaw)[:, None]
            def f(p, u): d = p - K; d = d / np.maximum(length(d), 1e-6)[:, None] + V(0, -0.6, 0); d = d - u * np.einsum('ij,ij->i', d, u)[:, None]; return d * np.cos(y) + np.cross(u, d) * np.sin(y)
            return f
        def row(y, step, wide, high, past, from_, tint):
            """Long ones that come out from under the cap and lie close to the head."""
            a = np.radians(np.array([k + rng.uniform(-3, 3) for k in np.arange(-180 + step / 2, 180, step) if abs(k) > from_])); r = w.settle(np.stack([0.18 * np.sin(a), np.full(len(a), EY + y) + rng.uniform(-0.010, 0.010, len(a)), 0.17 * np.cos(a)], 1).astype(F), 0.0); r = r[w.over_line(r) > 0.03]; n = len(r); M = 24; yaw = rng.uniform(-7, 7, n); bend = rng.uniform(-12, 12, n); h = lambda t: -0.004 + (high + 0.004) * float(ss(0, 0.35, np.float32(t))) + 0.007 * t ** 3; L = np.full(n, 0.34); ln, us = w.comb(r, flow(yaw), L, h, M, bend); k = np.stack([w.over_line(ln[:, i]) for i in range(M)], 1); bad = k < -past + rng.uniform(-0.026, 0.014, n)[:, None]; stop = np.where(bad.any(1), bad.argmax(1), M); L = L * stop / M; ok = L > 0.03; r, yaw, L, bend = r[ok], yaw[ok], L[ok], bend[ok]; n = len(r)
            for dy, slim, more in ((0, 1.0, 1.0), (9, 0.55, 1.05), (-9, 0.52, 1.02)): ln, us = w.comb(r, flow(yaw + dy * rng.uniform(0.7, 1.4, n)), L * more, h, 16, bend); w.add(ln, us, wide * slim * rng.uniform(0.88, 1.10, n), 0.0075 * (0.55 + 0.45 * slim), tint * rng.uniform(0.92, 1.10, n), 8, rng.uniform(-8, 8, n), lambda t: (0.55 + 0.45 * ss(0, 0.2, t)) * np.clip((1 - t) / 0.42, 0, 1) ** 0.80)
        row(-0.010, 10.0, 0.0185, 0.002, 0.012, 95, 0.84); row(0.055, 10.0, 0.0195, 0.006, 0.004, 66, 0.96); row(0.110, 10.5, 0.0200, 0.010, -0.018, 56, 1.06)
        # by hand: in front of the ears, and the tuft under the peak
        A = [([(-0.176, 0.110, -0.01), (-0.186, 0.066, 0.004), (-0.190, 0.020, 0.004), (-0.186, -0.034, 0.008)], 0.0165), ([(-0.164, 0.110, -0.01), (-0.172, 0.068, 0.002), (-0.174, 0.030, 0.002), (-0.168, -0.008, 0.004)], 0.0140), ([(0.176, 0.120, -0.01), (0.186, 0.070, 0.004), (0.190, 0.024, 0.004), (0.184, -0.024, 0.008)], 0.0165), ([(0.160, 0.140, -0.01), (0.170, 0.092, 0.004), (0.172, 0.046, 0.002), (0.164, 0.004, 0.004)], 0.0150), ([(0.142, 0.160, -0.01), (0.156, 0.118, 0.006), (0.158, 0.078, 0.004), (0.146, 0.040, 0.006)], 0.0140), ([(-0.150, 0.140, -0.01), (-0.160, 0.096, 0.004), (-0.160, 0.056, 0.002), (-0.150, 0.026, 0.004)], 0.0135),
             ([(-0.120, 0.190, -0.01), (-0.092, 0.160, 0.010), (-0.056, 0.128, 0.012), (-0.024, 0.096, 0.010)], 0.0170), ([(-0.096, 0.196, -0.01), (-0.050, 0.166, 0.014), (-0.004, 0.130, 0.016), (0.022, 0.078, 0.012)], 0.0225), ([(-0.066, 0.200, -0.01), (-0.014, 0.172, 0.018), (0.032, 0.134, 0.020), (0.043, 0.074, 0.014)], 0.0225), ([(-0.036, 0.200, -0.01), (0.018, 0.172, 0.018), (0.062, 0.140, 0.018), (0.080, 0.104, 0.018), (0.066, 0.080, 0.020)], 0.0180), ([(-0.006, 0.200, -0.01), (0.044, 0.170, 0.016), (0.082, 0.134, 0.016), (0.108, 0.118, 0.022), (0.122, 0.132, 0.028)], 0.0150), ([(0.030, 0.200, -0.01), (0.076, 0.176, 0.012), (0.108, 0.150, 0.012), (0.130, 0.118, 0.012)], 0.0140), ([(-0.140, 0.180, -0.01), (-0.118, 0.156, 0.006), (-0.094, 0.134, 0.008), (-0.074, 0.110, 0.008)], 0.0130)]
        for q, wide in A:
            l, u = w.drawn(q, 0.006, 24); tint = rng.uniform(0.96, 1.12); w.add(l, u, wide, 0.0082, tint, 9, rng.uniform(-8, 8), point)
            for dx, k in ((0.010, 0.88), (-0.010, 0.84)): m = max(int(24 * k), 8); b = l[:, :m] + np.linspace(0.3, 1.0, m)[None, :, None] * np.array([dx, 0.002, -0.001]); w.add(b, u[:, :m], wide * 0.58, 0.0058, tint * rng.uniform(0.88, 1.04), 7, 0.0, point)
    # -- shoes
    def shoes(s): return Shoe(high=0.118, straps=2, wide=0.0094, first=0.020, step=0.0265, sole=0.032)
    def paint_shoe(s, l):
        q = shoe_at(l.p); f = s.shoe.foot(q); u = s.shoe.upper(q, f); a, h = slant(q); y = q[:, 1] - s.shoe.lift(q); base, dark, white = ink('#12aeb6'), ink('#0a7c8c'), ink('#f6f4f1'); l.fill(base, 0.40); l.on(0.35 * ss(-0.05, -0.4, l.fold), ink('#6fe6e4')); l.on(0.30 * ss(0.05, 0.4, l.fold), dark); x = np.abs(q[:, 0]); toe = a - F(0.080) - F(0.006) * np.cos(np.clip(q[:, 0] / 0.045, -1, 1) * 3.1); l.on(0.8 * ss(0.0014, 0.0005, np.abs(toe)) * (q[:, 2] > 0.05), dark); g, _ = stroke(q[:, 2], y, [(0.040, 0.034), (0.030, 0.056), (0.040, 0.080)], n=5, w=0.0); l.on(0.8 * ss(0.0014, 0.0005, np.abs(g)) * (x > 0.018), dark); g, _ = stroke(q[:, 2], y, [(-0.050, 0.078), (-0.010, 0.074), (0.020, 0.092)], n=5, w=0.0); l.on(0.8 * ss(0.0014, 0.0005, np.abs(g)) * (x > 0.015), dark); l.on(ss(0.0010, -0.0010, y - s.shoe.sole) * (f > -0.02), white, 0.55); l.on(0.5 * ss(0.0012, 0.0004, np.abs(y - F(0.0220))) * (f > -0.004), ink('#9fb6bb'))
        for i in range(2): l.on(ss(0.0016, 0.0024, u) * ss(0.0108, 0.0098, np.abs(a - (0.020 + 0.0265 * i))) * (x < 0.044) * (q[:, 1] > 0.04), white, 0.40)
        t = s.shoe.tongue(q); lab = sharp(q[:, 0], a, [(-0.0155, -0.040), (0.0155, -0.040), (0.0155, -0.024), (-0.0155, -0.024)]); l.on(ss(0.0008, -0.0008, lab) * (t < 0.003) * (l.n @ V(0, 0.866, 0.5) > 0.3), white, 0.4); stud = np.hypot(q[:, 2] - 0.010, y - (s.shoe.high - 0.018)); l.on(ss(0.0055, 0.0047, stud) * (x > 0.03), dark, 0.35); l.on(ss(0.0040, 0.0032, stud) * (x > 0.03), ink('#3cd0d2'), 0.35)
