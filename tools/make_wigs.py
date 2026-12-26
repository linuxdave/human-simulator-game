"""Wigs for the Human: MakeHuman's free hair (CC0), stretched from a person's skull to the Human's round head and dyed.
   python3 tools/make_wigs.py <project folder>      ->  assets/wigs"""
import sys
sys.argv = [sys.argv[0], sys.argv[1], 'nobody']
import os; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); src = open(os.path.join(HERE, 'make_people.py')).read(); exec(compile(src, os.path.join(HERE, 'make_people.py'), 'exec'))
HEAD, BIG_R = A3(0, 1.505, 0), A3(.262, .262, .262)        # the middle of the Human's head, and how far out hair starts
WIGS = {'fleece': ('afro01', '#f3efe6', 1.0, .10), 'plait': ('Braid01', '#b4502a', 1.0, .05), 'tail': ('ponytail01', '#e3b75c', 1.0, .05), 'long': ('long01', '#e9e4da', 1.0, .05), 'bob': ('bob02', '#3f6fd0', 1.0, .05)}
body0 = np.array(sorted(set(F0.reshape(-1).tolist()))); S = V0[body0] * .1; top = S[:, 1].max(); skull = S[(S[:, 1] > top - .115)]; lo, hi = skull.min(0), skull.max(0); mid = A3(0, top - .115, (lo[2] + hi[2]) / 2); half = A3((hi[0] - lo[0]) / 2, .115, (hi[2] - lo[2]) / 2); print('skull', mid.round(3), half.round(3))
H = Pack(OUT.replace('assets/people', 'assets/wigs'), 'MakeHuman system assets, CC0; stretched and dyed')
for name, (hair, dye, k, keep) in WIGS.items():
    ref, w, off, q, tq, uv, _ = proxy('hair', hair); v = ((V0[ref] * w[..., None]).sum(1) + off) * .1; d = (v - mid) / half; far = np.linalg.norm(d, axis=1, keepdims=True); v = d * BIG_R * k
    low = np.clip((-d[:, 1] - 0.6) / 1.2, 0, 1); v[:, 0] *= 1 - .18 * low; v[:, 1] = np.where(v[:, 1] < -.16, -.16 + (v[:, 1] + .16) * .62, v[:, 1])        # what hangs down is not stretched as much
    v = v + [0, 0, 0]; vv, nn, uu, tt, _w, _s = split(v, normals(v, q), np.zeros((len(v), len(BONES))), uv, q, tq); h = load(find_picture('hair', hair, 'diffuse'), 512).copy(); solid = h[..., 3] > .3; h = colour(h, solid, dye, keep, 1.7); h[..., :3] = spread(h[..., :3], solid, 10)
    mat = H.material('wig_' + name, lambda: {'name': 'wig_' + name, 'alphaMode': 'MASK', 'alphaCutoff': .42, 'doubleSided': True, 'pbrMetallicRoughness': {'baseColorTexture': H.image('wig_' + name, Image.fromarray((np.clip(h, 0, 1) * 255 + .5).astype(np.uint8))), 'metallicFactor': 0, 'roughnessFactor': .7 if name != 'fleece' else .95}}); H.mesh('wig_' + name, [(vv, nn, np.c_[uu[:, 0], 1 - uu[:, 1]], tt.reshape(-1), mat)]); print(name, len(tt), 'triangles', v.min(0).round(2), v.max(0).round(2))
H.save('wigs')
