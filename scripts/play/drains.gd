class_name Drains extends Node3D
## Lower Nibbling: what is under the old street. It really lies far above the town, out of sight, and going down is a cut that nobody notices.

const HIGH := 300.0			# everything above this is under the ground
var main: Main
var world: World
var human: Human
var plan: Dictionary
var place: District
var inside := false
var busy := false
var lid: Prop
var slide: Slide
var slide2: Slide				# the guest's trousers
var env := Environment.new()
var lights: Node3D
var level := 0.0			# how far the water in the pump room has sunk
var flush := -1.0			# seconds since the chain was pulled
var chain: Node3D
var _basin: MeshInstance3D
var _wet := {}				# player -> the rings round them
var _shown: Array[Node3D] = []
var _knock := 5.0
var _word: Label3D
var _hint := false
var turtles: Array[Turtle] = []
var lost: MissionLost
var rings: MissionFlush


func setup(m: Main) -> void:
	main = m; world = m.world; human = m.human; plan = Data.read("drains"); place = world.districts.drains; world.drains = self
	_waters(); _manhole(); _lamps(); _pump(); _outfall(); slide = Slide.new(); slide.name = "Slide"; add_child(slide); slide.setup(); slide.out.connect(_washed_out); slide2 = slide.twin(); slide2.name = "Slide2"; add_child(slide2); slide2.out.connect(_washed_out); _air(); _see(false)
	var up: Array = plan.ladder; add_child(Spot.at(Vector3(up[0], up[1] - 0.4, up[2]), "Climb out", func() -> void: leave(_beside(), PI, Vector3.UP * 3.0), 1.9))


## Who lives here, and what they would like.
func missions(done: Callable) -> void:
	for d: Dictionary in Data.read("turtles").turtles: var t := Turtle.make(d, Vector3(d.at[0], d.at[1], d.at[2]), world, human); add_child(t); turtles.append(t)
	lost = MissionLost.new(); lost.name = "Lost"; add_child(lost); lost.setup(self); lost.clerk = turtles[0]; lost.finished.connect(done); rings = MissionFlush.new(); rings.name = "Rings"; add_child(rings); rings.setup(self); rings.finished.connect(done)
	Bus.met_turtle.connect(_met)


func _met(t: Turtle) -> void:
	if t.d.get("job", "") == "lost": lost.start()
	elif t.d.get("job", "") == "flush": rings.start()


## Whoever is about up here or down here. Somebody who has been swallowed, or is in the Unplace, is neither.
func crew() -> Array: return Human.all.filter(func(h: Human) -> bool: return (world.deep == null or not world.deep.away(h)) and not Unplace.holds(h.global_position))
func holds(p: Vector3) -> bool: return p.y > HIGH and p.y < Belly.LOW
func astray(p: Vector3) -> bool: return holds(p) and p.y < float(plan.at[1]) - 7.0 and not Human.all.any(func(h: Human) -> bool: return h.state == Human.SLIDE)
func surface(p: Vector3) -> float: return float(plan.water) + (level if _in_basin(p, 0.5) else 0.0)
func _in_basin(p: Vector3, more := 0.0) -> bool: return Vector2(p.x - plan.pump.at[0], p.z - plan.pump.at[2]).length() < float(plan.pump.r) + more


func bed(p: Vector3) -> float:
	var q: Array = plan.pool; if p.x > q[0] and p.x < q[1] and p.z > q[2] and p.z < q[3]: return q[4]
	return float(plan.pump.deep) if _in_basin(p) else float(plan.floor)


## Which way the water runs, and that nothing down here waits for daylight.
func _waters() -> void:
	for g: Node in place.get_children():
		if not g is MeshInstance3D: continue
		var a: String = g.get_meta("asset", ""); var run := Vector2(0.10, 0.03)
		if a.begins_with("pipe_"): run = Vector2(0, -9.0)
		elif a.begins_with("tunnel"): run = Vector2(0.7, 0.0)
		if a.begins_with("pipe_") or a.begins_with("tunnel") or a == "hall_water": g.set_instance_shader_parameter("flow", run)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


# ---- the way down --------------------------------------------------------------------------------------------------------
func _at_hole(up := 0.0) -> Vector3: return Vector3(plan.hole[0], float(plan.hole[1]) + up, plan.hole[2])
func _beside() -> Vector3: return _at_hole(0.1) + Vector3(-0.2, 0, -1.25)
func _over(p: Vector3, r: float) -> bool: return Vector2(p.x - plan.hole[0], p.z - plan.hole[2]).length() < r
func open() -> bool: return not _over(lid.global_position, 0.36)


func _manhole() -> void:
	var g := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(0.84, 0.84); g.mesh = q; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/hole.gdshader"); g.material_override = m; g.position = _at_hole(0.012); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 60.0; world.add_child(g)
	lid = Prop.make("lid", Transform3D(Basis(Vector3.UP, 0.4), _at_hole(0.045))); lid.name = "Lid"; world.props.add_child(lid); if Save.state.areas.has("drains"): lid.position += Vector3(0.95, 0.02, 0.35); lid.home = lid.transform
	_word = Beast.label(); _word.position = _at_hole(0.75); world.add_child(_word); _word.modulate.a = 0.0; _word.outline_modulate.a = 0.0


const KNOCKS := ["Hello?", "Is it still Tuesday?", "Mind the step.", "Knock knock.", "Has anybody lost a sofa?", "It is quite nice down here.", "Pssst."]
func _physics_process(dt: float) -> void:
	if _word.modulate.a > 0.0: _word.modulate.a = maxf(_word.modulate.a - dt * 0.4, 0.0); _word.outline_modulate.a = _word.modulate.a
	var lead: Array = crew(); if not busy and inside != (lead.size() > 0 and holds(lead[0].global_position)): _see(not inside)		# however one got here
	if inside: _flushing(dt); _wade(dt); return
	if busy: return
	var m := _mouth()
	for h in Human.all: if h.global_position.distance_squared_to(m.origin) < 81.0: var q := m.affine_inverse() * h.global_position; if q.z < 0.3 and q.z > -7.0 and Vector2(q.x, q.y).length() < 2.0: h.velocity += m.basis.z * 70.0 * dt
	var near := Human.near(_at_hole()).global_position.distance_to(_at_hole()); if near > 25.0: return
	if not open() and lid.global_position.y < lid.home.origin.y + 0.12 and Human.all.any(func(h: Human) -> bool: return h.tongue.holding() == lid): lid.apply_central_force(Vector3.UP * lid.mass * 45.0)		# whoever walked over it while it hopped may have pushed it askew into its ring: a tongue lifts it out of there first
	if not open():		# somebody is knocking from below
		_knock -= dt
		if _knock <= 0.0 and near < 11.0 and lid._held == false and lid.visible: _knock = randf_range(5.0, 9.0); lid.sleeping = false; lid.apply_impulse(Vector3.UP * lid.mass * 1.7, Vector3(0.25, 0, 0.1)); _word.text = KNOCKS[randi() % KNOCKS.size()]; _word.modulate.a = 1.6; Fx.dust(world, _at_hole(0.05))
		return
	for h in Human.all: if h.state in [Human.WALK, Human.FLOP] and not (main.race and main.race.running) and _over(h.global_position, 0.42) and absf(h.global_position.y - float(plan.hole[1])) < 0.35: enter(h); return
	if Engine.get_physics_frames() % 12 == 0:		# whatever else is dropped in there comes out at the other end as well
		for p: Node in world.props.get_children(): if p is Prop and p != lid and p.mass < 30.0 and _over(p.global_position, 0.30) and absf(p.global_position.y - float(plan.hole[1])) < 0.6 and not Human.all.any(func(h: Human) -> bool: return h.tongue.holding() == p): _swallow(p)


func _swallow(p: Prop) -> void: Fx.dust(world, _at_hole(0.1)); p.linear_velocity = Vector3.DOWN * 5.0; p.global_position = Vector3(plan.drop[0] + randf_range(-0.6, 0.6), plan.drop[1], plan.drop[2] + randf_range(-0.6, 0.6)); p.reset_physics_interpolation(); _word.text = ["Thank you.", "Ow.", "Form 27, please.", "Another one!"][randi() % 4]; _word.modulate.a = 1.6


## One falls in. If there are two, the other is not going to stay behind.
func enter(who: Human = null) -> void:
	if who == null: who = human
	busy = true; for h: Human in crew(): h.asleep = true
	who.tongue.let_go(); who.collision_mask = 0; who.state = Human.WALK; who.velocity = Vector3(0, -2.0, 0)
	for i in 34: var d := _at_hole() - who.global_position; who.velocity.x = d.x * 9.0; who.velocity.z = d.z * 9.0; await get_tree().physics_frame
	await main.ui.cut(func() -> void:
		_see(true); who.collision_mask = 1 | 4 | 16
		for h: Human in crew(): var second := h != who; h.put(Vector3(plan.drop[0] + (0.5 if second else 0.0), plan.drop[1] + (2.6 if second else 0.0), plan.drop[2]), PI / 2.0); h.velocity = Vector3.DOWN * 7.0; h.asleep = false
		for p: Pet in main.pets.values(): if p.following and crew().has(p.human): p.home(p._ground(Vector3(plan.pool[1] + 0.9, float(plan.at[1]) + 1.2, plan.at[2] - 0.7 + p.place * 0.8)), -PI / 2.0); p.reset_physics_interpolation()		# they are there already. Nobody knows how
		, Color.BLACK, 0.14, _alone())
	busy = false
	if not Save.state.areas.has("drains"): Save.state.areas.append("drains"); Save.touch(); Bus.toast.emit("Lower Nibbling. Population: four, and they are in no hurry.", "mission")


func leave(to: Vector3, yaw: float, v: Vector3, light := false) -> void:
	if busy: return
	busy = true; for h: Human in crew(): h.asleep = true
	await main.ui.cut(func() -> void:
		_see(false)
		for h: Human in crew(): h.put(to + Basis(Vector3.UP, yaw) * Vector3(0.9 * h.player, 0.0, 0.0), yaw); h.velocity = v * (1.0 - 0.12 * h.player); h.asleep = false
		, Color(0.13, 0.44, 0.46) if light else Color.BLACK, 0.14, _alone())
	busy = false


## Whose half of the picture goes dark, when the other one is somewhere else altogether. Otherwise everybody's: less than nothing.
func _alone() -> int: var c := crew(); return c[0].player if main.duo.on() and c.size() == 1 else -1


## Either the town is there, or this is.
func _see(on: bool) -> void:
	inside = on; world.mood.we.environment = env if on else world.mood.env; world.mood.sun.visible = not on
	if on:
		_shown.clear(); Quality._dress(env)
		for c: Node in world.get_children(): if c is Node3D and c.visible and not (c == place or c == self or c == world.props or c == world.mood or c is Pet or c is Deep or c is Unplace): _shown.append(c); c.visible = false
	else: for c in _shown: if is_instance_valid(c): c.visible = true
	place.visible = on; visible = on; for n: Node in [main.crowd, main.farm, main.jungle, main.goats, main.birds]: if n: n.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _air() -> void:
	env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.40, 0.52, 0.55); env.ambient_light_energy = 0.42; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.25; env.tonemap_agx_contrast = 1.25; env.ssao_radius = 1.6; env.ssao_intensity = 2.6; env.ssao_power = 1.5; env.ssao_light_affect = 0.15; env.glow_enabled = true; env.glow_intensity = 0.8; env.glow_strength = 1.0; env.glow_bloom = 0.06; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT; env.glow_hdr_threshold = 1.0
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_density = 0.012; env.fog_light_color = Color(0.09, 0.16, 0.16); env.fog_light_energy = 1.0; env.volumetric_fog_density = 0.016; env.volumetric_fog_albedo = Color(0.80, 0.95, 0.92); env.volumetric_fog_length = 48.0; env.volumetric_fog_ambient_inject = 0.10; env.adjustment_enabled = true; env.adjustment_saturation = 1.10


func _lamps() -> void:
	lights = Node3D.new(); lights.name = "Lights"; add_child(lights)
	for g: Dictionary in plan.glows:
		var o := OmniLight3D.new(); o.position = Vector3(g.at[0], g.at[1], g.at[2]); o.omni_range = g.far; o.light_energy = float(g.power) * 2.2; o.omni_attenuation = 1.25; o.light_color = Color(g.color[0], g.color[1], g.color[2]); o.distance_fade_enabled = true; o.distance_fade_begin = 42.0; o.distance_fade_length = 12.0; o.light_specular = 0.8; o.light_volumetric_fog_energy = 0.8; lights.add_child(o)
	var top := Vector3(plan.shaft[0], plan.shaft[1], plan.shaft[2]); var s := SpotLight3D.new(); s.position = top - Vector3.UP * 0.4; s.rotation.x = -PI / 2.0; s.spot_range = 26.0; s.spot_angle = 11.0; s.spot_angle_attenuation = 0.6; s.spot_attenuation = 0.5; s.light_energy = 16.0; s.light_color = Color(0.80, 0.92, 1.0); s.shadow_enabled = true; s.light_volumetric_fog_energy = 3.0; lights.add_child(s)
	var d := MeshInstance3D.new(); var q := CylinderMesh.new(); q.top_radius = 1.12; q.bottom_radius = 1.12; q.height = 0.02; d.mesh = q; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(2.6, 3.0, 3.4); d.material_override = m; d.position = top; lights.add_child(d)
	var b := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 1.05; c.bottom_radius = 1.9; c.height = 17.0; c.cap_top = false; c.cap_bottom = false; b.mesh = c; var bm := ShaderMaterial.new(); bm.shader = preload("res://shaders/lighthouse.gdshader"); bm.set_shader_parameter("tone", Color(0.65, 0.85, 1.0)); bm.set_shader_parameter("power", 0.30); b.material_override = bm; b.position = top - Vector3.UP * 8.5; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lights.add_child(b)
	var r := ReflectionProbe.new(); r.size = Vector3(38.4, 9.0, 32.0); r.position = Vector3((float(plan.hall[0]) + float(plan.hall[2])) / 2.0, float(plan.at[1]) + 4.0, (float(plan.hall[1]) + float(plan.hall[3])) / 2.0); r.origin_offset = Vector3(-9.0, -1.0, 0.0); r.box_projection = true; r.interior = true; r.intensity = 0.8; r.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; r.update_mode = ReflectionProbe.UPDATE_ONCE; r.max_distance = 60.0; lights.add_child(r)
	Signs.on_wall(self, "lost", Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(float(plan.office[0]) - 0.28, float(plan.at[1]) + 4.56, plan.office[2])))		# on the long panel over the counter


# ---- the pump room -------------------------------------------------------------------------------------------------------
func _pump() -> void:
	var r: float = plan.pump.r; var v := PackedVector3Array(); var uv := PackedVector2Array(); var n := PackedVector3Array(); var idx := PackedInt32Array(); const RINGS := 14; const AROUND := 48
	for i in RINGS + 1: for j in AROUND + 1: var a := TAU * j / AROUND; var q := r * i / RINGS; v.append(Vector3(cos(a) * q, 0, sin(a) * q)); uv.append(Vector2(cos(a), sin(a)) * q); n.append(Vector3.UP)
	for i in RINGS: for j in AROUND: var k := i * (AROUND + 1) + j; idx.append_array([k, k + 1, k + AROUND + 1, k + 1, k + AROUND + 2, k + AROUND + 1])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_basin = MeshInstance3D.new(); _basin.mesh = m; _basin.material_override = Packs.drain_water(); _basin.position = Vector3(plan.pump.at[0], plan.water, plan.pump.at[2]); _basin.custom_aabb = AABB(Vector3(-r, -4, -r), Vector3(r * 2, 5, r * 2)); add_child(_basin)
	var run := MeshInstance3D.new(); run.mesh = Packs.mesh("drains", "trickle"); run.position = Vector3(plan.pump.at[0], plan.at[1], plan.pump.at[2]); run.set_instance_shader_parameter("flow", Vector2(0, -3.0)); run.set_instance_shader_parameter("froth", 0.6); run.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(run)
	chain = Chain.new(); chain.drains = self; chain.position = Vector3(plan.pump.chain[0], plan.pump.chain[1], plan.pump.chain[2]); add_child(chain)
	add_child(Spot.at(chain.position + Vector3(1.35, -4.9, 0), "Pull the chain", pull, 1.7, func() -> bool: return flush < 0.0))


func pull() -> void:
	if flush >= 0.0: return
	flush = 0.0; chain.tug(); if human.camera: human.camera.shake(0.4)
	if not Human.all.any(func(h: Human) -> bool: return _in_basin(h.global_position, 0.3)) and not _hint: _hint = true; Bus.toast.emit("Quick! You have to be IN it.", "")


func _flushing(dt: float) -> void:
	if flush < 0.0: return
	flush += dt; var t := flush; var mid := Vector3(plan.pump.at[0], 0, plan.pump.at[2]); var power := smoothstep(0.7, 2.6, t) * smoothstep(12.0, 9.5, t); level = -2.1 * smoothstep(1.0, 4.5, t) * smoothstep(13.0, 9.5, t); _basin.position.y = float(plan.water) + level; _basin.set_instance_shader_parameter("swirl", power)
	if int(t * 9.0) != int((t - dt) * 9.0) and t < 9.5: var e := t * 7.0; Fx.splash(self, mid + Vector3(cos(e) * 2.6, float(plan.water) + level + 0.1, sin(e) * 2.6)); if human.camera and t < 4.0: human.camera.shake(0.10)
	if t > 13.0: flush = -1.0; level = 0.0; _basin.set_instance_shader_parameter("swirl", 0.0); return
	for h in Human.all: _suck(h, mid, power, t, dt)


## Round and round, and down.
func _suck(human: Human, mid: Vector3, power: float, t: float, dt: float) -> void:
	if human.state in [Human.SWIM, Human.WALK, Human.FLOP] and _in_basin(human.global_position, 0.25) and human.global_position.y < float(plan.water) + 0.5 and t < 9.5:
		var from := human.global_position - mid; from.y = 0.0; var r := from.length()
		if power > 0.05: var a := atan2(from.z, from.x) - dt * power * 4.6 / (r * 0.35 + 0.7); var to := Vector3(cos(a), 0, sin(a)) * maxf(r - dt * power * 0.85, 0.0); human.state = Human.SWIM; human.velocity.x = (to.x - from.x) / dt; human.velocity.z = (to.z - from.z) / dt; human.heading = atan2(human.velocity.x, human.velocity.z)
		if r < 1.1 and t > 1.6: human.flapped = false; (slide if human.player == 0 else slide2).start(human, 6.0); if main.duo and main.duo.on(): get_tree().create_timer(1.6).timeout.connect(_fetch)


## Nobody is left alone with the turtles: whoever stayed in the room goes down the pipe as well.
func _fetch() -> void:
	for h: Human in crew(): if inside and h.state != Human.SLIDE: h.tongue.let_go(); if h.scooter: h.scooter.leave()
	for h: Human in crew(): if inside and h.state != Human.SLIDE: (slide if h.player == 0 else slide2).start(h, 8.0)
func slide_too(h: Human) -> void: (slide if h.player == 0 else slide2).start(h, 8.0)


func _mouth() -> Transform3D: var o: Array = plan.outfall; return Transform3D(Basis(Vector3.UP, deg_to_rad(o[3])), Vector3(o[0], o[1], o[2]))
func _washed_out(v: Vector3) -> void:
	for h in Human.all:
		if h.slide: h.slide.stop(); h.state = Human.WALK
	var m := _mouth(); leave(m * Vector3(0, -1.85, 0.4), deg_to_rad(plan.outfall[3]), m.basis.z * clampf(v.length(), 11.0, 17.0) + Vector3.UP * 4.5, true); Save.state.stats.flushes = int(Save.state.stats.get("flushes", 0)) + 1


## Rings round everybody who is in the water.
func _wade(dt: float) -> void: for h in Human.all: _rings_round(h, dt)
func _rings_round(human: Human, dt: float) -> void:
	if not _wet.has(human.player): _wet[human.player] = Fx.rings(self, 2.6)
	var _rings: MeshInstance3D = _wet[human.player]; var at := human.global_position; var top := surface(at); var wet := at.y < top - 0.05 and flush < 0.0 and human.state in [Human.WALK, Human.SWIM, Human.FLOP]; var want := 0.0 if not wet else 0.55 + minf(Vector2(human.velocity.x, human.velocity.z).length() * 0.22, 1.0)
	_rings.global_position = Vector3(at.x, top + 0.014, at.z); _rings.set_meta("p", move_toward(float(_rings.get_meta("p", 0.0)), want, dt * 2.5)); _rings.set_instance_shader_parameter("power", _rings.get_meta("p")); _rings.visible = float(_rings.get_meta("p")) > 0.01


## Where the pipe comes out of the cliff. Nobody gets in that way: the water sees to it.
func _outfall() -> void:
	var g := MeshInstance3D.new(); g.mesh = Packs.mesh("drains", "outfall"); g.transform = _mouth(); g.set_instance_shader_parameter("flow", Vector2(0, -7.0)); g.set_instance_shader_parameter("froth", 0.12); g.set_meta("asset", "outfall"); world.add_child(g); var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; world.add_child(b); Solid.add(b, "drains", "outfall", g.transform, g.mesh)
	var k := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(4.0, 4.0); k.mesh = q; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/pipe_mouth.gdshader"); k.material_override = m; k.transform = _mouth() * Transform3D(Basis(), Vector3(0, 0, -0.32)); k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; world.add_child(k)
	var f := CPUParticles3D.new(); f.amount = 70; f.lifetime = 0.8; f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; f.emission_box_extents = Vector3(1.0, 0.05, 0.35); f.direction = Vector3(0, 1, 0.5); f.spread = 42.0; f.initial_velocity_min = 1.4; f.initial_velocity_max = 3.6; f.gravity = Vector3.DOWN * 9.8; f.scale_amount_min = 0.6; f.scale_amount_max = 2.0; f.randomness = 0.5; f.local_coords = true; f.visibility_range_end = 90.0
	var s := SphereMesh.new(); s.radius = 0.05; s.height = 0.10; s.radial_segments = 6; s.rings = 3; var w := StandardMaterial3D.new(); w.albedo_color = Color(0.90, 0.97, 0.98, 0.75); w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; w.roughness = 0.2; s.material = w; f.mesh = s; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.transform = _mouth() * Transform3D(Basis(), Vector3(0, -3.65, 3.3)); world.add_child(f)


## The handle of the great cistern.
class Chain extends StaticBody3D:
	var drains: Drains
	var _g: MeshInstance3D
	func _ready() -> void:
		collision_layer = 8; collision_mask = 0; var s := SphereShape3D.new(); s.radius = 0.30; var c := CollisionShape3D.new(); c.shape = s; c.position.y = -2.86; add_child(c); _g = MeshInstance3D.new(); _g.mesh = Packs.mesh("drains", "chain"); add_child(_g)
	func lick_point(_f: Vector3) -> Vector3: return global_position + Vector3.DOWN * 2.86
	func lick_weight() -> float: return 0.5
	func licked(_h: Human) -> bool: drains.pull(); return false
	func tug() -> void: var t := create_tween(); t.tween_property(_g, "position:y", -0.55, 0.16).set_ease(Tween.EASE_OUT); t.tween_property(_g, "position:y", 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
