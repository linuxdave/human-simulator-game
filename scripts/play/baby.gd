class_name Baby extends StaticBody3D
## A very small one, only as long as a rowing boat. He sits in a pool at the back and waits with his mouth open. He has never had anything he liked.

const PUPPET := preload("res://expansions/ocean/scenes/enormouth.tscn")
const SIZE := 0.10				# against the big one
const POOL := Vector3(-19.2, 0.0, -21.6)
const BEG := 0.62				# how far up he holds his nose
const REACH := 2.0
const ID := "feeding_time"
var belly: Belly
var body: Node3D
var tried := []					# what he has had so far
var _in: Prop					# what is in him now
var _by: Human
var _t := -1.0					# seconds since he shut his mouth
var _yaw := 0.9
var _jaw := 0.0
var _say: Label3D
var _said := 0.0
var _nom := 2.0
var _to := Vector2.ZERO


static func make(size: float) -> Node3D:
	var c := PUPPET.instantiate(); c.scale = Vector3.ONE * size; c.lure_fold = 0.0; c.wet = 0.6; c.ready.connect(func() -> void: c.light.omni_range = 5.0; c.light.omni_attenuation = 1.6; for m: MeshInstance3D in c.meshes(): m.extra_cull_margin = 0.3; m.lod_bias = 0.7; m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC)
	return c


func setup(b: Belly) -> void:
	belly = b; collision_layer = 8; collision_mask = 0; position = POOL; var s := SphereShape3D.new(); s.radius = 0.5; var c := CollisionShape3D.new(); c.shape = s; add_child(c); body = make(SIZE); body.basis = (Basis(Vector3.RIGHT, -BEG) * Basis(Vector3.UP, PI)).scaled(Vector3.ONE * SIZE); body.position = Vector3(0, 0.14, -0.45); add_child(body); _say = Beast.label(); add_child(_say); add_to_group("usable"); var l := OmniLight3D.new(); l.position = Vector3(1.1, 2.4, 2.4); l.omni_range = 6.0; l.light_energy = 3.0; l.light_color = Color(1.0, 0.86, 0.72); l.light_volumetric_fog_energy = 0.0; add_child(l)
	if Save.state.missions.get(ID, {}).get("done", false) or Save.state.pets.has("nibble"): _gone()


func _gone() -> void: visible = false; collision_layer = 0; process_mode = Node.PROCESS_MODE_DISABLED
func here() -> bool: return process_mode != Node.PROCESS_MODE_DISABLED
func mouth() -> Vector3: return body.anchor("tongue_tip") if here() else global_position
func lick_point(_f: Vector3) -> Vector3: return global_position + Vector3.UP * 0.45
func lick_weight() -> float: return -0.2
func licked(h: Human) -> bool: say(_word("pat")); Fx.hearts(belly.world, h.tongue.tip); return false
func can_use(h: Human) -> bool: return here() and h.state in [Human.WALK, Human.SWIM] and h.global_position.distance_to(global_position) < 2.3
func use_text() -> String: return "Pat the small one"
func use(_h: Human) -> void: say(_word("pat")); Fx.hearts(belly.world, global_position + Vector3.UP * 0.7)
func say(t: String, secs := 2.2) -> void: _say.text = t; _said = secs
func _word(k: String) -> String: var a: Array = belly.words[k]; return a[randi() % a.size()]


func _physics_process(dt: float) -> void:
	var up := belly.risen(); var h := Human.near(global_position); var to := h.global_position - global_position; var far := to.length(); var seen := belly.holds(h.global_position) and far < 16.0; if seen: _yaw = lerp_angle(_yaw, atan2(to.x, to.z), 1.0 - exp(-dt * 2.5))
	var by := (Vector2(h.global_position.x, h.global_position.z) - Vector2(POOL.x, POOL.z)).limit_length(2.7) if seen else Vector2.ZERO; _to = _to.lerp(by, 1.0 - exp(-dt * 0.9)); position = Vector3(POOL.x + _to.x, up + 0.05 * sin(belly.world.terrain.clock * 1.6), POOL.z + _to.y)		# as near as the pool lets him
	rotation.y = _yaw; _nom -= dt; if _nom < 0.0 and _t < 0.0 and far < 11.0 and belly.holds(h.global_position): _nom = randf_range(4.0, 8.0); say(_word("hungry")); Sfx.play("nom", global_position, 0.0, randf_range(0.92, 1.1))
	if _t >= 0.0: _digest(dt); return
	if far > 14.0: return
	for p: Node in belly.world.props.get_children():
		if p is Prop and p.visible and not p.freeze and p.mass < 60.0 and p.global_position.distance_to(mouth()) < REACH: _swallow(p); return


## In it goes, whatever it is.
func _swallow(p: Prop) -> void:
	_by = Human.near(p.global_position); for h in Human.all: if h.tongue.holding() == p: _by = h; h.tongue.let_go()
	_in = p; _t = 0.0; p.visible = false; p.freeze = true; p.set_meta("eaten", true); Fx.splash(belly.world, mouth()); Sfx.play("gulp_small", global_position); if not Save.state.missions.has(ID): Save.state.missions[ID] = { "done": false, "count": 0, "best": 0.0 }


## A bulge goes down, he thinks about it, and it comes up again. Nothing is ever lost in there.
func _digest(dt: float) -> void:
	var was := _t; _t += dt
	if was < 1.7 and _t >= 1.7: say(_word("yuck"), 2.4)
	if was < 2.3 and _t >= 2.3 and is_instance_valid(_in):
		var way := (_by.global_position + Vector3.UP - mouth()) if is_instance_valid(_by) and belly.holds(_by.global_position) else Vector3(1, 0, 1); way.y = 0.0; _in.remove_meta("eaten"); _in.global_position = mouth() + way.normalized() * (REACH + 0.35) + Vector3.UP * 0.3; _in.visible = true; _in.freeze = false; _in.sleeping = false; _in._held = false; _in.linear_velocity = way.normalized() * 5.0 + Vector3.UP * 5.0; _in.reset_physics_interpolation(); Sfx.play("burp_small", global_position); Fx.splash(belly.world, mouth())
		var what := _in.uid if _in.uid != "" else String(_in.name); if not tried.has(what): tried.append(what); belly._idle = 0.0
		var all: int = Data.missions[ID].count; Save.state.missions[ID] = { "done": false, "count": mini(tried.size(), all), "best": 0.0 }; Save.touch(); _in = null; if is_instance_valid(_by): belly.main.ui.tell(_by.player, "%s   %s" % [Data.missions[ID].name, "● ".repeat(mini(tried.size(), all)) + "○ ".repeat(maxi(all - tried.size(), 0))])
		if tried.size() >= all: _join()
	if _t > 3.6: _t = -1.0


## Three different things, and none of them any good. But somebody has been kind to him.
func _join() -> void:
	var who := _by if is_instance_valid(_by) else belly.main.human; var at := global_position; _gone(); if not Save.state.pets.has("nibble"): belly.main._bring("nibble", at, _yaw); belly.main.pets.nibble.human = who; belly.main.pets.nibble.follow(true); belly.main._joined("nibble")
	belly._done(ID, who)


## Things go back to where they were, if everybody has left in the middle of a meal.
func let_go() -> void:
	if is_instance_valid(_in): _in.remove_meta("eaten"); _in.visible = true; _in = null
	_t = -1.0


func _process(dt: float) -> void:
	_said = maxf(_said - dt, 0.0); _say.modulate.a = minf(_said * 3.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _say.position = Vector3(0, 2.2, 0.8); var h := Human.near(global_position); var near := h.global_position.distance_to(global_position) < 11.0; var t := belly.world.terrain.clock
	var open := (0.62 + 0.10 * sin(t * 3.0)) if near and _t < 0.0 else 0.10; if _t >= 0.0: open = 0.0 if _t < 2.15 else 0.8 if _t < 2.7 else 0.1
	_jaw = lerpf(_jaw, open, 1.0 - exp(-dt * (16.0 if _t >= 0.0 else 5.0))); body.jaw = _jaw; body.tongue = 12.0 * _jaw; body.tongue_curl = 20.0 * _jaw * sin(t * 6.0); body.gaze = h.mouth(); body.gaze_weight = 1.0 if near else 0.0; body.brow = Vector2.ONE * (0.7 if _t < 1.7 else -0.6); body.pupil = 1.3
	body.gulp_at = lerpf(0.10, 0.62, clampf((_t - 0.2) / 1.2, 0.0, 1.0)); body.gulp_size = 1.7 * sin(PI * clampf((_t - 0.2) / 1.2, 0.0, 1.0)) if _t >= 0.0 else 0.0; body.queasy = smoothstep(1.4, 2.0, _t) * smoothstep(3.6, 2.8, _t) if _t >= 0.0 else 0.0; body.cheeks = smoothstep(1.6, 2.1, _t) * (1.0 if _t < 2.3 else 0.0) if _t >= 0.0 else 0.0
	body.lantern = 0.20; body.flippers = 20.0 + 25.0 * sin(t * 4.0) * (1.0 if near else 0.3); body.tail_lift = 10.0 * sin(t * 2.0); body.swim = 0.5; body.pose(dt)
