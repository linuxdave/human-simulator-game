"""Things painted in the manner of the friends' own illustrations: a dark line around everything, light from the upper left, a bright edge beside the line, a soft shade at the lower right."""
import numpy as np
import pen
from ink import *

INK = "10060a"


class Sheet:
    """A sheet of paper for one thing: drawn in points around (0, 0), `k` dots to the point, `reach` = (left, top, right, bottom) in points."""
    def __init__(s, reach, k=2.0, turn=0.0, flip=False):
        t = np.deg2rad(turn); c = np.array([(x * np.cos(t) - y * np.sin(t), x * np.sin(t) + y * np.cos(t)) for x in (reach[0], reach[2]) for y in (reach[1], reach[3])]); reach = (*np.floor(c.min(0)), *np.ceil(c.max(0)))      # room for the thing as it lies, turned
        s.reach = reach; s.k = k; s.turn = turn; s.flip = flip; s.w = round((reach[2] - reach[0]) * k); s.h = round((reach[3] - reach[1]) * k); s.a = np.zeros((s.h, s.w, 4), np.float32); s.yy, s.xx = np.mgrid[0:s.h, 0:s.w].astype(np.float32); s.X = (s.xx + 0.5) / k + reach[0]; s.Y = (s.yy + 0.5) / k + reach[1]
    def path(s, d): p = pen.path(d, 3.0) if isinstance(d, str) else d; p = pen.moved(p, 1.0, (0, 0), s.turn, (0, 0), s.flip); return pen.moved(p, s.k, (-s.reach[0] * s.k, -s.reach[1] * s.k))
    def fill(s, d, rule="all"): return pen.fill(s.w, s.h, s.path(d), rule)
    def stroke(s, d, wide, taper=None): return pen.stroke(s.w, s.h, s.path(d), wide * s.k, taper)
    def put(s, mask, colour, k=1.0): s.a = over(s.a, tint(mask, colour), k)
    def line(s, d, wide, colour=INK, within=None, taper=None): m = s.stroke(d, wide, taper); s.put(m if within is None else m * within, colour)

    def thing(s, m, base, light, dark, line=10.0, rim=3.4, deep=15.0, ink=INK, shine=0.95, gap=1.6):
        """m: a mask or a path. The whole of one thing, with its line, its shades and its bright edge. -> its mask, to draw on."""
        if not isinstance(m, np.ndarray): m = s.fill(m)
        k = s.k; ys, xs = np.nonzero(m > 0.02)
        if not len(ys): return m
        if line: s.put(grow(m, line * k), ink)
        x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max(); t = np.clip(((s.xx - x0) / max(1, x1 - x0) + (s.yy - y0) / max(1, y1 - y0)) / 2, 0, 1); b, l, d = (np.array(rgb(c)) for c in (base, light, dark))
        c = l + (b - l) * step(0.02, 0.55, t)[..., None]; c = c + (d - c) * (0.55 * step(0.55, 1.05, t))[..., None]
        if deep: q = m * np.clip(1 - blur(shift(m, -deep * k * 0.8, -deep * k * 0.8), 1.6 * k), 0, 1); c = c + (d - c) * (step(0.25, 0.75, q) * 0.8)[..., None]
        if rim: q = m * np.clip(shift(m, gap * k, gap * k), 0, 1) * np.clip(1 - shift(m, (gap + rim) * k, (gap + rim) * k), 0, 1); c = c + (np.array(rgb("fffdf6")) - c) * (q * shine)[..., None]
        s.a = over(s.a, np.dstack([c.astype(np.float32), m])); return m

    def shine(s, d, k=0.95, within=None): m = s.fill(d); s.put(m if within is None else m * within, "ffffff", k)


# ---- what they hold: everything upright, its middle (where the fist is) at 0, 0 ---------------------------------------------
def joystick(turn=0.0, k=2.0):
    """Torn out of the machine, wires and all. The game goes on."""
    s = Sheet((-330, -400, 330, 420), k, turn); E = lambda x, y, rx, ry: pen.ring(x, y, rx, ry)
    for d, c in (("M-70 235C-92 300 -20 300 -58 372", "ffd91f"), ("M6 240C30 300 -26 318 14 386", "ff4b3e"), ("M78 232C70 292 136 290 104 356", "46d160")): s.line(d, 27, INK); s.line(d, 13, c); s.line(d.replace("M", "M"), 3.4, "ffffff", s.stroke(d, 8) * shift(s.stroke(d, 13), -3 * k, 0))
    s.line("M-58 366L-60 384M14 380L16 398M104 350L100 368", 20, INK); s.line("M-58 366L-60 384M14 380L16 398M104 350L100 368", 7, "d58a3a")
    m = s.thing("M-150 196L150 196L143 252Q141 266 126 266L-126 266Q-141 266 -143 252Z", "ffcf1c", "ffe978", "d98a06", 11); s.put(m * s.fill("M-160 222H160V240H-160Z"), "0d1a4a"); s.put(m * s.fill("M-160 222H160V225H-160Z"), "4260c8")
    m = s.thing("M-112 132L112 132Q121 132 125 140L156 190Q161 203 146 204L-146 204Q-161 203 -156 190L-125 140Q-121 132 -112 132Z", "243a9c", "5f86ff", "101d5e", 11)
    for x, y, c, l, d in ((-104, 178, "ff3b34", "ff9a86", "a30f18"), (100, 180, "39d15c", "a8ffb0", "0f7f33"), (72, 151, "ffe03a", "fff6a8", "c98a06")): s.thing(E(x, y + 7, 25, 12), d, d, d, 6, 0, 0); s.thing(E(x, y - 3, 25, 12), c, l, d, 4, 2.4, 5)
    s.thing(E(-6, 164, 58, 18), "22263a", "59607c", "0c0e18", 8, 2.6, 7)
    m = s.thing("M-22 -120H22V160Q0 174 -22 160Z", "c3cede", "ffffff", "76849c", 10, 0, 0); s.put(m * s.fill("M7 -130H16V170H7Z"), "7d8ba4"); s.put(m * s.fill("M-15 -130H-7V170H-15Z"), "ffffff")
    m = s.thing(E(0, -196, 92, 92), "ee2531", "ff6a55", "8c0a1c", 11, 0, 0); s.put(m * blur(s.fill(E(0, -196, 92, 92)) - s.fill(E(-22, -222, 92, 92)), 5 * k).clip(0, 1), "6d0616", 0.75); q = m * (s.fill(E(0, -196, 84, 84)) - s.fill(E(-9, -207, 84, 84))).clip(0, 1); s.put(blur(q, 1.2 * k), "ff8a70", 0.55)
    s.shine(pen.moved(pen.path(E(0, 0, 32, 17), 3), 1, (-34, -238), -36)); s.shine(E(-66, -196, 7, 11)); return s


def comb(turn=0.0, k=2.0, colour=("3f8df2", "a9dcff", "1747a8")):
    s = Sheet((-240, -470, 240, 240), k, turn); n = 10; body = "M-20 -72L-24 150Q-24 176 0 176Q24 176 24 150L22 -72Z" + pen.rrect(-8, -323, 38, 269, 17); teeth = "".join(pen.rrect(-84 if 0 < i < n - 1 else -92, -317 + i * 27.0, 96, 15 if 0 < i < n - 1 else 20, 7) for i in range(n))
    m = np.maximum(s.fill(body), s.fill(teeth)); hole = s.fill(pen.ring(0, 146, 9)); m = m * (1 - hole); s.put(grow(m, 10 * k), INK); s.thing(m, *colour, 0, 2.8, 9); s.line("M20 -300V-90", 4.5, colour[2], m); s.line("M-2 -306V-66", 3.4, colour[2], m * 0.8); return s


def clippers(turn=0.0, k=2.0):
    """They hum. BZZZ."""
    s = Sheet((-330, -400, 330, 470), k, turn); cord = "M4 176C6 236 74 238 70 296C66 352 -44 330 -40 392C-38 420 -10 430 10 428"; s.line(cord, 30, INK); s.line(cord, 14, "27366e"); s.line(cord, 4, "7c93e6", s.stroke(cord, 9) * shift(s.stroke(cord, 14), -3 * k, -2 * k))
    s.thing("M-22 150H28L20 206Q3 214 -14 206Z", "27366e", "6d86e0", "121b40", 9); s.line("M-18 170H24M-16 186H22", 5, "121b40")
    m = s.thing("M-74 -196C-78 -120 -58 -40 -56 40C-55 90 -50 134 -40 156Q0 172 42 156C52 134 56 90 58 40C60 -40 80 -120 76 -196Z", "eef2f8", "ffffff", "9aa8bf", 11, 0, 17); s.put(m * s.fill("M-80 -120C-40 -104 40 -104 80 -120V-92C40 -76 -40 -76 -80 -92Z"), "e42a2c"); s.put(m * s.fill("M-80 -120C-40 -104 40 -104 80 -120V-113C40 -97 -40 -97 -80 -113Z"), "ff8a78"); s.line("M-80 -120C-40 -104 40 -104 80 -120M-80 -92C-40 -76 40 -76 80 -92", 4.5, INK, m)
    s.line("M-58 -186C-61 -150 -56 -120 -52 -108", 7, "ffffff", m); s.thing(pen.rrect(-17, -160, 36, 30, 14), "e42a2c", "ff9a86", "8f0f18", 5, 2.2, 5)
    m = s.thing("M-86 -246H88L80 -196H-78Z", "aebbd0", "f4f8ff", "66758f", 11, 2.6, 8); s.line("M-80 -220H82", 4.5, "5b6a86", m); s.thing(pen.ring(-46, -208, 6) + pen.ring(48, -208, 6), "5b6a86", "8b9ab6", "3a465e", 0, 0, 0)
    t = s.fill("".join("M%f -238L%f -286Q%f -292 %f -286L%f -238Z" % (x - 8.5, x - 6, x, x + 6, x + 8.5) for x in np.linspace(-76, 78, 8))); s.thing(t, "e3eaf4", "ffffff", "8c9bb4", 8, 2.0, 4); return s


def bun(turn=0.0, k=2.0):
    """Baked by somebody who carries his house on his back, and it shows."""
    s = Sheet((-250, -230, 250, 190), k, turn); dome = "M-168 26C-186 -86 -98 -150 0 -150C98 -150 186 -86 168 26C166 74 96 96 0 96C-96 96 -166 74 -168 26Z"; m = s.thing(dome, "e6962f", "ffd37a", "9c4c10", 11, 0, 0); low = s.fill("M-190 34C-110 76 110 76 190 34V120H-190Z"); s.put(m * low, "ffe9b8"); s.put(m * s.fill("M-190 34C-110 76 110 76 190 34V46C110 90 -110 90 -190 46Z"), "c97a22", 0.75)
    top = m * (1 - low); s.put(top * np.clip(blur(1 - s.fill("M-190 34C-200 -100 -110 -168 -6 -168C80 -168 140 -110 132 14C60 60 -90 60 -190 34Z"), 12 * k), 0, 1), "8a3d0c", 0.55)
    cuts = "M-46 -74L38 -78L74 -14L16 34L-62 18Z M-46 -74L-86 -122 M38 -78L70 -128 M74 -14L164 -16 M16 34L22 70 M-62 18L-150 24"; q = s.stroke(cuts, 17) * top; s.put(shift(q, 2 * k, 3 * k) * top, "8a3d0c", 0.8); s.put(q, "fff0c4"); s.put(s.stroke(cuts, 6) * top, "ffe09a")
    r = np.random.default_rng(5)
    for x, y, a in ((-104, -54, 20), (-84, -96, 50), (-10, -112, 10), (0, -40, 70), (26, -10, 30), (-34, -8, 110), (98, -56, 40), (106, -96, 80), (112, 14, 15), (-112, -8, 60), (62, 22, 80), (-6, 6, 130), (-34, -44, 35), (-100, 24, 0)):
        d = pen.moved(pen.path("M0 -10C8 -4 8 8 0 11C-8 8 -8 -4 0 -10Z", 4), 1.0, (x, y), a); q = s.fill(d) * top; s.put(shift(q, 2 * k, 3 * k) * top, "7a340a", 0.7); s.put(q, "fff8dd")
    s.shine(pen.moved(pen.path(pen.ring(0, 0, 44, 13), 3), 1, (-70, -118), -30), 0.85, top); s.shine(pen.ring(-132, -58, 7, 14), 0.8, top); return s


def lollipop(turn=0.0, k=2.0, colours=("ff2f86", "fff6ea", "a9e21c", "fff6ea"), long=330.0):
    s = Sheet((-190, -long - 160, 190, 220), k, turn); y = -long; m = s.thing("M-13 %f H13 V170 Q0 180 -13 170Z" % y, "fff6ea", "ffffff", "c9b6a4", 10, 0, 6); t = np.deg2rad(turn); c = (y * -np.sin(t), y * np.cos(t)); d = s.path(pen.ring(0, y, 128)); m = pen.fill(s.w, s.h, d); s.put(grow(m, 11 * k), INK); r = np.hypot(s.X - c[0], s.Y - c[1]) / 128.0; a = np.arctan2(s.Y - c[1], s.X - c[0]) / (2 * np.pi)
    n = len(colours); f = ((a * 2 + r * 1.35) % 1.0) * n; i = np.floor(f).astype(int) % n; col = np.array([rgb(q) for q in colours], np.float32); e = np.minimum(f % 1.0, 1 - f % 1.0) * 2 * np.pi * np.maximum(r, 0.05) * 128 * k / (2 * n); near = (np.round(f).astype(int)) % n; w = np.clip(0.5 + e / 1.6, 0.5, 1)[..., None]; other = col[np.where(f % 1.0 < 0.5, (i - 1) % n, (i + 1) % n)]; c3 = col[i] * w + other * (1 - w); s.a = over(s.a, np.dstack([c3.astype(np.float32), m]))
    s.put(m * np.exp(-((e / (2.2 * k)) ** 2)) * step(0.05, 0.2, r), "7a0a3c", 0.55); q = m * np.clip(1 - blur(shift(m, -20 * k, -20 * k), 6 * k), 0, 1); s.put(q, "7a0a3c", 0.45); s.put(m * (1 - shift(m, 5.5 * k, 5.5 * k)).clip(0, 1) * shift(m, 2 * k, 2 * k), "ffffff", 0.9)
    for x, y, rx, ry, a in ((-52, -66, 40, 15, -40), (-98, -14, 8, 12, 10)): s.put(pen.fill(s.w, s.h, pen.moved(pen.path(pen.ring(0, 0, rx, ry), 3), k, ((c[0] + x - s.reach[0]) * k, (c[1] + y - s.reach[1]) * k), a)), "ffffff", 0.92)
    return s


def spanner(turn=0.0, k=2.0, long=300.0):
    s = Sheet((-190, -long - 170, 190, 330), k, turn); head = s.fill(pen.ring(0, -long, 92, 88)); slot = s.fill(pen.moved(pen.path("M-36 -140V-18Q-36 16 0 16Q36 16 36 -18V-140Z", 3), 1.0, (0, -long), 14)); ring = s.fill(pen.ring(0, 226, 58)); hole = s.fill(pen.moved(pen.path("M0 -31L27 -15.5V15.5L0 31L-27 15.5V-15.5Z"), 1.0, (0, 226), 8)); grip = s.fill("M-25 %fL-21 200H21L25 %fZ" % (-long + 60, -long + 60)); m = np.maximum(np.maximum(head, grip), ring) * (1 - slot) * (1 - hole)
    s.put(grow(m, 11 * k), INK); s.thing(m, "ccd8e6", "ffffff", "71819a", 0, 3.6, 13); s.line("M-7 %fV170M7 %fV170" % (-long + 104, -long + 104), 5, "8a9ab2", m); s.line("M-4 %fV170" % (-long + 104), 2.4, "ffffff", m); return s


# ---- what they wear: 0, 0 is where it sits on the head ----------------------------------------------------------------------
def tophat(turn=0.0, k=2.0):
    """There is something in it."""
    s = Sheet((-300, -640, 330, 90), k, turn); E = pen.ring
    s.thing(E(0, -300, 142, 30), "1a0b30", "2c1650", "0c0418", 11, 0, 0)
    lid = pen.moved(pen.path(E(0, 0, 138, 30), 3), 1, (232, -386), 74); s.line("M150 -300L196 -318", 26, INK); s.thing(lid, "38205f", "8a6bd0", "1a0b30", 11, 3, 8); s.line("M150 -300L198 -320", 9, "ffc93c")
    m = s.thing("M-70 -330C-122 -420 -124 -560 -78 -592C-34 -580 -22 -440 -30 -330Z", "f4eee8", "ffffff", "b9a9b4", 10, 0, 14); s.put(m * s.fill("M-68 -350C-100 -430 -102 -530 -78 -560C-54 -540 -46 -430 -46 -350Z"), "ff9dbb")
    m = s.thing("M26 -330C14 -430 20 -520 58 -548C100 -560 158 -520 176 -452C140 -470 116 -470 104 -462C100 -420 92 -370 84 -330Z", "f4eee8", "ffffff", "b9a9b4", 10, 0, 14); s.line("M60 -540C92 -520 104 -490 104 -462", 7, INK, m); s.put(m * s.fill("M44 -350C38 -430 40 -490 60 -512C82 -490 86 -430 70 -350Z"), "ff9dbb")
    m = s.thing(E(0, -312, 104, 92), "f4eee8", "ffffff", "b9a9b4", 11, 0, 16)
    for x in (-40, 40): s.thing(E(x, -338, 27, 34), "ffffff", "ffffff", "d8d0dc", 7, 0, 0); s.put(s.fill(E(x + 7, -332, 15, 20)), INK); s.put(s.fill(E(x + 1, -342, 6, 7)), "ffffff")
    s.put(s.fill("M-13 -300H13L0 -286Z"), "ff6f9c")
    crown = "M-142 -300C-146 -302 -142 -292 -140 -280L-122 0H122L140 -280C142 -292 146 -302 142 -300C120 -262 -120 -262 -142 -300Z"; m = s.thing(crown, "38205f", "7a5cc4", "160828", 11, 0, 20); s.put(m * s.fill("M-160 -84C-80 -58 80 -58 160 -84V-10C80 16 -80 16 -160 -10Z"), "ffc93c"); s.put(m * s.fill("M-160 -84C-80 -58 80 -58 160 -84V-70C80 -44 -80 -44 -160 -70Z"), "ffeaa0"); s.line("M-160 -84C-80 -58 80 -58 160 -84M-160 -10C-80 16 80 16 160 -10", 6, INK, m); s.line("M-112 -262L-100 -96", 11, "b7a0f0", m)
    for x in (-66, 62): s.thing("M%f -300C%f -316 %f -316 %f -300V-262C%f -244 %f -244 %f -262Z" % (x - 25, x - 25, x + 25, x + 25, x + 25, x - 25, x - 25), "f4eee8", "ffffff", "b9a9b4", 8, 0, 7); s.line("M%f -250V-266M%f -250V-266" % (x - 8, x + 9), 4.5, INK)
    s.thing("M-226 -26C-238 -44 -210 -50 -196 -34C-120 20 120 20 196 -34C210 -50 238 -44 226 -26C190 52 -190 52 -226 -26Z", "38205f", "8a6bd0", "160828", 11, 3.6, 12); return s


def toque(turn=0.0, k=2.0):
    """What a baker wears, flour included."""
    s = Sheet((-240, -330, 240, 70), k, turn); m = s.thing("M-104 -92C-190 -92 -206 -196 -132 -214C-122 -286 -30 -300 0 -262C34 -304 126 -284 134 -212C206 -194 190 -92 104 -92Z", "fbf7f0", "ffffff", "c3b7b4", 11, 0, 20); s.line("M-62 -112C-70 -150 -66 -178 -48 -200M8 -112C4 -160 10 -200 6 -226M72 -112C82 -150 76 -180 60 -200", 7, "b9aaa8", m, (0.4, 1, 0.2))
    m = s.thing("M-108 -108C-60 -92 60 -92 108 -108L98 6C60 24 -60 24 -98 6Z", "fbf7f0", "ffffff", "c3b7b4", 11, 3.2, 14); s.line("M-104 -22C-60 -6 60 -6 101 -22", 6, "d9cdc8", m); return s
