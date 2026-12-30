"""Roland: a thick straight mop, one brow up, and a smile that knows something."""
from friends import *


class Roland(Friend):
    who = 'roland'; pockets = 'cargo'; shirt = '#d8101a'; shorts = '#3b393e'; sock = '#f3f2f6'
    skin = dict(base='#fbbf8c', shade='#e39058', blush='#ee6c46', red='#e54c36', line='#5c1c10', lip='#dd7768'); hair = ('#150804', '#3b1e12', '#623822', '#c08555'); shine = ((0.26, 0.07, 0.75), (0.56, 0.08, 0.55)); strand = dict(count=20, gaps=0.75, fine=1.0, wave=0.030); brow_tone = ('#22100a', '#40241a', '#5c3626'); iris = ('#140703', '#4f2810', '#9c5c1c')
    grows = [(0, 0.172), (20, 0.172), (36, 0.150), (48, 0.105), (58, 0.062), (66, 0.036), (80, 0.026), (98, 0.018), (108, -0.045), (118, -0.095), (135, -0.125), (180, -0.140)]
    def head_is(s): return dict(cheek=1.2, nose=0.90)
    def seed(s): return 21
    def eyes(s):
        r = dict(upper=[(-1.0, -0.35), (-0.95, 0.12), (-0.62, 0.36), (-0.22, 0.46), (0.22, 0.52), (0.58, 0.50), (0.88, 0.34), (1.0, 0.08)], lower=[(-1.0, -0.35), (-0.64, -0.46), (-0.18, -0.40), (0.24, -0.34), (0.62, -0.28), (0.88, -0.17), (1.0, 0.08)]); l = dict(upper=[(-1.0, -0.52), (-0.95, 0.10), (-0.62, 0.60), (-0.2, 0.74), (0.32, 0.77), (0.76, 0.62), (0.97, 0.26), (1.0, -0.02)], lower=[(-1.0, -0.52), (-0.60, -0.56), (-0.1, -0.48), (0.4, -0.42), (0.78, -0.29), (1.0, -0.02)])
        return [Eye(s.head, -1, at=(0.094, 0.0), half=0.0535, look=(-0.24, 0.04), lash=1.45, **r), Eye(s.head, 1, at=(0.090, 0.0), half=0.0515, look=(-0.24, 0.05), lash=1.45, **l)]
    def brow(s, side): return Brow(s.head, side, [(0.028, 0.0165, 0.0018), (0.058, 0.0330, 0.0064), (0.098, 0.0560, 0.0084), (0.134, 0.0620, 0.0060), (0.160, 0.0470, 0.0012)], 0.0050) if side < 0 else Brow(s.head, side, [(0.038, 0.0220, 0.0018), (0.066, 0.0440, 0.0064), (0.100, 0.0740, 0.0086), (0.134, 0.0900, 0.0064), (0.162, 0.0820, 0.0012)], 0.0050)
    # -- a mouth that is modelled a little open, and shut afterwards
    HALF, OPEN = 0.070, 0.0105
    def smile_line(s, x): c = np.clip(np.asarray(x, float) / s.HALF, -1, 1); return -0.1115 + 0.0230 * c * c + 0.0060 * c
    def mouth(s): a = np.linspace(0, 2 * np.pi, 28, endpoint=False); x = s.HALF * np.cos(a); return [(float(u), float(s.smile_line(u) + s.OPEN * math.sin(k))) for u, k in zip(x, a)]
    def rest(s): return lambda p: s.lips(p, -s.OPEN + 0.0004, s.OPEN - 0.0004, wide=0.022)
    def tick(s, i, w): y = float(s.smile_line(i * s.HALF)); return [(i * 0.0690, y - 0.0010, w * 0.3), (i * 0.0765, y + 0.0070, w), (i * 0.0815, y + 0.0190, w * 0.2)]
    def dents(s): return [(s.tick(i, 0.0008), 0.0040, 0.0046) for i in (-1, 1)] + [([(-0.034, -0.1360, 0.0), (0.0, -0.1405, 0.0010), (0.034, -0.1360, 0.0)], 0.0032, 0.0062, 0.48)]
    def lines(s): return [(s.tick(i, 0.0013), 'line', 0.85) for i in (-1, 1)] + [([(-0.0170, 0.030, 0.0002), (-0.0110, 0.020, 0.0009), (-0.0140, 0.010, 0.0002)], 'shade', 0.6, 0.002), ([(0.0200, 0.034, 0.0002), (0.0140, 0.024, 0.0009), (0.0160, 0.013, 0.0002)], 'shade', 0.6, 0.002)]
    def paint_head(s, l):
        super().paint_head(l); x, y = l.x, l.y - F(EY); f = s.head.mouth.far(x, y); low = y < s.smile_line(x); face = ss(0.02, 0.07, l.z); l.on(face * 0.60 * low * ss(0.0130, 0.0060, f) * ss(0.0008, 0.0030, f) * ss(0.056, 0.030, np.abs(x)), ink('#e27a72')); l.on(face * 0.30 * low * np.exp(-((f - 0.0062) / 0.0022) ** 2) * ss(0.030, 0.012, np.abs(x - 0.010)), ink('#ffc0b4'))
    def face_moves(s): return dict(talk=dict(upper=0.003, lower=-0.008, jaw=0.012, narrow=0.92), smile=dict(upper=0.0, lower=0.0, corner=(0.008, 0.010)), oh=dict(upper=0.004, lower=-0.010, jaw=0.012, narrow=0.50), tongue=dict(upper=0.001, lower=-0.007, jaw=0.012))
    def mouth_pieces(s):
        h = s.head; f = lambda y: float(h.front([0.0], [y])[0]); up = Teeth(h, (-0.1080, -0.0860), 0.046, True, each=0.023, back=0.015)
        def white(l): l.fill(ink('#faf8f5'), 0.18); l.on(0.22 * ss(0.05, 0.5, l.fold), ink('#9fb0cc')); l.open = np.maximum(l.open, F(0.75))
        return [Piece('teeth', up.form, ((-0.08, EY - 0.125, 0.03), (0.08, EY - 0.07, 0.21)), 0.0013, 900, white, sheet='face', dense=0.5, rest=lambda p: p + V(0, 0.003, -0.004), shapes={k: (lambda p: p) for k in ('talk', 'oh', 'tongue')}), s.lick([(-0.122, 0.080, 0.022), (-0.1155, f(-0.115) - 0.010, 0.030), (-0.127, f(-0.127) + 0.010, 0.0340), (-0.150, f(-0.148) + 0.017, 0.0350), (-0.172, f(-0.160) + 0.018, 0.0320)], 0.0085, much=0.22, slim=0.55, down=0.002)]
    # -- the mop
    def cloud(s, p):
        x, y, z = p[:, 0], p[:, 1] - F(EY + 0.078), p[:, 2] + F(0.026); b = np.where(y > 0, F(0.242), F(0.330)); a = F(0.236); c = np.where(z > 0, F(0.212), F(0.226)); n = np.where(y > 0, F(2.25), F(2.5)); u, v, w = np.abs(x) / a, np.abs(y) / b, np.abs(z) / c; q = np.sqrt(u * u + w * w); m = (q ** n + v ** n) ** (1 / n); e = np.maximum(m, F(1e-4)) ** (1 - n); g = np.sqrt((q ** (n - 1) * e / F(0.226)) ** 2 + (v ** (n - 1) * e / b) ** 2); return (m - 1) / np.maximum(g, F(2.6))
    def under(s, p): return cut(s.cloud(p) + F(0.010), s.wig.over_line(p) - F(0.018), 0.030)
    def extra(s):
        def dark(l): k = 0.5 + 0.5 * noise(l.p * V(1, 0.2, 1), 0.005, 3); a, b = ink('#241109'), ink('#4a2919'); l.fill(a, 0.60); l.on(0.75 * k, b)
        return [Piece('under', s.under, ((-0.27, EY - 0.22, -0.28), (0.27, EY + 0.32, 0.22)), 0.0045, 3000, dark, lambda p: F(0.0010) * noise(p * V(1, 0.3, 1), 0.010, 5), sheet='face', dense=0.35)]
    def comb(s):
        w = s.wig; w.inner = [s.head.skull, s.under]; rng = w.rng; on = lambda p: both(s.head.skull(p) - F(0.002), s.cloud(p) + F(0.008) + F(0.060) * ss(0.190, 0.020, p[:, 1] - F(EY)), 0.045); point = lambda t: (0.30 + 0.70 * ss(0, 0.26, t)) * np.clip((1 - t) / 0.50, 0, 1) ** 0.80
        # two whorls, as in the drawing: from each the hair runs away to all sides, and between them it parts to the front and to the back
        w.base = s.cloud; K = w.settle(np.array([(-0.082, EY + 0.292, -0.030), (0.090, EY + 0.280, -0.030)], F), 0.0); C = V(0, EY + 0.078, -0.026)
        def flow(yaw):
            y = np.radians(yaw)[:, None]
            def f(p, u):
                d = np.zeros_like(p); near = np.full(len(p), 1.0, F)
                for k in K: e = p - k; l = np.maximum(length(e), 0.004); d = d + e / (l ** 2.6)[:, None]; near = np.minimum(near, l)
                d = d / np.maximum(length(d), 1e-6)[:, None] + V(0, -0.8, 0) * ss(0.09, 0.26, near)[:, None]; a = y + (0.50 * np.exp(-(near / 0.08) ** 2) + 0.10)[:, None]; d = d - u * np.einsum('ij,ij->i', d, u)[:, None]; return d * np.cos(a) + np.cross(u, d) * np.sin(a)
            return f
        def ring(th0, count): ph = np.radians(360 * (np.arange(count) + rng.uniform(-0.3, 0.3, count)) / count); th = np.radians(th0 + rng.uniform(-6, 6, count)); return w.settle((C + 0.22 * np.stack([np.sin(th) * np.cos(ph), np.cos(th), np.sin(th) * np.sin(ph)], 1)).astype(F), 0.0)
        def round_(k, r, count): a = np.radians(360 * (np.arange(count) + rng.uniform(-0.3, 0.3, count)) / count); return w.settle((K[k] + r * np.stack([np.cos(a), np.zeros(count), np.sin(a)], 1)).astype(F), 0.0)
        for roots, wide, high, past, front in ((ring(76, 46), 0.022, -0.002, 0.034, 0.10), (ring(54, 40), 0.026, 0.005, 0.022, 0.10), (ring(34, 30), 0.028, 0.010, 0.010, 0.10), (np.vstack([round_(0, 0.060, 15), round_(1, 0.060, 15)]), 0.027, 0.014, -0.006, 0.10), (np.vstack([round_(0, 0.020, 9), round_(1, 0.020, 9)]), 0.023, 0.018, -0.040, 0.10)):
            r = roots[w.over_line(roots) > 0.02]; n = len(r); yaw = rng.uniform(-9, 9, n); M = 26; h = lambda t, high=high: -0.030 + (0.030 + high) * float(ss(0, 0.30, np.float32(t))) + 0.007 * t ** 3; L = np.full(n, 0.46); bend = rng.uniform(-10, 10, n); ln, us = w.comb(r, flow(yaw), L, h, M, bend); k = np.stack([w.over_line(ln[:, i]) for i in range(M)], 1); brow = (ln[:, :, 2] > 0.05) & (np.abs(ln[:, :, 0]) < 0.19); bad = k < np.where(brow, front + rng.uniform(-0.095, 0.015, n)[:, None], -past + rng.uniform(-0.016, 0.016, n)[:, None]); stop = np.where(bad.any(1), bad.argmax(1), M); L = L * stop / M; ok = L > 0.06; r, yaw, L, bend = r[ok], yaw[ok], L[ok], bend[ok]; n = len(r); dive = (brow.sum(1) > 2)[ok].astype(F); low = lambda t, h=h, dive=dive: h(t) - 0.004 * dive * float(ss(0.35, 1.0, np.float32(t)))
            for dy, slim, more in ((0, 1.0, 1.0), (7, 0.52, 1.06), (-7, 0.48, 1.03)): ln, us = w.comb(r, flow(yaw + dy * rng.uniform(0.7, 1.4, n)), L * more, low, 17 if slim == 1.0 else 15, bend); w.add(ln, us, wide * slim * rng.uniform(0.85, 1.12, n), 0.0092 * (0.55 + 0.45 * slim), rng.uniform(0.86, 1.12, n), 8 if slim == 1.0 else 6, rng.uniform(-9, 9, n), point)
        # the points that stand off at the sides, over the ears
        for x, y, z in ((-1, 0.150, 0.03), (-1, 0.085, 0.045), (-1, 0.060, -0.02), (-1, 0.120, -0.05), (1, 0.165, 0.02), (1, 0.095, 0.045), (1, 0.070, -0.02), (1, 0.130, -0.06), (-1, 0.030, -0.09), (1, 0.030, -0.09)):
            r = w.settle(np.array([(0.24 * x, EY + y, z)], F), 0.0); ln, us = w.comb(r, flow(rng.uniform(-8, 8, 1)), rng.uniform(0.085, 0.11), lambda t: 0.002 + 0.006 * t + 0.030 * t ** 2.4, 12, rng.uniform(-14, 14)); w.add(ln, us, 0.0125, 0.0070, rng.uniform(0.95, 1.12), 7, 0.0, point)
        # the fringe, after the drawing
        w.base = on
        A = [([(-0.070, 0.290, -0.02), (-0.142, 0.236, 0.012), (-0.186, 0.140, 0.010), (-0.194, 0.060, 0.008), (-0.188, -0.012, 0.012)], 0.0235), ([(-0.065, 0.296, -0.02), (-0.126, 0.240, 0.014), (-0.164, 0.150, 0.010), (-0.176, 0.056, 0.006)], 0.0245), ([(-0.060, 0.300, -0.02), (-0.106, 0.244, 0.016), (-0.136, 0.156, 0.010), (-0.130, 0.074, 0.004)], 0.0260), ([(-0.050, 0.302, -0.02), (-0.082, 0.246, 0.018), (-0.098, 0.156, 0.010), (-0.058, 0.052, 0.004)], 0.0275),
             ([(-0.040, 0.304, -0.02), (-0.052, 0.248, 0.018), (-0.056, 0.160, 0.010), (-0.024, 0.056, 0.004)], 0.0270), ([(-0.026, 0.306, -0.02), (-0.020, 0.250, 0.020), (-0.016, 0.164, 0.012), (0.008, 0.032, 0.006)], 0.0285), ([(-0.010, 0.306, -0.02), (0.018, 0.250, 0.018), (0.026, 0.166, 0.010), (0.030, 0.050, 0.004)], 0.0250), ([(0.004, 0.305, -0.02), (0.048, 0.250, 0.018), (0.062, 0.170, 0.010), (0.052, 0.060, 0.004)], 0.0245),
             ([(0.018, 0.303, -0.02), (0.080, 0.248, 0.018), (0.102, 0.170, 0.010), (0.090, 0.072, 0.004)], 0.0240), ([(0.030, 0.300, -0.02), (0.112, 0.244, 0.016), (0.142, 0.166, 0.010), (0.146, 0.084, 0.004)], 0.0225), ([(0.044, 0.296, -0.02), (0.140, 0.238, 0.014), (0.176, 0.150, 0.010), (0.172, 0.048, 0.006)], 0.0230), ([(0.056, 0.290, -0.02), (0.158, 0.226, 0.012), (0.196, 0.130, 0.010), (0.190, -0.008, 0.012)], 0.0230)]
        lay = lambda t: (0.35 + 0.65 * ss(0, 0.20, t)) * np.clip((1 - t) / 0.46, 0, 1) ** 0.86
        for q, wide in A:
            j = rng.uniform(-0.010, 0.014); q = [(q[0][0] * 1.0, q[0][1] + j, -0.030), (q[1][0], q[1][1], q[1][2] * 0.30 - 0.002)] + [(a, b, c + 0.004) for a, b, c in q[2:]]; l, u = w.drawn(q, 0.010, 28); tint = rng.uniform(0.92, 1.12); w.add(l, u, wide, 0.0110, tint, 9, rng.uniform(-8, 8), lay)
            for dx, k in ((0.018, 0.93), (-0.019, 0.89)): b = [(a[0] + dx * (0.35 + 0.65 * i / (len(q) - 1)) * (1 if i else 0.3), a[1] * k + (1 - k) * q[0][1] if i else a[1] + 0.006, a[2] - 0.004) for i, a in enumerate(q)]; l, u = w.drawn(b, 0.010, 24); w.add(l, u, wide * 0.58, 0.0080, tint * rng.uniform(0.88, 1.04), 7, rng.uniform(-8, 8), lay)
        # at each whorl a small bunch that never lies down
        bunch = lambda t: (0.75 + 0.25 * ss(0, 0.2, t)) * np.clip((1 - t) / 0.75, 0, 1) ** 0.85
        for k, many in ((0, ((-0.95, 0.42, 0.25, 0.062), (-0.62, 0.80, 0.10, 0.070), (0.10, 1.0, 0.15, 0.064), (0.75, 0.72, 0.10, 0.074), (0.35, 0.80, 0.55, 0.060), (-0.45, 0.65, 0.65, 0.056))), (1, ((-0.80, 0.70, 0.10, 0.066), (-0.20, 1.0, 0.10, 0.070), (0.55, 0.85, 0.10, 0.076), (0.98, 0.38, 0.20, 0.070), (0.30, 0.75, 0.60, 0.058)))):
            for dx, dy, dz, far in many:
                g = np.array([dx, dy, dz]) / math.sqrt(dx * dx + dy * dy + dz * dz) * far * 0.80; t = np.linspace(0, 1, 14); side = np.array([dx, 0, dz]) / max(math.hypot(dx, dz), 1e-3); b = K[k].astype(float) + np.array([dx, 0, dz]) * 0.010 + np.array([0, 0.004, 0])
                for turn, small in ((0, 1.0), (16, 0.72)):
                    a = math.radians(turn * rng.choice([-1, 1])); e = np.array([g[0] * math.cos(a) + g[2] * math.sin(a), g[1] * small, -g[0] * math.sin(a) + g[2] * math.cos(a)]); l = b + t[:, None] * e + ((t ** 2)[:, None]) * (side * 0.030 + np.array([0, -0.020, 0])) * small; d = np.gradient(l, axis=0); o = np.cross(np.cross(d, [0, 1.0, 0.0]), d); w.add(l[None], o[None], rng.uniform(0.0165, 0.0195) * small, 0.0085, rng.uniform(1.15, 1.35), 8, rng.uniform(-20, 20), bunch)
        # around the whorls: short ones that come out at once, because the long ones are hidden for the first third of their way. Without these somebody taller sees a bald patch
        w.base = s.cloud
        for k in (0, 1):
            for r0, count, high, wide, long_ in ((0.054, 19, 0.011, 0.022, 0.165), (0.031, 14, 0.016, 0.021, 0.150), (0.012, 9, 0.020, 0.018, 0.120)):
                r = round_(k, r0, count); n = len(r); L = long_ * rng.uniform(0.86, 1.14, n) * (1 - 0.25 * ss(0.3, 0.9, (r - K[k])[:, 2] / r0)); yaw = rng.uniform(-9, 9, n); bend = rng.uniform(-10, 10, n); h = lambda t, high=high: -0.012 + (0.012 + high) * float(ss(0, 0.14, np.float32(t))) - (high + 0.004) * float(ss(0.55, 1.0, np.float32(t)))
                for dy, slim, more in ((0, 1.0, 1.0), (8, 0.55, 1.05), (-8, 0.50, 1.02)): ln, us = w.comb(r, flow(yaw + dy * rng.uniform(0.7, 1.4, n)), L * more, h, 15 if slim == 1.0 else 13, bend); w.add(ln, us, wide * slim * rng.uniform(0.88, 1.12, n), 0.0090 * (0.55 + 0.45 * slim), rng.uniform(0.90, 1.14, n), 8 if slim == 1.0 else 6, rng.uniform(-9, 9, n), point)
        w.base = s.head.skull
    # -- shoes
    def shoes(s): return Shoe(high=0.116, straps=3, wide=0.0070, first=0.014, step=0.0208, sole=0.034, cap=0.0)
    def paint_shoe(s, l):
        q = shoe_at(l.p); f = s.shoe.foot(q); u = s.shoe.upper(q, f); a, h = slant(q); y = q[:, 1] - s.shoe.lift(q); red, black, white = ink('#d4121b'), ink('#2b272d'), ink('#f4f2ef'); l.fill(red, 0.45); l.on(0.30 * ss(-0.05, -0.4, l.fold), ink('#ff5a52')); x = np.abs(q[:, 0]); side = x > 0.018
        for g in ([(-0.050, 0.030), (-0.018, 0.030), (0.004, 0.062), (-0.012, 0.086), (-0.050, 0.070)], [(0.026, 0.030), (0.058, 0.030), (0.060, 0.050), (0.034, 0.056)]): k = sharp(q[:, 2], y, g); l.on(ss(0.0008, -0.0008, k) * side, black, 0.55); l.on(0.6 * ss(0.0012, 0.0004, np.abs(k + F(0.0018))) * side * (np.sin((q[:, 2] + y) * 1500) > -0.4), ink('#8a8488'))
        toe = a - F(0.086) + F(0.10) * (h + 0.01) - F(0.004) * np.cos(np.clip(q[:, 0] / 0.045, -1, 1) * 3.1); l.on(ss(-0.0008, 0.0008, toe) * (q[:, 2] > 0.06), white, 0.40); l.on(0.7 * ss(0.0014, 0.0004, np.abs(toe)) * (q[:, 2] > 0.06), ink('#6d0a10')); l.on(ss(0.0010, -0.0010, y - s.shoe.sole) * (f > -0.02), white, 0.55); l.on(0.5 * ss(0.0012, 0.0004, np.abs(y - F(0.0235))) * (f > -0.004), ink('#a9a4a8'))
        for i in range(3): l.on(ss(0.0016, 0.0024, u) * ss(0.0084, 0.0074, np.abs(a - (0.014 + 0.0208 * i))) * (x < 0.044) * (q[:, 1] > 0.04), white, 0.40)
        t = s.shoe.tongue(q); lab = sharp(q[:, 0], a, [(-0.0150, -0.040), (0.0150, -0.040), (0.0150, -0.024), (-0.0150, -0.024)]); l.on(ss(0.0008, -0.0008, lab) * (t < 0.003) * (l.n @ V(0, 0.866, 0.5) > 0.3), white, 0.4)
