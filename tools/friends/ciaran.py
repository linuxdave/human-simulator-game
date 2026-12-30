"""Ciaran: a large cloud of ringlets, a scrunched nose, and his tongue out."""
from friends import *


class Ciaran(Friend):
    who = 'ciaran'; tongue_out = True; pockets = 'cargo'; shirt = '#f0e5d0'; shorts = '#2c272e'
    skin = dict(base='#dd8648', shade='#b4552a', blush='#e25a38', red='#dc4a2c', line='#4a160b', lip='#c0523c'); hair = ('#1c0b05', '#452111', '#74401f', '#d0925c'); shine = ((0.20, 0.045, 0.85), (0.47, 0.05, 0.75), (0.74, 0.045, 0.6)); brow_tone = ('#24100a', '#3f2013', '#5a301c'); iris = ('#160703', '#5a2a08', '#b86a14')
    strand = dict(count=40, gaps=0.50, fine=0.6, wave=0.020)
    grows = [(0, 0.196), (20, 0.200), (36, 0.180), (48, 0.140), (58, 0.085), (66, 0.040), (80, 0.026), (98, 0.022), (108, -0.03), (118, -0.12), (135, -0.17), (180, -0.18)]
    def head_is(s): return dict(cheek=1.05, scrunch=1.0, nose=0.92)
    def seed(s): return 11
    def eyes(s):
        u = [(-1.0, -0.46), (-0.95, 0.02), (-0.70, 0.44), (-0.26, 0.68), (0.26, 0.71), (0.70, 0.52), (0.97, 0.10), (1.0, -0.20)]; l = [(-1.0, -0.46), (-0.50, -0.50), (0.05, -0.42), (0.55, -0.33), (0.86, -0.26), (1.0, -0.20)]; k = dict(half=0.054, upper=u, lower=l, look=(-0.26, 0.06), lash=1.75); return [Eye(s.head, -1, at=(0.093, 0.0), **k), Eye(s.head, 1, at=(0.093, 0.0), **k)]
    def brow(s, side): return Brow(s.head, side, [(0.034, 0.026, 0.0024), (0.056, 0.045, 0.0082), (0.088, 0.069, 0.0112), (0.120, 0.080, 0.0088), (0.152, 0.064, 0.0014)], 0.0050)
    def mouth(s): return [(-0.076, -0.076), (-0.040, -0.083), (0.0, -0.086), (0.040, -0.083), (0.078, -0.072), (0.074, -0.102), (0.050, -0.134), (0.006, -0.147), (-0.040, -0.136), (-0.066, -0.108)]
    def dents(s):
        c = [([(-0.083, -0.062, 0.0), (-0.086, -0.074, 0.0008), (-0.081, -0.088, 0.0)], 0.0036, 0.0046), ([(0.085, -0.058, 0.0), (0.088, -0.070, 0.0008), (0.083, -0.086, 0.0)], 0.0036, 0.0046)]
        return c + [([(-0.026, -0.022, 0.0), (-0.012, -0.0175, 0.0006), (0.0, -0.0190, 0.0006), (0.013, -0.0165, 0.0006), (0.027, -0.0205, 0.0)], 0.0030, 0.0030), ([(-0.021, -0.010, 0.0), (0.0, -0.0065, 0.0006), (0.022, -0.009, 0.0)], 0.0026, 0.0030), ([(-0.036, -0.012, 0.0), (-0.028, 0.002, 0.0005), (-0.012, 0.008, 0.0)], 0.0020, 0.0034), ([(0.036, -0.012, 0.0), (0.029, 0.003, 0.0005), (0.013, 0.010, 0.0)], 0.0020, 0.0034), ([(-0.006, 0.030, 0.0), (-0.009, 0.018, 0.0004), (-0.005, 0.008, 0.0)], 0.0016, 0.0034)]
    def lines(s): return [([(-0.080, -0.060, 0.0004), (-0.0850, -0.072, 0.0013), (-0.0815, -0.086, 0.0004)], 'line', 0.8), ([(0.082, -0.056, 0.0004), (0.0870, -0.068, 0.0013), (0.0835, -0.084, 0.0004)], 'line', 0.8), ([(-0.025, -0.0215, 0.0), (-0.012, -0.0172, 0.0007), (0.0, -0.0187, 0.0007), (0.013, -0.0162, 0.0007), (0.026, -0.0200, 0.0)], 'line', 0.55), ([(-0.018, -0.0095, 0.0), (0.0, -0.0062, 0.0006), (0.019, -0.0085, 0.0)], 'line', 0.40), ([(-0.033, -0.010, 0.0), (-0.027, 0.002, 0.0006), (-0.013, 0.0075, 0.0)], 'line', 0.35), ([(0.033, -0.010, 0.0), (0.028, 0.003, 0.0006), (0.014, 0.0095, 0.0)], 'line', 0.35)]
    def mouth_pieces(s):
        h = s.head; up = Teeth(h, (-0.1035, -0.070), 0.0690, True, each=0.024); f = lambda y: float(h.front([0.0], [y])[0]); s.tongue = Tongue([(-0.130, 0.080, 0.030), (-0.122, f(-0.12) - 0.012, 0.042), (-0.134, f(-0.133) + 0.010, 0.0480), (-0.160, f(-0.155) + 0.018, 0.0490), (-0.198, f(-0.170) + 0.019, 0.0460)], 0.0105, lean=0.012)
        def white(l): l.fill(ink('#faf8f5'), 0.18); l.on(0.22 * ss(0.05, 0.5, l.fold), ink('#9fb0cc')); l.open = np.maximum(l.open, F(0.75))
        def pink(l): _, a = s.tongue.way(l.p); l.open = np.maximum(l.open, F(0.6) * ss(0.1, 0.5, a)) * (F(0.30) + F(0.70) * ss(0.52, 0.70, a)); l.fill(ink('#f2627c'), 0.50); l.on(0.55 * ss(0.5, 0.0, a), ink('#b83652')); l.on(0.55 * np.exp(-((l.x - 0.012 * a ** 2) / 0.0028) ** 2) * ss(1.0, 0.7, a) * ss(-0.2, 0.4, l.n[:, 2]), ink('#c43e5c')); l.on(0.35 * ss(0.15, 0.6, l.fold), ink('#c43e5c')); l.on(0.35 * ss(-0.05, -0.4, l.fold), ink('#ff9fae'))
        r = lambda p: F(0.00022) * noise(p, 0.0022, 4); t = s.tongue; S = {k: (lambda p, j=s.jaw(k): j(p)) for k in ('oh',)}; S['tongue'] = lambda p: t.pulled(p); S['talk'] = lambda p: p + V(0, -0.012, 0)
        return [Piece('teeth', up.form, ((-0.09, EY - 0.12, 0.03), (0.09, EY - 0.06, 0.21)), 0.0013, 1300, white, sheet='face', dense=0.7), Piece('tongue', t.form, ((-0.07, EY - 0.215, 0.05), (0.08, EY - 0.09, 0.24)), 0.0014, 2600, pink, r, sheet='face', shapes=S)]
    def face_moves(s): return dict(talk=dict(upper=0.002, lower=-0.004, jaw=0.016, narrow=0.94), smile=dict(upper=0.002, lower=0.0, corner=(0.007, 0.010)), oh=dict(upper=0.004, lower=-0.006, jaw=0.010, narrow=0.60), tongue=dict(upper=0.0, lower=0.012, jaw=-0.006))
    # -- the cloud
    def cloud(s, p):
        """How far outside of the hair a place is: a ball above, and almost as wide down to the neck."""
        x, y, z = p[:, 0], p[:, 1] - F(EY + 0.080), p[:, 2] + F(0.038); b = np.where(y > 0, F(0.285), F(0.318)); n = np.where(y > 0, F(2.1), F(2.6)); a = F(0.285); c = np.where(z > 0, F(0.240), F(0.250)); u, v, w = np.abs(x) / a, np.abs(y) / b, np.abs(z) / c; q = np.sqrt(u * u + w * w); m = (q ** n + v ** n) ** (1 / n); e = np.maximum(m, F(1e-4)) ** (1 - n); g = np.sqrt((q ** (n - 1) * e / F(0.262)) ** 2 + (v ** (n - 1) * e / b) ** 2); return (m - 1) / np.maximum(g, F(2.3))
    def under(s, p): return cut(s.cloud(p) + F(0.042), s.wig.over_line(p) - F(0.030), 0.045)
    def extra(s):
        def dark(l): k = 0.5 + 0.5 * noise(l.p * V(1, 0.3, 1), 0.006, 3); a, b = ink('#1c0c07'), ink('#30170d'); l.fill(a, 0.80); l.on(0.6 * k, b); l.open = l.open * F(0.55)		# deep between the curls
        return [s.cords(), Piece('under', s.under, ((-0.30, EY - 0.27, -0.30), (0.30, EY + 0.36, 0.24)), 0.0045, 3000, dark, lambda p: F(0.0012) * noise(p * V(1, 0.4, 1), 0.012, 5), sheet='face', dense=0.30)]
    def comb(s):
        w = s.wig; w.inner = [s.head.skull, s.under]; rng = w.rng; both_ = lambda p: both(s.head.skull(p) - F(0.002), s.under(p), 0.02)
        # by hand, after the drawing: the ones that hang over the forehead and beside the face
        shape = lambda t: (0.30 + 0.70 * ss(0, 0.16, t)) * np.clip((1 - t) / 0.52, 0, 1) ** 0.62; w.base = both_
        A = [([(0.006, 0.306, -0.020), (0.052, 0.244, 0.030), (0.000, 0.176, 0.012), (-0.026, 0.144, 0.006), (-0.004, 0.115), (0.026, 0.118), (0.046, 0.100), (0.036, 0.076, 0.004), (0.012, 0.068, 0.008), (-0.004, 0.080, 0.012)], 0.0185),
             ([(-0.004, 0.306, -0.020), (-0.078, 0.272, 0.030), (-0.116, 0.222, 0.012), (-0.094, 0.184, 0.004), (-0.072, 0.150), (-0.084, 0.118), (-0.122, 0.110, 0.004), (-0.146, 0.132, 0.010), (-0.136, 0.154, 0.016)], 0.0200),
             ([(-0.120, 0.150, 0.0), (-0.106, 0.112), (-0.094, 0.080), (-0.112, 0.060, 0.004), (-0.132, 0.068, 0.010), (-0.128, 0.084, 0.014)], 0.0120),
             ([(-0.060, 0.316, -0.020), (-0.150, 0.278, 0.026), (-0.192, 0.236, 0.014), (-0.214, 0.192, 0.010), (-0.202, 0.150, 0.010), (-0.172, 0.146, 0.012), (-0.162, 0.170, 0.020)], 0.0210),
             ([(-0.165, 0.170, 0.0), (-0.150, 0.120, 0.004), (-0.172, 0.080, 0.006), (-0.164, 0.044, 0.006), (-0.142, 0.046, 0.010), (-0.140, 0.064, 0.014)], 0.0135),
             ([(0.030, 0.310, -0.020), (0.106, 0.264, 0.030), (0.142, 0.206, 0.014), (0.138, 0.166, 0.008), (0.104, 0.140, 0.002), (0.094, 0.110), (0.118, 0.090, 0.002), (0.146, 0.100, 0.010), (0.142, 0.122, 0.016)], 0.0200),
             ([(0.080, 0.312, -0.020), (0.168, 0.238, 0.026), (0.200, 0.176, 0.012), (0.196, 0.130, 0.008), (0.166, 0.092, 0.004), (0.166, 0.054, 0.004), (0.192, 0.036, 0.008), (0.210, 0.056, 0.014)], 0.0180),
             ([(-0.150, 0.262, -0.010), (-0.196, 0.214, 0.014), (-0.180, 0.158, 0.010), (-0.202, 0.108, 0.010), (-0.194, 0.056, 0.008), (-0.172, 0.046, 0.010), (-0.166, 0.064, 0.016)], 0.0170),
             ([(0.160, 0.252, -0.010), (0.200, 0.200, 0.014), (0.184, 0.142, 0.010), (0.206, 0.094, 0.010), (0.200, 0.042, 0.008), (0.178, 0.030, 0.010), (0.172, 0.048, 0.016)], 0.0170),
             ([(0.060, 0.230, 0.0), (0.074, 0.196, 0.004), (0.062, 0.168, 0.004), (0.078, 0.146, 0.002), (0.098, 0.156, 0.008), (0.090, 0.174, 0.012)], 0.0110),
             ([(-0.050, 0.236, 0.0), (-0.034, 0.200, 0.004), (-0.052, 0.176, 0.002), (-0.048, 0.150, 0.002), (-0.026, 0.150, 0.008), (-0.026, 0.168, 0.012)], 0.0100)]
        for q, wide in A: l, u = w.drawn(q, 0.016, 54); w.add(l, u, wide, 0.0118, rng.uniform(0.95, 1.12), 10, rng.uniform(-10, 10), shape)
        # the rest: rings of ringlets round a whorl on top, each hanging over the ones below
        w.base = s.cloud; C = V(0, EY + 0.080, -0.038); up = np.array([-0.05, 0.955, 0.29]); up /= np.linalg.norm(up); e1 = np.cross([0, 0, 1.0], up); e1 /= np.linalg.norm(e1); e2 = np.cross(up, e1); K = w.settle((C + 0.25 * up).astype(F)[None], 0.0)[0]; R = []
        for ring in range(12):
            th = 7 + ring * 12.0; nn = max(int(round(2 * math.pi * 0.285 * math.sin(math.radians(min(th, 95))) / 0.066)), 4)
            for j in range(nn): R.append((th + rng.uniform(-4, 4), 360 * (j + 0.5 * (ring % 2) + rng.uniform(-0.25, 0.25)) / nn))
        R = np.array(R); th, ph = np.radians(R[:, 0]), np.radians(R[:, 1]); r = w.settle((C + 0.25 * (np.cos(th)[:, None] * up + np.sin(th)[:, None] * (np.cos(ph)[:, None] * e1 + np.sin(ph)[:, None] * e2))).astype(F), 0.0); o = w.over_line(r); front = (r[:, 2] > 0.06) & (np.abs(r[:, 0]) < 0.19) & (r[:, 1] < EY + 0.200); ok = (o > 0.030) & ~front; r = r[ok]; n = len(r)
        def flow(p, u): d = p - K; l = length(d); side = np.stack([np.sign(p[:, 0] + 0.02), np.zeros(len(p)), np.zeros(len(p))], 1) * (ss(0.02, 0.12, p[:, 2]) * 0.9)[:, None]; return d / np.maximum(l, 1e-6)[:, None] + V(0, -0.75, 0) * ss(0.10, 0.32, l)[:, None] + side
        near = ss(36, 14, R[ok][:, 0]); L = rng.uniform(0.150, 0.230, n) * (1 - 0.15 * near); bend = rng.uniform(-30, 30, n); high = rng.uniform(-0.004, 0.012, n) - 0.004 * near; sink = 0.050 - 0.026 * near; rise = 0.40 - 0.18 * near; M = 32; h = lambda t: -sink + (sink + high) * ss(0, 1, np.float32(t) / rise) + 0.010 * t; ln, us = w.comb(r, flow, L, h, M, bend); k = np.stack([w.over_line(ln[:, i]) for i in range(M)], 1); bad = k < 0.024; first = np.where(bad.any(1), bad.argmax(1), M); L = L * np.clip(first / M, 0.35, 1); ln, us = w.comb(r, flow, L, h, M, bend); keep = first > M * 0.22; ln, us, L = ln[keep], us[keep], L[keep]; n = len(ln)
        curl = lambda t: (0.6 + 0.4 * ss(0, 0.16, t)) * np.clip((1 - t) / 0.50, 0, 1) ** 0.65; radius = rng.uniform(0.015, 0.024, n); l3, u3 = ringlets(ln, us, radius, rng.uniform(0.085, 0.120, n), rng.uniform(0, 6.3, n), 14, rng.uniform(200, 300, n), rng.uniform(0.018, 0.027, n), 0.3, rng.choice([-1, 1], n)); w.add(l3, u3, rng.uniform(0.0175, 0.0235, n), rng.uniform(0.0120, 0.0145, n), rng.uniform(0.82, 1.12, n), 8, 0.0, curl)
        # on the very top, where the others begin: some that lie down to the front over the parting, and some that stand up and fall over
        for x, z, yaw, long_, lift in ((-0.062, 0.006, -40, 0.150, 0.010), (-0.034, 0.018, -14, 0.135, 0.016), (-0.006, 0.010, 12, 0.130, 0.012), (0.022, 0.020, -8, 0.135, 0.017), (0.050, 0.008, 26, 0.145, 0.011), (0.074, -0.004, 52, 0.150, 0.008), (-0.040, -0.030, -100, 0.130, 0.022), (0.004, -0.034, 170, 0.125, 0.026), (0.044, -0.030, 96, 0.130, 0.021), (-0.016, -0.012, -60, 0.110, 0.034), (0.020, -0.010, 64, 0.110, 0.032), (0.000, 0.004, 20, 0.105, 0.036)):
            a = math.radians(yaw); q = w.settle((K + V(x, 0, z))[None].astype(F), 0.0); l1, u1 = w.comb(q, lambda p, u: np.tile(V(math.sin(a), 0, math.cos(a)), (len(p), 1)), long_, lambda t: -0.026 + (0.026 + lift) * float(ss(0, 0.30, np.float32(t))) - 0.012 * t * t, 28, rng.uniform(-24, 24)); l1, u1 = ringlets(l1, u1, rng.uniform(0.014, 0.019), rng.uniform(0.085, 0.110), rng.uniform(0, 6.3), 14, rng.uniform(210, 300), rng.uniform(0.018, 0.025), 0.3, rng.choice([-1, 1])); w.add(l1, u1, rng.uniform(0.0175, 0.0215), 0.0130, rng.uniform(0.95, 1.14), 9, 0.0, curl)
        # and thin ones that stick out of the cloud with a hook at the end
        q = rng.permutation(n)[:int(n * 0.55)]; m = len(q); a = ln[q, M // 2]; u = us[q, M // 2]; ln2, us2 = w.comb(a.astype(F), flow, rng.uniform(0.06, 0.105, m), lambda t: 0.008 + 0.034 * t, 9, rng.uniform(-50, 50, m)); ln2, us2 = ringlets(ln2, us2, 0.007, 0.09, rng.uniform(0, 6.3, m), 13, rng.uniform(210, 300, m), rng.uniform(0.017, 0.026, m), 0.3, rng.choice([-1, 1], m)); w.add(ln2, us2, rng.uniform(0.0105, 0.0155, m), 0.0090, rng.uniform(0.95, 1.20, m), 7, 0.0, lambda t: (0.6 + 0.4 * ss(0, 0.2, t)) * np.clip((1 - t) / 0.7, 0, 1) ** 0.7); w.base = s.head.skull
    # -- clothes
    def more_on_shorts(s, l): pass
    def shoes(s): return Shoe(high=0.128, straps=2, wide=0.0098, first=0.022, step=0.0265, sole=0.033)
    def paint_shoe(s, l):
        q = shoe_at(l.p); f = s.shoe.foot(q); u = s.shoe.upper(q, f); a, h = slant(q); y = q[:, 1] - s.shoe.lift(q); l.fill(ink('#2a252c'), 0.42); l.on(0.35 * ss(-0.05, -0.4, l.fold), ink('#57505c')); white = ink('#f3f1ee'); x = np.abs(q[:, 0])
        vamp = np.maximum(np.maximum(F(0.066) - a, a - F(0.100)), x - F(0.036) + F(0.25) * np.maximum(a - 0.085, 0)); l.on(ss(0.0010, -0.0010, vamp) * (h < 0.05) * (q[:, 1] > 0.045), white, 0.45); l.on(0.8 * ss(0.0014, 0.0004, np.abs(vamp)) * (q[:, 1] > 0.045), ink('#17131a')); heel = np.maximum(q[:, 2] + F(0.012) - F(0.35) * (y - 0.06), y - F(0.078)); l.on(ss(0.0010, -0.0010, heel) * ss(0.02, -0.01, f), white, 0.5); l.on(ss(0.0010, -0.0010, y - s.shoe.sole) * (f > -0.02), white, 0.55); l.on(0.5 * ss(0.0012, 0.0004, np.abs(y - F(0.0225))) * (f > -0.004), ink('#a9a4a8'))
        for i in range(2): l.on(ss(0.0016, 0.0024, u) * ss(0.0112, 0.0102, np.abs(a - (0.022 + 0.0265 * i))) * (x < 0.044) * (q[:, 1] > 0.04), white, 0.40)
        t = s.shoe.tongue(q); lab = sharp(q[:, 0], a, [(-0.0165, -0.039), (0.0165, -0.039), (0.0165, -0.022), (-0.0165, -0.022)]); l.on(ss(0.0008, -0.0008, lab) * (t < 0.003) * (l.n @ V(0, 0.866, 0.5) > 0.3), white, 0.4); stud = np.hypot(q[:, 2] - 0.012, y - (s.shoe.high - 0.020)); l.on(ss(0.0050, 0.0042, stud) * (x > 0.03), ink('#c9ccd4'), 0.25, 0.9)
