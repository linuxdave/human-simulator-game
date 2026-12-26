"""Things to wear, sit on and fling about: models from the Khronos glTF Sample Assets (CC0 and CC BY 4.0), scaled to real sizes and with other people's logos painted over.
   python3 make_things.py <sample assets folder> <project folder>"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
SRC, OUT = sys.argv[1], sys.argv[2]; P = Pack(os.path.join(OUT, 'assets/things'), 'Khronos glTF Sample Assets; see ATTRIBUTION.md for each author')
WANT = [  # name, file, longest side in metres (0 keeps it), turn, picture size, keep(positions, material)
    ('shades', 'SunglassesKhronos/glTF-Binary/SunglassesKhronos.glb', 0, 0, 1024), ('pilot_hat', 'FlightHelmet/glTF/FlightHelmet.gltf', 0, 0, 1024), ('trainer', 'MaterialsVariantsShoe/glTF-Binary/MaterialsVariantsShoe.glb', 0.30, 0, 1024), ('lantern', 'Lantern/glTF-Binary/Lantern.glb', 2.6, 0, 1024),
    ('cone', 'TrafficCone/glTF-Binary/TrafficCone.glb', 0, 0, 512), ('fish', 'BarramundiFish/glTF-Binary/BarramundiFish.glb', 0.95, 0, 1024), ('boombox', 'BoomBox/glTF-Binary/BoomBox.glb', 0.62, 0, 1024), ('flask', 'WaterBottle/glTF-Binary/WaterBottle.glb', 0.40, 0, 512), ('toy_car', 'ToyCar/glTF-Binary/ToyCar.glb', 1.05, 0, 1024),
    ('sofa', 'SheenWoodLeatherSofa/glTF-Binary/SheenWoodLeatherSofa.glb', 0, 0, 1024), ('house_plant', 'DiffuseTransmissionPlant/glTF-Binary/DiffuseTransmissionPlant.glb', 0.85, 0, 1024), ('avocado', 'Avocado/glTF-Binary/Avocado.glb', 0.52, 0, 512), ('space_hat', 'SciFiHelmet/glTF/SciFiHelmet.gltf', 0.42, 0, 1024)]
PILOT = 0.40      # below this is the display stand
only = sys.argv[3].split(',') if len(sys.argv) > 3 else None


# other people's logos and badges on the sample models, painted over with the colour round them (left, top, right, bottom, as parts of the picture)
LOGOS = {'flask': [(.095, .355, .195, .465), (.405, .355, .56, .465), (.23, .785, .31, .84), (.58, .785, .645, .84), (.83, .53, .87, .59)], 'trainer': [(.245, .27, .335, .40)], 'pilot_hat': [(.665, .035, .745, .125)]}
def plain(im, name):
    a = np.asarray(im).copy()
    for l, t, r, b in LOGOS.get(name, []):
        h, w = a.shape[:2]; x0, y0, x1, y1 = int(l * w), int(t * h), int(r * w), int(b * h); m = max(3, w // 128); ring = np.concatenate([a[max(0, y0 - m):y0, x0:x1].reshape(-1, a.shape[2]), a[y1:y1 + m, x0:x1].reshape(-1, a.shape[2])]); a[y0:y1, x0:x1] = np.median(ring, 0)
    return Image.fromarray(a)


def material(G, name, mi, size):
    m = G.g['materials'][mi]
    def make():
        p = m.get('pbrMetallicRoughness', {}); e = m.get('extensions', {}); out = {'name': f"{name}_{m.get('name', mi)}", 'pbrMetallicRoughness': {'baseColorFactor': p.get('baseColorFactor', [1, 1, 1, 1]), 'metallicFactor': p.get('metallicFactor', 1.0), 'roughnessFactor': p.get('roughnessFactor', 1.0)}}
        def pic(t, kind): im, nm = G.picture(t['index']); im = plain(im.convert('RGB') if kind != 'color' or m.get('alphaMode', 'OPAQUE') == 'OPAQUE' else im.convert('RGBA'), name if name != 'pilot_hat' or mi == 4 else ''); return P.image(f'{name}_{mi}_{kind}', im, 88, size)
        if name == 'shades' and m.get('name') in ('temples', 'earhooks'): return {'name': out['name'], 'pbrMetallicRoughness': {'baseColorFactor': [0.05, 0.05, 0.06, 1], 'metallicFactor': 0.6, 'roughnessFactor': 0.3}}      # plain, without the sample's logos
        if 'baseColorTexture' in p: out['pbrMetallicRoughness']['baseColorTexture'] = pic(p['baseColorTexture'], 'color')
        if 'metallicRoughnessTexture' in p: out['pbrMetallicRoughness']['metallicRoughnessTexture'] = pic(p['metallicRoughnessTexture'], 'mr')
        if 'normalTexture' in m: out['normalTexture'] = pic(m['normalTexture'], 'normal')
        if 'emissiveTexture' in m and any(m.get('emissiveFactor', [0])): out['emissiveTexture'] = pic(m['emissiveTexture'], 'emit'); out['emissiveFactor'] = [1, 1, 1]
        if m.get('alphaMode') == 'MASK': out['alphaMode'] = 'MASK'; out['alphaCutoff'] = 0.4
        if m.get('alphaMode') == 'BLEND' or 'KHR_materials_transmission' in e: out['alphaMode'] = 'BLEND'; c = out['pbrMetallicRoughness']['baseColorFactor']; out['pbrMetallicRoughness']['baseColorFactor'] = [*c[:3], min(c[3], 0.35)]; out['pbrMetallicRoughness']['roughnessFactor'] = 0.06; out['pbrMetallicRoughness']['metallicFactor'] = 0.0
        if m.get('doubleSided'): out['doubleSided'] = True
        if name == 'shades' and 'lens' in m.get('name', ''): out['pbrMetallicRoughness'].update({'baseColorFactor': [0.02, 0.02, 0.03, 0.88], 'roughnessFactor': 0.04})
        if name == 'shades' and 'lens' in m.get('name', ''): out['pbrMetallicRoughness'] = {'baseColorFactor': [0.015, 0.015, 0.02, 0.9], 'metallicFactor': 0.0, 'roughnessFactor': 0.04}; out['alphaMode'] = 'BLEND'
        return out
    return P.material(f'{name}{mi}', make)


for name, path, size, yaw, tex in WANT:
    if only and name not in only: continue
    G = Glb(os.path.join(SRC, 'Models', path)); parts = []
    for i, n in enumerate(G.N):
        if 'mesh' not in n or i not in G.W: continue
        for mi, (p, no, uv, idx) in G.bake(n['mesh'], G.W[i]).items():
            mm = G.g['materials'][mi]; nm = mm.get('name', ''); t = mm.get('pbrMetallicRoughness', {}).get('baseColorTexture', {}).get('extensions', {}).get('KHR_texture_transform')
            if t: uv = uv * np.array(t.get('scale', [1, 1])) + np.array(t.get('offset', [0, 0]))
            if (name, nm) in (('cone', 'Plane Material'), ('cone', 'BulbMaterial'), ('toy_car', 'Fabric'), ('pilot_hat', 'RubberWoodMat'), ('pilot_hat', 'HoseMat')): continue
            tri = idx.reshape(-1, 3); c = p[tri].mean(1)
            if name == 'cone': tri = tri[c[:, 0] < 0]        # one of the pair
            if name == 'pilot_hat': tri = tri[c[:, 1] > PILOT]
            if not len(tri): continue
            ids, back = np.unique(tri.reshape(-1), return_inverse=True); p, no, uv, idx = p[ids], no[ids], uv[ids], back.reshape(-1)
            parts.append([p, no, uv, idx, mi])
    allp = np.concatenate([q[0][q[3]] for q in parts]); lo, hi = allp.min(0), allp.max(0); k = size / (hi - lo).max() if size else 1.0; mid = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
    P.mesh(name, [((p - mid) * k, no, uv, idx, material(G, name, mi, tex)) for p, no, uv, idx, mi in parts]); print(name, P.info[name], [G.g['materials'][q[4]].get('name') for q in parts])
P.save('things')
