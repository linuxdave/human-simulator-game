"""The picture book of The Unplace: photographed cloth, moss, stone and wood (CC0, see licenses/unplace-CC0.txt), one page each, all equally bright, so that everything brings its own colour.
   Blender -b --factory-startup -P tools/unplace/book.py -- <folder of tools/unplace/fetch.py>
Colour: what it looks like, about 0.5 bright, and how high it is there in the alpha. Surface: how dull, its slope up, how dark in the corners, its slope sideways."""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

N, ACROSS, DOWN = 1024, 5, 6
PAGES = {   # name: (surface, how much of its colour is taken out, how much of its contrast stays)
    'skin': ('leather_white', 1.0, 0.55), 'velvet': ('velour_velvet', 1.0, 0.9), 'floral': ('floral_jacquard', 0.0, 1.6), 'damask': ('quatrefoil_jacquard_fabric', 1.0, 1.4), 'tartan': ('wool_boucle', 0.25, 0.75),
    'curly': ('curly_teddy_natural', 0.9, 0.9), 'satin': ('crepe_satin', 1.0, 0.8), 'linen': ('rough_linen', 1.0, 1.0), 'cord': ('ribbed_corduroy', 1.0, 1.0), 'gingham': ('gingham_check', 1.0, 0.85),
    'sack': ('hessian_230', 0.3, 0.9), 'knit': ('Fabric084', 1.0, 1.0), 'quilt': ('Fabric048', 1.0, 1.0), 'towel': ('Fabric083', 1.0, 1.0), 'moss': ('Moss004', 0.85, 1.0),
    'moss2': ('Moss002', 0.85, 1.0), 'onyx': ('Onyx005', 0.35, 1.0), 'onyx2': ('Onyx009', 0.15, 1.0), 'squares': ('Carpet003', 0.0, 0.8), 'fleck': ('Carpet011', 0.8, 1.0),
    'coral': ('coral_ground_02', 0.5, 0.9), 'paint': ('wood_peeling_paint_weathered', 0.0, 1.0), 'planks': ('weathered_planks', 0.2, 1.0), 'ply': ('plywood', 0.1, 1.0), 'brass': ('Metal007', 1.0, 0.8),
    'candy': ('Candy001', 0.0, 0.8), 'hide': ('Leather037', 1.0, 0.8), 'clay': ('Clay005', 1.0, 1.0),
}
P = {k: i for i, k in enumerate(PAGES)}


def pic(folder, k, grey=False):
    import OpenImageIO as oiio
    f = next((f for f in sorted(os.listdir(folder)) if f.startswith(k + '.')), None)
    if f is None: return None
    a = oiio.ImageBuf(os.path.join(folder, f))
    if (a.spec().width, a.spec().height) != (N, N): a = oiio.ImageBufAlgo.resize(a, roi=oiio.ROI(0, N, 0, N))
    a = a.get_pixels(oiio.FLOAT); a = a[..., :3] if a.shape[2] >= 3 else np.repeat(a[..., :1], 3, 2); return a[..., 0] if grey else a
def linear(c): return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
def screen(c): c = np.clip(c, 0, 1); return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def webp(path, a, q):
    """Blender's own writer; the one of OpenImageIO needs minutes for a sheet this size."""
    import bpy, time
    t = time.time(); h, w, c = a.shape; full = np.ones((h, w, 4), np.float32); full[..., :c] = np.clip(a, 0, 1); o = bpy.data.images.new('out', w, h, alpha=True); o.alpha_mode = 'CHANNEL_PACKED'; o.pixels.foreach_set(full[::-1].ravel()); o.file_format = 'WEBP'; o.save(filepath=path, quality=q); bpy.data.images.remove(o); print(os.path.basename(path), a.shape, os.path.getsize(path) // 1024, 'KB', f'{time.time() - t:.1f} s', flush=True)


if __name__ == '__main__':
    src = os.path.join(sys.argv[sys.argv.index('--') + 1], 'surfaces'); out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'unplace'); os.makedirs(out, exist_ok=True); C = np.zeros((N * DOWN, N * ACROSS, 4), np.float32); S = np.zeros_like(C)
    for k, (name, grey, keep) in PAGES.items():
        d = os.path.join(src, name); c = linear(pic(d, 'color')); arm = pic(d, 'arm'); n = pic(d, 'normal') * 2 - 1; r = arm[..., 1] if arm is not None else pic(d, 'rough', True); o = arm[..., 0] if arm is not None else pic(d, 'ao', True); o = np.ones((N, N)) if o is None else o; h = pic(d, 'height', True); l = c @ np.array([0.2126, 0.7152, 0.0722]); h = l if h is None else h
        c = c * (1 - grey) + l[..., None] * grey; m = l.mean(); c = c / max(m, 1e-4); c = np.maximum(1 + (c - 1) * keep, 0.02); c = c * 0.5 / (c @ np.array([0.2126, 0.7152, 0.0722])).mean(); a, b = np.percentile(h, 2), np.percentile(h, 98); h = np.clip((h - a) / max(b - a, 1e-4), 0, 1); i, j = divmod(P[k], ACROSS); at = (slice(i * N, i * N + N), slice(j * N, j * N + N))
        C[at] = np.dstack([screen(np.clip(c, 0, 1)), 0.02 + 0.98 * h]); S[at] = np.dstack([r, n[..., 1] * 0.5 + 0.5, o, n[..., 0] * 0.5 + 0.5]); print(f'{P[k]:2} {k:8} {name:30} was {m:.3f}', flush=True)
    webp(os.path.join(out, 'book_color.webp'), C, 84); webp(os.path.join(out, 'book_surface.webp'), S, 84); from out import settings; [settings(f'assets/unplace/book_{k}.webp', f'book {ACROSS}x{DOWN}') for k in ('color', 'surface')]
