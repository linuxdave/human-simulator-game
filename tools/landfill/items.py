"""The things people throw away. Photographed models by Poly Haven (CC0) are taken apart, made plainer in three steps and given a page each in one picture book; what they did not have is modelled here.
Blender -b --factory-startup -P tools/landfill/items.py -- extract <folder with the models> name...      one part of the models, so that several can run at once
Blender -b --factory-startup -P tools/landfill/items.py -- book <folder with the models> <folder with the surfaces>      the pictures, once all of them are done"""
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import bmesh, bpy

ITEMS = os.path.join(BUILD, 'items'); os.makedirs(ITEMS, exist_ok=True)
# name: (model, parts whose names begin so, triangles near by)
THINGS = {
    'bag': ('trashbag', None, 900), 'bag_soil': ('compost_bag_02', None, 700), 'sack': ('cement_bag', None, 300), 'carton': ('cardboard_box_01', None, 650), 'crate': ('wooden_crate_01', None, 620), 'basket_a': ('plastic_crate_01', None, 1300), 'basket_b': ('plastic_crate_02', None, 1100), 'basket_c': ('plastic_crate_03', None, 1300),
    'tub': ('industrial_pastic_container', ['industrial_pastic_container'], 700), 'tray': ('plastic_container', None, 700), 'drum_a': ('Barrel_01', None, 560), 'drum_b': ('Barrel_02', None, 560), 'drum_c': ('barrel_03', None, 560), 'tyre': ('old_tyre', None, 900), 'rim': ('rusted_wheel_rim_01', None, 1100),
    'can': ('can_rusted', None, 200), 'tin_a': ('russian_food_cans_01', ['russian_food_cans_01_can_cond'], 120), 'tin_b': ('russian_food_cans_01', ['russian_food_cans_01_can_fish'], 120), 'tin_c': ('cleaner_tin_01', None, 180), 'oil': ('oil_tin', None, 260), 'jug': ('plastic_bottle_gallon', None, 420), 'bleach': ('bleach_bottle', None, 240), 'cleaner': ('multi_cleaner_5_litre', None, 320), 'spray': ('all_purpose_cleaner', None, 300),
    'canister': ('plastic_jerrycan', None, 480), 'canister_b': ('metal_jerrycan_green', None, 620), 'bed': ('old_bed_frame', None, 3400), 'daybed': ('vintage_day_bed', None, 1900), 'sofa_a': ('Sofa_01', None, 1900), 'sofa_b': ('sofa_02', None, 1500), 'lounge': ('mid_century_lounge_chair', None, 1900), 'chair_a': ('GreenChair_01', None, 1500), 'chair_b': ('SchoolChair_01', None, 1400), 'chair_c': ('plastic_monobloc_chair_01', None, 1600), 'chair_d': ('painted_wooden_chair_01', None, 724),
    'drawers': ('drawer_cabinet', None, 2200), 'shelf': ('wooden_bookshelf_worn', None, 1500), 'desk': ('metal_office_desk', None, 1700), 'cabinet': ('painted_wooden_cabinet', None, 1300), 'nightstand': ('ClassicNightstand_01', None, 900), 'tv_a': ('Television_01', None, 1000), 'tv_b': ('television_02', None, 1000), 'microwave': ('vintage_microwave', None, 1100), 'stove': ('electric_stove', None, 2000), 'aircon': ('exterior_aircon_unit', ['exterior_aircon_unit_rusted'], 1600), 'console': ('ClassicConsole_01', None, 1500),
    'gnome': ('garden_gnome', None, 1500), 'duck': ('rubber_duck_toy', None, 1100), 'plunger': ('plunger', None, 700), 'car': ('covered_car', None, 6500), 'barrier': ('concrete_road_barrier_02', None, 1300), 'trolley': ('hand_truck', None, 2200), 'rack': ('worn_metal_rack', None, 1500), 'wicker': ('wicker_basket_01', None, 1300), 'cushion': ('throw_pillows_01', ['throw_pillows_01_pillow01'], 420), 'bucket': ('wooden_bucket_01', None, 700), 'football': ('dirty_football', None, 460), 'rat': ('street_rat', None, 1500), 'slippery': ('WetFloorSign_01', None, 228),
    'cupboard': ('utility_box_01', None, 700), 'suitcase': ('vintage_suitcase', ['vintage_suitcase_01'], 1300), 'banana': ('bananas', ['bananas_a'], 220), 'armchair': ('modern_arm_chair_01', None, 2000), 'spade': ('rusted_spade_01', None, 420), 'can_bin': ('metal_trash_can', ['metal_trash_can', '!_rust'], 1600), 'generator': ('portable_generator', ['portable_generator'], 2600), 'can_water': ('watering_can_metal_01', None, 900),
}
SORTS = ['tins', 'card', 'plastic', 'glass', 'paper', 'cans']          # pictures that litter.py takes of what has been sorted
GENERAL = ['enamel', 'cardboard', 'newspaper', 'ticking', 'film', 'cloth', 'plastic', 'rust', 'planks', 'china', 'poop', 'pizza', 'label', 'foil', 'earth', 'tin']          # pages that anything may use, painted here
ACROSS, DOWN, TILE = 11, 9, 512


def to_mesh(g, name='m'):
    me = bpy.data.meshes.new(name); key = np.round(g.p * 20000).astype(int); u, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); back = back.ravel(); t = back[g.t]; ok = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2]); t = t[ok]; src = g.t[ok]
    s = np.sort(t, axis=1); _, keep = np.unique(s, axis=0, return_index=True); keep.sort(); t = t[keep]; src = src[keep]; n = len(t); me.vertices.add(len(u)); me.vertices.foreach_set('co', g.p[first].astype(np.float32).ravel()); me.loops.add(n * 3); me.loops.foreach_set('vertex_index', t.astype(np.int32).ravel()); me.polygons.add(n); me.polygons.foreach_set('loop_start', np.arange(0, n * 3, 3, dtype=np.int32)); me.polygons.foreach_set('material_index', np.round(g.page[src[:, 0]]).astype(np.int32))
    c = src.ravel()
    for nm, v in (('uv', g.uv[c]), ('a', np.stack([g.gloss[c], g.c[c, 0]], 1)), ('b', g.c[c, 1:3])): l = me.uv_layers.new(name=nm); l.data.foreach_set('uv', v.astype(np.float32).ravel())
    me.update(calc_edges=True); return me


def from_mesh(me, bend=48.0):
    me.calc_loop_triangles(); n = len(me.loop_triangles); lo = np.empty(n * 3, np.int32); me.loop_triangles.foreach_get('loops', lo); pi = np.empty(n, np.int32); me.loop_triangles.foreach_get('polygon_index', pi); mi = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get('material_index', mi); v = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', v); v = v.reshape(-1, 3).astype(float); lv = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', lv); vi = lv[lo]
    def layer(nm): a = np.empty(len(me.loops) * 2, np.float32); me.uv_layers[nm].data.foreach_get('uv', a); return a.reshape(-1, 2)[lo].astype(float)
    uv, a, b = layer('uv'), layer('a'), layer('b'); T = vi.reshape(-1, 3); fn = np.cross(v[T[:, 1]] - v[T[:, 0]], v[T[:, 2]] - v[T[:, 0]]); size = np.linalg.norm(fn, axis=1); unit = fn / np.maximum(size[:, None], 1e-12); near = [[] for _ in range(len(v))]
    for f, q in enumerate(T.tolist()):
        for i in q: near[i].append(f)
    lim = math.cos(math.radians(bend)); N = np.zeros((n * 3, 3)); ul = unit
    for f in range(n):
        for k in range(3):
            q = near[T[f, k]]; d = ul[q] @ ul[f]; m = d > lim; s = (fn[q] * m[:, None]).sum(0); l = math.sqrt(s @ s); N[f * 3 + k] = s / l if l > 1e-12 else ul[f]
    page = np.repeat(mi[pi], 3).astype(float); key = np.hstack([vi[:, None].astype(float), np.round(N * 60), np.round(uv * 8192), page[:, None], np.round(np.hstack([a, b]) * 255)]); _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); g = Geo(); good = size > 1e-12
    g.put(v[vi[first]], N[first], uv[first], back.ravel().reshape(-1, 3)[good], page[first], np.stack([a[first, 1], b[first, 0], b[first, 1]], 1), a[first, 0]); return g


def plainer(g, target, bend=48.0):
    """The same thing with about so many triangles."""
    me = to_mesh(g); o = bpy.data.objects.new('p', me); bpy.context.scene.collection.objects.link(o); n = len(me.polygons)
    if target < n: m = o.modifiers.new('d', 'DECIMATE'); m.ratio = target / n; m.use_collapse_triangulate = True
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); out = bpy.data.meshes.new_from_object(e); r = from_mesh(out, bend); bpy.data.objects.remove(o); bpy.data.meshes.remove(me); bpy.data.meshes.remove(out); return r


def keep(name, g, near):
    """In three grades: near by, across the yard, from the city."""
    sizes = []
    for i, t in enumerate((near, max(near * 0.20, 36), max(near * 0.045, 14))): q = plainer(g, t); save(os.path.join(ITEMS, '%s_%d.npz' % (name, i)), q); sizes.append(q.tris())
    return sizes


def extract(folder, names):
    for name in names:
        model, parts, near = THINGS[name]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.join(folder, model, model + '.gltf')); obs = [o for o in bpy.data.objects if o.type == 'MESH' and (parts is None or any(o.name.startswith(p) for p in parts) and not any(p[0] == '!' and p[1:] in o.name for p in parts))]; g = Geo(); mats = []; mirror = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)
        for o in obs:
            me = o.data; me.calc_loop_triangles(); n = len(me.loop_triangles); v = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', v); W = np.array(o.matrix_world); v = (v.reshape(-1, 3) @ W[:3, :3].T + W[:3, 3]) @ mirror.T; lo = np.empty(n * 3, np.int32); me.loop_triangles.foreach_get('loops', lo); lv = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', lv); pi = np.empty(n, np.int32); me.loop_triangles.foreach_get('polygon_index', pi); mi = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get('material_index', mi); uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)[lo].astype(float); uv[:, 1] = 1 - uv[:, 1]; ids = []
            for s in o.material_slots:
                if s.material.name not in mats: mats.append(s.material.name)
                ids.append(mats.index(s.material.name))
            pg = np.repeat(np.array(ids)[mi[pi]], 3).astype(float); tri = np.arange(n * 3).reshape(-1, 3); tri = tri if np.linalg.det(W[:3, :3]) > 0 else tri[:, ::-1]; g.put(v[lv[lo]], np.tile([0, 1.0, 0], (n * 3, 1)), uv, tri, pg)
        lo, hi = g.box(); g.p -= np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2]); pics = []
        for m in mats:
            nodes = bpy.data.materials[m].node_tree; b = next(x for x in nodes.nodes if x.type == 'BSDF_PRINCIPLED')
            def back(s):          # the picture that feeds an input, through whatever stands between them
                todo = [l.from_node for l in s.links]
                while todo:
                    x = todo.pop(0)
                    if x.type == 'TEX_IMAGE': return os.path.basename(bpy.path.abspath(x.image.filepath))
                    todo += [l.from_node for i in x.inputs for l in i.links]
                return None
            pics.append({'material': m, 'color': back(b.inputs['Base Color']), 'normal': back(b.inputs['Normal']), 'arm': back(b.inputs['Roughness']) or back(b.inputs['Metallic'])})
        got = keep(name, g, near); json.dump({'model': model, 'pages': pics, 'size': [round(float(x), 3) for x in (hi - lo)], 'tris': got}, open(os.path.join(ITEMS, name + '.json'), 'w')); print('ITEM %-12s %-30s %s tris, %d pages, %.2f x %.2f x %.2f' % (name, model, got, len(pics), *(hi - lo)), flush=True)


# --- the picture book --------------------------------------------------------------------------------------------------------------
def read(path, size=TILE):
    import OpenImageIO as oiio
    b = oiio.ImageBuf(path); a = b.get_pixels(oiio.FLOAT); a = a[..., :3] if a.shape[2] >= 3 else np.repeat(a[..., :1], 3, 2)
    while a.shape[0] > size: a = (a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]) / 4
    return a


def grain(cells, seed, octaves=5, size=TILE):
    """Noise from 0 to 1 that goes on at the edges of a picture."""
    r = np.random.default_rng(seed); s = np.zeros((size, size)); w = 0
    for o in range(octaves):
        c = cells * 2 ** o
        if c > size // 2: break
        k = r.random((c, c)); x = np.arange(size) * c / size; i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f); i1 = (i + 1) % c; a = k[i][:, i] * (1 - f)[None] + k[i][:, i1] * f[None]; b = k[i1][:, i] * (1 - f)[None] + k[i1][:, i1] * f[None]; s += (a * (1 - f)[:, None] + b * f[:, None]) * 0.5 ** o; w += 0.5 ** o
    return s / w


def bumps(h, k):
    """The relief of a height picture as a normal map; green up, as in all the others."""
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; n = np.dstack([-gx, gy, np.ones_like(h)]); return n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5


def ss(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def paint(name, surf):
    """One of the pages that anything may use: colour, relief, roughness, metal."""
    S = TILE; y, x = np.mgrid[0:S, 0:S] / S; n1, n2, n3 = grain(4, 1), grain(9, 2), grain(40, 3, 3); one = np.ones((S, S)); flat = np.dstack([one * 0.5, one * 0.5, one]); rgb = lambda *c: np.ones((S, S, 3)) * np.array(c); mix = lambda a, b, t: a * (1 - t[..., None]) + b * t[..., None]; col, nor, ro, me = rgb(0.8, 0.8, 0.8), flat, one * 0.7, one * 0.0
    if name == 'enamel':
        col = mix(rgb(0.90, 0.90, 0.87), rgb(0.62, 0.58, 0.48), ss(0.52, 0.80, n1) * 0.6); rust = ss(0.70, 0.76, n2 * 0.75 + n3 * 0.25) ; runs = ss(0.60, 0.8, grain(24, 7, 2)[:1].repeat(S, 0) * 0.8 + n1 * 0.25) * 0.55; col = mix(mix(col, rgb(0.50, 0.33, 0.18), runs * ss(0.3, 0.8, n3)), rgb(0.36, 0.17, 0.08), rust); nor = bumps(rust * 0.6 + n3 * 0.05, 3.0); ro = 0.34 + 0.4 * rust + 0.25 * runs
    elif name == 'cardboard': r = 0.5 + 0.5 * np.sin(x * S * 2 * math.pi / 8); st = ss(0.40, 0.85, n1); col = mix(rgb(0.62, 0.47, 0.32), rgb(0.40, 0.29, 0.19), st * 0.8) * (0.90 + 0.10 * r + 0.10 * (n3 - 0.5))[..., None]; nor = bumps(r * 0.3 + n2, 1.2); ro = one * 0.92
    elif name == 'newspaper':
        col = rgb(0.80, 0.77, 0.69); ink = np.zeros((S, S)); r = np.random.default_rng(3)
        for c in range(4):
            a, b = int((c + 0.08) * S / 4), int((c + 0.92) * S / 4); q = 14
            while q < S - 16:
                kind = r.random()
                if kind < 0.10: h = r.integers(50, 90); e = min(q + h, S - 8); ink[q:e, a:b] = np.maximum(ink[q:e, a:b], 0.25 + 0.6 * grain(6, int(q + c * 97), 4)[q:e, a:b]); q += h + 8
                elif kind < 0.20:
                    for w in range(r.integers(1, 3)):
                        z = a
                        while z < b - 12: l = r.integers(8, 26); ink[q:q + 9, z:min(z + l, b)] = 0.85; z += l + 5
                        q += 14
                else:
                    z = a
                    while z < b - 3: l = r.integers(3, 12); ink[q:q + 3, z:min(z + l, b)] = 0.62; z += l + 3
                    q += 6
        col = mix(col, rgb(0.10, 0.10, 0.11), ink[:S, :S]); col = mix(col, rgb(0.50, 0.41, 0.27), ss(0.5, 0.75, n1) * 0.55); nor = bumps(n1 * 2 + n2, 1.6); ro = one * 0.9
    elif name == 'ticking': st = (np.abs(((x * 16) % 1) - 0.5) < 0.16) | (np.abs(((x * 16) % 1) - 0.08) < 0.03); q = np.minimum(np.abs(((x * 4) % 1) - 0.5), np.abs(((y * 4) % 1) - 0.5)); but = np.exp(-((((x * 4) % 1) - 0.5) ** 2 + (((y * 4) % 1) - 0.5) ** 2) * 60); col = mix(rgb(0.80, 0.76, 0.66), rgb(0.30, 0.38, 0.52), st * 0.8); col = mix(col, rgb(0.52, 0.38, 0.20), ss(0.50, 0.68, n1) * 0.7) * (1 - 0.45 * but)[..., None]; nor = bumps(-but * 6 + n3 * 0.4 + n1, 1.8); ro = one * 0.95
    elif name == 'film': h = np.abs(grain(7, 11, 4) - 0.5) * 2; h2 = np.abs(grain(16, 12, 3) - 0.5) * 2; col = rgb(0.80, 0.80, 0.80) * (0.8 + 0.4 * h)[..., None]; nor = bumps(-h * 5 - h2 * 2, 2.6); ro = 0.26 + 0.2 * h2
    elif name == 'cloth': w = 0.5 + 0.25 * np.sin(x * S * math.pi / 2) + 0.25 * np.sin(y * S * math.pi / 2); col = rgb(0.82, 0.80, 0.78) * (0.72 + 0.28 * w + 0.35 * (n1 - 0.5))[..., None]; nor = bumps(grain(5, 21, 3) * 9 + w * 0.3, 1.4); ro = one * 0.97
    elif name == 'plastic': col = rgb(0.86, 0.86, 0.86) * (0.86 + 0.22 * n1)[..., None]; col = mix(col, rgb(0.42, 0.36, 0.28), ss(0.62, 0.86, n2) * 0.45); nor = bumps(n3, 0.5); ro = 0.42 + 0.3 * n2
    elif name in ('rust', 'planks'):
        d = {'rust': 'rusty_metal_02', 'planks': 'wood_planks_dirt'}[name]; ext = lambda k: next(os.path.join(surf, d, f) for f in os.listdir(os.path.join(surf, d)) if f.startswith(k)); col = read(ext('color')); nor = read(ext('normal')); arm = read(ext('arm')); col = col * (0.3 + 0.7 * arm[..., :1]); ro = arm[..., 1]; me = arm[..., 2]
        if name == 'rust': col = mix(col, read(os.path.join(surf, 'rust_coarse_01', next(f for f in os.listdir(os.path.join(surf, 'rust_coarse_01')) if f.startswith('color')))), ss(0.42, 0.62, n1)); ro = np.maximum(ro, 0.7); me = me * 0.2
    elif name == 'china': col = mix(rgb(0.93, 0.93, 0.90), rgb(0.60, 0.50, 0.30), ss(0.58, 0.86, n1) * 0.55); col = mix(col, rgb(0.30, 0.22, 0.12), ss(0.74, 0.84, n2) * 0.6); nor = bumps(n1, 0.5); ro = 0.14 + 0.5 * ss(0.55, 0.85, n2)
    elif name == 'poop':
        h = grain(8, 31, 4); c = np.random.default_rng(8); corn = np.zeros((S, S)); nuts = np.zeros((S, S))
        for i in range(26):
            u, v = c.random(2); a = c.random() * 6.28; dx = (x - u + 0.5) % 1 - 0.5; dy = (y - v + 0.5) % 1 - 0.5; X = dx * math.cos(a) + dy * math.sin(a); Y = -dx * math.sin(a) + dy * math.cos(a); q = (X / 0.021) ** 2 + (Y / 0.015) ** 2; (corn if i < 9 else nuts)[:] = np.maximum(corn if i < 9 else nuts, np.clip(1.25 - q, 0, 1))
        col = mix(rgb(0.34, 0.185, 0.075), rgb(0.18, 0.09, 0.035), ss(0.35, 0.7, h)); col = mix(col, rgb(0.44, 0.26, 0.11), ss(0.62, 0.8, n3) * 0.6); col = mix(col, rgb(0.90, 0.68, 0.14), ss(0.1, 0.5, corn)); col = mix(col, rgb(0.24, 0.12, 0.05), ss(0.1, 0.5, nuts)); nor = bumps(h * 7 + corn * 1.3 + nuts * 1.2 + n3 * 0.7, 1.7); ro = 0.22 + 0.3 * n2
    elif name == 'pizza':
        u, v = x - 0.5, y - 0.5; r = np.hypot(u, v); a = np.arctan2(v, u); col = rgb(0.86, 0.80, 0.68); ring = (r < 0.40) & (r > 0.375); col = mix(col, rgb(0.72, 0.12, 0.09), (((np.abs(u) > 0.44) | (np.abs(v) > 0.44)) & (((x + y) * 14) % 1 < 0.5)) * 1.0); col = mix(col, rgb(0.72, 0.12, 0.09), ring * 1.0); sl = (np.abs(u) < (0.30 - v) * 0.55) & (v < 0.24) & (v > -0.27); col = mix(col, rgb(0.93, 0.70, 0.24), sl * 1.0); col = mix(col, rgb(0.62, 0.36, 0.14), ((v < -0.21) & (v > -0.29) & (np.abs(u) < 0.31)) * 1.0)
        for cx, cy in ((-0.10, -0.12), (0.10, -0.10), (0.0, 0.03), (-0.02, 0.15), (0.16, -0.17)): col = mix(col, rgb(0.66, 0.10, 0.06), (np.hypot(u - cx, v - cy) < 0.047) * 1.0)
        col = mix(col, rgb(0.42, 0.30, 0.17), ss(0.55, 0.72, n1) * 0.65); nor = bumps(n1 * 2, 1.0); ro = 0.75 + 0.15 * n2
    elif name == 'label': band = ((y * 4) % 1); st = ((x * 6 + 0.35 * np.sin(y * 25.13)) % 1) < 0.42; col = mix(rgb(0.88, 0.88, 0.86), rgb(0.98, 0.98, 0.98) * 0.35, st * 0.9); col = mix(col, rgb(0.92, 0.90, 0.80), ((band > 0.36) & (band < 0.60)) * 1.0); nor = bumps(n1, 0.8); ro = 0.30 + 0.2 * n2; me = one * 0.45
    elif name == 'foil': h = np.abs(grain(10, 41, 4) - 0.5) * 2; col = rgb(0.86, 0.86, 0.88) * (0.75 + 0.5 * h)[..., None]; nor = bumps(-h * 7, 2.4); ro = 0.20 + 0.25 * n2; me = one * 0.75
    elif name == 'earth': d = os.path.join(surf, 'brown_mud_03'); f = lambda k: read(os.path.join(d, next(q for q in os.listdir(d) if q.startswith(k)))); col = f('color') * 0.95; nor = f('normal'); ro = f('arm')[..., 1]
    elif name == 'tin': h = 0.5 + 0.5 * np.sin(y * 2 * math.pi * 24); col = mix(rgb(0.72, 0.72, 0.71), rgb(0.42, 0.24, 0.12), ss(0.52, 0.72, n1 * 0.6 + n3 * 0.4)); nor = bumps(h * 0.8 + n1, 1.3); ro = 0.35 + 0.45 * ss(0.5, 0.7, n1); me = 0.8 - 0.7 * ss(0.5, 0.7, n1)
    return np.clip(col, 0, 1), nor, np.clip(ro, 0.05, 1), np.clip(me, 0, 1)


def webp(path, im, quality):
    h, w, c = im.shape; full = np.ones((h, w, 4), np.float32); full[..., :c] = np.clip(im, 0, 1); o = bpy.data.images.new('out', w, h, alpha=True); o.alpha_mode = 'CHANNEL_PACKED'; o.pixels.foreach_set(full[::-1].ravel()); o.file_format = 'WEBP'; o.save(filepath=path, quality=quality); bpy.data.images.remove(o)


def book(models, surfaces):
    pages = {k: i for i, k in enumerate(GENERAL)}; own = {}; todo = []
    for name in THINGS:
        info = json.load(open(os.path.join(ITEMS, name + '.json'))); own[name] = []
        for q in info['pages']:
            key = info['model'] + '|' + q['color']
            if key not in pages: pages[key] = len(pages); todo.append((pages[key], info['model'], q))
            own[name].append(pages[key])
    pages['bag, pale'] = len(pages); assert len(pages) <= ACROSS * DOWN, len(pages); C = np.ones((DOWN * TILE, ACROSS * TILE, 3)) * 0.5; S = np.ones((DOWN * TILE, ACROSS * TILE, 4)) * 0.5
    def lay(i, col, nor, ro, me): y, x = (i // ACROSS) * TILE, (i % ACROSS) * TILE; C[y:y + TILE, x:x + TILE] = col; S[y:y + TILE, x:x + TILE] = np.dstack([ro, nor[..., 1], me, nor[..., 0]])
    for i, k in enumerate(GENERAL): lay(i, *paint(k, surfaces))
    for i, model, q in todo:
        at = os.path.join(models, model, 'textures'); col = read(os.path.join(at, q['color'])); nor = read(os.path.join(at, q['normal'])) if q['normal'] else np.ones((TILE, TILE, 3)) * np.array([0.5, 0.5, 1.0]); arm = read(os.path.join(at, q['arm'])) if q['arm'] else np.ones((TILE, TILE, 3)) * np.array([1.0, 0.7, 0.0]); lay(i, col * (0.35 + 0.65 * arm[..., :1]), nor, arm[..., 1], arm[..., 2])
    lit = os.path.join(BUILD, 'litter.npz')
    if os.path.exists(lit):          # the ground of the dump, taken from above by litter.py, for the insides of the heaps
        z = np.load(lit); half = lambda a: (lambda b: (b[0::2, 0::2] + b[1::2, 0::2] + b[0::2, 1::2] + b[1::2, 1::2]) / 4)(a.astype(np.float32)); pages['litter'] = len(pages); lay(pages['litter'], half(z['color']), np.dstack([half(z['nx']), half(z['ny']), half(z['ny'])]), half(z['rough']), half(z['rough']) * 0)
    for k in SORTS:          # what has been sorted; always behind everything else, so that no page changes its number
        f = os.path.join(BUILD, 'sorted_%s.npz' % k)
        if os.path.exists(f): z = np.load(f); half = lambda a: (lambda b: (b[0::2, 0::2] + b[1::2, 0::2] + b[0::2, 1::2] + b[1::2, 1::2]) / 4)(a.astype(np.float32)); pages['sorted ' + k] = len(pages); assert len(pages) <= ACROSS * DOWN; lay(pages['sorted ' + k], half(z['color']), np.dstack([half(z['nx']), half(z['ny']), half(z['ny'])]), half(z['rough']), half(z['metal']))
    if os.path.exists(lit): L_ = half(z0['color']) if (z0 := np.load(lit)) else None; m_ = float((L_ @ [0.3, 0.59, 0.11]).mean()); pages['spots'] = len(pages); lay(pages['spots'], np.clip((L_ / m_) ** 0.8 * 0.60, 0, 1), np.dstack([half(z0['nx']), half(z0['ny']), half(z0['ny'])]), half(z0['rough']), half(z0['rough']) * 0)          # the same, pale: far heaps have their own colours, and this is what is lying about in them
    t = os.path.join(models, 'trashbag', 'textures', 'trashbag_%s_1k.jpg'); arm = read(t % 'arm'); lum = read(t % 'diff').mean(2); lay(pages['bag, pale'], (0.42 + 0.50 * arm[..., :1] ** 1.4) * (0.82 + 0.9 * np.clip(lum - 0.04, 0, 0.3))[..., None] * np.ones(3), read(t % 'nor_gl'), arm[..., 1] * 0.8, arm[..., 2])
    out = os.path.join(ROOT, 'assets', 'landfill'); os.makedirs(out, exist_ok=True); webp(os.path.join(out, 'things_color.webp'), C, 86); webp(os.path.join(out, 'things_surface.webp'), S, 84)
    json.dump({'general': {k: pages[k] for k in GENERAL}, 'pale': pages['bag, pale'], 'litter': pages.get('litter', 14), 'spots': pages.get('spots', 5), 'own': own, 'sorted': {k: pages['sorted ' + k] for k in SORTS if 'sorted ' + k in pages}, 'across': ACROSS, 'down': DOWN, 'sources': {k: v for k, v in pages.items() if '|' in k}}, open(os.path.join(ITEMS, 'pages.json'), 'w'), indent=1); print('BOOK %d pages of %d' % (len(pages), ACROSS * DOWN))


if __name__ == '__main__' and '--' in sys.argv:
    a = sys.argv[sys.argv.index('--') + 1:]
    if a[0] == 'extract': extract(a[1], a[2:])
    elif a[0] == 'names': print('NAMES ' + ' '.join(THINGS))
    elif a[0] == 'book': book(a[1], a[2])
