"""What one walks on in the city: photographs of real paving by Poly Haven (CC0), each brought to a brightness that suits a street in the sun, with its relief beside it.
Blender -b --factory-startup -P tools/city_dress/ground.py -- <folders with surfaces>"""
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(1, os.path.join(HERE, '..', 'landfill'))
from kit import *
from items import bumps, grain, ss
from book import OUT, MADE, b8, pic, small, webp

N, ACROSS, DOWN = 1024, 6, 5
# name: (surface, mean colour it is brought to, how much of its contrast stays, how much each stone keeps of its own colour)
LAYERS = {
    'tar': ('asphalt_02', (0.40, 0.40, 0.405), 1.15, 0.3), 'tar_old': ('road_damaged_2', (0.375, 0.37, 0.36), 1.2, 0.25), 'tar_stones': ('cobblestone_embedded_asphalt', (0.42, 0.40, 0.38), 1.1, 0.7), 'cobble_moss': ('cobblestone_floor_04', (0.52, 0.50, 0.43), 1.0, 1.0), 'setts': ('cobblestone_floor_08', (0.52, 0.51, 0.50), 1.05, 0.9), 'big': ('cobblestone_color', (0.60, 0.575, 0.54), 0.9, 0.8),
    'old': ('cobblestone_large_01', (0.53, 0.48, 0.40), 1.0, 1.0), 'crazy': ('grassy_cobblestone', (0.52, 0.46, 0.38), 1.0, 1.0), 'square': ('square_cobblestone', (0.50, 0.47, 0.41), 1.1, 0.8), 'fine': ('patterned_cobblestone', (0.40, 0.40, 0.41), 1.15, 0.8), 'framed': ('patterned_cobblestone_02', (0.47, 0.42, 0.36), 1.1, 1.0), 'check': ('patterned_paving', (0.44, 0.44, 0.47), 1.1, 1.0),
    'toffee': ('patterned_paving_02', (0.52, 0.43, 0.36), 1.0, 1.0), 'rosette': ('patterned_concrete_pavers_02', (0.54, 0.41, 0.34), 1.0, 1.0), 'stars': ('worn_patterned_pavers', (0.60, 0.50, 0.34), 1.0, 0.8), 'herring': ('herringbone_pavement', (0.49, 0.41, 0.35), 1.15, 0.9), 'herring_red': ('herringbone_pavement_03', (0.53, 0.35, 0.28), 1.2, 0.8), 'rect': ('rectangular_paving', (0.60, 0.54, 0.46), 1.0, 1.0),
    'brick': ('red_brick_03', (0.52, 0.35, 0.29), 1.0, 0.9), 'hex': ('hexagonal_concrete_paving', (0.60, 0.57, 0.51), 1.0, 1.0), 'fan': ('floor_pattern_01', (0.48, 0.49, 0.45), 1.05, 0.9), 'fan_fine': ('floor_pattern_02', (0.60, 0.595, 0.58), 0.95, 0.8), 'granite': ('granite_tile_03', (0.56, 0.55, 0.545), 1.0, 0.8), 'chess': ('checkered_pavement_tiles', (0.46, 0.42, 0.37), 0.8, 1.0),
    'slate': ('patterned_slate_tiles', (0.34, 0.34, 0.36), 1.2, 0.8), 'sandstone': ('large_sandstone_blocks_01', (0.52, 0.48, 0.40), 1.0, 1.0), 'planks': ('weathered_plank_siding', (0.46, 0.40, 0.34), 1.1, 1.0), 'gravel': ('gravelly_sand', (0.56, 0.49, 0.39), 1.1, 1.0), 'mud': ('brown_mud_03', (0.30, 0.23, 0.165), 1.0, 1.0), 'grass': ('', None, 1.0, 1.0),
}


def grass():
    """Seen from above: blades every way, clover, bare spots between."""
    S = N; dice = np.random.default_rng(3); h = np.zeros((S, S)); shade = np.zeros((S, S)); n1, n2 = grain(5, 1, 5, S), grain(16, 2, 4, S)
    for i in range(5200):
        u, v = dice.random(2); a = dice.random() * 6.28; l = 0.012 + 0.022 * dice.random(); w = 0.0018; q = int((l + w) * S) + 2; cx, cy = int(u * S), int(v * S); jj, ii = np.mgrid[-q:q + 1, -q:q + 1]; dx, dy = ii / S, jj / S; X = dx * math.cos(a) + dy * math.sin(a); Y = -dx * math.sin(a) + dy * math.cos(a) + 0.22 * X * X / l; t = np.clip(1 - np.abs(Y) / (w * (1.3 - np.abs(X) / l)), 0, 1) * (np.abs(X) < l); yy, xx = (cy + jj) % S, (cx + ii) % S; z = t * (0.35 + 0.65 * i / 5200); m = z > h[yy, xx]; h[yy, xx] = np.where(m, z, h[yy, xx]); shade[yy, xx] = np.where(m, dice.random(), shade[yy, xx])
    c = lambda *k: np.ones((S, S, 3)) * np.array(k); mix = lambda a, b, t: a * (1 - t[..., None]) + b * t[..., None]; col = mix(c(0.27, 0.36, 0.12), c(0.50, 0.58, 0.24), shade); col = mix(col, c(0.62, 0.58, 0.32), ss(0.86, 0.95, shade) * 0.8); col = mix(c(0.20, 0.23, 0.09), col, ss(0.0, 0.35, h)); col = mix(col, c(0.40, 0.32, 0.20), ss(0.66, 0.80, n1 * 0.6 + n2 * 0.4) * 0.6) * (0.86 + 0.28 * n2)[..., None]
    return np.clip(col, 0, 1), bumps(h * 2.4 + n1 * 4, 1.4), 0.92 + 0 * h, 0.25 + 0.6 * h


if __name__ == '__main__' and '--' in sys.argv:
    folders = sys.argv[sys.argv.index('--') + 1:]; C = np.zeros((DOWN * N, ACROSS * N, 3), np.uint8); S = np.zeros((DOWN * N, ACROSS * N, 4), np.uint8); lin = lambda v: np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4); srgb = lambda v: np.where(v <= 0.0031308, v * 12.92, 1.055 * np.maximum(v, 1e-9) ** (1 / 2.4) - 0.055)
    for i, (name, (src, mean, contrast, own)) in enumerate(LAYERS.items()):
        if not src: c, n, r, h = grass()
        else:
            d = next(os.path.join(f, src) for f in folders if os.path.isdir(os.path.join(f, src))); f = {k: small(pic(os.path.join(d, next(q for q in sorted(os.listdir(d)) if q.startswith(k)))), N)[..., :3] for k in ('color', 'normal', 'arm')}; tall = next((q for q in os.listdir(d) if q.startswith('height')), None); h = small(pic(os.path.join(d, tall)), N)[..., 0] if tall else f['arm'][..., 0]
            c = f['color']; l = c.mean(2, keepdims=True); m = c.mean((0, 1)); want = np.array(mean); hue = c / np.maximum(l, 0.02); hue = 1 + (hue / hue.mean((0, 1)) - 1) * own; c = np.clip(want * (1 + (l / l.mean() - 1) * contrast) * hue, 0.02, 0.98); c = c * (0.55 + 0.45 * f['arm'][..., :1]); c = c * want / c.mean((0, 1)); n = f['normal']; r = f['arm'][..., 1]
        a, b = np.percentile(h, 3), np.percentile(h, 97); h = np.clip((h - a) / max(b - a, 1e-4), 0, 1); y, x = (i // ACROSS) * N, (i % ACROSS) * N; C[y:y + N, x:x + N] = b8(c); S[y:y + N, x:x + N] = b8(np.dstack([r, n[..., 1], h, n[..., 0]])); print('GROUND %2d %-12s rough %.2f' % (i, name, r.mean()))
    webp('ground_color', C, 86); webp('ground_surface', S, 82); t = open(os.path.join(ROOT, 'assets', 'landfill', 'things_color.webp.import'), encoding='utf-8').read(); t = t[t.index('[params]'):].replace('slices/horizontal=11', 'slices/horizontal=%d' % ACROSS).replace('slices/vertical=9', 'slices/vertical=%d' % DOWN)
    for k in ('ground_color', 'ground_surface'):
        p = os.path.join(OUT, k + '.webp.import'); old = open(p).read() if os.path.exists(p) else ''
        if 'slices/horizontal=%d\nslices/vertical=%d' % (ACROSS, DOWN) not in old: open(p, 'w').write('[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[deps]\n\nsource_file="res://assets/city_dress/%s.webp"\n\n%s' % (k, t))
    json.dump(list(LAYERS), open(os.path.join(MADE, 'ground.json'), 'w'))
