"""Makes one of Otto's friends, or all of them:
     blend -P tools/friends/make.py -- dax [ciaran ...] [--look file.png] [--clay] [--size 2048]
--clay: only a look at the clay, nothing is written into the game; with it --close or --face for a look from near, --pose stand|up|sit for how the clothes take it. --look: afterwards a picture of what was written, with --top from above as well."""
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from friends import *
from ciaran import Ciaran
from roland import Roland
from otto import Otto

ALL = dict(dax=Dax, ciaran=Ciaran, roland=Roland, otto=Otto)


def world(P):
    """The form of everybody's every piece, for the soft shadows; each is only asked near its own box."""
    Q = [q for q in P if q.form is not None and not (q.name == 'tongue' and q.rest is not None)]		# a tongue that is in the mouth throws no shadow on the chin
    def f(p):
        d = np.full(len(p), 0.10, F)
        for q in Q:
            for side in ((1, -1) if q.mirror else (1,)):
                a = p * V(side, 1, 1); a = a if not q.grow else grown(a, (q.grow[0], 1 / q.grow[1])); lo, hi = V(*q.box[0]) - F(0.01), V(*q.box[1]) + F(0.01); k = np.flatnonzero(((a > lo) & (a < hi)).all(1))
                if len(k): d[k] = np.minimum(d[k], q.form(a[k]))
        return d
    return f


SHOTS = [((0, 0.80, 3.3), (0, 0.61, 0), 70), ((2.35, 0.80, 2.35), (0, 0.61, 0), 70), ((3.3, 0.8, 0), (0, 0.61, 0), 70), ((0, 0.8, -3.3), (0, 0.61, 0), 70)]
CLOSE = [((0, 0.93, 1.75), (0, 0.92, 0), 70), ((1.15, 1.0, 1.32), (0, 0.92, 0), 70), ((-0.95, 0.92, 1.45), (0, 0.92, 0), 70), ((0.45, 1.75, 1.45), (0, 0.93, 0), 70)]

TOP = [((0.15, 2.05, 1.30), (0, 0.98, 0), 70), ((0.75, 2.05, -1.10), (0, 0.98, 0), 70)]			# as somebody taller sees them
FACE = [((0, 0.93, 1.75), (0, 0.86, 0), 135), ((0.75, 0.98, 1.55), (0, 0.86, 0), 135), ((-0.40, 0.70, 1.65), (0, 0.86, 0), 135)]


POSES = dict(stand=dict(armL=(0, 0, -36), armR=(0, 0, 36), foreL=(-20, 0, 0), foreR=(-20, 0, 0)), up=dict(armL=(0, 0, 100), armR=(0, 0, -100)), sit=dict(armL=(-25, 0, -30), armR=(-25, 0, 30), thighL=(-82, 0, 8), thighR=(-82, 0, -8), shinL=(80, 0, 0), shinR=(80, 0, 0)))


def clay(f, to, shots=SHOTS, size=(620, 860), samples=20, pose=None):
    P = f.dress(); T = []; d = os.path.join(os.environ.get('S', '/tmp'), 'v26', 'kids')
    for q in P: q.tris = None if q.form is not None else q.tris; q.make(); T += painted(q)
    picture(d + '/eye.png', screen(eyes_picture(brown=f.iris)))
    for e in f.head.eyes: p, t, n, uv = e.ball(); p = grown(p, f.big); T.append(dict(p=p, t=t, n=n, uv=uv, color=d + '/eye.png', rough=0.07))
    C, S, N = strands(f.hair, shine=f.shine, **f.strand); picture(d + '/hair_c.png', screen(C)); picture(d + '/hair_n.png', N * 0.5 + 0.5); f.comb(); p, t, n, uv, c, o = f.wig.mesh(); p = grown(p, f.big); T.append(dict(p=p, t=t, n=n, uv=uv, colour=c, color=d + '/hair_c.png', normal=d + '/hair_n.png', rough=0.42)); f.wig.locks = []; f.wig.tints = []
    if hasattr(f, 'glasses'): p, t, n = f.glasses.glass(); p = grown(p, f.big); T.append(dict(p=p, t=t, n=n, glass=0.05, rough=0.02))
    studio(to, posed(T, AT, POSES[pose]) if pose else T, shots, size, samples)


def build(f, size=2048):
    t0 = time.time(); who = f.who; P = f.dress(); print(who, flush=True); [q.make() for q in P]; W = world(P); f.comb(); hair = f.wig.mesh(); hair = (grown(hair[0], f.big), *hair[1:])
    for sheet in ('face', 'body'): save_sheet(who, sheet, *bake(sheet, [q for q in P if q.sheet == sheet], size, W))
    tex = os.path.join(ASSETS, 'textures'); C, S, N = strands(f.hair, shine=f.shine, **f.strand); webp(os.path.join(tex, f'{who}_hair_color.webp'), screen(C), 92); settings(f'{who}_hair_color.webp', 'color'); webp(os.path.join(tex, f'{who}_hair_surface.webp'), S, 88); settings(f'{who}_hair_surface.webp', 'color'); picture(os.path.join(tex, f'{who}_hair_normal.jpg'), N * 0.5 + 0.5, 93); settings(f'{who}_hair_normal.jpg', 'normal'); webp(os.path.join(tex, f'{who}_eye.webp'), screen(eyes_picture(brown=f.iris)), 95); settings(f'{who}_eye.webp', 'color')
    g = Gltf(who); three = lambda s: dict(color=f'{who}_{s}_color.webp', surface=f'{who}_{s}_surface.webp', normal=f'{who}_{s}_normal.jpg'); face, body, strand, eye = g.material('face', **three('face')), g.material('body', **three('body')), g.material('hair', **three('hair')), g.material('eye', color=f'{who}_eye.webp', rough=0.07); top = []
    top.append(g.mesh('m_body', [merged([a for q in P if q.sheet == 'body' for a in surface(q, (), body)])])); top.append(g.mesh('m_face', [merged([a for q in P if q.sheet == 'face' for a in surface(q, SHAPES, face)])], SHAPES)); on_head = lambda n: (np.tile(np.array([I['head'], 0, 0, 0], np.uint16), (n, 1)), np.tile(np.array([1, 0, 0, 0], np.float32), (n, 1))); E = []
    for e in f.head.eyes: p, t, n, uv = e.ball(); p = grown(p, f.big); j, w = on_head(len(p)); E.append(dict(p=p, t=t, n=n, uv=uv, tan=np.tile(np.array([1, 0, 0, 1], F), (len(p), 1)), joints=j, weights=w, material=eye, moves={}, uv2=np.tile(np.array([e.side, 0], F), (len(p), 1))))
    top.append(g.mesh('m_eyes', [merged(E)])); p, t, n, uv, c, o = hair; src, T, U, tan = frames(p, t, n, uv[t]); j, w = on_head(len(src)); top.append(g.mesh('m_hair', [dict(p=p[src], n=n[src], t=T, uv=U, tan=tan, colour=c[src], joints=j, weights=w, material=strand, moves={})]))
    if hasattr(f, 'glasses'): p, t, n = f.glasses.glass(); p = grown(p, f.big); j, w = on_head(len(p)); top.append(g.mesh('m_glass', [dict(p=p, n=n, t=t, joints=j, weights=w, material=g.material('glass', tint=(0.86, 0.93, 1.0, 0.07), rough=0.03, blend=True), moves={})]))
    g.skeleton(AT, top); g.write(); high = max(float(hair[0][:, 1].max()), max(float(grown(q.p, q.grow)[:, 1].max()) for q in P)); file = os.path.join(ASSETS, 'friends.json'); d = json.load(open(file)) if os.path.exists(file) else {}; d[who] = dict(tall=round(high, 3), hips=round(float(AT['hips'][1]), 4), **f.notes()); json.dump(d, open(file, 'w'), indent=1); tris = sum(len(q['indices'] and [0]) * s_(g, q) for m in g.d['meshes'] for q in m['primitives']); print(f'{who}: {tris} triangles, {time.time() - t0:.0f} s', flush=True)
def s_(g, q): return g.d['accessors'][q['indices']]['count'] // 3


def read(who, folder=ASSETS):
    """The finished file as things for studio()."""
    d = json.load(open(os.path.join(folder, who + '.gltf'))); b = open(os.path.join(folder, who + '.bin'), 'rb').read(); T = []
    def acc(i): a = d['accessors'][i]; v = d['bufferViews'][a['bufferView']]; t = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a['componentType']]; n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]; return np.frombuffer(b, t, a['count'] * n, v['byteOffset']).reshape(-1, n)
    file = lambda q: None if q is None else os.path.join(folder, d['images'][d['textures'][q['index']]['source']]['uri'])
    for m in d['meshes']:
        for q in m['primitives']:
            a = q['attributes']; k = d['materials'][q['material']]; r = k['pbrMetallicRoughness']; T.append(dict(name=m['name'], p=acc(a['POSITION']), n=acc(a['NORMAL']), t=acc(q['indices']).reshape(-1, 3).astype(np.int64), uv=acc(a['TEXCOORD_0']) if 'TEXCOORD_0' in a else None, colour=acc(a['COLOR_0']) if 'COLOR_0' in a else None, color=file(r.get('baseColorTexture')), surface=file(r.get('metallicRoughnessTexture')), normal=file(k.get('normalTexture')), rough=r['roughnessFactor'], shapes={s: acc(t['POSITION']) for s, t in zip(m.get('extras', {}).get('targetNames', []), q.get('targets', []))}, **(dict(glass=0.05) if k.get('alphaMode') == 'BLEND' else {})))
    return T


if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; opt = lambda k, d=None: a[a.index(k) + 1] if k in a else d; who = [w for w in a if w in ALL] or list(ALL); look = opt('--look')
    for w in who:
        if '--clay' in a: clay(ALL[w](), look, FACE if '--face' in a else CLOSE[:2] + TOP if '--top' in a else CLOSE if '--close' in a else SHOTS, pose=opt('--pose'))
        else: build(ALL[w](), int(opt('--size', 2048)))
    if look and '--clay' not in a: studio(look, read(who[0]), CLOSE[:2] + TOP if '--top' in a else SHOTS[:2] + CLOSE[:2], (620, 860), 24)
