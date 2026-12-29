"""The photographer's studio of the billboards: small sets built from the game's own things and a few made here, lit softly and photographed by Cycles.
Blender -b --factory-startup -P tools/drive/studio.py -- ad_sofa|ad_fish|ad_sock|ad_goat [wide] [samples]     Wider than 2000 they go to tools/signs_art as .webp, smaller ones are drafts; the lettering is added by tools/paint_signs.gd. The picture on the board of The Unplace was not made here: it was taken in there (tests/v25/stage.gd).
Here z is up and y goes into the picture."""
import bpy, math, os, sys
import numpy as np
from mathutils import Vector, Matrix, noise
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
OUT = os.path.join(ROOT, 'tools', 'signs_art')
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['ad_sofa']
WIDE = int(args[1]) if len(args) > 1 else 960; SAMPLES = int(args[2]) if len(args) > 2 else 48
rng = np.random.default_rng(7)


def lin(c):
    """A colour as one writes it (hex) as light."""
    if isinstance(c, str): c = tuple(int(c[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return tuple((x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c)


def start(aspect, lens=35, at=(0, -10, 2), to=(0, 0, 1), sky='f6e3d0', power=0.8, look='AgX - Medium High Contrast', exposure=0.0):
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = 'CYCLES'; p = bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type = 'METAL'; p.get_devices()
    for d in p.devices: d.use = d.type == 'METAL'
    s.cycles.device = 'GPU'; s.cycles.samples = SAMPLES; s.cycles.use_denoising = True; s.cycles.max_bounces = 6; s.render.resolution_x = WIDE; s.render.resolution_y = int(round(WIDE / aspect / 4) * 4); s.view_settings.view_transform = 'AgX'
    try: s.view_settings.look = look
    except TypeError: pass
    s.view_settings.exposure = exposure; w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; b = w.node_tree.nodes['Background']; b.inputs[0].default_value = (*lin(sky), 1); b.inputs[1].default_value = power
    c = bpy.data.cameras.new('c'); c.lens = lens; o = bpy.data.objects.new('c', c); o.location = at; o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler(); s.collection.objects.link(o); s.camera = o; return s


def light(kind, at, to, power, size=3.0, colour='ffffff'):
    l = bpy.data.lights.new('l', kind); l.energy = power; l.color = lin(colour); o = bpy.data.objects.new('l', l); o.location = at; o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler(); bpy.context.scene.collection.objects.link(o)
    if kind == 'AREA': l.size = size
    elif kind == 'SUN': l.angle = size
    else: l.shadow_soft_size = size
    return o


def stuff(name, colour, rough=0.6, metal=0.0, sheen=0.0, glow=None, bump=None, coat=0.0, sss=0.0):
    """bump: (scale, how strong). glow: (colour, power)."""
    m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*lin(colour), 1); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal; b.inputs['Sheen Weight'].default_value = sheen; b.inputs['Coat Weight'].default_value = coat
    if sheen: b.inputs['Sheen Roughness'].default_value = 0.35
    if sss: b.inputs['Subsurface Weight'].default_value = sss; b.inputs['Subsurface Radius'].default_value = (0.4, 0.25, 0.2)
    if glow: b.inputs['Emission Color'].default_value = (*lin(glow[0]), 1); b.inputs['Emission Strength'].default_value = glow[1]
    if bump: n = t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = bump[0]; n.inputs['Detail'].default_value = 4; q = t.nodes.new('ShaderNodeBump'); q.inputs['Strength'].default_value = bump[1]; g = t.nodes.new('ShaderNodeTexCoord'); t.links.new(g.outputs['Object'], n.inputs['Vector']); t.links.new(n.outputs[0], q.inputs['Height']); t.links.new(q.outputs[0], b.inputs['Normal'])
    return m


def thing(verts, faces, m, smooth=True, sub=0, at=None, name='thing'):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(map(float, v)) for v in verts], [], [tuple(int(i) for i in f) for f in faces]); me.materials.append(m); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    if smooth: me.shade_smooth()
    if sub: q = o.modifiers.new('s', 'SUBSURF'); q.levels = sub; q.render_levels = sub
    if at is not None: o.matrix_world = at if isinstance(at, Matrix) else Matrix.Translation(at)
    return o


def grid(f, nu, nv, m, close=False, at=None, sub=0, name='grid'):
    """A skin over f(u, v), both from 0 to 1."""
    V = [f(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + (0 if close else 1))]; w = nu + (0 if close else 1); F = [(j * w + i, j * w + (i + 1) % w, (j + 1) * w + (i + 1) % w, (j + 1) * w + i) for j in range(nv) for i in range(nu)]; o = thing(V, F, m, True, sub, at, name); l = o.data.uv_layers.new(name='UVMap').data
    for q, (j, i) in enumerate((j, i) for j in range(nv) for i in range(nu)):
        for c, (a, b) in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))): l[q * 4 + c].uv = ((i + a) / nu, (j + b) / nv)
    return o


def turned(profile, m, at=None, n=48, wave=None, name='turned'):
    """Round about its own z: (r, z) from below. wave(angle, k): how much wider there."""
    p = np.array(profile, float); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); s /= s[-1]
    def f(u, v): r, z = np.interp(v, s, p[:, 0]), np.interp(v, s, p[:, 1]); a = u * 2 * math.pi; r *= 1 + (wave(a, v) if wave else 0); return (r * math.cos(a), r * math.sin(a), z)
    return grid(f, n, max(len(p) * 6, 24), m, True, at, 0, name)


def pipe(points, r, m, at=None, name='pipe', smooth=True):
    c = bpy.data.curves.new(name, 'CURVE'); c.dimensions = '3D'; c.bevel_depth = 1.0; c.bevel_resolution = 5; c.use_fill_caps = True; s = c.splines.new('NURBS' if smooth else 'POLY'); s.points.add(len(points) - 1); r = np.broadcast_to(np.asarray(r, float), len(points))
    for i, p in enumerate(points): s.points[i].co = (*p, 1); s.points[i].radius = float(r[i])
    if smooth: s.use_endpoint_u = True; s.order_u = 4; s.resolution_u = 8
    c.materials.append(m); o = bpy.data.objects.new(name, c); bpy.context.scene.collection.objects.link(o)
    if at is not None: o.matrix_world = at if isinstance(at, Matrix) else Matrix.Translation(at)
    return o


def ball(r, m, at, k=(1, 1, 1), sub=4):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16 * sub, ring_count=8 * sub, radius=r, location=(0, 0, 0)); o = bpy.context.object; o.data.materials.append(m); o.data.shade_smooth(); o.matrix_world = Matrix.Translation(at) @ Matrix.Diagonal((*k, 1)); return o


def block(size, m, at, soft=0.03, turn=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1); o = bpy.context.object; o.data.materials.append(m); o.matrix_world = Matrix.Translation(at) @ Matrix.LocRotScale(None, __import__('mathutils').Euler([math.radians(a) for a in turn]), None) @ Matrix.Diagonal((*size, 1)); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if soft: b = o.modifiers.new('b', 'BEVEL'); b.width = soft; b.segments = 4; o.data.shade_smooth()
    return o


_from = {}
def borrowed(file, node, at=(0, 0, 0), turn=0.0, k=1.0, lean=(0, 0)):
    """One of the game's own things, standing on the floor with its middle at that spot; turn about z."""
    key = (file, node)
    if key not in _from:
        before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, 'assets', file)); new = [o for o in bpy.data.objects if o not in before]; keep = next(o for o in new if o.name.split('.')[0] == node); mesh = [o for o in [keep, *keep.children_recursive] if o.type == 'MESH']; parts = []
        for o in mesh: me = o.data.copy(); me.transform(o.matrix_world); parts.append(me)
        for o in new: bpy.data.objects.remove(o)
        co = np.vstack([np.array([v.co[:] for v in me.vertices]) for me in parts]); lo, hi = co.min(0), co.max(0); mid = Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2]))
        for me in parts: me.transform(mid)
        _from[key] = parts; print('BORROWED', node, (hi - lo).round(2))
    out = []
    for me in _from[key]: o = bpy.data.objects.new(node, me); bpy.context.scene.collection.objects.link(o); o.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, 'Z') @ Matrix.Rotation(math.radians(lean[0]), 4, 'X') @ Matrix.Rotation(math.radians(lean[1]), 4, 'Y') @ Matrix.Scale(k, 4); out.append(o)
    return out


def paint_over(size=5, sharp=0.6):
    """As if it had been painted with a brush: strokes instead of dots."""
    s = bpy.context.scene
    try:
        t = bpy.data.node_groups.new('painted', 'CompositorNodeTree'); s.compositing_node_group = t; t.interface.new_socket('Image', in_out='OUTPUT', socket_type='NodeSocketColor'); a = t.nodes.new('CompositorNodeRLayers'); k = t.nodes.new('CompositorNodeKuwahara'); o = t.nodes.new('NodeGroupOutput'); k.inputs['Size'].default_value = size * WIDE / 2552
        for n, v in (('Type', 'Anisotropic'), ('Uniformity', 4), ('Sharpness', sharp), ('Eccentricity', 1.0)):
            if n in k.inputs: k.inputs[n].default_value = v
        t.links.new(a.outputs['Image'], k.inputs['Image']); t.links.new(k.outputs[0], o.inputs[0])
    except Exception as e: print('no brush:', e)


def shoot(name, clear=False):
    s = bpy.context.scene; s.render.filepath = os.path.join(OUT, name + '.png') if WIDE > 2000 else os.path.join(os.environ.get('S', OUT), name + '_draft.png'); s.render.film_transparent = clear; s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA' if clear else 'RGB'; bpy.ops.render.render(write_still=True); p = s.render.filepath
    if WIDE > 2000 and name.startswith('ad_'):          # the ads are kept small; the poster stays a png, so that whoever has a better picture just puts it there
        import OpenImageIO as o; b = o.ImageBuf(p); b.specmod().attribute('Compression', 'webp:94'); b.write(p[:-4] + '.webp'); os.remove(p); p = p[:-4] + '.webp'
    print('SHOT', p)


SETS = {}
def a_set(f): SETS[f.__name__] = f; return f
for part in ('studio_ads.py',):
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), part)
    if os.path.exists(p): exec(compile(open(p).read(), p, 'exec'))
if __name__ == '__main__': SETS[args[0]]()
