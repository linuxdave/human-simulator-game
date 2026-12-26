"""Small fish for the shallows, from 0 A.D. by Wildfire Games (CC BY-SA 3.0).
   python3 make_shoal.py <project folder> <0 A.D. art folder>      ->  assets/sea"""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
import dae
OUT = os.path.abspath(sys.argv[1]); ART = sys.argv[2]; DIR = os.path.join(OUT, 'assets/sea'); os.makedirs(os.path.join(DIR, 'textures'), exist_ok=True)
d = dae.load(os.path.join(ART, 'meshes/skeletal/fish_single.dae')); ctl = [c for c in d.r.iter('controller') if c.find('skin') is not None][0]; sk = ctl.find('skin'); parts = d.shape(d.ids[sk.get('source').lstrip('#')]); up = d.level()[:3, :3]
P = np.concatenate([q[1] for q in parts]) @ up.T; U = np.concatenate([q[3] for q in parts]); o = np.cumsum([0] + [len(q[1]) for q in parts]); T = np.concatenate([q[5] + o[i] for i, q in enumerate(parts)])
size = np.ptp(P, axis=0); print('as it comes', size.round(3), len(T), 'triangles')
if size[0] > size[2]: P = P[:, [2, 1, 0]] * [1, 1, -1]
P = P - (P.min(0) + P.max(0)) / 2; P *= 0.30 / np.ptp(P[:, 2]); f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
if (P[T[:, 0]] * f).sum() < 0: T = T[:, ::-1]
thick = [np.ptp(P[np.abs(P[:, 2] - z) < 0.03][:, 1]) if (np.abs(P[:, 2] - z) < 0.03).any() else 0 for z in (-0.10, 0.10)]; print('height at both ends', thick)
f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); N = np.zeros_like(P); [np.add.at(N, T[:, k], f) for k in range(3)]; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
C = Pack(DIR, 'From 0 A.D. by Wildfire Games, http://www.wildfiregames.com, CC BY-SA 3.0 (http://creativecommons.org/licenses/by-sa/3.0/); changed: size, no skeleton')
Image.open(os.path.join(ART, 'textures/skins/skeletal/animal_fish_generic.png')).convert('RGB').save(os.path.join(DIR, 'textures', 'small_fish.jpg'), quality=92)
I = T.reshape(-1).astype('<u2'); prim = {'attributes': {'POSITION': C.acc(P.astype('<f4'), 'VEC3', 34962, box=True), 'NORMAL': C.acc(N.astype('<f4'), 'VEC3', 34962), 'TEXCOORD_0': C.acc(np.c_[U[:, 0], 1 - U[:, 1]].astype('<f4'), 'VEC2', 34962)}, 'indices': C.acc(I.reshape(-1, 1), 'SCALAR', 34963, comp=5123)}
C.nodes.append({'name': 'small_fish', 'mesh': 0}); C.meshes.append({'name': 'small_fish', 'primitives': [prim]}); C.info['small_fish'] = {'tris': len(T)}; C.save('sea'); print('small_fish', np.ptp(P, axis=0).round(3), len(T), 'triangles')
