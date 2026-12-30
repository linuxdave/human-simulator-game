"""A look at a figure on the bench, with the colours it will have: one picture, from as many sides as one likes.
   from odd_look import view; view('file.png', [dict(p, t, n, c=light, r=dull, m=metal, e=glow)], [(yaw, pitch, how far, at what height)])"""
import math, os
import numpy as np


def view(to, things, eyes, size=(640, 800), samples=32, tall=1.15, lens=60, sky=0.55, plain=False):
    import bpy, mathutils
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene
    try:
        import addon_utils; addon_utils.enable('cycles'); s.render.engine = 'CYCLES'; c = bpy.context.preferences.addons['cycles'].preferences; c.compute_device_type = 'METAL'; c.get_devices()
        for d in c.devices: d.use = d.type != 'CPU'
        s.cycles.device = 'GPU'; s.cycles.samples = samples; s.cycles.use_denoising = True
    except Exception as e: print('no cycles', e)
    Z = lambda v: (float(v[0]), float(-v[2]), float(v[1]))
    for i, q in enumerate(things):
        p, t, n = q['p'], q['t'], q['n']; m = bpy.data.meshes.new(f'm{i}'); m.vertices.add(len(p)); m.vertices.foreach_set('co', np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1).ravel().astype(np.float32)); m.loops.add(t.size); m.loops.foreach_set('vertex_index', t.ravel().astype(np.int32)); m.polygons.add(len(t)); m.polygons.foreach_set('loop_start', np.arange(0, t.size, 3, dtype=np.int32)); m.polygons.foreach_set('loop_total', np.full(len(t), 3, np.int32)); m.update()
        m.normals_split_custom_set_from_vertices(np.stack([n[:, 0], -n[:, 2], n[:, 1]], 1))
        mat = bpy.data.materials.new(f'a{i}'); mat.use_nodes = True; T = mat.node_tree; b = T.nodes['Principled BSDF']
        c = np.full((len(p), 3), 0.55, np.float32) if plain else q['c']; k = m.color_attributes.new('c', 'FLOAT_COLOR', 'POINT'); k.data.foreach_set('color', np.hstack([c, np.ones((len(p), 1))]).astype(np.float32).ravel()); a = T.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'c'; T.links.new(a.outputs['Color'], b.inputs['Base Color'])
        k = m.color_attributes.new('s', 'FLOAT_COLOR', 'POINT'); r = q.get('r'); r = np.full(len(p), 0.4) if r is None or plain else r; me = q.get('m'); me = np.zeros(len(p)) if me is None or plain else me; k.data.foreach_set('color', np.stack([r, me, np.zeros(len(p)), np.ones(len(p))], 1).astype(np.float32).ravel()); a = T.nodes.new('ShaderNodeVertexColor'); a.layer_name = 's'; x = T.nodes.new('ShaderNodeSeparateColor'); T.links.new(a.outputs['Color'], x.inputs[0]); T.links.new(x.outputs[0], b.inputs['Roughness']); T.links.new(x.outputs[1], b.inputs['Metallic'])
        if q.get('e') is not None and not plain: k = m.color_attributes.new('e', 'FLOAT_COLOR', 'POINT'); k.data.foreach_set('color', np.hstack([q['e'], np.ones((len(p), 1))]).astype(np.float32).ravel()); a = T.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'e'; T.links.new(a.outputs['Color'], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 1.0
        m.materials.append(mat); o = bpy.data.objects.new(f'o{i}', m); s.collection.objects.link(o)
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (0.62, 0.68, 0.76, 1); w.node_tree.nodes['Background'].inputs[1].default_value = sky
    cam = bpy.data.cameras.new('c'); cam.lens = lens; cam.clip_end = 1e3; cam.clip_start = 0.01; co = bpy.data.objects.new('c', cam); s.collection.objects.link(co); s.camera = co; s.render.resolution_x, s.render.resolution_y = size; s.view_settings.view_transform = 'Standard'; s.render.image_settings.file_format = 'PNG'; out = []; L = []
    for a, e, power, wide in ((-38, 42, 26, 0.7), (65, 15, 8, 1.2), (165, 40, 22, 0.8)): l = bpy.data.lights.new('l', 'AREA'); l.energy = power * tall * tall; l.size = tall * wide; o = bpy.data.objects.new('l', l); s.collection.objects.link(o); L.append((o, a, e))
    for k, (yaw, pitch, far, up) in enumerate(eyes):
        a, e = math.radians(yaw), math.radians(pitch); d = np.array([math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)]); at = np.array([0, up, 0.0]); co.location = Z(at + d * far); co.rotation_euler = mathutils.Vector(Z(d)).to_track_quat('Z', 'Y').to_euler()
        for o, la, le in L: la, le = math.radians(la + yaw), math.radians(le); v = np.array([math.sin(la) * math.cos(le), math.sin(le), math.cos(la) * math.cos(le)]); o.location = Z(np.array([0, tall * 0.5, 0]) + v * tall * 1.8); o.rotation_euler = mathutils.Vector(Z(v)).to_track_quat('Z', 'Y').to_euler()
        s.render.filepath = f'{to}.{k}.png'; bpy.ops.render.render(write_still=True); out.append(s.render.filepath)
    import OpenImageIO as oiio
    A = [oiio.ImageBuf(f).get_pixels(oiio.FLOAT)[..., :3] for f in out]; b = np.concatenate(A, 1); o = oiio.ImageBuf(oiio.ImageSpec(b.shape[1], b.shape[0], 3, 'uint8')); o.set_pixels(oiio.ROI(), np.ascontiguousarray(b.astype(np.float32))); o.write(to)
    for f in out: os.remove(f)
