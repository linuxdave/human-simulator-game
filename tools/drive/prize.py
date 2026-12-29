"""What one wins for three jumps over the gap: a helmet with wings on it. And what arrives at home afterwards: the wheel that landed a little later.
The helmet's 0 is the middle of the head (y 1.515 on the figure), it looks to +z. The wheel lies flat.
Blender -b --factory-startup -P tools/drive/prize.py -- [names]     Then tools/drive/pack.gd."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bench import *
SHELL, RED_, BLUE_, DARK_, FEATHER = (0.94, 0.92, 0.86), (0.72, 0.07, 0.06), (0.05, 0.16, 0.50), (0.035, 0.035, 0.04), (0.96, 0.95, 0.92)
R = np.array([0.318, 0.290, 0.292])          # the ears need room
rad = math.radians


def rim(a):          # how far down it comes from the top, all round: open in front, over the ears, low behind
    s = np.clip((np.abs((np.asarray(a, float) + 180) % 360 - 180) - 46) / 30, 0, 1); s = s * s * (3 - 2 * s); return 61 + (119 - 61) * s + 4 * np.cos(np.radians(np.asarray(a, float) - 180)) * s


def on(t, a, more=0.0): t, a = np.radians(t), np.radians(a); return np.stack([(R[0] + more) * np.sin(t) * np.sin(a), (R[1] + more) * np.cos(t), (R[2] + more) * np.sin(t) * np.cos(a)], -1)


def helmet():
    m = Model('hat_jump'); a = np.linspace(-180, 180, 61); t = np.linspace(0.015, 1, 19)
    grid = lambda more: np.array([on(rim(a) * q, a, more) for q in t])
    m.add(sheet(grid(0.0), P_('paint'), SHELL, 1.0, None, 0.8)); m.add(sheet(grid(-0.020)[:, ::-1], P_('plain'), DARK_, 0.6, None, 1.0))
    m.add(tube([tuple(p) for p in on(rim(a), a, -0.008)], 0.0145, 10, P_('plain'), DARK_, 0.7, 1.0))
    # stripes from the forehead to the neck
    for lo, hi, c in ((-0.034, 0.034, RED_), (0.044, 0.058, BLUE_), (-0.058, -0.044, BLUE_)):
        f = np.linspace(-59.5, 121.5, 40); rows = []
        for x in np.linspace(lo, hi, 4 if hi - lo > 0.03 else 2): s = math.sqrt(1 - (x / R[0]) ** 2); rows.append([(x, (R[1] + 0.0022) * s * math.cos(rad(q)), -(R[2] + 0.0022) * s * math.sin(rad(q))) for q in f])
        m.add(sheet(np.array(rows), P_('paint'), c, 1.0, None, 0.8))
    # a star behind each ear
    for s in (-1, 1):
        c = np.array([68.0, s * 128.0]); up = 13.5; ring = []
        for i in range(11): b = i * math.pi / 5; q = up if i % 2 == 0 else up * 0.42; ring.append((c[0] - q * math.cos(b), c[1] + q * math.sin(b) / math.sin(rad(c[0]))))
        ring = np.array(ring); m.add(sheet(np.array([[on(*(c + (p - c) * max(q, 0.01)), 0.0024) for p in ring] for q in np.linspace(0, 1, 5)])[:, ::-1], P_('paint'), BLUE_, 1.0, None, 0.8))
    # a peak, on three studs
    b = np.linspace(-44, 44, 17); q = np.linspace(0, 1, 5); m.add(sheet(np.array([[on(rim(x) - 7 + 3 * v, x, 0.004) * (1 + 0.40 * v * (1 - (x / 62) ** 2)) + (0, 0.010 * math.sin(v * math.pi), 0) for x in b] for v in q]), P_('paint'), RED_, 1.0, None, 0.8, True, 0.011))
    for x in (-34, 0, 34): m.add(ball(0.0125, P_('worn'), (0.95, 0.95, 0.95), 1.0, 1.0, 6, 12, squash=0.7), mat(tuple(on(rim(x) - 5, x, 0.006))))
    # the strap
    for s in (-1, 1): m.tube([(s * 0.262 * math.sin(rad(u)), 0.262 * math.cos(rad(u)) - 0.004, 0.055) for u in np.linspace(104, 181, 13)], 0.010, 'plain', (0.20, 0.10, 0.05), 8); m.add(ball(0.020, P_('worn'), (0.95, 0.95, 0.95), 1.0, 1.0, 7, 14, squash=0.5), mat(tuple(on(101, s * 80, 0.002)), roll=-s * 90))
    # and the wings. They do nothing
    for s in (-1, 1):
        root = np.array([s * 0.300, 0.045, -0.055]); n = unit(np.array([s * 0.10, -0.12, 1.0]))
        def feather(th, long, wide, fwd, start=0.0, tint=FEATHER):
            d = unit(np.array([s * math.sin(rad(th)), math.cos(rad(th)), -0.34])); e = unit(np.cross(n, d)); v = np.linspace(0, 1, 11); w = wide * np.sin(np.pi * np.clip(0.10 + 0.90 * v, 0, 1) ** 0.80) ** 0.60 + 0.0015; c = np.linspace(-1, 1, 5)
            P = np.array([[root + d * (start + long * q) + e * (k * w[i]) + n * (fwd + 0.010 * (1 - k * k) - 0.035 * q * q) for k in c] for i, q in enumerate(v)]); m.add(sheet(P, P_('plain'), tint, 0.5, None, 1.0, True, 0.007)); m.tube([tuple(P[i, 2] + n * 0.0012) for i in range(0, 10)], 0.0030, 'plain', (0.80, 0.78, 0.72), 5)
        for i, (th, l) in enumerate(((6, 0.235), (22, 0.285), (38, 0.300), (54, 0.285), (70, 0.245), (86, 0.195))): feather(th, l, 0.036, -0.004 * i, 0.03, tuple(np.array(FEATHER) * (0.97 if i % 2 else 1.0)))
        for i, (th, l) in enumerate(((14, 0.150), (32, 0.170), (50, 0.165), (68, 0.145), (84, 0.120))): feather(th, l, 0.031, 0.013 - 0.003 * i, 0.01)
        for i, (th, l) in enumerate(((22, 0.085), (46, 0.092), (70, 0.080))): feather(th, l, 0.028, 0.026, 0.0)
        m.add(ball(0.030, P_('worn'), (1.0, 0.82, 0.42), 1.0, 1.0, 8, 16, squash=0.6), mat(tuple(root - (s * 0.004, 0.0, 0)), roll=-s * 78))
    return m


def wheel():
    m = Model('prop_wheel'); T = (0.040, 0.040, 0.043); h = [(0.196, 0.078), (0.214, 0.092), (0.246, 0.099), (0.276, 0.094), (0.298, 0.080), (0.309, 0.060), (0.311, 0.034), (0.303, 0.031), (0.303, 0.025), (0.312, 0.022), (0.312, 0.003), (0.304, 0.0)]
    pr = [(r, -y) for r, y in h] + [(r, y) for r, y in h[-2::-1]]; m.lathe(pr, (0, 0, 0), 'plain', T, 44, gloss=0.75, k=1.0, sharp=30.0)
    for y in (0.047, -0.047):          # tread
        for i in range(44): a = i * 2 * math.pi / 44; m.box((0.012, 0.020, 0.024), (0.3075 * math.cos(a), y, 0.3075 * math.sin(a)), 'plain', T, yaw=-math.degrees(a), roll=0, soft=0.003, gloss=0.7)
    for s in (1, -1):
        m.lathe([(0.0, 0.040), (0.070, 0.040), (0.092, 0.030), (0.128, 0.024), (0.150, 0.034), (0.166, 0.060), (0.182, 0.074), (0.198, 0.080), (0.202, 0.086), (0.204, 0.080)][::-1] if s > 0 else [(r, -y) for r, y in ((0.0, 0.040), (0.070, 0.040), (0.092, 0.030), (0.128, 0.024), (0.150, 0.034), (0.166, 0.060), (0.182, 0.074), (0.198, 0.080), (0.202, 0.086), (0.204, 0.080))], (0, 0, 0), 'worn', (0.90, 0.91, 0.93), 40, k=1.0)
        for i in range(8): a = (i + 0.5) * math.pi / 4; m.lathe([(0.0, s * 0.003), (0.0145, s * 0.0025), (0.017, 0.0)] if s < 0 else [(0.017, 0.0), (0.0145, 0.0025), (0.0, 0.003)], (0.128 * math.cos(a), s * 0.0245, 0.128 * math.sin(a)), 'plain', (0.015, 0.015, 0.016), 14, gloss=0.4)
    m.lathe([(0.062, 0.040), (0.060, 0.052), (0.046, 0.064), (0.022, 0.070), (0.0, 0.071)], (0, 0, 0), 'paint', RED_, 26, k=0.8); m.lathe([(0.064, 0.038), (0.066, 0.043), (0.061, 0.046)], (0, 0, 0), 'worn', (0.95, 0.95, 0.95), 26)
    for i in range(5): a = i * 2 * math.pi / 5; m.lathe([(0.011, 0.0), (0.011, 0.014), (0.008, 0.017), (0.0, 0.017)], (0.081 * math.cos(a), 0.034, 0.081 * math.sin(a)), 'worn', (0.80, 0.81, 0.83), 6)
    m.tube([(0.170, 0.060, 0.0), (0.166, 0.090, 0.0)], 0.006, 'plain', DARK_, 8)
    return m


ALL = {'hat_jump': (helmet, (), dict(floor=None, reach=0.12)), 'prop_wheel': (wheel, (), dict(floor=None, reach=0.10))}
if __name__ == '__main__':
    only = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for k, (f, a, how) in ALL.items():
        if not only or k in only: f(*a).out(**how)
