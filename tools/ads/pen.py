"""A drawing pen for the advertisements of New Nibbling: lines and curves as in an SVG path, filled or drawn with a brush of any width, and letters out of the fonts in tools/city_dress/fonts,
set as tightly and evenly as somebody would set them who does it for a living. Everything ends up as a mask (high x wide, 0 to 1), and what is done with it then is up to ink.py."""
import os, re, struct
import numpy as np
from ink import HERE, ROOT

FONTS = os.path.join(ROOT, "tools", "city_dress", "fonts") + os.sep
HANDS = {"bungee": "bungee/Bungee-Regular.ttf", "lobster": "lobster/Lobster-Regular.ttf", "rye": "rye/Rye-Regular.ttf", "monoton": "monoton/Monoton-Regular.ttf", "pacifico": "pacifico/Pacifico-Regular.ttf", "abril": "abrilfatface/AbrilFatface-Regular.ttf",
         "marker": "permanentmarker/PermanentMarker-Regular.ttf", "luckiest": "luckiestguy/LuckiestGuy-Regular.ttf", "limelight": "limelight/Limelight-Regular.ttf", "alfa": "alfaslabone/AlfaSlabOne-Regular.ttf", "elite": "specialelite/SpecialElite-Regular.ttf",
         "titan": "titanone/TitanOne-Regular.ttf", "caveat": "caveatbrush/CaveatBrush-Regular.ttf", "bebas": "bebasneue/BebasNeue-Regular.ttf", "shrikhand": "shrikhand/Shrikhand-Regular.ttf", "blackops": "blackopsone/BlackOpsOne-Regular.ttf", "playball": "playball/Playball-Regular.ttf"}


# ---- paths ---------------------------------------------------------------------------------------------------------------
def curve(pts, n):
    """A Bezier curve through 3 or 4 points, as n + 1 points."""
    t = np.linspace(0, 1, n + 1)[:, None]; p = [np.asarray(q, float) for q in pts]
    if len(p) == 3: return (1 - t) ** 2 * p[0] + 2 * t * (1 - t) * p[1] + t * t * p[2]
    return (1 - t) ** 3 * p[0] + 3 * t * (1 - t) ** 2 * p[1] + 3 * t * t * (1 - t) * p[2] + t ** 3 * p[3]


def arc(p, rx, ry, turn, large, sweep, q, fine=1.0):
    """An elliptical arc as SVG has them; fine as with a path: how many dots one unit of the drawing will be."""
    p, q = np.asarray(p, float), np.asarray(q, float)
    if rx == 0 or ry == 0 or np.allclose(p, q): return np.array([p, q])
    a = np.deg2rad(turn); c, s = np.cos(a), np.sin(a); d = (p - q) / 2; x = c * d[0] + s * d[1]; y = -s * d[0] + c * d[1]; rx, ry = abs(rx), abs(ry); k = (x / rx) ** 2 + (y / ry) ** 2
    if k > 1: rx *= np.sqrt(k); ry *= np.sqrt(k)
    m = max(0.0, (rx * ry) ** 2 - (rx * y) ** 2 - (ry * x) ** 2) / ((rx * y) ** 2 + (ry * x) ** 2); m = np.sqrt(m) * (-1 if large == sweep else 1); cx, cy = m * rx * y / ry, -m * ry * x / rx; mid = np.array([c * cx - s * cy, s * cx + c * cy]) + (p + q) / 2
    t0 = np.arctan2((y - cy) / ry, (x - cx) / rx); t1 = np.arctan2((-y - cy) / ry, (-x - cx) / rx); dt = t1 - t0
    if sweep and dt < 0: dt += 2 * np.pi
    if not sweep and dt > 0: dt -= 2 * np.pi
    t = np.linspace(t0, t0 + dt, max(6, int(abs(dt) * (max(rx, ry) * fine) ** 0.5 * 3) + 2)); return np.stack([mid[0] + rx * np.cos(t) * c - ry * np.sin(t) * s, mid[1] + rx * np.cos(t) * s + ry * np.sin(t) * c], 1)


def path(d, fine=1.0):
    """'M0 0L10 0C…Z' -> [(points, closed), …]"""
    q = re.findall(r"[MmLlHhVvCcSsQqTtAaZz]|-?\d*\.?\d+(?:e-?\d+)?", d); i = 0; out = []; cur = []; at = np.zeros(2); start = at; cmd = ""; last = None
    def num(n):
        nonlocal i; v = [float(k) for k in q[i:i + n]]; i += n; return v
    while i < len(q):
        if re.match(r"[A-Za-z]$", q[i]): cmd = q[i]; i += 1
        rel = cmd.islower(); C = cmd.upper(); o = at if rel else np.zeros(2)
        if C == "Z":
            if cur: out.append((np.array(cur), True)); cur = []
            at = start; last = None; continue
        if C == "M":
            if cur: out.append((np.array(cur), False))
            at = o + num(2); start = at; cur = [at]; cmd = "l" if rel else "L"; last = None; continue
        if not cur: cur = [at]
        if C == "L": at = o + num(2); cur.append(at); last = None
        elif C == "H": at = np.array([o[0] + num(1)[0], at[1]]); cur.append(at); last = None
        elif C == "V": at = np.array([at[0], o[1] + num(1)[0]]); cur.append(at); last = None
        elif C in "CSQT":
            if C == "C": v = num(6); p = [at, o + v[:2], o + v[2:4], o + v[4:]]
            elif C == "S": v = num(4); p = [at, 2 * at - last if last is not None else at, o + v[:2], o + v[2:]]
            elif C == "Q": v = num(4); p = [at, o + v[:2], o + v[2:]]
            else: v = num(2); p = [at, 2 * at - last if last is not None else at, o + v]
            long = sum(np.hypot(*(np.asarray(b) - a)) for a, b in zip(p, p[1:])); cur.extend(curve(p, int(np.clip(long * fine * 0.35, 6, 60)))[1:]); last = np.asarray(p[-2]); at = np.asarray(p[-1])
        elif C == "A": v = num(7); e = o + v[5:]; cur.extend(arc(at, v[0], v[1], v[2], v[3] > 0.5, v[4] > 0.5, e, fine)[1:]); at = e; last = None
    if cur: out.append((np.array(cur), False))
    return out


def moved(p, scale=1.0, at=(0, 0), turn=0.0, about=(0, 0), flip=False):
    """Every line of a drawing: `about` comes to lie at `at`, `scale` times as large, turned clockwise."""
    t = np.deg2rad(turn); m = np.array([[np.cos(t), -np.sin(t)], [np.sin(t), np.cos(t)]]) * scale; f = np.array([-1.0 if flip else 1.0, 1.0]); return [(((np.asarray(q) - about) * f) @ m.T + at, c) for q, c in p]


def box(p): a = np.concatenate([q for q, _ in p]); return a[:, 0].min(), a[:, 1].min(), a[:, 0].max(), a[:, 1].max()


def warp(p, f, fine=3.0):
    """Bends a drawing: f takes points (n x 2) to other ones. Long straight lines are cut into short ones first."""
    out = []
    for q, c in p:
        r = np.concatenate([q, q[:1]]) if c else q; d = np.hypot(*np.diff(r, axis=0).T); n = np.maximum(1, np.ceil(d / fine).astype(int)); w = np.concatenate([a + (b - a) * (np.arange(k) / k)[:, None] for a, b, k in zip(r[:-1], r[1:], n)] + ([] if c else [r[-1:]])); out.append((f(w), c))
    return out


def rrect(x, y, w, h, r):
    r = min(r, w / 2, h / 2); return "M%f %fH%fA%f %f 0 0 1 %f %fV%fA%f %f 0 0 1 %f %fH%fA%f %f 0 0 1 %f %fV%fA%f %f 0 0 1 %f %fZ" % (x + r, y, x + w - r, r, r, x + w, y + r, y + h - r, r, r, x + w - r, y + h, x + r, r, r, x, y + h - r, y + r, r, r, x + r, y)
def ring(x, y, rx, ry=None): ry = ry or rx; return "M%f %fA%f %f 0 1 1 %f %fA%f %f 0 1 1 %f %fZ" % (x - rx, y, rx, ry, x + rx, y, rx, ry, x - rx, y)
def burst(x, y, r, n, inner=0.8, turn=0.0): return "M" + "L".join("%f %f" % (x + np.sin(a) * k, y - np.cos(a) * k) for a, k in ((np.pi * i / n + np.deg2rad(turn), r * (1 if i % 2 == 0 else inner)) for i in range(n * 2))) + "Z"


# ---- masks ---------------------------------------------------------------------------------------------------------------
def fill(w, h, p, rule="all"):
    """What lies inside of closed lines, with exact edges: how much of each point is covered is added up line by line. Overlapping parts that run the same way round are one ("all"); with "holes", a line inside another one cuts a hole."""
    if isinstance(p, str): p = path(p)
    if not p: return np.zeros((h, w), np.float32)
    x0, y0, x1, y1 = box(p); X0, Y0, X1, Y1 = max(0, int(np.floor(x0)) - 1), max(0, int(np.floor(y0)) - 1), min(w, int(np.ceil(x1)) + 2), min(h, int(np.ceil(y1)) + 2); out = np.zeros((h, w), np.float32)
    if X1 <= X0 or Y1 <= Y0: return out
    W, H = X1 - X0, Y1 - Y0; total = np.zeros((H, W), np.float64)
    for q, _ in p if rule == "holes" else [(None, None)]:
        acc = np.zeros(H * (W + 2), np.float64)
        for r, _ in ([(q, True)] if rule == "holes" else p):
            a = r - (X0, Y0); b = np.roll(a, -1, 0); _cover(acc, a, b, W, H)
        c = np.cumsum(acc.reshape(H, W + 2), 1)[:, :W]; total = total + c if rule != "holes" else np.abs(total - np.clip(np.abs(c), 0, 1))
    out[Y0:Y1, X0:X1] = np.clip(np.abs(total), 0, 1); return out


def _cover(acc, a, b, W, H):
    """Adds the edges a -> b to `acc`: the area to the right of each, row by row."""
    keep = a[:, 1] != b[:, 1]; a, b = a[keep], b[keep]
    if not len(a): return
    sign = np.where(a[:, 1] < b[:, 1], 1.0, -1.0); lo = np.where((sign > 0)[:, None], a, b); hi = np.where((sign > 0)[:, None], b, a); slope = (hi[:, 0] - lo[:, 0]) / (hi[:, 1] - lo[:, 1])
    y0 = np.clip(lo[:, 1], 0, H); y1 = np.clip(hi[:, 1], 0, H); first = np.floor(y0).astype(int); last = np.ceil(y1).astype(int); n = np.maximum(last - first, 0); i = np.repeat(np.arange(len(a)), n)
    if not len(i): return
    row = first[i] + (np.arange(n.sum()) - np.repeat(np.cumsum(n) - n, n)); ya = np.maximum(row, y0[i]); yb = np.minimum(row + 1, y1[i]); dy = yb - ya; ok = dy > 0; i, row, ya, yb, dy = i[ok], row[ok], ya[ok], yb[ok], dy[ok]
    xa = np.clip(lo[i, 0] + (ya - lo[i, 1]) * slope[i], 0, W); xb = np.clip(lo[i, 0] + (yb - lo[i, 1]) * slope[i], 0, W); l = np.minimum(xa, xb); r = np.maximum(xa, xb); d = dy * sign[i]; c0 = np.floor(l).astype(int); c1 = np.ceil(r).astype(int); base = row * (W + 2)
    one = c1 <= c0 + 1; m = (l + r) * 0.5 - c0; np.add.at(acc, (base + c0)[one], (d * (1 - m))[one]); np.add.at(acc, (base + c0 + 1)[one], (d * m)[one])
    j = np.nonzero(~one)[0]
    if not len(j): return
    k = c1[j] - c0[j]; e = np.repeat(j, k); col = c0[e] + (np.arange(k.sum()) - np.repeat(np.cumsum(k) - k, k)); inv = 1.0 / (r[e] - l[e]); u0 = np.clip(col - l[e], 0, None) * inv; u1 = np.clip((col + 1 - l[e]) * inv, 0, 1); part = u1 - u0
    x_in = (np.maximum(l[e], col) + np.minimum(r[e], col + 1)) * 0.5 - col; np.add.at(acc, base[e] + col, d[e] * part * (1 - x_in)); np.add.at(acc, base[e] + col + 1, d[e] * part * x_in)


def stroke(w, h, p, wide, taper=None):
    """A line drawn with a round brush. taper: how wide it is at its beginning, in its middle and at its end, as parts of `wide`."""
    if isinstance(p, str): p = path(p)
    far = np.full((h, w), 1e9, np.float32)
    for q, c in p:
        r = np.concatenate([q, q[:1]]) if c else np.asarray(q); s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(r, axis=0).T))]); s = s / max(s[-1], 1e-9); wd = lambda t: wide * 0.5 * (np.interp(t, np.linspace(0, 1, len(taper)), taper) if taper else np.ones_like(t))
        for a, b, ta, tb in zip(r[:-1], r[1:], s[:-1], s[1:]):
            ra, rb = float(wd(np.array(ta))), float(wd(np.array(tb))); m = max(ra, rb) + 1.5; x0, x1 = int(max(0, np.floor(min(a[0], b[0]) - m))), int(min(w, np.ceil(max(a[0], b[0]) + m) + 1)); y0, y1 = int(max(0, np.floor(min(a[1], b[1]) - m))), int(min(h, np.ceil(max(a[1], b[1]) + m) + 1))
            if x1 <= x0 or y1 <= y0: continue
            X = np.arange(x0, x1, dtype=np.float32) + 0.5 - a[0]; Y = (np.arange(y0, y1, dtype=np.float32) + 0.5 - a[1])[:, None]; d = b - a; L = float(d @ d); t = np.clip((X * d[0] + Y * d[1]) / L, 0, 1) if L > 1e-9 else np.zeros((y1 - y0, x1 - x0), np.float32)
            dist = np.hypot(X - t * d[0], Y - t * d[1]) - (ra + (rb - ra) * t); np.minimum(far[y0:y1, x0:x1], dist, out=far[y0:y1, x0:x1])
    return np.clip(0.5 - far, 0, 1)


def both(w, h, p, wide): return np.maximum(fill(w, h, p), stroke(w, h, [(q, True) for q, _ in p], wide))


# ---- letters -------------------------------------------------------------------------------------------------------------
class Font:
    """The outlines of a TrueType font, read from its file."""
    def __init__(self, name):
        self.b = b = open(FONTS + HANDS[name], "rb").read(); n = struct.unpack(">H", b[4:6])[0]; self.t = {b[12 + i * 16:16 + i * 16].decode(): struct.unpack(">II", b[20 + i * 16:28 + i * 16]) for i in range(n)}; head = self.t["head"][0]; self.em = struct.unpack(">H", b[head + 18:head + 20])[0]; long = struct.unpack(">h", b[head + 50:head + 52])[0]
        count = struct.unpack(">H", b[self.t["maxp"][0] + 4:self.t["maxp"][0] + 6])[0]; loca = self.t["loca"][0]; self.loca = np.frombuffer(b, ">u4", count + 1, loca).astype(int) if long else np.frombuffer(b, ">u2", count + 1, loca).astype(int) * 2; self.map = {}; self.kept = {}
        nh = struct.unpack(">H", b[self.t["hhea"][0] + 34:self.t["hhea"][0] + 36])[0]; hm = np.frombuffer(b, ">u2", nh * 2, self.t["hmtx"][0]).astype(int)[::2]; self.adv = np.concatenate([hm, np.full(max(count - nh, 0), hm[-1])]); c = self.t["cmap"][0]
        for i in range(struct.unpack(">H", b[c + 2:c + 4])[0]):
            pid, eid, off = struct.unpack(">HHI", b[c + 4 + i * 8:c + 12 + i * 8]); s = c + off; f = struct.unpack(">H", b[s:s + 2])[0]
            if f == 4 and pid in (0, 3):
                m = struct.unpack(">H", b[s + 6:s + 8])[0] // 2; g = lambda o: np.frombuffer(b, ">u2", m, s + o).astype(int); end, beg, dlt, ro = g(14), g(16 + m * 2), g(16 + m * 4), g(16 + m * 6)
                for k in range(m):
                    for ch in range(beg[k], min(end[k], 0x2100) + 1):
                        if ro[k] == 0: gi = (ch + dlt[k]) & 0xFFFF
                        else: p = s + 16 + m * 6 + k * 2 + ro[k] + (ch - beg[k]) * 2; gi = struct.unpack(">H", b[p:p + 2])[0]; gi = (gi + dlt[k]) & 0xFFFF if gi else 0
                        if gi: self.map.setdefault(ch, gi)

    def glyph(self, i):
        """[(points, closed)], y downwards, one em is 1000 high."""
        if i in self.kept: return self.kept[i]
        o = self.t["glyf"][0] + self.loca[i]; b = self.b; out = []
        if self.loca[i] == self.loca[i + 1]: self.kept[i] = out; return out
        n = struct.unpack(">h", b[o:o + 2])[0]; p = o + 10
        if n >= 0:
            ends = struct.unpack(">%dH" % n, b[p:p + 2 * n]); p += 2 * n; p += 2 + struct.unpack(">H", b[p:p + 2])[0]; m = ends[-1] + 1; fl = []
            while len(fl) < m:
                f = b[p]; p += 1; fl.append(f)
                if f & 8: fl.extend([f] * b[p]); p += 1
            co = []
            for sh, same in ((2, 16), (4, 32)):
                v = 0; r = []
                for f in fl:
                    if f & sh: d = b[p]; p += 1; v += d if f & same else -d
                    elif not f & same: v += struct.unpack(">h", b[p:p + 2])[0]; p += 2
                    r.append(v)
                co.append(r)
            k = 1000.0 / self.em; P = np.array(co, float).T * (k, -k); a = 0
            for e in ends:
                q = P[a:e + 1]; on = [f & 1 for f in fl[a:e + 1]]; a = e + 1; full = []
                if len(q) < 2: continue
                for j in range(len(q)):
                    full.append((q[j], on[j])); nx = (j + 1) % len(q)
                    if not on[j] and not on[nx]: full.append(((q[j] + q[nx]) / 2, 1))
                while not full[0][1]: full.append(full.pop(0))
                full.append(full[0]); pts = [full[0][0]]; j = 1
                while j < len(full):
                    if full[j][1]: pts.append(full[j][0]); j += 1
                    else: pts.extend(curve([full[j - 1][0], full[j][0], full[j + 1][0]], 10)[1:]); j += 2
                out.append((np.array(pts[:-1]), True))
        else:
            while True:
                f, g = struct.unpack(">HH", b[p:p + 4]); p += 4
                if f & 1: dx, dy = struct.unpack(">hh", b[p:p + 4]); p += 4
                else: dx, dy = struct.unpack(">bb", b[p:p + 2]); p += 2
                m = np.eye(2)
                if f & 8: m = np.eye(2) * struct.unpack(">h", b[p:p + 2])[0] / 16384; p += 2
                elif f & 64: u = struct.unpack(">hh", b[p:p + 4]); m = np.diag(u) / 16384; p += 4
                elif f & 128: u = struct.unpack(">4h", b[p:p + 8]); m = np.array(u).reshape(2, 2).T / 16384; p += 8
                k = 1000.0 / self.em; out += [((q * (1, -1)) @ m.T * (1, -1) + (dx * k, -dy * k), c) for q, c in self.glyph(g)]
                if not f & 32: break
        self.kept[i] = out; return out

    def width(self, i): return self.adv[i] * 1000.0 / self.em


_fonts = {}
def font(n):
    if n not in _fonts: _fonts[n] = Font(n)
    return _fonts[n]


def _side(p, right, rows):
    """How far a letter reaches to one side, at each of these heights."""
    out = np.full(len(rows), -np.inf if right else np.inf)
    for q, _ in p:
        a, b = q, np.roll(q, -1, 0)
        for u, v in zip(a, b):
            lo, hi = min(u[1], v[1]), max(u[1], v[1]); m = (rows >= lo) & (rows <= hi)
            if m.any(): x = np.full(m.sum(), max(u[0], v[0]) if right else min(u[0], v[0])) if hi - lo < 1e-6 else u[0] + (rows[m] - u[1]) / (v[1] - u[1]) * (v[0] - u[0]); out[m] = np.maximum(out[m], x) if right else np.minimum(out[m], x)
    return out


def letters(text, hand, gap=46.0, space=230.0):
    """A line of text, letter by letter, 1000 to the em, its foot at 0: [(letter, drawing)]. Between any two letters there is as much air as between any other two (`gap`), whatever the font says."""
    f = font(hand); out = []; rows = np.linspace(-690, -10, 35); before = None
    for ch in text:
        if ch == " ": out.append((" ", [])); continue
        g = f.glyph(f.map.get(ord(ch), 0)); l = _side(g, False, rows); r = _side(g, True, rows)
        if not np.isfinite(l).any(): l = np.full(len(rows), min(q[:, 0].min() for q, _ in g)); r = np.full(len(rows), max(q[:, 0].max() for q, _ in g))
        if ch in ".,": l = np.full(len(rows), min(q[:, 0].min() for q, _ in g))      # a full stop does not hide under the letter before it
        if before is None: dx = -min(q[:, 0].min() for q, _ in g)
        elif out[-1][0] == " ": dx = float(np.nanmax(np.where(np.isfinite(before), before, -np.inf))) + space - float(np.nanmin(np.where(np.isfinite(l), l, np.inf)))
        else:
            cap = 150.0; hi = np.where(np.isfinite(before), before, -1e6); lo = np.where(np.isfinite(l), l, 1e6); a, b = hi.max() - 3000.0, hi.max() + 3000.0
            for _ in range(40):          # so far that the air between them, nowhere counted as more than `cap`, is `gap` on average
                m = (a + b) / 2; air = np.clip(lo + m - hi, -200.0, cap); near = air.min(); mean = air.mean()
                if mean < gap + 26.0 or near < gap * 0.40: a = m
                else: b = m
            dx = b
        q = [(p + (dx, 0), c) for p, c in g]; out.append((ch, q)); before = r + dx
    return out


def line(text, hand, gap=46.0, space=230.0): return [q for _, g in letters(text, hand, gap, space) for q in g]


def cap(hand):
    """How high a capital H is."""
    p = font(hand).glyph(font(hand).map[ord("H")]); return -min(q[:, 1].min() for q, _ in p)


def fit(p, x, y, w, h, tall=700.0, how="mid", squeeze=1.0):
    """A line of text made to fit a box: as large as both sides allow. It stands on the box's foot if it is lower than the box, in its middle otherwise. squeeze: how much narrower than it was drawn the letters may become before they get smaller. -> drawing, scale"""
    if not p: return p, 1.0
    a, _, b, _ = box(p); k = min(w / (b - a), h / tall); kx = k
    if k < h / tall: k = min(h / tall, k / squeeze); kx = w / (b - a)
    x0 = x if how == "left" else x + w - (b - a) * kx if how == "right" else x + (w - (b - a) * kx) / 2; y0 = y + (h + tall * k) / 2; return [((q - (a, 0)) * (kx, k) + (x0, y0), c) for q, c in p], k


def halftone(field, size, turn=45.0, soft=1.0):
    """A field from 0 to 1 as round dots, `size` points from one to the next, in rows that run at that angle."""
    h, w = field.shape; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); t = np.deg2rad(turn); u = (xx * np.cos(t) + yy * np.sin(t)) / size; v = (-xx * np.sin(t) + yy * np.cos(t)) / size; d = np.hypot(u - np.floor(u) - 0.5, v - np.floor(v) - 0.5); r = np.sqrt(np.clip(field, 0, 1) / np.pi) * 1.06; r = np.where(field > 0.78, r + (field - 0.78) * 0.75, r); return np.clip((r - d) * size / soft + 0.5, 0, 1).astype(np.float32)
