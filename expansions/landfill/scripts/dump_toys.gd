class_name DumpToys extends Node3D
## Whatever at the dump does something when somebody comes along: the golden plungers, the skips that want sorting, the loos, the valves, the throne on the summit, the King, the shower and the scale.

# where each of the seven stands is works.plan.at.stand, in this order
const PLUNGERS := ["gate", "belt", "tank", "raft", "eggs", "smelly", "cars"]
const FOUND := { "gate": "Easy one.", "belt": "Above the belt. You smell faintly of cardboard.", "tank": "In the middle of the peas!", "raft": "On a raft, on a pond, in a dump.", "eggs": "On top of the eggs. Do not look down.", "smelly": "Up the hill that nobody goes up.", "cars": "Three cars up. Free parking." }
const SKIPS := { "skip_blue": "paper", "skip_green": "glass", "skip_yellow": "tins", "skip_red": "rest" }
const YES := { "paper": "Paper! Correct.", "glass": "Glass! Clink.", "tins": "Tins! Clonk.", "rest": "The rest! Nobody else wants it." }
const WITHIN := ["Occupied!", "Just a minute. Or an hour.", "Is there any paper out there?", "Do not breathe in.", "I am reading!", "Somebody is having a good day.", "Knock knock. Who is there? Pong."]
const KING := ["I am the King. I am number one. I mean, number two.", "Kneel. Not there. I have not been swept.", "Every great poop was once a small poop.", "They built all this for ME.", "Bounce on me. It is allowed. It is Tuesday.", "I was a banana once. And some peas. Those were the days."]
const TOOTS := ["That was one of the spare ones.", "Can you read? Good. Neither can the bag.", "Thirty-nine thousand nine hundred to go.", "Higher! It smells better up there."]
const BURPS := ["Excuse me!", "Better out than in.", "That one had been waiting.", "It was not me. It was the town.", "Pardon!"]
const T := 4.8						# seconds in the air, off the throne
const PUMPED := 2.5				# and out of the pump house
const FALL := 10.0
var main: Main
var works: DumpWorks
var loose: DumpLoose
var jobs: DumpJobs
var boards: DumpBoards
var whiff: DumpWhiff
var _gold := {}						# plunger -> [Node3D, lamp 1, lamp 2]
var _loos: Array[Dictionary] = []
var _wheels: Array[Dictionary] = []
var _flying := {}					# Human -> {t, from, v, long}
var _pump: Area3D
var _shower := 0.0
var _rain: GPUParticles3D
var _on_scale: Area3D
var _in_skip: Array[Dictionary] = []
var _wait := 0.0
var _said := 0
var _holes: Array[Dictionary] = []			# {lid, home, t, next, spin}
var _burped := 0
var _toots := 0
var _quiet := 0.0
var _bad := {}


func setup(m: Main, w: DumpWorks, l: DumpLoose, j: DumpJobs, b: DumpBoards, s: DumpWhiff) -> void:
	main = m; works = w; loose = l; jobs = j; boards = b; whiff = s; _stands(); _skips(); _privies(); _valves(); _seat(); _express(); _pumps(); _royalty(); _gas(); _manholes(); _rinse(); _weigh()
	for job: String in boards.jobs: var g: Node3D = boards.jobs[job]; var t := DumpThing.make(self, "Board_" + job, Vector3(g.global_position.x, main.world.terrain.height_at(g.global_position.x, g.global_position.z) + 1.0, g.global_position.z)); t.usable(func(h: Human) -> String: return ("Where to?  %d of %d" if jobs.doing(h.player) == job else "Go on: %d of %d" if jobs.count(h.player, job) else "Start: " + DumpJobs.TITLE[job]) % ([jobs.count(h.player, job), DumpJobs.NEED[job]] if jobs.count(h.player, job) or jobs.doing(h.player) == job else []), func(h: Human) -> void: jobs.start(h, job), 3.0)
	jobs.where = { "feed": func(_who: int) -> Variant: return works.spot("hopper").origin, "sort": func(_who: int) -> Variant: return Vector3(-362.6, 3.3, -180.0), "plunge": _next_plunger }
	jobs.changed.connect(_show_found); _show_found()


# ---- seven golden plungers --------------------------------------------------------------------------------------------------
func _stands() -> void:
	for i in PLUNGERS.size():
		var id: String = PLUNGERS[i]; var t := works.spot("stand", i); var top := Node3D.new(); top.name = "Plunger_" + id; top.transform = t * Transform3D(Basis(), Vector3(0, 0.70, 0)); add_child(top); var g := works.picture("plunger_gold", 140.0); g.scale = Vector3.ONE * 1.25; top.add_child(g); var lamps := []
		for x: float in [-0.12, 0.12]: var b := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.05; s.height = 0.10; s.radial_segments = 14; s.rings = 7; b.mesh = s; b.position = t * Vector3(x, 0.36, sqrt(0.262 * 0.262 - x * x) + 0.012); b.visibility_range_end = 60.0; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(b); lamps.append(b)
		_gold[id] = [top, lamps[0], lamps[1]]; var a := Area3D.new(); a.collision_layer = 0; a.collision_mask = 2; a.monitorable = false; a.position = t.origin + Vector3.UP * 0.8; var c := CollisionShape3D.new(); c.shape = DumpMuncher._ball(1.25); a.add_child(c); add_child(a); a.body_entered.connect(func(b: Node3D) -> void: if b is Human: found(b, id))
		var lick := DumpThing.make(self, "Gold_" + id, t.origin + Vector3.UP * 1.25, DumpMuncher._ball(0.4)); lick.on_lick = func(h: Human) -> void: found(h, id)


func found(h: Human, id: String) -> void:
	if not main.playing or h.state not in [Human.WALK, Human.FLOP, Human.SWIM] or jobs.has(h.player, id): return
	var g: Node3D = _gold[id][0]; var t := create_tween(); t.tween_property(g, "rotation:y", g.rotation.y + TAU * 2.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); Sfx.play("dump_ding", g.global_position, 0.0); Sfx.play("pop", g.global_position, -4.0, 0.7); Fx.burst(main.world, g.global_position + Vector3.UP * 0.8, 26, 1.0, Vector2(0.07, 0.07), 3.4, 55.0, [Color(1.0, 0.78, 0.20), Color(1.0, 0.93, 0.55), Color(0.92, 0.60, 0.10)], -7.0, true)
	if not jobs.add(h, "plunge", 1, id): jobs.tell(h, "A golden plunger! %s  %d of %d." % [FOUND[id], jobs.count(h.player, "plunge"), DumpJobs.NEED.plunge], 3.6)


func _show_found() -> void:
	for id: String in _gold:
		for who in 2:
			var on := jobs.has(who, id); var b: MeshInstance3D = _gold[id][1 + who]; var m := StandardMaterial3D.new(); var c := DumpJobs.ONE if who == 0 else DumpJobs.TWO; m.albedo_color = c * 0.9 if on else Color(0.10, 0.11, 0.12); m.roughness = 0.25; if on: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 1.4
			b.material_override = m


## The nearest one that this player has not been to.
func _next_plunger(who: int) -> Variant:
	var h := _human(who); var best: Variant = null; var far := INF
	for i in PLUNGERS.size(): var o := works.spot("stand", i).origin; var d := h.global_position.distance_to(o) if h else 0.0; if not jobs.has(who, PLUNGERS[i]) and d < far: far = d; best = o
	return best
func _human(who: int) -> Human:
	for h in Human.all: if h.player == who: return h
	return null


# ---- the four skips -----------------------------------------------------------------------------------------------------------
func _skips() -> void:
	for k: String in SKIPS:
		var t := works.spot(k); var a := Area3D.new(); a.name = "In_" + k; a.collision_layer = 0; a.collision_mask = 2 | 4; a.monitorable = false; a.transform = t * Transform3D(Basis(), Vector3(0, 0.72, 0)); var s := BoxShape3D.new(); s.size = Vector3(2.2, 1.0, 5.4); var c := CollisionShape3D.new(); c.shape = s; a.add_child(c); add_child(a); var q := { "takes": SKIPS[k], "at": t, "in": [] as Array[Node3D] }; _in_skip.append(q); loose.targets.append(t * Vector3(0, 1.3, 0.7))
		a.body_entered.connect(func(b: Node3D) -> void: q["in"].append(b)); a.body_exited.connect(func(b: Node3D) -> void: q["in"].erase(b))


func _sorting(dt: float) -> void:
	for q in _in_skip:
		for b: Node3D in (q["in"] as Array).duplicate():
			if not is_instance_valid(b): q["in"].erase(b); continue
			if not b is Prop or b.freeze or b._held: continue
			var p: Prop = b; var what := DumpLoose.sort(p)
			if p.linear_velocity.y < -3.0 and p.global_position.y > (q.at as Transform3D).origin.y + 0.7: continue		# let it land first
			if what == "" and not DumpLoose.poop(p): continue
			_bad[p] = float(_bad.get(p, 0.0)) + dt; if _bad[p] < 0.12: continue
			_bad.erase(p); q["in"].erase(p); if what == q.takes: _right(p, q)
			else: _wrong(p, q)


func _right(p: Prop, q: Dictionary) -> void:
	var h := loose.thrower(p); var o := p.global_position; loose.swallow(p, o + Vector3.DOWN * 0.3); Sfx.play("dump_ding", o, -2.0); Sfx.play("dump_clank", o, -8.0, 1.3 if q.takes in ["glass", "tins"] else 0.8); Fx.burst(main.world, o + Vector3.UP * 0.4, 22, 0.9, Vector2(0.09, 0.06), 4.2, 34.0, [Color(1, 0.85, 0.2), Color(0.25, 0.75, 0.3), Color(0.2, 0.5, 0.95), Color(1, 1, 1)], -9.0)
	if h and not jobs.add(h, "sort"): jobs.tell(h, "%s  %d of %d." % [YES[q.takes], jobs.count(h.player, "sort"), DumpJobs.NEED.sort], 2.6)
	var back := get_tree().create_timer(9.0); back.timeout.connect(func() -> void: if is_inside_tree() and loose.out(p): loose.appear(p, p.home.origin + Vector3.UP * 1.2, Vector3.ZERO, Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))); Sfx.play("pop", p.home.origin, -9.0, 0.8))


func _wrong(p: Prop, q: Dictionary) -> void:
	loose.free_from_tongues(p); var out := (q.at as Transform3D).basis * Vector3(randf_range(-0.6, 0.6), 0, 1); p.sleeping = false; p.linear_velocity = Vector3(out.x * 1.5, 8.6, 6.2); p.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7)); Sfx.play("dump_raspberry", p.global_position, -4.0, randf_range(0.95, 1.2)); var h := loose.thrower(p)
	if h and h.global_position.distance_to(p.global_position) < 20.0: jobs.tell(h, "Pfft! That is not %s." % { "paper": "paper", "glass": "glass", "tins": "a tin", "rest": "for this one" }[q.takes] if not DumpLoose.poop(p) else "Pfft! Not in here! Next door, to the Muncher!", 2.6)


# ---- the loos -----------------------------------------------------------------------------------------------------------------
func _privies() -> void:
	for i in works.plan.at.loo.size():
		var t := works.spot("loo", i); var hinge := Node3D.new(); hinge.transform = t * Transform3D(Basis(), Vector3(-0.44, 0.18, 0.555)); hinge.add_child(works.picture("loo_door", 110.0)); add_child(hinge); var door := StaticBody3D.new(); door.collision_layer = 1; door.collision_mask = 0; var s := BoxShape3D.new(); s.size = Vector3(0.9, 2.0, 0.08); var c := CollisionShape3D.new(); c.shape = s; c.position = Vector3(0, 1.18, 0.555); door.add_child(c); door.transform = t; add_child(door)
		var q := { "at": t, "hinge": hinge, "door": door, "busy": false, "open": 0.0, "n": i, "body": works.get_children().filter(func(g: Node) -> bool: return g is MeshInstance3D and g.get_meta("asset", "") == "loo")[i] }; _loos.append(q)
		var th := DumpThing.make(self, "Loo%d" % i, t * Vector3(0, 1.2, 0.72), DumpMuncher._ball(0.45)).usable(func(_h: Human) -> String: return "" if q.busy or q.open > 0.0 else "Knock", func(h: Human) -> void: knock(h, i), 1.9); th.on_lick = func(h: Human) -> void: knock(h, i)


func knock(h: Human, i: int) -> void:
	var q := _loos[i]; if q.busy or q.open > 0.0: return
	q.busy = true; var t: Transform3D = q.at; var o := t.origin + Vector3.UP; Sfx.play("dump_clank", o, -14.0, 1.7); await _pause(0.35); jobs.tell(h, WITHIN[_said % WITHIN.size()], 2.6); _said += 1; await _pause(0.9)
	Sfx.play("dump_toot_long" if randf() < 0.5 else "dump_toot", o, 0.0, randf_range(0.75, 1.15)); _shake(q.body, 1.0); await _pause(0.9); Sfx.play("dump_toot", o, -2.0, randf_range(1.1, 1.4)); _shake(q.body, 0.7); await _pause(0.6); Sfx.play("dump_flush", o, -3.0, 1.1); _shake(q.body, 0.45); await _pause(1.3); if not is_inside_tree(): return
	var p := loose.spare(false); if p: loose.appear(p, t * Vector3(0, 0.62, -1.35), t.basis * Vector3(randf_range(-0.7, 0.7), 3.6, -4.6), Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))); Sfx.play("plop", o, 0.0, 0.9); DumpGoo.burst(main.world, t * Vector3(0, 0.5, -1.2), 20, 0.8, 0.08, 3.0, 60.0, "brown", -10.0)
	await _pause(0.7); if not is_inside_tree(): return
	Sfx.play("dump_squeak", o, -4.0); q.open = 7.0; (q.door as StaticBody3D).collision_layer = 0; var w := create_tween(); w.tween_property(q.hinge, "rotation:y", (t.basis.get_euler().y) - 1.95, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); jobs.tell(h, "Nobody. There was never anybody.", 2.8); q.busy = false


func _pause(s: float) -> Signal: return get_tree().create_timer(s).timeout
func _shake(g: Node3D, k: float) -> void:
	var b := g.basis; var t := create_tween()
	for i in 6: t.tween_property(g, "basis", b * Basis(Vector3.BACK, (0.045 if i % 2 else -0.045) * k) * Basis(Vector3.RIGHT, (0.02 if i % 3 else -0.03) * k), 0.055)
	t.tween_property(g, "basis", b, 0.09)


func _doors(dt: float) -> void:
	for q in _loos:
		if q.open <= 0.0: continue
		q.open = float(q.open) - dt; if q.open > 0.0: continue
		if Human.all.any(func(h: Human) -> bool: return Vector2(h.global_position.x - q.at.origin.x, h.global_position.z - q.at.origin.z).length() < 1.5): q.open = 0.8; continue		# not while somebody is in the way
		q.open = 0.0; (q.door as StaticBody3D).collision_layer = 1; var w := create_tween(); w.tween_property(q.hinge, "rotation:y", (q.at as Transform3D).basis.get_euler().y, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); Sfx.play("dump_squeak", q.at.origin, -10.0, 0.85)


# ---- three valves, three notes ----------------------------------------------------------------------------------------------
func _valves() -> void:
	for i in works.plan.at.wheel.size():
		var t := works.spot("wheel", i); var g := works.picture("wheel", 90.0); var turn := Node3D.new(); turn.transform = t; turn.add_child(g); g.basis = Basis(Vector3.RIGHT, -PI / 2.0); add_child(turn); var q := { "node": turn, "busy": 0.0, "note": [0.84, 1.0, 1.26][i % 3] as float, "at": t.origin }; _wheels.append(q)
		var th := DumpThing.make(self, "Valve%d" % i, t.origin, DumpMuncher._ball(0.42)).usable(func(_h: Human) -> String: return "Turn the wheel" if q.busy <= 0.0 else "", func(_h: Human) -> void: turn_valve(i), 2.1); th.on_lick = func(_h: Human) -> void: turn_valve(i)


func turn_valve(i: int) -> void:
	var q := _wheels[i]; if q.busy > 0.0: return
	q.busy = 1.5; var g: Node3D = q.node; var t := create_tween(); t.tween_property(g, "rotation:y", g.rotation.y + TAU * 1.5, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); Sfx.play("dump_squeak", q.at, -8.0, 0.7); Sfx.play("dump_toot", q.at, 0.0, q.note); DumpGoo.burst(main.world, q.at + Vector3.UP * 0.15, 26, 1.0, 0.11, 5.0, 22.0, "green" if i == 1 else "brown", -9.0)


# ---- the throne on the summit, and the King ----------------------------------------------------------------------------------
func _seat() -> void: var t := works.spot("throne"); DumpThing.make(self, "Throne", t * Vector3(0, 1.3, 0.2)).usable(func(h: Human) -> String: return "" if _flying.has(h) else "Sit down, and flush", sit, 2.6)


## Down, gurgle, and out over the whole dump into the green pond.
func sit(h: Human) -> void:
	if _flying.has(h) or h.state != Human.WALK: return
	var t := works.spot("throne"); var p: Dictionary = main.landfill.plan.pond; var to := Vector3(p.at[0] + 8.5, p.top, p.at[1]); var from := t * Vector3(0, 1.42, 0.12); var v := (to - from) / T + Vector3.UP * (0.5 * FALL * T); h.tongue.stow(); h.aboard = null; h.velocity = Vector3.ZERO; h.heading = atan2(t.basis.z.x, t.basis.z.z); h.global_position = from; h.reset_physics_interpolation(); _flying[h] = { "t": -1.35, "from": from, "v": v, "long": T, "says": "Number two has landed." }; Sfx.play("dump_flush", from, 2.0, 0.95); jobs.tell(h, "Royal flush!", 3.0)


## The same thing the other way: up on to the way over the eggs, where the flume begins.
func _express() -> void: var t := works.spot("express"); DumpThing.make(self, "Express", t * Vector3(0, 1.35, 0.25)).usable(func(h: Human) -> String: return "" if _flying.has(h) else "Going up", lift, 2.4)


func lift(h: Human) -> void:
	if _flying.has(h) or h.state != Human.WALK: return
	var t := works.spot("express"); var to := works.spot("eggs") * Vector3(-0.2, 13.56, -6.0); var from := t * Vector3(0, 1.43, 0.12); var fall := sqrt(2.0 * 3.4 / FALL); var rise := sqrt(2.0 * (to.y - from.y + 3.4) / FALL); var long := fall + rise; var v := (to - from) / long + Vector3.UP * (0.5 * FALL * long)
	h.tongue.stow(); h.aboard = null; h.velocity = Vector3.ZERO; h.heading = atan2(t.basis.z.x, t.basis.z.z); h.global_position = from; h.reset_physics_interpolation(); _flying[h] = { "t": -1.1, "from": from, "v": v, "long": long, "says": "" }; Sfx.play("dump_flush", from, 1.0, 1.15); jobs.tell(h, "Going up!", 2.2)


func _fly(dt: float) -> void:
	for h: Variant in _flying.keys():
		if not is_instance_valid(h) or (h as Human).state not in [Human.WALK, Human.FLOP]: _flying.erase(h); continue
		var o: Human = h; var q: Dictionary = _flying[h]; var before: float = q.t; q.t = before + dt; var from: Vector3 = q.from; var v: Vector3 = q.v
		if q.t < 0.0: o.velocity = Vector3.ZERO; o.global_position = from + Vector3(0, 0.03 * sin(q.t * 60.0) * smoothstep(-0.9, 0.0, q.t), 0); continue
		if before < 0.0:
			o.flung(v); o.heading = atan2(v.x, v.z); Sfx.play("dump_toot_long", from, 3.0, 0.8); Sfx.play("splashdown", from, -4.0, 1.2); DumpGoo.burst(main.world, from, 80, 1.3, 0.14, 11.0, 24.0, "brown", -13.0); if o.camera: o.camera.shake(0.5)
		var s: float = q.t + dt; var aim := from + v * s + Vector3.DOWN * (0.5 * FALL * s * s); var go := (aim - o.global_position) / dt
		if q.t > q.long or (q.t > 0.4 and (o.is_on_floor() or go.length() > 75.0)): _flying.erase(h); _landed(o, q.says); continue
		o.velocity = go; o.air = 0.2


func _landed(o: Human, says: String) -> void:
	o.velocity = o.velocity.limit_length(16.0); if DumpGoo.now.holds(o.global_position): Sfx.play("splashdown", o.global_position, 2.0, 0.9); DumpGoo.splash(main.world, o.global_position + Vector3.UP * 0.3, 2.4)
	if DumpGoo.now.holds(o.global_position): whiff.add(o, 0.8, true); jobs.tell(o, says, 3.5)
func flying(h: Human) -> bool: return _flying.has(h)


## Whatever rides up on the screws gets to the pump house, and that pumps: in a high arc into the nearest tank of peas.
func _pumps() -> void:
	var a := Area3D.new(); a.name = "Pump"; a.collision_layer = 0; a.collision_mask = 2 | 4; a.monitorable = false; a.transform = works.spot("headworks") * Transform3D(Basis(), Vector3(0, 6.75, -8.72)); var s := BoxShape3D.new(); s.size = Vector3(6.9, 1.9, 0.75); var c := CollisionShape3D.new(); c.shape = s; a.add_child(c); add_child(a); _pump = a; a.body_entered.connect(pumped)


func pumped(b: Node3D) -> void:
	var from := b.global_position + Vector3.UP * 0.3; var tank := works.spot("clarifier", 1).origin; var to := Vector3(tank.x + randf_range(5.5, 8.5), DumpGoo.now.top(tank) if DumpGoo.now.holds(tank) else 4.05, tank.z + randf_range(-5.0, 1.0)); var v := (to - from) / PUMPED + Vector3.UP * (0.5 * FALL * PUMPED)
	if b is Human:
		var h: Human = b; if _flying.has(h) or h.state != Human.WALK or not main.playing: return
		h.tongue.stow(); h.aboard = null; _flying[h] = { "t": -0.55, "from": from, "v": v, "long": PUMPED, "says": "You have been pumped. Straight into the peas." }; jobs.tell(h, "Uh-oh. That is a pump.", 1.6)
	elif b is Prop and not b._held and not b.freeze:
		var g: float = ProjectSettings.get_setting("physics/3d/default_gravity"); b.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE; get_tree().create_timer(1.0).timeout.connect(func() -> void: if is_instance_valid(b): b.linear_damp_mode = RigidBody3D.DAMP_MODE_COMBINE); b.linear_velocity = (to - from) / PUMPED + Vector3.UP * (0.5 * g * PUMPED); b.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
	else: return
	Sfx.play("plop", from, 2.0, 0.6)
	if b is Prop: Sfx.play("dump_toot", from, -1.0, randf_range(0.8, 1.2)); DumpGoo.burst(main.world, from, 34, 1.0, 0.12, 6.0, 30.0, "brown", -13.0)


func _royalty() -> void:
	(works.bodies.king[0] as Node).set_meta("bounce", 1.0); var t := works.spot("king"); DumpThing.make(self, "King", t * Vector3(0, 1.2, 0)).usable(func(_h: Human) -> String: return "Talk to the King", func(h: Human) -> void: jobs.tell(h, KING[_said % KING.size()], 4.0); _said += 1; hop(1); Sfx.play("dump_toot", t.origin + Vector3.UP * 2.0, -3.0, 0.7), 3.9)


func hop(times: int) -> void:
	var g: Node3D = works.get_node("King"); var o := works.spot("king"); var t := create_tween()
	for i in times: t.tween_property(g, "transform", o * Transform3D(Basis().scaled(Vector3(1.10, 0.84, 1.10)), Vector3.ZERO), 0.12); t.tween_property(g, "transform", o * Transform3D(Basis().scaled(Vector3(0.94, 1.10, 0.94)), Vector3.UP * (0.55 if times > 1 else 0.18)), 0.20).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.tween_property(g, "transform", o, 0.20).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(g, "transform", o * Transform3D(Basis().scaled(Vector3(1.05, 0.93, 1.05)), Vector3.ZERO), 0.08); t.tween_property(g, "transform", o, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ---- the bag with the spare toots --------------------------------------------------------------------------------------------
func _gas() -> void: (works.bodies.gas_bag[0] as Node).set_meta("bounce", 1.0)


## Whoever comes down on it goes up again, and it says what one would expect.
func _bag(dt: float) -> void:
	_quiet = maxf(_quiet - dt, 0.0); var o := works.spot("gas_bag").origin
	for h: Human in Human.all:
		if h._bounce < 0.25 or _quiet > 0.0 or h.velocity.y < 6.0 or Vector2(h.global_position.x - o.x, h.global_position.z - o.z).length() > 7.2 or h.global_position.y > o.y + 6.5: continue
		_quiet = 0.3; _toots += 1; Sfx.play(["dump_toot", "dump_raspberry", "dump_toot_long"][_toots % 3], h.global_position, 1.0, randf_range(0.55, 0.85)); DumpGoo.burst(main.world, h.global_position + Vector3.UP * 0.1, 22, 1.1, 0.10, 3.6, 60.0, "green", -5.0); whiff.add(h, 0.06, true); if _toots % 5 == 1: jobs.tell(h, TOOTS[(_toots / 5) % TOOTS.size()], 3.0)
		var g: Node3D = works.get_node("GasBag"); var home := works.spot("gas_bag"); var t := create_tween(); t.tween_property(g, "transform", home * Transform3D(Basis().scaled(Vector3(1.05, 0.86, 1.05)), Vector3.ZERO), 0.07); t.tween_property(g, "transform", home, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ---- manholes in a bad mood -------------------------------------------------------------------------------------------------
func _manholes() -> void:
	for i in works.plan.at.manhole_lid.size(): var g := works.picture("manhole_lid"); g.transform = works.spot("manhole_lid", i); add_child(g); _holes.append({ "lid": g, "home": g.transform, "t": -1.0, "next": randf_range(3.0, 10.0), "spin": 0.0 })


## First the lid rattles, then it burps, and whoever stands there finds out how high.
func _burps(dt: float) -> void:
	for q in _holes:
		var home: Transform3D = q.home; var o := home.origin
		if q.t < 0.0:
			var near := INF; for h: Human in Human.all: near = minf(near, h.global_position.distance_to(o))
			if near > 48.0: continue
			q.next -= dt; if near < 0.85: q.next = minf(q.next, 0.35)
			if q.next <= 0.0: q.t = 0.0; q.spin = randf_range(-1.0, 1.0); Sfx.play("dump_clank", o, -9.0, 1.25)
			continue
		var was: float = q.t; q.t += dt; var t: float = q.t; var up := 0.0; var tip := 0.0
		if t < 0.9: up = absf(sin(t * 31.0)) * 0.07 * t; tip = sin(t * 23.0) * 0.10 * t
		elif t < 0.9 + 1.2: var f := t - 0.9; up = f * (4.0 - f / 0.3); tip = sin(f / 1.2 * TAU) * 0.3 * (1.0 if q.spin > 0.0 else -1.0)		# waist high, and never head over heels: turning over before the eyes of somebody close by, it flashed
		elif t < 2.6: tip = sin((t - 2.1) * 34.0) * 0.12 * (2.6 - t)
		else: q.t = -1.0; q.next = randf_range(7.0, 15.0)
		(q.lid as Node3D).transform = home * Transform3D(Basis(Vector3(1, 0, q.spin * 0.6).normalized(), tip), Vector3.UP * up)
		if was < 0.9 and t >= 0.9: _burp(o)
		if was < 2.1 and t >= 2.1: Sfx.play("dump_clank", o, -4.0, 0.9)


func _burp(o: Vector3) -> void:
	Sfx.play("dump_toot_long", o, 0.0, randf_range(0.5, 0.7)); DumpGoo.burst(main.world, o + Vector3.UP * 0.1, 40, 1.2, 0.13, 7.0, 26.0, "brown", -13.0); DumpGoo.burst(main.world, o + Vector3.UP * 0.1, 18, 1.4, 0.11, 5.0, 40.0, "green", -9.0)
	for h: Human in Human.all:
		var d := h.global_position - o; if Vector2(d.x, d.z).length() > 1.15 or d.y < -0.5 or d.y > 1.1 or h.state != Human.WALK or _flying.has(h) or not main.playing: continue
		h.flung(Vector3(h.velocity.x * 0.3 + randf_range(-1.2, 1.2), 13.2, h.velocity.z * 0.3 + randf_range(-1.2, 1.2))); whiff.add(h, 0.3, false); h.camera.shake(0.25); jobs.tell(h, BURPS[_burped % BURPS.size()], 2.6); _burped += 1
	var look := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = 1.1; look.shape = s; look.collision_mask = 4; look.transform.origin = o + Vector3.UP * 0.5
	for r in main.get_world_3d().direct_space_state.intersect_shape(look, 6): var b := r.collider as RigidBody3D; if b and not b.freeze: b.sleeping = false; b.linear_velocity += Vector3(randf_range(-1.5, 1.5), 9.5, randf_range(-1.5, 1.5)); b.angular_velocity += Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))


# ---- the shower ---------------------------------------------------------------------------------------------------------------
func _rinse() -> void:
	var t := works.spot("shower"); whiff.showers.append([t.origin, func() -> bool: return _shower > 0.0]); var p := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.direction = Vector3.DOWN; m.spread = 9.0; m.initial_velocity_min = 3.0; m.initial_velocity_max = 4.2; m.gravity = Vector3(0, -12, 0); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = 0.33; m.scale_min = 0.6; m.scale_max = 1.2; p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2(0.035, 0.16); var s := StandardMaterial3D.new(); s.albedo_color = Color(0.80, 0.93, 1.0, 0.75); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; s.roughness = 0.1; q.material = s; p.draw_pass_1 = q; p.amount = 160; p.lifetime = 0.55; p.emitting = false; p.position = t * Vector3(0, 2.72, 0); p.visibility_aabb = AABB(Vector3(-2, -3.5, -2), Vector3(4, 4, 4)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p); _rain = p
	var th := DumpThing.make(self, "Rinse", t * Vector3(0, 1.2, -0.85), DumpMuncher._ball(0.35)).usable(func(_h: Human) -> String: return "Rinse" if _shower <= 0.0 else "", rinse, 2.4); th.on_lick = rinse
func rinse(_h: Human = null) -> void:
	if _shower > 0.0: return
	_shower = 7.0; _rain.emitting = true; Sfx.play("dump_squeak", _rain.global_position, -7.0, 0.8); Sfx.play("dump_flush", _rain.global_position, -9.0, 1.5)


# ---- the scale: whatever drives or stands on it -----------------------------------------------------------------------------
func _weigh() -> void:
	var a := Area3D.new(); a.name = "Scale"; a.collision_layer = 0; a.collision_mask = 0xffff; a.monitorable = false; a.transform = works.spot("weigh") * Transform3D(Basis(), Vector3(0, 1.1, 0)); var s := BoxShape3D.new(); s.size = Vector3(3.9, 1.9, 13.0); var c := CollisionShape3D.new(); c.shape = s; a.add_child(c); add_child(a); _on_scale = a
func weight() -> int:
	var all := 0.0
	for b: Node3D in _on_scale.get_overlapping_bodies():
		if b is Human: all += Human.WEIGHT + (5.0 if whiff.of(b) > 0.3 else 0.0)
		elif b is RigidBody3D and not b.freeze: all += b.mass
		elif "driver" in b or b.get_script() and String(b.get_script().resource_path).contains("road_car"): all += 1240.0
		elif b is Pet: all += 9.0
	return roundi(all)


func _physics_process(dt: float) -> void:
	_sorting(dt); _doors(dt); _fly(dt); _bag(dt); _burps(dt); for q in _wheels: q.busy = maxf(float(q.busy) - dt, 0.0)
	if _shower > 0.0: _shower -= dt; if _shower <= 0.0: _rain.emitting = false
	_wait -= dt; if _wait > 0.0: return
	_wait = 0.25; Signs.say(boards.weight, [[[str(weight()), Color(1.0, 0.62, 0.16)]]])
