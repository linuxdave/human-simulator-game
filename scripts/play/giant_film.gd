class_name GiantFilm extends Node
## What one gets to see while Tidecrown has somebody in its mouth. Never the inside of it, and nothing that comes and goes right in front of the eyes:
## the picture glides to a quiet place at the side, dark water closes over it, and it opens again on the beach, where they come flying in.
## Whoever else is so close to it that it would pass over their camera watches from the side as well, until it has gone. See tests/world_polish/flash.gd.

const GLIDE := 1.7				# seconds from the usual view to this one
const CLOSE := 9.0				# metres. Nobody's camera gets nearer to it than this
const BODY := AABB(Vector3(-30, -21, -36), Vector3(60, 34, 88))		# the whole animal in its own space, with its fins and with its mouth open
const SHUT := Vector2(0.80, 0.97)		# when the water closes over the picture, 0..1 of the gulp
const OPEN := Vector2(0.14, 0.44)		# and when it opens, 0..1 of the spit
var main: Main
var h: Human					# the one it is after
var stage := &""				# "", gulp, spit
var _t := 0.0
var _seconds := 0.0
var _info := {}
var _eyes := {}					# who is watching: Human -> { cam, from, fov, since, side, clear, arm }
var _shore := {}


func setup(m: Main, who: Human) -> void: main = m; h = who; name = "GiantFilm%d" % who.player; process_priority = -20
func _exit_tree() -> void: drop()
func whale() -> Node3D: var c = main.giants.get_controller(h.player) if main.giants else null; return c._ocean.get_rig() if is_instance_valid(c) and c._ocean else null
func watching(who: Human) -> bool: return _eyes.has(who)


## How far the scene is. Comes once in every physics tick, from the module.
func show_scene(what: String, seconds: float, t: float, info: Dictionary) -> void:
	_seconds = seconds; _t = t
	match what:
		"gulp": _info = info; if stage != &"gulp": stage = &"gulp"; _look_on(h)
		"spit":
			_info.merge(info, true)
			if stage != &"spit": stage = &"spit"; _shore = _beach(info.landing, info.from); Quality.look_again_only(h.camera.cam.attributes)
			if not _shore.is_empty() and t >= (info.flight as Vector2).x and not _shore.has("out"): _shore.out = true; Fx.burst(main.world, info.from, 90, 1.5, Vector2(0.5, 0.5), 10.0, 22.0, [Color(0.85, 0.95, 1.0), Color(1, 1, 1), Color(0.65, 0.85, 0.95)])
			if not _shore.has("down") and t >= (info.flight as Vector2).y: _shore.down = true; Fx.dust(main.world, info.landing.origin + Vector3.UP * 0.2)
		"end": _curtain(1.0); _look_away(h, true); stage = &""
		_: drop()


## Called off: everybody has their own picture back at once.
func drop() -> void:
	if stage != &"" and is_instance_valid(h): _curtain(1.0)
	stage = &""; for v in _eyes.keys(): _look_away(v, false)


func _curtain(open: float) -> void:
	if main.ui == null or not is_instance_valid(h): return
	if open >= 0.999: main.ui.no_curtain(h.player); return
	main.ui.draw_curtain(h.player, open); main.ui.curtain(h.player).set_shader_parameter("time", _seconds)


# ---- who watches -----------------------------------------------------------------------------------------------------------
func _look_on(v: Human) -> void:
	if _eyes.has(v) or not is_instance_valid(v.camera): return
	var c := Camera3D.new(); c.name = "Film%d" % v.player; c.top_level = true; c.current = false; c.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; add_child(c)
	if not v.camera.second: v.camera.cam.make_current()
	var own := v.camera.cam; c.global_transform = own.global_transform.orthonormalized(); c.fov = own.fov; _eyes[v] = { "cam": c, "from": c.global_transform, "fov": c.fov, "since": 0.0, "side": _side(v), "clear": 0.0, "arm": own.global_position.distance_to(v.global_position) }; v.camera.film = c


func _look_away(v: Variant, gently: bool) -> void:
	if not _eyes.has(v): return
	var e: Dictionary = _eyes[v]; _eyes.erase(v)
	if is_instance_valid(v) and is_instance_valid(v.camera) and v.camera.film == e.cam:
		var r: CameraRig = v.camera; r.film = null
		if gently: var f := -(e.cam as Camera3D).global_basis.z; r.yaw = atan2(-f.x, -f.z); r.pitch = -0.16; r._idle = 0.0; r.view({})
		else: r.cut()
	(e.cam as Camera3D).queue_free()


## On which side of it, 1 or -1. The one it is after: where the camera has to turn less. Others: where they are already.
func _side(v: Human) -> float:
	var across := _across(); var site: Vector3 = _site(); var best := 0.0
	if v != h: var off := (v.global_position - site).dot(across); best = signf(off) if absf(off) > 4.0 else 0.0
	if best == 0.0:
		var f := -v.camera.cam.global_basis.z; best = 1.0 if f.dot(-across) > 0.0 else -1.0
	return best if _open_water(_place(v, best)) or not _open_water(_place(v, -best)) else -best
func _across() -> Vector3: return (_way() as Vector3).cross(Vector3.UP).normalized()
func _way() -> Vector3: return _info.get("way", GiantsHost.OUTWARD)
func _site() -> Vector3: return _info.get("site", h.global_position)
func _level() -> float: return _info.get("level", main.world.terrain.sea)
func _open_water(p: Vector3) -> bool: return main.world.bed(p) < _level() - 1.5 and main.deep.nothing_at(p)


## Where the camera stands. It passes the one in the water with the mouth, so there the fins stay behind it; anybody else has to be beyond the fins.
func _place(v: Human, side: float) -> Vector3:
	var out := _way() * -18.0 + _across() * side * 27.0 if v == h else _way() * ((v.global_position - _site()).dot(_way()) - 14.0) + _across() * side * 47.0
	var p := _site() + out; p.y = _level() + 7.0; return p


## No camera may be in its way, whoever it belongs to.
func _mind_the_others() -> void:
	var w := whale(); var gone := w == null or stage == &"spit" and _t > 0.65
	for v in Human.all:
		if v == h or v.giant_locked or not is_instance_valid(v.camera) or is_instance_valid(v.camera.film) and not _eyes.has(v): continue
		var near := false
		if not gone:
			var body := BODY.grow(CLOSE); body.position.z -= 24.0; body.size.z += 24.0; var back := w.global_transform.affine_inverse(); var head := v.global_position + Vector3.UP * 1.4
			near = body.grow(6.0 + _eyes[v].arm).has_point(back * head) if _eyes.has(v) else body.has_point(back * head) or body.has_point(back * v.camera.cam.global_position)
		if near and not _eyes.has(v): _look_on(v)
		elif near: _eyes[v].clear = 0.0
		elif _eyes.has(v): _eyes[v].clear += get_process_delta_time(); if gone or _eyes[v].clear > 0.7: _look_away(v, true)


# ---- the pictures ----------------------------------------------------------------------------------------------------------
func _process(dt: float) -> void:
	if main == null or not is_instance_valid(h): return
	for v in _eyes.keys(): if not is_instance_valid(v) or not Human.all.has(v): _look_away(v, false)
	_mind_the_others(); if _eyes.is_empty(): return
	var tick := 1.0 / Engine.physics_ticks_per_second; var s := _seconds - (1.0 - Engine.get_physics_interpolation_fraction()) * tick; var t := clampf(_t * s / maxf(_seconds, 0.0001), 0.0, 1.0)
	for v: Human in _eyes:
		var e: Dictionary = _eyes[v]; e.since += dt; var c: Camera3D = e.cam
		if v == h and stage == &"spit": c.global_transform = _from_the_beach(t); c.fov = 60.0; continue
		var k := smoothstep(0.0, 1.0, e.since / GLIDE); var eye := _place(v, e.side); var to: Vector3 = _site() + _way() * lerpf(14.0, -4.0, smoothstep(0.1, 0.9, t)) if v == h else v.global_position + _way() * 6.0
		to.y = _level() + lerpf(1.5, 4.0, t); c.global_transform = (e.from as Transform3D).interpolate_with(Transform3D(Basis(), eye).looking_at(to, Vector3.UP), k)
		c.global_position.y = maxf(lerpf(e.from.origin.y, eye.y, smoothstep(0.0, 1.0, e.since / GLIDE * 2.0)), main.world.surface(c.global_position) + 0.6)		# up first, so that no wave comes between
		c.fov = lerpf(e.fov, 62.0, k)
	if stage == &"gulp": _curtain(1.0 - smoothstep(SHUT.x, SHUT.y, t))
	elif stage == &"spit": _curtain(smoothstep(OPEN.x, OPEN.y, t))


# ---- the beach --------------------------------------------------------------------------------------------------------------
## Where they come flying from: out of the sea in front of the beach, where nothing is in the way, or else from the sky.
func origin(landing: Transform3D) -> Vector3:
	var s := landing.origin; var out := _site() - s; out.y = 0.0; out = out.normalized() if out.length() > 1.0 else GiantsHost.OUTWARD; var space := h.get_world_3d().direct_space_state; var sea := main.world.terrain.sea
	for a: float in [0.0, -14.0, 14.0, -28.0, 28.0, -42.0, 42.0, -60.0, 60.0, -80.0, 80.0, -100.0, 100.0, -125.0, 125.0, -150.0, 150.0, 180.0]:
		for d: float in [34.0, 28.0, 42.0, 22.0]:
			var p := s + out.rotated(Vector3.UP, deg_to_rad(a)) * d; p.y = sea - 1.0; if main.world.bed(p) > sea - 1.2 or not main.deep.nothing_at(p): continue
			var free := true; var last := p + Vector3.UP * 1.6
			for i in range(1, 9): var k := i / 8.0; var q := p.lerp(s + Vector3.UP * 0.9, k) + Vector3.UP * sin(k * PI) * 9.5; free = free and space.intersect_ray(PhysicsRayQueryParameters3D.create(last, q, 1)).is_empty(); last = q
			if free: return p
	return s + out * 6.0 + Vector3.UP * 26.0


## A quiet place behind the landing, with the sea in the picture.
func _beach(landing: Transform3D, from: Vector3) -> Dictionary:
	var s := landing.origin; var out := from - s; out.y = 0.0; out = out.normalized() if out.length() > 0.5 else Vector3.FORWARD; var space := h.get_world_3d().direct_space_state; var eye := s + Vector3.UP * 1.3; var at := s - out * 6.6 + out.cross(Vector3.UP) * 2.7 + Vector3.UP * 2.5
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at, 1))
	if not wall.is_empty(): var room := eye.distance_to(wall.position); at = eye.lerp(at, clampf((room - 0.5) / eye.distance_to(at), 0.0, 1.0)) if room > 2.6 else s + Vector3.UP * 4.2 - out * 1.6
	at.y = maxf(at.y, main.world.terrain.height_at(at.x, at.z) + 1.4); return { "eye": at, "out": out, "s": s }
func _from_the_beach(t: float) -> Transform3D:
	var flight: Vector2 = _info.flight; var k := smoothstep(flight.x + 0.2 * (flight.y - flight.x), 1.0, t); var to: Vector3 = _shore.s + _shore.out * lerpf(16.0, 1.5, k) + Vector3.UP * lerpf(3.2, 1.1, k)
	return Transform3D(Basis(), _shore.eye).looking_at(to, Vector3.UP)
