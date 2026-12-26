"""The ship: Poly Haven's Dutch Ship Medium (CC0), turned so that its bow looks south, and what it feels like to walk about on.
Its wheel is off a farm wagon from 0 A.D. (CC BY-SA 3.0), and is therefore kept in a pack of its own.
   python3 make_ship.py <project folder> <folder with dutch_ship_medium_1k.gltf> <0 A.D. art folder>   ->  assets/ship, assets/ship_wheel, data/ship.json"""
import json, os, sys
import cv2, fast_simplification
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
OUT = os.path.abspath(sys.argv[1]); G = Glb(os.path.join(sys.argv[2], 'dutch_ship_medium_1k.gltf')); R = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float); M = np.eye(4); M[:3, :3] = R
P = Pack(os.path.join(OUT, 'assets/ship'), 'Dutch Ship Medium by Poly Haven, CC0 1.0, https://polyhaven.com/a/dutch_ship_medium'); soup = {}
for i, n in enumerate(G.N):
    name = 'ship_' + n['name'].split('_')[-1]; parts = []
    for m, (p, no, uv, idx) in G.bake(n['mesh'], M @ G.W[i]).items():
        g = G.g['materials'][m]; b = g['pbrMetallicRoughness']; q = lambda t: G.picture(t['index'])[0].convert('RGB')
        mat = P.material(name, lambda: {'name': name, 'doubleSided': name == 'ship_sails', 'pbrMetallicRoughness': {'baseColorTexture': P.image(name + '_diff', q(b['baseColorTexture']), 92), 'metallicRoughnessTexture': P.image(name + '_arm', q(b['metallicRoughnessTexture']), 90)}, 'occlusionTexture': P.image(name + '_arm', q(b['metallicRoughnessTexture'])), 'normalTexture': P.image(name + '_normal', q(g['normalTexture']), 92)}); parts.append((p, no, uv, idx, mat)); soup[name] = p[idx.reshape(-1, 3)]
    print(name, P.mesh(name, parts), 'triangles')
P.save('ship')

# ---- the ship's wheel ----------------------------------------------------------------------------------------------
import dae
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
Q = Pack(os.path.join(OUT, 'assets/ship_wheel'), '0 A.D. by Wildfire Games, http://www.wildfiregames.com, CC BY-SA 3.0 (http://creativecommons.org/licenses/by-sa/3.0/); changed: one wheel of a wagon, smaller'); out = []
for nm, mt, p, no, u, u2, t in dae.load(os.path.join(sys.argv[3], 'meshes/props/special/wagon_two_wheel_empty.dae')).still():
    w = np.unique(np.round(p, 3), axis=0, return_inverse=True)[1].reshape(-1); e = w[t]; e = np.concatenate([e[:, [0, 1]], e[:, [1, 2]]]); c = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (w.max() + 1,) * 2), directed=False)[1][w]
    for k in range(c.max() + 1):
        s = c == k; m = p[s].mean(0); z = np.ptp(p[s], axis=0)
        if m[0] > 1.40 and abs(m[2] + 2.58) < 0.05 and abs(m[1] - 1.42) < 0.05 and z[0] < 0.3: tr = t[s[t[:, 0]]]; ids, inv = np.unique(tr, return_inverse=True); q = (p[ids] - [1.46, 1.415, -2.59]) * 0.42; A = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float); out.append((q @ A.T, no[ids] @ A.T, np.c_[u[ids][:, 0], 1 - u[ids][:, 1]], inv.reshape(-1)))
o = np.cumsum([0] + [len(x[0]) for x in out]); mw = Q.material('wheel', lambda: {'name': 'ship_wheel', 'doubleSided': True, 'pbrMetallicRoughness': {'baseColorTexture': Q.image('ship_wheel', Image.open(os.path.join(sys.argv[3], 'textures/skins/props/wooden_wagon.png')).convert('RGB').resize((512, 512), Image.BICUBIC), 92), 'metallicFactor': 0, 'roughnessFactor': 0.75}})
print('wheel', len(out), 'pieces', Q.mesh('ship_wheel', [(np.concatenate([x[0] for x in out]), np.concatenate([x[1] for x in out]), np.concatenate([x[2] for x in out]), np.concatenate([x[3] + o[i] for i, x in enumerate(out)]), mw)]), 'triangles', Q.info['ship_wheel']['size']); Q.save('ship_wheel')

# ---- the decks, as one smooth sheet with the rails standing up as walls, and a skirt down to the keel ------------
T, c, X0, Z0 = soup['ship_hull'], 0.05, -3.0, -11.0; w, h = int(6.0 / c) + 1, int(23.6 / c) + 1; H = np.full((h, w), -9.0); a, b, d = T[:, 0], T[:, 1], T[:, 2]
n = np.ceil(np.max([np.linalg.norm(b - a, axis=1), np.linalg.norm(d - a, axis=1), np.linalg.norm(d - b, axis=1)], 0) / (c * .5)).astype(int).clip(1, 400)
for k in np.unique(n):
    s = n == k; u, v = np.meshgrid(np.arange(k + 1), np.arange(k + 1)); q = (u + v) <= k; u, v = (u[q] / k)[None, :, None], (v[q] / k)[None, :, None]; Q = (a[s][:, None] * (1 - u - v) + b[s][:, None] * u + d[s][:, None] * v).reshape(-1, 3); i, j = ((Q[:, 0] - X0) / c + .5).astype(int), ((Q[:, 2] - Z0) / c + .5).astype(int); o = (i >= 0) & (i < w) & (j >= 0) & (j < h); np.maximum.at(H, (j[o], i[o]), Q[o, 1])
zz, xx = np.mgrid[0:h, 0:w]; zz, xx = zz * c + Z0, xx * c + X0
H = np.where(np.hypot(xx, zz + 3.05) < 0.95, np.where(np.hypot(xx, zz + 3.05) < 0.22, H, 1.70), H)          # the capstan's bars would only trip people up
H = cv2.morphologyEx(H.astype(np.float32), cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8)); out = H < 0.75; H = np.where(out, -2.0, H); H = np.where((zz < -9.35) | (zz > 11.2), -2.0, H); H = cv2.resize(H[::2, ::2], None, fx=1, fy=1); h2, w2 = H.shape; c2 = c * 2
rail = cv2.dilate(H, np.ones((3, 3), np.uint8)); v = np.stack([np.arange(w2)[None, :].repeat(h2, 0) * c2 + X0, H, np.arange(h2)[:, None].repeat(w2, 1) * c2 + Z0], -1).reshape(-1, 3); f = []
for j in range(h2 - 1):
    for i in range(w2 - 1):
        q = [j * w2 + i, j * w2 + i + 1, (j + 1) * w2 + i + 1, (j + 1) * w2 + i]
        if max(H.flat[k] for k in q) < -1.9: continue
        f += [(q[0], q[2], q[1]), (q[0], q[3], q[2])]
f = np.array(f); v2, f2 = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=2600, agg=4.0); err = 0; print('decks', len(f), '->', len(f2), 'triangles')
cyl = [[[0, 1.6, -.28], [0, 22.0, -1.15], .16], [[0, 2.9, 6.0], [0, 20.4, 5.3], .15], [[0, 3.0, -5.98], [0, 14.5, -6.5], .12], [[0, 3.6, 6.6], [0, 6.6, 13.4], .14]]
R_ = soup['ship_rigging']; C = R_.mean(1); yards = []
for lo, hi, z0 in ((9.0, 11.2, 0.0), (8.4, 10.6, 6.2)):
    s = (C[:, 1] > lo) & (C[:, 1] < hi) & (np.abs(C[:, 0]) > 1.3) & (np.abs(C[:, 2] - z0) < 2.2); q = C[s]; e = [q[q[:, 0] < 0], q[q[:, 0] > 0]]; best = []
    for g in e: k = np.argsort(-np.abs(g[:, 0]))[:40]; best.append(np.median(g[k], 0))
    yards.append([best[0].round(2).tolist(), best[1].round(2).tolist(), .1]); print('yard', yards[-1])
tops = []
for z0, lo, hi in ((-.72, 9.6, 11.0), (5.66, 8.8, 10.9)):
    s = (np.hypot(C[:, 0], C[:, 2] - z0) < 1.05) & (C[:, 1] > lo) & (C[:, 1] < hi); t = R_[s]; nr = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); up = np.abs(nr[:, 1]) > .85 * np.linalg.norm(nr, axis=1); y = C[s][up][:, 1]; wt = np.linalg.norm(nr[up], axis=1); hist, ed = np.histogram(y, 28, (lo, hi), weights=wt); k = hist.argmax(); q = t[up][(y > ed[k] - .05) & (y < ed[k + 1] + .05)].reshape(-1, 3); r = np.percentile(np.hypot(q[:, 0], q[:, 2] - z0), 97); tops.append([[0, round(float(ed[k + 1]), 2), z0], round(float(r), 2)]); print('crow\'s nest', tops[-1])
at = lambda x, z: round(float(H[int(round((z - Z0) / c2)), int(round((x - X0) / c2))]), 3)
json.dump({'deck': np.round(v2[f2].reshape(-1), 3).tolist(), 'masts': cyl, 'yards': yards, 'tops': tops, 'helm': [0, at(0.5, -8.35), -8.35], 'wheel': [0, at(0.5, -7.85), -7.85], 'waist': [1.25, at(1.25, 1.4), 1.4], 'rail': 2.25}, open(os.path.join(OUT, 'data/ship.json'), 'w'), separators=(',', ':')); print('helm', at(0.5, -8.35), 'wheel', at(0.5, -7.85), 'waist', at(1.25, 1.4), os.path.getsize(os.path.join(OUT, 'data/ship.json')) // 1024, 'kB')
