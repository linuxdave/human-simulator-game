"""Flowers and leaves of the game's old town (Amazon Lumberyard Bistro, CC BY 4.0, already in assets/town and in the credits), taken over to the workbench of the city, so that its tubs, baskets and window boxes can be as full as those.
PY tools/city_dress/bistro.py -> .godot/city_build/items/bloom_*.{npz,json}"""
import json, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(1, os.path.join(HERE, '..', 'landfill'))
from kit import *
ITEMS = os.path.join(ROOT, '.godot', 'city_build', 'items'); TOWN = os.path.join(ROOT, 'assets', 'town')
# name: (mesh, its grades from near by to far away, which part of it, its foot stays where it was)
BLOOMS = {'bloom_row': ('flower_bistro_2', ('__l1', '__l2', '__l3'), None), 'bloom_drop': ('paris_flowers_01d_1', ('__l1', '__l2', '__l3'), None), 'bloom_bowl': ('streetlight_flowers_group_1', ('__l2', '__l3', '__l3'), 'right'), 'bloom_ball': ('flowers_bistro_1', ('__l2', '__l3', '__l3'), None)}
PAGES = {'lower': 'paris_flowers_01a', 'oliage': 'paris_foliage_01a'}
d = json.load(open(os.path.join(TOWN, 'town.gltf'))); buf = open(os.path.join(TOWN, 'town.bin'), 'rb').read(); node = {n.get('name'): n for n in d['nodes']}
T = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5122: np.int16, 5120: np.int8, 5121: np.uint8}; N = {'VEC3': 3, 'VEC2': 2, 'VEC4': 4, 'SCALAR': 1}


def read(i):
	a = d['accessors'][i]; v = d['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); n, t = N[a['type']], np.dtype(T[a['componentType']]); s = v.get('byteStride', 0) or n * t.itemsize; r = np.ndarray((a['count'], n), t, buf, o, (s, t.itemsize)).astype(float)
	return r / {np.int8: 127.0, np.uint8: 255.0, np.int16: 32767.0, np.uint16: 65535.0}.get(t.type, 1.0) if a.get('normalized') else r


if __name__ == '__main__':
	for name, (mesh, grades, part) in BLOOMS.items():
		mats = []; tris = []; size = None
		for grade, end in enumerate(grades):
			g = Geo()
			prims = [(p, False) for p in d['meshes'][node[mesh + end]['mesh']]['primitives']]; there = {p['material'] for p, _ in prims}; prims += [(p, True) for p in d['meshes'][node[mesh]['mesh']]['primitives'] if p['material'] not in there]		# what hangs down was never made plainer
			for p, whole in prims:
				m = d['materials'][p['material']]['name']; key = next(v for k, v in PAGES.items() if k in m); mats += [key] if key not in mats else []; P_ = read(p['attributes']['POSITION']); n = read(p['attributes']['NORMAL']); uv = read(p['attributes']['TEXCOORD_0']); t = read(p['indices']).astype(int).reshape(-1, 3)
				if part: t = t[P_[t][:, :, 0].mean(1) > 0]
				if grade == 2 and (whole or end == grades[1]): t = t[np.random.default_rng(3).random(len(t)) < 0.45]
				n = n * 0.45 + np.array([0, 1.0, 0]) * 0.75; n /= np.linalg.norm(n, axis=1, keepdims=True); g.put(P_, n, uv, t[:, ::-1], float(mats.index(key)))
			used = np.unique(g.t); re = np.full(len(g.p), -1); re[used] = np.arange(len(used)); q = Geo(); q.put(g.p[used], g.n[used], g.uv[used], re[g.t], g.page[used]); lo, hi = q.box()
			if part: q.p -= np.array([(lo[0] + hi[0]) / 2, 0, (lo[2] + hi[2]) / 2])
			save(os.path.join(ITEMS, '%s_%d.npz' % (name, grade)), q); tris.append(q.tris()); size = [round(float(x), 3) for x in hi - lo] if grade == 0 else size
		json.dump({'model': 'bistro', 'pages': [{'material': m, 'color': os.path.join(TOWN, 'textures', m + '_diff.webp'), 'normal': None, 'arm': None, 'cut': True} for m in mats], 'size': size, 'tris': tris}, open(os.path.join(ITEMS, name + '.json'), 'w')); print('BLOOM', name, tris, size, mats)
