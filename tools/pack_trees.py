"""Packs the trees grown by node/trees.mjs (EZ-Tree, MIT) with its leaf pictures (MIT) and Poly Haven bark (CC0).
   python3 pack_trees.py trees.json <ez-tree package folder> <forest.glb> <project folder>
Vertex colour: r = how much the wind moves it, g = its own rhythm, b = flutter, a = how open to the sky it is."""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
T = json.load(open(sys.argv[1])); EZ = os.path.join(sys.argv[2], 'src/lib/assets'); F = Glb(sys.argv[3]); P = Pack(os.path.join(sys.argv[4], 'assets/trees'), 'Trees grown with EZ-Tree by Daniel Greenheck (MIT); bark by Poly Haven (CC0)')
rng = np.random.default_rng(4)


def bark(kind):
    def make():
        if kind == 'pine':
            m = [m for m in F.g['materials'] if m['name'].startswith('pine_bark')][0]; p = m['pbrMetallicRoughness']
            c, n, r = F.picture(p['baseColorTexture']['index'])[0], F.picture(m['normalTexture']['index'])[0], F.picture(p['metallicRoughnessTexture']['index'])[0]
            return {'name': 'bark_pine', 'pbrMetallicRoughness': {'baseColorTexture': P.image('bark_pine_color', c.convert('RGB')), 'metallicFactor': 0, 'metallicRoughnessTexture': P.image('bark_pine_mr', r.convert('RGB'), 80)}, 'normalTexture': P.image('bark_pine_normal', n.convert('RGB'))}
        o = lambda k: Image.open(f'{EZ}/bark/{kind}_{k}_1k.jpg'); rough = np.asarray(o('roughness').convert('L')); mr = np.dstack([np.full_like(rough, 255), rough, np.zeros_like(rough)])
        return {'name': f'bark_{kind}', 'pbrMetallicRoughness': {'baseColorTexture': P.image(f'bark_{kind}_color', o('color').convert('RGB')), 'metallicFactor': 0, 'metallicRoughnessTexture': P.image(f'bark_{kind}_mr', Image.fromarray(mr), 80)}, 'normalTexture': P.image(f'bark_{kind}_normal', o('normal').convert('RGB'))}
    return P.material('bark' + kind, make)


def leaves(kind):
    def make():
        im = Image.open(f'{EZ}/leaves/{kind}_color.png').convert('RGBA')
        return {'name': f'leaf_{kind}', 'alphaMode': 'MASK', 'alphaCutoff': 0.4, 'doubleSided': True, 'pbrMetallicRoughness': {'baseColorTexture': P.image(f'leaf_{kind}', im, size=1024), 'metallicFactor': 0, 'roughnessFactor': 0.72}}
    return P.material('leaf' + kind, make)


BARK = {'oak': 'oak', 'ash': 'willow', 'aspen': 'willow', 'pine': 'pine'}
for name, t in T.items():
    W0 = np.array(t['lods'][0]['wood']['p']).reshape(-1, 3); L0 = np.array(t['lods'][0]['leaf']['p']).reshape(-1, 3); top = max(L0[:, 1].max(), W0[:, 1].max()); k = t['height'] / top
    c = (L0 * k); mid = c.mean(0); ext = np.percentile(np.abs(c - mid), 96, axis=0) + 1e-6
    for l, lod in enumerate(t['lods']):
        parts = []
        for kind in ('wood', 'leaf'):
            g = lod[kind]; pos = np.array(g['p']).reshape(-1, 3) * k; nor = np.array(g['n']).reshape(-1, 3); uv = np.array(g['u']).reshape(-1, 2); idx = np.array(g['i']).astype(np.int64); h = np.clip(pos[:, 1] / t['height'], 0, 1); col = np.ones((len(pos), 4))
            if kind == 'leaf':
                q = (pos - mid) / ext; out = np.linalg.norm(q, axis=1); quad = np.arange(len(pos)) // 4; centre = np.stack([np.bincount(quad, pos[:, a]) / np.bincount(quad) for a in range(3)], 1)[quad]
                round_ = (centre - mid) / ext ** 1.0; round_[:, 1] += 0.35; round_ /= np.maximum(np.linalg.norm(round_, axis=1, keepdims=True), 1e-6); nor = np.where((nor * round_).sum(1, keepdims=True) < 0, -nor, nor); nor = nor * 0.35 + round_; nor /= np.linalg.norm(nor, axis=1, keepdims=True)
                phase = rng.random(quad.max() + 1)[quad]; col[:, 0] = 0.25 + 0.75 * np.clip(out, 0, 1.2) / 1.2; col[:, 1] = phase; tip = np.linalg.norm(pos - centre, axis=1); col[:, 2] = np.clip(tip / (tip.max() + 1e-6), 0, 1); col[:, 3] = np.clip(0.28 + 0.72 * np.clip(out, 0, 1) ** 1.5, 0, 1) * np.clip(0.55 + 0.5 * h, 0, 1)
                uv = np.c_[uv[:, 0], 1 - uv[:, 1]]
            else: col[:, 0] = h ** 1.6 * 0.5; col[:, 1] = 0; col[:, 2] = 0; col[:, 3] = np.clip(0.35 + 0.65 * np.clip(1 - h * 1.6, 0, 1), 0, 1); uv = uv * 1.0
            parts.append((pos, nor, uv, idx, bark(BARK[t['leaf']]) if kind == 'wood' else leaves(t['leaf']), col))
        P.mesh(f'{name}_{l}', parts)
P.save('trees'); print(len(P.nodes), 'meshes', len(P.images), 'pictures', round(len(P.blob) / 1e6), 'MB')
