class_name Dazed extends Node3D
## What goes round somebody's head after a hard landing: five fat little stars and a yellow bird, which has something to say about it. Nobody is hurt; they only see stars.
const STARS := 5
const WIDE := 0.37						# metres from the middle of the ring to a star
const HIGH := 0.40						# and so far above the middle of the head
static var _star: ArrayMesh
static var _gold: StandardMaterial3D
static var _feathers: ShaderMaterial
static var _canary: ArrayMesh
var rig: HumanRig
var _t := 0.0
var _gone := -1.0						# seconds since they were sent away
var _ring := MultiMesh.new()
var _bird := MultiMesh.new()


## A star as one draws it, blown up like a cushion.
static func star() -> ArrayMesh:
	if _star: return _star
	const N := 70; const R := 9; const SIZE := 0.088; var v := PackedVector3Array(); var idx := PackedInt32Array(); var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_smooth_group(0)
	var at := func(i: int, j: int, side: float) -> Vector3: var a := TAU * i / N; var r := float(j) / R; var out := lerpf(0.50, 1.0, pow(0.5 + 0.5 * cos(5.0 * a), 1.5)); return Vector3(sin(a) * out * r, cos(a) * out * r, side * 0.36 * pow(1.0 - pow(r, 2.2), 0.55) * lerpf(1.0, 0.72 + 0.28 * out, r)) * SIZE
	for side: float in [1.0, -1.0]:
		for j in R: for i in N:
			var q := [at.call(i, j, side), at.call(i + 1, j, side), at.call(i + 1, j + 1, side), at.call(i, j + 1, side)]; var order := [0, 2, 1, 0, 3, 2] if side > 0.0 else [0, 1, 2, 0, 2, 3]
			if j == 0: order = order.slice(3) if side > 0.0 else order.slice(3)
			for k: int in order: s.add_vertex(q[k])
	s.index(); s.generate_normals(); _star = s.commit(); return _star


## A fat canary: everything about it is round. The colours say which part is which (see the shader).
static func canary() -> ArrayMesh:
	if _canary: return _canary
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_smooth_group(0)
	var blob := func(mid: Vector3, r: Vector3, turn: Basis, tint: Color, n: int, point := 0.0, along := 0.0) -> void:
		var at := func(i: int, j: int) -> Vector3: var a := TAU * i / (n * 2); var b := PI * j / n; var q := Vector3(sin(b) * cos(a), sin(b) * sin(a), -cos(b)); var thin := 1.0 - point * smoothstep(-0.3, 1.0, -q.z); return mid + turn * (Vector3(q.x * thin, q.y * thin, q.z) * r)
		for j in n: for i in n * 2:
			for k: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i + 1, j), Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]: var v: Vector3 = at.call(k.x, k.y); tint.r = clampf((absf(v.x) - 0.05) / along, 0.0, 1.0) if along > 0.0 else 0.0; s.set_color(tint); s.add_vertex(v)
	blob.call(Vector3(0, 0, 0.01), Vector3(0.088, 0.082, 0.125), Basis(Vector3.RIGHT, 0.14), Color(0, 0, 0.0), 14)
	blob.call(Vector3(0, 0.082, -0.098), Vector3(0.071, 0.068, 0.070), Basis(), Color(0, 0, 0.0), 14)
	blob.call(Vector3(0, 0.074, -0.178), Vector3(0.022, 0.017, 0.036), Basis(Vector3.RIGHT, -0.10), Color(0, 0, 0.75), 9, 0.9)
	for q: Array in [[0.0, 0.020, 0.090], [0.35, 0.014, 0.078], [-0.35, 0.014, 0.078]]: blob.call(Vector3(-sin(q[0]) * -0.03, 0.022, 0.165), Vector3(0.026, 0.009, q[2]), Basis(Vector3.UP, q[0]) * Basis(Vector3.RIGHT, -0.22), Color(0, 0, 0.2), 9)		# tail
	blob.call(Vector3(0, 0.155, -0.088), Vector3(0.010, 0.030, 0.014), Basis(Vector3.RIGHT, 0.5), Color(0, 0, 0.2), 7)		# one feather that stands up
	for x: float in [-1.0, 1.0]:
		blob.call(Vector3(x * 0.047, 0.098, -0.142), Vector3(0.0135, 0.016, 0.0135), Basis(), Color(0, 0, 1.0), 8)
		for k in 3: blob.call(Vector3(x * (0.135 - k * 0.012), 0.035, -0.012 + k * 0.034), Vector3(0.088 - k * 0.012, 0.010, 0.034), Basis(Vector3.UP, x * (-0.12 - k * 0.20)), Color(0, 1.0 if x > 0.0 else 0.0, 0.2), 10, 0.0, 0.17)
	s.index(); s.generate_normals(); _canary = s.commit(); return _canary


static func paint() -> void:
	if _gold == null:
		_gold = StandardMaterial3D.new(); _gold.albedo_color = Color(1.0, 0.70, 0.10); _gold.metallic = 0.15; _gold.roughness = 0.26; _gold.clearcoat_enabled = true; _gold.clearcoat = 0.7; _gold.clearcoat_roughness = 0.12; _gold.rim_enabled = true; _gold.rim = 0.35; _gold.emission_enabled = true; _gold.emission = Color(1.0, 0.55, 0.05); HumanRig.near(_gold, 0.25, 0.5)
		_feathers = ShaderMaterial.new(); _feathers.shader = preload("res://shaders/daze_bird.gdshader")
func _ready() -> void:
	top_level = true; physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; paint()
	_gold.emission_energy_multiplier = 0.10 if rig and rig.human and rig.human.world.mood and rig.human.world.mood.night else 0.5; _ring.transform_format = MultiMesh.TRANSFORM_3D; _ring.mesh = star(); _ring.instance_count = STARS; _bird.transform_format = MultiMesh.TRANSFORM_3D; _bird.use_custom_data = true; _bird.mesh = canary(); _bird.instance_count = 1
	for q: Array in [[_ring, _gold], [_bird, _feathers]]:
		var g := MultiMeshInstance3D.new(); g.multimesh = q[0]; g.material_override = q[1]; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
	_process(0.0)


## They can stand again: the stars go out one by one, and the bird has other things to do.
func leave() -> void: if _gone < 0.0: _gone = 0.0


func _process(dt: float) -> void:
	_t += dt; if _gone >= 0.0: _gone += dt
	if _gone > 1.1 or not is_instance_valid(rig): queue_free(); return
	var head := rig._drawn * rig.pose[rig.b.head] * Vector3(0, 0.19, 0); var to := head + Vector3.UP * (HIGH if _gone < 0.0 else HIGH + _gone * 0.3); global_position = to if _t <= dt else global_position.lerp(to, 1.0 - exp(-dt * 12.0))
	var lean := Basis(Vector3(cos(_t * 0.7), 0, sin(_t * 0.7)), 0.17)
	for i in STARS:
		var a := _t * 2.5 + TAU * i / STARS; var come := clampf((_t - i * 0.07) / 0.28, 0.0, 1.0); var k := come * (1.0 + 0.45 * sin(come * PI)); if _gone >= 0.0: k *= 1.0 - smoothstep(i * 0.07, i * 0.07 + 0.3, _gone)
		var at := lean * Vector3(cos(a) * WIDE, 0.035 * sin(_t * 4.0 + i * 1.9), sin(a) * WIDE); _ring.set_instance_transform(i, Transform3D((Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.BACK, sin(_t * 2.2 + i) * 0.35)).scaled(Vector3.ONE * maxf(k, 0.001)), at))
	var b := -_t * 3.3; var far := WIDE * 1.42; var up := 0.17 + 0.05 * sin(_t * 3.1); var size := 0.62 * smoothstep(0.1, 0.45, _t); if _gone >= 0.0: far += _gone * 1.6; up += _gone * _gone * 1.9; size *= 1.0 - smoothstep(0.7, 1.05, _gone)
	var spot := Vector3(cos(b) * far, up, sin(b) * far); var fly := Vector3(sin(b), 0.10 if _gone < 0.0 else 0.6, -cos(b)).normalized()
	_bird.set_instance_transform(0, Transform3D((Basis.looking_at(fly) * Basis(Vector3.BACK, -0.35)).scaled(Vector3.ONE * maxf(size, 0.001)), spot)); _bird.set_instance_custom_data(0, Color(_t * 34.0, 1.0, 0.0, 0.0))
