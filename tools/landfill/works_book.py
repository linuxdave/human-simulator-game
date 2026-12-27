"""The second picture book: what the buildings, tanks, bridges and machines of the landfill are made of. Photographs by Poly Haven (CC0), some with the colour taken out so that each thing can bring its own; a few pages are painted here.
Blender -b --factory-startup -P tools/landfill/works_book.py -- <folder with the surfaces>"""
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from items import bumps, grain, ss, webp

N, ACROSS, DOWN = 1024, 5, 4
PAGES = ['concrete', 'floor', 'boards', 'paint', 'worn', 'rust', 'container', 'sheet', 'rusty_sheet', 'chequer', 'grate', 'asphalt', 'planks', 'plate', 'plain', 'sludge', 'hazard', 'belt', 'tiles', 'rubble']
P = {k: i for i, k in enumerate(PAGES)}


def pic(folder, k):
    import OpenImageIO as oiio
    a = oiio.ImageBuf(os.path.join(folder, next(f for f in sorted(os.listdir(folder)) if f.startswith(k)))).get_pixels(oiio.FLOAT); return a[..., :3] if a.shape[2] >= 3 else np.repeat(a[..., :1], 3, 2)


def photo(at, bright=None, grey=0.0, keep=1.0):
    """bright: the mean it is brought to; grey: how much of its colour is taken out; keep: how much of its contrast stays."""
    c, n, a = pic(at, 'color'), pic(at, 'normal'), pic(at, 'arm'); c = c * (0.4 + 0.6 * a[..., :1]); l = c.mean(2, keepdims=True); c = c * (1 - grey) + l * grey
    if bright is not None: m = c.mean(); c = (m + (c - m) * keep) * bright / m
    return np.clip(c, 0, 1), n, a[..., 1], a[..., 2]


if __name__ == '__main__':
    src = sys.argv[sys.argv.index('--') + 1]; at = lambda n: os.path.join(src, n); y, x = np.mgrid[0:N, 0:N] / N; n1, n2, n3 = (grain(*q) for q in ((4, 1, 5, N), (11, 2, 5, N), (60, 3, 3, N))); one = np.ones((N, N)); rgb = lambda *c: np.ones((N, N, 3)) * np.array(c); mix = lambda a, b, t: a * (1 - t[..., None]) + b * t[..., None]; flat = np.dstack([one * 0.5, one * 0.5, one])
    out = {}
    out['concrete'] = photo(at('concrete_wall_008'), 0.62, 0.35); out['floor'] = photo(at('concrete_floor_damaged_01'), 0.50, 0.4); out['boards'] = photo(at('concrete_layers'), 0.56, 0.4)
    scr = ss(0.70, 0.74, grain(90, 9, 2, N) * 0.5 + n2 * 0.5); drip = ss(0.62, 0.9, grain(40, 17, 2, N)[:1].repeat(N, 0) * 0.7 + n1 * 0.4); c = rgb(0.86, 0.86, 0.86) * (0.93 + 0.14 * n1)[..., None]; c = mix(c, rgb(0.55, 0.50, 0.44), drip * 0.35); c = mix(c, rgb(0.34, 0.24, 0.17), scr); out['paint'] = (c, bumps(n3 * 0.3 - scr * 0.7, 1.5), 0.42 + 0.25 * n2 + 0.3 * scr, one * 0.0)
    c, n, r, m = photo(at('rusty_painted_metal')); l = c.mean(2); red = ss(0.10, 0.24, c[..., 0] - c[..., 2]); dark = photo(at('rust_coarse_01'), 0.26)[0]; paint = rgb(0.80, 0.80, 0.80) * np.clip(l / max(l[red > 0.5].mean(), 0.01), 0.6, 1.25)[..., None]; c = mix(dark * (0.8 + 0.5 * l)[..., None], paint, red * (1 - 0.85 * ss(0.62, 0.70, n2))); out['worn'] = (np.clip(c, 0, 1), n, np.maximum(r, 0.45) + 0.2 * (1 - red), m * 0.2)          # its paint is red in the photograph; here it takes any colour
    out['rust'] = photo(at('rust_coarse_01'), 0.32); out['container'] = photo(at('container_side'), 0.70, 1.0, 0.9); out['sheet'] = photo(at('corrugated_iron_02'), 0.70, 1.0, 0.8); out['rusty_sheet'] = photo(at('rusty_corrugated_iron')); out['chequer'] = photo(at('metal_plate'), 0.52, 0.6); out['grate'] = photo(at('metal_grate_rusty')); out['asphalt'] = photo(at('worn_asphalt'), 0.30, 0.5); out['planks'] = photo(at('wood_planks_dirt')); out['plate'] = photo(at('metal_plate_02'), 0.60, 0.7); out['rubble'] = photo(at('rubble'), 0.42, 0.4)
    out['plain'] = (rgb(0.90, 0.90, 0.90) * (0.94 + 0.10 * n1)[..., None], bumps(n3, 0.25), 0.55 + 0.15 * n2, one * 0.0)
    h = grain(7, 31, 5, N); r = np.random.default_rng(8); corn = np.zeros((N, N)); nuts = np.zeros((N, N))
    for i in range(60):
        u, v = r.random(2); a = r.random() * 6.28; dx = (x - u + 0.5) % 1 - 0.5; dy = (y - v + 0.5) % 1 - 0.5; X = dx * math.cos(a) + dy * math.sin(a); Y = -dx * math.sin(a) + dy * math.cos(a); q = (X / 0.0115) ** 2 + (Y / 0.0085) ** 2; t = corn if i < 22 else nuts; t[:] = np.maximum(t, np.clip(1.25 - q, 0, 1))
    c = mix(rgb(0.36, 0.20, 0.085), rgb(0.20, 0.105, 0.04), ss(0.35, 0.7, h)); c = mix(c, rgb(0.46, 0.28, 0.12), ss(0.6, 0.8, n3) * 0.5); c = mix(c, rgb(0.90, 0.68, 0.14), ss(0.1, 0.5, corn)); c = mix(c, rgb(0.24, 0.12, 0.05), ss(0.1, 0.5, nuts)); out['sludge'] = (c, bumps(h * 3.4 + corn * 1.5 + nuts * 1.3 + n3 * 0.35, 2.0), 0.13 + 0.17 * n2, one * 0.0)
    st = ((x + y) * 4 % 1) < 0.5; wear = ss(0.60, 0.70, n2 * 0.7 + n3 * 0.3); c = mix(rgb(0.90, 0.66, 0.06), rgb(0.07, 0.07, 0.075), st * 1.0); c = mix(c, rgb(0.33, 0.22, 0.15), wear * 0.9) * (0.85 + 0.3 * n1)[..., None]; out['hazard'] = (c, bumps(-wear * 0.8 + n3 * 0.3, 1.4), 0.45 + 0.4 * wear, one * 0.0)
    q = (y * 16) % 1; che = ((np.abs(((x * 2) % 1) - 0.5) * 2 + q) % 1) < 0.22; c = rgb(0.085, 0.085, 0.09) * (0.8 + 0.5 * n1 + 0.35 * che)[..., None]; c = mix(c, rgb(0.30, 0.23, 0.15), ss(0.5, 0.8, n2) * 0.7); out['belt'] = (c, bumps(che * 1.4 + n3 * 0.4, 1.8), 0.75 + 0.2 * n2, one * 0.0)
    gx, gy = np.abs((x * 10) % 1 - 0.5), np.abs((y * 10) % 1 - 0.5); g = ss(0.455, 0.475, np.maximum(gx, gy)); cell = np.random.default_rng(5).random((10, 10))[np.floor(y * 10).astype(int) % 10, np.floor(x * 10).astype(int) % 10]; c = mix(rgb(0.88, 0.90, 0.90) * (0.90 + 0.12 * cell)[..., None], rgb(0.38, 0.34, 0.28), g); c = mix(c, rgb(0.48, 0.42, 0.28), ss(0.62, 0.85, n1) * 0.5); out['tiles'] = (c, bumps(-g * 2.0 + cell * 0.0, 1.6), 0.18 + 0.6 * g + 0.2 * n2, one * 0.0)
    C = np.ones((DOWN * N, ACROSS * N, 3), np.float32) * 0.5; S = np.ones((DOWN * N, ACROSS * N, 4), np.float32) * 0.5
    for i, k in enumerate(PAGES): c, n, r, m = out[k]; j, q = (i // ACROSS) * N, (i % ACROSS) * N; C[j:j + N, q:q + N] = np.clip(c, 0, 1); S[j:j + N, q:q + N] = np.dstack([np.clip(r, 0.05, 1), n[..., 1], np.clip(m, 0, 1), n[..., 0]]); print('WORKS %-12s mean %s' % (k, np.round(c.mean((0, 1)), 2)))
    d = os.path.join(ROOT, 'assets', 'landfill'); webp(os.path.join(d, 'works_color.webp'), C, 86); webp(os.path.join(d, 'works_surface.webp'), S, 84); t = open(os.path.join(d, 'things_color.webp.import'), encoding='utf-8').read(); t = t[t.index('[params]'):].replace('slices/horizontal=11', 'slices/horizontal=%d' % ACROSS).replace('slices/vertical=9', 'slices/vertical=%d' % DOWN)
    for f in ('works_color', 'works_surface'): open(os.path.join(d, f + '.webp.import'), 'w').write('[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[deps]\n\nsource_file="res://assets/landfill/%s.webp"\n\n%s' % (f, t))
    s = open(os.path.join(d, 'things.tres'), encoding='utf-8').read(); open(os.path.join(d, 'works.tres'), 'w').write(s.replace('things_color', 'works_color').replace('things_surface', 'works_surface').replace('dirt = 0.55', 'dirt = 0.6'))
