"""One round badge for each of the six friends, for the map and for the windows of the jobs: assets/signs/badge_<id>.webp, 256 x 256, round, nothing behind it.
Hair and caps reach over the ring, but not over its edge.
  <Blender's python> tools/ads/badges.py [folder of the illustrations]       then import once"""
import json, sys
from ink import *

N = 1024; C = N / 2
FACES = {      # which illustration, and the middle and the reach of the face in it
    "otto": ("otto-sprite", 560, 402, 398), "ciaran": ("ciaran", 562, 405, 402), "dax": ("dax", 640, 372, 338), "roland": ("roland", 472, 352, 346), "turtle": ("billys-turtle", 508, 392, 346), "ottobot": ("otto-bot", 632, 372, 402)}
OFF = {        # what does not belong into a badge: points of the illustration
    "dax": [(0, 0), (292, 0), (318, 380), (330, 520), (420, 570), (420, 640), (380, 660), (380, 1536), (0, 1536)], "roland": [(0, 460), (170, 460), (178, 640), (300, 700), (300, 1536), (0, 1536)],
    "ciaran": [(0, 0), (140, 0), (156, 440), (200, 556), (120, 580), (0, 580)], "turtle": [(1145, 300), (858, 330), (846, 470), (800, 600), (760, 640), (1145, 900)], "ottobot": [(0, 0), (205, 300), (240, 560), (300, 620), (420, 640), (470, 730), (400, 900), (0, 900)]}


def badge(who, folder):
    b = json.load(open(HERE + "/brands.json"))[who]; f, x, y, r = FACES[who]; a = load(folder + "/" + f + ".png"); a[..., 3] = np.clip(a[..., 3] * 255 / 249, 0, 1)
    if who in OFF: a[..., 3] *= 1.0 - poly(a.shape[1], a.shape[0], OFF[who], 2)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); dx = xx + 0.5 - C; dy = yy + 0.5 - C; far = np.hypot(dx, dy); disc = lambda q: np.clip(q * C - far + 0.5, 0, 1); rays = 0.5 + 0.5 * np.clip(np.sin(np.arctan2(dy, dx) * 9.0) * far * 0.12, -1, 1)
    ground = mix(rgb(b["ground"]), rgb(b["deep"]), (0.34 * rays * step(0.1, 0.7, far / C) + 0.32 * step(0.45, 0.95, far / C + dy / C * 0.35))[..., None])
    face = place(a, N, N, (C, C + 10), C * 0.885 / r, 0, (x, y)); face[..., 3] *= disc(mix(0.862, 0.945, step(0.02, -0.40, dy / C)))      # over the ring above, behind it below
    dark = rgb("1a1220"); sheet = tint(disc(0.992), dark); sheet = over(sheet, tint(disc(0.945), rgb("fff6e6"))); sheet = over(sheet, tint(disc(0.874), dark)); sheet = over(sheet, np.concatenate([ground, disc(0.858)[..., None]], 2).astype(np.float32))
    shade = blur(face[..., 3], 16); shade = np.roll(shade, 20, 0) * disc(0.858) * 0.42; sheet = over(sheet, tint(shade, rgb(b["deep"]) * 0.45)); sheet = over(sheet, face)
    sheet[..., :3] = np.where((far < 0.858 * C)[..., None], sheet[..., :3] * (1 - 0.30 * step(0.72, 0.87, far / C) * step(-0.2, 0.9, dy / C))[..., None], sheet[..., :3]); return resize(sheet, 256, 256)


if __name__ == "__main__":
    for who in FACES: save(OUT + "badge_%s.webp" % who, badge(who, sys.argv[1] if len(sys.argv) > 1 else ART + "friends"), 95)
