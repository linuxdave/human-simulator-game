"""Buildings, carts, walls, trees and crops for the farm island, from 0 A.D. by Wildfire Games (CC BY-SA 3.0), and a windmill by ahedov (CC BY-SA 3.0).
   python3 make_farm.py <project folder> <0 A.D. art folder> <windmill folder>
Everything is brought down to the size of the Human, turned to face south, and split into one model for each thing."""
import json, math, os, re, sys
import cv2
import numpy as np
import xml.etree.ElementTree as ET
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
import dae
OUT = os.path.abspath(sys.argv[1]); ART = sys.argv[2]; MILL = sys.argv[3]
P = Pack(os.path.join(OUT, 'assets/farm'), '0 A.D. by Wildfire Games, http://www.wildfiregames.com, and Windmill by ahedov, both CC BY-SA 3.0 (http://creativecommons.org/licenses/by-sa/3.0/); changed: smaller, split up')
ST, SP, EY, FL, TR = 'structures/', 'props/structures/', 'props/special/eyecandy/', 'props/flora/', 'flora/trees/'
rng = np.random.default_rng(3); TURN = np.diag([-1.0, 1.0, -1.0, 1.0])


def actor(a, pickv=0):
    r = ET.parse(os.path.join(ART, 'actors', a)).getroot(); mesh, tex, props = None, {}, []
    for g in r.findall('group'):
        v = [x for x in g.findall('variant') if float(x.get('frequency', 1)) > 0 and x.get('name', '').lower() not in ('death', 'garrisoned')] or g.findall('variant'); v = v[min(pickv, len(v) - 1)]
        if v.get('file') and os.path.exists(os.path.join(ART, 'variants', v.get('file'))): v = ET.parse(os.path.join(ART, 'variants', v.get('file'))).getroot()
        if v.find('mesh') is not None: mesh = v.find('mesh').text.strip()
        for t in v.iter('texture'): tex[t.get('name')] = t.get('file')
        props += [(p.get('actor'), p.get('attachpoint')) for p in v.iter('prop') if p.get('actor')]
    return mesh, tex, props


def gather(a, M=np.eye(4), depth=0, pickv=0, out=None, skip=r'decal|light|particle|blood|fire|flag|horse|weap|shield|garrison'):
    out = [] if out is None else out
    if not os.path.exists(os.path.join(ART, 'actors', a)): return out
    mesh, tex, props = actor(a, pickv); at = {}
    if mesh and os.path.exists(os.path.join(ART, 'meshes', mesh)):
        d = dae.load(os.path.join(ART, 'meshes', mesh))
        for n, W in d.walk():
            m = re.match(r'(?i)prop[-_]?(.*)', n.get('name') or n.get('id') or '')
            if m: at[m[1].lower()] = d.level() @ W @ np.linalg.inv(d.level())
        for nm, mat, p, n, u, u2, t in d.still(): out.append({'mesh': mesh, 'tex': tex, 'p': p @ M[:3, :3].T + M[:3, 3], 'n': n @ M[:3, :3].T, 'u': u, 'u2': u2, 't': t, 'top': depth == 0})
    if depth < 3:
        for q, where in props:
            if not re.search(skip, q): gather(q, M @ at.get((where or 'root').lower(), np.eye(4)), depth + 1, 0, out, skip)
    return out


def picture(f): return Image.open(os.path.join(ART, 'textures/skins', f))
def bigger(im, k):      # small old pictures of leaves, made larger with clean edges
    a = np.asarray(im.convert('RGBA')).astype(np.float32); al = a[..., 3] / 255; c = a[..., :3]
    for _ in range(12):      # colour spreads into the empty parts, so that edges stay clean
        w = cv2.blur(al, (3, 3)); s = cv2.blur(c * al[..., None], (3, 3)); f = (al < 0.05) & (w > 0.001); c[f] = (s / np.maximum(w, 1e-4)[..., None])[f]; al = np.where(f, 0.06, al)
    a4 = cv2.resize(np.asarray(im.convert('RGBA'))[..., 3].astype(np.float32) / 255, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC); c4 = cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC); soft = cv2.GaussianBlur(c4, (0, 0), k * 0.6); c4 = c4 + (c4 - soft) * 0.5
    a4 = np.clip((cv2.GaussianBlur(a4, (0, 0), k * 0.33) - 0.5) * k * 0.9 + 0.5, 0, 1); return Image.fromarray(np.dstack([np.clip(c4, 0, 255), a4 * 255]).astype(np.uint8), 'RGBA')


LEAF = r'gaia/(farming|grape|lavender|poplar|tree_|bush)|structs_nature|field_|foliage|flower'
def material(tex, ao=None):
    k = tex.get('baseTex', ''); name = re.sub(r'[^a-z0-9]+', '_', os.path.splitext(k)[0].split('/')[-1].lower()); leaf = bool(re.search(LEAF, k)); key = f'{k}|{ao}'
    def make():
        im = picture(k)
        if leaf:
            im = bigger(im, 4 if im.width <= 128 else 2 if im.width <= 512 else 1); return {'name': 'leaf_' + name, 'alphaMode': 'MASK', 'alphaCutoff': 0.4, 'doubleSided': True, 'pbrMetallicRoughness': {'baseColorTexture': P.image('leaf_' + name, im), 'metallicFactor': 0, 'roughnessFactor': 0.75}}
        rgb = np.asarray(im.convert('RGB')).astype(np.float32)
        if im.width <= 128: rgb = cv2.resize(rgb, None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC)
        nm = name; m = {'name': 'farm_' + nm + ('' if ao is None else '_' + ao), 'pbrMetallicRoughness': {'baseColorTexture': P.image('farm_' + nm, Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), 90), 'metallicFactor': 0, 'roughnessFactor': 0.88}}
        if tex.get('normTex') and 'default' not in tex['normTex'] and os.path.exists(os.path.join(ART, 'textures/skins', tex['normTex'])): m['normalTexture'] = P.image('farm_' + name + '_normal', picture(tex['normTex']).convert('RGB'), 90)
        if ao: m['occlusionTexture'] = {**P.image('farm_ao_' + ao, picture(tex['aoTex']).convert('RGB'), 88), 'texCoord': 1}
        if re.search(r'thatch|hay|cloth|wagon|cart|straw', k): m['doubleSided'] = True
        return m
    return P.material(key, make), leaf


def wind(p, uv, t, h):      # how the leaf shader wants its vertex colours
    c = np.ones((len(p), 4)); _, comp = pieces(len(p), t); phase = rng.random(comp.max() + 1); c[:, 0] = np.clip(p[:, 1] / max(h, .1), 0, 1) * 0.8; c[:, 1] = phase[comp]; mid = np.stack([np.bincount(comp, p[:, a]) / np.bincount(comp) for a in range(3)], 1)[comp]; d = np.linalg.norm(p - mid, axis=1); c[:, 2] = np.clip(d / (d.max() + 1e-6), 0, 1); o = np.linalg.norm((p - p.mean(0)) / (np.ptp(p, axis=0) / 2 + 1e-6), axis=1); c[:, 3] = np.clip(0.42 + 0.6 * o, 0, 1); return c
def pieces(n, t):
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]]]); return connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)), directed=False)


def put(name, parts, k, sink=0.0, turn=0.0, keep=None, extras=None, round_leaves=False):
    """one named model from gathered parts, k times as large"""
    by = {}; a = math.radians(turn); R = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]]) @ TURN[:3, :3]; tall = max(q['p'][:, 1].max() for q in parts) * k; ao = name if any(q['top'] and q['tex'].get('aoTex') for q in parts) else None; low = []
    for q in parts:
        if keep and not re.search(keep, q['tex'].get('baseTex', '')): continue
        m, leaf = material(q['tex'], ao if q['top'] and q['tex'].get('aoTex') else None); p = q['p'] @ R.T * k - [0, sink, 0]; n = q['n'] @ R.T; uv = np.c_[q['u'][:, 0], 1 - q['u'][:, 1]]; uv2 = np.c_[q['u2'][:, 0], 1 - q['u2'][:, 1]]; col = None
        if leaf:
            col = wind(p, uv, q['t'], tall); c = p.mean(0); r = (p - c) / (np.ptp(p, axis=0) / 2 + 1e-6)
            if round_leaves: r[:, 1] += 0.35; r /= np.maximum(np.linalg.norm(r, axis=1, keepdims=True), 1e-6); n = np.where((n * r).sum(1, keepdims=True) < 0, -n, n) * 0.3 + r; n /= np.linalg.norm(n, axis=1, keepdims=True)
        else: low.append(p[q['t']])
        by.setdefault(m, []).append((p, n, uv, q['t'], col, uv2))
    out = []
    for m, L in by.items():
        o = np.cumsum([0] + [len(x[0]) for x in L]); out.append((np.concatenate([x[0] for x in L]), np.concatenate([x[1] for x in L]), np.concatenate([x[2] for x in L]), np.concatenate([x[3] + o[i] for i, x in enumerate(L)]).reshape(-1), m, np.concatenate([x[4] for x in L]) if L[0][4] is not None else None, np.concatenate([x[5] for x in L])))
    P.mesh(name, out); info = P.info[name]; print(f'{name:14}', info['size'], info['tris'], 'tris'); SOUP[name] = np.concatenate(low) if low else None; return out


SOUP = {}
put('farmhouse', gather(ST + 'romans/farmstead.xml'), .66); put('barn', gather(ST + 'gauls/farmstead.xml'), .72); put('stable', gather(ST + 'romans/stable.xml'), .62); put('dairy', gather(ST + 'hellenes/farmstead.xml'), .66); put('hayshed', gather(ST + 'iberians/farmstead.xml'), .66)
put('store', gather(ST + 'romans/storehouse.xml'), .62); put('cottage', gather(ST + 'romans/house.xml', pickv=1), .60); put('sty', gather(ST + 'romans/corral.xml'), .56)
for n, a, k in (('hay_heap', EY + 'hay_a.xml', .62), ('hay_cart', EY + 'hay_cart.xml', .62), ('well', EY + 'well_1_a.xml', .52), ('handcart', EY + 'handcart_1.xml', .5), ('planks', EY + 'wood_pile_1_a.xml', .5), ('sack', EY + 'sack_1.xml', .42), ('crate', EY + 'crate_a.xml', .46), ('basket', EY + 'basket_rome_a.xml', .42), ('food', EY + 'food_sack.xml', .5), ('table', EY + 'table1_long.xml', .43), ('bench', EY + 'bench_1.xml', .43), ('wall_long', EY + 'fence_rock_long.xml', .34), ('wall_short', EY + 'fence_rock_short.xml', .34), ('hay_row', SP + 'iberians/farmstead_hay.xml', .6)): put(n, gather(a), k)
put('wagon', gather('props/special/wagon_two_wheel_empty.xml', skip=r'decal|blanket|peytral|hair|flag'), .5, keep='wooden_wagon')
for n, a, k in (('apple', 'apple.xml', .46), ('blossom', 'apple_bloom.xml', .46), ('olive', 'olive.xml', .44), ('poplar', 'poplar_lombardy.xml', .72)): put(n, gather(TR + a), k, round_leaves=True)
put('lavender_a', gather(TR + 'lavender_bush_01.xml'), .26, round_leaves=False); put('lavender_b', gather(TR + 'lavender_bush_02.xml'), .26); put('vine', gather(FL + 'forage_grapes.xml'), .42)


# ---- the windmill: the tower, and the sails on their own so that they can turn -----------------------------------
def obj(path):
    V, T, out, cur = [], [], {}, ''
    for l in open(path, errors='replace'):
        q = l.split()
        if not q: continue
        if q[0] == 'v': V.append([float(x) for x in q[1:4]])
        elif q[0] == 'vt': T.append([float(x) for x in q[1:3]])
        elif q[0] == 'o': cur = q[1]
        elif q[0] == 'f': c = [[int(a) if a else 0 for a in (x.split('/') + ['', ''])[:2]] for x in q[1:]]; out.setdefault(cur, []).extend((c[0], c[i], c[i + 1]) for i in range(1, len(c) - 1))
    return np.array(V), np.array(T), out
V, T, tri = obj(os.path.join(MILL, 'windmill.obj')); K = 1.28
def mill(name, key, tex, pivot=None, rough=0.85, sides=False):
    a = np.array(tri[key]); vi, ti = a[:, :, 0].reshape(-1) - 1, a[:, :, 1].reshape(-1) - 1; p = V[vi]; f = np.cross(p[1::3] - p[0::3], p[2::3] - p[0::3]); fn = f / np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-12); n = np.zeros((len(p), 3))
    from collections import defaultdict; at = defaultdict(list); [at[v].append(i // 3) for i, v in enumerate(vi)]
    for i, v in enumerate(vi): g = [j for j in at[v] if fn[j] @ fn[i // 3] > 0.5]; s = f[g].sum(0); n[i] = s / max(np.linalg.norm(s), 1e-12)
    key2 = np.round(np.c_[vi, n * 200, T[ti] * 8192]).astype(np.int64); _, first, inv = np.unique(key2, axis=0, return_index=True, return_inverse=True)
    q = p[first] - (pivot if pivot is not None else 0); R = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float); q = q @ R.T * K; m = n[first] @ R.T; uv = np.c_[T[ti][first][:, 0], 1 - T[ti][first][:, 1]]
    mat = P.material(name, lambda: {'name': 'farm_' + name, 'doubleSided': sides, 'pbrMetallicRoughness': {'baseColorTexture': P.image('farm_' + name, Image.open(os.path.join(MILL, tex + '_COL.jpg')), 88, 1024), 'metallicFactor': 0, 'roughnessFactor': rough}, 'normalTexture': P.image('farm_' + name + '_normal', Image.open(os.path.join(MILL, tex + '_NOR.jpg')), 88, 1024)})
    P.mesh(name, [(q, m, uv, inv.reshape(-1), mat)]); SOUP[name] = q[inv.reshape(-1, 3)] if pivot is None else None; print(f'{name:14}', P.info[name])
S = V[np.unique(np.array(tri['lopatky_Circle.003'])[:, :, 0].reshape(-1) - 1)]; hub = np.array([S[:, 0].min(), (S[:, 1].min() + S[:, 1].max()) / 2, (S[:, 2].min() + S[:, 2].max()) / 2]); mill('mill_tower', 'mlyn_Circle', 'windmill_001_base'); mill('mill_sails', 'lopatky_Circle.003', 'windmill_001_lopatky', hub, sides=True); R = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float); HUB = (R @ hub * K).round(3).tolist()
P.save('farm', {'hub': HUB}); FARM = P
# ---- two hats, in a pack of their own ------------------------------------------------------------------------------
P = Pack(os.path.join(OUT, 'assets/farm_hats'), '0 A.D. by Wildfire Games, http://www.wildfiregames.com, CC BY-SA 3.0 (http://creativecommons.org/licenses/by-sa/3.0/); changed: size'); TURN = np.eye(4)
for n, a, k, low in (('straw_hat', 'hele_straw_01', 1.0, 0.36), ('sea_cap', 'hele_kausia_cap', 1.0, 0.36)):
    q = gather('props/units/helmets/' + a + '.xml'); m, leaf = material(q[0]['tex']); P.mats[m]['doubleSided'] = True; put(n, q, k, sink=low)
P.save('farm_hats'); P = FARM
print('hub', HUB, len(P.nodes), 'models', len(P.images), 'pictures', len(P.blob) // 1024, 'kB')
np.savez(os.path.join(os.environ.get('TMPDIR', '/tmp'), 'farm_soup.npz'), **{k: v for k, v in SOUP.items() if v is not None})
