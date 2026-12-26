"""What the town feels like to bump into: walls become flat upright outlines, posts become cylinders, bushes become simple lumps.
   python3 make_collision.py <project folder>   ->  data/collision.json"""
import json, math, os, re, sys
import cv2, fast_simplification
import mapbox_earcut as earcut
import numpy as np
from scipy.spatial import ConvexHull
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
OUT = os.path.abspath(sys.argv[1]); G = Glb(os.path.join(OUT, 'assets/town/town.gltf')); COL = {}; PX = 0.05


def soup(name): return np.concatenate([p[idx.reshape(-1, 3)] for m, (p, n, u, idx) in G.bake(byname[name]['mesh']).items() if not re.search('ivy|glass|decal|curtain|courtain', G.g['materials'][m]['name'], re.I)])
def clip(tri, y0, y1):  # the parts of the triangles between two heights, as convex polygons seen from above
    for t in tri[(tri[:, :, 1].max(1) > y0) & (tri[:, :, 1].min(1) < y1)]:
        poly = list(t)
        for lim, sg in ((y0, 1), (y1, -1)):
            out = []
            for a, b in zip(poly, poly[1:] + poly[:1]):
                da, db = (a[1] - lim) * sg, (b[1] - lim) * sg
                if da >= 0: out.append(a)
                if da * db < 0: out.append(a + (b - a) * da / (da - db))
            poly = out
            if len(poly) < 2: break
        if len(poly) >= 2: yield np.array(poly)[:, [0, 2]]
def slab(tri, y0, y1, solid, grow=1, eps=0.05, least=0.02):
    lo = tri.min((0, 1))[[0, 2]] - 0.5; hi = tri.max((0, 1))[[0, 2]] + 0.5; w, h = np.ceil((hi - lo) / PX).astype(int); im = np.zeros((h, w), np.uint8)
    for p in clip(tri, y0, y1): q = np.round((p - lo) / PX * 16).astype(np.int32); cv2.fillPoly(im, [q], 1, shift=4); cv2.polylines(im, [q], True, 1, 1, shift=4)
    if solid: im = cv2.morphologyEx(im, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    elif grow: im = cv2.dilate(im, np.ones((1 + 2 * grow,) * 2, np.uint8))
    cs, tree = cv2.findContours(im, cv2.RETR_EXTERNAL if solid else cv2.RETR_CCOMP, cv2.CHAIN_APPROX_SIMPLE); out = []
    if tree is None: return out
    for i, c in enumerate(cs):
        if tree[0][i][3] >= 0 or cv2.contourArea(c) * PX * PX < least: continue
        loops = [c] + ([cs[k] for k in range(len(cs)) if tree[0][k][3] == i and cv2.contourArea(cs[k]) * PX * PX > 0.15] if not solid else []); L = [cv2.approxPolyDP(k, eps / PX, True)[:, 0].astype(float) * PX + lo for k in loops]; L = [k for k in L if len(k) >= 3]
        if not L: continue
        for k in L:
            for a, b in zip(k, np.roll(k, -1, 0)): A, B, C, D = (a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1]); out += [A, B, C, A, C, D]
        pts = np.concatenate(L); ids = earcut.triangulate_float64(pts, np.cumsum([len(k) for k in L]).astype(np.uint32)).reshape(-1, 3)
        for t in ids: out += [(pts[j][0], y1, pts[j][1]) for j in t]; out += [(pts[j][0], y0, pts[j][1]) for j in t[::-1]]
    return out
def mesh(v): return {'kind': 'mesh', 'v': np.round(np.asarray(v, float).reshape(-1), 3).tolist()}
def hull(tri): p = tri.reshape(-1, 3); h = ConvexHull(p[np.unique(np.round(p, 2), axis=0, return_index=True)[1]]); q = p[np.unique(np.round(p, 2), axis=0, return_index=True)[1]]; s, f = q[h.simplices.reshape(-1)], np.arange(len(h.simplices) * 3).reshape(-1, 3); return s
def post(tri, r, h, base=None): lo, hi = tri.min((0, 1)), tri.max((0, 1)); out = [{'kind': 'cyl', 'r': r, 'h': round(float(h), 2), 'at': [round(float((lo[0] + hi[0]) / 2), 3), round(float(h / 2), 3), round(float((lo[2] + hi[2]) / 2), 3)]}]; return out + ([{'kind': 'cyl', 'r': base, 'h': 0.8, 'at': [out[0]['at'][0], 0.4, out[0]['at'][2]]}] if base else [])


byname = {n['name']: n for n in G.N}
for name in byname:
    T = None; key = 'town/' + name; low = name.lower()
    if re.search('stringlight|ivy|forest_ground|flowers|flower_bistro|shopsign|streetsign|spotlight|aerial|hanging|banner|lantern|wall_light|ceiling|doormat|hook|electricbox', low): continue
    T = soup(name); lo, hi = T.min((0, 1)), T.max((0, 1)); H = hi[1] - lo[1]; res = []
    if 'interior_1' in low and 'building' in low: res = [mesh(slab(T, 0.42, 2.3, False)), mesh([(lo[0], 0.36, lo[2]), (hi[0], 0.36, lo[2]), (hi[0], 0.36, hi[2]), (lo[0], 0.36, lo[2]), (hi[0], 0.36, hi[2]), (lo[0], 0.36, hi[2])])]
    elif 'building_01_bottom' in low: res = [mesh(slab(T, 0.36, 2.35, False)), mesh(slab(T, 2.35, H - 0.05, False, 2, 0.08))]
    elif 'building' in low or 'chimney' in low:
        cuts = [0.0] + [c for c in (2.6, 5.4, 9.0, 13.0) if c < H - 1.5] + [H]
        for a, b in zip(cuts, cuts[1:]):
            v = slab(T, a + 0.02, b, True, eps=0.09, least=0.4)
            if v: res.append(mesh(v))
    elif low.startswith('road'):
        P = []; F = []; k = 0
        for m, (p, n, u, idx) in G.bake(byname[name]['mesh']).items():
            nm = G.g['materials'][m]['name'].lower(); t = p[idx.reshape(-1, 3)]
            if 'bricks' in nm or 'concrete' in nm: res.append(mesh(t.reshape(-1, 3))); continue
            q, ix = np.unique(np.round(t.reshape(-1, 3), 3), axis=0, return_inverse=True); f = ix.reshape(-1, 3); f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
            if 'curb' in nm: q, f = fast_simplification.simplify(q.astype(np.float32), f.astype(np.int32), target_reduction=0.9)
            res.append(mesh(q[f].reshape(-1, 3)))
    elif 'streetlight_01' in low: res = post(T, 0.09, H - 0.7, 0.2)
    elif re.search('streetpivot|bollard', low): res = post(T, float(max(hi[0] - lo[0], hi[2] - lo[2])) / 2 * 0.8, H)
    elif 'traffic_sign' in low or 'coat_rack' in low: res = post(T, 0.05, H, 0.18)
    elif 'linden' in low: res = post(T, 0.36, 4.0, 0.5)
    elif re.search('awning', low): res = [mesh(slab(T, 0.05, H, True, eps=0.12, least=0.3))]; res[0]['bounce'] = 1
    elif 'balcony' in low: res = [mesh(slab(T, 0.0, H, False, 1, 0.1))]
    else: res = [mesh(hull(T))]
    COL[key] = [r for r in res if r['kind'] != 'mesh' or len(r['v']) >= 9]
lv = os.path.join(OUT, 'data/level_collision.json')
if os.path.exists(lv): COL.update({'level/' + k: v for k, v in json.load(open(lv)).items()})
N2 = Glb(os.path.join(OUT, 'assets/nature/nature.gltf')); nn = {n['name']: n for n in N2.N}
for k in ('cliff_a', 'cliff_b', 'ruin_a', 'ruin_b', 'ruin_c'):
    p, f, o = [], [], 0
    for m, (q, n, u, idx) in N2.bake(nn[k]['mesh']).items(): p.append(q); f.append(idx.reshape(-1, 3) + o); o += len(q)
    p, f = np.concatenate(p), np.concatenate(f); q, ix = np.unique(np.round(p, 3), axis=0, return_inverse=True); f = ix.reshape(-1)[f]; t = min(0.95, max(0.0, 1 - 2200 / len(f))); q, f = fast_simplification.simplify(q.astype(np.float32), f.astype(np.int32), target_reduction=t); COL['nature/' + k] = [mesh(q[f].reshape(-1, 3))]
q = [v for v in [nn['quiver']]]; COL['nature/quiver'] = [{'kind': 'cyl', 'r': 0.2, 'h': 2.0, 'at': [0, 1.0, 0]}]
json.dump(COL, open(os.path.join(OUT, 'data/collision.json'), 'w'), separators=(',', ':')); print(len(COL), 'things', sum(len(r['v']) // 9 for v in COL.values() for r in v if r['kind'] == 'mesh'), 'triangles', round(os.path.getsize(os.path.join(OUT, 'data/collision.json')) / 1e6, 1), 'MB')
