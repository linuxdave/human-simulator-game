class_name DumpMuncher extends Node3D
## The orange mouth in front of the works, the meter behind it and the Plopper beside it. Poops go in, the needle goes up; at the very top the whole plant has an attack of joy. Anything else is spat out again, people too.

const SPAN := 120.0				# degrees to either side of the top of the dial
const SHARE := { "dookie": 0.105, "dookie_big": 0.33, "nugget": 0.06 }
const CHEW := ["Mmm. Corn.", "Chewy.", "Compliments to the chef.", "It wants the recipe.", "Seconds, please.", "Vintage.", "Still warm!", "The Muncher says yum."]
var main: Main
var works: DumpWorks
var loose: DumpLoose
var jobs: DumpJobs
var level := 0.14
var at := Transform3D()
var lever: DumpThing
var shows := 0						# how often the needle has been at the top
var _needle: Node3D
var _shown := 0.0
var _speed := 0.0
var _in: Array[Node3D] = []
var _arm: Node3D
var _busy := 0.0
var _fed := 0
var _t := 0.0
var _spat := {}
var _party := false


func setup(m: Main, w: DumpWorks, l: DumpLoose, j: DumpJobs, dial: Node3D) -> void:
	main = m; works = w; loose = l; jobs = j; at = w.spot("hopper"); var a := Area3D.new(); a.name = "Mouth"; a.collision_layer = 0; a.collision_mask = 2 | 4; a.monitorable = false; a.transform = at * Transform3D(Basis(), Vector3(0, 0.62, 0)); var s := BoxShape3D.new(); s.size = Vector3(3.2, 1.0, 3.2); var c := CollisionShape3D.new(); c.shape = s; a.add_child(c); add_child(a)
	a.body_entered.connect(func(b: Node3D) -> void: _in.append(b)); a.body_exited.connect(func(b: Node3D) -> void: _in.erase(b))
	loose.targets.append(at * Vector3(0, 1.1, 0)); _needle = Node3D.new(); _needle.name = "Needle"; _needle.position.z = 0.07; var g := works.picture("needle", 340.0); _needle.add_child(g); dial.add_child(_needle); _shown = level
	var post := w.spot("spout"); lever = DumpThing.make(self, "Lever", post * Vector3(1.35, 1.45, -1.15), _ball(0.42)).usable(func(_h: Human) -> String: return "Pull the lever" if _busy <= 0.0 else "", pull, 2.0); lever.on_lick = pull
	_arm = Node3D.new(); _arm.transform = post * Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(1.35, 1.04, -1.15)); _arm.add_child(works.picture("lever", 90.0)); add_child(_arm)
static func _ball(r: float) -> SphereShape3D: var s := SphereShape3D.new(); s.radius = r; return s


# ---- the mouth -------------------------------------------------------------------------------------------------------------
func _physics_process(dt: float) -> void:
	_busy = maxf(_busy - dt, 0.0); level = maxf(level - dt * 0.0035, minf(level, 0.10))
	for b: Node3D in _in.duplicate():
		if not is_instance_valid(b): _in.erase(b); continue
		var p := at.affine_inverse() * b.global_position
		if b is Human:
			if b.is_on_floor() and p.y < 0.75 and maxf(absf(p.x), absf(p.z)) < 1.5: _spit_human(b)
		elif b is RigidBody3D and maxf(absf(p.x), absf(p.z)) < 1.55 and p.y < 0.95 + (0.35 if DumpLoose.poop(b) and (b as Prop).kind == "dookie_big" else 0.0) and not b.freeze:
			if DumpLoose.poop(b) and not loose.out(b): eat(b)
			else: _spit(b)


func eat(p: Prop) -> void:
	var h := loose.thrower(p); var n := 3 if p.kind == "dookie_big" else 1; _in.erase(p); loose.swallow(p, at * Vector3(0, 0.15, 0)); _fed += 1; level = minf(level + float(SHARE[p.kind]), 1.0); _chew(1.0 + 0.4 * (n - 1))
	Sfx.play("chomp", at.origin, -2.0, 1.15 if n == 1 else 0.8); DumpGoo.burst(main.world, at * Vector3(0, 0.9, 0), 18 * n, 0.8, 0.09, 3.6 + n, 32.0, "brown", -12.0); if _fed % 3 == 0: get_tree().create_timer(0.55).timeout.connect(func() -> void: Sfx.play("burp", at.origin, -4.0, 0.9))
	var last := jobs.add(h, "feed", n) if h else false
	if h and not last: jobs.tell(h, "%s  %d of %d." % [CHEW[_fed % CHEW.size()], jobs.count(h.player, "feed"), DumpJobs.NEED.feed], 2.6)
	if level >= 1.0 and not _party: show_()


func _spit(b: RigidBody3D) -> void:
	if float(_spat.get(b, -9.0)) > _t - 0.5: return
	_spat[b] = _t; loose.free_from_tongues(b); var side := randf_range(-2.2, 2.2); b.sleeping = false; b.linear_velocity = at.basis * Vector3(side, 9.0, 5.6); b.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)); _chew(0.8); Sfx.play("dump_raspberry", at.origin, -3.0, randf_range(0.9, 1.1)); var h := loose.thrower(b); if h and h.global_position.distance_to(at.origin) < 25.0: jobs.tell(h, "Pfft! The Muncher only eats poop.", 2.6)
	if _spat.size() > 40: _spat.clear()


func _spit_human(h: Human) -> void:
	if h.state != Human.WALK or float(_spat.get(h, -9.0)) > _t - 0.8: return
	_spat[h] = _t; h.tongue.let_go(); h.flung(at.basis * Vector3(randf_range(-1.5, 1.5), 10.5, 7.5)); _chew(1.2); Sfx.play("dump_raspberry", at.origin, -2.0, 0.85); if main.landfill.whiff: main.landfill.whiff.add(h, 0.35)
	jobs.tell(h, "Pfft! It does not eat people. It has standards.", 3.0)


func _chew(k: float) -> void:
	var g: Node3D = works.get_node("Hopper"); var b := at.basis; var t := create_tween()
	for i in 3: t.tween_property(g, "basis", b * Basis(Vector3.BACK, 0.035 * k * (1 if i % 2 else -1)).scaled(Vector3(1.0 + 0.03 * k, 1.0 - 0.05 * k, 1.0 + 0.03 * k)), 0.07); t.tween_property(g, "basis", b, 0.09)


# ---- the Plopper -----------------------------------------------------------------------------------------------------------
func pull(h: Human = null) -> void:
	if _busy > 0.0: return
	_busy = 1.7; var t := create_tween(); t.tween_property(_arm, "rotation:x", -0.6, 0.16).set_trans(Tween.TRANS_BACK); t.tween_interval(0.5); t.tween_property(_arm, "rotation:x", 0.55, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Sfx.play("dump_clank", _arm.global_position, -6.0, 1.1); Sfx.play("gurgle", _arm.global_position, -3.0, 1.2); await get_tree().create_timer(0.75).timeout; if is_inside_tree(): plop(h, randi() % 7 == 0)


func plop(h: Human = null, big := false) -> Prop:
	var p: Prop = null		# one that nobody sees go; only if there is none, one from round the corner
	for far: float in [24.0, 9.0]:
		if p == null: p = loose.spare(big, far)
		if p == null: p = loose.spare(not big, far)
	if p == null: if h: jobs.tell(h, "It strains. Nothing comes. Try the ones on the floor.", 3.0)
	if p == null: return null
	var o := works.spot("spout"); loose.appear(p, o * Vector3(randf_range(-0.05, 0.05), 2.15 if p.kind != "dookie_big" else 1.75, 0.0), o.basis * Vector3(randf_range(-0.6, 0.6), -2.0, randf_range(0.6, 1.8)), Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))
	if h: p.set_meta("by", h.player)
	Sfx.play("plop", o.origin + Vector3.UP * 2.0, 0.0, 0.7 if p.kind == "dookie_big" else 1.0); Sfx.play("dump_toot", o.origin, -6.0, randf_range(0.85, 1.25)); DumpGoo.burst(main.world, o * Vector3(0, 2.6, 0), 14, 0.7, 0.07, 1.6, 80.0, "brown", -10.0); return p


# ---- the meter ---------------------------------------------------------------------------------------------------------------
func _process(dt: float) -> void:
	_t += dt; var to := level + sin(_t * 2.3) * 0.006 + sin(_t * 5.9) * 0.004 * (1.0 + level * 2.0); _speed += ((to - _shown) * 34.0 - _speed * 4.2) * minf(dt, 0.05); _shown = clampf(_shown + _speed * minf(dt, 0.05), -0.02, 1.03); _needle.rotation.z = -deg_to_rad(lerpf(-SPAN, SPAN, _shown))


## KABLOOEY.
func show_() -> void:
	shows += 1; _party = true; level = 1.0; var out := get_tree().create_timer(6.0); out.timeout.connect(func() -> void: level = 0.12; _party = false)
	Sfx.play("dump_whistle", at.origin, 0.0); for h in Human.all: if h.global_position.distance_to(at.origin) < 70.0: jobs.tell(h, "KABLOOEY! The needle has hit the top!", 4.5)
	var tanks := [Vector3(-506, 4.1, -196), Vector3(-470, 4.1, -196), Vector3(-506, 4.1, -160)]; var dial_ := main.landfill.works.spot("meter"); var king := main.landfill.works.spot("king"); main.landfill.toys.hop(4)
	# Everything that can blow its top does so: near the players first, the tanks behind them. And the Muncher gives back what it has had.
	DumpGoo.burst(main.world, at * Vector3(0, 1.6, 0), 620, 2.6, 0.24, 17.0, 6.0, "brown", -13.0, 4.2)
	for i in 7:
		get_tree().create_timer(0.35 + i * 0.70).timeout.connect(func() -> void:
			if not is_inside_tree(): return
			var tone := "green" if i % 3 == 1 else "brown"; var near: Vector3 = [at * Vector3(0, 1.2, 0), dial_ * Vector3(0, 10.2, -0.1), at * Vector3(0.8, 5.0, -3.65), king.origin + Vector3.UP * 6.9][i % 4]
			DumpGoo.burst(main.world, near, 150, 1.9, 0.20, 13.0, 17.0, tone, -13.0); Fx.confetti(main.world, near + Vector3.UP * 1.0); Sfx.play(["dump_toot_long", "burp", "dump_raspberry"][i % 3], near, 0.0, randf_range(0.7, 1.0))
			DumpGoo.burst(main.world, tanks[i % 3] + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)), 120, 2.2, 0.55, 19.0, 11.0, tone, -14.0); Sfx.play("splashdown", tanks[i % 3], -3.0, 0.8)
			for h in Human.all: if h.camera and h.global_position.distance_to(near) < 32.0: h.camera.shake(0.10)
			_erupt(i == 3); if i in [2, 5]: plop())


## One poop out of the mouth and up, so that it comes down somewhere round about.
func _erupt(big := false) -> void:
	var p: Prop = null		# what it has had comes first, and only then what lies about where nobody is
	for far: float in [1e5, 24.0]:
		if p == null: p = loose.spare(big, far)
		if p == null: p = loose.spare(not big, far)
	if p == null: return
	var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(3.2, 5.4); loose.appear(p, at * Vector3(0, 2.5, 0) + way * 0.12, way + Vector3.UP * randf_range(12.0, 15.5), Vector3(randf_range(-9, 9), randf_range(-4, 4), randf_range(-9, 9))); Sfx.play("plop", at.origin + Vector3.UP * 2.5, 1.0, randf_range(0.6, 1.1))

