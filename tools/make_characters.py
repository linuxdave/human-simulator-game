"""Stand-in bodies for the Human and the gnome: smooth vinyl-toy shapes grown from the child's own descriptions, until the real drawings are turned into art.
Shapes are mathematical blobs melted together, turned into triangles, and tied to a small skeleton.   python3 make_characters.py <project folder>"""
import json, math, os, sys
import fast_simplification
import numpy as np
from skimage.measure import marching_cubes
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
OUT = os.path.join(sys.argv[1], 'assets/characters'); os.makedirs(OUT, exist_ok=True)
A3 = lambda *v: np.array(v, float)


def cone(p, a, b, ra, rb):      # a round-ended cone; also says how far along it each point is
    ba = b - a; t = np.clip(((p - a) @ ba) / (ba @ ba), 0, 1); return np.linalg.norm(p - a - t[:, None] * ba, axis=1) - (ra + (rb - ra) * t), t
def ball(p, c, r): q = (p - c) / r; k = np.linalg.norm(q, axis=1); return (k - 1) * np.min(r) * np.clip(k, 0.6, 1.0) if np.ndim(r) else np.linalg.norm(p - c, axis=1) - r
def melt(a, b, k): h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def carve(a, b, k): return -melt(-a, b, k)      # a with b cut away
def surface(f, lo, hi, step, tris, project=True):
    n = np.ceil((np.asarray(hi) - lo) / step).astype(int) + 1; ax = [lo[i] + np.arange(n[i]) * step for i in range(3)]; g = np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3); d = np.concatenate([f(g[i:i + 400000]) for i in range(0, len(g), 400000)]).reshape(n)
    v, t, _, _ = marching_cubes(d, 0.0, spacing=(step,) * 3); v = v + lo; t = t[:, ::-1]
    if len(t) > tris: v, t = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), target_reduction=1 - tris / len(t), agg=8 if len(t) > 60000 else 5); v = v.astype(float)
    e = 0.0025; grad = lambda q: np.stack([f(q + e * np.eye(3)[i]) - f(q - e * np.eye(3)[i]) for i in range(3)], 1) / (2 * e)
    if project:
        for _ in range(2): v = v - grad(v) * f(v)[:, None]
    nor = grad(v); nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9); a = v[t]; flip = np.einsum('ij,ij->i', np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]), nor[t].sum(1)) < 0; t = t.copy(); t[flip] = t[flip][:, ::-1]; return v, nor, t.reshape(-1).astype(np.int64)


# ---- the Human's bones, standing with arms a little out ----------------------------------------------------------
BONES = [('hips', -1, (0, .80, 0)), ('spine', 0, (0, .92, 0)), ('chest', 1, (0, 1.04, 0)), ('neck', 2, (0, 1.19, 0)), ('head', 3, (0, 1.30, 0))]
for s, x in (('L', 1), ('R', -1)): k = len(BONES); BONES += [('arm' + s, 2, (x * .150, 1.115, 0)), ('fore' + s, k, (x * .385, .935, 0)), ('hand' + s, k + 1, (x * .605, .745, 0)), ('leg' + s, 0, (x * .082, .790, 0)), ('shin' + s, k + 3, (x * .094, .430, 0)), ('foot' + s, k + 4, (x * .096, .085, 0))]
IDX = {b[0]: i for i, b in enumerate(BONES)}; J = np.array([b[2] for b in BONES], float); sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def parts(p):
    out = {'torso': cone(p, A3(0, .815, 0), A3(0, 1.085, -.004), .150, .112), 'neck': cone(p, A3(0, 1.09, 0), A3(0, 1.34, .0), .052, .050)}
    for s, x in (('L', 1), ('R', -1)):
        a, b, c = J[IDX['arm' + s]], J[IDX['fore' + s]], J[IDX['hand' + s]]; d1, t1 = cone(p, a, b, .049, .043); d2, t2 = cone(p, b, c, .043, .038); out['arm' + s] = (np.minimum(d1, d2), np.where(d1 < d2, t1 * .5, .5 + t2 * .5)); d = (c - b) / np.linalg.norm(c - b); m = c + d * .055
        h = ball((p - m) @ np.stack([d, [-d[1], d[0], 0], [0, 0, 1]], 1) , A3(0, 0, 0), A3(.078, .056, .046)); th, _ = cone(p, m + A3(-x * .02, .015, .03), m + A3(x * .015, .050, .062), .021, .019); out['hand' + s] = (melt(h, th, .02), np.zeros(len(p)))
        a, b, c = J[IDX['leg' + s]], J[IDX['shin' + s]], J[IDX['foot' + s]]; d1, t1 = cone(p, a, b, .068, .055); d2, t2 = cone(p, b, c, .055, .046); out['leg' + s] = (np.minimum(d1, d2), np.where(d1 < d2, t1 * .5, .5 + t2 * .5)); f = ball(p, A3(x * .100, .062, .052), A3(.072, .064, .138)); out['foot' + s] = (np.maximum(f, .004 - p[:, 1]), np.zeros(len(p)))
    return out


def body(p, only=None):
    q = parts(p); d = melt(q['torso'][0], q['neck'][0], .06)
    for s in 'LR': d = melt(d, melt(q['arm' + s][0], q['hand' + s][0], .03), .055); d = melt(d, melt(q['leg' + s][0], q['foot' + s][0], .045), .055)
    return d


def weights(p, sharp=0.016):
    """Every point follows the parts it is closest to; along a limb, the bend is spread over a long stretch, like a rubber hose."""
    q = parts(p); W = np.zeros((len(p), len(BONES))); tot = np.zeros(len(p))
    def add(part, d, rows): w = np.exp(-np.maximum(d, -.03) / sharp); tot[:] += w; [W.__setitem__((slice(None), IDX[b]), W[:, IDX[b]] + w * v) for b, v in rows]
    y = p[:, 1]; a, b = sm(.80, .93, y), sm(.94, 1.09, y); add('torso', q['torso'][0], [('hips', 1 - a), ('spine', a * (1 - b)), ('chest', a * b)]); n = sm(1.14, 1.26, y); add('neck', q['neck'][0], [('chest', 1 - n), ('neck', n)])
    for s in 'LR':
        d, t = q['arm' + s]; r = sm(-.02, .10, t); e = sm(.34, .66, t); add('', d, [('chest', (1 - r) * .5), ('arm' + s, (1 - e) * (1 - (1 - r) * .5)), ('fore' + s, e * (1 - (1 - r) * .5))]); add('', q['hand' + s][0], [('hand' + s, sm(-.02, .05, np.linalg.norm(p - J[IDX['fore' + s]], axis=1) - .27)), ('fore' + s, 1 - sm(-.02, .05, np.linalg.norm(p - J[IDX['fore' + s]], axis=1) - .27))])
        d, t = q['leg' + s]; r = sm(-.02, .12, t); e = sm(.34, .66, t); add('', d, [('hips', (1 - r) * .5), ('leg' + s, (1 - e) * (1 - (1 - r) * .5)), ('shin' + s, e * (1 - (1 - r) * .5))]); k = sm(.16, .08, y); add('', q['foot' + s][0], [('foot' + s, k), ('shin' + s, 1 - k)])
    return W / tot[:, None]


def cloth(p, inner, outer, cut): d = body(p); return np.maximum(np.maximum(d - outer, inner - d), cut)
def limb_t(p, kind): q = parts(p); return np.where(p[:, 0] > 0, q[kind + 'L'][1], q[kind + 'R'][1]), np.where(p[:, 0] > 0, q[kind + 'L'][0], q[kind + 'R'][0]), q
def top_cut(p):          # a tee: down to the waist, half way down the upper arm, open at the neck
    t, da, q = limb_t(p, 'arm'); arm = da < q['torso'][0]; waist = .775 + .012 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5) - p[:, 1]; neck = np.linalg.norm((p - A3(0, 1.235, .012)) / A3(.085, .085, .085), axis=1) * .085; return np.maximum(np.where(arm, (t - .30) * .3, waist), .078 - neck)
def bot_cut(p): t, dl, q = limb_t(p, 'leg'); leg = p[:, 1] < .74; hand = np.minimum(q['armL'][0], q['armR'][0]); return np.maximum(np.where(leg, (t - .335) * .42, p[:, 1] - .872), .05 - hand)


def skinned():
    P = Pack(OUT, 'Functional stand-in made for The Human Simulator from a child\'s description; not final art'); inv = np.tile(np.eye(4), (len(BONES), 1, 1)); inv[:, :3, 3] = -J
    m = lambda n, c, r=.4: P.material(n, lambda: {'name': n, 'pbrMetallicRoughness': {'baseColorFactor': [*c, 1], 'metallicFactor': 0, 'roughnessFactor': r}})
    head = lambda p: melt(ball(p, A3(0, 1.505, 0), A3(.262, .250, .248)), np.minimum(ball(p, A3(.262, 1.495, -.012), A3(.030, .050, .040)), ball(p, A3(-.262, 1.495, -.012), A3(.030, .050, .040))), .035)
    todo = [('body', body, (-.80, -.03, -.22), (.80, 1.40, .24), .0075, 22000, (.10, .30, .82), None), ('head', head, (-.33, 1.22, -.28), (.33, 1.79, .28), .0085, 9000, (.98, .82, .72), 'head'),
            ('top_red', lambda p: cloth(p, .004, .020, top_cut(p)), (-.45, .72, -.24), (.45, 1.28, .24), .0062, 15000, (.80, .05, .05), None), ('bot_green', lambda p: cloth(p, .004, .022, bot_cut(p)), (-.24, .40, -.24), (.24, .92, .24), .0056, 14000, (.12, .52, .16), None)]
    for name, f, lo, hi, step, tris, col, rigid in todo:
        v, n, t = surface(f, np.array(lo), np.array(hi), step, tris, project=name in ('body', 'head')); w = weights(v) if not rigid else np.eye(len(BONES))[[IDX[rigid]] * len(v)]; j = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, j, 1); ww /= ww.sum(1, keepdims=True); uv = np.zeros((len(v), 2)); c = np.ones((len(v), 4))
        if name == 'bot_green': tt, dl, _ = limb_t(v, 'leg'); leg = v[:, 1] < .74; x = np.where(v[:, 0] > 0, v[:, 0] - .09, v[:, 0] + .09); uv = np.c_[np.arctan2(v[:, 2], x) / (2 * np.pi), np.where(leg, (.335 - tt) * .72, .2)]; c[:, 0] = np.where(leg, 1, 0)
        elif name == 'top_red': tt, da, q = limb_t(v, 'arm'); arm = da < q['torso'][0]; uv = np.c_[np.arctan2(v[:, 0], v[:, 2]) / (2 * np.pi), np.where(arm, (.30 - tt) * .6, v[:, 1] - .775)]
        else: uv = np.c_[np.arctan2(v[:, 0], v[:, 2]) / (2 * np.pi), v[:, 1]]
        I = t.astype('<u2') if len(v) < 65536 else t.astype('<u4'); prim = {'attributes': {'POSITION': P.acc(v.astype('<f4'), 'VEC3', 34962, box=True), 'NORMAL': P.acc(n.astype('<f4'), 'VEC3', 34962), 'TEXCOORD_0': P.acc(uv.astype('<f4'), 'VEC2', 34962), 'COLOR_0': P.acc(c.astype('<f4'), 'VEC4', 34962), 'JOINTS_0': P.acc(j.astype('<u2'), 'VEC4', 34962, 5123), 'WEIGHTS_0': P.acc(ww.astype('<f4'), 'VEC4', 34962)}, 'indices': P.acc(I, 'SCALAR', 34963, 5123 if I.dtype == np.dtype('<u2') else 5125), 'material': m(name, col)}
        P.nodes.append({'name': 'm_' + name, 'mesh': len(P.meshes), 'skin': 0}); P.meshes.append({'name': 'm_' + name, 'primitives': [prim]}); P.info[name] = {'size': np.round(v.max(0) - v.min(0), 2).tolist(), 'tris': len(t) // 3}; print(name, len(v), len(t) // 3)
    base = len(P.nodes); first = [i for i in range(base)]
    for i, (n, par, pos) in enumerate(BONES): P.nodes.append({'name': n, 'translation': (J[i] - (J[par] if par >= 0 else 0)).tolist(), **({'children': [base + k for k, b in enumerate(BONES) if b[1] == i]} if any(b[1] == i for b in BONES) else {})})
    P.accs.append({'bufferView': P.view(inv.transpose(0, 2, 1).astype('<f4').reshape(-1, 16)), 'componentType': 5126, 'count': len(BONES), 'type': 'MAT4'}); ibm = len(P.accs) - 1; P.nodes.append({'name': 'human', 'children': first + [base]}); P.save('human'); f = os.path.join(OUT, 'human.gltf'); d = json.load(open(f)); d['skins'] = [{'inverseBindMatrices': ibm, 'skeleton': base, 'joints': [base + i for i in range(len(BONES))]}]; d['scenes'] = [{'nodes': [len(P.nodes) - 1]}]; json.dump(d, open(f, 'w'))


def gnome():
    """A garden gnome: a tall blue hat with a green edge and green diagonal stripes, a long face edged in yellow, a long nose, a pink mouth, a small magenta-edged body."""
    P = Pack(OUT.replace('characters', 'gnome'), 'Functional stand-in made for The Human Simulator from a child\'s description; not final art')
    m = lambda n, c, r=.3: P.material(n, lambda: {'name': n, 'pbrMetallicRoughness': {'baseColorFactor': [*c, 1], 'metallicFactor': 0, 'roughnessFactor': r}})
    def ring(p, c, R, r, sq=(1, 1)): q = p - c; k = np.hypot(q[:, 0] / sq[0], q[:, 1] / sq[1]); return np.hypot((k - R) * min(sq), q[:, 2]) - r
    coat = lambda p: np.maximum(cone(p, A3(0, .07, 0), A3(0, .22, 0), .125, .078)[0], .012 - p[:, 1]); hem = lambda p: np.hypot(np.hypot(p[:, 0], p[:, 2]) - .127, p[:, 1] - .045) - .016
    face = lambda p: ball(p, A3(0, .325, .012), A3(.078, .112, .070)); hat = lambda p: np.maximum(melt(cone(p, A3(0, .40, .0), A3(.012, .60, -.012), .110, .052)[0], cone(p, A3(.012, .60, -.012), A3(.05, .74, -.05), .052, .015)[0], .05), .392 - p[:, 1]); brim = lambda p: np.hypot(np.hypot(p[:, 0], p[:, 2]) - .113, p[:, 1] - .398) - .017
    items = [('g_coat', coat, (.92, .88, .94)), ('g_hem', lambda p: np.minimum(hem(p), np.minimum(np.hypot(np.hypot(p[:, 0], p[:, 2]) - .080, p[:, 1] - .232) - .012, np.maximum(np.abs(p[:, 0]) - .007, np.maximum(np.abs(coat(p)) - .006, -p[:, 2])))), (.85, .06, .52)), ('g_face', face, (.98, .80, .66)), ('g_edge', lambda p: np.maximum(np.abs(ball(p, A3(0, .325, .012), A3(.088, .122, .064))) - .006, np.abs(p[:, 2] - .030) - .013), (.98, .78, .06)),
             ('g_nose', lambda p: cone(p, A3(0, .335, .070), A3(0, .300, .165), .019, .024)[0], (.98, .66, .52)), ('g_mouth', lambda p: cone(p, A3(-.024, .262, .076), A3(.024, .262, .076), .0125, .0125)[0], (.95, .22, .38)), ('g_eyes', lambda p: np.minimum(ball(p, A3(.030, .368, .068), .0115), ball(p, A3(-.030, .368, .068), .0115)), (.02, .03, .06)), ('g_hat', hat, (.05, .22, .82)), ('g_brim', brim, (.10, .62, .16)),
             ('g_arms', lambda p: np.minimum(np.minimum(cone(p, A3(.088, .205, .0), A3(.128, .120, .045), .030, .026)[0], cone(p, A3(-.088, .205, .0), A3(-.128, .120, .045), .030, .026)[0]), np.minimum(ball(p, A3(.056, .022, .052), A3(.040, .028, .062)), ball(p, A3(-.056, .022, .052), A3(.040, .028, .062)))), (.85, .06, .52))]
    prts = []
    for n, f, c in items: v, no, t = surface(f, A3(-.20, -.02, -.20), A3(.20, .80, .22), .0058 if n in ('g_coat', 'g_hat', 'g_face') else .0036, 4200 if n in ('g_hat', 'g_coat') else 2400, project=n not in ('g_edge', 'g_hem')); prts.append((v, no, np.c_[np.arctan2(v[:, 0], v[:, 2]) / (2 * np.pi), v[:, 1]], t, m(n, c)))
    print('gnome', P.mesh('gnome', prts), 'triangles')
    hx = [(q[0] - A3(0, .40, 0), q[1], np.c_[q[2][:, 0], q[2][:, 1]], q[3], q[4]) for q, i in zip(prts, items) if i[0] in ('g_hat', 'g_brim')]; k = 2.42; P.mesh('gnome_hat', [(a * k, b, c, d, e) for a, b, c, d, e in hx]); P.save('gnome')


def toys():
    """Dress-up props in blue and black: a foam sword, a bubble blaster that does nothing, and a rubber ring."""
    P = Pack(OUT.replace('characters', 'toys'), 'Functional stand-ins made for The Human Simulator; not final art'); os.makedirs(P.dir, exist_ok=True)
    m = lambda n, c, r=.45: P.material(n, lambda: {'name': n, 'pbrMetallicRoughness': {'baseColorFactor': [*c, 1], 'metallicFactor': 0, 'roughnessFactor': r}}); BLUE, BLACK, WHITE, RED = m('toy_blue', (.05, .22, .85)), m('toy_black', (.02, .02, .025), .5), m('toy_white', (.92, .92, .9)), m('toy_red', (.78, .05, .04))
    def rbox(p, c, h, r): q = np.abs(p - A3(*c)) - (A3(*h) - r); return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r
    def put(name, items, lo, hi, step):
        out = []
        for f, mat, n in items: v, no, t = surface(f, A3(*lo), A3(*hi), step, n); out.append((v, no, np.zeros((len(v), 2)), t, mat))
        print(name, P.mesh(name, out))
    put('sword', [(lambda p: np.maximum(rbox(p, (0, .50, 0), (.045, .36, .019), .018), -(np.abs(p[:, 0]) - .006 + 10 * np.maximum(np.abs(p[:, 1] - .46) - .26, 0) - 10 * np.maximum(np.abs(p[:, 2]) - .0165, 0) * 0) * 0 - 1), BLUE, 1800), (lambda p: melt(rbox(p, (0, .125, 0), (.125, .026, .030), .024), cone(p, A3(0, -.055, 0), A3(0, .12, 0), .022, .024)[0], .02), BLACK, 2200), (lambda p: ball(p, A3(0, -.075, 0), .036), BLUE, 700)], (-.16, -.13, -.06), (.16, .90, .06), .0052)
    put('blaster', [(lambda p: melt(rbox(p, (0, .115, .10), (.040, .058, .150), .034), cone(p, A3(0, .125, .20), A3(0, .125, .30), .040, .046)[0], .02), BLUE, 3200), (lambda p: np.minimum(rbox(p, (0, .0, .0), (.026, .085, .036), .022), np.minimum(np.hypot(np.hypot(p[:, 0], p[:, 1] - .125) - .052, p[:, 2] - .315) - .014, rbox(p, (0, .185, .09), (.016, .022, .075), .012))), BLACK, 3000), (lambda p: ball(p, A3(0, .125, .305), .034), WHITE, 500)], (-.09, -.12, -.10), (.09, .24, .38), .0042)
    a = lambda p: np.arctan2(p[:, 0], p[:, 2]); tor = lambda p: np.hypot(np.hypot(p[:, 0], p[:, 2]) - .272, p[:, 1] * .92) - .088; seg = lambda p: np.abs(((a(p) / (2 * np.pi) * 5) % 1) - .5) * .33 - .083
    put('ring', [(lambda p: np.maximum(tor(p), seg(p)), RED, 5000), (lambda p: np.maximum(tor(p), -seg(p)), WHITE, 5000)], (-.40, -.13, -.40), (.40, .13, .40), .0085); P.save('toys')


skinned(); gnome(); toys()
