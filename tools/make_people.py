"""Townspeople: MakeHuman's free body, shapes, clothes and hair, fitted to each other, recoloured, and tied to one small skeleton.
   python3 make_people.py <project folder> [name,name]      ->  assets/people
Sources (see ATTRIBUTION.md): the base body, shapes, joints and weights from makehumancommunity/makehuman; clothes, hair, eyes and skins, older and smaller copies
of the same system assets, from the npm package makehuman-data. All of it CC0. Whatever clothes cover is cut away, from the body and from its picture."""
import functools, json, math, os, re, subprocess, sys, tempfile
import cv2
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from glb import Pack, snap
OUT = os.path.join(os.path.abspath(sys.argv[1]), 'assets/people'); ONLY = sys.argv[2].split(',') if len(sys.argv) > 2 else None
SRC = os.environ.get('HS_PEOPLE_SOURCE','./thirdparty/people/'); MH = SRC + 'mh/makehuman/data/'; NP = SRC + 'mhd/package/public/data/'; NODE = os.path.join(HERE,'node') + os.sep
A3 = lambda *v: np.array(v, float); unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)

# ---- the base body ----------------------------------------------------------------------------------------------
V0, VT, F0, FT, _on = [], [], [], [], False
for l in open(MH + '3dobjs/base.obj'):
    if l.startswith('v '): V0.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('vt '): VT.append([float(x) for x in l.split()[1:3]])
    elif l.startswith('g '): _on = l.split()[1] == 'body'
    elif l.startswith('f ') and _on: q = [p.split('/') for p in l.split()[1:]]; F0.append([int(p[0]) - 1 for p in q]); FT.append([int(p[1]) - 1 for p in q])
V0, VT, F0, FT = np.array(V0), np.array(VT), np.array(F0), np.array(FT); N = len(V0)

@functools.lru_cache(None)
def target(name):
    a = np.array([[float(x) for x in l.split()] for l in open(MH + 'targets/' + name + '.target') if l.strip() and l[0] != '#']).reshape(-1, 4); return a[:, 0].astype(int), a[:, 1:4]
def three(x, word): x = min(max(x, 0.0), 1.0); return [(p + word, w) for p, w in (('min', max(1 - 2 * x, 0)), ('average', 1 - abs(2 * x - 1)), ('max', max(2 * x - 1, 0))) if w > 0.001]
def body(p):
    """The shape of somebody of a given height in metres."""
    lo, hi = 0.0, 1.0
    for _ in range(9):
        mid = (lo + hi) / 2; v = shape({**p, 'height': mid}); h = (v[F0].reshape(-1, 3)[:, 1].max() - v[F0].reshape(-1, 3)[:, 1].min()) * .1; lo, hi = (mid, hi) if h < p['tall'] else (lo, mid)
    return v
def shape(p):
    v = V0.copy()
    def add(name, w):
        if abs(w) > 0.001: i, d = target(name); v[i] += d * w
    for age, a in (('young', 1 - p['old']), ('old', p['old'])):
        for race, r in p['race'].items(): add(f"macrodetails/{race}-{p['sex']}-{age}", a * r)
        for m, x in three(p['muscle'], 'muscle'):
            for w, y in three(p['weight'], 'weight'):
                add(f"macrodetails/universal-{p['sex']}-{age}-{m}-{w}", a * x * y); h = p['height'] * 2 - 1
                add(f"macrodetails/height/{p['sex']}-{age}-{m}-{w}-{'max' if h > 0 else 'min'}height", a * x * y * abs(h)); add(f"macrodetails/proportions/{p['sex']}-{age}-{m}-{w}-idealproportions", a * x * y * 0.35)
    for k, w in {**p.get('face', {}), **{'expression/units/caucasian/' + k: w * p.get('smile', 1) for k, w in (('mouth-corner-puller', .55), ('eyebrows-left-inner-up', .25), ('eyebrows-right-inner-up', .25), ('eyebrows-left-up', .2), ('eyebrows-right-up', .2))}}.items(): add(k, w)      # nobody should look as cross as the plain face does
    return v

# ---- the skeleton: 21 bones, all standing straight, so that every move is a turn from the same pose --------------
SKEL = json.load(open(MH + 'rigs/default.mhskel')); WEI = json.load(open(MH + 'rigs/default_weights.mhw'))['weights']
BONES = [('hips', None, 'spine05____head', r'root|pelvis.*|spine05'), ('spine', 'hips', 'spine04____head', r'spine0[43]'), ('chest', 'spine', 'spine02____head', r'spine0[12]|breast.*'), ('neck', 'chest', 'neck01____head', r'neck.*'), ('head', 'neck', 'head____head', None)]
for s in 'LR':
    BONES += [('shoulder' + s, 'chest', f'clavicle.{s}____head', rf'(clavicle|shoulder01)\.{s}'), ('arm' + s, 'shoulder' + s, f'upperarm01.{s}____head', rf'upperarm0.\.{s}'), ('fore' + s, 'arm' + s, f'lowerarm01.{s}____head', rf'lowerarm0.\.{s}'), ('hand' + s, 'fore' + s, f'wrist.{s}____head', rf'(wrist|metacarpal.|finger.-.)\.{s}'),
              ('thigh' + s, 'hips', f'upperleg01.{s}____head', rf'upperleg0.\.{s}'), ('shin' + s, 'thigh' + s, f'lowerleg01.{s}____head', rf'lowerleg0.\.{s}'), ('foot' + s, 'shin' + s, f'foot.{s}____head', rf'foot\.{s}'), ('toes' + s, 'foot' + s, f'toe2-1.{s}____head', rf'toe.-.\.{s}')]
IDX = {b[0]: i for i, b in enumerate(BONES)}; W22 = np.zeros((N, len(BONES)))
for b, rows in WEI.items():
    k = next((IDX[n] for n, _, _, r in BONES if r and re.fullmatch(r, b)), IDX['head']); a = np.array(rows); W22[a[:, 0].astype(int), k] += a[:, 1]
_none = W22.sum(1) < 1e-6; W22[_none, IDX['hips']] = 1; W22 /= W22.sum(1, keepdims=True)
def joint(v, name): return v[SKEL['joints'][name]].mean(0)
def turn(axis, a): x, y, z = unit(axis); c, s = math.cos(a), math.sin(a); K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]]); return np.eye(3) + s * K + (1 - c) * K @ K
def relax(v):
    """Curls the fingers a little, as they hang when nobody thinks about them."""
    out = v.copy()
    for s in 'LR':
        J = {f: [joint(v, f'finger{f}-{k}.{s}____head') for k in (1, 2, 3)] + [joint(v, f'finger{f}-3.{s}____tail')] for f in range(1, 6)}
        palm = np.zeros(3)
        for f in (2, 3, 4, 5): d = unit(J[f][1] - J[f][0]); e = J[f][3] - J[f][0]; palm += e - d * (e @ d)
        palm = unit(palm); far = unit(J[3][0] - joint(v, f'wrist.{s}____head')); mid = J[3][0]
        for f, bend in ((1, (4, 10, 14)), (2, (16, 26, 16)), (3, (22, 30, 18)), (4, (26, 34, 20)), (5, (30, 36, 22))):
            R, t = np.eye(3), np.zeros(3)
            for k in (1, 2, 3):
                d = unit(J[f][k] - J[f][k - 1]); ax = np.cross(d, palm); r = turn(ax, math.radians(bend[k - 1])); c = J[f][k - 1]
                if k == 1 and f != 3 and f != 1: r = r @ turn(palm, math.radians({2: 5, 4: -4, 5: -9}[f]) * (1 if np.cross(palm, far) @ (J[2][0] - J[5][0]) < 0 else -1))      # and draws them together
                R2 = R @ r; t2 = R @ (c - r @ c) + t; R, t = R2, t2; rows = np.array(WEI.get(f'finger{f}-{k}.{s}', []))
                if len(rows): i = rows[:, 0].astype(int); w = rows[:, 1:2]; out[i] += w * ((v[i] @ R.T + t) - v[i])
    return out

# ---- clothes, shoes, hair, eyes: each point hangs from three points of the body ----------------------------------
@functools.lru_cache(None)
def proxy(kind, name):
    d = json.load(open(f'{NP}proxies/{kind}/{name}/{name}.json')); f = d['faces']; quads, tq, i = [], [], 0
    while i < len(f):
        t = f[i]; n = 4 if t & 1 else 3; p = f[i + 1:i + 1 + n]; i += 1 + n + (1 if t & 2 else 0); u = f[i:i + n] if t & 8 else p; i += n if t & 8 else 0; i += n if t & 32 else (1 if t & 16 else 0); quads.append(p if n == 4 else p + [p[2]]); tq.append(u if n == 4 else u + [u[2]])
    gone = np.array(d['metadata'].get('deleteVerts') or np.zeros(N), bool); return np.array(d['ref_vIdxs']), np.array(d['weights'], float), np.array(d['offsets'], float), np.array(quads), np.array(tq), np.array(d['uvs'][0], float).reshape(-1, 2), gone
def normals(v, q):
    n = np.zeros_like(v); a = np.cross(v[q[:, 2]] - v[q[:, 0]], v[q[:, 3]] - v[q[:, 1]])
    for k in range(4): np.add.at(n, q[:, k], a)
    return unit(n)
def split(v, n, W, uv, q, tq):
    """One point for each pair of place and picture place; quads into triangles."""
    key = np.stack([q.reshape(-1), tq.reshape(-1)], 1); u, inv = np.unique(key, axis=0, return_inverse=True); f = inv.reshape(-1, 4); t = np.r_[f[:, [0, 1, 2]], f[:, [0, 2, 3]]]; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]; return [v[u[:, 0]], n[u[:, 0]], uv[u[:, 1]].copy(), t, W[u[:, 0]], u[:, 0]]
def slim(part, ratio, err=0.004):
    """Fewer triangles where nobody will miss them."""
    v, n, uv, t, W, src = part; d = tempfile.mkdtemp(); at = np.c_[n * 0.5, uv * 4.0].astype('<f4'); v.astype('<f4').tofile(d + '/p'); at.tofile(d + '/a'); t.astype('<u4').tofile(d + '/i')
    subprocess.run(['node', NODE + 'slim.mjs', d, str(ratio), str(err)], check=True); t = np.fromfile(d + '/o', '<u4').reshape(-1, 3); used = np.unique(t); back = np.full(len(v), -1); back[used] = np.arange(len(used)); return [v[used], n[used], uv[used], back[t], W[used], src[used]]

def pieces(q, n):
    """Which loose piece of a garment each of its points belongs to: a jacket and the trousers under it are two pieces."""
    top = np.arange(n)
    while True:
        m = top[q].min(1); new = top.copy(); [np.minimum.at(new, q[:, k], m) for k in range(4)]; new = new[new]
        if (new == top).all(): return top
        top = new

# ---- pictures ----------------------------------------------------------------------------------------------------
def load(path, size): im = Image.open(path).convert('RGBA'); im = im.resize((size, size), Image.LANCZOS) if im.size != (size, size) else im; return np.asarray(im).astype(np.float32) / 255
def where_is(part, size, value):
    """Paints a number for each point (its height, say) into the part's own picture."""
    v, n, uv, t = part[:4]; img = np.full((size, size), np.nan, np.float32); p = np.round(uv * [size, size]).astype(np.int32)
    for a in t: cv2.fillConvexPoly(img, p[a], float(value[a].mean()))
    return img
def colour(img, mask, to, keep=0.12, most=2.2):
    """Gives a piece of cloth another colour and keeps its folds, seams and stripes."""
    g = img[..., :3] @ A3(.3, .59, .11); m = np.median(g[mask]); k = np.clip(g / max(m, 1e-3), 0, most)[..., None]; to = np.array([int(to[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255; new = to * (k if m > 0.12 else 0.55 + 0.45 * np.clip(k, 0, 2)); img[..., :3] = np.where(mask[..., None], np.clip(new * (1 - keep) + img[..., :3] * keep, 0, 1), img[..., :3]); return img
def no_badge(img):
    """Paints over the round badge on the shirts: finds its orange figure, then smooths away everything inside its ring."""
    m = ((img[..., 0] > img[..., 2] + .15) & (img[..., 0] > .4)).astype(np.uint8); n, lab, st, mid = cv2.connectedComponentsWithStats(cv2.dilate(m, np.ones((7, 7), np.uint8)))
    for k in range(1, n):
        w, h = st[k, 2], st[k, 3]
        if 12 < w < 90 and 16 < h < 90 and st[k, 4] > 180:
            hole = np.zeros(m.shape, np.uint8); cv2.circle(hole, tuple(int(v) for v in mid[k]), int(max(w, h) * 1.02) + 6, 1, -1); near = cv2.dilate(hole, np.ones((41, 41), np.uint8)) > 0; ring = near & (hole == 0); tone = np.median(img[..., :3][ring], 0); ok = ring & (np.abs(img[..., :3] - tone).max(-1) < .12)      # cloth of the usual colour round about
            f = cv2.GaussianBlur(img[..., :3] * ok[..., None], (0, 0), 14); g = cv2.GaussianBlur(ok.astype(np.float32), (0, 0), 14)[..., None]; soft = cv2.GaussianBlur(hole.astype(np.float32), (0, 0), 2.5)[..., None]; img[..., :3] = img[..., :3] * (1 - soft) + np.where(g > 1e-3, f / np.maximum(g, 1e-3), tone) * soft
    return img
def spread(img, mask, n=12):
    """Lets colours run over the edge of what is used, so that no seam shows from far away."""
    img = img.copy(); m = mask.copy()
    for _ in range(n):
        k = np.ones((3, 3), np.float32); w = cv2.filter2D(m.astype(np.float32), -1, k, borderType=cv2.BORDER_CONSTANT); s = cv2.filter2D(img * m[..., None], -1, k, borderType=cv2.BORDER_CONSTANT); new = (w > 0) & ~m; img[new] = s[new] / w[new][:, None]; m |= new
    return img

exec(open(os.path.join(HERE, 'make_people_cast.py')).read())
