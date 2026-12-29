"""The scanned furniture, china and plants of The Unplace (Poly Haven, CC0, see licenses/unplace-CC0.txt), made ready for the game.
   Blender -b --factory-startup -P tools/unplace/things.py -- <folder of tools/unplace/fetch.py> [name ...]
What becomes as large as a house in there is rounded first, so that nobody can see where it was flat."""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh, mathutils
from out import *

# out name: (model, which parts of it (their names begin with), rounded how often, size of its pictures, most triangles, leaves?)
THINGS = {
    'bed': ('GothicBed_01', None, 2, 2048, 0, 0), 'lamp': ('Chandelier_01', None, 1, 1024, 0, 0),
    'armchair': ('ArmChair_01', None, 1, 1024, 0, 0), 'greenchair': ('GreenChair_01', None, 1, 1024, 0, 0), 'sofa': ('Sofa_01', None, 1, 1024, 0, 0), 'footstool': ('Ottoman_01', None, 1, 1024, 0, 0), 'barber': ('BarberShopChair_01', None, 1, 1024, 0, 0), 'rocking': ('Rockingchair_01', None, 1, 1024, 0, 0), 'lounge': ('mid_century_lounge_chair', None, 1, 1024, 0, 0),
    'television': ('Television_01', None, 1, 1024, 0, 0), 'clock': ('vintage_grandfather_clock_01', None, 0, 1024, 0, 0), 'suitcase': ('vintage_suitcase', 'vintage_suitcase_01', 1, 1024, 0, 0), 'vase': ('antique_ceramic_vase_01', None, 1, 1024, 0, 0), 'oil_lamp': ('vintage_oil_lamp', 'vintage_oil_lamp', 1, 1024, 0, 0),
    'teapot': ('tea_set_01', 'tea_set_01_tea_pot|tea_set_01_teapot', 1, 2048, 0, 0), 'cup': ('tea_set_01', 'tea_set_01_cup_small_01', 1, 2048, 0, 0), 'saucer': ('tea_set_01', 'tea_set_01_saucer_circular_03', 2, 2048, 0, 0), 'plate': ('tea_set_01', 'tea_set_01_plate_large_circular_03', 2, 2048, 0, 0), 'sugar': ('tea_set_01', 'tea_set_01_sugar_cup_01', 1, 2048, 0, 0),
    'heron': ('desk_lamp_arm_01', None, 0, 1024, 0, 0), 'bust': ('marble_bust_01', None, 2, 2048, 0, 0), 'horse': ('horse_statue_01', None, 1, 1024, 0, 0), 'cat': ('concrete_cat_statue', None, 1, 1024, 0, 0), 'shell': ('lambis_shell', None, 2, 2048, 0, 0), 'cushions': ('throw_pillows_01', None, 2, 1024, 0, 0), 'mirror': ('ornate_mirror_01', None, 1, 1024, 0, 0), 'frame': ('fancy_picture_frame_02', None, 0, 1024, 0, 0), 'candles': ('brass_candleholders', 'brass_candleholder_03', 0, 1024, 0, 0),
    'croissant': ('croissant', None, 2, 1024, 0, 0), 'cake': ('strawberry_chocolate_cake', None, 1, 1024, 0, 0), 'ladder': ('wooden_ladder', None, 0, 1024, 0, 0), 'projector': ('filmstrip_projector_8mm', None, 0, 1024, 0, 0), 'rock': ('namaqualand_boulder_06', None, 0, 2048, 60000, 0), 'moonrock': ('moon_rock_05', None, 1, 1024, 0, 0),
    'quiver_a': ('quiver_tree_01', None, 0, 1024, 0, 1), 'quiver_b': ('quiver_tree_02', None, 0, 1024, 0, 1), 'jacaranda': ('jacaranda_tree', None, 0, 1024, 0, 1),
    'fern_a': ('fern_02', 'fern_02_b', 0, 1024, 0, 1), 'fern_b': ('fern_02', 'fern_02_c', 0, 1024, 0, 1), 'aroid_a': ('anthurium_botany_01', 'anthurium_botany_01_a', 0, 1024, 0, 1), 'aroid_b': ('anthurium_botany_01', 'anthurium_botany_01_b', 0, 1024, 0, 1), 'aroid_c': ('anthurium_botany_01', 'anthurium_botany_01_c', 0, 1024, 0, 1),
    'succulent_a': ('cheiridopsis_succulent', 'cheiridopsis_succulent_d', 0, 1024, 0, 1), 'succulent_b': ('cheiridopsis_succulent', 'cheiridopsis_succulent_e', 0, 1024, 0, 1), 'gazania_a': ('flower_gazania', 'flower_gazania_h', 0, 1024, 0, 1), 'gazania_b': ('flower_gazania', 'flower_gazania_g', 0, 1024, 0, 1), 'iceplant': ('crystalline_iceplant', 'crystalline_iceplant_a', 0, 1024, 0, 1),
}

# their pictures are not needed: glass and flames are made in the game, and other pictures hang in that frame
UNSEEN = ('fancy_picture_frame_02_canvas', 'brass_candleholders_flame', 'vintage_oil_lamp_flame', 'vintage_grandfather_clock_01_glass', 'vintage_oil_lamp_glass')


def rounded(me, times):
    """Rounder, but what is an edge stays one."""
    b = bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5); size = max((max(v.co[i] for v in b.verts) - min(v.co[i] for v in b.verts)) for i in range(3)); bmesh.ops.join_triangles(b, faces=b.faces, cmp_seam=True, cmp_uvs=True, angle_face_threshold=math.radians(35), angle_shape_threshold=math.radians(50)); k = b.edges.layers.float.get('crease_edge') or b.edges.layers.float.new('crease_edge')
    for e in b.edges:
        if len(e.link_faces) != 2: e[k] = 1.0; continue
        a = e.calc_face_angle(0.0); e[k] = float(np.interp(a, [math.radians(38), math.radians(75)], [0.0, 0.85])); e.smooth = a < math.radians(62)
    b.to_mesh(me); b.free(); return size


def read(folder, model, parts):
    bpy.ops.wm.read_factory_settings(use_empty=True); import addon_utils; addon_utils.enable('io_scene_gltf2'); d = os.path.join(folder, 'models', model); f = next(q for q in os.listdir(d) if q.endswith('.gltf')); bpy.ops.import_scene.gltf(filepath=os.path.join(d, f)); out = []
    for o in list(bpy.context.scene.objects):
        if o.type == 'MESH' and (parts is None or any(o.name.startswith(p) for p in parts.split('|'))): out.append(o)
    assert out, (model, parts, [o.name for o in bpy.context.scene.objects]); return d, out


def pages(d, mat):
    """The pictures of one material: colour, bumps, and shadow, dullness and metal."""
    r = {}
    for n in mat.node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image: f = os.path.basename(bpy.path.abspath(n.image.filepath)); r['nor' if '_nor' in f else 'arm' if '_arm' in f or '_rough' in f or '_metal' in f else 'color'] = os.path.join(d, 'textures', f)
    return r


def leaves(p, t, keep, bigger, seed=3):
    """A tree has more leaves than anybody can count: some of them, and each a little larger."""
    n = len(p); up = np.arange(n)
    while True:          # which corners hang together
        a = up[t]; m = a.min(1); new = up.copy(); np.minimum.at(new, t.ravel(), np.repeat(m, 3)); new = new[new]
        if (new == up).all(): break
        up = new
    ids, back = np.unique(up, return_inverse=True); ok = np.random.default_rng(seed).random(len(ids)) < keep; mid = np.zeros((len(ids), 3)); c = np.bincount(back);
    for i in range(3): mid[:, i] = np.bincount(back, p[:, i]) / c
    q = mid[back] + (p - mid[back]) * bigger; return q, t[ok[back[t[:, 0]]]], len(ids), int(ok.sum())


def corners(o, times, most, leafy, name):
    """One object as plain arrays, a list per material."""
    me = o.data
    if times:
        rounded(me, times); m = o.modifiers.new('s', 'SUBSURF'); m.levels = m.render_levels = times; m.uv_smooth = 'PRESERVE_BOUNDARIES'; m.boundary_smooth = 'PRESERVE_CORNERS'
    if most and len(me.polygons) > most: m = o.modifiers.new('d', 'DECIMATE'); m.ratio = most / len(me.polygons)
    g = bpy.context.evaluated_depsgraph_get(); e = o.evaluated_get(g); me = bpy.data.meshes.new_from_object(e, depsgraph=g); me.transform(o.matrix_world); b = bmesh.new(); b.from_mesh(me); bmesh.ops.triangulate(b, faces=b.faces); b.to_mesh(me); b.free()
    if o.matrix_world.determinant() < 0: me.flip_normals()
    if not me.uv_layers: me.uv_layers.new()
    n = len(me.loops); vi = np.empty(n, np.int32); me.loops.foreach_get('vertex_index', vi); co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); nor = np.empty(n * 3, np.float32); me.corner_normals.foreach_get('vector', nor); nor = nor.reshape(-1, 3); uv = np.empty(n * 2, np.float32); me.uv_layers.active.data.foreach_get('uv', uv); uv = uv.reshape(-1, 2); mi = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get('material_index', mi); out = []
    Z = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)
    for k, mat in enumerate(me.materials):
        q = np.flatnonzero(mi == k)
        if not len(q): continue
        l = (q[:, None] * 3 + np.arange(3)).ravel(); P, N, U, vert = Z(co[vi[l]]), Z(nor[l]), uv[l] * [1, -1] + [0, 1], vi[l]
        if leafy and len(q) > 400000:          # a jacaranda, leaf by leaf
            u, back = np.unique(vert, return_inverse=True); p0 = np.zeros((len(u), 3)); p0[back] = P; leaf = 'leaves' in mat.name; p1, t1, a, c = leaves(p0, back.reshape(-1, 3), 0.045 if leaf else 0.10, 3.6 if leaf else 1.0); print(f'  {mat.name}: {c} of {a} pieces'); P = p1[back]; s = np.zeros(len(u), bool); s[t1.ravel()] = True; ok = s[back].reshape(-1, 3).all(1); w = np.repeat(ok, 3); P, N, U = P[w], N[w], U[w]
        key = np.hstack([np.round(P * 1e5), np.round(N * 200), np.round(U * 8192)]).astype(np.int64); _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); T = back.reshape(-1, 3); ok = (T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2]); T = T[ok]; P, N, U = P[first], N[first], U[first]; out.append((mat, P, N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9), U, T))
    return out


def tangents(p, n, u, t):
    a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]; e1, e2 = b - a, c - a; d1, d2 = u[t[:, 1]] - u[t[:, 0]], u[t[:, 2]] - u[t[:, 0]]; r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]; r = np.where(np.abs(r) < 1e-12, 1e-12, r); S = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / r[:, None]; B = (e2 * d1[:, :1] - e1 * d2[:, :1]) / r[:, None]; S /= np.maximum(np.linalg.norm(S, axis=1, keepdims=True), 1e-12); B /= np.maximum(np.linalg.norm(B, axis=1, keepdims=True), 1e-12); A = np.zeros_like(p); C = np.zeros_like(p)
    for i in range(3):
        for j in range(3): np.add.at(A[:, j], t[:, i], S[:, j]); np.add.at(C[:, j], t[:, i], B[:, j])
    A = A - n * np.einsum('ij,ij->i', n, A)[:, None]; l = np.linalg.norm(A, axis=1, keepdims=True); bad = l[:, 0] < 1e-6; A[bad] = np.cross(n[bad], [0.31, 0.77, 0.55]); A /= np.maximum(np.linalg.norm(A, axis=1, keepdims=True), 1e-9); w = np.where(np.einsum('ij,ij->i', np.cross(n, A), C) < 0, -1.0, 1.0); return np.hstack([A, -w[:, None]])      # v runs downwards in Godot


if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]; folder = a[0]; done = set(); part = None
    if len(a) > 1 and '/' in a[1]: part = [int(v) for v in a[1].split('/')]; a = a[:1]
    names = a[1:] or list(THINGS)
    if part: models = sorted({THINGS[n][0] for n in names}); names = [n for n in names if models.index(THINGS[n][0]) % part[1] == part[0]]
    for name in names:
        model, parts, times, size, most, leafy = THINGS[name]; d, obs = read(folder, model, parts); by = {}
        mid = np.array(obs[0].matrix_world.translation) if parts and len(obs) == 1 else np.zeros(3)          # things that were laid out in a row stand by themselves again
        if parts and len(obs) > 1: v = np.array([np.array(o.matrix_world @ mathutils.Vector(c)) for o in obs for c in o.bound_box]); mid = (v.min(0) + v.max(0)) / 2; mid[2] = v[:, 2].min()
        for o in obs:
            for mat, P, N, U, T in corners(o, times, most, leafy, name): by.setdefault(mat.name, []).append((mat, P - np.array([mid[0], mid[2], -mid[1]]), N, U, T))
        S = []
        for k, q in by.items():
            n = np.cumsum([0] + [len(x[1]) for x in q]); P, N, U, T = (np.concatenate([x[i] for x in q]) for i in (1, 2, 3, 4)); T = np.concatenate([x[4] + n[i] for i, x in enumerate(q)]); m = q[0][0]; S.append(dict(name=k, vertex=P, normal=N, uv=U, tangent=tangents(P, N, U, T), index=T)); f = pages(d, m)
            if k in done or k in UNSEEN or 'color' not in f: continue
            done.add(k); c = picture(f['color'], size); edge = os.path.join(d, 'textures', next((q for q in sorted(os.listdir(os.path.join(d, 'textures'))) if q.startswith(k + '_alpha_')), '-')); arm = picture(f['arm'], size) if 'arm' in f else np.dstack([np.ones((size, size)), np.full((size, size), 0.6), np.zeros((size, size))]); n_ = picture(f['nor'], size) if 'nor' in f else np.ones((size, size, 3)) * [0.5, 0.5, 1]; al = picture(edge, size)[..., 0] if os.path.exists(edge) else c[..., 3] if c.shape[2] > 3 else None
            cut = leafy and al is not None and al.min() < 0.3; webp(f'{ASSETS}/scan/{k}_color.webp', np.dstack([c[..., :3], al if cut else arm[..., 0]]), 82); webp(f'{ASSETS}/scan/{k}_surface.webp', np.dstack([arm[..., 1], n_[..., 1], arm[..., 2], n_[..., 0]]), 80); settings(f'assets/unplace/scan/{k}_color.webp', 'cut' if cut else 'color'); settings(f'assets/unplace/scan/{k}_surface.webp')
        raw(name, S, 'scan'); v = np.concatenate([s['vertex'] for s in S]); print(f"THING {name:12} {sum(len(s['index']) for s in S):7} triangles, {[s['name'] for s in S]} {np.round(v.min(0), 2).tolist()} {np.round(v.max(0), 2).tolist()}", flush=True)
