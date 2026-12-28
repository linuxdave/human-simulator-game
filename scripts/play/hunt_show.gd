class_name HuntShow extends "res://expansions/ocean/scripts/show.gd"
## What the one who is being swallowed gets to see. The staging is the module's own; this hangs it on the game's camera, body, curtain and ship,
## so that all of it happens to one player, in one half of the picture, while the other one plays on.

const AWAY := 0.9				# so much of the time until the mouth is up the camera takes to back away from the swimmer: one and a half seconds, or two the first time. In the module it takes 0.9
const CALM := 3.0				# and how quickly it follows when it goes down again
var hunt: Hunt
var rig: CameraRig
var carrier: Deck				# the ship they are spat onto, if it is one: it may be under way
var from_sky := false			# too far from the water for a monster
var place := Vector3.ZERO		# where on that deck
var _was := Transform3D()		# how it lay when everything was measured
var _base := {}
var _slow := Transform3D()		# the camera on its way back, when all is over


func begin(encounter: Node3D, things: Dictionary, short: bool) -> void: hunt = encounter; rig = hunt.h.camera; super(encounter, things, short)


## The second half: it comes up near dry land and does not feel well.
func begin_shore(encounter: Node3D, things: Dictionary, short: bool, landing: Dictionary) -> void:
	hunt = encounter; rig = hunt.h.camera; e = encounter; taken = things; quick = short; _seed = randf() * 100.0; carrier = landing.get("deck"); from_sky = landing.get("sky", false)
	_site = hunt.site; _level = hunt.deep.world.terrain.sea; host_cam = _host_camera(null); _make_camera(null); _make_iris(null); _set_iris(0.0); stage = &"dark"; _covered = 0.0; _ready_shore = false; hunt.creature.settle()


func _prepare_shore() -> void:
	if carrier: _was = Deep.level(carrier); place = hunt.deep.place_on(carrier, hunt.h); taken.safe = hunt.deep.on_deck(carrier, hunt.h)
	super(); _look_for_room()
	if from_sky: _has_far = false; _shot_from = _land + _sea_dir * 16.0 + Vector3.UP * 46.0
	if carrier: _base = { "safe": taken.safe, "land": _land, "far": _far, "dir": _sea_dir, "cam": _shore_cam, "spots": _spots.duplicate(), "shot": _shot_from }


## The module looks for deep water in sight of the beach. Here there are a ship, a pier and a whale about as well, and it should not come up through any of them.
func _look_for_room() -> void:
	var s: Vector3 = (taken.safe as Transform3D).origin; var ahead: Vector3 = (taken.safe as Transform3D).basis.z; var deep := hunt.deep; var space := hunt.get_world_3d().direct_space_state
	for depth: float in [5.0, 4.0]:
		for a: float in [0.0, -14.0, 14.0, -28.0, 28.0, -42.0, 42.0, -60.0, 60.0, -85.0, 85.0]:
			var way := ahead.rotated(Vector3.UP, deg_to_rad(a))
			for d: float in [52.0, 60.0, 44.0, 70.0, 80.0, 92.0]:
				var at := s + way * d; if float(deep.water(at).depth) < depth or not deep.nothing_at(at, carrier) or not deep.in_view(s - way * 6.0, at, carrier): continue
				var ray := PhysicsRayQueryParameters3D.create(s + Vector3.UP * 2.2, Vector3(at.x, _shore_level + 6.0, at.z), 1, hunt._own_rids()); if carrier: ray.exclude += [carrier.get_rid()]
				if space.intersect_ray(ray).is_empty(): _far = Vector3(at.x, _shore_level, at.z); _sea_dir = way; _has_far = true; _settle_in(s); return
	_has_far = false


## Where they land and where one watches from, once it is known where the monster is.
func _settle_in(s: Vector3) -> void:
	var space := hunt.get_world_3d().direct_space_state; _land = s; var probe := s + _sea_dir * 3.4; var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(probe + Vector3.UP * 2.5, probe + Vector3.DOWN * 2.5, 1, hunt._own_rids())); if not hit.is_empty() and absf(hit.position.y - s.y) < 1.3: _land = hit.position
	var eye := s + Vector3.UP * 1.3; _shore_cam = s - _sea_dir * 6.6 + _sea_dir.cross(Vector3.UP) * 2.7 + Vector3.UP * 2.5; var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, _shore_cam, 1, hunt._own_rids()))
	if not wall.is_empty(): var room: float = eye.distance_to(wall.position); _shore_cam = eye.lerp(_shore_cam, clampf((room - 0.5) / eye.distance_to(_shore_cam), 0.0, 1.0)) if room > 2.6 else s + Vector3.UP * 4.2 - _sea_dir * 1.6
	if _shore_cam.y < 100.0: _shore_cam.y = maxf(_shore_cam.y, hunt.deep.world.terrain.height_at(_shore_cam.x, _shore_cam.z) + 1.4)		# where the land rises behind the beach
	hunt.fx.place((_far + _land) * 0.5, _shore_level, 0.06); _shot_from = _far + Vector3.UP * 10.0


## On a ship that sails on, everything is measured from its deck, and the monster swims alongside.
func _paint_shore() -> void:
	if carrier and is_instance_valid(carrier) and not _base.is_empty():
		var by := Deep.level(carrier) * _was.affine_inverse(); taken.safe = Transform3D(by.basis * (_base.safe as Transform3D).basis, carrier.global_transform * place); _land = by * (_base.land as Vector3); _far = by * (_base.far as Vector3); _sea_dir = by.basis * (_base.dir as Vector3); _shore_cam = by * (_base.cam as Vector3)
		for i in _spots.size(): _spots[i] = by * (_base.spots[i] as Vector3)
		if _has_far: _far.y = _shore_level; hunt.fx.place((_far + _land) * 0.5, _shore_level, 0.06)
		if _fired.has("spat"): _shot_from = by * (_base.shot as Vector3)
		var before := _fired.has("spat"); super(); if not before and _fired.has("spat"): _base.shot = by.affine_inverse() * _shot_from
		return
	super()


## Down it goes, and the picture is closed. Whoever else is about still sees the foam, so that is left to fade by itself.
func _go_dark() -> void:
	stage = &"dark"; _covered = 0.0; _ready_shore = false; _set_iris(0.0); hunt.quiet_water(_site); hunt.creature.visible = false; hunt._set_phase(&"dark"); _cue(&"inside", _site, 0.4); hunt.arrive()


# ---- the camera, the curtain and the body are the game's own -----------------------------------------------------------
func _host_camera(_p: Node3D) -> Camera3D: return rig.cam if rig else null


func _make_camera(_p: Node3D) -> void:
	cam = Camera3D.new(); cam.name = "Film"; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cam.top_level = true; hunt.add_child(cam); cam.current = false; if not rig.second: rig.cam.make_current()
	_cam_from = host_cam.global_transform.orthonormalized(); _cam_fov = host_cam.fov; cam.global_transform = _cam_from; cam.fov = _cam_fov; rig.film = cam


func _drop_camera() -> void:
	if cam == null: return
	if is_instance_valid(rig) and rig.film == cam: rig.film = null; rig.view({})
	if is_instance_valid(cam): cam.queue_free()
	cam = null


## The module's camera hurries over the waves: twenty-five metres away from the swimmer in 0.9 seconds when the monster comes, and eight metres more in half a second, tilting down meanwhile, when it goes down again.
## In the corner of the picture the waves ran by so fast then that they counted as a third flash within a second. Here it goes the same way both times, but takes longer.
func _camera_sea(c: Node3D, nose: Vector3, s: float, axis: Vector3) -> void:
	super(c, nose, s, axis); if cam == null: return
	var w := _wobble(); var to := cam.global_transform.translated_local(-w)
	var part := ease_io(clampf(t / (AWAY * float(_start.hang)), 0.0, 1.0)) / maxf(ease_io(clampf(t / 0.9, 0.0, 1.0)), 0.000001); if part < 1.0: to = _cam_from.interpolate_with(to, part); cam.fov = lerpf(_cam_fov, cam.fov, part)		# on the same way, but not yet as far
	_slow = _slow.interpolate_with(to, 1.0 - exp(-CALM * hunt._dt)) if k("hmm") > 0.0 else to; cam.global_transform = _slow.translated_local(w)


## When they come flying ashore, the module's camera keeps its eyes on them. They land close to it, so in the last tenth of a second it swung from the sky down to the beach, at 250 degrees a second and more, and stopped dead: four pictures in a row showed something else.
## Here it looks ahead to where they will land. It turns evenly then, a quarter as fast, and they are in the picture all the way.
func _camera_shore() -> void:
	super(); var x := k("fly"); if cam == null or x <= 0.3: return
	var p: Node3D = e.player; var body := p.global_position + p.global_basis.y.normalized() * float(e.player_height) * 0.5; var near := (taken.safe as Transform3D).origin + Vector3.UP; var far := (_far + Vector3.UP * 6.0) if _has_far else _shot_from
	var there := body.lerp(_land + Vector3.UP * float(e.player_height) * 0.25, 0.8 * smoothstep(0.3, 0.9, x)); var aim := far.lerp(there, smoothstep(0.0, 0.35, x)).lerp(near + (body - near) * 0.6, smoothstep(0.0, 1.0, k("slide")))
	cam.global_transform = Transform3D(Basis(), _shore_cam).looking_at(aim, Vector3.UP).translated_local(_wobble())


func hand_over(politely: bool) -> bool: _drop_camera(); return super(politely)


func _make_iris(_p: Node3D) -> void: iris = hunt.deep.main.ui.curtain(hunt.h.player)
func _set_iris(open: float) -> void: if iris: hunt.deep.main.ui.draw_curtain(hunt.h.player, open)
func _drop_iris() -> void:
	if iris: hunt.deep.main.ui.draw_curtain(hunt.h.player, 1.0)
	iris = null


func _carry(n: Node3D, to: Transform3D) -> void:
	if n == hunt.h: hunt.carry(to)
	else: super(n, to)
