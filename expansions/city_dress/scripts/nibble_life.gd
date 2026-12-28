class_name NibbleLife extends Node3D
## What moves in New Nibbling without being asked: pigeons that fly up when somebody comes, gulls over the water, and steam where it is warm below.

const GONE := 21.3				# at this hour the pigeons go to bed
const BACK := 6.0
const GULLS := [[Vector3(-775, 22, -680), 6, 14.0, 34.0], [Vector3(-466, 24, -770), 5, 14.0, 30.0], [Vector3(-250, 20, -395), 5, 12.0, 28.0], [Vector3(-800, 20, -350), 5, 12.0, 30.0]]		# where, how many, how wide they fly at least and at most

class Flock:
	var at := Vector3.ZERO
	var r := 1.6
	var here: MultiMeshInstance3D
	var air: MultiMeshInstance3D
	var birds: Array[Dictionary] = []		# {"p": where it stands, "yaw", "do": seconds until it does something, "peck", "a", "wide", "high", "from"}
	var up := false
	var t := 0.0
	var land := 0.0

var fun: NibbleFun
var flocks: Array[Flock] = []
var steam: MultiMeshInstance3D
var _tick := 0
static var _wings: ShaderMaterial


func setup(f: NibbleFun) -> void:
	fun = f; var r := RandomNumberGenerator.new(); r.seed = 11
	for q: Array in fun.plan.flocks:
		var k := Flock.new(); k.at = Vector3(q[0], q[1], q[2]); k.r = q[3]; var n := r.randi_range(6, 10)
		for i in n: k.birds.append({ "p": _spot(k), "yaw": randf() * TAU, "do": randf() * 3.0, "peck": 0.0, "a": randf() * TAU, "wide": randf_range(5.0, 10.0), "high": randf_range(5.0, 9.5), "from": Vector3.ZERO, "fast": randf_range(0.75, 1.1) })
		k.here = _crowd("pigeon_one", n, 60.0, null); k.air = _crowd("bird_pigeon", n, 150.0, wings()); k.air.visible = false; for i in n: k.air.multimesh.set_instance_custom_data(i, Color(randf(), 0, 0, 0))
		k.here.position = k.at; k.air.position = k.at; k.air.custom_aabb = AABB(Vector3(-14, -1, -14), Vector3(28, 14, 28)); k.here.custom_aabb = AABB(Vector3(-k.r - 0.5, -0.1, -k.r - 0.5), Vector3(k.r * 2.0 + 1.0, 0.7, k.r * 2.0 + 1.0)); _stand(k); flocks.append(k)
	_gulls(r); _steam()
## One material for everything that flies: the wings beat in the shader. A bird whose custom data say how wide it flies does its rounds by itself.
static func wings() -> ShaderMaterial:
	if _wings == null: _wings = ShaderMaterial.new(); _wings.shader = preload("res://shaders/city_bird.gdshader"); for k: String in ["book_color", "lamp_map"]: _wings.set_shader_parameter(k, DressCells.material("book").get_shader_parameter(k))
	return _wings
func _crowd(piece: String, n: int, far: float, m: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = m != null; mm.mesh = NibbleFun.mesh(piece); mm.instance_count = n; var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = m; g.visibility_range_end = far; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; g.set_meta("asset", piece); add_child(g); return g
func _spot(k: Flock) -> Vector3: var a := randf() * TAU; var d := sqrt(randf()) * k.r; return Vector3(sin(a) * d, 0, cos(a) * d)


func _gulls(r: RandomNumberGenerator) -> void:
	for f: Array in GULLS:
		var g := _crowd("bird_gull", f[1], 340.0, wings()); g.position = f[0]; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3(-46, -12, -46), Vector3(92, 24, 92))
		for i: int in f[1]: g.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(r.randf_range(-8, 8), r.randf_range(-5, 6), r.randf_range(-8, 8)))); g.multimesh.set_instance_custom_data(i, Color(r.randf(), r.randf_range(f[2], f[3]), r.randf_range(5.0, 7.5) * (1.0 if r.randf() < 0.65 else -1.0), r.randf_range(0.8, 2.6)))


## Soft and white, over vents and gratings. All of it is one drawing.
func _steam() -> void:
	var list: Array = fun.plan.steam; const N := 7; var q := QuadMesh.new(); q.size = Vector2.ONE; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/city_steam.gdshader"); m.set_shader_parameter("lamp_map", DressCells.material("book").get_shader_parameter("lamp_map")); q.material = m
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = list.size() * N
	for i in list.size(): var p: Array = list[i]; for k in N: mm.set_instance_transform(i * N + k, Transform3D(Basis(), Vector3(p[0], p[1], p[2]))); mm.set_instance_custom_data(i * N + k, Color(float(k) / N + randf() * 0.05, float(p[3]), 1.5 + 2.2 * float(p[3]), randf()))
	steam = MultiMeshInstance3D.new(); steam.multimesh = mm; steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; steam.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; steam.set_meta("asset", "steam"); add_child(steam)


# ---- the pigeons ---------------------------------------------------------------------------------------------------------
func _process(dt: float) -> void:
	_tick += 1; var hour: float = fun.main.world.mood.hour; var night := hour > GONE or hour < BACK
	for i in flocks.size():
		var k := flocks[i]; if (i + _tick) % 3 == 0 or k.up: _watch(k, dt if k.up else dt * 3.0, night)


func _watch(k: Flock, dt: float, night: bool) -> void:
	var far := INF; var scared := false
	for h in Human.all:
		if not is_instance_valid(h): continue
		var d := h.global_position - k.at; if absf(d.y) > 4.0: d.y *= 3.0
		else: d.y = 0.0
		var l := d.length(); far = minf(far, l); if l < k.r + (3.0 if h.velocity.length() > 3.5 else 1.7) and h.velocity.length() > 0.8: scared = true
	if not k.up:
		if night:
			if far > 45.0: k.here.visible = false
		elif not k.here.visible and far > 30.0: k.here.visible = true
		if far > 60.0 or not k.here.visible: return
		if scared or (night and far < 12.0): _off(k); return
		_peck(k, dt); return
	k.t += dt; if far > 140.0: k.up = false; k.air.visible = false; k.here.visible = not night; _stand(k); return
	if k.land == 0.0 and k.t > 7.0 and far > k.r + 5.0 and not night: k.land = k.t; for b in k.birds: b.to = _spot(k)
	if night and k.t > 9.0: k.up = false; k.air.visible = false; return
	if k.land > 0.0 and k.t - k.land > 3.4:
		k.up = false; k.air.visible = false; k.here.visible = true; for b in k.birds: b.p = b.to
		_stand(k); return
	_fly(k)


func _off(k: Flock) -> void:
	k.up = true; k.t = 0.0; k.land = 0.0; k.here.visible = false; k.air.visible = true; Sfx.play("city_wings", k.at + Vector3.UP, -1.0, randf_range(0.9, 1.1)); for b in k.birds: b.from = b.p; b.a = atan2(b.p.x, b.p.z) + randf_range(-0.4, 0.4)
	_fly(k)


## Everybody up at once, twice round, and down again.
func _fly(k: Flock) -> void:
	var mm := k.air.multimesh
	for i in k.birds.size():
		var b := k.birds[i]; var p := _where(k, b, k.t); var q := _where(k, b, k.t + 0.06); var d := q - p; if d.length_squared() < 0.00001: d = Vector3.FORWARD
		var flat := Vector3(d.x, 0, d.z); var face_ := Basis.looking_at(-(flat.normalized() + Vector3.UP * clampf(d.normalized().y, -0.7, 0.7) * 0.6).normalized(), Vector3.UP) if flat.length_squared() > 0.000001 else Basis(); mm.set_instance_transform(i, Transform3D(face_, p))
		var glide := 0.25 if k.land > 0.0 and k.t - k.land > 0.6 and k.t - k.land < 2.4 else 1.0; mm.set_instance_custom_data(i, Color(float(i) * 0.137, 0.0, glide, 0.0))
func _where(k: Flock, b: Dictionary, t: float) -> Vector3:
	var out := smoothstep(0.0, 1.9, t * float(b.fast) * 1.2); var a: float = b.a + t * 0.95 * float(b.fast); var wide: float = b.wide * out; var circle := Vector3(sin(a) * wide, float(b.high) * smoothstep(0.0, 2.2, t * float(b.fast)) + 0.7 * sin(t * 1.7 + float(b.high)) * out, cos(a) * wide); var p: Vector3 = (b.from as Vector3).lerp(circle, out); p.y = maxf(circle.y, 0.05)
	if k.land > 0.0: var u := smoothstep(0.0, 3.2, t - k.land); p = p.lerp(b.to, u); p.y = maxf(p.y, 0.02)
	return p


func _stand(k: Flock) -> void: for i in k.birds.size(): _set_down(k, i)
func _set_down(k: Flock, i: int) -> void: var b := k.birds[i]; k.here.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, b.yaw) * Basis(Vector3.RIGHT, float(b.peck)), b.p))
## They peck, look round, and walk three steps for no reason.
func _peck(k: Flock, dt: float) -> void:
	for i in k.birds.size():
		var b := k.birds[i]; b["do"] = float(b["do"]) - dt; var left: float = b["do"]
		if left < 0.0: b["do"] = randf_range(0.7, 3.6); b.how = randi() % 5; b.yaw = float(b.yaw) + (randf_range(-1.2, 1.2) if int(b.how) < 2 else 0.0)
		var how: int = b.get("how", 4)
		if how in [2, 3] and left < 0.9 and left > 0.0: b.peck = 0.55 * absf(sin(left * 10.5)); _set_down(k, i)
		elif how == 1 and left < 0.8 and left > 0.0:
			var p: Vector3 = b.p + Vector3(sin(b.yaw), 0, cos(b.yaw)) * dt * 0.42; if p.length() < k.r: b.p = p
			else: b.yaw = float(b.yaw) + dt * 3.0
			b.peck = 0.10 * sin(left * 26.0); _set_down(k, i)
		elif float(b.peck) != 0.0 or left < 0.05: b.peck = 0.0; _set_down(k, i)
