class_name Birds extends Node3D
## Gulls along the sea and pigeons in the square. They potter about, take off when someone comes too close, circle, and settle again. All of them are one draw call.

enum { STAND, UP, FLY, DOWN }
const HOLD := 0.36					# seconds a frightened bird thinks before it jumps
var human: Human
var world: World
var birds: Array[Dictionary] = []
var flocks: Array = []
var mm: MultiMesh
var scared := 0						# how many times birds have taken off because of the Human
var _r := RandomNumberGenerator.new()
var _t := 0.0


func setup(w: World, h: Human) -> void:
	world = w; human = h; _r.seed = 9; flocks = Data.read("birds").flocks; var n := 0; for f: Dictionary in flocks: n += int(f.n)
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = bird_mesh(); mm.instance_count = n; var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.custom_aabb = AABB(Vector3(-300, -10, -300), Vector3(700, 90, 700)); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; g.ignore_occlusion_culling = true; add_child(g)
	for f in flocks.size():
		for i in int(flocks[f].n):
			var p := _spot(f); var up: bool = flocks[f].get("aloft", false) or p == Vector3.INF; if p == Vector3.INF: p = _over(f)
			birds.append({ "flock": f, "gull": flocks[f].kind == "gull", "at": p if not up else _over(f), "v": Vector3.ZERO, "yaw": _r.randf() * TAU, "state": FLY if up else STAND, "wait": _r.randf_range(0.5, 6.0), "goal": p, "to": p, "phase": _r.randf() * TAU, "beat": 0.0, "fold": 0.0 if up else 1.0, "bank": 0.0, "fright": -1.0, "spin": 1.0 if _r.randf() < 0.5 else -1.0, "tall": _r.randf_range(7.0, 19.0), "wide": _r.randf_range(9.0, 26.0) })
	for i in birds.size(): _draw(i)


## Somewhere solid and flat to stand, or INF.
func _spot(f: int) -> Vector3:
	var c: Array = flocks[f].at; var space := world.get_world_3d().direct_space_state
	for k in 12:
		var a := _r.randf() * TAU; var d := sqrt(_r.randf()) * float(flocks[f].radius); var x: float = c[0] + cos(a) * d; var z: float = c[1] + sin(a) * d; var y := world.terrain.height_at(x, z)
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y + float(flocks[f].get("from", 6.0)), z), Vector3(x, y - 0.5, z), 1)); var p: Vector3 = r.position if not r.is_empty() else Vector3(x, y, z)
		if (r.is_empty() or r.normal.y > 0.86) and p.y > world.terrain.sea + 0.12 and (human == null or p.distance_to(human.global_position) > 7.0): return p
	return Vector3.INF


func _over(f: int) -> Vector3: var c: Array = flocks[f].at; return Vector3(c[0] + _r.randf_range(-20, 20), world.terrain.sea + _r.randf_range(12, 24), c[1] + _r.randf_range(-20, 20))


## From the other side of the bay nobody can tell whether a gull flaps.
var _far := false; var _look := 0
func _process(dt: float) -> void:
	if birds.is_empty(): return
	_look -= 1; if _look <= 0: _look = 12; _far = not _anybody()
	if _far: return
	if Human.all.size(): human = Human.all[Engine.get_process_frames() % Human.all.size()]		# they watch both, in turns
	dt = minf(dt, 0.05); _t += dt; var h := human.global_position; var speed := human.velocity.length(); var fear := 2.0 + speed * 0.42 + (3.0 if human.perch() else 0.0); var tip := human.tongue.tip if human.tongue.state != Tongue.IN else Vector3.INF
	for i in birds.size():
		var b := birds[i]; var at: Vector3 = b.at; var near := at.distance_squared_to(h)
		if near > 22500.0 and b.state == STAND: continue
		match int(b.state):
			STAND:
				b.wait -= dt; b.beat = move_toward(b.beat, 0.0, dt * 5.0); b.fold = move_toward(b.fold, 1.0, dt * 4.0)
				if b.fright > 0.0:
					b.fright -= dt
					if b.fright <= 0.0: _off(i)
				elif near < fear * fear or (tip != Vector3.INF and at.distance_squared_to(tip) < 1.2): b.fright = _r.randf_range(0.01, 0.16); _alarm(i)
				elif b.wait <= 0.0:		# a few steps, or a turn, or a peck
					b.wait = _r.randf_range(0.5, 4.0); b.peck = 0.5 if _r.randf() < 0.5 else 0.0; if _r.randf() < 0.7: b.yaw += _r.randf_range(-1.2, 1.2); var s: Vector3 = at + Vector3(sin(b.yaw), 0, cos(b.yaw)) * _r.randf_range(0.1, 0.45); var y := world.terrain.height_at(s.x, s.z); if absf(y - at.y) < 0.12: b.to = Vector3(s.x, y, s.z)
				if at.distance_squared_to(b.to) > 0.0004: b.at = at.move_toward(b.to, dt * 0.5); b.phase += dt * 11.0
				b.peck = maxf(b.get("peck", 0.0) - dt, 0.0)
			UP:
				b.v = (b.v as Vector3).lerp((b.goal as Vector3).normalized() * 7.0 + Vector3.UP * 4.6, 1.0 - exp(-dt * 3.0)); b.at = at + b.v * dt; b.wait -= dt; b.beat = 1.0; b.fold = move_toward(b.fold, 0.0, dt * 7.0); if b.wait <= 0.0: b.state = FLY; b.wait = _r.randf_range(8.0, 26.0); b.spin = 1.0 if _r.randf() < 0.5 else -1.0
			FLY:
				var c: Array = flocks[b.flock].at; var o := at - Vector3(c[0], 0, c[1]); o.y = 0.0; var r := o.length(); var about: Vector3 = Vector3(-o.z, 0, o.x).normalized() * float(b.spin) if r > 0.5 else Vector3.RIGHT; var tall: float = world.terrain.sea + 2.6 + b.tall + sin(_t * 0.23 + b.phase) * 2.0
				var want: Vector3 = (about * 7.5 - o.normalized() * (r - float(b.wide)) * 0.45).limit_length(8.5) + Vector3.UP * clampf((tall - at.y) * 0.5, -2.2, 2.6); want += Vector3(sin(_t * 0.7 + b.phase * 3.0), 0, cos(_t * 0.6 + b.phase * 5.0)) * 1.6
				b.v = (b.v as Vector3).lerp(want, 1.0 - exp(-dt * 1.4)); b.at = at + b.v * dt; var lazy := 0.5 + 0.5 * sin(_t * 0.55 + b.phase * 2.0); b.beat = lerpf(b.beat, clampf(b.v.y * 0.35 + 0.25, 0.0, 1.0) * smoothstep(0.35, 0.7, lazy) if b.gull else 0.8, dt * 3.0); b.fold = 0.0; b.wait -= dt
				if b.wait <= 0.0: var s := _spot(b.flock); b.wait = 4.0; if s != Vector3.INF and not flocks[b.flock].get("aloft", false): b.state = DOWN; b.to = s
			DOWN:
				var d: Vector3 = b.to - at; var far := d.length(); var want: Vector3 = d.normalized() * clampf(far * 0.9, 1.1, 8.0); if Vector2(d.x, d.z).length() > 5.0: want.y = maxf(want.y, -1.6)
				b.v = (b.v as Vector3).lerp(want, 1.0 - exp(-dt * 3.2)); b.at = at + b.v * dt; b.beat = 1.0 if far < 4.0 else 0.15; if far < 0.16: b.at = b.to; b.state = STAND; b.v = Vector3.ZERO; b.wait = _r.randf_range(0.6, 3.0)
				elif (b.to as Vector3).distance_to(h) < 5.0: b.state = FLY; b.wait = 5.0
		if b.state != STAND: var low := world.terrain.height_at(b.at.x, b.at.z) + (0.02 if b.state == DOWN else 1.4); if b.at.y < low: b.at.y = low; b.v.y = maxf(b.v.y, 2.0)		# over the hills, not through them
		if b.state != STAND: var v: Vector3 = b.v; var y0: float = b.yaw; b.yaw = lerp_angle(y0, atan2(v.x, v.z), 1.0 - exp(-dt * 7.0)); b.bank = lerpf(b.bank, clampf(wrapf(b.yaw - y0, -PI, PI) / maxf(dt, 0.001) * -0.42, -0.9, 0.9), dt * 4.0); b.phase += dt * (9.0 if b.gull else 15.0) * (0.35 + b.beat)
		else: b.bank = 0.0
		_draw(i)


func _anybody() -> bool:
	var eye := get_viewport().get_camera_3d(); var from: Array = Human.all.map(func(h: Human) -> Vector3: return h.global_position); if eye: from.append(eye.global_position)
	for f: Dictionary in flocks: for p: Vector3 in from: if Vector2(p.x - float(f.at[0]), p.z - float(f.at[1])).length() < 400.0: return true
	return false


func _alarm(i: int) -> void:
	for j in birds.size(): if j != i and birds[j].state == STAND and birds[j].fright < 0.0 and (birds[j].at as Vector3).distance_squared_to(birds[i].at) < 22.0 and _r.randf() < 0.75: birds[j].fright = _r.randf_range(0.05, HOLD)


func _off(i: int) -> void:
	var b := birds[i]; var away: Vector3 = b.at - human.global_position; away.y = 0.0; away = away.normalized().rotated(Vector3.UP, _r.randf_range(-0.6, 0.6)) if away.length() > 0.1 else Vector3.RIGHT
	b.state = UP; b.goal = away; b.v = away * 2.5 + Vector3.UP * 3.0; b.wait = _r.randf_range(0.9, 1.7); b.fright = -1.0; scared += 1


func _draw(i: int) -> void:
	var b := birds[i]; var v: Vector3 = b.v; var nose := 0.0 if b.state == STAND else clampf(-atan2(v.y, Vector2(v.x, v.z).length() + 1.5), -0.7, 0.5); nose += 0.75 * sin(minf(b.get("peck", 0.0) * 2.0, 1.0) * PI) if b.state == STAND else 0.0; var k := 1.0 if b.gull else 0.74
	mm.set_instance_transform(i, Transform3D((Basis(Vector3.UP, b.yaw) * Basis(Vector3.RIGHT, nose) * Basis(Vector3.BACK, b.bank)).scaled(Vector3.ONE * k), b.at)); mm.set_instance_custom_data(i, Color(b.phase, b.beat, b.fold, 0.0 if b.gull else 1.0))


## A small bird out of simple shapes, a stand-in. The colours say which part is which: red how far along the wing, green which side, blue the kind of feather.
static func bird_mesh() -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); const M := 9
	var ring := func(z: float, y: float, rx: float, ry: float) -> Array:
		var o: Array = []
		for j in M: var a := TAU * j / M; o.append(Vector3(cos(a) * rx, y + sin(a) * ry, z))
		return o
	var loft := func(rings: Array, tint: Color) -> void:
		for i in rings.size() - 1:
			for j in M:
				var k := (j + 1) % M; for q: Vector3 in [rings[i][j], rings[i + 1][j], rings[i + 1][k], rings[i][j], rings[i + 1][k], rings[i][k]]: s.set_color(tint); s.set_smooth_group(0); s.add_vertex(q)
	loft.call([ring.call(-0.21, 0.150, 0.004, 0.004), ring.call(-0.15, 0.148, 0.030, 0.026), ring.call(-0.06, 0.142, 0.056, 0.055), ring.call(0.03, 0.145, 0.062, 0.062), ring.call(0.10, 0.168, 0.046, 0.050), ring.call(0.135, 0.205, 0.031, 0.036), ring.call(0.165, 0.226, 0.034, 0.035), ring.call(0.195, 0.224, 0.024, 0.024), ring.call(0.212, 0.219, 0.009, 0.010)], Color(0, 0.5, 0.0))
	loft.call([ring.call(0.205, 0.219, 0.010, 0.010), ring.call(0.235, 0.214, 0.007, 0.008), ring.call(0.262, 0.204, 0.001, 0.001)], Color(0, 0.5, 0.75))		# beak
	for x: float in [-1.0, 1.0]:
		loft.call([ring.call(0.186, 0.236, 0.001, 0.001).map(func(p: Vector3) -> Vector3: return p + Vector3(x * 0.030, 0, 0)), ring.call(0.180, 0.236, 0.007, 0.007).map(func(p: Vector3) -> Vector3: return p + Vector3(x * 0.028, 0, 0)), ring.call(0.172, 0.236, 0.001, 0.001).map(func(p: Vector3) -> Vector3: return p + Vector3(x * 0.030, 0, 0))], Color(0, 0.5, 1.0))		# eyes
		for q: Array in [[Vector3(x * 0.022, 0.10, 0.012), Vector3(x * 0.024, 0.0, 0.02)], [Vector3(x * 0.024, 0.004, 0.02), Vector3(x * 0.030, 0.0, 0.062)], [Vector3(x * 0.024, 0.004, 0.02), Vector3(x * 0.012, 0.0, 0.058)]]:
			var a: Vector3 = q[0]; var c: Vector3 = q[1]; var w := Vector3(0.0045, 0, 0); for p: Vector3 in [a - w, c - w, c + w, a - w, c + w, a + w, a + w, c + w, c - w, a + w, c - w, a - w]: s.set_color(Color(0, 0.5, 0.75)); s.add_vertex(p)
		const N := 6; var front := [0.075, 0.095, 0.085, 0.05, 0.0, -0.055, -0.125]; var back := [-0.085, -0.095, -0.095, -0.098, -0.108, -0.125, -0.135]			# a wing, tapering and swept back
		for i in N:
			for side in 2:
				var y := 0.166 + (0.006 if side == 0 else -0.002); var p: Array = []
				for e in 2: var t := float(i + e) / N; var out := x * (0.045 + t * 0.52); p.append([Vector3(out, y, front[i + e]), t]); p.append([Vector3(out, y - 0.004, back[i + e]), t])
				var order := [0, 2, 3, 0, 3, 1] if (x > 0.0) == (side == 0) else [0, 3, 2, 0, 1, 3]
				for o: int in order: s.set_color(Color(p[o][1], x * 0.5 + 0.5, 0.25 if p[o][1] < 0.80 else 0.5)); s.add_vertex(p[o][0])
	for p: Array in [[Vector3(-0.022, 0.150, -0.17), Vector3(-0.055, 0.146, -0.285), Vector3(0.055, 0.146, -0.285)], [Vector3(-0.022, 0.150, -0.17), Vector3(0.055, 0.146, -0.285), Vector3(0.022, 0.150, -0.17)]]:		# tail
		for flip in 2: var o: Array = p.duplicate(); if flip: o.reverse(); for q: Vector3 in o: s.set_color(Color(0, 0.5, 0.12)); s.add_vertex(q)
	s.index(); s.generate_normals(); var m := s.commit(); var mat := ShaderMaterial.new(); mat.shader = preload("res://shaders/bird.gdshader"); m.surface_set_material(0, mat); return m
