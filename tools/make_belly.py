"""Builds the inside of the thing that lives in the deep: assets/belly (hall, gullet, side cave, ribs, the dangly thing, tablets, bulbs)
and data/belly.json (where the bulbs grow).   python3 make_belly.py <project folder>
Everything here is made from sums: no picture, model or generator is used. Metres; x runs from the back (-) to the gullet (+), y = 0 is the lake at rest."""
import json, math, os, sys
import numpy as np
from skimage.measure import marching_cubes
from glb import Pack
root = sys.argv[1] if len(sys.argv) > 1 else '.'
rng = np.random.default_rng(33)
STEP = .42


# ---- soft shapes ------------------------------------------------------------------------------------------------------
def smax(a, b, k): h = np.clip(.5 + .5 * (a - b) / k, 0, 1); return b + (a - b) * h + k * h * (1 - h)
def smin(a, b, k): return -smax(-a, -b, k)
def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def egg(x, y, z, c, r):
    p = (x - c[0]) / r[0], (y - c[1]) / r[1], (z - c[2]) / r[2]; k0 = np.sqrt(p[0] ** 2 + p[1] ** 2 + p[2] ** 2); k1 = np.sqrt((p[0] / r[0]) ** 2 + (p[1] / r[1]) ** 2 + (p[2] / r[2]) ** 2); return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
def pipe(x, y, z, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float); d = b - a; t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / (d @ d), 0, 1); return np.sqrt((x - a[0] - t * d[0]) ** 2 + (y - a[1] - t * d[1]) ** 2 + (z - a[2] - t * d[2]) ** 2) - (ra + (rb - ra) * t)


WAVES = [(rng.uniform(-1, 1, 3), rng.uniform(0, 6.28)) for _ in range(14)]
def lumps(x, y, z, size):      # slow noise, about -1..1
    n = 0
    for i, (d, f) in enumerate(WAVES): d = d / np.linalg.norm(d); n = n + np.sin((x * d[0] + y * d[1] + z * d[2]) * 6.28 / (size * (.7 + .07 * i)) + f)
    return n / 5.0


def hall(x, y, z): z = z - 1.6 * np.sin(x * .07); return egg(x, y, z, (0, 4.6, 0), (32, 14.2, 16.6))
LAKE = (3.0, 0.0, 22.5, 9.4)
def ground(x, z):      # how high the floor of the hall is
    e = np.sqrt(((x - LAKE[0]) / LAKE[2]) ** 2 + ((z - 1.6 * np.sin(x * .07) - LAKE[1]) / LAKE[3]) ** 2); return -4.1 * (1 - step(.42, 1.02, e)) + .62 * step(.90, 1.22, e) + .22 * lumps(x, 0 * x, z, 6.0) * step(.9, 1.2, e)
CAVE, CAVE_R = (-19.0, 2.6, -21.5), (7.2, 5.4, 6.4)
def cave_floor(x, z): e = np.sqrt(((x - CAVE[0]) / 5.0) ** 2 + ((z - CAVE[2]) / 4.4) ** 2); return -1.9 * (1 - step(.45, 1.0, e)) + .45 * step(.85, 1.2, e)
RIBS = [-25.5, -20.0, -14.5, -9.0, -3.5, 2.0, 7.5, 13.0, 18.5]


def cavity(x, y, z):
    """Less than nothing: air."""
    h = hall(x, y, z); wall = h; lean = x - .10 * (y - 4)
    folds = .20 * np.sin(lean * 2.05 + 1.3 * np.sin(z * .33 + y * .27)) * step(-.5, 3.0, y) + .34 * lumps(x, y, z, 9.0); h = h + folds * .8
    rib = np.full_like(h, 1e3)
    for r in RIBS: rib = np.minimum(rib, np.sqrt((lean - r - .25 * np.sin(z * .22 + r)) ** 2 + (wall + .12) ** 2) - .74 * step(-1.0, 4.0, y) - .06)
    h = smax(h, -rib, .55); h = smax(h, ground(x, z) - y, 1.1)
    throat = smin(pipe(x, y, z, (25, 9.6, 0), (33, 11.0, 0), 3.3, 2.5), pipe(x, y, z, (33, 11.0, 0), (46, 20.0, 1.0), 2.5, 2.7), .8) + .16 * np.sin((x + y) * 2.4); h = smin(h, throat, 1.5)
    way = smax(pipe(x, y, z, (-16.5, 1.6, -11.5), (-18.4, 1.9, -17.5), 2.0, 1.9), .18 - y, .4); den = smax(egg(x, y, z, CAVE, CAVE_R) + .22 * lumps(x, y, z, 4.0), cave_floor(x, z) - y, .7); return smin(smin(h, den, .6), way, .7)


# ---- the skin ---------------------------------------------------------------------------------------------------------
X, Y, Z = np.arange(-36, 50, STEP), np.arange(-6.5, 27, STEP), np.arange(-31, 20, STEP); g = np.meshgrid(X, Y, Z, indexing='ij'); F = cavity(*g).astype(np.float32); F[0], F[-1], F[:, 0], F[:, -1], F[:, :, 0], F[:, :, -1] = [np.maximum(q, .3) for q in (F[0], F[-1], F[:, 0], F[:, -1], F[:, :, 0], F[:, :, -1])]
v, f, _, _ = marching_cubes(F, 0.0, spacing=(STEP,) * 3); v += [X[0], Y[0], Z[0]]
def normal(p, e=.12): q = [cavity(*(p + d).T) - cavity(*(p - d).T) for d in np.eye(3) * e]; n = -np.stack(q, 1); return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)      # points into the air
for _ in range(2): v -= (cavity(*v.T) * 1.0)[:, None] * -normal(v) * .8      # onto the surface exactly
n = normal(v); a = v[f[:, 1]] - v[f[:, 0]]; b = v[f[:, 2]] - v[f[:, 0]]; flip = np.einsum('ij,ij->i', np.cross(a, b), n[f].mean(1)) < 0; f[flip] = f[flip][:, ::-1]
wide = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1) > 1e-5; f = f[wide]
lean = v[:, 0] - .10 * (v[:, 1] - 4); near = np.min([np.abs(lean - r - .25 * np.sin(v[:, 2] * .22 + r)) for r in RIBS], 0); up = step(1.0, 4.5, v[:, 1]) * (hall(*v.T) > -2.0) * (hall(*v.T) < 1.2)
ribness = (1 - step(.25, 1.0, near)) * up; open_ = np.clip(np.mean([-cavity(*(v + n * d).T) / d for d in (.5, 1.1, 2.2)], 0), 0, 1); depth = np.clip((v[:, 1] + 4.5) / 24.0, 0, 1)
col = np.stack([ribness, open_, depth, np.ones(len(v))], 1); used = np.unique(f); remap = np.zeros(len(v), int); remap[used] = np.arange(len(used)); v, n, col, f = v[used], n[used], col[used], remap[f]
uv = np.stack([v[:, 0] * .1, np.arctan2(v[:, 1] - 4, v[:, 2]) / 6.283], 1); print('skin', len(v), 'points', len(f), 'triangles')

p = Pack(os.path.join(root, 'assets/belly'), 'Made by script for The Human Simulator')
plain = lambda name, c, rough=.6: p.material(name, lambda: {'name': name, 'pbrMetallicRoughness': {'baseColorFactor': [*c, 1], 'metallicFactor': 0, 'roughnessFactor': rough}})
p.mesh('skin', [(v, n, uv, f.reshape(-1), plain('skin', (.5, .2, .3)), col)])


def lathe(prof, seg=28, close=True):
    """A shape that is round about the y axis, from (radius, height) pairs, bottom to top."""
    q = np.array(prof, float); t = np.gradient(q, axis=0); nr = np.stack([t[:, 1], -t[:, 0]], 1); nr /= np.maximum(np.linalg.norm(nr, axis=1, keepdims=True), 1e-9); a = np.linspace(0, 2 * np.pi, seg + 1); P, N, U, I = [], [], [], []
    for i in range(len(q)):
        for w in a: P.append([q[i, 0] * math.cos(w), q[i, 1], q[i, 0] * math.sin(w)]); N.append([nr[i, 0] * math.cos(w), nr[i, 1], nr[i, 0] * math.sin(w)]); U.append([w / 6.283, i / (len(q) - 1)])
    for i in range(len(q) - 1):
        for j in range(seg): k = i * (seg + 1) + j; I += [k, k + seg + 1, k + 1, k + 1, k + seg + 1, k + seg + 2]
    P, N, U, I = np.array(P), np.array(N), np.array(U), np.array(I); T = I.reshape(-1, 3); c = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); T = T[np.linalg.norm(c, axis=1) > 1e-9]; c = c[np.linalg.norm(c, axis=1) > 1e-9]; bad = np.einsum('ij,ij->i', c, N[T].mean(1)) < 0; T[bad] = T[bad][:, ::-1]; return P, N, U, T.reshape(-1)


# the dangly thing: hangs down from its own top, three metres long
s = np.linspace(0, 1, 26); r = .34 - .16 * np.sin(np.pi * np.clip(s * 1.5, 0, 1)) + .50 * np.exp(-((s - .86) / .13) ** 2); r[-1] = 0; y = -3.0 * s; P, N, U, I = lathe(np.stack([r, y], 1)[::-1], 32); c = np.ones((len(P), 4)); c[:, 0] = 0; c[:, 1] = np.clip(.55 - P[:, 1] / 5, 0, 1); c[:, 2] = .5; p.mesh('dangly', [(P, N, U, I, plain('skin', (.5, .2, .3)), c)])

# a tablet for a very large stomach: a metre across, with a groove down the middle and letters
R, H, B = .50, .15, .05; prof = [(0, -H), (R - B, -H)] + [(R - B + B * math.sin(t), -H + B - B * math.cos(t)) for t in np.linspace(.2, 1.57, 5)] + [(R - B + B * math.cos(t), H - B + B * math.sin(t)) for t in np.linspace(0, 1.4, 5)] + [(R - B, H), (R * .5, H), (0, H)]
P, N, U, I = lathe(prof, 48); g_ = np.exp(-(P[:, 0] / .045) ** 2) * (np.abs(P[:, 1]) > H - .012); P[:, 1] -= np.sign(P[:, 1]) * g_ * .03; p.mesh('tablet', [(P, N, P[:, [0, 2]] + .5, I, plain('tablet', (.93, .90, .84), .85))])

# a bulb that glows, on a stalk: one metre high, drawn many times in many sizes
s = np.linspace(0, 1, 15); r = np.where(s < .45, .085 + .10 * (1 - s / .45) ** 2, 0) + np.where(s >= .45, .27 * np.sqrt(np.clip(1 - ((s - .725) / .275) ** 2, 0, 1)), 0) + .04 * (s < .98); r[-1] = 0; P, N, U, I = lathe(np.stack([r, s], 1), 14); c = np.ones((len(P), 4)); c[:, 0] = step(.38, .62, P[:, 1]); p.mesh('bulb', [(P, N, U, I, plain('bulb', (.4, .9, .8)), c)])
p.save('belly')

# ---- where the bulbs grow: in bunches, on the walls above the water and round the shore -------------------------------
out = []; ok = (col[:, 0] < .25) & (v[:, 1] > .3) & (v[:, 0] < 30)
for want, lo, hi, size in ((15, 1.0, 5.0, (.35, 1.0)), (13, 5.0, 13.0, (.5, 1.5)), (6, .2, 1.4, (.25, .8))):
    pick = np.flatnonzero(ok & (v[:, 1] > lo) & (v[:, 1] < hi)); done = []
    while len(done) < want:
        i = rng.choice(pick)
        if all(np.linalg.norm(v[i] - v[j]) > 5.5 for j in done): done.append(i)
    for i in done:
        tone = int(rng.integers(0, 3)); close = np.flatnonzero(np.linalg.norm(v - v[i], axis=1) < 1.5)
        for j in rng.choice(close, min(len(close), int(rng.integers(4, 9))), replace=False): k = rng.uniform(*size) * (1.15 - np.linalg.norm(v[j] - v[i]) / 2.2); out.append([round(float(q), 3) for q in (*v[j], *n[j], k)] + [tone])
json.dump({'note': 'Made by tools/make_belly.py: the bulbs that light the inside. Place, direction, size, colour.', 'bulbs': out}, open(os.path.join(root, 'data/belly_bulbs.json'), 'w')); print(len(out), 'bulbs')
