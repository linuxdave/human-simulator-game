"""Trees, plants, rocks and cliffs by Poly Haven (CC0), taken from two scenes in the Babylon.js asset library.
   python3 import_nature.py <forest.glb> <cliff.glb> <project folder>       (both files first unpacked with node/decode.mjs)"""
import json, os, re, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
F, C, OUT = Glb(sys.argv[1]), Glb(sys.argv[2]), os.path.join(sys.argv[3], 'assets/nature')
P = Pack(OUT, 'Poly Haven, CC0 1.0')
ALL = '--all' in sys.argv


def mat(G, src, mi):
    m = G.g['materials'][mi]; nm = re.sub(r'(_PBR|\.\d+)', '', m['name']); key = f'{src}_{mi}'
    def make():
        p = m.get('pbrMetallicRoughness', {}); out = {'name': nm, 'pbrMetallicRoughness': {'baseColorFactor': p.get('baseColorFactor', [1, 1, 1, 1]), 'metallicFactor': 0.0, 'roughnessFactor': p.get('roughnessFactor', 1.0)}}
        if 'baseColorTexture' in p:
            im, _ = G.picture(p['baseColorTexture']['index']); im.load(); out['pbrMetallicRoughness']['baseColorTexture'] = P.image(nm + '_color', im)
            if im.mode == 'RGBA' and im.getchannel('A').getextrema()[0] < 60: out.update({'alphaMode': 'MASK', 'alphaCutoff': 0.4, 'doubleSided': True})
        if 'metallicRoughnessTexture' in p: im, _ = G.picture(p['metallicRoughnessTexture']['index']); out['pbrMetallicRoughness']['metallicRoughnessTexture'] = P.image(nm + '_mr', im.convert('RGB'), 82)
        if 'normalTexture' in m: im, _ = G.picture(m['normalTexture']['index']); out['normalTexture'] = P.image(nm + '_normal', im.convert('RGB'), 90)
        return out
    return P.material(key, make)


def upright(G, n):
    """The world matrix of the copy that stands straightest"""
    e = G.N[n].get('extensions', {}).get('EXT_mesh_gpu_instancing'); base = G.W[n]
    if not e: return base
    a = e['attributes']; c = G.g['accessors'][next(iter(a.values()))]['count']
    t = G.read(a['TRANSLATION']) if 'TRANSLATION' in a else np.zeros((c, 3)); q = G.read(a['ROTATION']) if 'ROTATION' in a else np.tile([0, 0, 0, 1.0], (c, 1)); s = G.read(a['SCALE']) if 'SCALE' in a else np.ones((c, 3))
    best = max(range(min(c, 3000)), key=lambda i: (base @ trs(t[i], q[i], s[i]))[1, 1] / np.linalg.norm((base @ trs(t[i], q[i], s[i]))[:3, 1])); return base @ trs(t[best], q[best], s[best])


def put(G, src, n, name):
    M = upright(G, n); parts = G.bake(G.N[n]['mesh'], M); allp = np.concatenate([q[0] for q in parts.values()]); lo, hi = allp.min(0), allp.max(0); mid = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
    P.mesh(name, [(q[0] - mid, q[1], q[2], q[3], mat(G, src, m)) for m, q in parts.items()])


KEEP = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'nature_pick.json'))) if not ALL else None
for G, src in ((F, 'f'), (C, 'c')):
    for i, n in enumerate(G.N):
        if 'mesh' not in n: continue
        k = f"{src}{n.get('name', i).replace('prototype_', '')}".lower()
        if ALL:
            t = sum(G.g['accessors'][p['indices']]['count'] // 3 for p in G.g['meshes'][n['mesh']]['primitives']); mn = G.g['materials'][G.g['meshes'][n['mesh']]['primitives'][0]['material']]['name']
            if t > 60000 or 'terrain' in mn or ('fir_twig' in mn and t < 100) or 'dead_branches' in mn: continue
            put(G, src, i, k + '_' + re.sub(r'(_PBR|\.\d+)', '', mn))
        elif k in KEEP: put(G, src, i, KEEP[k])
P.save('nature'); print(len(P.nodes), 'objects', sum(v['tris'] for v in P.info.values()), 'triangles', len(P.images), 'pictures')
