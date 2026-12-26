"""How the townspeople move: clips of the CMU motion capture database, moved onto their skeleton, cut into loops and stood on the ground.
   python3 make_people_moves.py <project folder>      ->  assets/people/moves.gltf, moves.json
Rotations only, plus where the hips are for somebody whose hips are one metre up; the game multiplies that by each person's own height."""
import json, math, os, sys
import numpy as np
from scipy.ndimage import gaussian_filter1d
sys.argv = [sys.argv[0], sys.argv[1], 'nobody'] + sys.argv[2:]
from make_people import *
CMU = SRC + 'cmu/data/'; FPS = 30.0; RAW = 120.0
FROM = {'hips': 'Hips', 'spine': 'Spine', 'chest': 'Spine1', 'neck': 'Neck1', 'head': 'Head'}
for s, w in (('L', 'Left'), ('R', 'Right')): FROM.update({'shoulder' + s: 'Spine1', 'arm' + s: w + 'Arm', 'fore' + s: w + 'ForeArm', 'hand' + s: w + 'Hand', 'thigh' + s: w + 'UpLeg', 'shin' + s: w + 'Leg', 'foot' + s: w + 'Foot', 'toes' + s: w + 'ToeBase'})
# name: (clip, from second, to second, what kind[, turn in degrees])     walk: one stride, in place.  loop: as long as given, closed with a short blend.  once: played through.
MOVES = {
    'walk': ('82_11', 1.0, 5.5, 'walk'), 'walk_happy': ('82_12', .6, 5, 'walk'), 'walk_slow': ('08_04', .5, 6, 'walk'), 'walk_brisk': ('35_01', .3, 3, 'walk'), 'walk_bouncy': ('132_30', .5, 6, 'walk'), 'run': ('09_01', .1, 1.4, 'walk'), 'jog': ('35_17', .2, 2, 'walk'),
    'wait': ('40_10', 2, 50, 'loop'), 'stand': ('77_02', 1, 14, 'loop'), 'look': ('40_11', 2, 50, 'loop'), 'talk': ('18_08', 1, 16, 'loop'), 'listen': ('19_08', 1, 16, 'loop'), 'laugh': ('80_44', .5, 9, 'loop'), 'laugh_big': ('79_70', .5, 9, 'loop'),
    'phone': ('79_36', .5, 11, 'loop'), 'scared': ('79_73', .5, 9, 'loop'), 'happy': ('79_69', .5, 9, 'loop'), 'fishing': ('79_34', .5, 12, 'loop'), 'paint': ('79_43', .5, 12, 'loop'), 'violin': ('79_17', .5, 12, 'loop'), 'sweep': ('13_23', 1, 14, 'loop'), 'window': ('13_20', 1, 14, 'loop'), 'swat': ('79_88', .5, 9, 'loop'), 'cold': ('79_68', .5, 9, 'loop'), 'argue': ('80_48', .5, 11, 'loop'), 'wave': ('141_16', .3, 5, 'loop'), 'rake': ('79_87', .5, 11, 'loop'), 'dig': ('79_04', .5, 11, 'loop'),
    'sit': ('13_04', 3, 38, 'seat'), 'sit_think': ('14_30', 3, 40, 'seat'), 'sit_fidget': ('13_05', 3, 40, 'seat'), 'eat_soup': ('79_42', .5, 12, 'loop'), 'sip_coffee': ('79_41', .5, 12, 'loop'), 'sit_plain': ('75_17', 0, 9, 'seat'),
    'dance': ('60_01', 2, 16, 'loop'), 'dance_b': ('55_02', 1, 14, 'loop'), 'dance_chicken': ('20_01', 1, 14, 'loop'),
    'as_chicken': ('79_47', .5, 10, 'loop'), 'as_hen': ('79_60', .5, 10, 'loop'), 'as_penguin': ('79_64', .5, 10, 'loop'), 'as_elephant': ('79_48', .5, 10, 'loop'), 'as_monkey': ('79_49', .5, 10, 'jump'), 'as_trex': ('79_56', .5, 10, 'loop'), 'as_bear': ('79_45', .5, 10, 'loop'), 'as_dog': ('79_53', .5, 10, 'loop'), 'as_cat': ('79_59', .5, 10, 'loop'), 'as_cow': ('79_61', .5, 10, 'loop'), 'as_tiger': ('79_63', .5, 10, 'loop'), 'as_horse': ('79_65', .5, 10, 'jump'), 'as_fish': ('79_57', .5, 10, 'loop'), 'as_mouse': ('79_50', .5, 10, 'loop'), 'as_bird': ('79_58', .5, 10, 'loop'), 'as_prairie_dog': ('79_52', .5, 10, 'loop'), 'as_chipmunk': ('79_51', .5, 10, 'loop'),
    'get_up': ('77_18', 0, 12, 'once'),
}
def euler(ch, v):
    R = np.tile(np.eye(3), (len(v), 1, 1))
    for k, c in enumerate(ch):
        a = np.radians(v[:, k]); q = np.zeros((len(v), 3, 3)); i = 'XYZ'.index(c); j, l = (i + 1) % 3, (i + 2) % 3; q[:, i, i] = 1; q[:, j, j] = q[:, l, l] = np.cos(a); q[:, l, j] = np.sin(a); q[:, j, l] = -np.sin(a); R = R @ q
    return R
def bvh(clip):
    """{joint: turn in the world, for every frame}, where the hips are, and the stance of the first frame."""
    f = open(f'{CMU}{int(clip.split("_")[0]):03d}/{clip}.bvh').read().split('MOTION'); names, par, off, chan, stack = [], [], [], [], []
    for l in f[0].split('\n'):
        w = l.split()
        if not w: continue
        if w[0] in ('ROOT', 'JOINT'): names.append(w[1]); par.append(stack[-1] if stack else -1); off.append(None); chan.append([]); cur = len(names) - 1
        elif w[0] == 'End': cur = None
        elif w[0] == '{': stack.append(cur if cur is not None else -2)
        elif w[0] == '}': stack.pop()
        elif w[0] == 'OFFSET' and cur is not None and stack[-1] == cur: off[cur] = np.array([float(x) for x in w[1:4]])
        elif w[0] == 'OFFSET': names.append(names[stack[-2]] + '_end'); par.append(stack[-2]); off.append(np.array([float(x) for x in w[1:4]])); chan.append([])
        elif w[0] == 'CHANNELS': chan[cur] = w[2:]
    data = np.array([[float(x) for x in l.split()] for l in f[1].split('\n')[3:] if l.strip()]); G, P, c = {}, {}, 0
    for i, n in enumerate(names):
        ch = chan[i]; v = data[:, c:c + len(ch)]; c += len(ch); pos = v[:, :3] if len(ch) == 6 else None; rot = [x[0] for x in ch if x.endswith('rotation')]; L = euler(rot, v[:, len(ch) - len(rot):]) if rot else np.tile(np.eye(3), (len(data), 1, 1))
        if par[i] < 0: G[n] = L; P[n] = pos
        else: q = names[par[i]]; G[n] = G[q] @ L; P[n] = P[q] + (G[q] @ off[i])
    return G, P
def between(a, b):
    a, b = unit(a), unit(b); v = np.cross(a, b); c = float(a @ b); return np.eye(3) if np.linalg.norm(v) < 1e-6 else turn(v, math.atan2(np.linalg.norm(v), c))
MODEL = next(p for p in CAST if p['name'] == 'samir'); _raw = body(MODEL); JB = np.array([joint(_raw, b[2]) for b in BONES]) * .1; _low = _raw[F0].reshape(-1, 3)[:, 1].min() * .1 - .022; JB[:, 1] -= _low; HIP = JB[0, 1]
_hand = {s: joint(_raw, f'finger3-1.{s}____head') * .1 - [0, _low, 0] for s in 'LR'}; PAR = [IDX[b[1]] if b[1] else -1 for b in BONES]
def rest_turns(G, P):
    A = {n: np.eye(3) for n in IDX}; A['neck'] = turn(A3(1, 0, 0), math.radians(5)); A['head'] = turn(A3(1, 0, 0), math.radians(11))      # the database's people look at the sky
    for s, w in (('L', 'Left'), ('R', 'Right')):
        for n, a, b, end in (('arm', 'Arm', 'ForeArm', JB[IDX['fore' + s]]), ('fore', 'ForeArm', 'Hand', JB[IDX['hand' + s]]), ('hand', 'Hand', 'FingerBase', _hand[s]), ('thigh', 'UpLeg', 'Leg', JB[IDX['shin' + s]]), ('shin', 'Leg', 'Foot', JB[IDX['foot' + s]]), ('foot', 'Foot', 'ToeBase', JB[IDX['toes' + s]])): A[n + s] = between(end - JB[IDX[n + s]], P[w + b][0] - P[w + a][0])
        A['toes' + s] = A['foot' + s]
    return A
def quats(R):
    m = R.reshape(-1, 3, 3); q = np.empty((len(m), 4)); t = np.trace(m, axis1=1, axis2=2); q[:, 3] = np.sqrt(np.maximum(1 + t, 0)) / 2
    q[:, 0] = np.copysign(np.sqrt(np.maximum(1 + m[:, 0, 0] - m[:, 1, 1] - m[:, 2, 2], 0)) / 2, m[:, 2, 1] - m[:, 1, 2]); q[:, 1] = np.copysign(np.sqrt(np.maximum(1 - m[:, 0, 0] + m[:, 1, 1] - m[:, 2, 2], 0)) / 2, m[:, 0, 2] - m[:, 2, 0]); q[:, 2] = np.copysign(np.sqrt(np.maximum(1 - m[:, 0, 0] - m[:, 1, 1] + m[:, 2, 2], 0)) / 2, m[:, 1, 0] - m[:, 0, 1]); return unit(q).reshape(R.shape[:-2] + (4,))
def matrices(q): x, y, z, w = np.moveaxis(q, -1, 0); return np.stack([np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], -1), np.stack([2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], -1), np.stack([2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1)], -2)
def even(q):       # neighbours in time on the same side
    for i in range(1, len(q)): s = np.sign((q[i] * q[i - 1]).sum(-1, keepdims=True)); q[i] *= np.where(s == 0, 1, s)
    return q
def world(L):
    G = np.empty_like(L)
    for i, p in enumerate(PAR): G[:, i] = L[:, i] if p < 0 else G[:, p] @ L[:, i]
    return G
SOLE = {}
for s in 'LR': a, t = JB[IDX['foot' + s]], JB[IDX['toes' + s]]; SOLE[s] = (np.array([A3(a[0], 0, a[2] - .055), A3(t[0], 0, t[2])]) - a, np.array([A3(t[0], 0, t[2] + .075)]) - t)
def lowest(G):
    """How far below the hips the lowest bit of shoe is."""
    P = np.zeros((len(G), len(BONES), 3)); low = np.full(len(G), 9.0)
    for i, p in enumerate(PAR):
        if p >= 0: P[:, i] = P[:, p] + (G[:, p] @ (JB[i] - JB[p]))
    for s in 'LR':
        for bone, pts in (('foot' + s, SOLE[s][0]), ('toes' + s, SOLE[s][1])):
            for q in pts: low = np.minimum(low, (P[:, IDX[bone]] + G[:, IDX[bone]] @ q)[:, 1])
    return low
def clip(name, src, a, b, kind, face=None):
    G, P = bvh(src); A = rest_turns(G, P); step = int(RAW / FPS); f = np.arange(1 + int(a * RAW), min(1 + int(b * RAW), len(P['Hips'])), step)
    M = np.stack([G[FROM[n]][f] @ G[FROM[n]][0].T @ A[n] for n in IDX], 1); scale = HIP / np.linalg.norm(P['LeftUpLeg'][0] - P['LeftFoot'][0]) * (np.linalg.norm(JB[IDX['thighL']] - JB[IDX['footL']]) / HIP); at = P['Hips'][f] * scale
    C = M[:, IDX['chest']]
    for s_, side in (('L', 1), ('R', -1)):       # the database's shoulders are wide, so its arms would hang inside these hips; and a collarbone helps every arm along a little
        out = C @ turn(A3(0, 0, 1), math.radians(8 * side)) @ np.transpose(C, (0, 2, 1))
        for n_ in ('arm', 'fore', 'hand'): M[:, IDX[n_ + s_]] = out @ M[:, IDX[n_ + s_]]
        q_ = quats(np.transpose(C, (0, 2, 1)) @ M[:, IDX['arm' + s_]]); q_ *= np.sign(q_[:, 3:]); ang = 2 * np.arccos(np.clip(q_[:, 3], -1, 1)); ax = unit(q_[:, :3]); ax = unit(ax * [.35, .6, 1]); h_ = ang * .20 / 2; M[:, IDX['shoulder' + s_]] = C @ matrices(np.c_[ax * np.sin(h_)[:, None], np.cos(h_)])
    L = np.stack([M[:, i] if p < 0 else np.transpose(M[:, p], (0, 2, 1)) @ M[:, i] for i, p in enumerate(PAR)], 1); q = even(quats(L)); q = unit(gaussian_filter1d(q, .7, axis=0)); n = len(q); feel = np.r_[[IDX[x] for x in ('thighL', 'thighR', 'shinL', 'shinR', 'armL', 'armR', 'foreL', 'foreR', 'spine', 'head')]]
    if kind == 'seat':       # only the part spent sitting down
        h_ = -lowest(world(matrices(q))) / HIP; down = h_ < np.percentile(h_, 25) + .05; runs, c0 = [], None
        for i_, d_ in enumerate(np.r_[down, False]):
            if d_ and c0 is None: c0 = i_
            if not d_ and c0 is not None: runs.append((i_ - c0, c0)); c0 = None
        ln, c0 = max(runs); c1 = c0 + ln - int(.35 * FPS); c0 += int(.35 * FPS); q, at, M = q[c0:c1], at[c0:c1], M[c0:c1]; n = len(q)
    if kind != 'once':
        lo, hi = (int(.75 * FPS), int(1.7 * FPS)) if kind == 'walk' else (int(min(n / FPS * .62, 9) * FPS), int(min(n / FPS, 16) * FPS)); best = (9e9, 0, n - 1); lo = min(lo, int(n * .7)); pose = q[:, feel].reshape(n, -1); vel = np.gradient(pose, axis=0) * 5; hy = at[:, 1:2] / HIP * 3; key = np.c_[pose, vel, hy]
        for s in range(4, n - lo, 1 if kind == 'walk' else 2):
            e = np.arange(s + lo, min(s + hi, n - 1)); 
            if len(e): d = ((key[e] - key[s]) ** 2).sum(1) + (0 if kind == 'walk' else (e[-1] - e) * 2e-4 + np.array([max(np.ptp(at[s:x, 0]), np.ptp(at[s:x, 2])) for x in e]) * 2.0); k = int(d.argmin()); best = min(best, (float(d[k]), s, int(e[k])))
        err, s, e = best; blend = min(int(.22 * FPS) if kind == 'walk' else int(.5 * FPS), s, (e - s) // 3); T = e - s; q2 = q[s:e].copy(); at2 = at[s:e].copy(); step_ = at[e] - at[s]
        for k in range(blend):       # the last moments lean towards the moments just before the start
            w = (k + 1) / (blend + 1); w = w * w * (3 - 2 * w); i = T - blend + k; o = q[s - blend + k]; o = o * np.sign((o * q2[i]).sum(-1, keepdims=True)); q2[i] = unit(q2[i] * (1 - w) + o * w); at2[i] = at2[i] * (1 - w) + (at[s - blend + k] + step_) * w
        q, at = q2, at2
    else: err, T, step_ = 0.0, n, A3(0, 0, 0)
    time = np.arange(T) / FPS; speed = 0.0; M = matrices(q); H = M[:, 0]
    if kind == 'walk': go = math.atan2(step_[0], step_[2]); speed = math.hypot(step_[0], step_[2]) / (T / FPS) / HIP; at = at - np.outer(np.arange(T) / T, step_ * [1, 0, 1])
    else: fw = H[:, :, 2].mean(0) if kind != 'once' else H[-1, :, 2]; go = math.atan2(fw[0], fw[2])
    if face is not None: go += math.radians(face)
    R = turn(A3(0, 1, 0), -go); M[:, 0] = R @ M[:, 0]; at = (at - at.mean(0) * [1, 0, 1]) @ R.T; low = -lowest(world(M)); base = np.median(at[:, 1] - low)
    y = low if kind != 'jump' else np.maximum(at[:, 1] - np.percentile(at[:, 1] - low, 12), low); y = gaussian_filter1d(y, .8, mode='wrap' if kind != 'once' else 'nearest'); at[:, 1] = np.maximum(y, low - .004); q = even(quats(M)); print(f'{name:16s} {src} {T / FPS:5.2f} s  join {err:6.3f}  speed {speed * HIP:4.2f} m/s  hips {at[:, 1].min() / HIP:.2f}-{at[:, 1].max() / HIP:.2f}  drift {np.ptp(at[:, 0]):.2f} {np.ptp(at[:, 2]):.2f}'); return q, at / HIP, speed
if __name__ == '__main__':
    P_ = Pack(OUT, 'The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.'); info, anims = {}, []; only = sys.argv[3].split(',') if len(sys.argv) > 3 else None
    for name, m in MOVES.items():
        if only and name not in only: continue
        q, at, speed = clip(name, *m); loop = m[3] != 'once'
        if loop: q = np.concatenate([q, q[:1]]); at = np.concatenate([at, at[:1]]); q = even(q)
        t = P_.acc((np.arange(len(q)) / FPS).astype('<f4').reshape(-1, 1), 'SCALAR', box=True); S, C = [], []
        for i, b in enumerate(BONES):
            S.append({'input': t, 'output': P_.acc(np.round(q[:, i], 4).astype('<f4'), 'VEC4'), 'interpolation': 'LINEAR'}); C.append({'sampler': len(S) - 1, 'target': {'node': i, 'path': 'rotation'}})
        S.append({'input': t, 'output': P_.acc(np.round(at, 4).astype('<f4'), 'VEC3'), 'interpolation': 'LINEAR'}); C.append({'sampler': len(S) - 1, 'target': {'node': 0, 'path': 'translation'}}); anims.append({'name': name, 'samplers': S, 'channels': C}); info[name] = {'length': round((len(q) - 1) / FPS, 3), 'speed': round(speed, 4), 'loop': loop}
    # a small skeleton that the clips are written for; its one triangle is never drawn
    for i, (n, par, _, _) in enumerate(BONES): kids = [k for k, b in enumerate(BONES) if b[1] == n]; P_.nodes.append({'name': n, 'translation': np.round((JB[i] - (JB[PAR[i]] if par else 0)) / HIP, 5).tolist(), **({'children': kids} if kids else {})})
    inv = np.tile(np.eye(4), (len(BONES), 1, 1)); inv[:, :3, 3] = -JB / HIP; P_.accs.append({'bufferView': P_.view(inv.transpose(0, 2, 1).astype('<f4').reshape(-1, 16)), 'componentType': 5126, 'count': len(BONES), 'type': 'MAT4'}); ibm = len(P_.accs) - 1
    v = np.zeros((3, 3), '<f4'); v[1, 0] = v[2, 1] = .001; P_.meshes.append({'name': 'nothing', 'primitives': [{'attributes': {'POSITION': P_.acc(v, 'VEC3', 34962, box=True), 'JOINTS_0': P_.acc(np.zeros((3, 4), '<u2'), 'VEC4', 34962, comp=5123), 'WEIGHTS_0': P_.acc(np.tile([1, 0, 0, 0], (3, 1)).astype('<f4'), 'VEC4', 34962)}, 'indices': P_.acc(np.arange(3).astype('<u2'), 'SCALAR', 34963, comp=5123)}]}); P_.nodes.append({'name': 'nothing', 'mesh': 0, 'skin': 0}); P_.nodes.append({'name': 'moves', 'children': [0, len(BONES)]}); P_.save('moves'); f = os.path.join(OUT, 'moves.gltf'); d = json.load(open(f)); d['skins'] = [{'inverseBindMatrices': ibm, 'skeleton': 0, 'joints': list(range(len(BONES)))}]; d['scenes'] = [{'nodes': [len(P_.nodes) - 1]}]; d['animations'] = anims; json.dump(d, open(f, 'w')); json.dump(info, open(os.path.join(OUT, 'moves.json'), 'w'), indent=1); print(os.path.getsize(os.path.join(OUT, 'moves.bin')) // 1024, 'kB')
