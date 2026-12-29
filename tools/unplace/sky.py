"""The painted sky of The Unplace, all the way round: a far country built from the same things that stand in the near one, photographed under a CC0 sky, hazed, dyed and painted over.
   Blender -b --factory-startup -P tools/unplace/sky.py -- <folder of tools/unplace/fetch.py> [--small]
In the picture north is in the middle and east to the right of it; from 12 degrees under the horizon to straight up."""
import json, math, os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, mathutils
from forms import *
from out import BUILD, ASSETS, webp, settings

LOW, WIDE = -12.0, 8192


def thing(name):
    """One of our own meshes, as Blender has it."""
    if name in bpy.data.meshes: return bpy.data.meshes[name]
    b = open(os.path.join(BUILD, name + '.bin'), 'rb').read(); h = int(np.frombuffer(b, np.uint32, 1)[0]); head = json.loads(b[4:4 + h]); at = 4 + h; P, T, C, U, M, mats = [], [], [], [], [], []; k = 0; W = dict(vertex=3, normal=3, tangent=4, uv=2, uv2=2, color=4)
    for i, s in enumerate(head['surfaces']):
        n = s['vertices']; q = {}
        for f in s['has']: q[f] = np.frombuffer(b, np.float32, n * W[f], at).reshape(n, W[f]); at += n * W[f] * 4
        t = np.frombuffer(b, np.int32, s['index'], at).reshape(-1, 3)[:, ::-1]; at += s['index'] * 4; P.append(q['vertex'][:, [0, 2, 1]] * [1, -1, 1]); T.append(t + k); C.append(q.get('color', np.ones((n, 4), F))); U.append(q['uv'] * [1, -1] + [0, 1]); M.append(np.full(len(t), i)); mats.append(s['name']); k += n
    p, t, c, u, m = (np.concatenate(a) for a in (P, T, C, U, M)); me = bpy.data.meshes.new(name); me.vertices.add(len(p)); me.vertices.foreach_set('co', p.astype(np.float32).ravel()); me.loops.add(t.size); me.loops.foreach_set('vertex_index', t.astype(np.int32).ravel()); me.polygons.add(len(t)); me.polygons.foreach_set('loop_start', np.arange(0, t.size, 3, dtype=np.int32)); me.polygons.foreach_set('material_index', m.astype(np.int32)); me.update()
    a = me.color_attributes.new('tone', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', c.astype(np.float32).ravel()); l = me.uv_layers.new(name='uv'); l.data.foreach_set('uv', u[t.ravel()].astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth', np.ones(len(t), bool))
    for n in mats: me.materials.append(cover(n))
    me.validate(); return me


def cover(n, dye=(1, 1, 1), grey=0.0):
    k = f'{n}|{dye}|{grey}'
    if k in bpy.data.materials: return bpy.data.materials[k]
    m = bpy.data.materials.new(k); m.use_nodes = True; T = m.node_tree; b = next(q for q in T.nodes if q.type == 'BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value = 0.7; f = os.path.join(ASSETS, 'scan', n + '_color.webp'); L = T.links.new
    if n and os.path.exists(f): i = T.nodes.new('ShaderNodeTexImage'); i.image = bpy.data.images.load(f, check_existing=True); i.image.alpha_mode = 'CHANNEL_PACKED'; src = i.outputs['Color']; (L(i.outputs['Alpha'], b.inputs['Alpha']) if 'leaves' in n else None)
    else: i = T.nodes.new('ShaderNodeVertexColor'); i.layer_name = 'tone'; src = i.outputs['Color']
    h = T.nodes.new('ShaderNodeHueSaturation'); h.inputs['Saturation'].default_value = 1 - grey; h.inputs['Value'].default_value = 1.0; L(src, h.inputs['Color']); x = T.nodes.new('ShaderNodeVectorMath'); x.operation = 'MULTIPLY'; x.inputs[1].default_value = dye; L(h.outputs['Color'], x.inputs[0]); L(x.outputs['Vector'], b.inputs['Base Color']); return m


def put(name, az, far, k, up=0.0, yaw=None, dye=None, grey=0.0, tilt=(0, 0)):
    """az: degrees from north, clockwise. It turns its front to the middle, and yaw degrees away from there."""
    me = thing(name); a = math.radians(az); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); o.location = (math.sin(a) * far, math.cos(a) * far, up); o.rotation_euler = (math.radians(tilt[0]), math.radians(tilt[1]), -a + math.radians(yaw or 0)); o.scale = (k, k, k)
    if dye:
        for i, s in enumerate(o.material_slots): s.link = 'OBJECT'; s.material = cover(me.materials[i].name.split('|')[0], dye, grey)
    return o


def country():
    """Hills from just behind the canvas to the horizon, and in the north the milk."""
    n = 900; a = np.linspace(-np.pi, np.pi, 1441); r = np.geomspace(150, 9000, n); A, R = np.meshgrid(a, r); x, y = np.sin(A) * R, np.cos(A) * R; q = np.stack([x.ravel(), np.zeros(x.size), y.ravel()], 1).astype(F); s = lambda size, seed: fbm(q, size, 5, seed).reshape(x.shape)
    north = ss(1.02, 0.80, np.abs(A) + 0.10 * s(400, 7)); far = ss(300, 2600, R); z = 7 + (16 + 90 * far) * s(620, 1) + (4 + 34 * far) * s(210, 2) + 90 * far * np.maximum(ridges(q, 900, 3).reshape(x.shape) if False else s(1100, 3), 0); z = z * (1 - north) + north * (-4.0); z = z - ss(5000, 9000, R) * 60 * (1 - north)
    i = (np.arange(n - 1)[:, None] * 1441 + np.arange(1440)[None]).ravel(); t = np.vstack([np.stack([i, i + 1, i + 1442], 1), np.stack([i, i + 1442, i + 1441], 1)])[:, ::-1]; h = ss(-0.25, 0.25, s(260, 4))[..., None]; c = np.array([0.30, 0.22, 0.42]) * h + np.array([0.13, 0.36, 0.34]) * (1 - h); w = ss(0.05, 0.35, s(330, 9))[..., None]; c = c * (1 - w) + np.array([0.66, 0.38, 0.30]) * w; c = c * (0.8 + 0.4 * s(60, 5)[..., None]); c = c * (1 - north[..., None]) + np.array([0.86, 0.80, 0.74]) * north[..., None]
    me = bpy.data.meshes.new('country'); p = np.stack([x, y, z], 2).reshape(-1, 3).astype(np.float32); me.vertices.add(len(p)); me.vertices.foreach_set('co', p.ravel()); me.loops.add(t.size); me.loops.foreach_set('vertex_index', t.astype(np.int32).ravel()); me.polygons.add(len(t)); me.polygons.foreach_set('loop_start', np.arange(0, t.size, 3, dtype=np.int32)); me.polygons.foreach_set('use_smooth', np.ones(len(t), bool)); me.update(); k = me.color_attributes.new('tone', 'FLOAT_COLOR', 'POINT'); k.data.foreach_set('color', np.hstack([np.clip(c, 0, 1).reshape(-1, 3), np.ones((len(p), 1))]).astype(np.float32).ravel()); me.materials.append(cover('')); o = bpy.data.objects.new('country', me); bpy.context.collection.objects.link(o)
    def height(az, far): j = np.abs(r - far).argmin(); l = np.abs(a - math.radians((az + 180) % 360 - 180)).argmin(); return float(z[j, l])
    return height


def build():
    H = country(); rng = np.random.default_rng(80)
    def on(name, az, far, k, sink=0.0, **o): return put(name, az, far, k, H(az, far) - sink * k, **o)
    # in the west the mountains are upholstered
    on('sofa', -94, 1500, 520, 0.10, yaw=8, dye=(3.4, 1.9, 2.5), grey=0.8); on('armchair', -68, 1900, 700, 0.12, yaw=-24, dye=(1.5, 3.0, 2.8), grey=0.8); on('greenchair', -117, 1150, 290, 0.10, yaw=30, dye=(14.0, 7.5, 5.0), grey=0.8); on('lamp', -81, 2500, 1100, -1.55, dye=(1, 0.9, 0.8))
    # in the north the tea service
    put('cup', -30, 1500, 2300, -30, yaw=40); put('teapot', 20, 2000, 2700, -60, yaw=-60); put('sugar', 2, 3000, 3000, -40); put('saucer', -9, 1500, 2600, -14); put('shell', -46, 1250, 1900, -10, yaw=70, dye=(1.0, 0.86, 0.80)); put('candles', 38, 1600, 1100, -20); put('cliff_c', -17, 2700, 44, -20); put('cliff_c', 31, 3300, 50, -30, yaw=80); put('cup', 47, 2300, 2300, -40, yaw=-130, tilt=(22, 12))
    # in the east stone, and somebody who has been looking the other way for a long time
    for az, far, k, n, y in ((58, 900, 13, 'cliff_a', 10), (70, 1250, 20, 'cliff_b', 60), (82, 800, 11, 'cliff_c', 0), (96, 1500, 24, 'cliff_a', -40), (112, 1000, 14, 'cliff_b', 170), (124, 1700, 22, 'cliff_a', 80)): on(n, az, far, k, 1.0, yaw=y)
    on('bust', 133, 1700, 1050, 0.08, yaw=140, dye=(0.95, 0.80, 0.78), grey=0.5); on('horse', 149, 1900, 1700, 0.02, yaw=-60, dye=(0.86, 0.66, 0.60), grey=0.5)
    # behind the way in: what is too tall for anywhere else
    on('clock', 163, 1700, 190, 0.05, yaw=14, dye=(0.95, 0.75, 0.75)); on('ladder', -158, 1300, 620, 0.0, yaw=35, dye=(0.95, 0.80, 0.70)); on('cat', -174, 1900, 2100, 0.05, yaw=-20, dye=(0.62, 0.72, 0.80), grey=0.6); on('ladder', -143, 1700, 900, 0.0, yaw=-20, dye=(0.95, 0.80, 0.70))
    for i in range(90):
        az = float(rng.uniform(60, 300)); far = float(np.exp(rng.uniform(np.log(290), np.log(1500)))); on('jacaranda', az, far, float(rng.uniform(1.3, 2.6)), 0.4, yaw=float(rng.uniform(0, 360)), dye=((2.1, 1.35, 2.9), (3.0, 1.6, 2.1), (1.4, 2.5, 2.3))[i % 3], grey=0.75)


def shoot(folder, wide, samples):
    s = bpy.context.scene; s.render.engine = 'CYCLES'; p = bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type = 'METAL'; p.get_devices(); [setattr(d, 'use', d.type != 'CPU') for d in p.devices]; s.cycles.device = 'GPU'; s.cycles.samples = samples; s.cycles.use_denoising = True; s.cycles.max_bounces = 3; s.cycles.use_adaptive_sampling = True; tall = round(wide / 360 * (90 - LOW))
    c = bpy.data.cameras.new('eye'); c.type = 'PANO'; q = c if hasattr(c, 'panorama_type') else c.cycles; q.panorama_type = 'EQUIRECTANGULAR'; q.latitude_min = math.radians(LOW); q.latitude_max = math.radians(90); q.longitude_min = -math.pi; q.longitude_max = math.pi; c.clip_end = 40000; o = bpy.data.objects.new('eye', c); bpy.context.collection.objects.link(o); o.location = (0, 0, 16); o.rotation_euler = (math.pi / 2, 0, 0); s.camera = o
    w = bpy.data.worlds.new('air'); s.world = w; w.use_nodes = True; T = w.node_tree; b = next(n for n in T.nodes if n.type == 'BACKGROUND'); i = T.nodes.new('ShaderNodeTexEnvironment'); i.image = bpy.data.images.load(os.path.join(folder, 'skies', 'kloofendal_48d_partly_cloudy_puresky', 'sky.hdr')); m = T.nodes.new('ShaderNodeMapping'); g = T.nodes.new('ShaderNodeTexCoord'); T.links.new(g.outputs['Generated'], m.inputs['Vector']); T.links.new(m.outputs['Vector'], i.inputs['Vector']); T.links.new(i.outputs['Color'], b.inputs['Color']); m.inputs['Rotation'].default_value = (0, 0, math.radians(20)); b.inputs['Strength'].default_value = 0.55
    l = bpy.data.lights.new('sun', 'SUN'); l.energy = 3.4; l.color = (1.0, 0.78, 0.56); l.angle = 0.02; k = bpy.data.objects.new('sun', l); bpy.context.collection.objects.link(k); k.rotation_euler = mathutils.Vector((-0.80, -0.36, 0.42)).to_track_quat('Z', 'Y').to_euler()
    for way, e, c in (((0.85, -0.10, 0.35), 2.2, (1.0, 0.70, 0.62)), ((0.1, -0.9, 0.3), 1.3, (0.72, 0.70, 1.0))): l = bpy.data.lights.new('fill', 'SUN'); l.energy = e; l.color = c; k = bpy.data.objects.new('fill', l); bpy.context.collection.objects.link(k); k.rotation_euler = mathutils.Vector(way).to_track_quat('Z', 'Y').to_euler()          # painters light every mountain from its good side
    s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = wide, tall, 100; s.view_layers[0].use_pass_z = True; s.view_settings.view_transform = 'Standard'; s.render.film_transparent = True; f = s.render.image_settings
    if hasattr(f, 'media_type'): f.media_type = 'MULTI_LAYER_IMAGE'
    f.file_format = 'OPEN_EXR_MULTILAYER'; f.color_depth = '16'; to = os.path.join(BUILD, 'far.exr'); s.render.filepath = to; bpy.ops.render.render(write_still=True); return to


def blurred(a, r):
    """Means over squares, all the way round; r points to every side."""
    for ax in (0, 1): c = np.cumsum(np.pad(a, [(r + 1, r) if i == ax else (0, 0) for i in range(a.ndim)], 'wrap' if ax else 'edge').astype(np.float64), ax); n = a.shape[ax]; a = ((np.take(c, np.arange(2 * r + 1, n + 2 * r + 1), ax) - np.take(c, np.arange(0, n), ax)) / (2 * r + 1)).astype(F)
    return a
def painted(a, r): a = np.pad(a, ((3 * r, 3 * r), (0, 0), (0, 0)), 'edge'); return _painted(a, r)[3 * r:-3 * r]
def _painted(a, r):
    """Every spot takes the colour of whichever side of it is calmest. So edges stay and all between them turns into strokes."""
    q = max(r // 2, 1); m = blurred(a, q); v = np.maximum(blurred(a * a, q) - m * m, 0).sum(2); out = np.zeros_like(a); W = np.zeros(a.shape[:2], F)
    for i in range(8): t = i * math.pi / 4; dy, dx = round(math.sin(t) * r * 0.75), round(math.cos(t) * r * 0.75); w = 1 / (1e-5 + np.roll(v, (dy, dx), (0, 1))) ** 2.2; out += np.roll(m, (dy, dx), (0, 1)) * w[..., None]; W += w
    return out / W[..., None]


def finish(exr, folder, wide):
    import OpenImageIO as oiio
    parts = [oiio.ImageBuf(exr, i, 0) for i in range(oiio.ImageBuf(exr).nsubimages)]; pick = lambda e: next(b.get_pixels(oiio.FLOAT)[..., list(b.spec().channelnames).index(n)] for b in parts for n in b.spec().channelnames if n.endswith(e)); rgb = np.dstack([pick('Combined.' + c) for c in 'RGB']); al = np.clip(pick('Combined.A'), 0, 1)[..., None]; z = pick('Depth.Z'); h, w = z.shape; el = (90 - (np.arange(h) + 0.5) / h * (90 - LOW))[:, None] * np.ones((1, w)); az = ((np.arange(w) + 0.5) / w * 2 - 1)[None] * np.pi * np.ones((h, 1)); print(f'SKY rendered {w} x {h}', flush=True)
    import bpy as _
    s = oiio.ImageBuf(os.path.join(folder, 'skies', 'table_mountain_1_puresky', 'sky.hdr')); s = oiio.ImageBufAlgo.resize(s, roi=oiio.ROI(0, w, 0, w // 2)).get_pixels(oiio.FLOAT)[..., :3]; s = np.roll(s, w // 5, 1); y = np.clip(((90 - el[:, 0]) / 180 * (w // 2)).astype(int), 0, w // 2 - 1); s = s[y]; l = np.clip(s @ np.array([0.2126, 0.7152, 0.0722], F), 0, 6); base = blurred(l[..., None], max(w // 24, 2))[..., 0]; cloud = np.clip(l / np.maximum(base, 1e-3) - 1, -0.7, 1.4)          # only the shapes of the clouds are kept; the air gets colours of its own
    e = np.clip(el / 90, 0, 1); side = (0.5 + 0.5 * np.cos(az + 1.95))[..., None]; mixin = lambda a, b, t: a * (1 - t) + b * t; C = lambda *c: np.array(c, F)
    low, mid, high, top = C(0.98, 0.66, 0.46), C(0.86, 0.52, 0.52), C(0.42, 0.42, 0.62), C(0.13, 0.30, 0.38); air = mixin(low, mid, ss(0.02, 0.17, e)[..., None]); air = mixin(air, high, ss(0.12, 0.42, e)[..., None]); air = mixin(air, top, ss(0.38, 0.95, e)[..., None]); air = air * (0.82 + 0.36 * side) + C(0.10, 0.05, 0.0) * side * ss(0.5, 0.0, e)[..., None]
    c1 = np.maximum(cloud, 0)[..., None]; c2 = np.maximum(-cloud, 0)[..., None]; sky = air * (1 - 0.35 * c2) + (C(1.0, 0.80, 0.66) * (0.7 + 0.5 * side) - air * 0.55) * np.clip(c1 * 1.1, 0, 0.9) * ss(0.0, 0.06, e)[..., None]
    q = np.stack([np.sin(az) * 3, el / 14, np.cos(az) * 3], 2).reshape(-1, 3).astype(F)[:: 1]; stripes = noise(q * V(1.3, 1, 1.3), 1.0, 5).reshape(h, w)[..., None]; sky *= 1 + 0.07 * stripes
    haze = np.where(np.isfinite(z) & (z < 1e9), 1 - np.exp(-np.maximum(z - 200, 0) / 3400), 1)[..., None]; near = air[np.clip((h * (90 - 3.0) / (90 - LOW)), 0, h - 1).astype(int)][None]; land = rgb / np.maximum(al, 1e-3) * C(1.02, 0.94, 0.98); grey = land.mean(2, keepdims=True); land = np.maximum(grey + (land - grey) * 1.35, 0); land = mixin(land, near * 0.94, haze * 0.62); full = np.clip(sky * (1 - al) + land * al, 0, 4); full = full / (1 + 0.22 * full)
    t = time.time(); u = np.power(np.clip(full, 0, 1), 1 / 2.2).astype(F); k = max(w // 1024, 1); big = painted(u, k * 2); fine = painted(u, max(k, 1)); edge = np.clip(np.abs(u - blurred(u, k * 2)).sum(2, keepdims=True) * 9, 0, 1); u = big * (1 - edge) + fine * edge; q = np.stack([np.tile(np.arange(w), h) / (k * 7), np.repeat(np.arange(h), w) / (k * 1.6), np.zeros(w * h)], 1).astype(F); u *= 1 + 0.035 * noise(q, 1.0, 8).reshape(h, w)[..., None]; print(f'SKY painted, {time.time() - t:.1f} s', flush=True)
    return np.clip(chalk(u, az, el, k), 0, 1)


def chalk(u, az, el, k):
    """Where the moon is supposed to hang once everything begins, somebody has drawn a ring on the sky, and written next to it what belongs there."""
    A, E, R = math.radians(6), 34.0, 4.6; x = np.degrees(az - A) * np.cos(np.radians(el)); y = el - E; r = np.hypot(x, y); a = np.arctan2(y, x); n = noise(np.stack([x.ravel() * 3, y.ravel() * 3, x.ravel() * 0], 1).astype(F), 1.0, 4).reshape(x.shape); rough_ = noise(np.stack([x.ravel() * 26, y.ravel() * 26, x.ravel() * 0], 1).astype(F), 1.0, 9).reshape(x.shape); w = 0.055
    d = np.where(np.abs((a * 14 / math.pi) % 1 - 0.5) < 0.34, np.abs(r - R - 0.10 * n), 9)
    def stroke(d, *q):
        for (x0, y0), (x1, y1) in zip(q, q[1:]): dx, dy = x1 - x0, y1 - y0; t = np.clip(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy), 0, 1); d = np.minimum(d, np.hypot(x - x0 - t * dx, y - y0 - t * dy))
        return d
    d = stroke(d, (-0.6, 0), (0.6, 0.06)); d = stroke(d, (0.03, -0.6), (-0.02, 0.6)); o = lambda cx, cy, s: [(cx + s * 0.42 * math.cos(t), cy + s * 0.55 * math.sin(t)) for t in np.linspace(0.3, 2 * math.pi + 0.1, 14)]; L, B, H = 6.6, -0.9, 1.15
    d = stroke(d, (L, B), (L + 0.08, B + H), (L + 0.45, B + 0.35), (L + 0.85, B + H), (L + 0.92, B)); d = stroke(d, *o(L + 1.75, B + 0.55, 1)); d = stroke(d, *o(L + 2.85, B + 0.58, 1)); d = stroke(d, (L + 3.6, B), (L + 3.62, B + H), (L + 4.35, B + 0.02), (L + 4.40, B + H)); d = stroke(d, (6.2, -0.4), (5.1, -0.15), (5.45, 0.15)); d = stroke(d, (5.1, -0.15), (5.4, -0.5))
    c = ss(w * 1.35, w * 0.55, d + 0.02 * rough_)[..., None] * (0.62 + 0.38 * ss(-0.5, 0.4, rough_))[..., None]; return u * (1 - c * 0.8) + np.array([0.96, 0.94, 0.88], F) * c * 0.8


if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]; small = '--small' in a; t0 = time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); '--paint' in a or build(); print(f'SKY built, {time.time() - t0:.1f} s', flush=True); wide = 2048 if small else WIDE; exr = os.path.join(BUILD, 'far.exr') if '--paint' in a else shoot(a[0], wide, 24 if small else 36); u = finish(exr, a[0], wide)
    if small: webp(os.path.join(os.environ.get('S', BUILD), 'sky_small.webp'), u, 90)
    else: webp(os.path.join(ASSETS, 'far.webp'), u, 92); settings('assets/unplace/far.webp', 'fine')
    print(f'SKY done, {time.time() - t0:.1f} s', flush=True)
