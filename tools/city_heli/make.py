"""The little helicopter of New Nibbling: takes the forms and paints of heli.py to assets/city/helicopter, in parts that can come off.
   blend -P tools/city_heli/make.py -- [--size 4096]                                                     everything, into the game
   blend -P tools/city_heli/make.py -- --look file.png [--livery harbour] [--grain 1.5] [--only tail]     only a look at it on the bench"""
import json, os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from heli import *
import heli, kit, forms
from odd_make import bake2, hidden, near
HERE = os.path.dirname(os.path.abspath(__file__)); INTO = os.path.normpath(os.path.join(HERE, '..', '..', 'assets', 'city', 'helicopter')); PICS = os.path.join(INTO, 'textures'); NAMES = list(LIVERIES)
FLIP = V(-1, 1, 1)


def moved(q, at):
    """The same thing somewhere else: rotors are made round their own middle."""
    f, paint, bump = q['f'], q['paint'], q['bump']; at = V(*at); return dict(q, f=lambda p: f(p - at), lo=tuple(np.array(q['lo']) + at), hi=tuple(np.array(q['hi']) + at), paint=lambda p, n, g: paint(p - at, n, f), bump=None if bump is None else (lambda p: bump(p - at)))
def other_side(q): lo, hi = q['lo'], q['hi']; return dict(q, name=q['name'] + '_l', lo=(-hi[0], lo[1], lo[2]), hi=(-lo[0], hi[1], hi[2]))
PARTS = dict(body=(BODY, V(0, 0, 0)), door_r=(DOOR, DOOR_AT), door_l=([other_side(q) for q in DOOR], DOOR_AT * FLIP), tail=(TAIL_, TAIL), skid_r=(SKID, SKID_AT), blade=([moved(q, MAST) for q in BLADE], MAST), hub=([moved(q, MAST) for q in HUB], MAST), tail_rotor=([moved(q, TROTOR) for q in TROT], TROTOR))


def pieces(grain=1.0, only=()):
    L = []
    for part, (Q, at) in PARTS.items():
        for q in Q:
            if only and part not in only and q['name'] not in only: continue
            L.append(Piece(q['name'], q['f'], (q['lo'], q['hi']), q['h'] * grain, None if grain > 1 else q['tris'], paint=q['paint'], bump=q['bump'] or fine, bones='hips', dense=q['dense'], sheet=q['sheet'], steep=2.0, eps=0.0012 if q['sheet'] == 'skin' else 0.0008)); L[-1].part = part; L[-1].mirror = part.startswith('skid')
            if q['name'] == 'shell': L[-1].keep = lambda p: -0.024 - hull(p); L[-1].cuts = lambda p: (p[:, 0] > 0) + 2 * (p[:, 2] > 0.03)			# outside
            if q['name'] == 'lining': L[-1].keep = lambda p: hull(p) + 0.0215; L[-1].cuts = lambda p: (p[:, 0] > 0) + 2 * (p[:, 2] > -0.30)			# inside
            if q['name'].startswith('door'): L[-1].cuts = lambda p: hull(p) < -0.022
    return L


# ---- glass ---------------------------------------------------------------------------------------------------------------------------
def panes():
    """One thin skin for each opening. The first pair of numbers at each corner says how far it is to the rubber round it (metres) and how much rain and dust it has seen; the shader draws the rest."""
    out = []
    for name, part, region, lo, hi, bulge, h, tris in (('windscreen', 'body', lambda p: shield(p) + 10.0 * (p[:, 2] > -0.50), (-1.25, 0.95, -2.42), (1.25, 2.62, -0.55), 0.060, 0.012, 7000), ('skylights', 'body', skylight, (-0.60, 2.2, -1.08), (0.60, 2.70, -0.46), 0.030, 0.010, 1400), ('pane_r', 'door_r', pane, (0.5, 1.18, -1.40), (1.36, 2.18, -0.38), 0.035, 0.010, 2400), ('pane_l', 'door_l', pane, (-1.36, 1.18, -1.40), (-0.5, 2.18, -0.38), 0.035, 0.010, 2400)):
        def skin_(p, r=region, k=bulge): return hull(p) + 0.012 - F(k) * (1 - np.exp(-np.clip(-r(p), 0, 1) / 0.09)) ** 2
        def solid(p, f=skin_, r=region): return np.maximum(np.maximum(f(p), -(f(p) + 0.05)), r(p) - 0.030)
        p, t, n = cast(solid, lo, hi, h, 2.0, 0.0, polish=2); on = (np.abs(evaluate(skin_, p)) < h * 0.10) & (evaluate(region, p) < 0.024); t = t[on[t].all(1)]; u, t = np.unique(t, return_inverse=True); p, t = p[u], t.reshape(-1, 3); p, t = reduce(p, t, tris); g, d = gradient(skin_, p, 0.004, True); l = np.maximum(length(g), 1e-6); p = p - g / l[:, None] * np.clip(d / l, -0.01, 0.01)[:, None]; n = gradient(skin_, p, 0.004); n /= np.maximum(length(n), 1e-9)[:, None]; uv = np.stack([-evaluate(region, p), np.clip(ss(1.5, 0.9, p[:, 1]) * 0.7 + 0.3 * (noise(p, 0.2, 3) * 0.5 + 0.5), 0, 1)], 1).astype(F); tan = np.tile(np.array([1, 0, 0, 1], F), (len(p), 1)); print(f'  {name}: {len(t)} triangles of glass', flush=True); out.append((part, dict(p=p.astype(F), n=n.astype(F), t=t, uv=uv, tan=tan, moves={})))
    return out


# ---- files ---------------------------------------------------------------------------------------------------------------------------
def taken_in(name, kind):
    """How Godot takes a picture in: like those of the friends, only that it lies elsewhere."""
    f = os.path.join(PICS, name + '.import')
    if os.path.exists(f): return
    old, kit.ASSETS = kit.ASSETS, INTO; settings(name, kind); kit.ASSETS = old; s = open(f).read().replace('res://assets/friends/', 'res://assets/city/helicopter/'); open(f, 'w').write(s)
def turned_by(q, a, at): c, s = math.cos(a), math.sin(a); R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], F); return dict(q, p=(q['p'] - at) @ R.T + at, n=q['n'] @ R.T, tan=np.hstack([q['tan'][:, :3] @ R.T, q['tan'][:, 3:]]))


def build(size=4096):
    t0 = time.time(); todo = pieces(); hidden(todo, lambda q: q.part, never=('faces', 'door', 'door_l', 'shell', 'lining', 'headlights'))
    for q in todo: q.make()
    world = near(todo); g = Gltf('helicopter'); S_ = {}; big = dict(skin=size, works=size // 2, lamps=512); done = {}
    for q in todo: S_.setdefault(q.sheet, []).append(q)
    for name, L in S_.items():
        C, S, N, E = bake2(name, L, big[name], world, reach=0.16 if name == 'skin' else 0.07, coats=3 if name == 'skin' else 1); f = f'heli_{name}_'
        for i, c in enumerate(C if name == 'skin' else [C]): a = f + (NAMES[i] if name == 'skin' else 'color') + '.webp'; webp(os.path.join(PICS, a), screen(c), 93); taken_in(a, 'color')
        webp(os.path.join(PICS, f + 'surface.webp'), S, 92); taken_in(f + 'surface.webp', 'color'); picture(os.path.join(PICS, f + 'normal.jpg'), N * 0.5 + 0.5, 94); taken_in(f + 'normal.jpg', 'normal'); k = {}
        if E is not None: webp(os.path.join(PICS, f + 'glow.webp'), screen(E), 90); taken_in(f + 'glow.webp', 'color'); k = dict(glow=(1, 1, 1), glow_map=f + 'glow.webp')
        m = g.material(name, f + (NAMES[0] if name == 'skin' else 'color') + '.webp', f + 'surface.webp', f + 'normal.jpg', **k)
        thin = g.material('blades', f + 'color.webp', f + 'surface.webp', f + 'normal.jpg', **k) if name == 'works' else m            # the same paint, but it can fade
        for q in L:
            both_ = surface(q, (), thin if q.name in ('blade', 'tail_blades') else m); done.setdefault((q.part, 'blades' if q.name in ('blade', 'tail_blades') else name), []).append(both_[0])
            if q.part == 'skid_r': done.setdefault(('skid_l', name), []).append(both_[1])
    m = g.material('glass', rough=0.05, metal=0.0, tint=(0.75, 0.88, 0.92, 0.25), blend=True, both=True)
    for part, q in panes(): j, w = four(np.eye(len(BONES), dtype=F)[np.zeros(len(q['p']), int)]); done.setdefault((part, 'glass'), []).append(dict(q, joints=j, weights=w, material=m))
    for k in [k for k in done if k[0] == 'hub']: done[('rotor', k[1])] = list(done[k])
    for k in [k for k in done if k[0] == 'blade']: done.setdefault(('rotor', k[1]), []).extend(turned_by(merged(done[k]), i * math.pi / 2, MAST) for i in range(4))
    at = {k: v[1] for k, v in PARTS.items()}; at.update(skid_l=SKID_AT * FLIP, rotor=MAST); all_ = 0; box_ = {}
    for part in ('body', 'door_l', 'door_r', 'tail', 'skid_l', 'skid_r', 'rotor', 'hub', 'blade', 'tail_rotor'):
        L = [merged(done[k]) for k in done if k[0] == part]; many = sum(len(q['t']) for q in L); all_ += 0 if part in ('hub', 'blade') else many
        for q in L: q['p'] = (q['p'] - at[part].astype(F)).astype(F)
        i = g.mesh(part, L, skin=False); g.d['nodes'][i]['translation'] = [round(float(v), 5) for v in at[part]]; lo = np.min([q['p'].min(0) for q in L], 0) + at[part]; hi = np.max([q['p'].max(0) for q in L], 0) + at[part]; print(f'  {part}: {many} triangles, from {np.round(lo, 2)} to {np.round(hi, 2)}', flush=True)
    old, kit.ASSETS = kit.ASSETS, INTO; g.write(INTO); kit.ASSETS = old; f = os.path.join(INTO, 'helicopter.gltf.import'); s = open(f).read().replace('res://assets/friends/', 'res://assets/city/helicopter/'); open(f, 'w').write(s); print(f'helicopter: {all_} triangles, {time.time() - t0:.0f} s', flush=True)


def look(to, livery='old_town', grain=1.5, only=(), eyes=None):
    from odd_look import view
    T = []; i = NAMES.index(livery)
    for q in pieces(grain, only):
        q.make(); n = q.n; e = F(q.eps); K4 = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1]], F); d = sum(K4[j][None] * evaluate(q.bump, q.p + K4[j] * e)[:, None] for j in range(4)) / (4 * e); n = n - (d - n * np.einsum('ij,ij->i', d, n)[:, None]); n = n / np.maximum(length(n), 1e-9)[:, None]; o = shade(q.form, q.p, q.n, 0.10, 4); c, r, m, gl = q.paint(q.p, q.n, q.form); c = c[:, 3 * i:3 * i + 3] if c.shape[1] > 3 else c; one = dict(p=q.p - V(0, 0, 0.9), t=q.t, n=n, c=np.clip(c * (0.45 + 0.55 * o)[:, None], 0, 1), r=r, m=m, e=gl); T.append(one)
        if q.part == 'blade' and not only:
            for k in range(1, 4): a = turned_by(dict(p=q.p, n=n, tan=np.zeros((len(n), 4), F)), k * math.pi / 2, MAST); T.append(dict(one, p=a['p'] - V(0, 0, 0.9), n=a['n']))
        if q.mirror: T.append(dict(one, p=one['p'] * FLIP, n=one['n'] * FLIP, t=q.t[:, ::-1]))
    view(to, T, eyes or [(205, 12, 11.5, 1.5), (140, 25, 11.5, 1.5)], (1150, 860), 24, 4.0, 60, 0.7)


if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]; opt = lambda k, d=None: a[a.index(k) + 1] if k in a else d
    if '--look' in a: look(opt('--look'), opt('--livery', 'old_town'), float(opt('--grain', 1.5)), tuple(x for x in opt('--only', '').split(',') if x), eval(opt('--eyes', 'None')))
    else: build(int(opt('--size', 4096)))
