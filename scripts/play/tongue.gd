class_name Tongue extends Node3D
## A long, stretchy, harmless tongue. It shoots out, sticks to things, pulls like elastic (never pushes), and lets go when told to.

enum { IN, OUT, STUCK, BACK }
const REACH := 13.0
const OUT_SPEED := 44.0
const BACK_SPEED := 60.0
const NEAR := 2.3			# how close it reels things
const REEL := 7.5			# metres a second
const HERTZ := 2.2
const DAMP := 0.34
const MOST := 5200.0		# newtons
const SNAP := 1.85			# lets go by itself when this many times too long

var human: Human
var state := IN
var tip := Vector3.ZERO
var body: Node3D			# what it is stuck to; null for the ground and walls
var spot := Vector3.ZERO	# the place on it, in its own space (or in the world)
var on_thing := false		# stuck to something that could vanish
var rest := 0.0
var goal := {}				# what the aim has picked: {node, point, kind}
var _looked := -1			# for which picture that was
var tube: MeshInstance3D
var mat: ShaderMaterial
var tap := 0.0
var last := ""				# what it touched last, for tests
var _sag := Vector3.ZERO
var _sag_v := Vector3.ZERO
var _query: PhysicsShapeQueryParameters3D


func _ready() -> void:
	top_level = true; physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; tube = MeshInstance3D.new(); tube.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; tube.mesh = _tube(); mat = ShaderMaterial.new(); mat.shader = preload("res://shaders/tongue.gdshader"); tube.material_override = mat; tube.custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000); tube.visible = false; add_child(tube)
	_query = PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = REACH; _query.shape = s; _query.collision_mask = 4 | 8


func busy() -> bool: return state != IN
func swinging() -> bool: return state == STUCK and (body == null or body is StaticBody3D or (body is RigidBody3D and body.freeze))
func holding() -> RigidBody3D: return body as RigidBody3D if state == STUCK and body is RigidBody3D else null
func target_point() -> Vector3: return tip


func tick(dt: float) -> void:
	tap += dt; var mouth := human.mouth(); if human.state == Human.PREY: goal = {}; return		# nobody has an appetite just now
	if state == IN:
		var wanted := human.pressed("tongue") and human.state != Human.FLOP; var picture := Engine.get_process_frames()		# once for every picture is enough to show it, and once more when it matters
		if (picture != _looked or wanted or not human.puppet.is_empty()) and (not human.asleep or not human.puppet.is_empty()): _looked = picture; goal = aim()
		if wanted: _shoot()
		return
	match state:
		OUT:
			var to := _goal_point(); var d := to - tip; var step := OUT_SPEED * dt; var from := tip
			tip = to if d.length() <= step else tip + d.normalized() * step
			var hit := _ray(from, tip + (d.normalized() * 0.05 if d.length() > 0.01 else Vector3.ZERO))
			if not hit.is_empty(): _stick(hit.collider, hit.position)
			elif d.length() <= step:
				if goal.get("node") != null and is_instance_valid(goal.node): _stick(goal.node, tip)
				elif goal.get("kind") == "snow" and _scoop(tip): pass
				else: state = BACK
			if tip.distance_to(mouth) > REACH * 1.4: state = BACK
		STUCK: _hold(dt, mouth)
		BACK:
			var d := mouth - tip; var step := BACK_SPEED * dt; if d.length() <= step: state = IN; tip = mouth
			else: tip += d.normalized() * step
	if state == STUCK and not human.held("tongue") and tap > 0.12: fling()
	elif state == OUT and not human.held("tongue") and tap > 0.5: state = BACK


func _shoot() -> void:
	state = OUT; tap = 0.0; tip = human.mouth(); body = null; Save.state.stats.licks += 1; human.rig.lick()
	if goal.is_empty(): goal = { "node": null, "point": tip + _look() * REACH * 0.8, "kind": "air" }; var ahead := human.global_position + human.facing() * 2.2; ahead.y = human.world.terrain.height_at(ahead.x, ahead.z); if Winter.now and human.is_on_floor() and Winter.now.lies(ahead) and Winter.now.lies(human.global_position): goal.point = ahead; goal.kind = "snow"


func _look() -> Vector3:
	if human.puppet.has("aim"): return (human.puppet.aim - human.mouth()).normalized()
	return -human.camera.cam.global_basis.z if human.camera else human.facing()


func _goal_point() -> Vector3:
	var n = goal.get("node")
	if n != null and is_instance_valid(n): return n.lick_point(human.mouth()) if n.has_method("lick_point") else n.global_position
	return goal.get("point", tip)


## Picks what the player most likely means: near the middle of the view, near the Human, and in plain sight. Forgiving on purpose.
func aim() -> Dictionary:
	var mouth := human.mouth(); var look := _look(); var eye := human.camera.cam.global_position if human.camera and not human.puppet.has("aim") else mouth; _query.transform = Transform3D(Basis(), mouth); _query.exclude = [human.get_rid()]
	var best := {}; var score := 0.0; var space := human.get_world_3d().direct_space_state; var flat_look := Vector3(look.x, 0, look.z).normalized()
	for r in space.intersect_shape(_query, 128):
		var n: Node3D = r.collider; if n == null or n.has_meta("no_lick"): continue
		var p: Vector3 = n.lick_point(mouth) if n.has_method("lick_point") else n.global_position; var d := p - mouth; var far := d.length(); if far > REACH or far < 0.3: continue
		var seen := (p - eye).normalized().dot(look); var front := maxf(d.normalized().dot(human.facing()), Vector3(d.x, 0, d.z).normalized().dot(flat_look)); if seen < 0.72 and front < 0.35: continue
		var s: float = pow(clampf(seen, 0.0, 1.0), 9.0) * 1.7 + maxf(front, 0.0) * 0.55 + (1.0 - far / REACH) * 0.7 + (n.lick_weight() if n.has_method("lick_weight") else 0.0)
		if s <= score: continue
		var block := _ray(mouth, p); if not block.is_empty() and block.collider != n and block.position.distance_to(p) > 0.5: continue
		score = s; best = { "node": n, "point": p, "kind": "thing" }
	var q := PhysicsRayQueryParameters3D.create(eye, eye + look * (REACH + eye.distance_to(mouth)), 1, [human.get_rid()]); var hit := space.intersect_ray(q)
	if look.y < -0.42 and not hit.is_empty() and human.is_on_floor() and hit.position.distance_to(mouth) < REACH and Winter.now and Winter.now.lies(hit.position) and Winter.now.lies(human.global_position) and (best.is_empty() or (best.point - eye).normalized().dot(look) < 0.985): return { "node": null, "point": hit.position, "kind": "snow" }		# looking at the ground means the ground, when there is snow on it
	if not hit.is_empty() and hit.position.distance_to(mouth) < REACH and score < 1.75 and hit.position.y > mouth.y + 1.3 and (hit.position - mouth).dot(look) > 0.0: return { "node": null, "point": hit.position, "kind": "swing" }
	return best


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	if a.distance_squared_to(b) < 0.000001: return {}
	var q := PhysicsRayQueryParameters3D.create(a, b, 1 | 4 | 8, [human.get_rid()]); q.hit_from_inside = false; q.collide_with_areas = true; var h := human.get_world_3d().direct_space_state.intersect_ray(q)
	return {} if not h.is_empty() and h.collider is Node and h.collider.has_meta("no_lick") else h


func _stick(n: Node3D, at: Vector3) -> void:
	tip = at; last = String(n.name) if n else "nothing"
	if n and n.has_method("licked"):
		var keep: bool = n.licked(human); if not keep: body = null; state = BACK; return
	if (n == null or n is StaticBody3D) and at.y < human.mouth().y - 0.6 and human.is_on_floor() and _scoop(at): return
	if n == null and goal.get("kind") == "air": state = BACK; return
	state = STUCK; body = n if n is RigidBody3D or n is AnimatableBody3D else null; on_thing = body != null; spot = body.global_transform.affine_inverse() * at if body else at; rest = tip.distance_to(human.mouth())
	if body is RigidBody3D:
		body.sleeping = false
		if body.has_method("grabbed"): body.grabbed()
	elif at.y < human.mouth().y + 1.0 and human.is_on_floor(): state = BACK; body = null		# licking a wall is allowed, but nothing happens


## In winter the ground comes off on the tongue.
func _scoop(at: Vector3) -> bool:
	if Winter.now == null or human.main_snow() == null or not Winter.now.lies(at): return false
	var b := human.main_snow().scoop(at, human); state = STUCK; body = b; on_thing = true; spot = Vector3.ZERO; tip = b.global_position; rest = tip.distance_to(human.mouth()); b.grabbed(); return true


func _hold(dt: float, mouth: Vector3) -> void:
	if on_thing and not is_instance_valid(body): body = null; on_thing = false; state = BACK; return
	tip = body.global_transform * spot if body else spot; var d := mouth - tip; var far := d.length(); if far < 0.01: return
	var dir := d / far; var moving := body as RigidBody3D; var fixed := moving == null; var near := 3.0 if fixed else NEAR
	rest = maxf(move_toward(rest, near, REEL * (0.75 if fixed else 1.0) * dt), near)
	if far > maxf(rest * SNAP, REACH * 1.25) and far > REACH * 1.25: let_go(); return
	var m := Human.WEIGHT if fixed else minf(moving.mass, 90.0) * Human.WEIGHT / (minf(moving.mass, 90.0) + Human.WEIGHT); var w := TAU * (1.75 if fixed else HERTZ); var v_tip := Vector3.ZERO if fixed else moving.linear_velocity + moving.angular_velocity.cross(tip - moving.global_position); var apart := (human.velocity - v_tip).dot(dir)
	var f := clampf(m * w * w * (far - rest) + 2.0 * DAMP * m * w * apart, 0.0, MOST) if far > rest else 0.0
	human.pull += -dir * f
	if moving:
		moving.apply_force(dir * f, tip - moving.global_position)
		if far < near * 1.9 and not human.is_on_floor() == false: moving.apply_central_force(Vector3.UP * moving.mass * 18.0 * 0.62)		# it dangles rather than drags once it is close
		moving.angular_velocity *= 1.0 - 1.8 * dt


## Letting go keeps whatever speed there was, and adds a flick where you are looking.
func fling() -> void:
	var b := holding()
	if b:
		var flick := _look(); flick.y = maxf(flick.y, 0.0) + 0.42; if human.puppet.has("aim") == false and human.wish.length() > 0.2: flick = (human.wish + Vector3.UP * 0.5)
		if human.mouth().distance_to(b.global_position) < NEAR * 2.4: b.apply_central_impulse(flick.normalized() * minf(b.mass, 30.0) * 8.5); Save.state.stats.flings += 1
		if b.has_method("flung"): b.flung()
	let_go()


func let_go() -> void:
	if state == STUCK or state == OUT: state = BACK
	body = null; on_thing = false


## Put away at once, for whoever is about to sit down in something: nobody would reel it in there.
func stow() -> void: let_go(); state = IN; goal = {}; tip = human.mouth()


func _process(dt: float) -> void:
	tube.visible = state != IN; if state == IN: return
	var m := human.rig.mouth_point(); var b := tip
	if state == STUCK and body and is_instance_valid(body): b = body.get_global_transform_interpolated() * spot
	var far := m.distance_to(b); var slack := clampf((rest - far) * 0.5 + 0.12, 0.0, 1.4) if state == STUCK else 0.25; var want := Vector3.DOWN * slack; _sag_v += ((want - _sag) * 160.0 - _sag_v * 9.0) * dt; _sag += _sag_v * dt; _sag = _sag.limit_length(2.0)
	var fwd := human.rig.mouth_forward(); mat.set_shader_parameter("p0", m); mat.set_shader_parameter("p1", m + fwd * far * 0.33 + _sag * 0.8); mat.set_shader_parameter("p2", m.lerp(b, 0.66) + _sag); mat.set_shader_parameter("p3", b); mat.set_shader_parameter("tight", clampf(far / maxf(rest, 0.5), 0.6, 2.0) if state == STUCK else 1.0)


static func _tube() -> ArrayMesh:
	const RINGS := 40; const SIDES := 14; var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	for i in RINGS + 1:
		for j in SIDES + 1: var a := TAU * j / SIDES; v.append(Vector3(cos(a), sin(a), float(i) / RINGS)); n.append(Vector3(cos(a), sin(a), 0)); uv.append(Vector2(float(j) / SIDES, float(i) / RINGS))
	for i in RINGS:
		for j in SIDES: var k := i * (SIDES + 1) + j; idx.append_array([k, k + 1, k + SIDES + 1, k + 1, k + SIDES + 2, k + SIDES + 1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m
