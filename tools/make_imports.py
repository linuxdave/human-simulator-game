"""Writes the .import file beside every picture and model, so that a first import in Godot already uses the right settings
(video-memory compression, mipmaps, normal maps), with nobody having to click anything.   python3 make_imports.py <project folder>"""
import os, re, sys
from PIL import Image
root = os.path.abspath(sys.argv[1]); force = '--force' in sys.argv; n = 0
NORMAL = re.compile(r'(_ddna|_nrm|_normal|_nor|normalgl|_n)\.(jpg|png|webp)$', re.I)
for dp, dn, fs in os.walk(os.path.join(root, 'assets')):
    for f in fs:
        p = os.path.join(dp, f); q = p + '.import'; rel = 'res://' + os.path.relpath(p, root).replace(os.sep, '/')
        if os.path.exists(q) and not force: continue
        if re.search(r'\.(jpg|png|webp)$', f, re.I):
            ui = '/ui/' in rel; normal = bool(NORMAL.search(f)); im = Image.open(p); alpha = im.mode in ('RGBA', 'LA') and not normal and not re.search(r'(_nrm_rgh|_alb_ht)', f)
            cut = alpha and im.getchannel('A').getextrema()[0] < 60
            ctl = f.endswith('control.png'); keys = {'compress/mode': 0 if ui or ctl else 2, 'compress/high_quality': 'false', 'compress/normal_map': 1 if normal else 2, 'mipmaps/generate': 'true', 'mipmaps/limit': -1, 'mipmaps/preserve_alpha_test_coverage': 'true' if cut else 'false', 'mipmaps/alpha_test_threshold': 0.4, 'roughness/mode': 1 if normal else 0, 'process/fix_alpha_border': 'true', 'detect_3d/compress_to': 0}
            head = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n'
        elif re.search(r'\.(hdr|exr)$', f, re.I):
            keys = {'compress/mode': 2, 'compress/hdr_compression': 1, 'mipmaps/generate': 'true', 'detect_3d/compress_to': 0}; head = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n'
        elif re.search(r'\.(gltf|glb)$', f, re.I):
            keys = {'meshes/ensure_tangents': 'true', 'meshes/generate_lods': 'true', 'meshes/create_shadow_meshes': 'true', 'meshes/light_baking': 0, 'animation/import': 'true', 'materials/extract': 0, 'gltf/embedded_image_handling': 1, 'import_script/path': '"res://scripts/import/tidy.gd"'}
            head = '[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n'
        else: continue
        open(q, 'w').write(head + f'\n[deps]\n\nsource_file="{rel}"\n\n[params]\n\n' + ''.join(f'{k}={v}\n' for k, v in keys.items())); n += 1
print(n, 'import files written')
