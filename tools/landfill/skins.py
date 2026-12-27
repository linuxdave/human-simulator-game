"""What one walks on in the rubbish: under every kind of heap a field of heights, taken from the finished mesh in .godot/landfill_build (tools/landfill/heaps.py makes it).
Hard things keep their shape, so that one climbs over a sofa and does not wade through it; bags and cardboard give way a little. A field of heights has no hollows below anything, and no pit deeper than a jump.
  blender -b --factory-startup -P tools/landfill/skins.py        then tools/landfill/layout.py puts them into data/landfill/heaps.json"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from mathutils.bvhtree import BVHTree
from kit import BUILD
# how fine, which part of the points of a square lies below it, how much of a square is its own (the rest is its neighbours'), the steepest rise for each metre
HARD, FIRM, SOFT = (0.26, 0.80, 0.70, 5.0), (0.30, 0.76, 0.55, 2.4), (0.34, 0.74, 0.45, 1.25)
KINDS = {'furniture': HARD, 'appliances': HARD, 'scrap': HARD, 'loos': HARD, 'wood': FIRM, 'tyres': FIRM, 'mixed_a': FIRM, 'mixed_b': FIRM, 'mixed_c': FIRM, 'cartons': FIRM, 'plastics': SOFT, 'bags_a': SOFT, 'bags_b': SOFT}


def mesh(name):
    raw = open(os.path.join(BUILD, 'heap_%s.bin' % name), 'rb').read(); k = int.from_bytes(raw[:4], 'little'); head = json.loads(raw[4:4 + k]); n = head['vertices']; p = np.frombuffer(raw, '<f4', n * 3, 4 + k).reshape(-1, 3)
    after = 4 + k + sum(n * w * 4 for w in (3, 3, 4, 2, 2, 4)); return p, np.frombuffer(raw, '<i4', head['levels'][0]['index'], after).reshape(-1, 3)


def skin(p, t, R, step, part, own, cap):
    n = int(math.ceil(R * 1.2 / step)) * 2 + 1; u = (np.arange(n) - (n - 1) / 2) * step; tree = BVHTree.FromPolygons(p.tolist(), t.tolist()); f = 4; H = np.full((n * f, n * f), -0.25)
    for i in range(n * f):
        for j in range(n * f):
            q = tree.ray_cast((u[0] + (i - (f - 1) / 2) * step / f, 6.0, u[0] + (j - (f - 1) / 2) * step / f), (0, -1, 0))
            if q[2] is not None: H[i, j] = max(q[0][1], -0.25)
    B = np.quantile(H.reshape(n, f, n, f).transpose(0, 2, 1, 3).reshape(n, n, f * f), part, axis=2); P = np.pad(B, 1, mode='edge'); S = B * own; side, corner = (1 - own) / 6, (1 - own) / 12
    for a in (-1, 0, 1):
        for b in (-1, 0, 1): S += P[1 + a:n + 1 + a, 1 + b:n + 1 + b] * (0 if a == b == 0 else side if a == 0 or b == 0 else corner)
    S = S - 0.02
    for _ in range(80): Q = np.pad(S, 1, mode='edge'); lo = np.minimum.reduce([Q[2:, 1:-1], Q[:-2, 1:-1], Q[1:-1, 2:], Q[1:-1, :-2]]); S = np.minimum(S, lo + step * cap)
    return u, S, H


if __name__ == '__main__':
    for name, how in KINDS.items():
        f = os.path.join(BUILD, 'skin_%s.json' % name); old = json.load(open(f)); p, t = mesh(name); u, S, H = skin(p, t, old['r'], *how); json.dump({'n': len(u), 'step': float(u[1] - u[0]), 'h': [round(float(v), 3) for v in S.ravel()], 'r': old['r']}, open(f, 'w'))
        k = H.shape[0] // len(u); D = H - np.repeat(np.repeat(S, k, 0), k, 1); on = H > -0.1; print('SKIN %-11s %2d squares of %.2f m; top %.2f (was %.2f); sinks in by more than 40 cm on %.1f %%, floats by more than 25 cm on %.1f %%' % (name, len(u), how[0], S.max(), max(old['h']), 100 * (D[on] > 0.4).mean(), 100 * (D[on] < -0.25).mean()))
