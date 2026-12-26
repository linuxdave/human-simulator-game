"""Turns the Amazon Lumberyard Bistro street (CC BY 4.0) into a library of separate, tidy objects for this game.

  python3 import_bistro.py <niagara_bistro folder> <project folder>

What it changes (CC BY asks for this to be said): objects are split up and moved to their own origin, specular-gloss materials
become metal-rough, pictures are scaled down and stored as JPEG or PNG, and everything to do with alcohol and smoking is left out.
"""
import collections, hashlib, json, math, os, re, struct, sys
import numpy as np
from PIL import Image

SRC, OUT = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
DST = os.path.join(OUT, 'assets/bistro')
TEX = os.path.join(DST, 'textures')
os.makedirs(TEX, exist_ok=True)
g = json.load(open(os.path.join(SRC, 'bistro.gltf')))
BIN = [open(os.path.join(SRC, b['uri']), 'rb').read() for b in g['buffers']]
N, A, M, MAT, V = g['nodes'], g['accessors'], g['meshes'], g['materials'], g['bufferViews']
CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def read(i):
    a = A[i]; v = V[a['bufferView']]; t = np.dtype(CT[a['componentType']]); w = WIDTH[a['type']]
    off = v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride', 0) or t.itemsize * w
    raw = np.frombuffer(BIN[v['buffer']], np.uint8, st * (a['count'] - 1) + t.itemsize * w, off)
    if st == t.itemsize * w: out = raw.view(t).reshape(a['count'], w)
    else: out = np.lib.stride_tricks.as_strided(raw, (a['count'], t.itemsize * w), (st, 1)).copy().view(t).reshape(a['count'], w)
    if a.get('normalized'): out = out.astype(np.float32) / np.iinfo(t).max
    return out


def local(n):
    if 'matrix' in n: return np.array(n['matrix'], float).reshape(4, 4).T
    t = n.get('translation', [0, 0, 0]); x, y, z, w = n.get('rotation', [0, 0, 0, 1]); s = n.get('scale', [1, 1, 1])
    R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m = np.eye(4); m[:3, :3] = R * np.array(s); m[:3, 3] = t; return m


W = {}
def walk(i, P):
    W[i] = P @ local(N[i])
    for c in N[i].get('children', []): walk(c, W[i])
for r in g['scenes'][0]['nodes']: walk(r, np.eye(4))

SKIP = re.compile(r'liquor|wine|ashtray|beer|interior|ceiling|napkin|geomcache_off|wicker|glass_ornament|CameraAmazon|Menusign|cash', re.I)
SKIPMAT = re.compile(r'liquor|wine|beer|ashtray|interior|menusign', re.I)


def meshes_under(i, every=False):
    out, st = [], [i]
    while st:
        k = st.pop(); st += N[k].get('children', [])
        if 'mesh' in N[k] and (every or not SKIP.search(N[k].get('name', ''))): out.append(k)
    return sorted(out)


# ---- pictures ----------------------------------------------------------------------------------------------------
used_tex = {}
def picture(ti, kind, big=False):
    t = g['textures'][ti]; src = g['images'][t.get('extensions', {}).get('MSFT_texture_dds', {}).get('source', t.get('source'))]['uri']
    key = (src.lower(), kind)
    if key in used_tex: return used_tex[key]
    im = Image.open(os.path.join(SRC, src)); im.load()
    alpha = im.mode == 'RGBA' and np.asarray(im.getchannel('A')).min() < 250
    side = max(im.size); goal = 2048 if big else 1024
    if side > goal: im = im.resize((max(4, im.width * goal // side), max(4, im.height * goal // side)), Image.LANCZOS)
    name = re.sub(r'[^a-z0-9_]', '_', os.path.splitext(os.path.basename(src))[0].lower())
    if kind == 'color' and alpha: fn = name + '.png'; im.convert('RGBA').save(os.path.join(TEX, fn), optimize=False)
    else: fn = name + '.jpg'; im.convert('RGB').save(os.path.join(TEX, fn), quality=80 if kind == 'normal' else 86, subsampling=0 if kind == 'normal' else 2)
    used_tex[key] = (fn, alpha); return used_tex[key]


def spec_to_mr(spec_ti, gloss, name):
    """Specular colour to a metal-rough picture: bright specular means metal."""
    fn, _ = picture(spec_ti, 'spec')
    p = os.path.join(TEX, fn); out = fn.rsplit('.', 1)[0] + '_mr.jpg'
    if not os.path.exists(os.path.join(TEX, out)):
        a = np.asarray(Image.open(p).convert('RGB'), np.float32) / 255
        lum = a.mean(2); metal = np.clip((lum - 0.12) / 0.38, 0, 1); rough = np.clip(1 - gloss * (0.55 + 0.45 * np.clip(lum * 2.2, 0, 1)), 0.08, 1)
        Image.fromarray((np.dstack([np.ones_like(lum), rough, metal]) * 255).astype(np.uint8)).save(os.path.join(TEX, out), quality=88)
    return out, p


BIG = re.compile(r'cobble|pavement|brick_large|bricks_large|curb|linde|stone', re.I)
mat_out, mat_index = [], {}
images, image_index = [], {}
def image(fn):
    if fn not in image_index: image_index[fn] = len(images); images.append(fn)
    return image_index[fn]


def material(mi):
    if mi in mat_index: return mat_index[mi]
    m = MAT[mi]; nice = re.sub(r'^LMBR_[0-9a-f]+_', '', m['name']); sg = m.get('extensions', {}).get('KHR_materials_pbrSpecularGlossiness', {}); mr = m.get('pbrMetallicRoughness', {})
    big = bool(BIG.search(m['name'])); d = sg.get('diffuseTexture', mr.get('baseColorTexture')); s = sg.get('specularGlossinessTexture'); gloss = sg.get('glossinessFactor', 0.35)
    col = list(sg.get('diffuseFactor', mr.get('baseColorFactor', [1, 1, 1, 1]))); spec = np.mean(sg.get('specularFactor', [0.04] * 3)) if not s else 0.04
    out = {'name': f'{nice}_{mi:03d}', 'pbrMetallicRoughness': {'baseColorFactor': col, 'metallicFactor': 0.0, 'roughnessFactor': float(np.clip(1 - gloss, 0.12, 1))}}
    alpha = False
    if d: fn, alpha = picture(d['index'], 'color', big); out['pbrMetallicRoughness']['baseColorTexture'] = {'index': image('textures/' + fn)}
    if s:
        fn, _ = spec_to_mr(s['index'], gloss, nice); out['pbrMetallicRoughness'].update({'metallicFactor': 1.0, 'roughnessFactor': 1.0, 'metallicRoughnessTexture': {'index': image('textures/' + fn)}})
    elif spec > 0.25: out['pbrMetallicRoughness']['metallicFactor'] = 0.9
    if m.get('normalTexture'): fn, _ = picture(m['normalTexture']['index'], 'normal', big); out['normalTexture'] = {'index': image('textures/' + fn)}
    if m.get('emissiveTexture'): fn, _ = picture(m['emissiveTexture']['index'], 'emit'); out['emissiveTexture'] = {'index': image('textures/' + fn)}; out['emissiveFactor'] = [1, 1, 1]
    elif any(m.get('emissiveFactor', [0])): out['emissiveFactor'] = [min(1, v) for v in m['emissiveFactor']]
    leafy = re.search(r'leaf|leaves|flower|ivy|foliage|plants|branch', nice, re.I)
    if re.search(r'glass', nice, re.I) and not alpha:
        out['pbrMetallicRoughness'].update({'baseColorFactor': [0.05, 0.07, 0.08, 1], 'metallicFactor': 0.0, 'roughnessFactor': 0.06})
    if m.get('alphaMode') == 'MASK' or (alpha and leafy): out['alphaMode'] = 'MASK'; out['alphaCutoff'] = m.get('alphaCutoff', 0.4)
    elif m.get('alphaMode') == 'BLEND': out['alphaMode'] = 'BLEND' if alpha else 'OPAQUE'
    if m.get('doubleSided') or leafy: out['doubleSided'] = True
    mat_index[mi] = len(mat_out); mat_out.append(out); return mat_index[mi]


# ---- objects -----------------------------------------------------------------------------------------------------
def bake(nodes, F):
    """All triangles of some nodes, in frame F, gathered by material."""
    by = collections.defaultdict(lambda: [[], [], [], [], 0])
    for k in nodes:
        m = F @ W[k]; R = m[:3, :3]; flip = np.linalg.det(R) < 0; NR = np.linalg.inv(R).T
        for p in M[N[k]['mesh']]['primitives']:
            if SKIPMAT.search(MAT[p['material']]['name']): continue
            at = p['attributes']; pos = read(at['POSITION']).astype(np.float64) @ R.T + m[:3, 3]
            nor = read(at['NORMAL']).astype(np.float64) @ NR.T; nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)
            uv = read(at['TEXCOORD_0']).astype(np.float64) if 'TEXCOORD_0' in at else np.zeros((len(pos), 2))
            idx = read(p['indices']).reshape(-1).astype(np.int64)
            if flip: idx = idx.reshape(-1, 3)[:, ::-1].reshape(-1)
            e = by[p['material']]; e[0].append(pos); e[1].append(nor); e[2].append(uv); e[3].append(idx + e[4]); e[4] += len(pos)
    return {k: (np.concatenate(v[0]), np.concatenate(v[1]), np.concatenate(v[2]), np.concatenate(v[3])) for k, v in by.items()}


def weld(pos, nor, uv, idx):
    key = np.concatenate([np.round(pos * 2000), np.round(nor * 60), np.round(uv * 4096)], 1).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1)
    order = np.argsort(first); rank = np.empty_like(order); rank[order] = np.arange(len(order)); f = first[order]
    t = rank[inv[idx]].reshape(-1, 3); t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
    return pos[f], nor[f], uv[f], t.reshape(-1)


class Pack:
    """Many objects in one glTF, so that they share materials and pictures."""
    def __init__(self): self.blob, self.views, self.accs, self.meshes, self.nodes = bytearray(), [], [], [], []

    def add(self, a, target):
        while len(self.blob) % 4: self.blob.append(0)
        self.views.append({'buffer': 0, 'byteOffset': len(self.blob), 'byteLength': a.nbytes, 'target': target}); self.blob.extend(a.tobytes()); return len(self.views) - 1

    def mesh(self, name, parts):
        prims, tris = [], 0
        for mi, (pos, nor, uv, idx) in sorted(parts.items(), key=lambda kv: -len(kv[1][3])):
            pos, nor, uv, idx = weld(pos, nor, uv, idx)
            if not len(idx): continue
            tris += len(idx) // 3; P, NO, U = ((np.round(a * 2 ** n) / 2 ** n).astype('<f4') for a, n in ((pos, 11), (nor, 7), (uv, 12))); I = idx.astype('<u4') if len(P) > 65535 else idx.astype('<u2')
            k = len(self.accs)
            self.accs += [{'bufferView': self.add(P, 34962), 'componentType': 5126, 'count': len(P), 'type': 'VEC3', 'min': P.min(0).tolist(), 'max': P.max(0).tolist()}, {'bufferView': self.add(NO, 34962), 'componentType': 5126, 'count': len(P), 'type': 'VEC3'}, {'bufferView': self.add(U, 34962), 'componentType': 5126, 'count': len(P), 'type': 'VEC2'}, {'bufferView': self.add(I, 34963), 'componentType': 5125 if I.dtype == np.dtype('<u4') else 5123, 'count': len(I), 'type': 'SCALAR'}]
            prims.append({'attributes': {'POSITION': k, 'NORMAL': k + 1, 'TEXCOORD_0': k + 2}, 'indices': k + 3, 'material': material(mi)})
        if prims: self.nodes.append({'name': name, 'mesh': len(self.meshes)}); self.meshes.append({'name': name, 'primitives': prims})
        return tris

    def save(self, name):
        doc = {'asset': {'version': '2.0', 'generator': 'import_bistro.py', 'copyright': 'Amazon Lumberyard Bistro, ORCA, CC BY 4.0'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(self.nodes)))}], 'nodes': self.nodes, 'meshes': self.meshes, 'materials': mat_out, 'accessors': self.accs, 'bufferViews': self.views, 'buffers': [{'uri': name + '.bin', 'byteLength': len(self.blob)}], 'samplers': [{'magFilter': 9729, 'minFilter': 9987, 'wrapS': 10497, 'wrapT': 10497}], 'images': [{'uri': i} for i in images], 'textures': [{'source': i, 'sampler': 0} for i in range(len(images))]}
        open(os.path.join(DST, name + '.bin'), 'wb').write(self.blob); json.dump(doc, open(os.path.join(DST, name + '.gltf'), 'w'))


library, layout = {}, []
def yaw_of(m):
    x = m[:3, 0]; return math.atan2(-x[2], x[0])


pack, kinds = Pack(), collections.Counter()
def take(root_ids, keep_place, every=False):
    """Files each object once. The street's copies are turned vertex by vertex, so a copy is found by its pictures' coordinates,
    which do not turn, and its place is solved from the points."""
    for r in root_ids:
        nm = N[r].get('name', '')
        if SKIP.search(nm) and not every: continue
        nodes = meshes_under(r, every)
        if not nodes: continue
        parts = bake(nodes, np.eye(4))
        if not parts: continue
        if keep_place:      # the square opens to the sea here, so its north-eastern wall goes
            for k in list(parts):
                if re.search('bricks_red_small|concrete', MAT[k]['name']):
                    p, n, u, ix = parts[k]; tri = ix.reshape(-1, 3); keep = p[tri].mean(1)[:, 2] > 42; ids, back = np.unique(tri[keep].reshape(-1), return_inverse=True); parts[k] = (p[ids], n[ids], u[ids], back.reshape(-1))
        P = np.concatenate([parts[k][0] for k in sorted(parts)]); h = hashlib.md5()
        for k in sorted(parts): h.update(str(k).encode()); h.update(np.round(parts[k][2], 3).astype('<f4').tobytes()); h.update(str(len(parts[k][3])).encode())
        sig, found = h.hexdigest(), None
        for L in library.get(sig, []) if not keep_place else []:
            q = np.c_[L['pos'], np.ones(len(P))]; pick = np.linspace(0, len(P) - 1, min(len(P), 4000)).astype(int); X = np.linalg.lstsq(q[pick], P[pick], rcond=None)[0]
            if np.abs(q @ X - P).max() < 0.03: found = (L, X.T); break
        if not found:
            kind = re.sub(r'_*[0-9]+$', '', re.sub(r'^_+|_+$', '', re.sub(r'[^a-z0-9]+', '_', nm.lower()))); lo, hi = P.min(0), P.max(0); mid = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
            name = f'{kind}_{kinds[kind] + 1}'; tris = pack.mesh(name, {k: (p[0] - mid, p[1], p[2], p[3]) for k, p in parts.items()})
            if not tris: continue
            kinds[kind] += 1; L = {'name': name, 'size': (hi - lo).tolist(), 'tris': tris, 'pos': P, 'mid': mid}; library.setdefault(sig, []).append(L); found = (L, np.eye(4)[:3])
        L, X = found; o = X[:, :3] @ L['mid'] + X[:, 3]
        layout.append({'asset': L['name'], 'from': nm, 'x': [round(float(v), 4) for v in np.r_[X[:, 0], X[:, 1], X[:, 2], o]]})


groups = {n: N[i].get('children', []) for n, i in (('awnings', 15), ('buildings', 51), ('extra', 169), ('props', 928), ('roads', 5110), ('barriers', 5126), ('plants', 5277), ('lights', 5512))}
for n, ids in groups.items(): take(ids, n in ('roads',))
# the café's inside: the room itself, its tables, chairs, lights and radiators; nothing from behind the bar
top = lambda pat, group=None: [i for i, n in enumerate(N) if 'mesh' not in n and re.search(pat, n.get('name', ''))]
take(top(r'^paris_building_01_interior'), False, True); take(top(r'^Paris_Bistro_Interior_(Table|Chair)'), False, True); take(top(r'^(paris_wall_light_interior_\d|paris_radiator|paris_coat_rack|paris_ceiling_light|paris_ceilingfan)'), False, True)
pack.save('town')
every = [L for v in library.values() for L in v]
json.dump({'assets': {L['name']: {'size': [round(v, 2) for v in L['size']], 'tris': L['tris']} for L in every}, 'layout': layout}, open(os.path.join(DST, 'layout.json'), 'w'), indent=0)
size = sum(os.path.getsize(os.path.join(dp, f)) for dp, _, fs in os.walk(DST) for f in fs)
for f in os.listdir(TEX):
    if f.endswith('_spec.jpg'): os.remove(os.path.join(TEX, f))
print(len(every), 'objects,', len(layout), 'placed,', sum(L['tris'] for L in every), 'triangles,', len(os.listdir(TEX)), 'pictures,', round(size / 1e6), 'MB')
