"""Furniture and lost property for the turtles, and two silly hats: more models from the Khronos glTF Sample Assets (CC0 and CC BY 4.0).
   python3 make_lost.py <sample assets folder> <project folder>      ->  assets/lost
The tools are those of make_things.py."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
src = open(os.path.join(HERE, 'make_things.py')).read().split('for name, path, size, yaw, tex in WANT:')[0].replace('assets/things', 'assets/lost'); exec(src)
LOGOS['camera'] = [(.505, .375, .575, .525)]; _plain = plain
def plain(im, name): return _plain(im, name if name != 'camera' or TRIPOD else '')
WANT = [('armchair', 'ChairDamaskPurplegold/glTF-Binary/ChairDamaskPurplegold.glb', 1.12, 512, None), ('camera', 'AntiqueCamera/glTF-Binary/AntiqueCamera.glb', 0.21, 1024, None), ('teacup', 'DiffuseTransmissionTeacup/glTF-Binary/DiffuseTransmissionTeacup.glb', 2.6, 512, None), ('barn_lamp', 'AnisotropyBarnLamp/glTF-Binary/AnisotropyBarnLamp.glb', 2.0, 512, None),
        ('vase', 'GlassVaseFlowers/glTF-Binary/GlassVaseFlowers.glb', 2.0, 512, ('Flowers1', 'GlassAlpha')), ('glass_lamp', 'StainedGlassLamp/glTF/StainedGlassLamp.gltf', 1.25, 1024, None), ('lampshade', 'StainedGlassLamp/glTF/StainedGlassLamp.gltf', 1.62, 1024, ('stainedglass', 'redgems', 'grill')), ('teacup_hat', 'DiffuseTransmissionTeacup/glTF-Binary/DiffuseTransmissionTeacup.glb', 4.4, 512, None)]
TRIPOD = False
for name, path, k, tex_, keep in WANT:
    G = Glb(os.path.join(SRC, 'Models', path)); parts = []
    for i, n in enumerate(G.N):
        if 'mesh' not in n or i not in G.W: continue
        for mi, (p, no, uv, idx) in G.bake(n['mesh'], G.W[i]).items():
            nm = G.g['materials'][mi].get('name', '')
            if nm == 'label' or keep and n.get('name') not in keep and nm not in keep: continue
            t = G.g['materials'][mi].get('pbrMetallicRoughness', {}).get('baseColorTexture', {}).get('extensions', {}).get('KHR_texture_transform'); uv = uv * np.array(t.get('scale', [1, 1])) + np.array(t.get('offset', [0, 0])) if t else uv; parts.append([p, no, uv, idx, mi])
    allp = np.concatenate([q[0][q[3]] for q in parts]); lo, hi = allp.min(0), allp.max(0); mid = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) if name != 'barn_lamp' else np.zeros(3); out = []
    for p, no, uv, idx, mi in parts:
        TRIPOD = name == 'camera' and mi == 1; m = material(G, name if name != 'lampshade' else 'glass_lamp', mi, tex_); q = P.mats[m]
        if q['name'].endswith(('amberbeads', 'redgems')): q['pbrMetallicRoughness'] = {'baseColorFactor': [.95, .45, .06, 1] if 'amber' in q['name'] else [.75, .02, .03, 1], 'metallicFactor': 0, 'roughnessFactor': .12}; q.pop('alphaMode', None)
        if q['name'].endswith('stainedglass'): q['alphaMode'] = 'MASK'; q['alphaCutoff'] = .4; q['doubleSided'] = True; q['pbrMetallicRoughness']['baseColorFactor'] = [1, 1, 1, 1]
        if q['name'].endswith('GlassAlpha'): q['pbrMetallicRoughness'] = {'baseColorFactor': [.75, .9, .85, .28], 'metallicFactor': 0, 'roughnessFactor': .05}
        out.append(((p - mid) * k, no, uv, idx, m))
    P.mesh(name, out); print(name, P.info[name], [P.mats[q[4]]['name'] for q in out])
P.save('lost'); print(len(P.images), 'pictures')
