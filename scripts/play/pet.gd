class_name Pet extends StaticBody3D
## Company. This one is Gnorman, a garden gnome who stands perfectly still until he is licked, then hops after you, and freezes when you stare at him. Pets on legs (PetBeast) are made from this.
signal joined(id: String)
var id := "gnome"
var human: Human
var following := false
var model: Node3D
var at := Vector3.ZERO
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := 1.0
var _wait := 0.0
var _wiggle := 0.0
var _yaw := 0.0
var _stare := 0.0
var place := 0						# who sits where when there are several


func _ready() -> void:
	collision_layer = 8; collision_mask = 0; var s := CapsuleShape3D.new(); s.radius = 0.16; s.height = 0.72; var c := CollisionShape3D.new(); c.shape = s; c.position.y = 0.36; add_child(c); add_to_group("usable"); physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; at = position; _yaw = rotation.y; _build()


func _build() -> void:
	var g := MeshInstance3D.new(); g.mesh = Packs.mesh("gnome", "gnome"); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; model = g; add_child(g)
	var hat := ShaderMaterial.new(); hat.shader = preload("res://shaders/stripes.gdshader")
	for m in [Packs.mesh("gnome", "gnome"), Packs.mesh("gnome", "gnome_hat")]:
		for i in m.get_surface_count():
			var a := m.surface_get_material(i) as StandardMaterial3D; if a == null: continue
			if a.resource_name == "g_hat": m.surface_set_material(i, hat)
			else: a.clearcoat_enabled = true; a.clearcoat = 0.6; a.clearcoat_roughness = 0.15; a.roughness = 0.35


func lick_point(_f: Vector3) -> Vector3: return global_position + Vector3.UP * 0.35
func lick_weight() -> float: return 0.7 if not following else -0.5
func licked(_h: Human) -> bool:
	_wiggle = 1.0
	if not following: join()
	return false
func can_use(h: Human) -> bool: return not following and h.global_position.distance_to(global_position) < 1.8
func use_text() -> String: return "Pat the gnome"
func use(h: Human) -> void: licked(h)
func join() -> void: _wiggle = 1.0; follow(true); Fx.confetti(get_parent(), global_position + Vector3.UP * 0.8); joined.emit(id)


func follow(on: bool) -> void:
	following = on; visible = true
	if on: remove_from_group("usable"); at = global_position; _to = at; _from = at; _t = 1.0
	if on: set_meta("no_lick", true)
	elif has_meta("no_lick"): remove_meta("no_lick")


func home(p: Vector3, yaw: float) -> void: global_position = p; at = p; _to = p; _from = p; _yaw = yaw; rotation.y = yaw


## What it would stand on there. In deep water it floats, with its head out.
func _ground(p: Vector3) -> Vector3:
	if MuseCityConfig.is_city_solid(p.x, p.z): var hill := MuseCityConfig.ground(p.x, p.z); if hill > MuseCityConfig.WALK_Y + 0.02 and hill - p.y < 5.0: p.y = maxf(p.y, hill)		# a steep hill may be higher there than a look from above reaches
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * (2.2 if p.y < 300.0 else 1.2), p + Vector3.DOWN * 24.0, 1); var r := get_world_3d().direct_space_state.intersect_ray(q); var on: Vector3 = r.position if not r.is_empty() else p
	if human and human.world: on.y = maxf(on.y, human.world.surface(p) - _draught())
	return on
func _draught() -> float: return 0.36


func _physics_process(dt: float) -> void:
	_wiggle = maxf(_wiggle - dt * 1.3, 0.0); var sq := 1.0 + sin(_wiggle * 22.0) * 0.16 * _wiggle; var lift := 0.0; var tilt := 0.0
	if following and human:
		var h := human.global_position; var far := at.distance_to(h)
		if _carried(): tilt = _nod
		elif far > 26.0: _catch_up(h)
		elif _t < 1.0:
			var d := _from.distance_to(_to); _t = minf(_t + dt / clampf(0.20 + d * 0.075, 0.24, 0.48), 1.0); at = _from.lerp(_to, _t); lift = sin(_t * PI) * clampf(0.16 + d * 0.16, 0.16, 0.75); tilt = sin(_t * TAU) * 0.16; sq = 1.0 + 0.14 * sin(_t * PI) - 0.22 * (1.0 - minf(minf(_t, 1.0 - _t) * 8.0, 1.0)); if _t >= 1.0: _wait = 0.03 if far > 4.0 else randf_range(0.10, 0.35)
		else:
			_wait -= dt; var seen := _stared_at(); _stare = minf(_stare + dt, 1.0) if seen else 0.0
			if _wait <= 0.0 and far > 2.1 and not (_stare > 0.35 and far < 7.0 and human.velocity.length() < 1.0):
				var goal := _behind(h); var d := goal - at; d.y = 0.0; var hop := d.limit_length(clampf(far * 0.42, 0.7, 3.2)); _from = at; _to = _ground(at + hop); if _to.y > at.y + 2.0 or _to.y < at.y - 5.0: _to = _ground(h - human.facing() * 1.2)
				_t = 0.0; _yaw = lerp_angle(_yaw, atan2(hop.x, hop.z), 0.8)
			elif far < 3.5: _yaw = lerp_angle(_yaw, atan2(h.x - at.x, h.z - at.z), dt * 3.0)
	global_position = at + Vector3.UP * lift; rotation = Vector3(0, _yaw, 0); model.scale = Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq)); model.rotation = Vector3(tilt, 0, sin(_wiggle * 26.0) * 0.22 * _wiggle)


## Where it likes to walk: behind you, each pet on its own side.
func _behind(h: Vector3) -> Vector3: var side := Vector3(human.facing().z, 0, -human.facing().x); return h - human.facing() * (1.35 + 0.35 * place) + side * [0.9, -0.95, 0.1][place % 3]
func _catch_up(h: Vector3) -> void: at = _ground(h - human.facing() * (2.2 + 0.7 * place)); _to = at; _from = at; _t = 1.0; reset_physics_interpolation()


## Along for the ride: under the zipline, on the back of the scooter or the cow, or on lookout beside the wheel.
var _nod := 0.0
func _carried() -> bool:
	var tick := Time.get_ticks_msec(); _nod = 0.0
	if human.state == Human.RIDE: at = human.global_position + Vector3(0, -0.85 - 0.62 * place, 0) + human.facing() * -0.15; _yaw = human.heading; _nod = sin(tick * 0.009) * 0.25
	elif human.state == Human.CITY_CAR and human.city_car: at = human.city_car.global_transform * Vector3(-0.55 + 0.37*(place%4),1.0 + 0.35*floori(place/4.0),1.25); _yaw=human.heading; _nod=0.03
	elif human.state == Human.CITY_LIFT and human.city_lift and human.city_lift.cabin: at=human.city_lift.cabin.global_position+human.city_lift._way(Vector3(-1.05 + 0.42*(place%6),0.05,1.0 - 0.4*floori(place/6.0))); _yaw=human.heading; _nod=0.03
	elif human.state == Human.HELICOPTER and human.helicopter: at = human.helicopter.global_transform * Vector3(-0.7 + 0.35*(place%4),1.0 + 0.35*floori(place/4.0),1.5); _yaw = human.heading; _nod = 0.03
	elif human.state == Human.SLIDE and human.slide: var l := human.slide; at = l.spot(minf(l.s + 3.8 + 1.8 * place, l.long()), sin(l.s * 0.19 + place * 2.1) * 0.75); _yaw = human.heading + PI; _nod = -0.35 + sin(tick * 0.012) * 0.12		# he goes first, backwards
	elif human.perch(): at = human.rig.global_transform * (human.perch().rack() + Vector3(0, 0.30 * place, 0)); _yaw = human.heading; _nod = -0.06 + sin(tick * 0.021) * 0.02 * human.perch().speed / 6.0
	elif human.aboard or (human.state == Human.HELM and human.ship): var s: Deck = human.ship if human.ship else human.aboard; at = s.berth_for(place); _yaw = s.global_rotation.y
	else: return false
	_to = at; _from = at; _t = 1.0; return true


## True while the player is looking straight at him, with nothing in between.
func _stared_at() -> bool:
	if human.camera == null: return false
	var c := human.camera.cam; var d := global_position + Vector3.UP * 0.4 - c.global_position; return d.length() < 9.0 and (-c.global_basis.z).dot(d.normalized()) > 0.975
