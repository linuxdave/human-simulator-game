class_name Winter extends Node3D
## Snow, and a tree with lights on it in the square. When it is winter outside it is winter here, or whenever the settings say so.

const REACH := 17.0				# metres of falling snow round each player
signal changed(on: bool)
static var now: Winter
var main: Main
var world: World
var plan: Dictionary
var on := false
var presents: Array[Present] = []
var _all: Node3D
var _snow: Array[GPUParticles3D] = []
var _roof: GPUParticlesCollisionHeightField3D
var _lamps: Array[OmniLight3D] = []


func setup(m: Main) -> void: now = self; main = m; world = m.world; plan = Data.read("winter"); Bus.settings_changed.connect(look); look()
static func season() -> bool: var d := Time.get_date_dict_from_system(); return (d.month == 12 and d.day >= 12) or (d.month == 1 and d.day <= 10)


func look() -> void:
	var s: String = Save.state.settings.snow; var want := s == "on" or (s == "auto" and season()); if want == on: return
	on = want; Packs.snow(on); changed.emit(on)
	if on: _build()
	elif _all: _all.queue_free(); _all = null; _snow.clear(); _lamps.clear(); presents.clear(); _roof = null


func _build() -> void:
	_all = Node3D.new(); add_child(_all); if world.districts.has("old_town"): _tree()
	_roof = GPUParticlesCollisionHeightField3D.new(); _roof.size = Vector3(REACH * 2.4, 70.0, REACH * 2.4); _roof.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512; _roof.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED; _all.add_child(_roof)
	for i in 2: _snow.append(_flakes()); _all.add_child(_snow[i])


func _flakes() -> GPUParticles3D:
	var p := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(REACH, 4.0, REACH); m.direction = Vector3.DOWN; m.spread = 12.0; m.initial_velocity_min = 0.9; m.initial_velocity_max = 1.7; m.gravity = Vector3(0.10, -0.05, 0.05); m.scale_min = 0.5; m.scale_max = 1.5
	m.turbulence_enabled = true; m.turbulence_noise_strength = 0.7; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = 0.03; m.turbulence_influence_max = 0.10; m.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT; p.process_material = m
	var ball := GradientTexture2D.new(); var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.45, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0)]); ball.gradient = g; ball.fill = GradientTexture2D.FILL_RADIAL; ball.fill_from = Vector2(0.5, 0.5); ball.fill_to = Vector2(1.0, 0.5); ball.width = 32; ball.height = 32
	var q := QuadMesh.new(); q.size = Vector2(0.050, 0.050); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(1.0, 1.0, 1.0, 0.92); s.albedo_texture = ball; s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; s.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; s.emission_enabled = true; s.emission = Color(0.62, 0.70, 0.86); s.emission_energy_multiplier = 0.10; q.material = s; p.draw_pass_1 = q
	p.amount = 2600; p.lifetime = 8.0; p.preprocess = 7.0; p.local_coords = false; p.randomness = 0.6; p.collision_base_size = 0.02; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_aabb = AABB(Vector3(-REACH - 4, -18, -REACH - 4), Vector3(REACH * 2 + 8, 28, REACH * 2 + 8)); return p


## Where the lamps go: just inside the outline of the tree, round and round and up.
func _tree() -> void:
	var at: Vector3 = main._floor(plan.tree[0], plan.tree[1]); var tree := Node3D.new(); _all.add_child(tree); tree.global_position = at; var mesh := Packs.mesh("trees", plan.kind); var g := MeshInstance3D.new(); g.mesh = mesh; g.scale = Vector3.ONE * float(plan.k); tree.add_child(g); var tall := mesh.get_aabb().size.y * float(plan.k)
	var body := StaticBody3D.new(); body.collision_layer = 1; var c := CollisionShape3D.new(); var cyl := CylinderShape3D.new(); cyl.radius = 0.32; cyl.height = tall; c.shape = cyl; c.position.y = tall * 0.5; body.add_child(c); tree.add_child(body)
	const TALL := 34; const AROUND := 18; var out := PackedVector3Array(); out.resize(TALL * AROUND)
	for i in mesh.get_surface_count():
		var v: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		for q in v: var y := clampi(int(q.y * float(plan.k) / tall * TALL), 0, TALL - 1); var a := posmod(int((atan2(q.x, q.z) / TAU + 1.0) * AROUND), AROUND); var was := out[y * AROUND + a]; if Vector2(q.x, q.z).length() * float(plan.k) > Vector2(was.x, was.z).length(): out[y * AROUND + a] = q * float(plan.k)
	var tones := [Color(1.0, 0.05, 0.03), Color(1.0, 0.50, 0.05), Color(0.05, 0.22, 1.0), Color(0.05, 0.85, 0.14), Color(1.0, 0.70, 0.36)]; var many: int = plan.lamps; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var ball := SphereMesh.new(); ball.radius = 0.055; ball.height = 0.11; ball.radial_segments = 10; ball.rings = 5; var sm := ShaderMaterial.new(); sm.shader = preload("res://shaders/bulb.gdshader"); ball.material = sm; mm.mesh = ball; mm.instance_count = many
	var ends: Array[Vector3] = []; for q in out: if q.y > tall * 0.16 and q.y < tall * 0.95 and Vector2(q.x, q.z).length() > 0.05: ends.append(q)		# in rows from below, and round in every row
	for i in many: var q := ends[mini(int(float(i) / many * ends.size()), ends.size() - 1)]; mm.set_instance_transform(i, Transform3D(Basis(), q * Vector3(0.80, 1.0, 0.80) + Vector3.DOWN * 0.03)); mm.set_instance_color(i, tones[i % tones.size()])
	var lights := MultiMeshInstance3D.new(); lights.multimesh = mm; lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; tree.add_child(lights); var star := MeshInstance3D.new(); star.mesh = _star(); star.position.y = tall + 0.18; tree.add_child(star)
	for q: Array in [[0.24, 0.0, Color(1.0, 0.62, 0.30)], [0.45, 2.2, Color(1.0, 0.40, 0.26)], [0.68, 4.3, Color(0.50, 0.66, 1.0)]]: var l := OmniLight3D.new(); l.light_color = q[2]; l.omni_range = 9.0; l.position = Vector3(sin(q[1]) * 2.3, tall * q[0], cos(q[1]) * 2.3); l.distance_fade_enabled = true; l.distance_fade_begin = 60.0; tree.add_child(l); _lamps.append(l)
	var n := 0
	for d: Dictionary in plan.presents:
		var a: float = TAU * (n + 0.4) / plan.presents.size(); var spot: Vector3 = main._floor(at.x + sin(a) * (2.1 + 0.55 * (n % 2)), at.z + cos(a) * (2.1 + 0.55 * (n % 2))); var p := Present.make(d, spot, a * 1.7); _all.add_child(p); p.opened.connect(_open); presents.append(p); n += 1
		if Save.state.opened.has(d.id): p.already(); _thing(p, false)


func _star() -> ArrayMesh:
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		for i in 10:
			var a := i * PI / 5.0; var b := (i + 1) * PI / 5.0; var ra := 0.42 if i % 2 == 0 else 0.17; var rb := 0.17 if i % 2 == 0 else 0.42; var q := [Vector3(0, 0, 0.11 * side), Vector3(sin(a) * ra, cos(a) * ra, 0), Vector3(sin(b) * rb, cos(b) * rb, 0)]
			if side < 0.0: q = [q[0], q[2], q[1]]
			for v: Vector3 in q: t.add_vertex(v)
	t.generate_normals(); var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.78, 0.25); m.metallic = 0.8; m.roughness = 0.25; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.emission_enabled = true; m.emission = Color(1.0, 0.70, 0.20); m.emission_energy_multiplier = 1.6; t.set_material(m); return t.commit()


## Out it comes. It has a name of its own, so it can be taken home for good.
func _open(p: Present, h: Human) -> void:
	Save.state.opened.append(p.id); Save.touch(); _thing(p, true); for d: Dictionary in plan.presents: if d.id == p.id: Bus.toast.emit(d.say, "")
	if not Save.has(plan.hat): main.give(plan.hat, h)


func _thing(p: Present, jump: bool) -> void:
	var uid := "winter:" + p.id; for q: Node in world.props.get_children(): if q is Prop and q.uid == uid: return
	var away := (p.global_position - presents_middle()).normalized(); var t := Prop.make(p.kind, Transform3D(Basis(Vector3.UP, p.rotation.y), p.global_position + (Vector3.UP * 0.75 if jump else away * 1.3 + Vector3.UP * 0.05))); t.uid = uid; world.props.add_child(t); if jump: t.sleeping = false; t.linear_velocity = away * 2.0 + Vector3.UP * 7.0; t.angular_velocity = Vector3(1.4, 2.0, -0.8)


## Whether snow lies there. near: how far above the ground it may still be.
func lies(p: Vector3, near := 0.5) -> bool: return on and p.x < 240.0 and p.z > -190.0 and p.y > -1.2 and p.y < 200.0 and absf(p.y - world.terrain.height_at(p.x, p.z)) < near


## The people of the town know their way by heart, but not that there is a tree in it.
func round_it(way: PackedVector3Array) -> PackedVector3Array:
	if not on or presents.is_empty() or way.size() < 2: return way
	const CLEAR := 3.6; const WIDE := 4.9; var c := Vector2(plan.tree[0], plan.tree[1]); var out := PackedVector3Array([way[0]])
	for i in range(1, way.size()):
		var a := out[-1]; var b := way[i]; var from := Vector2(a.x, a.z); var to := Vector2(b.x, b.z)
		if to.distance_to(c) < WIDE: to = c + (to - c + Vector2(0.01, 0.0)).normalized() * WIDE; b.x = to.x; b.z = to.y
		var n := Geometry2D.get_closest_point_to_segment(c, from, to); var off := n.distance_to(c)
		if off < CLEAR - 0.2: var side := (n - c) / off if off > 0.05 else (to - from).orthogonal().normalized(); out.append(Vector3(c.x + side.x * WIDE, (a.y + b.y) * 0.5, c.y + side.y * WIDE))
		out.append(b)
	return out


func presents_middle() -> Vector3: return Vector3(plan.tree[0], 0.0, plan.tree[1])


## Two things worth knowing, for somebody who has just looked out of the window.
var _since := 0.0
var _told := 0
func _tell(dt: float) -> void:
	if _told > 1 or not main.human or not main.human.playing(): return
	_since += dt
	if _told == 0 and _since > 5.0: _told = 1; if Save.state.opened.is_empty() and not presents.is_empty(): Bus.toast.emit("It has snowed in the night. There is a tree in the square, with something under it.", "")
	if _told == 1 and _since > 17.0: _told = 2; if int(Save.state.stats.get("snowballs", 0)) == 0: Bus.toast.emit("You can lick the snow. Everybody does.", "")


func _process(dt: float) -> void:
	if not on or _snow.is_empty(): return
	_tell(dt)
	for i in 2:
		var h: Human = Human.all[i] if i < Human.all.size() else null; _snow[i].visible = h != null and h.global_position.y < 300.0; if h == null: continue
		var c := h.camera.cam.global_position if h.camera else h.global_position; var to := c + Vector3.UP * 5.5; if _snow[i].global_position.distance_to(to) > 60.0: _snow[i].global_position = to; _snow[i].restart()
		_snow[i].global_position = to
	var m := Human.all[0].global_position.snapped(Vector3(5, 5, 5)); if _roof.global_position.distance_to(m) > 1.0: _roof.global_position = m
	var late: bool = world.mood.lamp_power > 0.0; for l in _lamps: l.light_energy = 2.4 if late else 0.35
