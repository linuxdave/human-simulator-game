"""What the shops of New Nibbling have photographed for their boards. All the names are on the shops themselves (expansions/muse_city/scripts/city_trades.gd); here are only the goods."""


def cove(colour, wide=30.0, back=5.0, rough=0.9):
    """The paper behind everything in a studio: a floor that becomes a wall, and nobody sees where."""
    m = stuff('cove', colour, rough); r = 2.2
    def f(u, v):
        s = v * 16.0; x = (u - 0.5) * wide
        if s < 8.0: return (x, back - r - 8.0 + s, 0)
        a = (s - 8.0) / r
        if a < math.pi / 2: return (x, back - r + r * math.sin(a), r - r * math.cos(a))
        return (x, back, r + (s - 8.0 - r * math.pi / 2) * 1.6)
    return grid(f, 4, 96, m)


def telephone(M, colour='c62f2a'):
    """An old one with a dial. It has been answered, and is waiting for somebody to say something."""
    m = stuff('phone', colour, 0.18, coat=1.0); dark = stuff('phone_dark', '1c1c20', 0.35); pale = stuff('phone_dial', 'f7f2e4', 0.3, coat=0.6); at = lambda p: M @ Matrix.Translation(p)
    def body(u, v): a = 2 * math.pi * u; c, s = math.cos(a), math.sin(a); e = 0.5; sx, sy = math.copysign(abs(c) ** e, c), math.copysign(abs(s) ** e, s); k = 1.0 - 0.42 * v ** 1.4; return (0.105 * sx * k, 0.095 * sy * (1.0 - 0.55 * v) + 0.03 * v, 0.115 * v + 0.0)
    o = grid(body, 72, 24, m, True); o.matrix_world = M; o = block((0.123, 0.086, 0.012), m, (0, 0, 0), 0.006); o.matrix_world = at((0, 0.031, 0.114))
    for s in (-1, 1): o = block((0.020, 0.07, 0.035), m, (0, 0, 0), 0.007); o.matrix_world = at((s * 0.052, 0.034, 0.133))
    D = at((0, -0.052, 0.062)) @ Matrix.Rotation(math.radians(52), 4, 'X'); turned([(0, 0), (0.050, 0.0), (0.052, 0.006), (0.047, 0.011), (0.0, 0.011)], pale, D); turned([(0.0, 0.011), (0.018, 0.011), (0.017, 0.015), (0, 0.016)], m, D)
    for i in range(10): a = math.radians(20 + i * 30); turned([(0, 0.0112), (0.0066, 0.0112), (0.0066, 0.0122), (0, 0.0122)], dark, D @ Matrix.Translation((0.034 * math.cos(a), 0.034 * math.sin(a), 0)), 16)


def receiver(M, colour='c62f2a'):
    m = bpy.data.materials['phone']; dark = bpy.data.materials['phone_dark']; pipe([M @ Vector(p) for p in ((-0.082, 0, 0.0), (-0.066, 0, 0.034), (-0.03, 0, 0.046), (0.03, 0, 0.046), (0.066, 0, 0.034), (0.082, 0, 0.0))], [0.016, 0.0155, 0.0135, 0.0135, 0.0155, 0.016], m)
    for s in (-1, 1): turned([(0, 0.022), (0.022, 0.018), (0.031, 0.004), (0.031, -0.006), (0.027, -0.010)], m, M @ Matrix.Translation((s * 0.086, 0, 0.0))); turned([(0.027, -0.010), (0.014, -0.0085), (0.0, -0.008)], dark, M @ Matrix.Translation((s * 0.086, 0, 0.0)))


def coil(points, r, thick, turns, m):
    p = np.array(points, float); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); n = turns * 14; q = np.linspace(0, d[-1], n); c = np.stack([np.interp(q, d, p[:, i]) for i in range(3)], 1); k = np.hanning(41); k /= k.sum(); pad = np.vstack([np.repeat(c[:1], 20, 0), c, np.repeat(c[-1:], 20, 0)]); c = np.stack([np.convolve(pad[:, i], k, 'valid') for i in range(3)], 1); t = np.gradient(c, axis=0); t /= np.linalg.norm(t, axis=1)[:, None] + 1e-9; a = np.cross(t, (0.1, 0.2, 1.0)); a /= np.linalg.norm(a, axis=1)[:, None] + 1e-9; b = np.cross(t, a); w = np.linspace(0, 2 * math.pi * turns, n); pipe((c + a * (np.cos(w) * r)[:, None] + b * (np.sin(w) * r)[:, None]).tolist(), thick, m)


def knit():
    """Wool in stripes, with a heel and a toe of its own; v runs from the cuff to the toe."""
    m = stuff('knit', 'ffffff', 0.95, sheen=0.6); t = m.node_tree; b = t.nodes['Principled BSDF']; g = t.nodes.new('ShaderNodeUVMap'); s = t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(g.outputs[0], s.inputs[0]); r = t.nodes.new('ShaderNodeValToRGB'); r.color_ramp.interpolation = 'CONSTANT'; e = r.color_ramp.elements; tones = ['ff8fb8', 'ffe07a', '7fd4c1', 'fff6ea']
    stops = [(0.0, 'fff6ea'), (0.10, 'ff8fb8')] + [(0.10 + 0.068 * (i + 1), tones[(i + 1) % 4]) for i in range(11)] + [(0.87, 'ff8fb8')]
    for i, (p, c) in enumerate(stops): q = e[i] if i < 2 else e.new(p); q.position = p; q.color = (*lin(c), 1)
    t.links.new(s.outputs['Y'], r.inputs[0]); t.links.new(r.outputs[0], b.inputs['Base Color'])
    def wave(axis, k):
        a = t.nodes.new('ShaderNodeMath'); a.operation = 'MULTIPLY'; a.inputs[1].default_value = k; t.links.new(s.outputs[axis], a.inputs[0]); w = t.nodes.new('ShaderNodeMath'); w.operation = 'SINE'; t.links.new(a.outputs[0], w.inputs[0]); w2 = t.nodes.new('ShaderNodeMath'); w2.operation = 'ABSOLUTE'; t.links.new(w.outputs[0], w2.inputs[0]); return w2.outputs[0]
    x = t.nodes.new('ShaderNodeMath'); x.operation = 'MULTIPLY'; t.links.new(wave('X', 200.0), x.inputs[0]); t.links.new(wave('Y', 260.0), x.inputs[1]); q = t.nodes.new('ShaderNodeBump'); q.inputs['Strength'].default_value = 0.7; q.inputs['Distance'].default_value = 0.004; t.links.new(x.outputs[0], q.inputs['Height']); t.links.new(q.outputs[0], b.inputs['Normal']); return m


def sock(M, m, limp=0.0):
    """It hangs from its cuff; the foot looks to the right. limp: how far the foot hangs down."""
    leg, r, foot = 0.36, 0.105, 0.185; turn = math.radians(84 - limp); L = leg + r * turn + foot
    def f(u, v):
        s = min(v, 1.0) * L
        if s < leg: x, z, a = 0.012 * math.sin(s * 9), -s, 0.0
        elif s < leg + r * turn: a = (s - leg) / r; x, z = r - r * math.cos(a), -leg - r * math.sin(a)
        else: a = turn; q = s - leg - r * turn; x, z = r - r * math.cos(a) + q * math.sin(a), -leg - r * math.sin(a) - q * math.cos(a)
        w = 0.080 + 0.012 * math.exp(-((s - leg - 0.05) / 0.07) ** 2) - 0.010 * math.exp(-((s - 0.16) / 0.12) ** 2) + (0.005 if s < 0.06 else 0.0); end = max(0.0, (s - (L - 0.075)) / 0.075); w *= math.sqrt(max(1 - end * end, 0.0)); d = (0.026 + 0.012 * math.exp(-((s - leg - 0.06) / 0.12) ** 2)) * math.sqrt(max(1 - end * end, 0.0)) + (0.004 if s < 0.06 else 0); c, n = math.cos(2 * math.pi * u), math.sin(2 * math.pi * u); rib = 1 + (0.05 * math.sin(2 * math.pi * u * 44) if s < 0.055 else 0); ox = c * w * rib; return (x + ox * math.cos(a), n * d * rib + 0.006 * math.sin(s * 23 + c * 2), z + ox * math.sin(a))
    o = grid(f, 176, 190, m, True); o.matrix_world = M; return o


def peg(M):
    m = bpy.data.materials.get('peg') or stuff('peg', 'dcb37c', 0.6, bump=(30, 0.2)); steel = bpy.data.materials.get('spring') or stuff('spring', 'b8bcc4', 0.25, 1.0)
    for s in (-1, 1): o = block((0.013, 0.010, 0.088), m, (0, 0, 0), 0.003); o.matrix_world = M @ Matrix.Translation((0, s * 0.0068, -0.004)) @ Matrix.Rotation(s * 0.06, 4, 'X')
    turned([(0.0045, -0.009), (0.0075, -0.009), (0.0075, 0.009), (0.0045, 0.009)], steel, M @ Matrix.Rotation(math.pi / 2, 4, 'Y'))


def washing_line(z, y=0.0, sag=0.05):
    f = lambda x: z - sag * (1 - (x / 4.0) ** 2); pipe([(x, y, f(x)) for x in np.linspace(-4, 4, 25)], 0.0065, stuff('line', 'f4f1e8', 0.9, bump=(90, 0.6))); return f


@a_set
def ad_sofa():
    start(12.0 / 5.0, 50, (0.0, -6.7, 1.12), (0.0, 0, 0.98), 'ffd9b0', 0.55, exposure=0.25); cove('c4582a', back=3.2); light('AREA', (-3.4, -3.6, 4.2), (1.0, 0, 0.4), 250, 2.6, 'fff0dc'); light('AREA', (4.8, -1.8, 3.0), (1.2, 0, 0.5), 100, 2.0, 'ffc890'); light('AREA', (1.4, 2.4, 3.6), (1.2, 0.2, 0.6), 60, 1.5, 'ffffff')
    borrowed('things/things.gltf', 'sofa', (0.86, 0.25, 0), 0, 1.0)
    P = Matrix.Translation((0.50, -0.02, 0.50)) @ Matrix.Rotation(math.radians(-14), 4, 'Z') @ Matrix.Scale(1.7, 4); telephone(P); R = Matrix.Translation((1.10, -0.12, 0.50)) @ Matrix.Rotation(math.radians(24), 4, 'Z') @ Matrix.Rotation(math.radians(-62), 4, 'X') @ Matrix.Scale(1.7, 4); receiver(R); coil([P @ Vector((0.10, 0.02, 0.02)), P @ Vector((0.17, -0.07, 0.006)), P @ Vector((0.23, -0.10, 0.006)), R @ Vector((-0.095, 0, 0.0))], 0.012, 0.0036, 24, bpy.data.materials['phone_dark'])
    shoot('ad_sofa')


@a_set
def ad_fish():
    """Nobody here is hiding anything."""
    start(12.0 / 5.0, 60, (0.0, -4.4, 0.66), (0.0, 0, 0.60), 'dff2fa', 0.7, exposure=0.25); cove('a9d8ea', back=2.6); light('AREA', (-2.4, -2.6, 3.4), (0.6, 0, 0.5), 130, 1.8, 'fff6e6'); light('AREA', (3.2, -1.2, 2.2), (0.7, 0, 0.5), 45, 1.6, 'bfe6ff')
    M = Matrix.Translation((0.86, 0, 0.36)) @ Matrix.Rotation(math.radians(-52), 4, 'Z') @ Matrix.Rotation(math.radians(5), 4, 'X') @ Matrix.Scale(1.42, 4)
    def on(file, node, at, turn, k, lean=(0, 0)):
        for o in borrowed(file, node, (0, 0, 0), turn, k, lean): o.matrix_world = M @ Matrix.Translation(at) @ o.matrix_world
    on('things/things.gltf', 'fish', (0, 0, 0), 0, 1.0); on('things/things.gltf', 'shades', SHADES[:3], 0, SHADES[3], (SHADES[4], 0)); on('hats/hats.gltf', 'trilby', HAT[:3], HAT[5], HAT[3], (HAT[4], 5)); hair = stuff('moustache', '2a1a12', 0.6, bump=(40, 0.8), sheen=0.4)
    for s in (-1, 1): pipe([M @ (Vector(LIP) + Vector(p)) for p in ((0, 0, 0), (s * 0.030, -0.006, 0.006), (s * 0.062, 0.010, -0.010), (s * 0.092, 0.026, 0.004), (s * 0.104, 0.032, 0.024))], [0.012, 0.021, 0.017, 0.009, 0.002], hair)
    shoot('ad_fish')
SHADES = (0.0, -0.362, 0.150, 1.10, 2); HAT = (0.0, -0.245, 0.262, 1.16, 13, 0); LIP = (0.0, -0.466, 0.146)


@a_set
def ad_sock():
    """There used to be two."""
    start(12.0 / 5.0, 60, (0.0, -4.5, 0.58), (0.0, 0, 0.62), 'e8dcff', 0.6, exposure=0.25); cove('5a3680', back=2.2); light('AREA', (-2.2, -2.2, 2.8), (0.5, 0, 0.5), 75, 1.5, 'fff0dc'); light('AREA', (2.6, -0.8, 1.8), (0.6, 0, 0.5), 26, 1.2, 'ffc8e8'); f = washing_line(1.06); sock(Matrix.Translation((0.62, 0, f(0.6) - 0.012)) @ Matrix.Rotation(math.radians(5), 4, 'Y') @ Matrix.Scale(1.42, 4), knit(), 8)
    for x in (0.555, 0.70): peg(Matrix.Translation((x, 0, f(x) - 0.006)) @ Matrix.Scale(1.5, 4))
    for x in (-0.55, -0.30, 1.10): peg(Matrix.Translation((x, 0, f(x) + 0.012)) @ Matrix.Rotation(0.12, 4, 'Y') @ Matrix.Scale(1.5, 4))
    shoot('ad_sock')


@a_set
def ad_goat():
    """There used to be one. This is Keith, and Keith would like it to be known that he was only looking."""
    start(12.0 / 5.0, 62, (0.0, -5.9, 0.86), (0.0, 0, 0.80), 'e8dcff', 0.6, exposure=0.25); cove('5a3680', back=2.6); light('AREA', (-2.6, -2.8, 3.4), (0.5, 0, 0.7), 130, 1.8, 'fff0dc'); light('AREA', (3.2, -1.0, 2.2), (0.7, 0, 0.7), 60, 1.4, 'ffc8e8'); f = washing_line(1.50, 0.22)
    for x in (-0.02, 0.22): peg(Matrix.Translation((x, 0.0, f(x) + 0.012)) @ Matrix.Rotation(0.3 * (1 if x > 0.1 else -1), 4, 'Y') @ Matrix.Scale(1.5, 4))
    before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, 'assets', 'goat/goat.gltf')); new = [o for o in bpy.data.objects if o not in before]; arm = next(o for o in new if o.type == 'ARMATURE'); jaw = arm.matrix_world @ arm.data.bones['jaw'].tail_local; M = Matrix.Translation((0.92, 0.10, 0)) @ Matrix.Rotation(math.radians(-58), 4, 'Z') @ Matrix.Scale(1.12, 4)
    pose = arm.pose.bones
    for n, a in (('neck', (0, 0, 0)), ('head', (0, 0, 0))): pose[n].rotation_mode = 'XYZ'
    def coloured(name, bare=False):
        m = stuff(name, 'efe9dc', 0.85, sheen=0.3); t = m.node_tree; b = t.nodes['Principled BSDF']; v = t.nodes.new('ShaderNodeVertexColor'); s = t.nodes.new('ShaderNodeSeparateColor'); t.links.new(v.outputs[0], s.inputs[0]); r = t.nodes.new('ShaderNodeMapRange'); r.inputs[1].default_value = 0.30; r.inputs[2].default_value = 0.70; t.links.new(s.outputs[0], r.inputs[0]); mix = t.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.inputs[6].default_value = (*lin('efe4d0'), 1); mix.inputs[7].default_value = (*lin('8a4a22'), 1); t.links.new(r.outputs[0], mix.inputs[0]); mix2 = t.nodes.new('ShaderNodeMix'); mix2.data_type = 'RGBA'; mix2.inputs[7].default_value = (*lin('d9a79c'), 1); t.links.new(s.outputs[1], mix2.inputs[0]); t.links.new(mix.outputs[2], mix2.inputs[6]); t.links.new(mix2.outputs[2], b.inputs['Base Color']); return m
    coat = coloured('goat_skin'); horn = stuff('goat_horn', '6e5a44', 0.5, bump=(14, 0.5)); hoof = stuff('goat_hoof', '3a2e26', 0.4); eye = stuff('goat_eye', 'd99a2a', 0.06, coat=1.0); t = eye.node_tree; b = t.nodes['Principled BSDF']; g = t.nodes.new('ShaderNodeUVMap'); s = t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(g.outputs[0], s.inputs[0])
    def near(axis, most, flip=False):
        o_ = s.outputs[axis]
        if flip: q = t.nodes.new('ShaderNodeMath'); q.operation = 'SUBTRACT'; q.inputs[0].default_value = 1.0; t.links.new(o_, q.inputs[1]); o_ = q.outputs[0]
        a = t.nodes.new('ShaderNodeMath'); a.operation = 'ABSOLUTE'; t.links.new(o_, a.inputs[0]); c = t.nodes.new('ShaderNodeMath'); c.operation = 'LESS_THAN'; c.inputs[1].default_value = most; t.links.new(a.outputs[0], c.inputs[0]); return c.outputs[0]
    both = t.nodes.new('ShaderNodeMath'); both.operation = 'MULTIPLY'; t.links.new(near('X', 0.56), both.inputs[0]); t.links.new(near('Y', 0.20, True), both.inputs[1]); mx = t.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.inputs[6].default_value = (*lin('d99a2a'), 1); mx.inputs[7].default_value = (0.003, 0.003, 0.004, 1); t.links.new(both.outputs[0], mx.inputs[0]); t.links.new(mx.outputs[2], b.inputs['Base Color'])
    for o in new:
        if o.type != 'MESH' or o.name == 'Icosphere' or o.name == 'm_fur': o.hide_render = True; continue
        o.data.materials.clear(); o.data.materials.append({'m_coat': coat, 'm_horns': horn, 'm_hooves': hoof, 'm_eyes': eye}[o.name.split('.')[0]])
    root = [o for o in new if o.parent is None]
    for o in root: o.matrix_world = M @ o.matrix_world
    bpy.context.view_layer.update(); body = next(o for o in new if o.name.startswith('m_coat'))
    try:
        long_ = body.vertex_groups.new(name='long'); many = body.vertex_groups.new(name='many'); a = body.data.color_attributes[0]; n = {}
        for l, vi in enumerate(v.vertex_index for v in body.data.loops): n[vi] = a.data[l].color[:] if a.domain == 'CORNER' else a.data[vi].color[:]
        for vi, c in n.items(): long_.add([vi], min(1.0, 0.24 + 0.76 * c[2]) * (1 - c[1]), 'REPLACE'); many.add([vi], 1.0 - c[1], 'REPLACE')
        q = body.modifiers.new('hair', 'PARTICLE_SYSTEM'); ps = q.particle_system; st = ps.settings; st.type = 'HAIR'; st.count = 5200; st.hair_length = 0.105; st.hair_step = 5; st.child_type = 'INTERPOLATED'; st.rendered_child_count = 22; st.root_radius = 0.9; st.tip_radius = 0.1; st.radius_scale = 0.0011; st.clump_factor = 0.45; st.roughness_1 = 0.006; st.roughness_2 = 0.010; st.normal_factor = 0.010; st.tangent_factor = 0.0; st.object_align_factor = (0.0, 0.0, -0.030); ps.vertex_group_length = 'long'; ps.vertex_group_density = 'many'; st.material = 1
    except Exception as e: print('no hair:', e)
    J = M @ jaw; print('JAW', J[:]); sock(Matrix.Translation(J + Vector(BITE)) @ Matrix.Rotation(math.radians(-9), 4, 'Y') @ Matrix.Rotation(math.radians(-16), 4, 'Z') @ Matrix.Scale(0.98, 4), knit(), 30); shoot('ad_goat')
BITE = (-0.135, -0.09, -0.125)
