"""A quick look at something on the bench, before it goes into the game: one picture, from as many sides as one likes, with a soft studio light and something like latex.
   from look import look; look('file.png', [(p, t, n, colour)], [(yaw, pitch, distance, height), ...])"""
import math, os
import numpy as np


def look(to, things, eyes, size=(560, 560), samples=40, rough=0.42, skin=0.25, middle=None, lens=50, sky=(0.55, 0.56, 0.62)):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene
    try:
        import addon_utils; addon_utils.enable('cycles'); s.render.engine = 'CYCLES'; c = bpy.context.preferences.addons['cycles'].preferences; c.compute_device_type = 'METAL'; c.get_devices()
        for d in c.devices: d.use = d.type != 'CPU'
        s.cycles.device = 'GPU'; s.cycles.samples = samples; s.cycles.use_denoising = True
    except Exception as e: print('no cycles', e)
    lo = np.min([t[0].min(0) for t in things], 0); hi = np.max([t[0].max(0) for t in things], 0); mid = (lo + hi) / 2 if middle is None else np.array(middle); big = float(np.max(hi - lo)); Z = lambda v: (float(v[0]), float(-v[2]), float(v[1]))      # Blender's z is up
    for i, q in enumerate(things):
        p, t, n = q[:3]; m = bpy.data.meshes.new(f'm{i}'); m.vertices.add(len(p)); m.vertices.foreach_set('co', np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1).ravel()); m.loops.add(t.size); m.loops.foreach_set('vertex_index', t.ravel().astype(np.int32)); m.polygons.add(len(t)); m.polygons.foreach_set('loop_start', np.arange(0, t.size, 3, dtype=np.int32)); m.polygons.foreach_set('loop_total', np.full(len(t), 3, np.int32)); m.update()
        m.normals_split_custom_set_from_vertices(np.stack([n[:, 0], -n[:, 2], n[:, 1]], 1))
        mat = bpy.data.materials.new(f'a{i}'); mat.use_nodes = True; b = mat.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rough; b.inputs['Subsurface Weight'].default_value = skin; b.inputs['Subsurface Radius'].default_value = (big * 0.03, big * 0.012, big * 0.008); b.inputs['Subsurface Scale'].default_value = 0.5
        if len(q) > 3 and q[3] is not None and np.ndim(q[3]) == 2:
            k = m.color_attributes.new('c', 'FLOAT_COLOR', 'POINT'); k.data.foreach_set('color', np.hstack([q[3][:, :3], np.ones((len(p), 1))]).astype(np.float32).ravel()); a = mat.node_tree.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'c'; mat.node_tree.links.new(a.outputs['Color'], b.inputs['Base Color'])
        elif len(q) > 3 and q[3] is not None: b.inputs['Base Color'].default_value = (*q[3], 1)
        m.materials.append(mat); o = bpy.data.objects.new(f'o{i}', m); s.collection.objects.link(o)
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (*sky, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.45
    for a, e, power, wide, col in ((-40, 45, 900, 1.2, (1, 0.93, 0.84)), (70, 15, 260, 1.6, (0.75, 0.85, 1)), (170, 40, 500, 1.0, (1, 0.8, 0.85))):
        l = bpy.data.lights.new('l', 'AREA'); l.energy = power * big * big * 0.05; l.size = big * wide; l.color = col; o = bpy.data.objects.new('l', l); s.collection.objects.link(o); a, e = math.radians(a), math.radians(e); d = np.array([math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)]) * big * 1.7; o.location = Z(mid + d); import mathutils; o.rotation_euler = mathutils.Vector(Z(d)).to_track_quat('Z', 'Y').to_euler()
    cam = bpy.data.cameras.new('c'); cam.lens = lens; cam.clip_end = 1e5; cam.clip_start = big * 0.001; co = bpy.data.objects.new('c', cam); s.collection.objects.link(co); s.camera = co; s.render.resolution_x, s.render.resolution_y = size; s.view_settings.view_transform = 'AgX'; s.render.image_settings.file_format = 'PNG'; out = []
    import mathutils
    for k, (yaw, pitch, far, up) in enumerate(eyes):
        a, e = math.radians(yaw), math.radians(pitch); d = np.array([math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)]); at = mid + np.array([0, up * big, 0]); co.location = Z(at + d * far * big); co.rotation_euler = mathutils.Vector(Z(d)).to_track_quat('Z', 'Y').to_euler(); s.render.filepath = f'{to}.{k}.png'; bpy.ops.render.render(write_still=True); out.append(s.render.filepath)
    sheet(to, out)


def sheet(to, files):
    """Several pictures side by side."""
    import OpenImageIO as oiio
    a = [oiio.ImageBuf(f).get_pixels(oiio.FLOAT)[..., :3] for f in files]; b = np.concatenate(a, 1); o = oiio.ImageBuf(oiio.ImageSpec(b.shape[1], b.shape[0], 3, 'uint8')); o.set_pixels(oiio.ROI(), np.ascontiguousarray(b.astype(np.float32))); o.write(to)
    for f in files: os.remove(f)
