class_name RumbleGuest extends Node3D
## Somebody who lived in the bin, or right beside it, and does not care to be driven through. A pigeon flies off and is offended, a rat runs for it with its pizza, a chicken runs for it and says so, and a cat hops out, sits down and looks at you until you are sorry.
## Nothing ever touches them. When nobody looks any more they are somewhere else.
const TALL := { "cat": 0.0, "rat": 0.0, "pigeon": 0.0, "chicken": 0.0 }
var kind := ""
var who: Human
var v := Vector3.ZERO
var yaw := 0.0
var t := 0.0
var down := false				# has it landed
var body := Node3D.new()
var _look: Node3D
var _floor := 0.0
var _tick := 0
var _sat := 0.0
var _hop := 0.0; var _from := Vector3.ZERO; var _to := Vector3.ZERO; var _hops := 0; var _high := 0.35
var _squash := 0.0; var _squash_v := 0.0
var _gone := -1.0
var _want := 0.0
var _r: RandomNumberGenerator
var _say: Label3D


## at: where it comes out. away: to which side it wants to be. look, part: for those who have been there all along: exactly how they sat there.
func begin(what: String, at: Vector3, away: Vector3, h: Human, look := Transform3D(), part: RumbleParts.Part = null, r: RandomNumberGenerator = null) -> void:
	kind = what; who = h; _r = r; name = "Guest" + what.to_pascal_case(); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(body); global_position = at; _floor = at.y - 0.6; away.y = 0.0; away = away.normalized() if away.length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, r.randf() * TAU); yaw = atan2(away.x, away.z); _want = yaw; set_meta("asset", "city_dress")
	match what:
		"cat":
			_picture(part if part else _part("lean_milk", "cat_stone"), look.basis.get_scale().x if part else 1.0); v = away * r.randf_range(2.0, 2.8) + Vector3.UP * 4.6; Sfx.play("city_meow", at, -2.0, r.randf_range(0.95, 1.15))
		"rat":
			_picture(part if part else _part("pizza_tower", "rat"), look.basis.get_scale().x if part else 1.0); v = away * 4.4 + Vector3.UP * 2.6; Sfx.play("loose_squeak", at, 0.0, r.randf_range(0.95, 1.15)); var slice := RumbleParts.named("rubbish", "pizza"); if slice: var g := _mesh(slice, 1.0); g.position = Vector3(0, 0.075, 0.17); g.rotation = Vector3(-0.25, 0.3, 0.0); body.add_child(g)
		"pigeon":
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = NibbleFun.mesh("bird_pigeon"); mm.instance_count = 1; mm.set_instance_transform(0, Transform3D()); mm.set_instance_custom_data(0, Color(r.randf(), 0, 1, 0)); var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = NibbleLife.wings(); g.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2)); body.add_child(g); _look = g
			v = away * 3.0 + Vector3.UP * 5.2; Sfx.play("city_wings", at, -3.0, 1.15); Sfx.play("city_coo", at, 0.0, 1.35); Fx.burst(get_parent(), at, 9, 2.4, Vector2(0.05, 0.02), 1.8, 70.0, [Color(0.62, 0.64, 0.70), Color(0.85, 0.86, 0.90), Color(0.35, 0.37, 0.42)], -1.0)
		"chicken":
			if Beast.kinds.is_empty(): Beast.kinds = Data.read("beasts").kinds
			_look = Beast.body("chicken", r.randi() % 2); body.add_child(_look); var ap: AnimationPlayer = _look.find_children("*", "AnimationPlayer", true, false)[0]; ap.play("run"); ap.speed_scale = 1.6; v = away * 3.2 + Vector3.UP * 3.8; Sfx.play("loose_cluck", at, 0.0, r.randf_range(0.95, 1.1))
			Fx.burst(get_parent(), at, 12, 2.0, Vector2(0.05, 0.02), 2.0, 65.0, [Color(0.95, 0.9, 0.85), Color(0.62, 0.25, 0.12)], -1.2); _say = Beast.label(); _say.text = "BUKAAAK!"; _say.modulate.a = 1.0; _say.position.y = 0.85; add_child(_say)
	if part: yaw = look.basis.get_euler().y; global_position = look.origin
	rotation.y = yaw


static func _part(of: String, start: String) -> RumbleParts.Part: return RumbleParts.named(of, start)
func _mesh(p: RumbleParts.Part, k: float) -> MeshInstance3D:
	var g := MeshInstance3D.new(); g.mesh = p.mesh; for i in p.looks.size(): g.set_surface_override_material(i, p.looks[i])
	g.scale = Vector3.ONE * k * p.k; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; for n: String in ["home_x", "home_y", "home_z"]: g.set_instance_shader_parameter(n, Vector4(1 if n == "home_x" else 0, 1 if n == "home_y" else 0, 1 if n == "home_z" else 0, 0))
	g.set_instance_shader_parameter("stood", Vector4(global_position.x, global_position.y, global_position.z, 0)); return g
func _picture(p: RumbleParts.Part, k: float) -> void: var g := _mesh(p, k); g.position.y = -p.box.position.y * k * p.k; body.add_child(g); _look = g


func _process(dt: float) -> void:
	t += dt; _tick += 1; dt = minf(dt, 0.05)
	if _say: _say.modulate.a = clampf((3.0 - t) * 2.0, 0.0, 1.0); _say.outline_modulate.a = _say.modulate.a; if t > 3.2: _say.queue_free(); _say = null
	match kind:
		"pigeon": _fly(dt)
		"cat": _cat(dt)
		_: _run(dt)
	if kind != "pigeon" and global_position.y < _floor - 6.0: queue_free()
	if _tick % 20 == 0 and t > 4.0 and (kind != "cat" or t > 12.0) and not Rumble.seen(global_position, 70.0, 0.6): queue_free()


## Down to the ground, wherever that is here. Gives back whether it stands on it.
func _fall(dt: float) -> bool:
	if _tick % 3 == 0 or t < 0.1:
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.7, global_position + Vector3.DOWN * 5.0, 1)); _floor = r.position.y if not r.is_empty() else global_position.y - 9.0
	v.y -= 11.0 * dt; global_position += v * dt
	if global_position.y > _floor or v.y > 0.0: return false
	if v.y < -1.5 and not down: _squash_v = -5.0
	global_position.y = _floor; v.y = 0.0; down = true; return true
func _wall(way: Vector3, far: float) -> bool: return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.25, global_position + Vector3.UP * 0.25 + way * far, 1)).is_empty()
func _bounce(dt: float) -> void: _squash_v += (-_squash * 260.0 - _squash_v * 15.0) * dt; _squash += _squash_v * dt; body.scale = Vector3(1.0 - _squash * 0.6, 1.0 + _squash, 1.0 - _squash * 0.6)


# ---- a rat, a chicken ----------------------------------------------------------------------------------------------------
## Away from here, along the houses. A rat knows a crack in every wall; a chicken turns round and runs the other way.
func _run(dt: float) -> void:
	var on := _fall(dt); _bounce(dt); var rat := kind == "rat"; var fast := 5.2 if rat else 3.7
	if _gone >= 0.0:
		_gone += dt; global_position += Vector3(sin(yaw), 0, cos(yaw)) * dt * 1.6; body.scale = Vector3.ONE * maxf(1.0 - _gone * 4.0, 0.01); if _gone > 0.25: queue_free()
		return
	if on:
		_want += _r.randf_range(-1.0, 1.0) * dt * (2.0 if rat else 9.0); var car := _danger(); if car != Vector3.ZERO: _want = atan2(car.x, car.z)
		var way := Vector3(sin(yaw), 0, cos(yaw))
		if _tick % 4 == 0 and _wall(way, 0.55):
			if rat and t > 0.8: _gone = 0.0; Sfx.play("loose_squeak", global_position, -8.0, 1.25); return
			_want = yaw + (2.2 if _r.randf() < 0.5 else -2.2)
		yaw = rotate_toward(yaw, _want, dt * 9.0); way = Vector3(sin(yaw), 0, cos(yaw)); v = way * fast
	else: yaw = rotate_toward(yaw, atan2(v.x, v.z), dt * 8.0)
	rotation.y = yaw; if rat: var q := t * 34.0; body.position.y = absf(sin(q)) * 0.030 if on else 0.0; body.rotation = Vector3(sin(q * 2.0) * 0.10 if on else -v.y * 0.12, sin(q) * 0.13, 0.0)


## A car that comes near: away from its way. Nothing at all: nobody comes.
func _danger() -> Vector3:
	for h: Human in Human.all:
		if not is_instance_valid(h.city_car): continue
		var c := h.city_car.velocity * Vector3(1, 0, 1); var d := (global_position - h.city_car.global_position) * Vector3(1, 0, 1); if c.length() < 1.5 or d.length() > 7.0 or d.dot(c) < 0.0: continue
		var beside := d - c.normalized() * d.dot(c.normalized()); if beside.length() < 2.4: return beside.normalized() if beside.length() > 0.1 else c.cross(Vector3.UP).normalized()
	return Vector3.ZERO


# ---- a cat ---------------------------------------------------------------------------------------------------------------
## Out of the bin in one jump. It sits down, looks at whoever has done that, and turns after them. Then it has better things to do, and goes, one jump after the other.
func _cat(dt: float) -> void:
	_bounce(dt)
	if not down: if _fall(dt): _sat = t
	if not down: rotation.y = yaw; body.rotation.x = clampf(-v.y * 0.05, -0.3, 0.3); return
	body.rotation.x = move_toward(body.rotation.x, 0.0, dt * 3.0)
	if _hop > 0.0:
		_hop = maxf(_hop - dt / 0.42, 0.0); var u := 1.0 - _hop; global_position = _from.lerp(_to, u) + Vector3.UP * 4.0 * _high * u * (1.0 - u); body.rotation.x = -0.35 * cos(u * PI); if _hop == 0.0: _squash_v = -2.6
		return
	var car := _danger(); var to := (who.global_position - global_position) if is_instance_valid(who) else Vector3.FORWARD
	if car != Vector3.ZERO: _jump(car, 2.0, 0.7); return
	if t - _sat < 9.0:
		_want = atan2(to.x, to.z); var off := wrapf(_want - yaw, -PI, PI)
		if absf(off) > 0.5 and _tick % 24 == 0: _squash_v = 1.6; yaw += clampf(off, -1.1, 1.1); Sfx.play("loose_bag", global_position, -26.0, 2.0)		# all of it at once, the way they do
		rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-dt * 16.0)); return
	if _tick % 14 == 0: _hops += 1; var off := -to * Vector3(1, 0, 1); _jump(off.normalized().rotated(Vector3.UP, _r.randf_range(-0.7, 0.7)), 1.5, 0.34)
func _jump(way: Vector3, far: float, high: float) -> void:
	for turn: float in [0.0, 0.9, -0.9, 1.8, -1.8, PI]:
		var go := way.rotated(Vector3.UP, turn); if _wall(go, far + 0.4): continue
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + go * far + Vector3.UP * 1.2, global_position + go * far + Vector3.DOWN * 1.5, 1)); if r.is_empty(): continue
		_from = global_position; _to = r.position; _hop = 1.0; _high = high; yaw = atan2(go.x, go.z); rotation.y = yaw; _squash_v = 2.4; return


# ---- a pigeon ------------------------------------------------------------------------------------------------------------
func _fly(dt: float) -> void:
	var flat := v * Vector3(1, 0, 1); var way := flat.normalized().rotated(Vector3.UP, dt * 0.45); if _tick % 5 == 0 and _wall(way, 4.0): way = way.rotated(Vector3.UP, 0.8)
	v = way * minf(flat.length() + dt * 3.5, 8.5) + Vector3.UP * lerpf(v.y, 2.6, 1.0 - exp(-dt * 0.7)); global_position += v * dt; yaw = atan2(way.x, way.z); rotation.y = yaw; body.rotation.x = -clampf(v.y / maxf(v.length(), 0.1), -0.7, 0.7) * 0.7
	if t > 14.0: queue_free()
