class_name Belly extends Node3D
## The inside of something very large. A lake, a wreck with somebody on it, and a long way up to the only way out that anybody would want to use.
## Three fizzy tablets go into the lake, the lake comes up, the wreck with it, and then somebody has to tickle the dangly thing.
## It really hangs far above the bay, where nobody can see it, and has its own air and its own light, which are put on each camera by itself.

const LOW := 600.0				# everything above this is inside
const AT := Vector3(0, 700, 0)	# the middle of the lake when it is at rest
const NEED := 3
const RISES := [0.0, 0.3, 0.6, 5.2]			# metres that the lake comes up with each of them. The shore, where some of them lie, stays dry until the last
const RISE := 5.2
const SKIN := 512				# a layer of its own, for asking how deep it is
const OWN := 1 << 9				# what is drawn on this layer never sees the sun
const HIS := 1 << 10			# and on this one is only the dangly thing, which has a light of its own
const MOUTH := Vector3(24.5, 9.3, 0.0)			# where one falls in
const DANGLY := Vector3(22.6, 14.35, 0.0)
const PATIENCE := 80.0			# seconds without a tablet before the Captain lends a hand
const DIM := 122.0				# how far the eyes get used to the dark in here; outside it is 170
const FROTH := [Color(0.38, 0.74, 0.22), Color(0.60, 0.90, 0.42), Color(0.20, 0.50, 0.13)]
const RUSH := 90.0				# out again faster than this earns something to wear
static var spots := [[Vector3(15, 2, 11.2), Vector3.DOWN, false], [Vector3(-3, 4, 0), Vector3(-0.10, 0.42, 1), true], [Vector3(-24.5, 3, 3.5), Vector3.DOWN, false], [Vector3(-19.5, 2.5, -19.4), Vector3(-0.75, -0.35, 0), false], [Vector3(9, 4, 0), Vector3(0.12, 0.36, -1), true], [Vector3(-13, 4, 0), Vector3(0.05, 0.5, -1), true], [Vector3(-6, 2, -12.0), Vector3.DOWN, false]]		# where he keeps his tablets: from here, that way, and whether they are stuck there
var deep: Deep
var main: Main
var world: World
var env := Environment.new()
var level := AT.y				# how high the lake stands
var fed := 0
var fizz := 0.0
var _froth := 0.0				# as much of it as can be seen: it boils up, and is not there from one moment to the next
var visits := 0
var burping := -1.0				# seconds since it began, or less than nothing
var wreck: Wreck
var dangly: Dangly
var captain: Castaway
var baby: Baby
var back: Back
var tablets: Array[Prop] = []
var junk: Array[Prop] = []
var brought := {}				# player -> things that came down with them
var skin: MeshInstance3D
var _stuck := {}				# tablet -> how long somebody has been pulling
var _juice: MeshInstance3D
var _looks: Array[ShaderMaterial] = []
var _lake_lights: Array[OmniLight3D] = []
var _day: SpotLight3D
var _torch := {}				# player -> a little light of their own, so that one can see oneself
var _tickles := 0
var _idle := 0.0
var _hic := -1.0
var _beat := 0.0
var _grumble := 5.0
var _r := RandomNumberGenerator.new()
var words: Dictionary


func setup(d: Deep) -> void:
	deep = d; main = d.main; world = d.world; position = AT; _r.randomize(); words = Data.read("deep").captain; _walls(); _lake(); _bulbs(); _air(); wreck = Wreck.new(); wreck.name = "Wreck"; add_child(wreck); wreck.setup(self)
	dangly = Dangly.new(); dangly.name = "Dangly"; dangly.belly = self; dangly.position = DANGLY; add_child(dangly); captain = Castaway.board(self); _things(); back = Back.new(); back.name = "Back"; back.belly = self; add_child(back); baby = Baby.new(); baby.name = "Baby"; add_child(baby); baby.setup(self); world.mood.sun.light_cull_mask &= ~OWN; _own_layer(self); dress(); _open(false)


## The sun shines on everything in the world, and through the thinnest places of a wall. In here it has no business.
func _own_layer(n: Node) -> void: for g: Node in n.find_children("*", "GeometryInstance3D", true, false): g.layers = (g.layers & HIS) | OWN


func inside(p: Vector3) -> Vector3: return p - AT		# in here, metres from the middle of the lake
func players() -> Array: return Human.all.filter(func(h: Human) -> bool: return deep.inside(h))
func risen() -> float: return level - AT.y
func surface(_p: Vector3) -> float: return level
func bed(p: Vector3) -> float: var r := _down(p, 0.6); return r.position.y if not r.is_empty() else AT.y + 20.0
func astray(p: Vector3) -> bool: var q := p - AT; return q.y < -9.0 or q.y > 40.0 or q.x < -45.0 or q.x > 56.0 or absf(q.z) > 40.0
func _down(p: Vector3, above: float) -> Dictionary: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * above, p + Vector3.DOWN * 14.0, SKIN))


# ---- what it is made of --------------------------------------------------------------------------------------------------
func _coat(shader: Shader) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = shader; m.set_shader_parameter("web", load("res://expansions/ocean/assets/fx/foam_web.jpg")); m.set_shader_parameter("folds", load("res://expansions/ocean/assets/fx/foam_blobs.png")); m.set_shader_parameter("grain", world.terrain.sea_mat.get_shader_parameter("ripple_b")); _looks.append(m); return m


func _walls() -> void:
	skin = MeshInstance3D.new(); skin.mesh = Packs.mesh("belly", "skin"); skin.material_override = _coat(preload("res://shaders/belly_skin.gdshader")); skin.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; skin.ignore_occlusion_culling = true; add_child(skin)		# it keeps out the sun, which shines on everything else in the world
	var b := StaticBody3D.new(); b.collision_layer = 1 | SKIN; b.collision_mask = 0; var c := CollisionShape3D.new(); var s := skin.mesh.create_trimesh_shape(); s.backface_collision = true; c.shape = s; b.add_child(c); add_child(b)


func _lake() -> void:
	_juice = MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(76, 52); p.subdivide_width = 90; p.subdivide_depth = 60; _juice.mesh = p; _juice.position = Vector3(0, 0, -5); _juice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _juice.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; _juice.extra_cull_margin = 1.0
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/belly_juice.gdshader"); for k: String in ["ripple_a", "ripple_b", "foam_map"]: m.set_shader_parameter(k, world.terrain.sea_mat.get_shader_parameter(k))
	m.set_shader_parameter("web", load("res://expansions/ocean/assets/fx/foam_web.jpg")); _juice.material_override = m; add_child(_juice)
	for q: Vector3 in [Vector3(15, 1.6, 0), Vector3(5, 1.6, 5.5), Vector3(5, 1.6, -5.5), Vector3(-15, 1.6, 1), Vector3(-19, 1.4, -21)]: var l := OmniLight3D.new(); l.position = q; l.omni_range = 13.0; l.omni_attenuation = 1.3; l.light_color = Color(0.45, 1.0, 0.42); l.light_energy = 0.9; l.light_specular = 0.25; l.light_volumetric_fog_energy = 0.8; add_child(l); _lake_lights.append(l)


## Bunches of bulbs, and a lamp in every other bunch.
func _bulbs() -> void:
	var list: Array = Data.read("belly_bulbs").bulbs; var tones := [Color(0.10, 0.95, 0.80), Color(1.0, 0.24, 0.62), Color(1.0, 0.66, 0.20)]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Packs.mesh("belly", "bulb"); mm.instance_count = list.size(); var last := Vector3.INF; var lit := 0; var bunch := 0
	for i in list.size():
		var q: Array = list[i]; var o := Vector3(q[0], q[1], q[2]); var up := (Vector3(q[3], q[4], q[5]) + Vector3.UP * 0.25).normalized(); var k: float = q[6]; mm.set_instance_transform(i, Transform3D(Basis(Quaternion(Vector3.UP, up)).scaled(Vector3.ONE * k), o - up * 0.06)); mm.set_instance_custom_data(i, tones[int(q[7])])
		if o.distance_to(last) > 3.2:
			bunch += 1; last = o; if bunch % 2 == 0 and lit < 16: lit += 1; var l := OmniLight3D.new(); l.position = o + Vector3(q[3], q[4], q[5]) * 1.3; l.omni_range = 9.5; l.omni_attenuation = 1.35; l.light_color = tones[int(q[7])].lerp(Color.WHITE, 0.15); l.light_energy = 1.5; l.light_specular = 0.7; l.distance_fade_enabled = true; l.distance_fade_begin = 50.0; add_child(l)
	var g := MultiMeshInstance3D.new(); g.multimesh = mm; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/belly_bulb.gdshader"); g.material_override = m; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(g); _looks.append(m)


## Its own air: warm, a little thick, and never any of the sky. Every player who is inside gets it on their own camera, and nobody else.
func _air() -> void:
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.03, 0.008, 0.025); var s := Sky.new(); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/belly_sky.gdshader"); s.sky_material = m; s.radiance_size = Sky.RADIANCE_SIZE_64; s.process_mode = Sky.PROCESS_MODE_QUALITY; env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 1.0; env.ambient_light_sky_contribution = 1.0; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.25; env.tonemap_agx_contrast = 1.25
	env.ssao_radius = 1.6; env.ssao_intensity = 2.4; env.ssao_power = 1.5; env.ssao_light_affect = 0.15; env.glow_enabled = true; env.glow_intensity = 0.8; env.glow_strength = 1.0; env.glow_bloom = 0.06; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT; env.glow_hdr_threshold = 1.0
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_density = 0.007; env.fog_light_color = Color(0.20, 0.06, 0.16); env.fog_light_energy = 1.0; env.volumetric_fog_density = 0.007; env.volumetric_fog_albedo = Color(0.95, 0.75, 0.90); env.volumetric_fog_length = 56.0; env.volumetric_fog_ambient_inject = 0.0; env.adjustment_enabled = true; env.adjustment_saturation = 1.10
	_day = SpotLight3D.new(); _day.position = Vector3(45.2, 19.6, 1.0); add_child(_day); _day.look_at_from_position(AT + _day.position, AT + Vector3(27, 7.6, 0)); _day.spot_range = 46.0; _day.spot_angle = 24.0; _day.spot_attenuation = 0.7; _day.light_color = Color(0.80, 0.92, 1.0); _day.shadow_enabled = true; _day.light_size = 0.5; _day.light_volumetric_fog_energy = 7.0		# daylight, whenever he opens his mouth


func dress() -> void: Quality._dress(env); env.sdfgi_enabled = false


## Nothing in here costs anything while nobody is in here.
func _open(on: bool) -> void:
	visible = on; process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for p: Prop in tablets + junk: p.visible = on and not p.has_meta("gone"); p.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED; if not on: p.freeze = true
	if on: for p: Prop in junk: p.freeze = false


# ---- loose things --------------------------------------------------------------------------------------------------------
func _things() -> void:
	for i in NEED: var t := Prop.make("tablet", Transform3D()); t.name = "Tablet%d" % i; world.props.add_child(t); tablets.append(t); _shine(t)
	for q: Array in Data.read("deep").junk:
		var at := AT + Vector3(q[1], q[2], q[3]); var r := _down(at, 0.0); if not r.is_empty(): at = r.position + Vector3.UP * 0.06
		var p := Prop.make(q[0], Transform3D(Basis(Vector3.UP, deg_to_rad(q[4])), at)); p.uid = "belly:%d" % junk.size(); world.props.add_child(p); junk.append(p)


## A tablet never quite stops fizzing, and one can see it from a long way off.
func _shine(t: Prop) -> void:
	var l := OmniLight3D.new(); l.omni_range = 4.0; l.omni_attenuation = 1.2; l.light_color = Color(0.80, 1.0, 0.88); l.light_energy = 1.1; l.light_specular = 0.3; t.add_child(l)
	for g: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false): var m := StandardMaterial3D.new(); m.albedo_color = Color(0.93, 0.95, 0.90); m.roughness = 0.75; m.emission_enabled = true; m.emission = Color(0.70, 1.0, 0.82); m.emission_energy_multiplier = 0.16; g.material_override = m


## Everything as if nobody had ever been here. The first time the tablets are easy to find; after that he keeps them in all sorts of places.
func _tidy() -> void:
	fed = 0; fizz = 0.0; _froth = 0.0; level = AT.y; burping = -1.0; _tickles = 0; _idle = 0.0; _hic = -1.0; _stuck.clear(); wreck.reset(); dangly.still(); var pick := [0, 1, 2]
	if visits > 1: pick = range(spots.size()); for i in range(pick.size() - 1, 0, -1): var j := _r.randi_range(0, i); var x: int = pick[i]; pick[i] = pick[j]; pick[j] = x
	for i in NEED: _put_tablet(tablets[i], spots[pick[i]])
	for p: Prop in junk: p.remove_meta("gone"); p.back()


func _put_tablet(t: Prop, q: Array) -> void:
	var from: Vector3 = AT + (q[0] as Vector3); var way: Vector3 = (q[1] as Vector3).normalized(); var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * 30.0, SKIN)); var at: Vector3 = r.position if not r.is_empty() else from; var n: Vector3 = r.normal if not r.is_empty() else Vector3.UP
	t.remove_meta("gone"); t.visible = true; t._held = false; t.linear_velocity = Vector3.ZERO; t.angular_velocity = Vector3.ZERO
	if q[2]: var side := n.cross(Vector3.UP).normalized(); t.global_transform = Transform3D(Basis(n, side, n.cross(side)).orthonormalized(), at + n * 0.10); t.freeze = true; _stuck[t] = 0.0
	else: t.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)), at + n * 0.25); t.freeze = false
	t.home = t.global_transform; t.reset_physics_interpolation()


# ---- coming and going ----------------------------------------------------------------------------------------------------
## Out of the gullet, and down into the lake.
func take_in(q: Hunt, t: Dictionary) -> void:
	if players().size() <= 1: visits += 1; _open(true); _tidy()
	var h := q.h; q._unghost(t.player, Transform3D(Basis(Vector3.UP, -PI / 2.0), AT + MOUTH + Vector3(0, 0.0, 2.2 if h.player == 0 else -2.2))); h.flung(Vector3(-7.5, 2.0, 0.0)); h.state = Human.FLOP; h.flop_left = 1.2; brought[h.player] = []; var n := 0
	for f: Dictionary in t.friends:
		if f.node is Pet: q._unghost(f, Transform3D(Basis(Vector3.UP, PI), f.node._ground(AT + Vector3(12.0 + 0.9 * n, 1.5, 10.4)))); n += 1			# they are there already. Nobody knows how
		elif is_instance_valid(f.node): q._unghost(f, Transform3D(Basis(), AT + MOUTH + Vector3(0.6, 0.6, 0.4 * n))); brought[h.player].append(f.node); if f.node is RigidBody3D: f.node.linear_velocity = Vector3(-6.0, 1.0, 0.0)
	var c := h.camera; c.cam.environment = env; c.cam.far = 170.0; c.cam.attributes.auto_exposure_max_sensitivity = DIM; Quality.look_again_only(c.cam.attributes); c.snap(); c.cut(); c.pitch = -0.30; main.ui.open_curtain(h.player); _show_state(h)
	if not Save.state.areas.has("belly"): Save.state.areas.append("belly")
	if t.has("at"): Save.state.stats.swallowed = int(Save.state.stats.get("swallowed", 0)) + 1; Save.touch()
	captain.greet(visits)


## Takes somebody off the list, and hands over everything that belongs to them.
func let_out(q: Hunt) -> Array:
	var h := q.h; var c := h.camera; c.cam.environment = null; c.cam.far = 3000.0; c.cam.attributes.auto_exposure_max_sensitivity = 170.0; Quality.look_again_only(c.cam.attributes); main.ui.note(h.player, ""); var list: Array = deep.friends(h); for p: Variant in brought.get(h.player, []): if is_instance_valid(p) and holds(p.global_position): list.append(p)
	brought.erase(h.player); if players().all(func(o: Human) -> bool: return o == h): _open(false)
	return list
func holds(p: Vector3) -> bool: return p.y > LOW


# ---- what happens ------------------------------------------------------------------------------------------------------------
func _physics_process(dt: float) -> void:
	var here := players(); if here.is_empty(): return
	level = move_toward(level, AT.y + float(RISES[mini(fed, NEED)]), dt * 1.05); fizz = move_toward(fizz, 0.30 if fed == NEED else 0.0, dt * 0.13); _idle += dt; _pulling(dt)
	for t in tablets: if not t.has_meta("gone") and not _stuck.has(t) and _in_lake(t): _dissolve(t)
	if _hic >= 0.0: _hic -= dt; if _hic < 0.0: hiccup()
	if burping >= 0.0: _burping(dt); return
	if _idle > PATIENCE and fed < NEED: _lend_a_hand()
	elif _idle > PATIENCE * 0.75 and fed == NEED: burp()


func _in_lake(p: Prop) -> bool: var o := p.global_position; return o.y < level + 0.12 and bed(o) < level - 0.45


## A tablet that is stuck in the wall comes off when somebody hangs on it for long enough.
func _pulling(dt: float) -> void:
	for t: Prop in _stuck.keys():
		var by: Human = null; for h: Human in players(): if h.tongue.state == Tongue.STUCK and h.tongue.body == t: by = h
		_stuck[t] = float(_stuck[t]) + dt if by else maxf(float(_stuck[t]) - dt, 0.0); if by and _stuck[t] < 0.75: continue
		if by: _loosen(t, (by.global_position - t.global_position).normalized() * 3.0); by.camera.shake(0.3)


func _loosen(t: Prop, v: Vector3) -> void: _stuck.erase(t); t.freeze = false; t.sleeping = false; t.linear_velocity = v; t.angular_velocity = Vector3(2, 1, 3); Fx.burst(world, t.global_position, 16, 0.7, Vector2(0.09, 0.09), 3.0, 60.0, [Color(0.95, 0.93, 0.86), Color(1, 1, 1)], -7.0, true); Sfx.play("pop", t.global_position)


func _dissolve(t: Prop) -> void:
	for h in Human.all: if h.tongue.holding() == t: h.tongue.let_go()
	t.set_meta("gone", true); t.visible = false; t.freeze = true; fed += 1; fizz = 1.0; _idle = 0.0; _hic = 1.7; Sfx.play("fizz", t.global_position); for i in 4: Fx.burst(world, Vector3(t.global_position.x + _r.randf_range(-1.0, 1.0), AT.y + risen() + 0.1, t.global_position.z + _r.randf_range(-1.0, 1.0)), 40, 1.6, Vector2(0.12, 0.12), 3.5, 40.0, FROTH, -5.0, true)
	captain.comment(fed); for h: Human in players(): _show_state(h)


## Everything that is not tied down goes up, and comes down again.
func hiccup(much := 1.0) -> void:
	Sfx.play("hiccup", AT + Vector3(0, 4, 0)); wreck.bump(1.6 * much); dangly.push(Vector2(_r.randf_range(-1, 1), 2.0) * much)
	for h: Human in players():
		h.camera.shake(0.7 * much); if h.state in [Human.WALK, Human.FLOP]: h.flung(Vector3(h.velocity.x, 7.2 * much, h.velocity.z)); h.rig.flap()
		elif h.state == Human.SWIM: h.velocity.y += 5.0 * much
	for p: Node in world.props.get_children(): if p is Prop and holds(p.global_position) and not p.freeze: p.sleeping = false; p.apply_central_impulse(Vector3(_r.randf_range(-1, 1), 5.2 * much, _r.randf_range(-1, 1)) * p.mass)
	for p: Pet in main.pets.values(): if p.following and holds(p.global_position): p._wiggle = 1.0


## Nobody has found anything for a while. Somebody else has.
func _lend_a_hand() -> void:
	_idle = 0.0; for t in tablets:
		if t.has_meta("gone"): continue
		if _stuck.has(t): _loosen(t, Vector3.ZERO)
		var to := AT + Vector3(_r.randf_range(4, 12), 0, _r.randf_range(-3, 3)) - t.global_position; var secs := 1.5; t.sleeping = false; t.linear_velocity = to / secs + Vector3.UP * 9.0 * secs; captain.help(); return


func tickle(h: Human) -> void:
	dangly.push(Vector2(0.6 * (1 if randf() < 0.5 else -1), 3.0)); if burping >= 0.0: return
	if fed < NEED: hiccup(0.45); captain.shout(captain._pick("early"), 4.0); return
	_tickles += 1; _idle = 0.0; dangly.say(["Ah...", "Aah...", "AAAAH..."][mini(_tickles, 3) - 1]); Sfx.play("ah", dangly.global_position, 0.0, 0.9 + 0.12 * _tickles); h.camera.shake(0.25 * _tickles); for o: Human in players(): _show_state(o)
	if _tickles >= 3: burp()


## The only way out that anybody would want to use.
func burp() -> void: burping = 0.0; dangly.say("AAAAAAH..."); Sfx.play("inhale", AT + MOUTH); captain.shout(words.burp[0], 3.0)
func _burping(dt: float) -> void:
	var was := burping; burping += dt; fizz = 1.0; var way := AT + MOUTH
	for h: Human in players():
		if burping >= 1.5 and was < 1.5: _blow_out(h, way)
		if burping >= 1.5: continue
		h.camera.shake(0.03); if h.state in [Human.WALK, Human.SWIM, Human.FLOP]: h.velocity.x -= 5.0 * dt		# he breathes in
	if was < 1.5 and burping >= 1.5: dangly.say("BUUURP!"); dangly.push(Vector2(0, 9.0)); wreck.bump(2.2); Sfx.play("burp", way); for i in 6: Fx.burst(world, AT + Vector3(8 + i * 3, risen() + 0.4 + i * 0.8, _r.randf_range(-3, 3)), 46, 1.2, Vector2(0.10, 0.10), 8.0, 50.0, FROTH, -9.0, true)
	if burping > 1.62: for h: Human in players(): main.ui.draw_curtain(h.player, 1.0 - smoothstep(1.65, 2.15, burping))
	if burping > 2.2: burping = -1.0; for h: Human in players(): deep.hunt(h).spit()


func _blow_out(h: Human, way: Vector3) -> void:
	h.tongue.let_go(); var d := way + Vector3(2.0, 1.0, 0) - h.global_position; h.flung(d.normalized() * clampf(d.length() * 1.6, 14.0, 34.0) + Vector3.UP * 4.0); h.state = Human.FLOP; h.flop_left = 2.0; h.camera.shake(1.0)


## The clock, and what is left to do: at the top of this player's own part of the picture.
func _show_state(h: Human) -> void:
	var q := deep.hunt(h); var best: float = Save.state.missions.get("in_and_out", {}).get("best", 0.0); var t := ("Fizzy tablets in the lake   " + "● ".repeat(fed) + "○ ".repeat(NEED - fed)) if fed < NEED else "Now tickle the dangly thing   " + "● ".repeat(mini(_tickles, 3)) + "○ ".repeat(maxi(3 - _tickles, 0))
	if Save.state.missions.get("deep_end", {}).get("done", false): t += "\n%.1f s%s" % [q.since, "      best %.1f s" % best if best > 0.0 else ""]
	main.ui.note(h.player, t)


## Somebody is out again. What for?
func reward(q: Hunt) -> void:
	var h := q.h; var first: bool = not Save.state.missions.get("deep_end", {}).get("done", false); var old: Dictionary = Save.state.missions.get("in_and_out", { "done": false, "count": 0, "best": 0.0 })
	if first: _done("deep_end", h); return
	if q.since < 5.0: return
	var record: bool = old.best <= 0.0 or q.since < old.best; var quick := q.since <= RUSH; Save.state.missions["in_and_out"] = { "done": old.done or quick, "count": 1 if old.done or quick else 0, "best": minf(q.since, old.best) if old.best > 0.0 else q.since }; Save.touch()
	main.ui.tell(h.player, "In and out in %.1f seconds.%s" % [q.since, "  Nobody has ever been quicker." if record else "  The record is %.1f." % old.best], 5.0); if quick and not old.done: _done("in_and_out", h, q.since)


func _done(id: String, h: Human, best := 0.0) -> void:
	var m: Dictionary = Data.missions[id]; Save.state.missions[id] = { "done": true, "count": int(m.count), "best": best }; Save.touch(); Fx.confetti(world, h.global_position + Vector3.UP * 2.0); main.ui.tell(h.player, m.done, 5.0); main.give(m.reward, h); if main.house: main.house.deliver(id)


func _process(dt: float) -> void:
	_grumble -= dt; if _grumble < 0.0: _grumble = randf_range(7.0, 16.0); Sfx.play("gurgle", AT + Vector3(randf_range(-20, 20), 3, randf_range(-8, 8)), -8.0, randf_range(0.8, 1.15))
	_beat += dt; if _beat > 2.1: _beat = 0.0; Sfx.play("heart", AT + Vector3(0, 4, 0), -11.0)
	for m in _looks: m.set_shader_parameter("beat", _beat); m.set_shader_parameter("lake", risen())
	_froth = move_toward(_froth, fizz, dt * 1.3); _juice.position.y = risen(); (_juice.material_override as ShaderMaterial).set_shader_parameter("fizz", _froth); for l in _lake_lights: l.position.y = risen() + 1.6; l.light_energy = 0.9 + 0.7 * _froth
	var t := world.terrain.clock; _day.light_energy = 4.5 + 4.5 * smoothstep(0.2, 0.9, sin(t * 0.31) * 0.6 + sin(t * 0.13 + 1.0) * 0.5) + 11.0 * smoothstep(1.0, 1.7, burping)
	_light_them(); if Engine.get_process_frames() % 6 == 0: for h: Human in players(): _show_state(h)


## One can hardly be seen in here without it. It comes from beside the camera, and nobody notices it.
func _light_them() -> void:
	for h: Human in Human.all:
		var on := deep.inside(h); if not on and not _torch.has(h.player): continue
		if not _torch.has(h.player): var n := OmniLight3D.new(); n.omni_range = 7.5; n.omni_attenuation = 0.9; n.light_color = Color(1.0, 0.90, 0.84); n.light_energy = 1.0; n.light_specular = 0.12; n.light_volumetric_fog_energy = 0.0; add_child(n); _torch[h.player] = n
		var l: OmniLight3D = _torch[h.player]; l.visible = on; if on: var o := h.mouth(); var back := h.camera.cam.global_position - o; l.global_position = o + Vector3.UP * 1.3 + back.limit_length(2.4) + back.cross(Vector3.UP).limit_length(1.2)


## There is another way out. We do not talk about it.
class Back extends StaticBody3D:
	const WIDE := 2.3
	var belly: Belly
	var _door: MeshInstance3D
	var _say: Label3D
	var _said := 0.0
	var _shy := 0.0
	var _r := 0
	func _ready() -> void:
		collision_layer = 8; collision_mask = 0; var space := get_world_3d().direct_space_state; var from := AT + Vector3(-18, 4.6, 0.5); var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(-24, 0, 0), SKIN)); global_position = (hit.position if not hit.is_empty() else AT + Vector3(-31, 4.6, 0.5)) + Vector3(0.05, 0, 0)
		var s := SphereShape3D.new(); s.radius = 1.5; var c := CollisionShape3D.new(); c.shape = s; add_child(c); add_to_group("usable"); _door = MeshInstance3D.new(); _door.mesh = _shape(); var m := belly._coat(preload("res://shaders/belly_skin.gdshader")); m.set_shader_parameter("breath", 0.0); m.set_shader_parameter("size", 0.5); for k: String in ["low", "middle", "high"]: m.set_shader_parameter(k, Color(1.0, 0.56, 0.52))
		_door.material_override = m; _door.rotation = Vector3(0, PI / 2.0, 0); add_child(_door); var l := OmniLight3D.new(); l.position = Vector3(3.4, 2.2, 2.6); l.omni_range = 7.5; l.light_energy = 2.2; l.light_color = Color(1.0, 0.80, 0.66); l.light_volumetric_fog_energy = 0.0; add_child(l)
		var at := global_position + Vector3(4.6, 0, 3.1); var floor_ := belly._down(at, 1.0); var n := Node3D.new(); add_child(n); n.global_transform = Transform3D(Basis(Vector3.UP, PI / 2.0 - 0.25) * Basis(Vector3.BACK, 0.07), floor_.position if not floor_.is_empty() else at + Vector3.DOWN * 3.6)
		for x: float in [-0.85, 0.85]: var leg := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.10, 1.9, 0.07); leg.mesh = b; leg.position = Vector3(x, 0.85, -0.05); leg.material_override = belly.wreck._wood(null); n.add_child(leg)
		var w := MeshInstance3D.new(); var plank := BoxMesh.new(); plank.size = Vector3(2.5, 0.66, 0.06); w.mesh = plank; w.material_override = belly.wreck._wood(null); w.position = Vector3(0, 1.55, 0); n.add_child(w); var t := Label3D.new(); t.font = load("res://assets/ui/fredoka.woff2"); t.text = "NOT THIS WAY.\nTrust me.   Capt. Crumb"; t.font_size = 72; t.pixel_size = 0.0025; t.outline_size = 0; t.modulate = Color(0.98, 0.94, 0.82); t.double_sided = false; t.position = Vector3(0, 1.55, 0.06); n.add_child(t); _say = Beast.label(); _say.pixel_size *= 2.0; add_child(_say)
	## A purse that somebody has pulled the string of.
	static func _shape() -> ArrayMesh:
		const RINGS := 30; const ROUND := 144; var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in RINGS + 1:
			for j in ROUND + 1:
				var k := float(i) / RINGS; var a := TAU * j / ROUND; var fold := 0.5 + 0.5 * cos(a * 14.0 + 0.7 * sin(a * 3.0)); var up := 0.78 * pow(sin(PI * pow(k, 0.62)), 1.2) - 0.55 * (1.0 - smoothstep(0.0, 0.22, k)); up += (fold - 0.5) * 0.34 * smoothstep(0.02, 0.25, k) * smoothstep(1.0, 0.55, k); var r := WIDE * k * (1.0 + 0.05 * cos(a * 14.0) * smoothstep(0.5, 1.0, k))
				t.set_color(Color(0.0, clampf(0.25 + 0.75 * fold * smoothstep(0.02, 0.35, k) + 0.4 * smoothstep(0.6, 1.0, k), 0.05, 1.0), 0.4)); t.set_uv(Vector2(a, k)); t.set_smooth_group(0); t.add_vertex(Vector3(cos(a) * r, sin(a) * r * 1.08, up - 0.10))
		for i in RINGS: for j in ROUND: var q := i * (ROUND + 1) + j; for v in [q, q + 1, q + ROUND + 1, q + 1, q + ROUND + 2, q + ROUND + 1]: t.add_index(v)
		t.generate_normals(true); return t.commit()
	func lick_point(_f: Vector3) -> Vector3: return global_position + Vector3(0.4, 0, 0)
	func lick_weight() -> float: return -0.5
	func licked(_h: Human) -> bool: _no(); return false
	func can_use(h: Human) -> bool: return h.state in [Human.WALK, Human.SWIM] and h.global_position.distance_to(global_position) < 5.2
	func use_text() -> String: return "Knock"
	func use(_h: Human) -> void: _no()
	func _no() -> void: var a: Array = belly.words.back; _say.text = a[_r % a.size()]; _r += 1; _said = 2.6; _shy = 1.0; Sfx.play("queasy", global_position, -2.0); belly.wreck.bump(0.5)
	func _process(dt: float) -> void: _said = maxf(_said - dt, 0.0); _shy = maxf(_shy - dt * 0.8, 0.0); _say.modulate.a = minf(_said * 3.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _say.position = Vector3(2.0, 1.2, 0); var t := belly.world.terrain.clock; var k := 1.0 + 0.02 * sin(t * 0.9) - 0.22 * _shy; _door.scale = Vector3(k, k, 1.0 + 0.5 * _shy)


## Hangs down where the throat begins. Everybody has one. This one is three metres long.
class Dangly extends StaticBody3D:
	const LONG := 4.45
	const THICK := 1.7
	var belly: Belly
	var _g: MeshInstance3D
	var _a := Vector2.ZERO
	var _v := Vector2.ZERO
	var _say: Label3D
	var _said := 0.0
	var _look: ShaderMaterial
	func _ready() -> void:
		collision_layer = 8; collision_mask = 0; var s := SphereShape3D.new(); s.radius = 0.95; var c := CollisionShape3D.new(); c.shape = s; c.position.y = -LONG; add_child(c); _g = MeshInstance3D.new(); _g.mesh = Packs.mesh("belly", "dangly"); var m := belly._coat(preload("res://shaders/belly_skin.gdshader")); m.set_shader_parameter("breath", 0.0); m.set_shader_parameter("size", 0.8); m.set_shader_parameter("low", Color(1.0, 0.46, 0.42)); m.set_shader_parameter("middle", Color(1.0, 0.40, 0.40)); m.set_shader_parameter("high", Color(0.90, 0.32, 0.38)); _g.scale = Vector3.ONE * THICK; _g.material_override = m; _look = m; _g.layers = OWN | HIS; add_child(_g)
		var l := OmniLight3D.new(); l.position = Vector3(-3.6, -LONG + 0.4, 2.4); l.omni_range = 9.0; l.light_energy = 4.5; l.light_color = Color(1.0, 0.80, 0.72); l.light_cull_mask = HIS; l.light_volumetric_fog_energy = 0.0; add_child(l); add_to_group("usable")
		_say = Beast.label(); _say.pixel_size *= 3.0; _say.visibility_range_end = 60.0; add_child(_say)
	func lick_point(_f: Vector3) -> Vector3: return global_transform * Vector3(0, -LONG, 0)
	func lick_weight() -> float: return 0.7
	func licked(h: Human) -> bool: belly.tickle(h); return false
	func can_use(h: Human) -> bool: return h.state in [Human.WALK, Human.SWIM] and h.global_position.distance_to(lick_point(Vector3.ZERO)) < 3.2
	func use_text() -> String: return "Tickle"
	func use(h: Human) -> void: belly.tickle(h)
	func push(v: Vector2) -> void: _v += v
	func still() -> void: _a = Vector2.ZERO; _v = Vector2.ZERO; _said = 0.0
	func say(t: String) -> void: _say.text = t; _said = 1.8
	func _physics_process(dt: float) -> void: _v += (-_a * 16.0 - _v * 1.1) * dt; _a += _v * dt; rotation = Vector3(clampf(_a.x, -1.2, 1.2), 0, clampf(_a.y, -1.2, 1.2) + 0.05 * sin(belly.world.terrain.clock * 1.1))
	func _process(dt: float) -> void: _look.set_shader_parameter("lit", 0.10 if belly.fed < NEED else 0.30 + 0.22 * sin(belly.world.terrain.clock * 6)); _said = maxf(_said - dt, 0.0); _say.modulate.a = minf(_said * 3.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _say.position = Vector3(-1.8, -LONG - 1.6, 0)
