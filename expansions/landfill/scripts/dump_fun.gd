class_name DumpFun extends Node3D
## What somebody at the dump has made of it: the museum of famous poops, the castle of old mattresses, the cinema without a film, and twelve fridges in a row that nobody should push.
## The things themselves come from tools/landfill/works_fun.py. Nothing here is saved, and nothing here can be broken for good.

const WHO := ["mouse", "rabbit", "cow", "wombat", "elephant", "unicorn", "dragon"]
const TASTE := { "mouse": "Not a raisin. NOT a raisin.", "rabbit": "Crunchy. Like cereal. Do not think about it.", "cow": "Grass. Twice.", "wombat": "It has corners!", "elephant": "Yesterday that was a haystack.", "unicorn": "Strawberry! Of course it is strawberry.", "dragon": "HOT! HOT! HOT! HOT!" }
const FILM := ["And now the weather: brown, with lumps.", "Breaking news: it was me.", "Sport: everybody had to run.", "Lost: seven golden plungers.", "After the break: more of the same.", "The end. That was the whole film."]
const TALL := 2.02					# a fridge as it stands there
const PUSH := 2.4					# m/s at the top: enough for the first one
const REST := 9.0					# seconds until they get up again
var main: Main
var works: DumpWorks
var jobs: DumpJobs
var whiff: DumpWhiff
var fridges: Array[Dictionary] = []	# {body, home, down}
var _down := 0
var _calm := 0.0
var _rising := false
var _who: Human
var _tasted := [{}, {}]
var _best := [0.0, 0.0]				# metres, off the mattresses
var _up := {}
var _glow: ShaderMaterial
var _lamp: OmniLight3D
var _shown := 0
var _on := false
var _castle := Vector3.ZERO
var _press := {}					# Human -> seconds it has been leaning on one


func setup(m: Main, w: DumpWorks, j: DumpJobs, f: DumpWhiff) -> void: main = m; works = w; jobs = j; whiff = f; _museum(); _beds(); _cinema(); _row()


# ---- the Poo-seum -------------------------------------------------------------------------------------------------------------
## The same half circle as in works_fun.py.
func plinth(i: int, out := 5.3, high := 0.0) -> Vector3: var a := deg_to_rad((i - 3) * 33.0); return works.spot("museum") * Vector3(sin(a) * out, high, -cos(a) * out)


func _museum() -> void:
	for i in WHO.size(): var t := DumpThing.make(self, "Famous_" + WHO[i], plinth(i, 5.3, 1.30), DumpMuncher._ball(0.62)).usable(func(_h: Human) -> String: return "Have a lick", taste.bind(i), 2.3); t.on_lick = taste.bind(i)
	var l := OmniLight3D.new(); l.name = "Hot"; l.position = plinth(6, 4.7, 1.5); l.omni_range = 3.2; l.light_color = Color(1.0, 0.42, 0.08); l.light_energy = 0.9; l.distance_fade_enabled = true; l.distance_fade_begin = 28.0; l.distance_fade_length = 10.0; add_child(l)


func taste(h: Human, i: int) -> void:
	var id: String = WHO[i]; var o := plinth(i, 5.3, 1.35); jobs.tell(h, TASTE[id], 3.2)
	match id:
		"unicorn": Sfx.play("dump_ding", o, 0.0, 1.3); Fx.confetti(main.world, o + Vector3.UP * 0.4)
		"dragon": Sfx.play("dump_toot_long", o, 1.0, 0.7); Fx.burst(main.world, o, 46, 0.9, Vector2(0.10, 0.10), 5.0, 40.0, [Color(1.0, 0.40, 0.03), Color(1.0, 0.75, 0.15), Color(0.5, 0.05, 0.01)], -3.0); if h.state == Human.WALK and not main.landfill.toys.flying(h): var v := (h.global_position - o) * Vector3(1, 0, 1); h.flung((v.normalized() if v.length() > 0.1 else Vector3.FORWARD) * 5.0 + Vector3.UP * 9.0)
		"mouse": Sfx.play("dump_squeak", o, -4.0, 1.6)
		_: Sfx.play("dump_raspberry", o, -2.0, [1.0, 1.3, 0.75, 1.0, 0.55][i]); DumpGoo.burst(main.world, o, 12, 0.7, 0.06, 2.6, 60.0, "brown", -12.0)
	var had: Dictionary = _tasted[h.player]; if had.has(id): return
	had[id] = true; if had.size() < WHO.size(): return
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(h): jobs.tell(h, "All seven! You are now a Professor of Poo.", 5.0); Sfx.play("dump_whistle", h.global_position, 0.0); Fx.confetti(main.world, h.global_position + Vector3.UP * 2.0); had.clear()


# ---- the castle ---------------------------------------------------------------------------------------------------------------
func _beds() -> void: (works.bodies.pile_beds[0] as Node).set_meta("bounce", 1.0); _castle = works.spot("pile_beds").origin


## How high somebody got, whenever it was higher than before.
func _measure() -> void:
	for h: Human in Human.all:
		var p := h.global_position; if h.state != Human.WALK or Vector2(p.x - _castle.x, p.z - _castle.z).length() > 16.0: _up.erase(h); continue
		if h.velocity.y > 9.0: _up[h] = true
		elif _up.has(h) and h.velocity.y <= 0.0:
			_up.erase(h); var high := p.y - _castle.y
			if high > float(_best[h.player]) + 0.25: _best[h.player] = high; jobs.tell(h, "%.1f metres up! %s" % [high, "New record." if high > 5.0 else "Higher!"], 1.8); Sfx.play("dump_squeak", p, -6.0, 0.8 + high * 0.08)


# ---- the cinema ---------------------------------------------------------------------------------------------------------------
func _cinema() -> void:
	var t := works.spot("pile_cinema"); _glow = ShaderMaterial.new(); _glow.shader = preload("res://shaders/dump_screen.gdshader"); var q := QuadMesh.new(); q.size = Vector2(0.50, 0.42); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = 15
	for i in 15: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(-1.86 + 0.93 * (i % 5) - 0.10, 0.30 + 0.66 * (i / 5) + 0.34, 0.352))); mm.set_instance_custom_data(i, Color(float(i % 5) / 5.0, float(i / 5) / 3.0, float(i) / 15.0, 0.0))
	var g := MultiMeshInstance3D.new(); g.name = "Film"; g.multimesh = mm; g.material_override = _glow; g.transform = t; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 70.0; add_child(g)
	_lamp = OmniLight3D.new(); _lamp.position = t * Vector3(0, 1.4, 1.6); _lamp.omni_range = 7.0; _lamp.light_color = Color(0.55, 0.75, 1.0); _lamp.light_energy = 0.0; _lamp.visible = false; add_child(_lamp)
	DumpThing.make(self, "Cinema", t * Vector3(0, 1.0, 0.9)).usable(func(_h: Human) -> String: return "" if _on else "Switch on", film, 3.4)


func film(h: Human) -> void:
	if _on: return
	_on = true; _lamp.visible = true; var at := _lamp.global_position; Sfx.play("dump_clank", at, -8.0, 1.6); var w := create_tween(); w.tween_method(_shine, 0.0, 1.0, 0.9); await get_tree().create_timer(1.2).timeout
	jobs.tell(h, FILM[_shown % FILM.size()], 4.0); _shown += 1; Sfx.play("dump_toot" if _shown % 2 else "dump_raspberry", at, 0.0, 1.0); await get_tree().create_timer(3.6).timeout
	w = create_tween(); w.tween_method(_shine, 1.0, 0.0, 1.2); await w.finished; _lamp.visible = false; _on = false


func _shine(k: float) -> void: _glow.set_shader_parameter("on", k); _lamp.light_energy = k * 1.3


# ---- the fridges --------------------------------------------------------------------------------------------------------------
func _row() -> void:
	var s := BoxShape3D.new(); s.size = Vector3(0.72, TALL, 0.84); var i := 0; var skin := PhysicsMaterial.new(); skin.friction = 0.42
	for p: Array in works.plan.row:
		var b := RigidBody3D.new(); b.name = "Fridge%d" % i; b.mass = 38.0; b.collision_layer = 1; b.collision_mask = 1 | 2 | 4; b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; b.center_of_mass = Vector3(0, 0.45, 0); b.angular_damp = 0.15; b.physics_material_override = skin; b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; b.set_meta("asset", "one_fridge")
		var c := CollisionShape3D.new(); c.shape = s; b.add_child(c); var g := MeshInstance3D.new(); g.mesh = works.mesh("one_fridge_mint" if i % 3 == 1 else "one_fridge", load("res://assets/landfill/things.tres")); g.scale = Vector3.ONE * (TALL / 1.68); g.visibility_range_end = 150.0; g.set_meta("asset", "one_fridge"); b.add_child(g)
		b.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])), Vector3(p[0], p[1] + TALL * 0.5 + 0.03, p[2])); add_child(b); b.sleeping = true; fridges.append({ "body": b, "home": b.transform, "down": false, "tips": false }); i += 1
	var f: RigidBody3D = fridges[0].body; DumpThing.make(self, "Push", f.position - f.basis.x * 0.5).usable(func(_h: Human) -> String: return "" if _down or _rising else "Push", push, 2.3)


func push(h: Human) -> void:
	if _down or _rising: return
	_who = h; var b: RigidBody3D = fridges[0].body; b.sleeping = false; b.apply_impulse(b.global_basis.x * b.mass * PUSH, Vector3.UP * TALL * 0.45); Sfx.play("dump_clank", b.global_position, -4.0, 0.8); jobs.tell(h, "It said NOT to push.", 2.0)


## Walking into one of them does it as well, wherever it stands in the row.
func _lean_on() -> void:
	for h: Human in Human.all:
		var p := h.global_position; if h.state != Human.WALK or h.wish.length() < 0.5 or p.distance_squared_to((fridges[6].home as Transform3D).origin) > 260.0: _press.erase(h); continue
		var it: Dictionary = {}; var way := Vector3.ZERO
		for q: Dictionary in fridges:
			var b: RigidBody3D = q.body; var d := (b.global_position - p) * Vector3(1, 0, 1); if q.tips or q.down or d.length() > 0.98 or absf(b.global_position.y - p.y - 1.0) > 0.6 or h.wish.normalized().dot(d.normalized()) < 0.55: continue
			it = q; way = b.global_basis.x * (1.0 if b.global_basis.x.dot(d) > 0.0 else -1.0)
		if it.is_empty(): _press.erase(h); continue
		_press[h] = float(_press.get(h, 0.0)) + get_physics_process_delta_time(); if _press[h] < 0.14: continue
		_press.erase(h); _who = h; it.tips = true; var f: RigidBody3D = it.body; f.sleeping = false; f.apply_impulse(way * f.mass * PUSH, Vector3.UP * TALL * 0.45); Sfx.play("dump_clank", f.global_position, -4.0, 0.8)


## Each of them says something when it goes over, and when all is quiet they get up as if nothing had happened.
func _count(dt: float) -> void:
	if _rising: return
	for q: Dictionary in fridges:
		var b: RigidBody3D = q.body; if q.down or b.sleeping: continue
		if not q.tips and b.global_basis.y.y < 0.996: q.tips = true; b.apply_impulse((b.global_basis.y * Vector3(1, 0, 1)).normalized() * b.mass * 1.5, Vector3.UP * TALL * 0.45)		# whoever has begun to lean may fall
		if b.global_basis.y.y > 0.62: continue
		q.down = true; _down += 1; _calm = REST; var o := b.global_position; Sfx.play("dump_clank", o, 1.0, 0.72 + 0.05 * _down); Fx.dust(main.world, o - Vector3.UP * 0.2)
		if _down == fridges.size(): Sfx.play("dump_ding", o, 0.0); if is_instance_valid(_who): jobs.tell(_who, "Twelve out of twelve! They will get up again. They always do.", 4.0)
	if _down == 0:
		if Engine.get_physics_frames() % 60 == 0 and fridges.any(func(q: Dictionary) -> bool: return (q.body as RigidBody3D).position.distance_to((q.home as Transform3D).origin) > 0.35): _down = 1; _calm = REST		# only shoved about
		return
	_calm -= dt; if _calm <= 0.0 and not Human.all.any(func(h: Human) -> bool: return fridges.any(func(q: Dictionary) -> bool: return (q.body as Node3D).global_position.distance_to(h.global_position) < 2.6 or (q.home as Transform3D).origin.distance_to(h.global_position) < 2.2)): _rise()


func _rise() -> void:
	_rising = true
	for i in range(fridges.size() - 1, -1, -1):
		var q := fridges[i]; var b: RigidBody3D = q.body; b.freeze = true; var from := b.global_transform; var home: Transform3D = q.home; var w := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		w.tween_method(func(k: float) -> void: b.global_transform = Transform3D(Basis(from.basis.get_rotation_quaternion().slerp(home.basis.get_rotation_quaternion(), k)), from.origin.lerp(home.origin, k) + Vector3.UP * sin(k * PI) * 0.5), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE); Sfx.play("dump_squeak", from.origin, -9.0, 0.6 + 0.04 * i); await get_tree().create_timer(0.16).timeout
	await get_tree().create_timer(0.7).timeout
	for q: Dictionary in fridges: var b: RigidBody3D = q.body; b.global_transform = q.home; b.linear_velocity = Vector3.ZERO; b.angular_velocity = Vector3.ZERO; b.freeze = false; b.sleeping = true; q.down = false; q.tips = false
	_down = 0; _rising = false


func _physics_process(dt: float) -> void:
	if main == null or not main.playing: return
	_measure(); _count(dt); if not _rising: _lean_on()
