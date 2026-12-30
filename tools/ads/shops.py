"""What the six friends have over, beside and in front of the doors of their shops in New Nibbling. All of it comes out of the same drawers as their advertisements (campaigns.py), so that one knows a shop again that one has only seen from the car.
front: the sign over the door, 12 wide and 3 high; whoever keeps the shop stands sawn out of plywood at one end of it.
hang: the round sign on an iron arm, 3.4 wide and 3 high, the same from both sides; the face stands in front of it, and is sawn out as well.
poster: what sticks beside the door, 2 wide and 3 high.
A name may become some letters longer or shorter: every line makes itself fit."""
import json
import numpy as np
import pen
from campaigns import *

UP = 0.36                      # where the letters of a front begin
MORE, TOP = 260, 640           # as tools/ads/friends.py leaves room round them
FACE = {"otto": (560, 402), "ciaran": (562, 405), "dax": (640, 372), "roland": (472, 352), "turtle": (508, 392), "ottobot": (632, 372)}


def rim(s, c, o=0.0, wide=0.05, r=0.10): return s.put(s.pull(pen.path(pen.rrect(o, o, s.W - 2 * o, s.H - 2 * o, r), 60), wide), c)


# ---- over the door --------------------------------------------------------------------------------------------------------
def front_otto(s, f, b):
    s.a[:] = s.fade("ff5aa0", "e8206f", 0.2, 0, 0.7, 1.0); s.put(s.rays(10.2, 1.1, 18, 4), "ff86ba", 0.42); s.put(s.dots(step(3, 9, np.hypot(s.X - 10.2, s.Y - 1.1)) * 0.40, 0.105), "c40f5a", 0.5); s.light(s.disc(10.2, 1.1, 2.6, 1.8), 0.34)
    candy(s, 0.66, 2.30, 0.62, 20, "ffd23a"); candy(s, 7.62, 0.98, 0.62, -24, "7fe3ff")
    slime(s, s.fill(curtain(-0.3, s.W + 0.3, 0.17, [(0.40, 0.11, 1.42), (0.86, 0.06, 0.62), (7.10, 0.06, 0.46), (7.95, 0.10, 2.05), (8.38, 0.06, 1.05), (11.72, 0.11, 1.50)])))
    n = lines(f["sign"]); otto_name(s, n, 1.05, UP + 0.06, 6.15, 1.36 if len(n) == 1 else 0.64, 4.1, 0.0); wrapped(s, 1.92, 2.14, 6.42, 2.66); s.put(s.body(s.write(f["shop"], "titan", 2.12, 2.255, 4.10, 0.30, "mid", 40, 0.85)), "c81862")
    return [("otto", 10.28, 0.62, 0.00330, False, 3.0)]


def front_ciaran(s, f, b):
    s.a[:] = s.fade("7a3bd6", "2f1068", 0.7, 0.0, 0.1, 1.0); s.put(s.rays(10.0, 1.4, 22, 3), "9a5bf0", 0.42); s.light(s.disc(10.0, 1.2, 2.6, 1.9), 0.30); r = np.random.default_rng(12)
    for o, w in ((0.13, 0.045), (0.215, 0.016)): rim(s, s.fade("ffe08a", "d9921a", 0, 0, 1, 1, "ffc93c"), o, w, 0.24)
    for i in range(46): star(s, r.uniform(0.5, 8.6), r.uniform(0.38, 2.6), r.uniform(0.035, 0.11), ("ffffff", "ffe08a", "d3adff")[i % 3], 0.75)
    n = lines(f["sign"]); ciaran_name(s, n, 0.95, 7.85, UP + 0.02, 1.32 if len(n) == 1 else 0.62, 0.16); ribbon(s, 1.75, 2.13, 7.05, 2.63, f["shop"], ("ffc93c", "ffeaa0", "c07a10"), "3a1173", "alfa")
    return [("ciaran", 10.18, 1.18, 0.00300, False, 3.0)]


def front_dax(s, f, b):
    s.a[:] = s.fade("0a1a70", "1f66ff", 0.5, 0.0, 0.5, 1.0, "1238c4"); r = np.random.default_rng(8); g = 0.25
    s.light((((s.X % g) < 0.018) | ((s.Y % g) < 0.018)).astype(np.float32) * step(0.9, 3.0, s.Y), 0.24)
    for i in range(50): x, y = r.uniform(3.6, s.W - 0.3), r.uniform(0.15, 2.8); u = r.choice([0.03, 0.045]); s.put(s.fill([(np.array([(x - u, y - u), (x + u, y - u), (x + u, y + u), (x - u, y + u)]), True)]), ("ffffff", "ffe45a", "8fd0ff")[i % 3], 0.9)
    for x, y, u, c, i in ((11.05, 0.55, 0.070, "5affa0", 0), (4.35, 0.62, 0.066, "ff7ad0", 2)): m = s.fill(pixels(MONSTER[i].split(), x, y, u)); s.put(s.more(m, 0.035), "060f45"); s.put(m, c)
    n = lines(f["sign"]); dax_name(s, n, 4.30, 11.55, UP, 1.46 if len(n) == 1 else 0.62); x0, y0, w = 5.02, 2.14, 5.80; s.thing(pen.rrect(x0, y0 + 0.05, w, 0.54, 0.27), "8c0f1c", "8c0f1c", "5e0812", 0.045, "060f45", 0, 0); s.thing(pen.rrect(x0, y0 - 0.03, w, 0.52, 0.26), "ff2f3c", "ff8a78", "c0101f", 0.0, "060f45", 0.014, 0.06)
    s.put(s.body(s.write(f["shop"], "bungee", x0 + 0.3, y0 + 0.075, w - 0.6, 0.31, "mid", 40, 0.85)), "ffffff"); return [("dax", 1.92, 0.42, 0.00335, True, 3.0)]


def front_roland(s, f, b):
    s.a[:] = rgb("fff3df"); s.put(s.rays(10.0, 1.2, 20, 0), "ffe2c0", 0.75); s.put(s.dots(step(1.0, 6.0, np.hypot(s.X - 10.0, s.Y - 1.2)) * 0.18, 0.10), "f0b48a", 0.45); d = s.disc(10.05, 1.42, 1.86); s.put(d, "e42a2c"); s.put(s.disc(10.05, 1.42, 1.86) - s.disc(10.05, 1.42, 1.74), "ffffff")
    for x in (0.0,): m = s.fill(pen.rrect(x - 0.1, -0.1, 0.56, s.H + 0.2, 0.02)); s.put(s.more(m, 0.035), "141d44"); stripes(s, m, x - 0.1, 0.56, long=1.3)
    n = lines(f["sign"]); roland_name(s, n, 0.95, 7.55, UP + 0.12, 1.24 if len(n) == 1 else 0.58); x0, y0, w = 1.55, 2.13, 5.40; s.put(s.fill(pen.path(pen.rrect(x0, y0, w, 0.52, 0.02), 60)), "1c2a55")
    for x in (x0, x0 + w - 0.42): stripes(s, s.fill(pen.rrect(x, y0, 0.42, 0.52, 0.02)), x, 0.42, ("e42a2c", "fff8ee"), 1.0, 0.42, False)
    s.put(s.body(s.write(f["shop"], "alfa", x0 + 0.55, y0 + 0.11, w - 1.10, 0.30, "mid", 50, 0.85)), "fff8ee"); return [("roland", 10.05, 0.52, 0.00310, False, 3.0)]


def front_turtle(s, f, b):
    s.a[:] = s.fade("ffd766", "ff8f1f", 0.5, 0.0, 0.5, 1.0, "ffb52e"); s.put(s.rays(2.0, 2.6, 24, 2), "ffe9a0", 0.55); s.put(s.disc(2.0, 2.6, 2.2), "fff0b8", 0.75); s.put(s.dots(step(1.5, 9, np.hypot(s.X - 2.0, s.Y - 2.6)) * 0.36, 0.105), "f0760c", 0.5); r = np.random.default_rng(15); x = -0.4
    while x < s.W: w = r.uniform(0.9, 1.7); h = r.uniform(0.26, 0.5); s.put(s.fill("M%f 3.2V2.72L%f %fL%f 2.72V3.2Z" % (x, x + w / 2, 2.72 - h, x + w)), "b04e16"); s.put(s.pull("M%f 2.72L%f %fL%f 2.72" % (x, x + w / 2, 2.72 - h, x + w), 0.05), "e08a3c"); x += w + 0.02
    n = lines(f["sign"], 16); turtle_name(s, n, 4.55, 11.55, UP + 0.16, 1.14 if len(n) == 1 else 0.70); x0, x1, y0 = 5.25, 10.85, 2.10; s.thing("M%f %fL%f %fL%f %fL%f %fV%fH%fV%fZ" % (x0 - 0.26, y0 + 0.13, x0 + 0.04, y0 - 0.10, x1 - 0.04, y0 - 0.10, x1 + 0.26, y0 + 0.13, y0 + 0.56, x0 - 0.26, y0 + 0.13), "7a3410", "b0602a", "4a1c06", 0.04, "3a1404", 0.012, 0.05)
    s.put(s.pull("M%f %fL%f %fL%f %fL%f %f" % (x0 - 0.26, y0 + 0.13, x0 + 0.04, y0 - 0.10, x1 - 0.04, y0 - 0.10, x1 + 0.26, y0 + 0.13), 0.06), "ffe9b8"); s.put(s.body(s.write(f["shop"], "titan", x0 + 0.10, y0 + 0.17, x1 - x0 - 0.20, 0.30, "mid", 40, 0.85)), "fff2d2"); return [("turtle", 1.72, 0.92, 0.00300, False, 3.0)]


def front_ottobot(s, f, b):
    s.a[:] = s.fade("0aa7bd", "046a80", 0.1, 0.0, 0.9, 1.0); g = noise(s.w, s.h, 21, s.w / 3.0, 5, (0.05, 1.0)); s.a *= (1 + 0.05 * g)[..., None]; s.light(s.disc(2.1, 1.1, 2.6, 1.8), 0.25)
    for x in (4.0, 8.0): s.put(s.pull("M%f -1V6" % x, 0.028), "033f4e"); s.light(s.pull("M%f -1V6" % (x + 0.026), 0.014), 0.45)
    m = (s.Y > s.H - 0.20).astype(np.float32); s.put(m, np.where((((s.X + s.Y) / 0.36) % 1.0 < 0.5)[..., None], rgb("c8f51e"), rgb("0a2830"))); s.dark((np.abs(s.Y - s.H + 0.20) < 0.018).astype(np.float32), 0.8)
    for x in np.arange(0.2, s.W, 0.4): screw(s, x, 0.15, 0.036, "7fc4d0")
    n = lines(f["sign"]); ottobot_name(s, n, 4.40, 11.55, UP + 0.06, 1.34 if len(n) == 1 else 0.62); x0, y0, w = 5.05, 2.07, 5.85; s.thing(pen.rrect(x0, y0, w, 0.52, 0.07), "0a2830", "1c4a56", "03141a", 0.03, "c8f51e", 0, 0.04); s.put(s.body(s.write(f["shop"], "blackops", x0 + 0.22, y0 + 0.11, w - 0.44, 0.30, "mid", 50, 0.85)), "c8f51e")
    for x in (x0 + 0.12, x0 + w - 0.12): screw(s, x, y0 + 0.26, 0.04)
    return [("ottobot", 2.10, 0.44, 0.00335, True, 3.0)]


# ---- on the arm -----------------------------------------------------------------------------------------------------------
HANG = {"otto": (1.74, 1.20, 0.00262, "titan", "ffffff", "5a0f38"), "ciaran": (1.80, 1.34, 0.00245, "rye", "ffd45a", "1c0742"), "dax": (1.60, 1.12, 0.00285, "bungee", "ffe23a", "060f45"), "roland": (1.68, 1.10, 0.00268, "alfa", "fff8ee", "1c2a55"), "turtle": (1.56, 1.36, 0.00252, "shrikhand", "ffeec4", "6a2a0a"), "ottobot": (1.70, 1.14, 0.00258, "blackops", "c8f51e", "02222c")}
PLATE = (0.04, 2.14, 3.32, 0.62, 0.12)          # the plate with the name: x, y, wide, high, how round its corners are. FriendFronts saws the sign out as a disc with this plate across it
def hang(who):
    def paint(s, f, b):
        """The brand, a ring round it, and a plate across the foot with the name on it. Behind the plate the wood of the face ends."""
        x, y, z, hand, ink, dark = HANG[who]; c, e = 1.7, 1.5; far = np.hypot(s.X - c, s.Y - e); s.a[:] = rgb(b["ground"]); s.put(s.rays(c, 1.3, 18, 4), "ffffff", 0.20); s.put(s.dots(step(0.5, 1.5, far) * 0.42, 0.10), b["deep"], 0.7); s.light(s.disc(c, 1.2, 1.3, 1.0), 0.25)
        s.put(1 - s.disc(c, e, 1.36), "fff8ea"); s.put(s.disc(c, e, 1.385) - s.disc(c, e, 1.345), dark); s.put(1 - s.disc(c, e, 1.465), dark); x0, y0, w, h, r = PLATE; box = lambda o: s.fill(pen.path(pen.rrect(x0 - o, y0 - o, w + 2 * o, h + 2 * o, r + o), 60))
        s.dark(s.soft(s.move(box(0.02), 0.0, 0.05), 0.05) * s.disc(c, e, 1.5), 0.5); s.put(box(0.0), dark); m = s.put(box(-0.035), "fff8ea"); m = s.put(box(-0.085), s.fade(b["deep"], dark, 0, 0.70, 0, 0.95)); s.up += m * -0.01
        s.put(s.body(s.write(f["sign"], hand, x0 + 0.20, y0 + 0.145, w - 0.40, h - 0.29, "mid", 40, 0.70), 0.0), ink); return [(who, x, y, z, False, y0 + 0.03)]
    return paint


# ---- beside the door ------------------------------------------------------------------------------------------------------
def friend(s, who, x, y, z, low=99.0, flip=False):
    """The friend as they were drawn, laid down on the paper."""
    a = load(ART + "friends/%s.webp" % who); a = place(a, s.w, s.h, (x * s.k, y * s.k), z * s.k / 2.0, 0.0, ((FACE[who][0] + MORE) * 2, (FACE[who][1] + TOP) * 2), flip); m = a[..., 3] * (s.Y < low); s.dark(s.soft(s.move(m, 0.05, 0.06), 0.05) * (s.Y < low), 0.45, "1a0a12"); s.put(np.clip(s.more(m, 0.028), 0, 1) * (s.Y < low), "fff8ea"); s.put(m, a[..., :3])


POSTER = {"otto": (1.10, 1.02, 0.00170, False), "ciaran": (1.08, 1.30, 0.00134, False), "dax": (1.00, 1.00, 0.00192, True), "roland": (1.00, 1.00, 0.00172, False), "turtle": (0.80, 1.18, 0.00165, False), "ottobot": (0.98, 1.02, 0.00164, True)}
def poster(who):
    def paint(s, f, b):
        x, y, z, flip = POSTER[who]; _, _, _, hand, ink, dark = HANG[who]; s.a[:] = rgb(b["paper"]); g = s.fill("M0.09 0.09H1.91V2.02H0.09Z"); s.put(g, b["ground"]); s.put(g * s.rays(x, y, 20, 3), "ffffff", 0.22); s.put(g * s.dots(step(0.5, 1.9, np.hypot(s.X - x, s.Y - y)) * 0.45, 0.055), b["deep"], 0.7); friend(s, who, x, y, z, 2.02, flip)
        s.put(s.fill("M0.09 1.93H1.91V2.02H0.09Z"), dark); u, v = f["poster"]; s.put(s.body(s.write(u, "luckiest", 0.14, 2.13, 1.72, 0.22, "mid", 40, 0.78)), dark); s.put(s.body(s.write(v, "luckiest", 0.14, 2.41, 1.72, 0.17, "mid", 40, 0.78)), b["deep"])
        s.put(s.fill("M0.09 2.655H1.91V2.91H0.09Z"), dark); s.put(s.body(s.write(f["sign"], hand, 0.17, 2.705, 0.80, 0.155, "left", 40, 0.62)), ink); s.put(s.body(s.write(f["shop"], "bebas", 1.02, 2.72, 0.82, 0.125, "right", 60, 0.62)), "fff8ea"); return []
    return paint


# ---- and one that has nothing to do with any of them ------------------------------------------------------------------------
TABS, GONE = 7, (1, 2, 5)      # strips to tear off below it, and those that somebody has taken along


def holiday(s, f, b):
    """The travel poster of the Unplace, 2 wide and 2.9 high. In 0.25.0 it hung on two of the big boards; now there is one left, of paper, in an alley. The view is out of the game itself."""
    s.a[:] = rgb("f6ecd8"); x0, x1, y0, y1 = 0.08, 1.92, 0.08, 1.96; m = s.fill("M%f %fH%fV%fH%fZ" % (x0, y0, x1, y1, x0)); im = load(ROOT + "/tools/signs_art/unplace_poster.webp")[..., :3]; X = 1000.0; per = (2400.0 - X) / (x1 - x0); top = y1 - im.shape[0] / per
    v = np.maximum((s.Y - top) * per, 0); pic = sample(im, np.clip(X + (s.X - x0) * per, 0, im.shape[1] - 1), np.clip(v, 0, im.shape[0] - 1)); sky = sample(np.repeat(blur(im[:24].mean(0, keepdims=True).repeat(8, 0), 90)[:1], 4, 0), np.clip(X + (s.X - x0) * per, 0, im.shape[1] - 1), np.full_like(s.X, 1.0)); t = step(top + 0.16, top - 0.02, s.Y)[..., None]; pic = pic * (1 - t) + sky * t
    pic = mix(pic, rgb("8d7fb4"), (0.75 * step(top + 0.1, y0, s.Y))[..., None]); s.put(m, np.clip(pic * np.float32([1.0, 1.05, 1.16]), 0, 1) ** 0.92)
    for q, hand, x, y, w, h, k in (("THE", "shrikhand", 0.24, 0.215, 0.6, 0.17, 0.045), ("UNPLACE", "shrikhand", 0.20, 0.435, 1.60, 0.40, 0.055)): p = s.write(q, hand, x, y, w, h, "left", 30, 0.7); s.put(s.body(p, k), "fff6dc"); s.put(s.body(p), "43194f")
    # what it costs, and how to get there
    s.put(s.fill("M%f %fH%fV2.50H%fZ" % (x0, y1, x1, x0)), "5b3566"); p = s.write("LEAVE YOUR SENSE", "bebas", 0.74, 2.045, 1.08, 0.125, "left", 60, 0.8); s.put(s.body(p), "fff0c8"); p = s.write("OF DIRECTION AT HOME.", "bebas", 0.74, 2.205, 1.08, 0.105, "left", 60, 0.8); s.put(s.body(p), "fff0c8"); p = s.write("Departures: somewhere in the woods.", "bebas", 0.17, 2.385, 1.66, 0.075, "left", 60, 0.9); s.put(s.body(p), "f0c3c6")
    for o, c in ((0.018, "43194f"), (0.0, "ffd98f")): s.put(s.fill(pen.burst(0.42 + o, 1.985 + o, 0.325, 18, 0.86)), c)
    for q, y, h, c in (("0 DAYS", 1.80, 0.105, "c9202e"), ("0 NIGHTS", 1.935, 0.105, "c9202e"), ("ALL INCLUSIVE", 2.08, 0.062, "5b3566")): s.put(s.body(s.write(q, "bebas", 0.18, y, 0.48, h, "mid", 50, 0.8)), c)
    # to take along
    s.dark(s.pull("M-1 2.52H3", 0.006), 0.35); w = s.W / TABS
    for i in range(TABS):
        if i: s.dark(s.pull("M%f 2.52V3" % (i * w), 0.007), 0.8)
        if i not in GONE: s.put(s.body(pen.moved(s.write("THE WOODS", "bebas", -0.15, -0.055, 0.30, 0.11, "mid", 40, 0.9, note=False), 1.0, ((i + 0.5) * w * s.k, 2.715 * s.k), 90.0)), "43194f")
    # it has been there for a while: the sun has been at it, and somebody at the corner and at the strips
    sun = (0.10 + 0.10 * step(0.2, 1.9, s.X))[..., None]; s.a[:] = s.a * (1 - sun) + rgb("f2e6d2") * sun; r = np.random.default_rng(12); jag = 0.012 * noise(s.w, s.h, 5, s.w / 14, 3) + 0.006 * noise(s.w, s.h, 6, s.w / 60, 2); cut = np.ones_like(s.X)
    for i in GONE: cut *= 1 - ((s.X > i * w) & (s.X < (i + 1) * w) & (s.Y > 2.545 + 0.02 * np.sin(s.X * 23 + i) + jag * 1.6)).astype(np.float32)
    d = (s.X - (s.W - 0.40)) * 0.80 + (0.33 - s.Y) * 0.72 + jag * 2.2; torn = (d > 0.165).astype(np.float32); cut *= 1 - torn; white = (d > 0.135).astype(np.float32) * (1 - torn)
    for i in GONE: white = np.maximum(white, ((s.X > i * w) & (s.X < (i + 1) * w) & (s.Y > 2.525 + 0.02 * np.sin(s.X * 23 + i) + jag)).astype(np.float32))
    s.put(white, "fbf6ec"); s.cut = s.soft(cut, 0.0015); s.up += 0.004 * noise(s.w, s.h, 8, s.w / 2.2, 3) - 0.006 * np.exp(-((s.Y - 1.42 - 0.01 * noise(s.w, s.h, 9, s.w / 3, 2)) / 0.012) ** 2) - 0.005 * np.exp(-((s.X - 1.02) / 0.012) ** 2); s.dark(np.exp(-((s.Y - 1.42) / 0.008) ** 2), 0.10); s.dark(np.exp(-((s.X - 1.02) / 0.008) ** 2), 0.08); return []


FRONT = {"otto": front_otto, "ciaran": front_ciaran, "dax": front_dax, "roland": front_roland, "turtle": front_turtle, "ottobot": front_ottobot}
