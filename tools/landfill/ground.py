"""What the dump stands on: grass and rock as everywhere else, then gravel, tyre-churned mud and trodden rubbish. Five pictures side by side, laid out like the game's own ground pictures.
Blender -b --factory-startup -P tools/landfill/ground.py -- <folder with the surfaces>"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from items import grain, webp

N = 1024


def pic(path):
    import OpenImageIO as oiio
    how = oiio.ImageSpec(); how.attribute('oiio:UnassociatedAlpha', 1); f = oiio.ImageInput.open(path, how); a = f.read_image(0, 0, 0, f.spec().nchannels, oiio.FLOAT); f.close(); return a if a.shape[2] >= 3 else np.repeat(a[..., :1], 3, 2)


def surface(folder, mean, vivid=0.45):
    """Stones and mud, but not as red as where they were photographed."""
    at = lambda k: pic(os.path.join(folder, next(f for f in sorted(os.listdir(folder)) if f.startswith(k)))); c, n, a, h = at('color')[..., :3], at('normal'), at('arm'), at('height')[..., 0]; c = c * (0.35 + 0.65 * a[..., :1]); l = c.mean(2, keepdims=True); c = np.clip((l + (c - c.mean((0, 1)) - (l - l.mean())) * vivid) / l.mean() * np.array(mean), 0, 1);
    h = (h - np.quantile(h, 0.01)) / (np.quantile(h, 0.99) - np.quantile(h, 0.01)); return np.dstack([c, np.clip(h, 0, 1)]), np.dstack([np.maximum(a[..., 1] if np.median(a[..., 1]) > 0.1 else a[..., 0], 0.62), n[..., 1], a[..., 0], n[..., 0]])


if __name__ == '__main__':
    src = sys.argv[sys.argv.index('--') + 1]; t = os.path.join(ROOT, 'assets', 'terrain'); C = pic(os.path.join(t, 'ground_color.webp')).copy(); S = pic(os.path.join(t, 'ground_surface.webp')).copy()
    C[:, :N, :3] *= (0.56, 0.55, 0.46); C[:, N:2 * N, :3] *= 0.72          # nothing grows here that looks well
    for i, (name, mean) in {2: ('gravel_road', (0.385, 0.355, 0.31)), 3: ('muddy_tracks', (0.27, 0.215, 0.16))}.items(): c, s = surface(os.path.join(src, name), mean); C[:, i * N:(i + 1) * N] = c; S[:, i * N:(i + 1) * N] = s; print('GROUND', name, np.round(c.mean((0, 1)), 3))
    z = {k: v.astype(np.float32) for k, v in np.load(os.path.join(BUILD, 'litter.npz')).items()}; C[:, 4 * N:] = np.dstack([z['color'], z['high']]); S[:, 4 * N:] = np.dstack([z['rough'], z['ny'], z['high'], z['nx']])
    out = os.path.join(ROOT, 'assets', 'landfill'); webp(os.path.join(out, 'ground_color.webp'), C, 88); webp(os.path.join(out, 'ground_surface.webp'), S, 88)
    for f in ('ground_color', 'ground_surface'):
        i = open(os.path.join(t, f + '.webp.import'), encoding='utf-8').read(); p = os.path.join(out, f + '.webp.import')
        if not os.path.exists(p): open(p, 'w').write('[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[deps]\n\nsource_file="res://assets/landfill/%s.webp"\n\n%s' % (f, i[i.index('[params]'):]))
