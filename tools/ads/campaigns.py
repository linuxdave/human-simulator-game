"""The advertisements themselves. Six shops, six hands: every one has letters, colours, a pattern and a joke of its own. Names, shops and streets come from data (data/friends/friends.json, tools/ads/brands.json, the plan of the city), nothing of it is written here,
and every line makes itself as large as its box allows, so that a name may become some letters longer or shorter.
Each takes a sheet (paper.Paper, 5 high; 12 wide beside the road, 10 on a roof) and says who stands in front of it, sawn out of plywood: (who, x and y of the middle of the face, metres to a point of the illustration, mirrored or not, how far down the wood goes)."""
import numpy as np
import pen, toon
from ink import *
from paper import BRANDS, FRIENDS, Paper, curtain


DOWN = 5.20          # the lower edge of the frame


def lines(name, most=9):
    """A name on one line or on two."""
    w = name.split(" "); return [name] if len(name) <= most or len(w) < 2 else [" ".join(w[:-1]), w[-1]] if len(w) == 2 else [" ".join(w[:len(w) // 2]), " ".join(w[len(w) // 2:])]


def halves(text):
    """A sentence on two lines that are about as long."""
    w = text.split(" "); return min(((" ".join(w[:i]), " ".join(w[i:])) for i in range(1, len(w))), key=lambda q: max(len(q[0]), len(q[1])))


def foot(s, f, x0, x1, ink, tag, taglines, y=4.245, h=0.235):
    """What is only to be read by whoever stands still: what it is, and in which street, which hangs there on a plate of its own."""
    street = pen.line(f["street"].upper(), "bebas", 74, 250); a, _, b, _ = pen.box(street); k = h * 0.80 / pen.cap("bebas"); w = (b - a) * k + 0.26; s.put(s.fill(pen.path(pen.rrect(x1 - w, y - 0.045, w, h + 0.09, 0.07), 60)), tag)
    s.put(s.body(s.write(f["street"].upper(), "bebas", x1 - w + 0.13, y + h * 0.10, w - 0.26, h * 0.80, "mid", 74, 1.0, space=250)), taglines); s.put(s.body(s.write(f["small"].upper(), "bebas", x0, y + h * 0.10, x1 - w - x0 - 0.16, h * 0.80, "left", 74, 0.86, space=250)), ink)


# ---- STICKY FINGERS -------------------------------------------------------------------------------------------------------
def otto_name(s, n, x, y, w, h, mid, tilt=0.035):
    """Letters with something poured over them."""
    lean = lambda q: q + np.stack([0 * q[:, 0], -(q[:, 0] - mid) * tilt], 1)
    for i, q in enumerate(n):
        p = s.write(q, "titan", x, y + i * (h + 0.10), w, h, "mid", 30, 0.72, bend=lean); m = s.body(p); fat_ = s.body(p, 0.085); s.drop(fat_, 0.13, 0.15, "5a0f38"); s.put(fat_, "5a0f38"); s.put(m, s.span(m, "ffffff", "ffd9ea")); s.put(m * s.move(1 - m, 0.0, -0.05).clip(0, 1), "ff9cc8", 0.9)
        x0, y0, x1, y1 = (v / s.k for v in pen.box(p)); rr = np.random.default_rng(3 + i); l = x1 - x0; c = [(x0 + l * (j + 0.5 + rr.uniform(-0.28, 0.28)) / 9, h * rr.uniform(0.036, 0.066), y0 + (y1 - y0) * rr.uniform(0.50, 0.93)) for j in range(9)]; ice = s.fill(curtain(x0 - 0.3, x1 + 0.3, y0 + (y1 - y0) * 0.40, c, y0 - 0.4, h * 0.05)); slime(s, ice * m, ink=False, under=m)


def otto(s, f, b):
    """Everything drips."""
    R = s.W > 11; T = 6.75 if R else 5.15; cx, cy, z = (9.32, 1.52, 0.00590) if R else (7.96, 1.62, 0.00560)
    s.a[:] = s.fade("ff5aa0", "e8206f", 0.2, 0, 0.7, 1.0); s.put(s.rays(cx, cy, 18, 4), "ff86ba", 0.42); v = step(2.5, 7.5, np.hypot(s.X - cx, (s.Y - cy) * 1.2)); s.put(s.dots(v * 0.42, 0.105), "c40f5a", 0.55)
    s.light(s.disc(cx, cy, 3.3, 2.2), 0.34)
    # sweets that lie about
    r = np.random.default_rng(4)
    for x, y, a, c in ((0.42, 3.05, 20, "b6ea1e"), (0.24, 4.60, -20, "7fe3ff"), (s.W - 0.42, 3.05, -30, "ffd23a"), (0.36, 1.35, -15, "ffd23a")): candy(s, x, y, 0.62, a, c)
    # the slime from above
    d = curtain(-0.3, s.W + 0.3, 0.30, [(0.30, 0.13, 0.86), (T * 0.5, 0.07, 0.50), (T + 0.16, 0.12, 1.40 if R else 1.2), (T + 0.55, 0.075, 0.72), (s.W - 0.28, 0.13, 1.72), (s.W - 0.72, 0.08, 0.95)]); slime(s, s.fill(d))
    # the name, with something poured over it
    n = lines(f["sign"]); otto_name(s, n, 0.68, 0.66, T - 0.85, 1.48 if len(n) == 1 else 0.77, T / 2)
    # the line
    y = 2.425; a, c = f["line"].split(". "); w = 4.55 if R else 4.12
    for i, q in enumerate((a + ".", c)):
        p = s.write(q, "luckiest", 0.68, y + i * 0.63, w, 0.515, "mid", 40, 0.85); s.drop(s.body(p, 0.055), 0.05, 0.06, "5a0f38"); s.put(s.body(p, 0.055), "5a0f38"); m = s.body(p); s.put(m, "d6ff3f" if i == 0 else "fff8ea")
    # the shop, wrapped like a sweet
    x0, x1 = 1.02, 0.68 + w - 0.34; wrapped(s, x0, 3.69, x1, 4.13); s.put(s.body(s.write(f["shop"], "titan", x0 + 0.20, 3.775, x1 - x0 - 0.40, 0.275, "mid", 40, 0.85)), "c81862"); foot(s, f, 0.68, 0.68 + w, "ffe9f3", "5a0f38", "d6ff3f"); return [("otto", cx, cy, z, False, DOWN)]


def candy(s, x, y, size, turn, c):
    k = size / 100; d, l = {"b6ea1e": ("6fa800", "f0ff9a"), "ffd23a": ("d98a06", "fff3a8"), "7fe3ff": ("2a9ed0", "e4faff"), "ff4a93": ("b01058", "ffb8d6")}[c]; q = dict(x=x, y=y, scale=k, turn=turn)
    s.thing("M-30 0L-62 -22L-54 0L-62 22Z M30 0L62 -22L54 0L62 22Z", c, l, d, 0.022, "5a0f38", 0, 0.03, **q); m = s.thing(pen.ring(0, 0, 32, 25), c, l, d, 0.022, "5a0f38", 0.010, 0.05, **q)
    for i in (-1, 1): s.put(s.pull("M%f -28Q%f 0 %f 28" % (i * 16, i * 4, i * 16), 5 * k, **q) * m, "ffffff", 0.75)


def slime(s, m, ink=True, under=None):
    """Lime, wet, and it shines."""
    if ink: s.dark(s.move(s.more(m, 0.05), 0.05, 0.07), 0.35, "5a0f38"); s.put(s.more(m, 0.05), "2c4a00")
    else: s.dark(s.move(m, 0.02, 0.05) * under * (1 - m), 0.55, "5a0f38")
    s.put(m, s.span(m, "d4fb3c", "9ad90a")); s.put(m * (1 - s.soft(s.move(m, -0.05, -0.05), 0.012)).clip(0, 1), "5c9400", 0.85); s.put(m * s.move(m, 0.022, 0.0) * (1 - s.move(m, 0.055, 0.0)).clip(0, 1), "f6ffc4", 0.95)


def wrapped(s, x0, y0, x1, y1):
    h = y1 - y0; q = "M%f %fL%f %fQ%f %f %f %fL%f %fQ%f %f %f %fL%f %fZ"; m = 0.0
    for x, o in ((x0, -1), (x1, 1)): e = x + o * 0.42; s.thing(q % (x, y0 + h * 0.28, e, y0 - 0.08, x + o * 0.30, y0 + h * 0.18, e + o * 0.03, y0 + h * 0.34, e - o * 0.05, y0 + h * 0.5, x + o * 0.30, y0 + h * 0.82, e, y1 + 0.08, x, y1 - h * 0.28), "b6ea1e", "eeff8a", "6fa800", 0.045, "5a0f38", 0.012, 0.05); s.put(s.pull("M%f %fL%f %fM%f %fL%f %f" % (x + o * 0.05, y0 + h * 0.42, x + o * 0.30, y0 + h * 0.22, x + o * 0.05, y0 + h * 0.58, x + o * 0.30, y0 + h * 0.78), 0.018), "5c9400")
    s.thing(pen.rrect(x0, y0, x1 - x0, h, h * 0.36), "d4fb3c", "f2ffb0", "9ad90a", 0.045, "5a0f38", 0.014, 0.06)


# ---- OVER YOUR HEAD -------------------------------------------------------------------------------------------------------
def star(s, x, y, r, c="ffe08a", k=1.0, turn=0.0): return s.put(s.fill("M0 -1C0.10 -0.22 0.22 -0.10 1 0C0.22 0.10 0.10 0.22 0 1C-0.10 0.22 -0.22 0.10 -1 0C-0.22 -0.10 -0.10 -0.22 0 -1Z", x=x, y=y, scale=r, turn=turn), c, k)


def ciaran_name(s, n, x0, x1, y, h, bow=0.30):
    """Letters from a circus, in gold, on a bow."""
    mid = (x0 + x1) / 2; up = lambda q: np.stack([q[:, 0], q[:, 1] + bow * ((q[:, 0] - mid) / (x1 - x0) * 2) ** 2], 1)
    for i, q in enumerate(n):
        p = s.write(q, "rye", x0, y + i * (h + 0.12), x1 - x0, h, "mid", 34, 0.70, bend=up); m = s.body(p); o = s.body(p, 0.075); s.drop(o, 0.11, 0.14, "1c0742"); s.put(o, "1c0742"); s.put(s.body(p, 0.028), "fff3cf"); s.put(m, s.span(m, "fff0a8", "e08a12", "ffc62e")); s.put(m * (1 - s.move(m, 0.02, 0.026)).clip(0, 1), "ffffff", 0.75)


def ciaran(s, f, b):
    """The last night of the great show, every night."""
    R = s.W > 11; T = 7.05 if R else 5.55; cx, cy, z = (9.68, 2.80, 0.00490) if R else (7.85, 2.90, 0.00465)
    s.a[:] = s.fade("7a3bd6", "2f1068", 0.7, 0.2, 0.0, 1.0); s.put(s.rays(cx, cy - 0.4, 22, 3, 0.5, 0.0), "9a5bf0", 0.42); s.light(s.disc(cx, cy - 0.3, 3.2, 2.4), 0.30); s.dark(step(0.2, 1.25, np.hypot((s.X / s.W - 0.55) * 1.1, s.Y / s.H - 0.5) * 1.55), 0.45, "1a0840"); s.put(s.dots(step(2.4, 6.5, np.hypot(s.X - cx, s.Y - cy)) * 0.34, 0.10), "24094f", 0.5)
    # a frame of gold
    for o, w in ((0.17, 0.05), (0.27, 0.018)): s.put(s.pull(pen.path(pen.rrect(o, o, s.W - 2 * o, s.H - 2 * o, 0.30), 60), w), s.fade("ffe08a", "d9921a", 0, 0, 1, 1, "ffc93c"))
    for x, a in ((0.36, 0), (s.W - 0.36, 90)): star(s, x, 0.36, 0.17); star(s, x, s.H - 0.36, 0.17)
    # out of the wand
    wx, wy = cx - 505 * z, cy - 95 * z; r = np.random.default_rng(12); s.light(s.disc(wx, wy, 1.25, 1.2), 0.55)
    for i in range(90): t = r.random() ** 1.3; x = wx - t * (wx - 0.7) + r.normal(0, 0.14 + t * 0.12); y = wy - 1.95 * np.sin(min(1, t * 1.5) * np.pi / 2) + 0.35 * t * t + r.normal(0, 0.16 + t * 0.10); star(s, x, np.clip(y, 0.42, 4.5), r.uniform(0.04, 0.16) * (1.2 - t * 0.6), ("fff6d0", "ffd86a", "e9c4ff")[i % 3], 0.9, r.uniform(-15, 15))
    # the name on a bow
    n = lines(f["sign"]); X0, X1 = 0.62, T - 0.25; mid = (X0 + X1) / 2; ciaran_name(s, n, X0, X1, 0.59, 1.47 if len(n) == 1 else 0.79)
    # the line
    for i, q in enumerate(halves(f["line"])): p = s.write(q, "bebas", X0 + 0.05, 2.42 + i * 0.63, X1 - X0 - 0.30, 0.535, "mid", 74, 0.92, space=260); s.drop(s.body(p, 0.03), 0.045, 0.055, "1c0742"); s.put(s.body(p, 0.012), "fff1d6" if i == 0 else "ffd45a")
    ribbon(s, mid - 2.0, 3.70, mid + 1.9, 4.13, f["shop"], ("ffc93c", "ffeaa0", "c07a10"), "3a1173", "alfa"); foot(s, f, X0 + 0.02, X1 - 0.12 if R else X1, "e9d8ff", "ffc93c", "2a0f52", 4.262, 0.225); return [("ciaran", cx, cy, z, False, DOWN)]


def ribbon(s, x0, y0, x1, y1, text, c, ink, hand, back="8a520a", low=0.045):
    h = y1 - y0
    for x, o in ((x0, -1), (x1, 1)): s.thing("M%f %fL%f %fL%f %fL%f %fL%f %fZ" % (x - o * 0.34, y0 + low, x + o * 0.52, y0 + low, x + o * 0.30, y0 + low + h / 2, x + o * 0.52, y1 + low, x - o * 0.34, y1 + low), *c, 0.035, "1c0742", 0.010, 0.05); s.put(s.fill("M%f %fL%f %fL%f %fZ" % (x, y1, x - o * 0.34, y1, x - o * 0.34, y1 + low)), back)
    s.thing("M%f %fH%fV%fH%fZ" % (x0, y0, x1, y1, x0), *c, 0.035, "1c0742", 0.012, 0.05); s.put(s.body(s.write(text, hand, x0 + 0.16, y0 + h * 0.21, x1 - x0 - 0.32, h * 0.58, "mid", 40, 0.85)), ink)


# ---- GAME ON --------------------------------------------------------------------------------------------------------------
PIXELS = {"A": "0111110 1100011 1100011 1111111 1100011 1100011 1100011", "B": "1111110 1100011 1100011 1111110 1100011 1100011 1111110", "C": "0111111 1100000 1100000 1100000 1100000 1100000 0111111", "D": "1111110 1100011 1100011 1100011 1100011 1100011 1111110", "E": "1111111 1100000 1100000 1111100 1100000 1100000 1111111", "F": "1111111 1100000 1100000 1111100 1100000 1100000 1100000",
          "G": "0111111 1100000 1100000 1101111 1100011 1100011 0111111", "H": "1100011 1100011 1100011 1111111 1100011 1100011 1100011", "I": "1111 0110 0110 0110 0110 0110 1111", "J": "0000011 0000011 0000011 0000011 1100011 1100011 0111110", "K": "1100011 1100110 1101100 1111000 1101100 1100110 1100011", "L": "1100000 1100000 1100000 1100000 1100000 1100000 1111111",
          "M": "1100011 1110111 1111111 1101011 1100011 1100011 1100011", "N": "1100011 1110011 1111011 1101111 1100111 1100011 1100011", "O": "0111110 1100011 1100011 1100011 1100011 1100011 0111110", "P": "1111110 1100011 1100011 1111110 1100000 1100000 1100000", "Q": "0111110 1100011 1100011 1100011 1101011 1100110 0111011", "R": "1111110 1100011 1100011 1111110 1101100 1100110 1100011",
          "S": "0111111 1100000 1100000 0111110 0000011 0000011 1111110", "T": "111111 001100 001100 001100 001100 001100 001100", "U": "1100011 1100011 1100011 1100011 1100011 1100011 0111110", "V": "1100011 1100011 1100011 1100011 0110110 0011100 0001000", "W": "1100011 1100011 1100011 1101011 1111111 1110111 1100011", "X": "1100011 1100011 0110110 0011100 0110110 1100011 1100011",
          "Y": "110011 110011 110011 011110 001100 001100 001100", "Z": "1111111 0000011 0000110 0011100 0110000 1100000 1111111", "'": "11 11 01 00 00 00 00", "-": "0000 0000 0000 1111 0000 0000 0000", " ": "000 000 000 000 000 000 000", ".": "00 00 00 00 00 11 11", "?": "111110 000011 000011 001110 001100 000000 001100", "!": "11 11 11 11 11 00 11"}
HEART = "0110110 1111111 1111111 1111111 0111110 0011100 0001000"; MONSTER = ("00100100 00011000 00111100 01011010 11111111 10111101 00100100 01000010", "00011000 00111100 01111110 11011011 11111111 00100100 01011010 10100101", "01000010 00111100 01111110 11011011 11111111 01111110 01000010 11000011")


def pixels(rows, x, y, u, gap=0.0): return "".join("M%f %fh%fv%fh%fZ" % (x + i * u + gap, y + j * u + gap, u - 2 * gap, u - 2 * gap, -(u - 2 * gap)) for j, r in enumerate(rows) for i, c in enumerate(r) if c == "1").replace("h", "l").replace("v", "l") if False else [(np.array([(x + i * u + gap, y + j * u + gap), (x + (i + 1) * u - gap, y + j * u + gap), (x + (i + 1) * u - gap, y + (j + 1) * u - gap), (x + i * u + gap, y + (j + 1) * u - gap)]), True) for j, r in enumerate(rows) for i, c in enumerate(r) if c == "1"]


def blocks(s, text, x, y, w, h, how="mid"):
    """Letters built out of squares, as tall and as wide as the box allows."""
    g = [PIXELS.get(c, PIXELS["-"]).split() for c in text]; n = sum(len(q[0]) + 1 for q in g) - 1; u = min(w / n, h / 7); rows = [" ".join(q[j] for q in g).replace(" ", "0") for j in range(7)]; x += (w - n * u) / 2 if how == "mid" else 0; y += (h - 7 * u) / 2; s.lines.append([x, y, n * u, 7 * u]); return rows, x, y, u


def dax_name(s, n, x0, x1, top, h, how="mid"):
    """Letters built out of squares, hot from the machine."""
    for i, q in enumerate(n):
        rows, x, y, u = blocks(s, q, x0, top + i * (h + 0.14), x1 - x0, h, how); m = s.fill(pixels(rows, x, y, u)); m = np.maximum(m, s.more(m, 0.012)); o = s.more(m, u * 0.42); s.drop(o, u * 0.75, u * 0.75, "060f45"); s.put(o, "060f45"); band = ["fff17a", "ffe23a", "ffd91f", "ffc21a", "ffa61a", "ff8a1f", "ff6a28"]
        for j in range(7): s.put(m * ((s.Y >= y + j * u) & (s.Y < y + (j + 1) * u)), band[j])
        g = s.fill(pixels(rows, x, y, u, u * 0.055)); s.dark(m * (1 - g), 0.13, "a04000"); s.put(s.fill([(q2[0] + (0, 0), True) for q2 in pixels(rows[:1], x, y, u, u * 0.055)]) * ((s.Y - y) < u * 0.42), "ffffff", 0.7)


def dax(s, f, b):
    """Nobody here is going to bed."""
    R = s.W > 11; X0, X1 = (5.42, 11.40) if R else (4.80, 9.48); cx, cy, z = (2.52, 1.14, 0.00560) if R else (2.22, 1.28, 0.00525)
    s.a[:] = s.fade("0a1a70", "1f66ff", 0.5, 0.0, 0.5, 1.0, "1238c4"); r = np.random.default_rng(8)
    # night over a floor of squares
    hz = 3.30; t = np.clip((s.Y - hz) / (s.H - hz), 1e-4, 1); fl = s.Y > hz; gx = np.abs(((s.X - s.W * 0.42) / (t * 1.0 + 0.05) * 0.55) % 1.0 - 0.5); gy = np.abs((0.62 / (t + 0.06)) % 1.0 - 0.5); e = np.maximum(0.03, 0.05); s.put(fl * (1 - step(0.0, e, 0.5 - gx)), "49a0ff", 0.5); s.put(fl * (1 - step(0.0, e, 0.5 - gy)), "49a0ff", 0.5); s.light((1 - step(0.0, 0.9, np.abs(s.Y - hz))) , 0.16)
    for i in range(60):
        x, y = r.uniform(0.2, s.W - 0.2), r.uniform(0.15, 3.0); u = r.choice([0.03, 0.045, 0.06])
        if x > X0 - 0.3 and y > 0.42: continue
        s.put(s.fill([(np.array([(x - u, y - u), (x + u, y - u), (x + u, y + u), (x - u, y + u)]), True)]), ("ffffff", "ffe45a", "8fd0ff")[i % 3], 0.95)
    # the name
    n = lines(f["sign"]); dax_name(s, n, X0, X1, 0.56, 1.72 if len(n) == 1 else 0.84)
    # the line
    a, c = f["line"].split("? "); p = s.write(a + "?", "bungee", X0, 2.48, X1 - X0 - (1.1 if R else 0.0), 0.58 if R else 0.55, "mid", 40, 0.85); s.drop(s.body(p, 0.05), 0.05, 0.06, "060f45"); s.put(s.body(p, 0.05), "060f45"); s.put(s.body(p), "ffffff")
    p = s.write(c, "bungee", X0, 3.18, X1 - X0, 0.39 if R else 0.34, "mid", 40, 0.85); s.drop(s.body(p, 0.05), 0.04, 0.05, "060f45"); s.put(s.body(p, 0.05), "060f45"); s.put(s.body(p), "ffe23a")
    # the shop is a button
    w = 3.72 if R else X1 - X0; x0 = X0 + 0.02; y0 = 3.70; o = np.maximum(s.fill(pen.rrect(x0, y0 + 0.05, w, 0.45, 0.225)), s.fill(pen.rrect(x0, y0 - 0.03, w, 0.45, 0.225))); s.put(s.more(o, 0.04), "060f45"); s.put(o, "7a0a16"); m = s.thing(pen.rrect(x0, y0 - 0.03, w, 0.45, 0.225), "ff2f3c", "ff8a78", "c0101f", 0.0, "060f45", 0.014, 0.06); s.put(s.fill("M%f %fL%f %fL%f %fZ" % (x0 + 0.24, y0 + 0.065, x0 + 0.24, y0 + 0.325, x0 + 0.48, y0 + 0.195)), "ffffff"); s.put(s.body(s.write(f["shop"], "bungee", x0 + 0.62, y0 + 0.045, w - 0.86, 0.30, "mid", 40, 0.85)), "ffffff")
    if R:
        for i in range(3): u = 0.062; m = s.fill(pixels(HEART.split(), x0 + w + 0.28 + i * 0.56, y0 + 0.02, u)); s.put(s.more(m, 0.035), "060f45"); s.put(m, "ff4658"); s.put(s.fill(pixels(["11", "10"], x0 + w + 0.28 + i * 0.56 + u, y0 + 0.02 + u, u)), "ffd0d0")
    for i, (x, y, u, c) in enumerate(((X1 - 0.50, 2.635, 0.056, "5affa0"), (0.30, 2.62, 0.058, "5affa0"), (4.72, 0.60, 0.055, "ff7ad0")) if R else ((0.24, 2.7, 0.052, "5affa0"),)): m = s.fill(pixels(MONSTER[i].split(), x, y, u)); s.put(s.more(m, 0.035), "060f45"); s.put(m, c)
    foot(s, f, X0 + 0.02, X1 - 0.02, "d8e8ff", "ffd91f", "0a1c5c"); return [("dax", cx, cy, z, True, DOWN)]


# ---- THE BALD TRUTH -------------------------------------------------------------------------------------------------------
def stripes(s, m, x, w, colours=("e42a2c", "fff8ee", "1f3f9e", "fff8ee"), lean=0.55, long=1.5, round_=True):
    f = ((s.Y + (s.X - x) * lean) / long) % 1.0 * len(colours); i = np.floor(f).astype(int) % len(colours); c = np.array([rgb(q) for q in colours], np.float32); e = np.clip((f % 1.0) * long / len(colours) * s.k * 0.87, 0, 1)[..., None]; s.put(m, c[(i - 1) % len(colours)] * (1 - e) + c[i] * e)
    if round_: t = (s.X - x) / w; s.dark(m * step(0.45, 1.05, t), 0.55, "1c1030"); s.dark(m * (1 - step(0.0, 0.22, t)), 0.30, "1c1030"); s.light(m * np.exp(-((t - 0.30) / 0.07) ** 2), 0.65)


def roland_name(s, n, X0, X1, top, h):
    """Letters that have been to the barber's: something is off at the top, and lies about."""
    r = np.random.default_rng(6)
    for i, q in enumerate(n):
        y = top + i * (h + 0.12); p = s.write(q, "alfa", X0, y, X1 - X0, h, "mid", 34, 0.70); m = s.body(p)
        if i: s.put(s.drop(m, 0.05, 0.06, "e42a2c"), "e42a2c", 0); s.put(m, "1c2a55"); continue
        x0, y0, x1, y1 = (v / s.k for v in pen.box(p)); cut = lambda x: y0 + (y1 - y0) * 0.215 - (x - (x0 + x1) / 2) * 0.022; low = np.clip((s.Y - cut(s.X)) * s.k + 0.5, 0, 1); rest = m * low; s.drop(rest, 0.075, 0.085, "e42a2c"); s.put(rest, "1c2a55")
        off = m * (1 - low); t = place(np.dstack([np.ones(m.shape + (3,), np.float32), off]), s.w, s.h, (((x0 + x1) / 2 + 0.05) * s.k, (cut((x0 + x1) / 2) - 0.17) * s.k), 1.0, -1.5, ((x0 + x1) / 2 * s.k, cut((x0 + x1) / 2) * s.k))[..., 3]; s.put(t, "1c2a55")
        for k in range(26): x = x0 - 0.05 + (x1 - x0 + 0.1) * (k + r.random()) / 26; yy = cut(x) - 0.075 + r.uniform(-0.035, 0.035); s.put(s.pull("M-1 0.3Q0 -0.7 1 0.2", 0.036, (0.3, 1, 0.1), x=x, y=yy, scale=r.uniform(0.06, 0.12), turn=r.uniform(-60, 60)), "6b3c1a")


def roland(s, f, b):
    """The sign has been to the barber's as well."""
    R = s.W > 11; cx, cy, z = (9.04, 1.22, 0.00555) if R else (7.58, 1.36, 0.00500); X0, X1 = 1.02 if R else 0.98, 6.30 if R else 5.26; X2 = 5.92 if R else 5.00
    s.a[:] = rgb("fff3df"); s.put(s.rays(cx, cy, 20, 0), "ffe2c0", 0.75); s.put(s.dots(step(1.0, 5.5, np.hypot(s.X - cx, s.Y - cy)) * 0.20, 0.10), "f0b48a", 0.45)
    e = cy + 0.62; d = s.disc(cx, e, 2.42); s.put(d, "e42a2c"); s.put(s.disc(cx, e, 2.42) - s.disc(cx, e, 2.28), "ffffff"); s.put(s.dots(step(0.6, 2.4, np.hypot(s.X - cx, s.Y - e)) * 0.4, 0.09) * s.disc(cx, e, 2.26), "a30f18", 0.5)
    # his pole
    w = 0.44; m = s.fill(pen.rrect(0.22, 0.50, w, s.H - 1.0, 0.03)); s.put(s.more(m, 0.035), "141d44"); stripes(s, m, 0.22, w)
    for y, q in ((0.22, "M%f 0.52V0.38Q%f 0.17 %f 0.17Q%f 0.17 %f 0.38V0.52Z"), (s.H, "M%f 4.48V4.62Q%f 4.83 %f 4.83Q%f 4.83 %f 4.62V4.48Z")): a, e = 0.17, 0.71; s.thing(q % (a, a, (a + e) / 2, e, e), "c6d0de", "ffffff", "7a88a2", 0.035, "141d44", 0.012, 0.05)
    # the name, and what came off it
    n = lines(f["sign"]); roland_name(s, n, X0, X1, 0.84, 1.50 if len(n) == 1 else 0.76)
    # the line; the last word is by hand
    w = f["line"].rstrip(".").split(". "); y = 2.52; a, c = halves(w[0] + "."); p = s.write(a, "alfa", X0, y, X2 - X0, 0.50, "left", 44, 0.85); s.put(s.body(p), "e42a2c"); end = pen.box(p)[2] / s.k; p = s.write(c, "alfa", X0, y + 0.63, (X2 - X0) * 0.54, 0.46, "left", 44, 0.80); s.put(s.body(p), "e42a2c")
    ox, oy, ow, oh = (end + 0.10, y + 0.30, X1 - end - 0.08, 0.56) if R and end < X1 - 1.7 else (X0 + (X2 - X0) * 0.575, y + 0.625, X2 + 0.10 - X0 - (X2 - X0) * 0.575, 0.36); p = s.write(w[1] + ".", "marker", ox, oy, ow, oh, "mid", 40, 0.9, turn=-5 if R else -3); s.put(s.body(p, 0.014), "1c2a55"); bx = [v / s.k for v in pen.box(p)]; s.put(s.pull("M%f %fQ%f %f %f %f" % (bx[0], bx[3] + 0.06, (bx[0] + bx[2]) / 2, bx[3] - (0.01 if R else -0.045), bx[2], bx[3] - (0.07 if R else -0.02)), 0.045, (0.5, 1, 0.25)), "1c2a55")
    y0, h = 3.70, 0.46; s.thing("M%f %fH%fV%fH%fZ" % (X0, y0, X2, y0 + h, X0), "1c2a55", "35509c", "101936", 0.0, "141d44", 0, 0.05)
    for x, o in ((X0, 1), (X2, -1)): k = s.fill("M%f %fH%fV%fH%fZ" % (min(x, x + o * 0.40), y0, max(x, x + o * 0.40), y0 + h, min(x, x + o * 0.40))); stripes(s, k, x, 0.40, ("e42a2c", "fff8ee"), 1.0, 0.40, False)
    s.put(s.body(s.write(f["shop"], "alfa", X0 + 0.52, y0 + 0.10, X2 - X0 - 1.04, h - 0.20, "mid", 50, 0.85)), "fff8ee"); foot(s, f, X0, X2, "1c2a55", "e42a2c", "fff8ee"); return [("roland", cx, cy, z, False, DOWN)]


# ---- THE ROOFTOP BAKERY ---------------------------------------------------------------------------------------------------
def turtle_name(s, n, X0, X1, y, h):
    """Letters out of dough, and they have risen."""
    for i, q in enumerate(n):
        p = s.write(q, "shrikhand", X0, y + i * (h + 0.12), X1 - X0, h, "mid", 34, 0.70, bend=lambda v: np.stack([v[:, 0], v[:, 1] - 0.045 * np.sin((v[:, 0] - X0) * 2.4 + i)], 1)); m = s.body(p, 0.012); o = s.body(p, 0.075); s.drop(o, 0.09, 0.12, "6a2a0a"); s.put(o, "6a2a0a"); s.put(m, s.span(m, "fffaf0", "f0a63c", "ffeec4")); s.put(m * (1 - s.soft(s.move(m, -0.035, -0.05), 0.02)).clip(0, 1), "d9822a", 0.75); s.put(m * s.move(m, 0.018, 0.022) * (1 - s.soft(s.move(m, 0.042, 0.05), 0.006)).clip(0, 1), "ffffff", 0.95)


def turtle(s, f, b):
    """It rises slowly."""
    R = s.W > 11; X0, X1 = (6.10, 11.38) if R else (5.40, 9.40); cx, cy, z = (2.40, 2.00, 0.00540) if R else (2.06, 2.18, 0.00490)
    s.a[:] = s.fade("ffd766", "ff8f1f", 0.5, 0.0, 0.5, 1.0, "ffb52e"); s.put(s.rays(cx, 3.4, 24, 2), "ffe9a0", 0.55); s.put(s.disc(cx, 3.4, 2.9), "fff0b8", 0.75); s.put(s.dots(step(1.5, 8, np.hypot(s.X - cx, s.Y - 3.4)) * 0.36, 0.105), "f0760c", 0.5)
    # roofs, one behind the other
    r = np.random.default_rng(15)
    for y, c, l, n in ((3.55, "ee9430", "f9b050", 9), (4.00, "b04e16", "d06f28", 7)):
        x = -0.4
        while x < s.W:
            w = r.uniform(0.9, 1.7); h = r.uniform(0.30, 0.62); k = r.integers(0, 3); d = "M%f 5.2V%fL%f %fL%f %fV5.2Z" % (x, y, x + w / 2, y - h, x + w, y) if k else "M%f 5.2V%fL%f %fL%f %fV5.2Z" % (x, y - h * 0.4, x + w * 0.12, y - h * 0.75, x + w, y - h * 0.62); s.put(s.fill(d), c); s.put(s.pull("M%f %fL%f %fL%f %f" % (x, y, x + w / 2, y - h, x + w, y) if k else "M%f %fL%f %fL%f %f" % (x, y - h * 0.4, x + w * 0.12, y - h * 0.75, x + w, y - h * 0.62), 0.05), l)
            q = x + w * 0.70; s.put(s.fill("M%f %fV%fH%fV%fZ" % (q, y, y - h - 0.12, q + 0.15, y)), c); s.put(s.fill("M%f %fV%fH%fV%fZ" % (q - 0.03, y - h - 0.05, y - h - 0.14, q + 0.18, y - h - 0.05)), l)
            for j in range(2):
                q = x + w * (0.24 + j * 0.30)
                if y < 3.9 or not X0 - 0.3 < q < X1 + 0.1: s.put(s.fill("M%f %fH%fV%fH%fZ" % (q, y + 0.14, q + 0.12, y + 0.32, q)), "ffe28a", 0.9)		# nobody is at home behind the small print
            x += w + 0.02
    # the name, out of dough
    n = lines(f["sign"]); turtle_name(s, n, X0, X1, 0.56 if R else 0.64, 1.70 if len(n) == 1 else 0.87 if R else 0.84)
    y = 2.58 if len(n) > 1 else 2.46; a, c = f["line"].split(". ")
    for i, q in enumerate((a + ".", c)): p = s.write(q.capitalize(), "lobster", X0 + 0.05, y + i * 0.53, X1 - X0 - 0.1, 0.375, "mid", 40, 0.9); s.put(s.body(p, 0.05), "fff6da"); s.put(s.body(p), "6a2006")
    # the shop under a roof
    x0, x1, y0 = (X0 + 0.50, X1 - 0.50, 3.72); m = s.thing("M%f %fL%f %fL%f %fL%f %fH%fV%fH%fV%fZ" % (x0 - 0.26, y0 + 0.13, x0 + 0.04, y0 - 0.10, x1 - 0.04, y0 - 0.10, x1 + 0.26, y0 + 0.13, x1, y0 + 0.47, x0, y0 + 0.13), "7a3410", "b0602a", "4a1c06", 0.04, "3a1404", 0.012, 0.05); s.put(s.pull("M%f %fL%f %fL%f %fL%f %f" % (x0 - 0.26, y0 + 0.13, x0 + 0.04, y0 - 0.10, x1 - 0.04, y0 - 0.10, x1 + 0.26, y0 + 0.13), 0.06), "ffe9b8")
    s.put(s.body(s.write(f["shop"], "titan", x0 + 0.12, y0 + 0.095, x1 - x0 - 0.24, 0.27, "mid", 40, 0.85)), "fff2d2"); foot(s, f, X0 + 0.02, X1 - 0.02, "fff6da", "7a3410", "ffe9b8", 4.262, 0.215); return [("turtle", cx, cy, z, False, DOWN)]


# ---- THE OFF SWITCH -------------------------------------------------------------------------------------------------------
def screw(s, x, y, r=0.055, c="b8c8d0"): s.put(s.disc(x + 0.012, y + 0.016, r * 1.25), "02222c", 0.55); m = s.disc(x, y, r); s.put(m, c); s.put(s.disc(x + r * 0.22, y + r * 0.25, r) * m, "7f949e", 0.55); a = (x * 7.3 + y * 3.1) % 3.1; s.put(s.pull("M%f %fL%f %f" % (x - r * 0.62 * np.cos(a), y - r * 0.62 * np.sin(a), x + r * 0.62 * np.cos(a), y + r * 0.62 * np.sin(a)), r * 0.30), "26404a"); s.up += m * 0.006


def ottobot_name(s, n, X0, X1, y, h):
    """Letters stencilled on tin, and polished."""
    for i, q in enumerate(n): p = s.write(q, "blackops", X0, y + i * (h + 0.10), X1 - X0, h, "mid", 40, 0.70); m = s.body(p); o = s.body(p, 0.07); s.drop(o, 0.12, 0.13, "02222c"); s.put(o, "02222c"); s.put(m, s.span(m, "f0ff9a", "9ad60a", "c8f51e")); s.put(m * (1 - s.move(m, 0.02, 0.026)).clip(0, 1), "ffffff", 0.85)


def ottobot(s, f, b):
    """The board was dented as well."""
    R = s.W > 11; X0, X1 = (5.76, 11.42) if R else (5.18, 9.48); cx, cy, z = (2.48, 1.30, 0.00540) if R else (2.20, 1.42, 0.00490)
    s.a[:] = s.fade("0aa7bd", "046a80", 0.1, 0.0, 0.9, 1.0); g = noise(s.w, s.h, 21, s.w / 3.0, 5, (0.05, 1.0)); s.a *= (1 + 0.05 * g)[..., None]; s.light(s.disc(cx, cy, 3.4, 2.4), 0.25)
    for x in np.arange(2.4, s.W - 0.5, 2.4): s.put(s.pull("M%f -1V6" % x, 0.028), "033f4e"); s.light(s.pull("M%f -1V6" % (x + 0.026), 0.014), 0.45)
    s.put(s.pull("M-1 2.5H%f" % (s.W + 1), 0.028), "033f4e"); s.light(s.pull("M-1 2.526H%f" % (s.W + 1), 0.014), 0.45)
    for y in (0.50, 4.50):
        for x in np.arange(0.2, s.W, 0.4): screw(s, x, y, 0.036, "7fc4d0")
    hz = lambda m: s.put(m, np.where((((s.X + s.Y) / 0.42) % 1.0 < 0.5)[..., None], rgb("c8f51e"), rgb("0a2830")))
    for y0, y1 in ((0.0, 0.28), (s.H - 0.28, s.H)): m = ((s.Y >= y0) & (s.Y < y1)).astype(np.float32); hz(m); s.dark((np.abs(s.Y - (y1 if y0 == 0 else y0)) < 0.02).astype(np.float32), 0.8)
    # the name
    n = lines(f["sign"]); ottobot_name(s, n, X0, X1, 0.62, 1.34 if len(n) == 1 else 0.66)
    # three words: how it was, how it sounds, how it is
    a, c, e = [q for q in f["line"].replace("?", "?.").split(".") if q.strip()]; a, c, e = a.strip(), c.strip() + ".", e.strip() + "."; y = 2.18; w = X1 - X0; dx, dy = X0 + w * 0.32, y + 0.34
    dent = lambda v: v + np.stack([0.05 * np.sin(v[:, 1] * 8 + v[:, 0] * 3.1), 0.085 * np.sin(v[:, 0] * 2.9 + 0.4) + 0.022 * np.sin(v[:, 0] * 9)], 1) * np.exp(-((v[:, 0] - dx) / 1.5) ** 2)[:, None]
    hole = np.exp(-((s.X - dx) / 1.45) ** 2 - ((s.Y - dy) / 0.46) ** 2); fold = np.zeros_like(s.X); rr = np.random.default_rng(31)
    for k in range(15): t = rr.uniform(0, 2 * np.pi); q = np.cos(t) * (s.Y - dy) * 1.9 - np.sin(t) * (s.X - dx) * 0.8 + 0.12 * np.sin(s.X * 5 + k) ; along = np.cos(t) * (s.X - dx) * 0.8 + np.sin(t) * (s.Y - dy) * 1.9; fold += np.exp(-(q / 0.05) ** 2) * step(0.05, 0.4, along) * (1 - step(0.6, 1.5, along)) * rr.choice([-1, 1])
    s.dark(np.clip(hole * 0.55, 0, 1), 0.75, "02303c"); s.dark(np.clip(fold, 0, 1), 0.55, "02222c"); s.light(np.clip(-fold, 0, 1), 0.5); s.up += -0.05 * hole + 0.010 * fold
    p = s.write(a, "blackops", X0 + 0.05, y + 0.06, w * 0.64, 0.56, "left", 40, 0.8, bend=dent); s.put(s.body(p, 0.07), "02222c"); m = s.body(p); s.put(m, "ffffff"); s.dark(m * np.clip(fold, 0, 1), 0.34, "02303c"); s.dark(m * hole, 0.08, "02303c")
    bx0, bx1 = X0 + w * 0.70, X1; m = s.fill(pen.path(pen.rrect(bx0, y + 0.02, bx1 - bx0, 0.66, 0.16), 60)) ; t = s.fill("M%f %fL%f %fL%f %fZ" % (bx0 + 0.25, y + 0.60, bx0 + 0.02, y + 0.95, bx0 + 0.62, y + 0.60)); m = np.maximum(m, t); s.put(s.more(m, 0.045), "02222c"); s.put(m, "fdfff4"); s.put(s.body(s.write(c, "blackops", bx0 + 0.13, y + 0.18, bx1 - bx0 - 0.26, 0.34, "mid", 50, 0.85)), "046a80")
    y = 2.94; k = 0.64; x1 = X0 + (w * 0.66 if R else w); m = s.thing(pen.rrect(X0, y, x1 - X0, k, 0.07), "dfe9ee", "ffffff", "9fb3bd", 0.04, "02222c", 0.014, 0.06); s.up += m * 0.018
    for x in (X0 + 0.13, x1 - 0.13):
        for q in (y + 0.13, y + k - 0.13): screw(s, x, q, 0.042)
    p = s.write(e, "blackops", X0 + 0.32, y + 0.11, x1 - X0 - 0.64, 0.42, "mid", 50, 0.8); s.put(s.body(p), "0b8f3c")
    # the shop, and the button nobody ought to push
    y0 = 3.68; x1 = X0 + (w * 0.66 if R else w); m = s.thing(pen.rrect(X0, y0, x1 - X0, 0.44, 0.06), "0a2830", "1c4a56", "03141a", 0.03, "c8f51e", 0, 0.04); s.put(s.body(s.write(f["shop"], "blackops", X0 + 0.16, y0 + 0.09, x1 - X0 - 0.32, 0.26, "mid", 50, 0.85)), "c8f51e")
    if R:
        x, y = X0 + w * 0.845, 3.515; s.thing(pen.ring(x, y, 0.555), "ffd91f", "fff08a", "c98a06", 0.04, "02222c", 0.016, 0.08); s.thing(pen.ring(x, y, 0.435), "1a2a30", "3a5058", "0a1418", 0.02, "02222c", 0, 0); s.thing(pen.ring(x, y + 0.03, 0.365), "8c0a14", "8c0a14", "5a040c", 0.02, "02222c", 0, 0); m = s.thing(pen.ring(x, y - 0.035, 0.355), "ff2f3c", "ff8a78", "b00c1c", 0.0, "02222c", 0.014, 0.10); s.put(s.fill(pen.ring(0, 0, 0.13, 0.055), x=x - 0.13, y=y - 0.21, turn=-28), "ffffff", 0.9); s.up += m * 0.03
        p = s.write("OFF", "blackops", x - 0.24, y - 0.10, 0.48, 0.17, "mid", 60, 0.9, note=False); s.put(s.body(p), "fff4ee")
    foot(s, f, X0, X1, "d8f4f6", "c8f51e", "06303e", 4.205, 0.205); return [("ottobot", cx, cy, z, True, DOWN)]


# ---- everybody ------------------------------------------------------------------------------------------------------------
ROW = ("ciaran", "dax", "otto", "roland", "ottobot", "turtle")


def everybody(s, f, b):
    """The last board before the city."""
    n = len(ROW); w = s.W / n
    for i, q in enumerate(ROW): c = BRANDS[q]; m = ((s.X >= i * w) & (s.X < (i + 1) * w)).astype(np.float32); s.put(m, c["ground"]); s.put(m * s.rays((i + 0.5) * w, 1.3, 16, i * 7), "ffffff", 0.14); s.put(m * s.dots(step(0.4, 2.6, np.hypot(s.X - (i + 0.5) * w, s.Y - 1.0)) * 0.34, 0.09), c["deep"], 0.6)
    for i in range(1, n): s.put(s.pull("M%f -1V6" % (i * w), 0.05), "fff8ea")
    y = 2.44; m = s.fill("M-1 %fH%fV6H-1Z" % (y, s.W + 1)); s.dark(s.move(m, 0, -0.10) * (1 - m), 0.35, "1a0a30"); s.put(m, s.fade("fff8ea", "ffe9c4", 0, 0.5, 0, 1)); s.put(s.fill("M-1 %fH%fV%fH-1Z" % (y, s.W + 1, y + 0.05)), "16245c")
    for i, q in enumerate(ROW): c = BRANDS[q]; k = s.fill("M%f %fH%fV%fH%fZ" % (i * w, y, (i + 1) * w, y + 0.66, i * w)); s.put(k, c["deep"]); s.put(k * (s.Y > y + 0.60), c["ground"]); s.put(s.body(s.write(c["sells"], c["hand"], (i + 0.5) * w - 0.74 + 0.16 * ((i == 0) - (i == n - 1)), y + 0.275, 1.48, 0.27, "mid", 60, 0.75)), "fff8ea")		# low down: in the sun the six above throw a shadow as wide as a hand is long
    p = s.write("NEW NIBBLING.", "luckiest", 0.62, 3.22, 8.1, 0.79, "left", 40, 0.8); s.drop(s.body(p), 0.05, 0.06, "ffb52e"); s.put(s.body(p), "16245c"); p = s.write("ALL YOUR FRIENDS ARE OPEN.", "luckiest", 0.62, 4.085, 8.1, 0.39, "left", 40, 0.95); s.put(s.body(p), "e42a2c")
    x, yy = 10.15, 3.86; s.thing("M%f %fH%fV%fL%f %fL%f %fV%fH%fZ" % (x - 1.15, yy - 0.34, x + 0.10, yy - 0.66, x + 1.20, yy, x + 0.10, yy + 0.66, yy + 0.34, x - 1.15), "12a05a", "6fe39a", "0a6a38", 0.05, "16245c", 0.02, 0.10); s.put(s.body(s.write("SHOPS", "luckiest", x - 0.98, yy - 0.17, 1.42, 0.35, "mid", 40, 0.9)), "ffffff"); return [(q, (i + 0.5) * w + {"roland": 0.02, "ottobot": 0.10}.get(q, 0.06), 1.05 + (0.10 if q == "ciaran" else 0.0), 0.00285, False, 2.47) for i, q in enumerate(ROW)]


def homeward(s, f, b):
    """For those who drive home already."""
    cx, cy, z = 2.42, 1.62, 0.00580; X0, X1 = 5.98, 11.42
    s.a[:] = s.fade("c8f51e", "8fd40a", 0.2, 0, 0.8, 1.0); s.put(s.rays(cx, cy, 18, 4), "e6ff7a", 0.55); s.put(s.dots(step(2.0, 7.5, np.hypot(s.X - cx, s.Y - cy)) * 0.42, 0.105), "5fa800", 0.5); s.light(s.disc(cx, cy, 3.2, 2.2), 0.35)
    for x, y, a, c in ((5.30, 0.55, 20, "ff4a93"), (0.42, 3.4, 15, "7fe3ff")): candy(s, x, y, 0.62, a, c)
    p = s.write("LEAVING?", "titan", X0, 0.60, X1 - X0, 1.10, "mid", 34, 0.75); o = s.body(p, 0.08); s.drop(o, 0.12, 0.14, "5a0f38"); s.put(o, "5a0f38"); m = s.body(p); s.put(m, s.span(m, "ff7ab4", "e8206f")); s.put(m * (1 - s.move(m, 0.02, 0.03)).clip(0, 1), "ffffff", 0.8)
    for i, q in enumerate(("YOU FORGOT", "THE SWEETS.")): p = s.write(q, "luckiest", X0 + 0.02, 1.98 + i * 0.76, X1 - X0 - 1.52, 0.62, "left", 40, 0.80); s.put(s.body(p, 0.05), "fff8ea"); s.put(s.body(p), "5a0f38")
    x, y = X1 - 0.50, 2.76; q = "M%f %fV%fA0.36 0.36 0 0 0 %f %fV%f" % (x + 0.26, y + 0.62, y - 0.18, x - 0.46, y - 0.18, y + 0.12); s.put(s.pull(q, 0.40), "5a0f38"); s.put(s.more(s.fill("M%f %fL%f %fL%f %fZ" % (x - 0.88, y + 0.06, x - 0.04, y + 0.06, x - 0.46, y + 0.62)), 0.06), "5a0f38"); s.put(s.pull(q, 0.25), "ff4a93"); s.put(s.fill("M%f %fL%f %fL%f %fZ" % (x - 0.80, y + 0.10, x - 0.12, y + 0.10, x - 0.46, y + 0.54)), "ff4a93")
    p = s.write(f["sign"], "titan", X0 + 0.55, 3.64, 1.27, 0.48, "left", 34, 0.7); s.drop(s.body(p, 0.05), 0.05, 0.06, "5a0f38"); s.put(s.body(p, 0.05), "5a0f38"); s.put(s.body(p), "ffffff"); wrapped(s, X0 + 2.42, 3.67, X1 - 0.42, 4.12); s.put(s.body(s.write(f["shop"], "titan", X0 + 2.60, 3.76, X1 - X0 - 3.20, 0.275, "mid", 40, 0.85)), "c81862"); foot(s, f, X0 + 0.55, X1 - 0.05, "3a5a00", "5a0f38", "d6ff3f"); return [("otto", cx, cy, z, True, DOWN)]


ALL = {"otto": otto, "ciaran": ciaran, "dax": dax, "roland": roland, "turtle": turtle, "ottobot": ottobot, "all": everybody, "home": homeward}
