"""What the farm feels like to bump into: walls upright and smooth up to head height, roofs as they are, small things as simple lumps. Adds to data/collision.json.
   python3 make_farm_collision.py <project folder>     (after make_farm.py, which leaves the shapes in $TMPDIR/farm_soup.npz)"""
import json, os, re, sys
import cv2
import mapbox_earcut as earcut
import numpy as np
from scipy.spatial import ConvexHull
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.abspath(sys.argv[1]); PX = 0.05; src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'make_collision.py')).read(); exec(src[src.index('def clip('):src.index('byname = {')])
F = os.path.join(OUT, 'data/collision.json'); COL = json.load(open(F)); S = np.load(os.path.join(os.environ.get('TMPDIR', '/tmp'), 'farm_soup.npz')); lv = json.load(open(os.path.join(OUT, 'data/level_collision.json'))); COL.update({'level/' + k: v for k, v in lv.items()})
HOUSES = ('farmhouse', 'barn', 'stable', 'dairy', 'store', 'cottage', 'sty', 'hayshed', 'mill_tower')
for n in S.files:
    T = S[n]; T = T[T[:, :, 1].max(1) > -0.3]; lo, hi = T.min((0, 1)), T.max((0, 1)); res = []
    if n in ('apple', 'blossom', 'olive', 'poplar', 'vine') or n.startswith('lavender'): continue
    if n in HOUSES:
        solid_ = n not in ('hayshed', 'sty', 'dairy'); wall = slab(T, 0.12, 2.1, solid_, eps=0.06, least=0.05); res.append(mesh(wall)); top = T[T[:, :, 1].max(1) > 2.0]; res.append(mesh(top.reshape(-1, 3)))
    elif n in ('wall_long', 'wall_short'): res = [{'kind': 'box', 'at': ((lo + hi) / 2).round(3).tolist(), 'size': (hi - lo + [0, 0, 0.1]).round(3).tolist()}]
    elif n == 'well': res = [mesh(slab(T, 0.0, 0.62, True, eps=0.05)), mesh(slab(T, 0.62, hi[1], False, 1, 0.05))]
    elif n == 'wagon': res = [mesh(hull(T[T[:, :, 2].mean(1) > -1.0]))]
    else: res = [mesh(hull(T))]
    if n in ('hay_heap', 'hay_row'): res[0]['bounce'] = 2        # hay is springy, and flies about
    COL['farm/' + n] = [r for r in res if r['kind'] != 'mesh' or len(r['v']) >= 9]; print(n, (hi - lo).round(2).tolist(), [len(r['v']) // 9 if r['kind'] == 'mesh' else r['kind'] for r in COL['farm/' + n]])
COL['things/lantern'] = [{'kind': 'cyl', 'r': 0.12, 'h': 2.6, 'at': [-0.38, 1.3, 0]}]
json.dump(COL, open(F, 'w'), separators=(',', ':')); print(len(COL), 'things', round(os.path.getsize(F) / 1e6, 1), 'MB')
