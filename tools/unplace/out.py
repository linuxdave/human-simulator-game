"""From the bench to the game: raw meshes for tools/unplace/pack.gd, and pictures."""
import json, os
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
BUILD = os.path.join(ROOT, '.godot', 'unplace_build')          # raw meshes on their way; not part of the game
ASSETS = os.path.join(ROOT, 'assets', 'unplace')
KINDS = {'vertex': 3, 'normal': 3, 'tangent': 4, 'uv': 2, 'uv2': 2, 'color': 4}


def raw(name, surfaces, folder='cast', lods=True, split=60.0, merge=25.0):
    """surfaces: [{'name', 'index', 'vertex', 'normal', ...}]; an array each, one row per corner. Triangles run counter-clockwise when seen from outside here, clockwise in Godot."""
    os.makedirs(BUILD, exist_ok=True); head = {'folder': folder, 'lods': lods, 'split': split, 'merge': merge, 'surfaces': []}; body = b''
    for s in surfaces:
        n = len(s['vertex']); q = {'name': s.get('name', ''), 'vertices': n, 'index': int(np.size(s['index'])), 'has': []}
        for k, w in KINDS.items():
            if s.get(k) is None: continue
            a = np.ascontiguousarray(np.asarray(s[k], np.float32).reshape(n, w)); assert np.isfinite(a).all(), (name, k); body += a.tobytes(); q['has'].append(k)
        t = np.asarray(s['index'], np.int32).reshape(-1, 3)[:, ::-1]; assert t.max() < n; body += np.ascontiguousarray(t).tobytes(); head['surfaces'].append(q)
    h = json.dumps(head).encode(); h += b' ' * (-len(h) % 4)
    with open(os.path.join(BUILD, name + '.bin'), 'wb') as f: f.write(np.uint32(len(h)).tobytes()); f.write(h); f.write(body)


def webp(path, a, q=90):
    """Blender's own writer; the one of OpenImageIO needs minutes for a large sheet."""
    import bpy
    h, w, c = a.shape; full = np.ones((h, w, 4), np.float32); full[..., :c] = np.clip(a, 0, 1); o = bpy.data.images.new('out', w, h, alpha=True); o.alpha_mode = 'CHANNEL_PACKED'; o.pixels.foreach_set(full[::-1].ravel()); o.file_format = 'WEBP'; os.makedirs(os.path.dirname(path), exist_ok=True); o.save(filepath=path, quality=q); bpy.data.images.remove(o)


def picture(path, n=None):
    """Any picture as numbers 0..1, n points wide and high."""
    import OpenImageIO as oiio
    a = oiio.ImageBuf(path)
    if n and (a.spec().width, a.spec().height) != (n, n): a = oiio.ImageBufAlgo.resize(a, roi=oiio.ROI(0, n, 0, n))
    a = a.get_pixels(oiio.FLOAT); return a if a.shape[2] >= 3 else np.repeat(a[..., :1], 3, 2)


def settings(path, kind='color'):
    """The import settings of a picture, so that the first import is the right one already. Basis Universal (4): closer to the picture than S3TC, and half as large in the game that people fetch."""
    p = os.path.join(ROOT, path); keys = {'compress/mode': 4, 'compress/uastc_level': 2, 'compress/rdo_quality_loss': 0.5 if kind == 'fine' else 1.5, 'compress/high_quality': 'false', 'compress/normal_map': 2, 'mipmaps/generate': 'true', 'mipmaps/limit': -1, 'mipmaps/preserve_alpha_test_coverage': 'true' if kind == 'cut' else 'false', 'mipmaps/alpha_test_threshold': 0.4, 'roughness/mode': 0, 'process/fix_alpha_border': 'true' if kind == 'cut' else 'false', 'detect_3d/compress_to': 0}
    if kind == 'data': keys.update({'compress/mode': 0, 'mipmaps/generate': 'false'})
    if kind.startswith('book'): x, y = kind.split()[1].split('x'); keys = {'compress/mode': 4, 'compress/uastc_level': 2, 'compress/rdo_quality_loss': 1.5, 'compress/high_quality': 'false', 'mipmaps/generate': 'true', 'mipmaps/limit': -1, 'slices/horizontal': x, 'slices/vertical': y}; head = '[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n'
    else: head = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n'
    if os.path.exists(p + '.import'): return
    open(p + '.import', 'w').write(head + f'\n[deps]\n\nsource_file="res://{path}"\n\n[params]\n\n' + ''.join(f'{k}={v}\n' for k, v in keys.items()))
