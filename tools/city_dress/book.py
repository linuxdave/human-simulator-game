"""The picture book of the city: a page for every photographed thing, and pages that anything may use. Photographs by Poly Haven and ambientCG (CC0); the rest is painted here.
What is cut out along its edge (leaves, petals, fringes) has a small book of its own.
Blender -b --factory-startup -P tools/city_dress/book.py -- <folders with surfaces>"""
import json, math, os, struct, subprocess, sys, zlib
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(1, os.path.join(HERE, '..', 'landfill'))
from kit import *
from items import bumps, grain, ss
from things import ITEMS, MADE, THINGS

N, ACROSS, DOWN = 512, 16, 16
LEAF_ACROSS, LEAF_DOWN = 8, 6
CUT = 1000          # pages from here on are in the book of leaves
OUT = os.path.join(ROOT, 'assets', 'city_dress')
# page: (surface, brought to this brightness or None, how much of its colour is taken out so that a thing can bring its own, how much of its contrast stays)
PHOTOS = {
    'planks_worn': ('weathered_plank_siding', 0.60, 0.75, 1.0), 'planks_paint': ('wood_peeling_paint_weathered', 0.62, 0.55, 1.0), 'planks_rough': ('green_rough_planks', 0.60, 1.0, 1.0), 'planks_dark': ('black_painted_planks', 0.30, 0.9, 1.0), 'planks_blue': ('blue_painted_planks', 0.62, 1.0, 1.0), 'floor_old': ('old_wooden_floor_01', None, 0.0, 1.0), 'floor_worn': ('wood_floor_worn', None, 0.0, 1.0), 'parquet': ('herringbone_parquet', None, 0.0, 1.0), 'parquet_b': ('diagonal_parquet', None, 0.0, 1.0),
    'gingham': ('gingham_check', None, 0.0, 1.0), 'velvet': ('velour_velvet', 0.62, 1.0, 1.0), 'knit': ('knitted_fleece', 0.66, 1.0, 1.0), 'linen': ('rough_linen', 0.80, 1.0, 1.0), 'jacquard': ('quatrefoil_jacquard_fabric', 0.60, 0.4, 1.0), 'hessian': ('hessian_230', None, 0.0, 1.0),
    'mosaic': ('old_mosaic_floor', None, 0.0, 1.0), 'marble_mosaic': ('marble_mosaic_tiles', None, 0.0, 1.0), 'check': ('checkered_pavement_tiles', 0.46, 0.0, 1.0), 'terracotta': ('terracotta_floor_tiles', 0.46, 0.0, 1.0), 'terrazzo': ('terrazzo_tiles', None, 0.0, 1.0), 'tiles_long': ('long_white_tiles', 0.80, 0.8, 1.0), 'tiles_wall': ('square_tiled_wall', 0.74, 0.9, 1.0), 'tiles_round': ('rounded_square_tiled_wall', 0.74, 0.9, 1.0),
    'brick_red': ('red_brick_03', 0.42, 0.0, 1.0), 'brick_dark': ('dark_brick_wall', 0.34, 0.0, 1.0), 'brick_white': ('white_bricks', None, 0.0, 1.0), 'brick_yellow': ('yellow_bricks', None, 0.0, 1.0), 'brick_old': ('red_brick_plaster_patch_02', 0.45, 0.0, 1.0), 'brick_painted': ('painted_worn_brick', 0.66, 0.9, 1.0), 'plaster_brick': ('plaster_brick_01', None, 0.0, 1.0), 'plaster_moss': ('worn_mossy_plasterwall', None, 0.0, 1.0), 'plaster_worn': ('red_plaster_weathered', 0.62, 1.0, 1.0), 'plaster_wall': ('painted_plaster_wall', 0.70, 1.0, 1.0),
    'sandstone': ('large_sandstone_blocks_01', 0.60, 0.0, 1.0), 'stone_white': ('white_sandstone_bricks_03', None, 0.0, 1.0), 'granite': ('granite_tile_03', 0.52, 0.0, 1.0), 'cobble': ('cobblestone_floor_08', None, 0.0, 1.0), 'roof_clay': ('clay_roof_tiles_02', 0.44, 0.0, 1.0), 'roof_slate': ('roof_slates_03', None, 0.0, 1.0), 'bitumen': ('bitumen', None, 0.0, 1.0), 'iron_corr': ('corrugated_iron_03', 0.62, 0.9, 1.0), 'iron_worn': ('worn_corrugated_iron', None, 0.0, 1.0), 'shutter_rust': ('rusted_shutter', None, 0.0, 1.0),
    'rust': ('rust_coarse_01', 0.32, 0.0, 1.0), 'concrete': ('concrete_wall_008', 0.62, 0.4, 1.0), 'plate': ('metal_plate_02', 0.60, 0.7, 1.0), 'grate': ('metal_grate_rusty', None, 0.0, 1.0), 'earth': ('brown_mud_03', None, 0.0, 1.0), 'gravel': ('gravel_road', None, 0.0, 1.0), 'sand': ('gravelly_sand', None, 0.0, 1.0),
}
PAINTED = ['plain', 'paint', 'iron', 'brass', 'chrome', 'cloth', 'canvas', 'newspaper', 'cardboard', 'cheese', 'wax', 'sausage', 'scales', 'ice', 'choc', 'cabbage', 'pumpkin', 'melon_in', 'melon_out', 'dough', 'straw', 'moss', 'candy', 'sprinkles', 'poop', 'fur', 'feather', 'glow', 'glow_white', 'glass', 'water', 'rope', 'wicker', 'leather', 'marble', 'gold', 'bark', 'grass', 'stars', 'notes']
MORE = ['rug', 'spines', 'solar', 'louvre', 'tarp', 'keys', 'slats', 'sleeves', 'crumpled', 'confetti', 'honeycomb', 'stripes']          # painted here as well, but later: they come after the photographs
GENERAL = PAINTED + list(PHOTOS) + MORE
LEAF_PAINTED = ['petals', 'tulip', 'fronds', 'fringe', 'splats', 'grass_blades', 'net', 'leaf_fall']


def pic(path):
    import OpenImageIO as oiio
    b = oiio.ImageBuf(path); a = b.get_pixels(oiio.FLOAT); return a if a.shape[2] != 1 else np.repeat(a, 3, 2)


def small(a, n=N):
    h, w = a.shape[:2]; q = max(n, 2 ** int(math.floor(math.log2(min(h, w)))))
    if (h, w) != (q, q):          # not square: drawn anew on a square one, each point the mean of its four neighbours
        y, x = (np.arange(q) + 0.5) * h / q - 0.5, (np.arange(q) + 0.5) * w / q - 0.5; y0, x0 = np.floor(y).astype(int), np.floor(x).astype(int); fy, fx = (y - y0)[:, None, None], (x - x0)[None, :, None]; Y0, Y1, X0, X1 = np.clip(y0, 0, h - 1), np.clip(y0 + 1, 0, h - 1), np.clip(x0, 0, w - 1), np.clip(x0 + 1, 0, w - 1); a = (a[Y0][:, X0] * (1 - fx) + a[Y0][:, X1] * fx) * (1 - fy) + (a[Y1][:, X0] * (1 - fx) + a[Y1][:, X1] * fx) * fy
    while a.shape[0] > n: a = (a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]) / 4
    if a.shape[0] < n: k = n // a.shape[0]; a = np.kron(a, np.ones((k, k, 1)))
    return a


def photo(folders, name, bright, grey, keep):
    d = next(os.path.join(f, name) for f in folders if os.path.isdir(os.path.join(f, name))); f = lambda k: small(pic(os.path.join(d, next(q for q in sorted(os.listdir(d)) if q.startswith(k)))))[..., :3]; c, n, a = f('color'), f('normal'), f('arm'); c = c * (0.4 + 0.6 * a[..., :1]); l = c.mean(2, keepdims=True); c = c * (1 - grey) + l * grey
    if bright is not None: m = c.mean(); c = (m + (c - m) * keep) * bright / m
    return np.clip(c, 0, 1), n, a[..., 1], a[..., 2]


def paint(name):
    """Colour, relief, roughness, metal."""
    S = N; y, x = np.mgrid[0:S, 0:S] / S; n1, n2, n3 = grain(4, 1, 5, S), grain(9, 2, 5, S), grain(40, 3, 3, S); one = np.ones((S, S)); rgb = lambda *c: np.ones((S, S, 3)) * np.array(c); mix = lambda a, b, t: a * (1 - t[..., None]) + b * t[..., None]; col, nor, ro, me = rgb(0.9, 0.9, 0.9), bumps(n3, 0.2), one * 0.6, one * 0.0; dice = np.random.default_rng(sum(map(ord, name)))
    if name == 'plain': col = rgb(0.92, 0.92, 0.92) * (0.95 + 0.08 * n1)[..., None]; ro = 0.50 + 0.15 * n2
    elif name == 'paint': scr = ss(0.70, 0.74, grain(60, 9, 2, S) * 0.5 + n2 * 0.5); drip = ss(0.62, 0.9, grain(30, 17, 2, S)[:1].repeat(S, 0) * 0.7 + n1 * 0.4); col = rgb(0.88, 0.88, 0.88) * (0.93 + 0.14 * n1)[..., None]; col = mix(col, rgb(0.60, 0.55, 0.48), drip * 0.28); col = mix(col, rgb(0.36, 0.27, 0.20), scr * 0.9); nor = bumps(n3 * 0.3 - scr * 0.7, 1.4); ro = 0.40 + 0.25 * n2 + 0.3 * scr
    elif name == 'iron': r = ss(0.60, 0.74, n2 * 0.7 + n3 * 0.3); col = mix(rgb(0.60, 0.60, 0.60) * (0.85 + 0.25 * n1)[..., None], rgb(0.42, 0.25, 0.14), r * 0.75); nor = bumps(n3 * 0.9 + n2, 1.2); ro = 0.42 + 0.35 * r + 0.1 * n3; me = 0.35 * (1 - r)
    elif name in ('brass', 'gold', 'chrome'): c = {'brass': (0.83, 0.62, 0.30), 'gold': (0.98, 0.74, 0.28), 'chrome': (0.88, 0.89, 0.90)}[name]; t = ss(0.45, 0.85, n1 * 0.6 + n2 * 0.4) * (0.7 if name == 'brass' else 0.2); col = mix(rgb(*c), rgb(*c) * np.array([0.42, 0.40, 0.42]), t); nor = bumps(n2 * 1.2 + n3 * 0.2, 0.8); ro = 0.16 + 0.34 * t + 0.08 * n3; me = one * 0.95
    elif name in ('cloth', 'canvas'): w = 0.5 + 0.25 * np.sin(x * S * math.pi / 2) + 0.25 * np.sin(y * S * math.pi / 2); d = ss(0.55, 0.9, n1 * 0.6 + n2 * 0.4); col = rgb(0.93, 0.92, 0.90) * (0.88 + 0.12 * w)[..., None]; col = mix(col, rgb(0.62, 0.55, 0.45), d * (0.35 if name == 'cloth' else 0.6)); nor = bumps(grain(5, 21, 3, S) * 6 + w * 0.35, 1.0); ro = one * 0.93
    elif name == 'newspaper' or name == 'cardboard' or name == 'poop':
        import items; items.TILE = S; return items.paint(name, '')
    elif name in ('cheese', 'dough'):
        col = rgb(0.96, 0.76, 0.30) if name == 'cheese' else rgb(0.86, 0.62, 0.34); h = np.zeros((S, S))
        for i in range(30 if name == 'cheese' else 0): u, v = dice.random(2); r = 0.018 + 0.05 * dice.random() ** 2; dx = (x - u + 0.5) % 1 - 0.5; dy = (y - v + 0.5) % 1 - 0.5; h = np.maximum(h, ss(1.0, 0.72, np.hypot(dx, dy) / r))
        col = mix(col * (0.92 + 0.14 * n1)[..., None], rgb(0.72, 0.47, 0.12), h * 0.75); col = mix(col, rgb(0.55, 0.30, 0.10), ss(0.5, 0.85, n2) * (0.0 if name == 'cheese' else 0.8)); nor = bumps(-h * 5 + n2, 1.5); ro = 0.42 + 0.2 * n2
    elif name == 'wax': col = rgb(0.92, 0.92, 0.92) * (0.9 + 0.16 * n1)[..., None]; nor = bumps(n2 * 1.5, 0.8); ro = 0.20 + 0.18 * n2
    elif name == 'sausage': col = mix(rgb(0.56, 0.20, 0.13), rgb(0.80, 0.42, 0.28), ss(0.45, 0.75, n2)); col = mix(col, rgb(0.92, 0.80, 0.70), ss(0.72, 0.78, n3) * 0.8); nor = bumps(n2 * 2, 1.0); ro = 0.26 + 0.2 * n1
    elif name == 'scales':
        r = 26; row = np.floor(y * r); u = (x * r * 0.5 + 0.5 * (row % 2)) % 1 - 0.5; v = (y * r) % 1; d = np.hypot(u * 2, v); e = ss(0.80, 1.0, d); back = ss(0.15, 0.75, (0.5 - np.abs(y - 0.5)) * 2); col = mix(rgb(0.80, 0.84, 0.88), rgb(0.42, 0.50, 0.56), e * 0.8) * (0.85 + 0.3 * n1)[..., None]; nor = bumps(-e * 1.6 + v * 0.8, 1.6); ro = 0.20 + 0.2 * e; me = one * 0.35
    elif name == 'ice': f = np.abs(grain(14, 5, 4, S) - 0.5) * 2; f2 = np.abs(grain(28, 6, 3, S) - 0.5) * 2; col = mix(rgb(0.72, 0.84, 0.92), rgb(0.97, 0.99, 1.0), ss(0.05, 0.35, f)); nor = bumps(f * 4 + f2 * 3, 2.2); ro = 0.08 + 0.18 * f2
    elif name == 'choc': gx, gy = np.abs((x * 6) % 1 - 0.5), np.abs((y * 6) % 1 - 0.5); g = ss(0.40, 0.48, np.maximum(gx, gy)); col = rgb(0.30, 0.155, 0.085) * (0.9 + 0.25 * n1)[..., None]; nor = bumps(-g * 2.6 + n2 * 0.5, 1.8); ro = 0.28 + 0.2 * n2
    elif name == 'cabbage': a = np.abs(((x * 5 + 0.6 * np.sin(y * 6.28)) % 1) - 0.5); v = ss(0.10, 0.02, a) * 0.8; fine = np.abs(grain(16, 8, 3, S) - 0.5) * 2; col = mix(rgb(0.36, 0.58, 0.20), rgb(0.74, 0.86, 0.52), v); col = mix(col, rgb(0.62, 0.78, 0.38), ss(0.12, 0.0, fine) * 0.6) * (0.85 + 0.25 * n1)[..., None]; nor = bumps(fine * 3 + v * 2, 1.8); ro = 0.45 + 0.2 * n2
    elif name == 'pumpkin': st = 0.5 + 0.5 * np.cos(x * 2 * math.pi * 10); col = mix(rgb(0.80, 0.34, 0.05), rgb(0.96, 0.56, 0.12), st) * (0.88 + 0.2 * n1)[..., None]; nor = bumps(st * 5 + n2, 1.4); ro = 0.34 + 0.2 * n2
    elif name == 'melon_in':
        col = rgb(0.90, 0.20, 0.17) * (0.9 + 0.2 * n1)[..., None]
        for i in range(46): u, v = dice.random(2); a = dice.random() * 6.28; dx = (x - u + 0.5) % 1 - 0.5; dy = (y - v + 0.5) % 1 - 0.5; X = dx * math.cos(a) + dy * math.sin(a); Y = -dx * math.sin(a) + dy * math.cos(a); col = mix(col, rgb(0.06, 0.03, 0.02), ss(1.1, 0.9, (X / 0.013) ** 2 + (Y / 0.007) ** 2))
        nor = bumps(n3 * 1.2 + n2, 1.2); ro = 0.25 + 0.2 * n3
    elif name == 'melon_out': st = np.sin(x * 2 * math.pi * 9 + 2.4 * np.sin(y * 18 + 5 * n1)); col = mix(rgb(0.16, 0.36, 0.10), rgb(0.55, 0.72, 0.30), ss(-0.25, 0.5, st)) * (0.85 + 0.25 * n2)[..., None]; ro = 0.28 + 0.1 * n2
    elif name in ('straw', 'grass', 'fur', 'feather'):
        h = np.zeros((S, S)); shade = np.zeros((S, S)); c0, c1 = {'straw': ((0.90, 0.72, 0.34), (0.52, 0.36, 0.14)), 'grass': ((0.40, 0.58, 0.18), (0.13, 0.24, 0.06)), 'fur': ((0.92, 0.92, 0.92), (0.45, 0.45, 0.45)), 'feather': ((0.95, 0.95, 0.95), (0.62, 0.62, 0.62))}[name]; k = {'straw': 420, 'grass': 520, 'fur': 900, 'feather': 200}[name]
        for i in range(k):
            u, v = dice.random(2); a = dice.random() * (3.14 if name in ('straw',) else 0.9) + (0 if name == 'straw' else 1.1); l = 0.05 + 0.10 * dice.random(); w = {'straw': 0.0045, 'grass': 0.006, 'fur': 0.004, 'feather': 0.022}[name]; q = int((l + w) * S) + 2; cx, cy = int(u * S), int(v * S); jj, ii = np.mgrid[-q:q + 1, -q:q + 1]; dx, dy = ii / S, jj / S; X = dx * math.cos(a) + dy * math.sin(a); Y = -dx * math.sin(a) + dy * math.cos(a); t = np.clip(1 - np.abs(Y) / w, 0, 1) * (np.abs(X) < l); yy, xx = (cy + jj) % S, (cx + ii) % S; z = t * (0.4 + 0.6 * i / k); m = z > h[yy, xx]; h[yy, xx] = np.where(m, z, h[yy, xx]); shade[yy, xx] = np.where(m, 0.25 + 0.75 * dice.random(), shade[yy, xx])
        col = mix(rgb(*c1), rgb(*c0), shade * (0.35 + 0.65 * ss(0.0, 0.6, h))); nor = bumps(h * 2.2, 1.6); ro = one * 0.9
    elif name == 'moss': f = grain(26, 31, 4, S); col = mix(rgb(0.13, 0.20, 0.06), rgb(0.42, 0.52, 0.16), ss(0.35, 0.7, f)); nor = bumps(f * 7, 1.8); ro = one * 0.96
    elif name == 'candy': st = ((x + y) * 6 % 1) < 0.5; col = mix(rgb(0.97, 0.95, 0.93), rgb(0.86, 0.10, 0.14), st * 1.0); ro = 0.16 + 0.1 * n2
    elif name == 'sprinkles':
        col = rgb(0.96, 0.62, 0.74) * (0.94 + 0.1 * n1)[..., None]; h = np.zeros((S, S)); tone = [(0.95, 0.85, 0.20), (0.25, 0.55, 0.92), (0.98, 0.98, 0.98), (0.35, 0.75, 0.35), (0.90, 0.20, 0.20)]
        for i in range(120): u, v = dice.random(2); a = dice.random() * 3.14; dx = (x - u + 0.5) % 1 - 0.5; dy = (y - v + 0.5) % 1 - 0.5; X = dx * math.cos(a) + dy * math.sin(a); Y = -dx * math.sin(a) + dy * math.cos(a); t = ss(1.1, 0.8, np.hypot(np.maximum(np.abs(X) - 0.016, 0), Y) / 0.007); col = mix(col, rgb(*tone[i % 5]), t); h = np.maximum(h, t)
        nor = bumps(h * 2.5 + n2, 1.4); ro = 0.22 + 0.15 * n2
    elif name in ('glow', 'glow_white'): col = rgb(1.0, 0.80, 0.50) if name == 'glow' else rgb(0.96, 0.96, 0.96); ro = one * 0.4
    elif name == 'glass': col = rgb(0.16, 0.20, 0.22) * (0.85 + 0.3 * n1)[..., None]; nor = np.dstack([one * 0.5, one * 0.5, one]); ro = one * 0.05
    elif name == 'water': f = grain(9, 51, 4, S); col = mix(rgb(0.10, 0.30, 0.38), rgb(0.20, 0.46, 0.52), ss(0.4, 0.7, f)); nor = bumps(f * 4, 1.0); ro = one * 0.05
    elif name == 'rope': st = ((x * 2 + y * 12) % 1); r = np.sin(st * math.pi); col = mix(rgb(0.36, 0.26, 0.15), rgb(0.76, 0.62, 0.42), r) * (0.85 + 0.3 * n3)[..., None]; nor = bumps(r * 2.4 + n3, 1.6); ro = one * 0.95
    elif name == 'wicker': a = np.floor(x * 16) + np.floor(y * 16); u, v = (x * 16) % 1, (y * 16) % 1; h = np.where(a % 2 == 0, np.sin(v * math.pi) * (0.7 + 0.3 * np.sin(u * math.pi)), np.sin(u * math.pi) * (0.7 + 0.3 * np.sin(v * math.pi))); col = mix(rgb(0.30, 0.19, 0.10), rgb(0.76, 0.56, 0.32), h) * (0.85 + 0.3 * n2)[..., None]; nor = bumps(h * 3.0, 1.8); ro = one * 0.8
    elif name == 'leather': f = np.abs(grain(34, 61, 3, S) - 0.5) * 2; col = rgb(0.78, 0.78, 0.78) * (0.75 + 0.35 * n1)[..., None]; nor = bumps(ss(0.0, 0.25, f) * 1.6, 1.5); ro = 0.42 + 0.2 * n2
    elif name == 'marble': f = np.abs(grain(5, 71, 6, S) - 0.5) * 2; col = mix(rgb(0.62, 0.61, 0.60), rgb(0.95, 0.94, 0.92), ss(0.0, 0.16, f)); ro = 0.22 + 0.15 * n1; nor = bumps(n3, 0.15)
    elif name == 'bark': f = grain(12, 81, 5, S); st = np.abs(((x * 9 + 1.6 * grain(6, 82, 3, S)) % 1) - 0.5) * 2; col = mix(rgb(0.16, 0.11, 0.075), rgb(0.42, 0.33, 0.25), ss(0.2, 0.9, st * 0.7 + f * 0.4)); nor = bumps(st * 5 + f * 4, 1.8); ro = one * 0.95
    elif name == 'stars':
        col = rgb(0.10, 0.12, 0.34) * (0.9 + 0.2 * n1)[..., None]
        for i in range(26): u, v = dice.random(2); r = 0.02 + 0.03 * dice.random(); dx = (x - u + 0.5) % 1 - 0.5; dy = (y - v + 0.5) % 1 - 0.5; a = np.arctan2(dy, dx) + dice.random() * 6; q = np.hypot(dx, dy) / (r * (0.62 + 0.38 * np.cos(5 * a))); col = mix(col, rgb(0.98, 0.80, 0.24), ss(1.05, 0.9, q))
        ro = one * 0.8
    elif name == 'notes': col = rgb(0.96, 0.95, 0.90)
    if name == 'notes':
        for j in range(4):
            for q in range(5): col = mix(col, rgb(0.15, 0.15, 0.2), ss(0.0022, 0.001, np.abs(y - (0.08 + j * 0.25 + q * 0.024))))
        for i in range(44): u = dice.random(); v = 0.08 + dice.integers(0, 4) * 0.25 + dice.integers(-1, 6) * 0.012; col = mix(col, rgb(0.08, 0.08, 0.12), ss(1.1, 0.9, ((x - u) / 0.013) ** 2 + ((y - v) / 0.009) ** 2)); col = mix(col, rgb(0.08, 0.08, 0.12), ((np.abs(x - u - 0.011) < 0.002) & (y < v) & (y > v - 0.07)) * 1.0)
    return np.clip(col, 0, 1), nor, np.clip(ro, 0.04, 1), np.clip(me, 0, 1)


def more(name):
    """Colour, relief, roughness, metal: what the streets wanted besides."""
    S = N; y, x = np.mgrid[0:S, 0:S] / S; n1, n2, n3 = grain(4, 1, 5, S), grain(9, 2, 5, S), grain(40, 3, 3, S); one = np.ones((S, S)); rgb = lambda *c: np.ones((S, S, 3)) * np.array(c); mix = lambda a, b, t: a * (1 - t[..., None]) + b * t[..., None]; dice = np.random.default_rng(sum(map(ord, name))); ro, me = one * 0.9, one * 0.0
    RED, NAVY, CREAM_, OCHRE = (0.46, 0.09, 0.08), (0.09, 0.12, 0.26), (0.84, 0.76, 0.58), (0.74, 0.50, 0.17)
    if name == 'rug':          # with a border, a field of lozenges and a star in the middle
        u, v = np.abs(x - 0.5), np.abs(y - 0.5); e = 0.5 - np.maximum(u, v); col = rgb(*RED); loz = np.abs(((x * 9) % 1) - 0.5) + np.abs(((y * 9) % 1) - 0.5); col = mix(col, rgb(*NAVY), ss(0.33, 0.30, loz)); col = mix(col, rgb(*OCHRE), ss(0.15, 0.12, loz)); d = u + v; star = np.minimum(np.maximum(u, v) * 1.25, d); col = mix(col, rgb(*NAVY), ss(0.27, 0.262, star)); col = mix(col, rgb(*CREAM_), ss(0.225, 0.218, star)); col = mix(col, rgb(*RED), ss(0.205, 0.198, star)); col = mix(col, rgb(*OCHRE), ss(0.10, 0.094, star)); col = mix(col, rgb(*NAVY), ss(0.055, 0.05, star))
        t = np.where(u > v, y, x); band = np.abs(((t * 14) % 1) - 0.5); col = np.where((e < 0.115)[..., None], np.array(NAVY), col); col = np.where(((e < 0.105) & (e > 0.035) & (band + np.abs(e - 0.07) * 9 < 0.42))[..., None], np.array(CREAM_), col); col = np.where(((e < 0.105) & (e > 0.035) & (band + np.abs(e - 0.07) * 9 < 0.24))[..., None], np.array(RED), col); col = np.where(((np.abs(e - 0.118) < 0.006) | (np.abs(e - 0.030) < 0.006))[..., None], np.array(OCHRE), col); col = np.where((e < 0.014)[..., None], np.array(CREAM_), col)
        w = 0.5 + 0.5 * np.sin(x * S * math.pi / 2) * np.sin(y * S * math.pi / 2); col = col * (0.80 + 0.12 * w + 0.22 * n2)[..., None]; col = mix(col, rgb(0.5, 0.44, 0.36), ss(0.62, 0.9, n1) * 0.35); return np.clip(col, 0, 1), bumps(w * 0.6 + n3 * 0.6, 0.9), one * 0.97, me
    if name in ('spines', 'sleeves'):          # two rows of backs of books; or records
        col = rgb(0.06, 0.045, 0.035); h = one * 0.0
        for row in range(2):
            q = 0.0
            while q < 0.995:
                w = dice.uniform(0.018, 0.048) if name == 'spines' else dice.uniform(0.007, 0.011); tall = dice.uniform(0.34, 0.455) if name == 'spines' else 0.44; tone = np.array([(0.42, 0.10, 0.09), (0.12, 0.20, 0.36), (0.14, 0.30, 0.18), (0.62, 0.48, 0.24), (0.24, 0.15, 0.10), (0.78, 0.72, 0.58), (0.45, 0.24, 0.42), (0.16, 0.40, 0.42), (0.80, 0.42, 0.14)][int(dice.integers(9))]) * dice.uniform(0.8, 1.2); y1 = 0.49 + row * 0.5; m = (x >= q) & (x < q + w - 0.0015) & (y > y1 - tall) & (y < y1); r = (x - q - w / 2) / (w / 2); col = np.where(m[..., None], tone * (1.05 - 0.35 * r ** 2)[..., None], col); h = np.where(m, 1 - r ** 2, h)
                if name == 'spines':
                    for f in (0.12, 0.20, 0.78): col = np.where((m & (np.abs(y - (y1 - tall * (1 - f))) < 0.004))[..., None], np.array([0.78, 0.60, 0.26]), col)
                    if w > 0.028: col = np.where((m & (np.abs(y - (y1 - tall * 0.60)) < 0.045) & (np.abs(r) < 0.45) & ((y * 90) % 1 < 0.55))[..., None], np.array([0.86, 0.76, 0.52]), col)
                q += w
        return np.clip(col * (0.85 + 0.25 * n2)[..., None], 0, 1), bumps(h * 3, 1.2), one * 0.62, me
    if name == 'solar': u, v = (x * 6) % 1, (y * 6) % 1; g = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)); col = mix(rgb(0.02, 0.045, 0.15), rgb(0.05, 0.11, 0.30), n1); fine = np.abs(((x * 24) % 1) - 0.5) > 0.47; col = np.where(fine[..., None], col * 1.9 + 0.05, col); col = np.where((g < 0.03)[..., None], np.array([0.62, 0.65, 0.68]), col); return col, bumps(ss(0.0, 0.05, g), 0.4), 0.12 + 0.25 * ss(0.5, 0.9, n2), one * 0.2
    if name == 'louvre': t = (y * 12) % 1; col = rgb(0.62, 0.62, 0.62) * (0.32 + 0.75 * ss(0.0, 0.85, t))[..., None]; col = mix(col, rgb(0.34, 0.24, 0.16), ss(0.58, 0.85, n2 * 0.7 + n3 * 0.3) * 0.7); return col, bumps(ss(0, 1, t) * 7, 1.6), 0.45 + 0.3 * n2, one * 0.3
    if name == 'tarp': f = np.abs(grain(3, 31, 4, S) - 0.5) + 0.5 * np.abs(grain(7, 32, 4, S) - 0.5); fold = ss(0.10, 0.0, f); w = (((x * 64) % 1 < 0.5) ^ ((y * 64) % 1 < 0.5)) * 1.0; col = rgb(0.80, 0.80, 0.80) * (0.86 + 0.10 * w + 0.12 * fold)[..., None]; return col, bumps(f * 14, 1.6), 0.42 + 0.2 * n2, me
    if name == 'keys':          # two octaves; the player sits below
        q = x * 14; k = np.floor(q).astype(int); f = q - k; col = rgb(0.94, 0.92, 0.86) * (1 - 0.7 * ss(0.045, 0.02, np.minimum(f, 1 - f)))[..., None]; h = ss(0.0, 0.06, np.minimum(f, 1 - f))
        for b in range(14):
            if b % 7 in (0, 1, 3, 4, 5): m = (np.abs(q - (b + 1)) < 0.29) & (y < 0.62); col = np.where(m[..., None], np.array([0.04, 0.04, 0.045]) + 0.10 * ss(0.06, 0.0, np.abs(q - (b + 0.86)))[..., None], col); h = np.where(m, 2.4, h)
        return np.clip(col, 0, 1), bumps(h * 2, 1.0), one * 0.22, me
    if name == 'slats': f = grain(3, 41, 5, S); ring = 0.5 + 0.5 * np.sin((y * 26 + 2.6 * grain(2, 42, 3, S) + 0.5 * f) * 2 * math.pi); fib = grain(90, 43, 2, S)[:, :1].repeat(S, 1) * 0.6 + n3 * 0.4; col = rgb(0.74, 0.70, 0.64) * (0.74 + 0.20 * ring + 0.26 * fib)[..., None]; col = mix(col, rgb(0.42, 0.38, 0.34), ss(0.64, 0.9, n2) * 0.45); return np.clip(col, 0, 1), bumps(ring * 1.2 + fib * 2.5, 0.8), 0.62 + 0.25 * n2, me
    if name == 'crumpled': f = np.abs(grain(5, 51, 4, S) - 0.5) * 2; g = np.abs(grain(9, 52, 4, S) - 0.5) * 2; return rgb(0.90, 0.90, 0.90) * (0.78 + 0.28 * np.minimum(f, g) + 0.1 * n2)[..., None], bumps((np.minimum(f, g)) * 16, 2.2), one * 0.45, me
    if name == 'confetti':
        col = rgb(0.93, 0.91, 0.86)
        for i in range(330): u, v = dice.random(2); a = dice.random() * math.pi; dx = (x - u + 0.5) % 1 - 0.5; dy = (y - v + 0.5) % 1 - 0.5; p, q = dx * math.cos(a) + dy * math.sin(a), -dx * math.sin(a) + dy * math.cos(a); col = np.where(((np.abs(p) < 0.013) & (np.abs(q) < 0.007))[..., None], np.array([(0.85, 0.18, 0.14), (0.95, 0.72, 0.14), (0.16, 0.52, 0.60), (0.24, 0.58, 0.28), (0.86, 0.42, 0.60)][i % 5]), col)
        return col, bumps(n3, 0.3), one * 0.8, me
    if name == 'honeycomb':
        a, b = x * 12, y * 12 / 0.8660254; r = np.floor(b); best = one * 9; 
        for dr in (-1, 0, 1, 2):
            for dc in (-1, 0, 1): cy = r + dr; cx = np.floor(a - 0.5 * (cy % 2)) + dc + 0.5 * (cy % 2) + 0.5; d = np.hypot(a - cx, (b - cy) * 0.8660254); u, v = np.abs(a - cx), np.abs(b - cy) * 0.8660254; best = np.minimum(best, np.maximum(u, u * 0.5 + v * 0.8660254))
        e = ss(0.36, 0.47, best); return np.clip(mix(rgb(0.86, 0.52, 0.08), rgb(0.97, 0.78, 0.30), e) * (0.85 + 0.3 * n2)[..., None], 0, 1), bumps(e * 4, 1.6), 0.28 + 0.4 * e, me
    t = (x * 8) % 1; w = 0.5 + 0.25 * np.sin(x * S * math.pi / 2) + 0.25 * np.sin(y * S * math.pi / 2); on = ss(0.24, 0.255, np.abs(t - 0.5)); col = mix(rgb(0.94, 0.92, 0.87), rgb(0.34, 0.34, 0.34), on) * (0.88 + 0.12 * w)[..., None]; return mix(col, rgb(0.62, 0.55, 0.45), ss(0.6, 0.9, n1) * 0.35), bumps(w * 0.5 + n2 * 2, 0.9), one * 0.93, me


def leaf(name):
    """Colour, where there is something at all, relief, roughness."""
    S = N; y, x = np.mgrid[0:S, 0:S] / S; n1, n2 = grain(4, 1, 5, S), grain(14, 2, 4, S); one = np.ones((S, S)); rgb = lambda *c: np.ones((S, S, 3)) * np.array(c); mix = lambda a, b, t: a * (1 - t[..., None]) + b * t[..., None]; dice = np.random.default_rng(sum(map(ord, name))); col = rgb(0.9, 0.9, 0.9); a = np.zeros((S, S)); h = n2
    if name == 'petals':          # four blossoms seen from the front: daisy, sunflower, poppy, a round one
        for i, (n, inner, tone, mid) in enumerate(((13, 0.24, (0.97, 0.97, 0.95), (0.95, 0.72, 0.10)), (17, 0.42, (0.98, 0.76, 0.10), (0.24, 0.13, 0.06)), (5, 0.20, (0.97, 0.97, 0.97), (0.10, 0.10, 0.08)), (8, 0.26, (0.97, 0.97, 0.97), (0.95, 0.80, 0.30)))):
            u, v = (x * 2 - (i % 2) - 0.5) * 2, (y * 2 - (i // 2) - 0.5) * 2; r = np.hypot(u, v); t = np.arctan2(v, u); p = np.abs(np.cos(t * n / 2)) ** (0.35 if n < 9 else 0.5); edge = 0.40 + 0.52 * p; m = (np.abs(x * 2 - (i % 2) - 0.5) < 0.5) & (np.abs(y * 2 - (i // 2) - 0.5) < 0.5); on = m & (r < edge); a = np.where(on, 1.0, a); c = rgb(*tone) * (0.68 + 0.32 * ss(0.1, 0.8, r) - 0.18 * ss(0.4, 0.0, p))[..., None]; c = mix(c, rgb(*mid) * (0.7 + 0.6 * n2)[..., None], (r < inner) * 1.0); col = np.where(on[..., None], c, col); h = np.where(on, p * 0.6 + (r < inner) * 0.8, h)
    elif name == 'tulip': u = np.abs(x - 0.5) * 2; top = 0.12 + 0.10 * np.abs(np.sin(x * math.pi * 3)); body = 0.80 * np.sqrt(np.clip(1 - ((y - 0.60) / 0.46) ** 2, 0, 1)); a = ((u < body) & (y > top) & (y < 0.98)) * 1.0; col = rgb(0.96, 0.96, 0.96) * (0.62 + 0.4 * (1 - y) + 0.18 * np.cos(x * math.pi * 6))[..., None]; h = np.cos(x * math.pi * 6) * 0.5
    elif name == 'fronds':
        for i in range(9):
            b = -0.9 + 1.8 * i / 8; 
            for s in np.linspace(0, 1, 70): cx = 0.5 + b * 0.5 * s ** 0.9; cy = 0.98 - 0.94 * s + 0.35 * abs(b) * s ** 2; w = 0.030 * math.sin(min(s * 1.05 + 0.08, 1) * math.pi) ** 0.7 + 0.004; d = np.hypot(x - cx, (y - cy) * 0.8); on = d < w; a = np.where(on, 1.0, a); col = np.where(on[..., None], rgb(0.30, 0.50, 0.16) * (0.6 + 0.6 * i / 8 + 0.3 * n2)[..., None], col)
    elif name == 'fringe': a = ((y < 0.40) | ((np.abs(((x * 20) % 1) - 0.5) < 0.38) & (y < 0.78 + 0.16 * np.sin(np.floor(x * 20) * 2.1)))) * 1.0; col = rgb(0.95, 0.95, 0.95) * (0.70 + 0.3 * np.abs(((x * 20) % 1) - 0.5) * 2)[..., None]
    elif name == 'splats':
        for i in range(4):
            cx, cy = 0.25 + 0.5 * (i % 2), 0.25 + 0.5 * (i // 2); m = (np.abs(x - cx) < 0.245) & (np.abs(y - cy) < 0.245); r = np.hypot(x - cx, y - cy); t = np.arctan2(y - cy, x - cx); f = 0.105 + sum(0.020 * dice.random() * np.sin(t * k + dice.random() * 6.28) for k in (3, 4, 5, 7, 9, 11)); on = r < f
            for j in range(26): b = dice.random() * 6.28; d = 0.10 + 0.13 * dice.random(); q = 0.004 + 0.016 * dice.random() ** 2; on |= np.hypot(x - cx - math.cos(b) * d, y - cy - math.sin(b) * d) < q; ux, uy = math.cos(b), math.sin(b); al = (x - cx) * ux + (y - cy) * uy; ac = np.abs(-(x - cx) * uy + (y - cy) * ux); on |= (al > 0.05) & (al < d) & (ac < 0.0045 * (1.4 - al / d)) if j % 3 == 0 else False
            a = np.where(m & on, 1.0, a)
        col = rgb(0.96, 0.96, 0.96) * (0.9 + 0.1 * n2)[..., None]; h = a * 2 + n2
    elif name == 'grass_blades':
        for i in range(90): b = dice.random(); l = 0.35 + 0.6 * dice.random(); bend = (dice.random() - 0.5) * 0.5; s = np.clip((1 - y) / l, 0, 1); cx = b + bend * s ** 2 * l; w = 0.010 * (1 - s) + 0.001; on = (np.abs(x - cx) < w) & (1 - y < l); a = np.where(on, 1.0, a); col = np.where(on[..., None], np.array([0.34, 0.50, 0.15]) * (0.55 + 0.75 * dice.random()) * np.ones((S, S, 3)), col)
    elif name == 'net': u, v = ((x + y) * 14) % 1, ((x - y) * 14) % 1; a = ((np.abs(u - 0.5) > 0.44) | (np.abs(v - 0.5) > 0.44)) * 1.0; col = rgb(0.42, 0.52, 0.46) * (0.8 + 0.4 * n2)[..., None]
    elif name == 'leaf_fall':          # maple, oak and lime, where the wind left them
        for i in range(64):
            u, v = 0.09 + 0.82 * dice.random(2); r = 0.034 + 0.030 * dice.random(); f = dice.random() * 6.283; dx, dy = x - u, y - v; p, q = dx * math.cos(f) + dy * math.sin(f), -dx * math.sin(f) + dy * math.cos(f); t = np.arctan2(q, p); d = np.hypot(p, q) / r; k = i % 3
            if k == 0: edge = 0.42 + 0.58 * np.abs(np.cos(t * 2.5)) ** 0.7 * (0.75 + 0.25 * np.cos(t)) + 0.05 * np.cos(t * 23)
            elif k == 1: edge = (0.34 + 0.70 * np.abs(np.cos(t)) ** 1.6) * (1 + 0.16 * np.cos(np.abs(p) / r * 13))
            else: edge = 0.40 + 0.55 * np.abs(np.cos(t)) ** 1.4 + 0.02 * np.cos(t * 31)
            stalk = (np.abs(q) < 0.0028) & (p < 0) & (p > -r * 1.5); on = (d < edge) | stalk; vein = np.minimum(np.abs(q), np.abs(np.abs(q) - np.maximum(p % (r * 0.42), 0) * 0.9)) / r; tone = np.array([(0.55, 0.20, 0.05), (0.72, 0.42, 0.07), (0.36, 0.20, 0.08), (0.64, 0.12, 0.05), (0.48, 0.34, 0.10), (0.30, 0.30, 0.09)][int(dice.integers(6))]) * dice.uniform(0.8, 1.15); c = tone * (0.74 + 0.42 * n2 + 0.20 * ss(0.05, 0.0, vein) - 0.25 * ss(0.6, 1.0, d))[..., None]; col = np.where(on[..., None], np.where(stalk[..., None] & (d >= edge)[..., None], np.array([0.26, 0.17, 0.08]), c), col); a = np.where(on, 1.0, a); h = np.where(on, 2 + ss(0.06, 0.0, vein), h)
    if name in ('petals', 'fronds', 'grass_blades', 'tulip', 'splats', 'leaf_fall'):          # what lies outside takes the colour next to it, so that no pale rim shows from afar
        w = a.copy(); c = col * a[..., None]
        for k in (1, 2, 4, 8, 16, 32): 
            for ax in (0, 1): c = c + np.roll(c, k, ax) + np.roll(c, -k, ax); w = w + np.roll(w, k, ax) + np.roll(w, -k, ax)
        col = np.where(a[..., None] > 0.5, col, c / np.maximum(w, 1e-6)[..., None])
    return np.clip(col, 0, 1), a, bumps(h, 1.0), one * 0.75


def b8(v): return (np.clip(v, 0, 1) * 255 + 0.5).astype(np.uint8)


def png(path, a):
    h, w, c = a.shape; raw = np.hstack([np.zeros((h, 1), np.uint8), a.reshape(h, w * c)]).tobytes(); f = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d)); open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + f(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, {3: 2, 4: 6}[c], 0, 0, 0)) + f(b'IDAT', zlib.compress(raw, 1)) + f(b'IEND', b''))


def webp(name, a, q):
    p = os.path.join(MADE, name + '.png'); png(p, a); subprocess.run(['/opt/homebrew/bin/cwebp', '-quiet', '-exact', '-mt', '-m', '4', '-q', str(q), '-alpha_q', '80', p, '-o', os.path.join(OUT, name + '.webp')], check=True); os.remove(p)


def sidecar(name, across, down):
    p = os.path.join(OUT, name + '.webp.import'); t = open(os.path.join(ROOT, 'assets', 'landfill', 'things_color.webp.import'), encoding='utf-8').read(); t = t[t.index('[params]'):].replace('slices/horizontal=11', 'slices/horizontal=%d' % across).replace('slices/vertical=9', 'slices/vertical=%d' % down); old = open(p).read() if os.path.exists(p) else ''
    if 'slices/horizontal=%d\nslices/vertical=%d' % (across, down) not in old: open(p, 'w').write('[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[deps]\n\nsource_file="res://assets/city_dress/%s.webp"\n\n%s' % (name, t))


BRIGHT = {'crate': 0.50}          # photographs taken in a cellar
BLANK = {'cat_stone': 0.86}          # photographs of which only the light and shade are wanted, because the colour comes with the piece
if __name__ == '__main__' and '--' in sys.argv:
    a = sys.argv[sys.argv.index('--') + 1:]; surf = [q for q in a if q not in ('/', '-')]; os.makedirs(OUT, exist_ok=True)
    pages = {k: i for i, k in enumerate(GENERAL)}; leaves = {k: i for i, k in enumerate(LEAF_PAINTED)}; own = {}; todo = []; src = {}; info = {}; large = {}; keyed = {}
    for name in list(THINGS) + ['bloom_row', 'bloom_drop', 'bloom_bowl', 'bloom_ball']:          # what is small, and does not repeat its picture, shares a page with three others
        f = os.path.join(ITEMS, name + '.json')
        if not os.path.exists(f): print('BOOK missing', name); continue
        info[name] = json.load(open(f)); g = load(os.path.join(ITEMS, name + '_0.npz'))
        for j, q in enumerate(info[name]['pages']):
            if not q['color'] or q['cut']: continue
            uv = g.uv[np.round(g.page) == j]; key = info[name]['model'] + '|' + os.path.basename(q['color']); wide = len(uv) and (uv.min() < -0.004 or uv.max() > 1.004); large[key] = max(large.get(key, 0), 9.0 if wide else max(info[name]['size']))
    quarter = 0; at = {}
    for name, d in info.items():
        own[name] = []
        for q in d['pages']:
            if not q['color']: own[name].append([pages['plain'], *q.get('plain', [0.8, 0.8, 0.8]), 0, 0, 1]); continue
            key = d['model'] + '|' + os.path.basename(q['color']); src[key] = d['model']
            if q['cut']:
                if key not in leaves: leaves[key] = len(leaves); todo.append(('leaf', leaves[key], q, None))
                own[name].append([leaves[key] + CUT, 1, 1, 1, 0, 0, 1]); continue
            if key not in at:
                if large[key] < 0.62:
                    if quarter % 4 == 0: pages['four %d' % (quarter // 4)] = len(pages)
                    at[key] = (pages['four %d' % (quarter // 4)], (quarter % 2) * 0.5, (quarter // 2 % 2) * 0.5, 0.5); quarter += 1
                else: pages[key] = len(pages); at[key] = (pages[key], 0, 0, 1)
                todo.append(('book', at[key][0], q, at[key]))
            i, u, v, k = at[key]; own[name].append([i, 1, 1, 1, u, v, k])
    assert len(pages) <= ACROSS * DOWN and len(leaves) <= LEAF_ACROSS * LEAF_DOWN, (len(pages), len(leaves))
    C = np.full((DOWN * N, ACROSS * N, 3), 128, np.uint8); S = np.full((DOWN * N, ACROSS * N, 4), 128, np.uint8); LC = np.full((LEAF_DOWN * N, LEAF_ACROSS * N, 4), 0, np.uint8); LS = np.full((LEAF_DOWN * N, LEAF_ACROSS * N, 4), 128, np.uint8)
    def lay(i, col, nor, ro, me): y, x = (i // ACROSS) * N, (i % ACROSS) * N; C[y:y + N, x:x + N] = b8(col); S[y:y + N, x:x + N] = b8(np.dstack([ro, nor[..., 1], me, nor[..., 0]]))
    def lay_leaf(i, col, al, nor, ro): y, x = (i // LEAF_ACROSS) * N, (i % LEAF_ACROSS) * N; LC[y:y + N, x:x + N] = b8(np.dstack([col, al])); LS[y:y + N, x:x + N] = b8(np.dstack([ro, nor[..., 1], ro * 0, nor[..., 0]]))
    name_of = {q['color']: name for name, d in info.items() for q in d['pages'] if name in BLANK or name in BRIGHT}
    flat = np.ones((N, N, 3)) * np.array([0.5, 0.5, 1.0])
    for k in PAINTED: lay(pages[k], *paint(k))
    for k, q in PHOTOS.items(): lay(pages[k], *photo(surf, *q))
    for k in MORE: lay(pages[k], *more(k))
    for k in LEAF_PAINTED:
        q = leaf(k)
        if q: lay_leaf(leaves[k], *q)
    for kind, i, q, spot in todo:
        c = small(pic(q['color'])); n = small(pic(q['normal']))[..., :3] if q['normal'] else flat; arm = small(pic(q['arm']))[..., :3] if q['arm'] else np.ones((N, N, 3)) * np.array([1.0, 0.62, 0.0])
        if q.get('ao'): arm = np.dstack([small(pic(q['ao']))[..., 0], arm[..., 1], arm[..., 2]])
        if name_of.get(q['color']) in BRIGHT: c = np.dstack([np.clip(c[..., :3] * BRIGHT[name_of[q['color']]] / c[..., :3][c[..., :3].mean(2) > 0.05].mean(), 0, 1), c[..., 3:]])
        if name_of.get(q['color']) in BLANK: g = c[..., :3].mean(2); c = np.repeat(np.clip(g / g[g > 0.12].mean() * BLANK[name_of[q['color']]], 0, 1)[..., None], 3, 2); arm = np.dstack([arm[..., 0] * 0.5 + 0.5, np.maximum(arm[..., 1], 0.62), arm[..., 2] * 0])
        if kind == 'leaf': lay_leaf(i, c[..., :3] * (0.5 + 0.5 * arm[..., :1]), c[..., 3] if c.shape[2] > 3 else np.ones((N, N)), n, arm[..., 1])
        elif spot[3] == 1: lay(i, c[..., :3] * (0.35 + 0.65 * arm[..., :1]), n, arm[..., 1], arm[..., 2])
        else: h = N // 2; c, n, arm = small(c, h), small(n, h), small(arm, h); y, x = (i // ACROSS) * N + int(spot[2] * N), (i % ACROSS) * N + int(spot[1] * N); C[y:y + h, x:x + h] = b8(c[..., :3] * (0.35 + 0.65 * arm[..., :1])); S[y:y + h, x:x + h] = b8(np.dstack([arm[..., 1], n[..., 1], arm[..., 2], n[..., 0]]))
    webp('book_color', C, 88); webp('book_surface', S, 80); webp('leaf_color', LC, 88); webp('leaf_surface', LS, 84)
    for k, u, v in (('book_color', ACROSS, DOWN), ('book_surface', ACROSS, DOWN), ('leaf_color', LEAF_ACROSS, LEAF_DOWN), ('leaf_surface', LEAF_ACROSS, LEAF_DOWN)): sidecar(k, u, v)
    json.dump({'general': {k: pages[k] for k in GENERAL}, 'leaf': {k: leaves[k] + CUT for k in LEAF_PAINTED}, 'own': own, 'cut': CUT, 'sources': src}, open(os.path.join(MADE, 'pages.json'), 'w'), indent=0); print('BOOK %d pages of %d, %d of %d in the book of leaves' % (len(pages), ACROSS * DOWN, len(leaves), LEAF_ACROSS * LEAF_DOWN))
