"""Farm animals with their movements, from 0 A.D. by Wildfire Games (CC BY-SA 3.0): made to real size, rounder, facing south.
   python3 make_animals.py <project folder> <0 A.D. art folder>   ->  assets/animals/<name>.gltf, animals.json"""
import json, math, os, sys
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
import dae
OUT = os.path.abspath(sys.argv[1]); ART = sys.argv[2]; DIR = os.path.join(OUT, 'assets/animals'); Q = 'animation/quadraped/'; S = 'meshes/skeletal/'; X = 'textures/skins/skeletal/'
# name: shape, height at the back in metres or full length, coats, clips, how often to round it off
KINDS = {
    'cow': (S + 'cattle_female_a.dae', ('long', 2.35), ['animal_cattle_black_and_white.png', 'animal_zebu_white_and_brown.png', 'animal_cattle_beige.png'], {'idle': 'bovidae_idle_a', 'idle2': 'bovidae_idle_c', 'graze': 'bovidae_feeding', 'walk': 'bovidae_walk_relax', 'run': 'bovidae_run'}, 1),
    'sheep': (S + 'sheep.dae', ('long', 1.30), ['animal_sheep_no_player_color_a.dds'], {'idle': 'sheep_idle_01', 'graze': 'sheep_idle_02', 'walk': 'sheep_walk', 'run': 'sheep_run'}, 2),
    'pig': (S + 'pig.dae', ('long', 1.45), ['animal_pig_01.png', 'animal_pig_02.png', 'animal_pig_03.png'], {'idle': 'animal_pig_idle_01', 'idle2': 'animal_pig_idle_03', 'graze': 'animal_pig_feeding_01', 'walk': 'animal_pig_walk_01', 'run': 'animal_pig_run_01'}, 2),
    'piglet': (S + 'animal_piglet.dae', ('long', 0.66), ['animal_pig_01.png'], {'idle': 'animal_piglet_idle_01', 'idle2': 'animal_piglet_idle_03', 'graze': 'animal_piglet_feeding_01', 'walk': 'animal_piglet_walk_01', 'run': 'animal_piglet_run_01'}, 2),
    'chicken': (S + 'chicken.dae', ('tall', 0.46), ['animal_chicken.dds', 'animal_chicken_b.dds'], {'idle': 'chicken_idle_01', 'graze': 'chicken_idle_02', 'idle2': 'chicken_idle_03', 'walk': 'chicken_walk', 'run': 'chicken_run_01'}, 2),
    'donkey': (S + 'donkey.dae', ('long', 1.95), ['animal_donkey.dds'], {'idle': 'donkey_idle_01', 'walk': 'donkey_walk_01'}, 2),
    'dog': (S + 'mastiff_no_spikes.dae', ('long', 1.35), ['brit/mastiff_b_01.png', 'brit/mastiff_b_02.png'], {'idle': 'mastiff_idle', 'idle2': 'mastiff_idle_shake', 'run': 'mastiff_run'}, 1),
    'rabbit': (S + 'rabbit_01.dae', ('long', 0.44), ['animal_rabbit_05.png', 'animal_rabbit_01.png'], {'idle': 'rabbit_idle_01', 'graze': 'rabbit_idle_02', 'walk': 'rabbit_walk'}, 2),
    # the jungle island
    'elephant': (S + 'elephant_asian_male.dae', ('tall', 3.05), ['animal-elephant-asian-base.png'], {'idle': 'elephant_asian_idle_01', 'idle2': 'elephant_asian_idle_02', 'graze': 'elephant_asian_idle_03', 'walk': 'elephant_asian_walk', 'run': 'elephant_asian_run'}, 1),
    'calf': (S + 'elephant_african_baby.dae', ('tall', 1.22), ['animal-elephant-base-baby.dds'], {'idle': 'elephant_infant_idle_01', 'idle2': 'elephant_infant_idle_02', 'graze': 'elephant_infant_idle_03', 'walk': 'elephant_infant_walk', 'run': 'elephant_infant_run'}, 1),
    'giraffe': (S + 'giraffe_adult.dae', ('tall', 5.1), ['animal_giraffe.png', 'animal_giraffeb.png'], {'idle': 'giraffe_adult_idle_01', 'idle2': 'giraffe_adult_idle_02', 'graze': 'giraffe_adult_idle_03', 'walk': 'giraffe_adult_walk', 'run': 'giraffe_adult_run'}, 1),
    'giraffelet': (S + 'giraffe_infant.dae', ('tall', 2.3), ['animal_giraffe.png'], {'idle': 'giraffe_infant_idle_01', 'graze': 'giraffe_infant_idle_02', 'walk': 'giraffe_infant_walk', 'run': 'giraffe_infant_run'}, 1),
    'hippo': (S + 'fauna_hippopotamus.dae', ('long', 3.5), ['fauna_hippopotamus_01.png', 'fauna_hippopotamus_02.png'], {'idle': 'hippopotamus_idle_01', 'idle2': 'hippopotamus_idle_02', 'graze': 'hippopotamus_idle_06', 'walk': 'hippopotamus_walk', 'run': 'hippopotamus_trot'}, 1),
    'crocodile': (S + 'Croc.dae', ('long', 3.6), ['animal_crocodile.png'], {'idle': 'Croc_idle1', 'idle2': 'Croc_idle2', 'walk': 'Croc_walk', 'run': 'Croc_run'}, 1),
    'zebra': (S + 'zebra.dae', ('long', 2.35), ['animal_zebra.dds'], {'idle': 'zebra_idle', 'walk': 'zebra_walk', 'run': 'zebra_run'}, 1),
    'peacock': (S + 'peacock.dae', ('long', 1.9), ['animal_peacock.png'], {'idle': 'peacock_idle', 'graze': 'peacock_feeding', 'walk': 'peacock_walk'}, 1),
    'tiger': (S + 'tiger.dae', ('long', 2.7), ['animal_tiger.png'], {'idle': 'feline_idle_01', 'idle2': 'feline_idle_02', 'graze': 'feline_idle_03', 'walk': 'feline_walk', 'run': 'feline_run'}, 1),
    'rhino': (S + 'rhino.dae', ('long', 3.6), ['animal_rhino.png'], {'idle': 'rhino_idle', 'idle2': 'rhino_idle2', 'walk': 'rhino_walk', 'run': 'rhino_run'}, 1),
    # the open sea
    'whale': (S + 'whale_fin.dae', ('long', 17.0), ['animal_whale_fin.png'], {'idle': '../other/whale_fin_idle_a', 'idle2': '../other/whale_fin_idle_b', 'graze': '../other/whale_fin_idle_c', 'walk': '../other/whale_fin_idle_d'}, 2),
    'shark': (S + 'shark.dae', ('long', 3.6), ['animal_shark.dds', 'animal_sharkdark.dds'], {'idle': '../other/shark_idle', 'walk': '../other/shark_walk', 'run': '../other/shark_run'}, 2),
}
INFO = {}
WIDE = {'whale': 1.45, 'cow': 1.12, 'sheep': 1.45, 'pig': 1.2, 'piglet': 1.2, 'chicken': 1.12, 'donkey': 1.1, 'dog': 1.1}       # well fed


def quat(m):
    t = np.trace(m); q = np.zeros(4)
    if t > 0: s = math.sqrt(t + 1) * 2; q[:] = [(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, s / 4]
    else: i = int(np.argmax(np.diag(m))); j, k = (i + 1) % 3, (i + 2) % 3; s = math.sqrt(max(1 + m[i, i] - m[j, j] - m[k, k], 1e-12)) * 2; q[i] = s / 4; q[j] = (m[j, i] + m[i, j]) / s; q[k] = (m[k, i] + m[i, k]) / s; q[3] = (m[k, j] - m[j, k]) / s
    return q / np.linalg.norm(q)
def polar(m): u, s, v = np.linalg.svd(m); r = u @ np.diag([1, 1, np.sign(np.linalg.det(u @ v))]) @ v; return r


class Rig:
    """a skeleton as a file has it: names, parents, and where every joint is at any time"""
    def __init__(self, d):
        self.d = d; self.names, self.par, self.rest, self.root, self.ids = [], [], [], [], []
        def go(n, W, p):
            L = d.local(n)
            if n.get('type') == 'JOINT':
                i = len(self.names); self.names.append((n.get('sid') or n.get('name') or n.get('id')).replace('-node', '')); self.par.append(p); self.rest.append(L); self.root.append(W if p < 0 else None); self.ids.append(n.get('id')); [go(c, None, i) for c in n.findall('node')]
            else: [go(c, (W if W is not None else np.eye(4)) @ L, p) for c in n.findall('node')]
        for n in d.r.findall('.//visual_scene/node'): go(n, np.eye(4), -1)
        self.track = {}; self.t0, self.t1 = 1e9, -1e9
        for c in d.r.iter('channel'):
            who, what = c.get('target').split('/')[:2]
            if what not in ('transform', 'matrix') or who not in self.ids: continue
            s = d.ids[c.get('source').lstrip('#')]; ii = {i.get('semantic'): i.get('source') for i in s.findall('input')}; t = np.atleast_1d(d.src(ii['INPUT'])); o = np.asarray(d.src(ii['OUTPUT'])).reshape(-1, 4, 4); self.track[self.ids.index(who)] = (t, o)
            if len(t) > 1: self.t0, self.t1 = min(self.t0, t[0]), max(self.t1, t[-1])
    def world(self, t=None):
        W = []
        for i in range(len(self.names)):
            L = self.rest[i]
            if t is not None and i in self.track:
                T, O = self.track[i]; k = np.clip(np.searchsorted(T, t) - 1, 0, len(T) - 2) if len(T) > 1 else 0
                if len(T) > 1: f = np.clip((t - T[k]) / max(T[k + 1] - T[k], 1e-9), 0, 1); L = np.eye(4); a, b = O[k], O[k + 1]; L[:3, :3] = polar(a[:3, :3] * (1 - f) + b[:3, :3] * f) * np.cbrt(abs(np.linalg.det(a[:3, :3]))); L[:3, 3] = a[:3, 3] * (1 - f) + b[:3, 3] * f
                else: L = O[0]
            W.append((self.root[i] if self.par[i] < 0 else W[self.par[i]]) @ L)
        return W


def rounder(P, U, W, T, own):
    """One step of Loop subdivision on the welded shape; pictures and skin weights follow the edges."""
    _, first, weld = np.unique(np.round(P, 5), axis=0, return_index=True, return_inverse=True); weld = weld.reshape(-1); B = P[first]; F = weld[T]; n = len(B); E = {}; edge = lambda a, b: (a, b) if a < b else (b, a)
    for f in F:
        for k in range(3): E.setdefault(edge(f[k], f[(k + 1) % 3]), []).append(f[(k + 2) % 3])
    nb = [[] for _ in range(n)]; rim = [[] for _ in range(n)]
    for (a, b), o in E.items():
        nb[a].append(b); nb[b].append(a)
        if len(o) != 2: rim[a].append(b); rim[b].append(a)
    N = np.zeros_like(B)
    for i in range(n):
        k = len(nb[i])
        if len(rim[i]) >= 2: N[i] = B[i] * .75 + (B[rim[i][0]] + B[rim[i][1]]) * .125 if len(rim[i]) == 2 else B[i]
        elif k: be = 3 / 16 if k == 3 else 3 / (8 * k); N[i] = B[i] * (1 - k * be) + be * B[nb[i]].sum(0)
        else: N[i] = B[i]
    new, at = {}, []
    def mid(i, j):      # a new point on the edge between two corners, one for each side of a seam in the picture
        key = edge(i, j)
        if key in new: return new[key]
        a, b = weld[i], weld[j]; o = E[edge(a, b)]; p = (B[a] + B[b]) * .375 + (B[o[0]] + B[o[1]]) * .125 if len(o) == 2 else (B[a] + B[b]) / 2; new[key] = len(P) + len(at); at.append((p, (U[i] + U[j]) / 2, (W[i] + W[j]) / 2)); return new[key]
    G = []
    for a, b, c in T: x, y, z = mid(a, b), mid(b, c), mid(c, a); G += [(a, x, z), (x, b, y), (z, y, c), (x, y, z)]
    return np.r_[N[weld], [q[0] for q in at]], np.r_[U, [q[1] for q in at]], np.r_[W, [q[2] for q in at]], np.array(G), None


def smooth(P, T):
    _, weld = np.unique(np.round(P, 4), axis=0, return_inverse=True); weld = weld.reshape(-1); f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); N = np.zeros((weld.max() + 1, 3)); [np.add.at(N, weld[T[:, k]], f) for k in range(3)]; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12); return N[weld]


def coat(f, size=512):
    im = Image.open(os.path.join(ART, X, f)).convert('RGB'); a = np.asarray(im).astype(np.float32); k = max(1, size // max(im.size))
    if k > 1: a = cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC); g = cv2.GaussianBlur(a, (0, 0), k * .8); a = a + (a - g) * 0.6
    if 'whale' in f:      # hers is brown; a fin whale is slate blue on top and white below
        l = np.clip(a.mean(-1) / 255, 0, 1); a = np.dstack([np.interp(l, (0.05, 0.30, 0.90), c) for c in ((30, 74, 236), (42, 95, 241), (58, 118, 244))])
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def cut_coat(f, k=2):      # a picture with see-through parts, larger, with the colour spread out under the clean edges
    a = np.asarray(Image.open(os.path.join(ART, X, f)).convert('RGBA')).astype(np.float32); al = a[..., 3] / 255; c = a[..., :3]
    for _ in range(14): w = cv2.blur(al, (3, 3)); s = cv2.blur(c * al[..., None], (3, 3)); e = (al < 0.05) & (w > 0.001); c[e] = (s / np.maximum(w, 1e-4)[..., None])[e]; al = np.where(e, 0.06, al)
    c = cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC); c = c + (c - cv2.GaussianBlur(c, (0, 0), k * .8)) * 0.6; full = np.clip(cv2.blur(a[..., 3] / 255, (3, 3)) * 2.4, 0, 1); b = np.clip((cv2.GaussianBlur(cv2.resize(full, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC), (0, 0), k * .4) - .5) * k * .9 + .5, 0, 1)
    return Image.fromarray(np.dstack([np.clip(c, 0, 255), b * 255]).astype(np.uint8), 'RGBA')


def wool(V, U, pic):      # red: how far along the back, green: how much wool grows there: none on the dark face and legs
    a = cv2.GaussianBlur(np.asarray(coat(pic).convert('L')).astype(np.float32) / 255, (0, 0), 5); h, w = a.shape; g = a[(np.mod(U[:, 1], 1) * (h - 1)).astype(int), (np.mod(U[:, 0], 1) * (w - 1)).astype(int)]; g = np.clip((g - .38) / .2, 0, 1); g *= np.clip((V[:, 1] - .28) / .12, 0, 1) * np.clip((.47 - V[:, 2]) / .10, 0, 1); return np.c_[np.clip((V[:, 2] + .7) / 1.4, 0, 1), g, np.zeros(len(V)), np.ones(len(V))]


for name, (shape, (how, want), coats, clips, times) in KINDS.items():
    if len(sys.argv) > 3 and name not in sys.argv[3].split(','): continue
    d = dae.load(os.path.join(ART, shape)); rig = Rig(d); ctl = [c for c in d.r.iter('controller') if c.find('skin') is not None][0]; sk = ctl.find('skin'); bsm = dae.floats(sk.find('bind_shape_matrix')).reshape(4, 4); ji = {i.get('semantic'): i.get('source') for i in sk.find('joints')}; jn = [x.replace('-node', '') for x in d.src(ji['JOINT'])]; ibm = np.asarray(d.src(ji['INV_BIND_MATRIX'])).reshape(-1, 4, 4)
    vw = sk.find('vertex_weights'); wi = {i.get('semantic'): (int(i.get('offset')), i.get('source')) for i in vw.findall('input')}; cnt = dae.ints(vw.find('vcount')); v = dae.ints(vw.find('v')).reshape(-1, len(wi)); wv = np.asarray(d.src(wi['WEIGHT'][1])).reshape(-1); names = rig.names; J = len(names); full = np.zeros((len(cnt), J)); k = 0
    look = {n: i for i, n in enumerate(names)}; look.update({x.replace('-node', ''): i for i, x in enumerate(rig.ids)})
    for i, c in enumerate(cnt):
        for q in range(c): full[i, look[jn[v[k + q, wi['JOINT'][0]]]]] += wv[v[k + q, wi['WEIGHT'][0]]]
        k += c
    full /= np.maximum(full.sum(1, keepdims=True), 1e-9); IB = [None] * J
    for a, m in zip(jn, ibm): IB[look[a]] = m
    parts = d.shape(d.ids[sk.get('source').lstrip('#')]); P = np.concatenate([q[1] for q in parts]); U = np.concatenate([q[3] for q in parts]); o = np.cumsum([0] + [len(q[1]) for q in parts]); T = np.concatenate([q[5] + o[i] for i, q in enumerate(parts)]); own = np.concatenate([q[6] for q in parts]); W = full[own]; P = (np.c_[P, np.ones(len(P))] @ bsm.T)[:, :3]
    # stand the animal in its idle pose to find out which way is up, which way is forward, and how large it is
    rigs = {c: Rig(dae.load(os.path.join(ART, Q + f + '.dae'))) for c, f in clips.items()}; UP = d.level()
    def world(r, t, up):
        Wd = r.world(t); m = {n: i for i, n in enumerate(r.names)}; out = []
        for i, n in enumerate(names): out.append(up @ Wd[m[n]] if n in m else out[rig.par[i]] @ rig.rest[i] if rig.par[i] >= 0 else d.level() @ rig.world()[i])
        return out
    rest0 = world(rigs['idle'], rigs['idle'].t0 if rigs['idle'].t1 > 0 else None, rigs['idle'].d.level()); used = [i for i in range(J) if W[:, i].max() > 0]
    for i in range(J):
        if IB[i] is None: IB[i] = np.linalg.inv(d.level() @ rig.world()[i]) @ d.level()
    pose = lambda M: sum(W[:, i:i + 1] * (np.c_[P, np.ones(len(P))] @ (M[i] @ IB[i]).T)[:, :3] for i in used); V = pose(rest0); lo, hi = V.min(0), V.max(0); size = hi - lo
    s = want / (size[2] if how == 'long' and size[2] >= size[0] else size[0] if how == 'long' else size[1]); head = [i for i, n in enumerate(names) if n.lower().endswith('head') or n.lower() == 'head' or 'head' in n.lower() or n == 'TopJaw']; hp = rest0[head[0]][:3, 3]; mid = (lo + hi) / 2; way = np.array([hp[0] - mid[0], 0, hp[2] - mid[2]]); ang = -math.atan2(way[0], way[2]) if abs(way[0]) > abs(way[2]) else (0.0 if way[2] > 0 else math.pi); ang = round(ang / (math.pi / 2)) * math.pi / 2
    A = np.diag([s, s, s, 1.0]) @ np.array([[math.cos(ang), 0, math.sin(ang), 0], [0, 1, 0, 0], [-math.sin(ang), 0, math.cos(ang), 0], [0, 0, 0, 1]]); c = (A @ np.r_[mid[0], lo[1], mid[2], 1])[:3]; A[:3, 3] -= c; Si = np.diag([1 / s, 1 / s, 1 / s, 1.0]); Sd = np.diag([s, s, s, 1.0])
    # the shape as it stands, in its own small world, and what every joint does to it
    G = lambda M: [A @ m @ Si for m in M]; bind = G(rest0)
    for i in range(J): r = polar(bind[i][:3, :3]); bind[i] = np.block([[r, bind[i][:3, 3:]], [np.zeros((1, 3)), np.ones((1, 1))]])
    V = (np.c_[V, np.ones(len(V))] @ A.T)[:, :3]; Vs, Us, Ws, Ts = V, np.c_[U[:, 0], 1 - U[:, 1]], W, T; f = np.cross(Vs[Ts[:, 1]] - Vs[Ts[:, 0]], Vs[Ts[:, 2]] - Vs[Ts[:, 0]]); vol = (Vs[Ts[:, 0]] * f).sum() / 6
    if vol < 0: Ts = Ts[:, ::-1]
    for _ in range(times): Vs, Us, Ws, Ts, _x = rounder(Vs, Us, Ws, Ts, None)
    Vs = Vs * [WIDE.get(name, 1.0), 1, 1]; Vs[:, 1] -= Vs[:, 1].min(); N = smooth(Vs, Ts)
    if name == 'peacock': cut_coat(coats[0]).save(os.path.join(DIR, 'textures', 'animal_peacock_cut.png'))
    C = Pack(DIR, 'From 0 A.D. by Wildfire Games, http://www.wildfiregames.com, CC BY-SA 3.0 (http://creativecommons.org/licenses/by-sa/3.0/); changed: size, rounder shape, sharper picture'); mats = [C.material(q, lambda: {'name': 'animal_' + os.path.splitext(os.path.basename(q))[0].replace('animal_', ''), 'pbrMetallicRoughness': {'baseColorTexture': C.image(os.path.splitext(os.path.basename(q))[0], coat(q), 90), 'metallicFactor': 0, 'roughnessFactor': 0.9}}) for q in coats]
    j = np.argsort(-Ws, 1)[:, :4]; w = np.take_along_axis(Ws, j, 1); w[w < .01] = 0; w /= w.sum(1, keepdims=True); I = Ts.reshape(-1).astype('<u4' if len(Vs) > 65535 else '<u2')
    prim = {'attributes': {'POSITION': C.acc(snap(Vs, 13).astype('<f4'), 'VEC3', 34962, box=True), 'NORMAL': C.acc(snap(N, 8).astype('<f4'), 'VEC3', 34962), 'TEXCOORD_0': C.acc(snap(Us, 13).astype('<f4'), 'VEC2', 34962), 'TEXCOORD_1': C.acc(np.c_[Vs[:, 0], Vs[:, 1]].astype('<f4'), 'VEC2', 34962), 'JOINTS_0': C.acc(j.astype('u1'), 'VEC4', 34962, comp=5121), 'WEIGHTS_0': C.acc(snap(w, 12).astype('<f4'), 'VEC4', 34962), **({'COLOR_0': C.acc(wool(Vs, Us, coats[0]).astype('<f4'), 'VEC4', 34962)} if name == 'sheep' else {})}, 'indices': C.acc(I, 'SCALAR', 34963, 5125 if I.dtype == np.dtype('<u4') else 5123), 'material': mats[0]}
    par = rig.par; loc = lambda M, i: (np.linalg.inv(M[par[i]]) @ M[i]) if par[i] >= 0 else M[i]; base = 1; C.nodes.append({'name': name, 'mesh': 0, 'skin': 0}); C.meshes.append({'name': name, 'primitives': [prim]})
    for i in range(J): L = loc(bind, i); kids = [base + q for q in range(J) if par[q] == i]; C.nodes.append({'name': names[i], 'translation': L[:3, 3].round(6).tolist(), 'rotation': quat(L[:3, :3]).round(7).tolist(), **({'children': kids} if kids else {})})
    inv = np.stack([np.linalg.inv(b).T for b in bind]).reshape(-1, 16).astype('<f4'); skin = {'joints': [base + i for i in range(J)], 'inverseBindMatrices': C.acc(inv, 'MAT4')}; anims = []; stats = {}
    # the movements, twenty-four pictures a second, seen from the pose the shape stands in
    feet = [i for i in used if bind[i][1, 3] < 0.16 * Vs[:, 1].max() + 0.02]
    for cl, r in rigs.items():
        dur = r.t1 - r.t0; n = max(2, int(round(dur * 24)) + 1); ts = np.linspace(r.t0, r.t1, n); up = r.d.level(); fr = [G(world(r, t, up)) for t in ts]; off = [np.linalg.inv(polar(G(rest0)[i][:3, :3])) @ np.eye(3) for i in range(J)]
        for M in fr:
            for i in range(J): q = np.eye(4); q[:3, :3] = polar(M[i][:3, :3]); q[:3, 3] = M[i][:3, 3]; M[i] = q
        at = C.acc((ts - ts[0]).astype('<f4').reshape(-1, 1), 'SCALAR', box=True); smp, chn = [], []; foot = np.array([[M[i][:3, 3] for i in feet] for M in fr])
        for i in range(J):
            L = [loc(M, i) for M in fr]; qs = np.array([quat(q[:3, :3]) for q in L])
            for z in range(1, n): qs[z] = -qs[z] if qs[z] @ qs[z - 1] < 0 else qs[z]
            tr = np.array([q[:3, 3] for q in L]); rest = loc(bind, i)
            if np.abs(np.abs(qs @ quat(rest[:3, :3])) - 1).max() > 1e-7 or cl == 'idle': smp.append({'input': at, 'output': C.acc(snap(qs, 15).astype('<f4'), 'VEC4')}); chn.append({'sampler': len(smp) - 1, 'target': {'node': base + i, 'path': 'rotation'}})
            if np.abs(tr - rest[:3, 3]).max() > 5e-4: smp.append({'input': at, 'output': C.acc(snap(tr, 14).astype('<f4'), 'VEC3')}); chn.append({'sampler': len(smp) - 1, 'target': {'node': base + i, 'path': 'translation'}})
        anims.append({'name': cl, 'samplers': smp, 'channels': chn}); st = {'length': round(dur, 3)}
        if cl in ('walk', 'run') and len(feet): y = foot[:, :, 1]; vz = np.gradient(foot[:, :, 2], ts, axis=0); down = y < y.min(0) + 0.25 * np.ptp(y, axis=0) + 1e-4; st['pace'] = round(float(-np.median(vz[down])), 2)
        stats[cl] = st
    C.accs = C.accs; C.info[name] = {'tris': len(Ts)}; extra = {'clips': stats, 'coats': [C.mats[m]['name'] for m in mats], 'size': np.ptp(Vs, axis=0).round(3).tolist(), 'joints': names}; f = name
    root = [base + i for i in range(J) if par[i] < 0]; doc_nodes = C.nodes; C.nodes = C.nodes + [{'name': name + '_root', 'children': [0] + root}]
    C.save(name); p = os.path.join(DIR, name + '.gltf'); g = json.load(open(p)); g['skins'] = [skin]; g['animations'] = anims; g['scenes'] = [{'nodes': [len(C.nodes) - 1]}]; json.dump(g, open(p, 'w')); os.remove(os.path.join(DIR, name + '.json')); INFO[name] = extra
    print(name, extra['size'], len(Ts), 'triangles', len(Vs), 'points', J, 'joints', stats, 'turn', round(math.degrees(ang)), 'bin', len(C.blob) // 1024, 'kB')
f = os.path.join(DIR, 'animals.json'); old = json.load(open(f)) if os.path.exists(f) else {}; old.update(INFO); json.dump(old, open(f, 'w'), indent=0)
