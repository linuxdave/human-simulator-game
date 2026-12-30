class_name Whale extends Deck
## Mildred. She goes round and round in the bay with a cold in her nose. Stand on the hole in her head for long enough, and she sneezes.

signal finished(id: String)
const ID := "bless_you"
const TOP := 2.28				# how high her back is above the lowest point of her belly
const DRAUGHT := 1.72			# and how much of that is under the water
const HOLE := Vector3(0, 2.02, 5.2)
const DEEP := 7.0
const UP := 27.0				# metres a second
const RINGS := 12
var main: Main
var world: World
var plan: Dictionary
var ap: AnimationPlayer
var done := false
var count := 0
var sunk := 1.0					# 0 at the surface, 1 far below
var _a := 0.0
var _t := 0.0
var _stay := 40.0				# seconds until she would like to go down, or come up
var _breath := 4.0
var _tickle := 0.0
var _said_to := 0
var _say: Label3D
var _said := 0.0
var _plume: GPUParticles3D
var _rings: Array[MeshInstance3D] = []
var _halo: Node3D
var _aboard := false
var _pitch := 0.0


func setup(m: Main) -> void:
	main = m; world = m.world; plan = Data.read("sea").whale; var s: Dictionary = Save.state.missions.get(ID, {}); done = s.get("done", false); count = RINGS if done else int(s.get("count", 0)); sync_to_physics = false; collision_layer = 1 | 8; collision_mask = 0; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if Beast.kinds.is_empty(): Beast.kinds = Data.read("beasts").kinds
	var model := Beast.body("whale", 0); add_child(model); ap = model.find_children("*", "AnimationPlayer", true, false)[0]; ap.play("walk"); ap.speed_scale = 0.32
	for g: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): g.custom_aabb = AABB(Vector3(-5, -1, -9.5), Vector3(10, 5, 19)); g.visibility_range_end = 420.0; _shape(g.mesh)
	_say = Beast.label(); _say.pixel_size *= 2.4; _say.visibility_range_end = 60.0; add_child(_say); _plume = _steam(); add_child(_plume); _plume.position = HOLE; _gold(); add_to_group("usable"); _a = plan.from; _place(0.0)


## The body without the fins, in three pieces, so that one can walk along it.
func _shape(mesh: Mesh) -> void:
	var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for part: Vector2 in [Vector2(-9.0, -3.4), Vector2(-3.8, 2.4), Vector2(2.0, 9.0)]:
		var p := PackedVector3Array(); for q in v: if q.z >= part.x and q.z <= part.y and absf(q.x) < 2.0 and not (q.z < -1.0 and q.z > -3.6 and q.y > 2.36): p.append(q)
		var few := PackedVector3Array(); var step := maxi(p.size() / 220, 1); for i in range(0, p.size(), step): few.append(p[i])
		var s := ConvexPolygonShape3D.new(); s.points = few; var c := CollisionShape3D.new(); c.shape = s; add_child(c)


## Her breath: seen from the beach.
func _steam() -> GPUParticles3D:
	var p := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 7.0; m.initial_velocity_min = 9.0; m.initial_velocity_max = 15.0; m.gravity = Vector3(0, -7.5, 0); m.damping_min = 1.0; m.damping_max = 3.0; m.scale_min = 0.6; m.scale_max = 1.5; m.angle_max = 360.0; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = 0.18
	var grow := Curve.new(); grow.max_value = 3.0; grow.add_point(Vector2(0.0, 0.25)); grow.add_point(Vector2(0.5, 1.2)); grow.add_point(Vector2(1.0, 2.6)); var gt := CurveTexture.new(); gt.curve = grow; m.scale_curve = gt; var fade := Gradient.new(); fade.offsets = PackedFloat32Array([0.0, 0.12, 0.55, 1.0]); fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.28), Color(1, 1, 1, 0.0)]); var ft := GradientTexture1D.new(); ft.gradient = fade; m.color_ramp = ft; p.process_material = m
	var ball := GradientTexture2D.new(); var bg := Gradient.new(); bg.offsets = PackedFloat32Array([0.0, 0.35, 1.0]); bg.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)]); ball.gradient = bg; ball.fill = GradientTexture2D.FILL_RADIAL; ball.fill_from = Vector2(0.5, 0.5); ball.fill_to = Vector2(1.0, 0.5)
	var q := QuadMesh.new(); q.size = Vector2(1.1, 1.1); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.vertex_color_use_as_albedo = true; s.albedo_color = Color(0.94, 0.97, 1.0); s.albedo_texture = ball; s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; s.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; s.proximity_fade_enabled = true; s.proximity_fade_distance = 0.5; q.material = s; p.draw_pass_1 = q
	p.amount = 90; p.lifetime = 2.6; p.one_shot = true; p.explosiveness = 0.55; p.emitting = false; p.local_coords = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_aabb = AABB(Vector3(-20, -4, -20), Vector3(40, 34, 40)); return p


## Twelve gold rings in the air above her nose, one turn round the way up.
func _gold() -> void:
	var m := TorusMesh.new(); m.inner_radius = 0.52; m.outer_radius = 0.74; m.rings = 28; m.ring_segments = 12; var g := StandardMaterial3D.new(); g.albedo_color = Color(1.0, 0.74, 0.20); g.metallic = 1.0; g.roughness = 0.22; g.emission_enabled = true; g.emission = Color(1.0, 0.55, 0.08); g.emission_energy_multiplier = 0.55; m.material = g; _halo = Node3D.new(); add_child(_halo); _halo.top_level = true; _halo.visible = not done
	for i in RINGS: var r := MeshInstance3D.new(); r.mesh = m; var a := i * 2.4; r.position = Vector3(sin(a), 0, cos(a)) * (0.7 + 1.5 * absf(sin(i * 1.7))) + Vector3.UP * (4.5 + i * 1.32); r.rotation.x = 0.18; r.visible = i >= count; _halo.add_child(r); _rings.append(r)


func holds(p: Vector3) -> bool: var q := global_transform.affine_inverse() * p; return absf(q.x) < 3.4 and absf(q.z) < 10.0 and q.y > 1.2 and q.y < 36.0
func hole() -> Vector3: return global_transform * HOLE
func on_hole(h: Human) -> bool: var q := global_transform.affine_inverse() * h.global_position; return h.aboard == self and h.is_on_floor() and Vector2(q.x - HOLE.x, q.z - HOLE.z).length() < 1.15
func berth_for(place: int) -> Vector3: return global_transform * Vector3(0.55 * (1 if place % 2 else -1), TOP + 0.02, 1.2 - 0.9 * place)
func lick_point(from: Vector3) -> Vector3: var q := global_transform.affine_inverse() * from; return global_transform * Vector3(clampf(q.x, -1.2, 1.2), 1.9, clampf(q.z, -4.0, 5.0))
func lick_weight() -> float: return 0.05
func can_use(h: Human) -> bool:
	if sunk > 0.1 or not h.state in [Human.SWIM, Human.WALK]: return false
	var q := global_transform.affine_inverse() * h.global_position; return h.aboard != self and absf(q.x) < 4.6 and absf(q.z) < 9.0 and q.y < 1.6
func use_text() -> String: return "Climb on"
func use(h: Human) -> void:
	var q := global_transform.affine_inverse() * h.global_position; h.put(global_transform * Vector3(clampf(q.x, -0.4, 0.4), TOP + 0.5, clampf(q.z, -3.0, 3.6)), h.heading); h.aboard = self; h.velocity = Vector3.UP * 2.2; h.rig.land(4.0); Fx.splash(world, Vector3(h.global_position.x, world.terrain.sea + 0.1, h.global_position.z))


func say(t: String, secs := 2.4) -> void: _say.text = t; _said = secs


func _place(dt: float) -> void:
	var c: Array = plan.middle; var r: Array = plan.round; var to := Vector2(-sin(_a) * r[0], cos(_a) * r[1]); var was := global_transform; var yaw := atan2(to.x, to.y); var deep := smoothstep(0.0, 1.0, sunk)
	var p := Vector3(c[0] + cos(_a) * r[0], 0.0, c[1] + sin(_a) * r[1]); p.y = world.terrain.sea - DRAUGHT - deep * DEEP + 0.10 * sin(_t * 0.7) + 0.35 * world.terrain.swell(p.x, p.z)
	global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _pitch + 0.015 * sin(_t * 0.7 + 1.0)) * Basis(Vector3.BACK, 0.02 * sin(_t * 0.43)), p)
	if dt > 0.0: velocity = (p - was.origin) / dt; spin = wrapf(yaw - was.basis.get_euler().y, -PI, PI) / dt; _pitch = lerpf(_pitch, clampf(-velocity.y * 0.16, -0.5, 0.5), 1.0 - exp(-dt * 2.0))


var _kept := 0.0
func _physics_process(dt: float) -> void:
	if Slumber.lazy(self, 220.0): _kept += dt; return
	dt += _kept; _kept = 0.0
	_t += dt; var riders: Array[Human] = []; for h in Human.all: if h.aboard == self or (h.tongue.body == self): riders.append(h)
	var near := Human.near(global_position); var far := near.global_position.distance_to(global_position); var r: Array = plan.round; var pace: float = 2.6 if far < 26.0 and riders.is_empty() else 4.4; _a = fposmod(_a + pace * dt / Vector2(sin(_a) * r[0], cos(_a) * r[1]).length(), TAU)
	var boat := main.ship != null and main.ship.state != Ship.MOORED and Vector2(main.ship.global_position.x - global_position.x, main.ship.global_position.z - global_position.z).length() < 27.0
	_stay -= dt; var down := (_stay < 0.0 or boat) and riders.is_empty() and (far > 14.0 or boat)
	if _stay < -13.0 and not boat: _stay = 55.0
	sunk = move_toward(sunk, 1.0 if down else 0.0, dt * 0.22); _place(dt); collision_layer = (1 | 8) if sunk < 0.5 else 0; _halo.global_position = Vector3(hole().x, world.terrain.sea, hole().z)
	if riders.size() and not _aboard and riders.any(func(h: Human) -> bool: return h.aboard == self): _welcome()
	_aboard = not riders.is_empty()
	if far < 160.0 and sunk < 0.06: _breathe(dt)
	if not done and _aboard: _collect()


func _welcome() -> void:
	if done or Save.state.missions.has(ID): say(["Oh. You again.", "Mind the hole.", "Is that you? You tickle."][randi() % 3]); return
	Save.state.missions[ID] = { "done": false, "count": 0, "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID); Bus.toast.emit(Data.missions[ID].name, "mission"); say("Hello. Do mind the hole. I have a cold.", 5.0)


## Now and then a breath. With somebody on the hole, something else.
func _breathe(dt: float) -> void:
	var on := Human.all.filter(func(h: Human) -> bool: return on_hole(h)); _breath -= dt
	if on.is_empty():
		_tickle = maxf(_tickle - dt * 2.0, 0.0); _said_to = 0
		if _breath <= 0.0: _breath = randf_range(9.0, 14.0); _blow(1.0); if randf() < 0.35 and _said <= 0.0: say(["Excuse me.", "Hrrrm.", "I think it is the seaweed.", "It is only a cold."][randi() % 4])
		return
	_tickle += dt
	for q: Array in [[0.35, "Ah..."], [1.0, "Aah..."], [1.7, "AAAAH..."]]: var n := [0.35, 1.0, 1.7].find(q[0]) + 1; if _tickle > q[0] and _said_to < n: _said_to = n; say(q[1], 1.4)
	if _tickle > 2.35: _tickle = 0.0; _said_to = 0; _breath = 8.0; sneeze()


func _blow(much: float) -> void: _plume.amount_ratio = much; _plume.restart(); _plume.emitting = true; Fx.splash(world, hole())


func sneeze() -> void:
	say("CHOO!", 2.0); _blow(1.0); for i in 3: Fx.splash(world, hole() + Vector3.UP * (0.6 + i * 1.4))
	for h in Human.all: if h.aboard == self and Vector2(h.global_position.x - hole().x, h.global_position.z - hole().z).length() < 2.0: h.flung(going(h.global_position) + Vector3.UP * UP); h.aboard = self; h._bounce = 1.3; h.camera.shake(0.8); Save.state.stats.bounces += 1


func _collect() -> void:
	for i in _rings.size():
		var r := _rings[i]; if not r.visible: continue
		r.rotation.y += 0.02
		for h in Human.all:
			if h.global_position.distance_to(r.global_position - Vector3.UP * 0.9) > 1.55: continue
			r.visible = false; count += 1; Fx.burst(world, r.global_position, 26, 0.9, Vector2(0.06, 0.06), 3.0, 180.0, [Color(1.0, 0.8, 0.25), Color(1.0, 0.95, 0.6)], -2.0, true); var all: int = Data.missions[ID].count; Save.state.missions[ID] = { "done": count >= all, "count": mini(count, all), "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID)
			if count >= all: done = true; _halo.visible = false; say("I feel MUCH better.", 4.0); finished.emit(ID)
			break


func _process(dt: float) -> void:
	_said = maxf(_said - dt, 0.0); _say.modulate.a = minf(_said * 3.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _say.position = Vector3(0, 4.6, 5.6); ap.speed_scale = lerpf(0.26, 0.5, clampf(velocity.length() / 5.0, 0.0, 1.0)); visible = sunk < 0.98
