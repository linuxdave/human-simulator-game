"""The friends sawn out of plywood: what is painted on the wood (assets/signs/cut_<id>.webp) and where the saw went (data/friends/cutouts.json: points of the outline in points of the illustration, measured from the middle of the face, y downwards).
They stand in front of the boards beside the road, on the roofs and over the doors of the six shops, everywhere the same wood, larger or smaller.
python tools/ads/cutouts.py [ids]"""
import json, os, sys
import numpy as np
from ink import *

K, MORE, TOP = 2, 260, 640      # as tools/ads/friends.py writes them
FACE = {"otto": (560, 402), "ciaran": (562, 405), "dax": (640, 372), "roland": (472, 352), "turtle": (508, 392), "ottobot": (632, 372)}
LOW = {"otto": 1130, "ciaran": 1120, "dax": 1190, "roland": 1190, "turtle": 1110, "ottobot": 1180}      # nothing below this is needed anywhere
DOTS = 1.28                     # to a point of the illustration: 256 to the metre on the boards beside the road
EDGE = 11.0                     # so much white is left round the figure, in points
WHITE = "fff8ea"


def outside(m):
    """Everything that can be reached from the edge of the sheet without touching the shape."""
    free = m < 0.5; o = np.zeros_like(free); o[0], o[-1], o[:, 0], o[:, -1] = free[0], free[-1], free[:, 0], free[:, -1]; before = -1
    while o.sum() != before:
        before = o.sum()
        for y in range(1, len(o)): o[y] |= o[y - 1] & free[y]
        for y in range(len(o) - 2, -1, -1): o[y] |= o[y + 1] & free[y]
        for x in range(1, o.shape[1]): o[:, x] |= o[:, x - 1] & free[:, x]
        for x in range(o.shape[1] - 2, -1, -1): o[:, x] |= o[:, x + 1] & free[:, x]
    return o


def trace(m):
    """The edge of a mask as closed lines (marching squares at one half)."""
    m = np.pad(m, 1); a = m > 0.5; h, w = m.shape; seg = {}
    code = a[:-1, :-1] * 8 + a[:-1, 1:] * 4 + a[1:, 1:] * 2 + a[1:, :-1] * 1; ys, xs = np.nonzero((code > 0) & (code < 15))
    f = lambda p, q: (0.5 - p) / (q - p) if q != p else 0.5
    for y, x in zip(ys, xs):
        c = code[y, x]; tl, tr, br, bl = m[y, x], m[y, x + 1], m[y + 1, x + 1], m[y + 1, x]; T = (x + f(tl, tr), y); B = (x + f(bl, br), y + 1); L = (x, y + f(tl, bl)); R = (x + 1, y + f(tr, br))
        for p, q in {1: [(L, B)], 2: [(B, R)], 3: [(L, R)], 4: [(R, T)], 5: [(L, T), (R, B)], 6: [(B, T)], 7: [(L, T)], 8: [(T, L)], 9: [(T, B)], 10: [(T, R), (B, L)], 11: [(T, R)], 12: [(R, L)], 13: [(R, B)], 14: [(B, L)]}[c]: seg[p] = q
    out = []
    while seg:
        a, b = next(iter(seg.items())); line = [a]; del seg[a]
        while b in seg and b != line[0]: line.append(b); b = seg.pop(b)
        out.append(np.array(line) - 1 + 0.5)
    return out


def simpler(p, off):
    """The same line with fewer points: none of those left out is further from it than `off`."""
    keep = np.zeros(len(p), bool); far = int(np.argmax(np.hypot(*(p - p[0]).T))); keep[[0, far]] = True; todo = [(0, far), (far, len(p))]
    while todo:
        a, b = todo.pop()
        if b - a < 2: continue
        q = p[a + 1:b]; u, v = p[a], p[b % len(p)]; d = v - u; n = np.hypot(*d); e = np.abs((q[:, 0] - u[0]) * d[1] - (q[:, 1] - u[1]) * d[0]) / n if n > 1e-6 else np.hypot(*(q - u).T); i = int(np.argmax(e))
        if e[i] > off: keep[a + 1 + i] = True; todo += [(a, a + 1 + i), (a + 1 + i, b)]
    return p[keep]


def cut(who, dots=DOTS, edge=EDGE):
    """-> what is painted on the wood (no transparency: the white goes on behind the edge), the shape, where the middle of the face is"""
    a = load(ART + "friends/%s.webp" % who); a = a[:(LOW[who] + TOP) * K]; ys, xs = np.nonzero(a[..., 3] > 0.5); pad = int((edge + 8) * K); x0, x1, y0 = max(0, xs.min() - pad), min(a.shape[1], xs.max() + pad), max(0, ys.min() - pad); a = a[y0:, x0:x1]
    a = resize(a, round(a.shape[1] * dots / K), round(a.shape[0] * dots / K)); al = a[..., 3]; wood = fat(np.pad(al, ((0, 40), (0, 0)), "edge"), edge * dots)[:-40]; wood = np.clip(blur(wood, 3.0) * 6 - 2.5, 0, 1); wood = np.maximum(wood, 1.0 - outside(wood))      # corners a saw can follow, and no holes
    b = np.empty(a.shape[:2] + (3,), np.float32); b[:] = rgb(WHITE); b = b * (1 - al[..., None]) + a[..., :3] * al[..., None]; return b, wood, ((FACE[who][0] + MORE - x0 / K) * dots, (FACE[who][1] + TOP - y0 / K) * dots)


if __name__ == "__main__":
    where = os.path.join(ROOT, "data", "friends", "cutouts.json"); all_ = json.load(open(where)) if os.path.exists(where) else {}
    for who in sys.argv[1:] or FACE:
        b, wood, (fx, fy) = cut(who); save(OUT + "cut_%s.webp" % who, b, 95); lines = sorted(trace(np.pad(wood, ((0, 1), (0, 0)))[:-1] if False else wood), key=len); p = simpler(lines[-1], 0.7); h, w = wood.shape
        all_[who] = {"sheet": [round(-fx / DOTS, 2), round(-fy / DOTS, 2), round(w / DOTS, 2), round(h / DOTS, 2)], "outline": [round(float(v), 1) for q in (p - (fx, fy)) / DOTS for v in q]}; print(who, b.shape, len(p), "points,", len(lines), "lines")
    json.dump({k: all_[k] for k in sorted(all_)}, open(where, "w"), separators=(",", ":"))
