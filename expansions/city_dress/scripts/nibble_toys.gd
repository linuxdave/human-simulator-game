class_name NibbleToys extends Node3D
## The larger toys of New Nibbling: a piano for the feet, hydrants that one can open, a rocket nobody has tested, a roundabout, goals with a net, beds to jump on, and whatever else does more than say something. Each has a function do_<name>, called by NibbleTalk.

const SPEAK := ["geyser", "time", "map", "queue", "arcade", "rocket", "follow", "roll", "hat", "claw", "helm"]		# these find their own words
const KW := 0.56					# how wide a white key is
const WHITE := [0, 2, 4, 5, 7, 9, 11, 12]
const BLACK := { 0: 1, 1: 3, 3: 6, 4: 8, 5: 10 }		# a black one after which white one, and what it sounds like
const TUNE := 10					# so many glowing keys in a row
const GUSH := 10.0					# seconds a hydrant stays open
const TALL := 3.3
const PUDDLE := Color(0.045, 0.05, 0.055)
var fun: NibbleFun
var talk: NibbleTalk:
	get: return fun.talk
var _t := 0.0
var _tick := 0


func setup(f: NibbleFun) -> void: fun = f; _build_piano(); _build_round(); _build_rocket(); _build_nets(); _build_beds(); _build_helm(); _build_slips()
## Some things are called something else while they are going.
func words(t: NibbleTalk.Thing) -> String:
	if t.kind == "hydrant" and _gush_at(t.at) >= 0: return "Close the hydrant"
	return "Look up" if t.kind == "tale_rocket" and _fly != "" else ""


func _physics_process(dt: float) -> void: _t += dt; _tick += 1; _play(dt); _turn(dt); _gush(dt); _fly_on(dt); _steer(dt); if _tick % 3 == 0: _goals(); _whee()


# ---- the big piano -------------------------------------------------------------------------------------------------------
var keys: Array[Dictionary] = []
var _piano := Transform3D()
var _on := {}						# who stands on which key
var _game := {}						# follow the light
static var best := 0.0
func _build_piano() -> void:
	if not fun.plan.has("piano"): return
	_piano = NibbleFun.place(fun.plan.piano)
	for i in 8: _key("toy_key_w", Vector3((i - 3.5) * KW, 0, 0), WHITE[i], Color.from_hsv(i / 8.0, 0.75, 1.0))
	for i: int in BLACK: _key("toy_key_b", Vector3((i - 3) * KW, 0, -0.38), BLACK[i], Color(1.0, 0.78, 0.35))
	fun.talk_later.append(["follow", _piano * Vector3(2.55, 0, 1.35), float(fun.plan.piano[3])])
func _key(what: String, at: Vector3, note: int, tone: Color) -> void:
	var g := fun.picture(what, 70.0); g.transform = _piano * Transform3D(Basis(), at); g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(tone, 0.0); add_child(g)
	keys.append({ "node": g, "note": note, "tone": tone, "light": m, "glow": 0.0, "down": 0.0, "y": g.position.y })
func key_at(p: Vector3) -> int:
	var q := _piano.affine_inverse() * p; if q.y < -0.3 or q.y > 0.32 or absf(q.z) > 1.0 or absf(q.x) > 4.0 * KW: return -1
	if q.z < 0.17: for n in BLACK.size(): if absf(q.x - (int(BLACK.keys()[n]) - 3) * KW) < 0.17: return 8 + n
	return clampi(floori(q.x / KW + 4.0), 0, 7)
func press(i: int, loud := 0.0) -> void: var k := keys[i]; k.glow = 1.0; Sfx.play("city_key", k.node.global_position, -1.0 + loud, pow(2.0, int(k.note) / 12.0))


func _play(dt: float) -> void:
	if keys.is_empty() or not fun.near(_piano.origin, 40.0):
		if not _game.is_empty(): _game = {}
		return
	var down := {}
	for h in Human.all:
		if not is_instance_valid(h): continue
		var i := key_at(h.global_position) if h.state in [Human.WALK, Human.FLOP] else -1; var was: int = _on.get(h, -1); if i >= 0: down[i] = true
		if i != was: _on[h] = i; if i >= 0: press(i)
		if not _game.is_empty() and h.player == int(_game.who): _follow(h, i, dt)
	if _tick % 2 == 0: for p: Prop in fun.loose.near_by(_piano.origin, 3.4): var i := key_at(fun.loose.low(p)); var was: int = _on.get(p, -1); _on[p] = i; if i >= 0: down[i] = true; if i != was: press(i, -5.0)
	for i in keys.size():
		var k := keys[i]; var held := down.has(i); k.down = move_toward(k.down, 1.0 if held else 0.0, dt * 9.0); var to := 0.80 + 0.2 * sin(_t * 3.4) if not _game.is_empty() and int(_game.key) == i else 0.35 if held else 0.0; k.glow = move_toward(k.glow, to, dt * (6.0 if k.glow < to else 1.8))
		var g: MeshInstance3D = k.node; g.position.y = float(k.y) - 0.022 * float(k.down); (k.light as StandardMaterial3D).albedo_color = Color(k.tone, 0.85 * float(k.glow)); var on := float(k.glow) > 0.01; if (g.material_overlay != null) != on: g.material_overlay = k.light if on else null


## Step on the key that glows. It counts when one stays on it for a moment: whoever runs across all of them wins nothing.
func do_follow(h: Human, _thing: NibbleTalk.Thing) -> void:
	if not _game.is_empty() and int(_game.who) != h.player: fun.tell(h, "Somebody is playing already. You may dance."); return
	_game = { "who": h.player, "n": 0, "t": 0.0, "held": 0.0, "away": 0.0, "key": randi_range(2, 5) }; Sfx.play("city_blip", _piano.origin, -4.0); fun.tell(h, "Step on the key that glows. %d in a row!" % TUNE, 3.4)
func _follow(h: Human, i: int, dt: float) -> void:
	_game.t += dt; _game.away = float(_game.away) + dt if h.global_position.distance_to(_piano.origin) > 6.0 else 0.0; if _game.away > 4.0: _game = {}; return
	_game.held = float(_game.held) + dt if i == int(_game.key) else 0.0; if _game.held < 0.2: return
	_game.n += 1; _game.held = 0.0; Sfx.play("dump_ding", h.global_position, -12.0, 0.8 + 0.05 * int(_game.n))
	if int(_game.n) < TUNE:
		var next: int = _game.key; while next == int(_game.key) or absi(next - int(_game.key)) > 3: next = randi() % 8
		_game.key = next; return
	var secs: float = _game.t; var first := best == 0.0; var record := first or secs < best; if record: best = secs
	_game = {}; Fx.confetti(fun.main.world, _piano.origin + Vector3.UP * 2.2); Sfx.play("city_clap", _piano.origin, 0.0); fun.tell(h, "%d notes in %.1f seconds. %s" % [TUNE, secs, "Bravo! The feet may take a bow." if first else "A new record! Your feet are famous." if record else "The record is %.1f." % best], 5.0)


## The old one by the wall is only for the hands.
func do_keys(_h: Human, t: NibbleTalk.Thing) -> void: var n := randi() % 5; for i in 7: n = clampi(n + randi_range(-2, 2), 0, 9); Sfx.play("city_key", t.at + Vector3.UP, -3.0, pow(2.0, ([0, 2, 4, 7, 9][n % 5] + 12 * (n / 5) - 5) / 12.0)); await fun.wait([0.16, 0.16, 0.32][randi() % 3])


# ---- hydrants ------------------------------------------------------------------------------------------------------------
var gushes: Array[Dictionary] = []
static var _water: Mesh
static var _wet: ShaderMaterial
func _gush_at(p: Vector3) -> int:
	for i in gushes.size(): if (gushes[i].by as Vector3).distance_to(p) < 0.5 and float(gushes[i].t) < GUSH - 0.6: return i
	return -1
func do_geyser(h: Human, t: NibbleTalk.Thing) -> void:
	var i := _gush_at(t.at); if i >= 0: gushes[i].t = GUSH - 0.6; Sfx.play("city_clonk", t.at, -4.0, 1.2); fun.tell(h, "Closed again. The pavement has never been so clean.", 2.6); return
	if gushes.size() >= 3: Sfx.play("city_clonk", t.at, -6.0, 0.8); fun.tell(h, "Only a drip. Somebody has opened three of them already.", 3.0); return
	if _water == null: _water = _fountain()
	var at := t.at - t.out() * 0.17; var g := MeshInstance3D.new(); g.mesh = _water; g.position = at; g.scale = Vector3(1, 0.01, 1); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 160.0; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(g)
	if _wet == null: _wet = ShaderMaterial.new(); _wet.shader = preload("res://shaders/city_puddle.gdshader")
	var q := PlaneMesh.new(); q.size = Vector2(4.4, 4.4); q.material = _wet; var p := MeshInstance3D.new(); p.mesh = q; p.position = at + Vector3.UP * 0.014; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_range_end = 70.0; p.set_instance_shader_parameter("full", 0.0); add_child(p)
	Sfx.play("city_clonk", at, 0.0, 0.9); fun.noise.bed(g, "city_gush", -2.0, 5.0, 60.0); gushes.append({ "at": at, "by": t.at, "t": 0.0, "node": g, "pool": p }); fun.tell(h, ["Whoosh! Step in.", "Free shower! Free lift!", "The fire is out. There was no fire."][randi() % 3], 2.4)


func _gush(dt: float) -> void:
	for g: Dictionary in gushes.duplicate():
		g.t += dt; var t: float = g.t; var high := smoothstep(0.0, 0.7, t) * smoothstep(GUSH, GUSH - 0.6, t); var n: MeshInstance3D = g.node; n.scale = Vector3(1, maxf(high, 0.01) * (0.95 + 0.05 * sin(_t * 5.0)), 1); n.visible = high > 0.02; (g.pool as MeshInstance3D).set_instance_shader_parameter("full", smoothstep(0.2, 4.0, t) * smoothstep(GUSH + 14.0, GUSH + 2.0, t))
		if t > GUSH: n.set_meta("quiet", true)
		if t > GUSH + 14.0: n.queue_free(); (g.pool as Node).queue_free(); gushes.erase(g); continue
		if high < 0.35: continue
		var at: Vector3 = g.at; var top := TALL * high
		for h in Human.all:
			if not is_instance_valid(h) or h.state not in [Human.WALK, Human.FLOP]: continue
			var d := h.global_position - at; if Vector2(d.x, d.z).length() > 0.85 or d.y < -0.4 or d.y > top + 0.8: continue
			if h.velocity.y < 1.0 and d.y < 0.5: h.flung(Vector3(h.velocity.x * 0.6, 6.5, h.velocity.z * 0.6)); Sfx.play("splashdown", h.global_position, -8.0, 1.3); continue
			h.velocity.y = lerpf(h.velocity.y, (top - d.y) * 3.6 + sin(_t * 6.0) * 0.7, 1.0 - exp(-dt * 7.0)); h.velocity.x -= d.x * 2.2 * dt; h.velocity.z -= d.z * 2.2 * dt
		for p: Prop in fun.loose.near_by(at, 1.1, true):
			var d := p.global_position - at; if d.y > top + 0.6: continue
			if p.sleeping: p.sleeping = false
			p.apply_central_force(Vector3(-d.x * 3.0, 9.8 + clampf((top - d.y) * 7.0 - p.linear_velocity.y * 3.0, -9.0, 26.0), -d.z * 3.0) * p.mass)
		if _tick % 96 == 0: Fx.burst(fun.main.world, at + Vector3.UP * top * 0.9, 16, 1.0, Vector2(0.06, 0.06), 3.0, 60.0, [Color(0.82, 0.93, 1.0), Color(1, 1, 1), Color(0.6, 0.82, 0.92)], -8.0, true)


## A thick bundle of threads up the middle, and a crown of them that falls down all round.
static func _fountain() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7: var w := TAU * i / 7.0; _thread(st, w, 0.02, 0.70, 0.17, TALL - 0.55, 0.35, 0.07, 0.17)
	for i in 13: var w := TAU * (i + 0.5) / 13.0; _thread(st, w, 0.05, 1.6, 1.15 + 0.35 * (i % 3) * 0.5, 0.0, TALL - 1.25 - 0.3 * (i % 2), 0.05, 0.15)
	st.set_material(null); var m := st.commit(); var s := ShaderMaterial.new(); s.shader = preload("res://shaders/city_jet.gdshader"); m.surface_set_material(0, s); return m
static func _thread(st: SurfaceTool, w: float, r0: float, y0: float, r1: float, y1: float, high: float, w0: float, w1: float) -> void:
	var d := Vector3(sin(w), 0, cos(w)); var side := Vector3(d.z, 0, -d.x)
	for cross in 2:
		var last := Vector3.ZERO; var wide := 0.0; var run := w * 3.7
		for q in 15:
			var u := q / 14.0; var p := d * lerpf(r0, r1, u) + Vector3.UP * (lerpf(y0, y1, u) + 4.0 * high * u * (1.0 - u)); var half := lerpf(w0, w1, u); var e := side if cross == 0 else (Vector3.UP * 0.5 + d).normalized()
			if q > 0:
				var c := [[last - e * wide, 0.0, run, u - 1.0 / 14.0], [last + e * wide, 1.0, run, u - 1.0 / 14.0], [p + e * half, 1.0, run + last.distance_to(p), u], [p - e * half, 0.0, run + last.distance_to(p), u]]
				for j: int in [0, 1, 2, 0, 2, 3]: st.set_normal(d.cross(side).normalized()); st.set_color(Color(1, 1, 1, c[j][3])); st.set_uv(Vector2(c[j][1], c[j][2])); st.add_vertex(c[j][0])
				run += last.distance_to(p)
			last = p; wide = half


# ---- the roundabout ------------------------------------------------------------------------------------------------------
class Round extends Deck:
	func holds(p: Vector3) -> bool: var d := p - global_position; return Vector2(d.x, d.z).length() < 1.6 and d.y > -0.3 and d.y < 1.6
var round_: Round
var _dizzy := {}
var _creak := 0.0
func _build_round() -> void:
	if not fun.plan.has("round"): return
	round_ = Round.new(); round_.dizzy = true; round_.name = "Roundabout"; round_.sync_to_physics = false; round_.collision_layer = 1; round_.collision_mask = 0; round_.transform = NibbleFun.place(fun.plan.round); round_.add_child(fun.picture("toy_round", 110.0))
	for d: Array in [[1.55, 0.10, 0.05], [0.11, 1.15, 0.6]]: var s := CylinderShape3D.new(); s.radius = d[0]; s.height = d[1]; var c := CollisionShape3D.new(); c.shape = s; c.position.y = d[2]; round_.add_child(c)
	add_child(round_); fun.talk_later.append(["spin", round_.position, 0.0])
## It has eight slices in four colours, so at this speed each colour comes round not quite twice a second. Faster, and they would flicker.
const FASTEST := 3.0
func do_spin(_h: Human, _thing: NibbleTalk.Thing) -> void: round_.spin = minf(round_.spin + 1.5, FASTEST); Sfx.play("city_squeal", round_.position, -6.0, 0.9 + round_.spin * 0.05)
func _turn(dt: float) -> void:
	if round_ == null or round_.spin == 0.0: return
	round_.spin = maxf(round_.spin - dt * (0.12 + round_.spin * 0.10), 0.0); round_.rotation.y = wrapf(round_.rotation.y + round_.spin * dt, -PI, PI); round_.constant_angular_velocity = Vector3(0, round_.spin, 0); _creak += round_.spin * dt
	if _creak > 3.1: _creak = 0.0; Sfx.play("city_squeal", round_.position, -15.0, 0.75 + round_.spin * 0.07)
	for h in Human.all:
		if not is_instance_valid(h): continue
		_dizzy[h] = float(_dizzy.get(h, 0.0)) + dt if h.aboard == round_ and round_.spin > 1.6 else maxf(float(_dizzy.get(h, 0.0)) - dt * 2.0, 0.0)
		if _dizzy[h] > 6.0: _dizzy[h] = -20.0; Sfx.play("queasy", h.global_position, -6.0); fun.tell(h, ["Everything goes round. You are the middle of it.", "Your lunch is going the other way.", "The trees are very fast today."][randi() % 3])


# ---- the rocket ----------------------------------------------------------------------------------------------------------
const UP := 5.5
const DOWN := 11.0
const SKY := 45.0
var rocket: AnimatableBody3D
var _fly := ""						# "", count, up, down
var _f := 0.0
var _said := 0
var _pilot: Human
var _pad := Transform3D()
var _chute: MeshInstance3D
var _fire: MeshInstance3D
func _build_rocket() -> void:
	if not fun.plan.has("rocket"): return
	_pad = NibbleFun.place(fun.plan.rocket); rocket = AnimatableBody3D.new(); rocket.name = "Rocket"; rocket.sync_to_physics = false; rocket.collision_layer = 1; rocket.collision_mask = 0; rocket.transform = _pad; rocket.add_child(fun.picture("rocket_box", 260.0)); var s := BoxShape3D.new(); s.size = Vector3(0.74, 2.1, 0.74); var c := CollisionShape3D.new(); c.shape = s; c.position.y = 1.25; rocket.add_child(c)
	_chute = fun.picture("toy_chute", 260.0); _chute.position.y = 2.6; _chute.visible = false; rocket.add_child(_chute); var q := QuadMesh.new(); q.size = Vector2(0.7, 1.5); q.center_offset = Vector3(0, 0.66, 0); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/flame.gdshader"); q.material = m
	_fire = MeshInstance3D.new(); _fire.mesh = q; _fire.position.y = 0.25; _fire.rotation.z = PI; _fire.visible = false; _fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rocket.add_child(_fire); add_child(rocket)
func do_rocket(h: Human, t: NibbleTalk.Thing) -> void:
	if _fly != "": fun.tell(h, talk.say(t.kind, talk.words.kinds[t.kind].say), 3.0); return
	_fly = "count"; _f = -2.6 if not fun.jobs.has(h.player, t.kind) else -0.4; _said = 4; _pilot = h; Sfx.play("city_blip", t.at, -2.0, 0.7)
func _fly_on(dt: float) -> void:
	if _fly == "": return
	_f += dt; var at := _pad.origin
	match _fly:
		"count":
			var left := 3 - floori(_f); if _f > 0.0 and left < _said and left > 0: _said = left; Sfx.play("city_blip", at, 0.0, 1.0); fun.tell(_pilot, ["", "One!", "Two!", "Three!"][left], 0.9)
			if _f < 3.0: return
			_fly = "up"; _f = 0.0; rocket.collision_layer = 0; _fire.visible = true; fun.tell(_pilot, "WHEEEE!", 2.0); Sfx.play("city_rocket", at, 2.0); for i in 6: var w := TAU * i / 6.0; Fx.dust(fun.main.world, at + Vector3(sin(w), 0.1, cos(w)) * 0.9, Color(0.80, 0.78, 0.74))
			for h in Human.all: if is_instance_valid(h): var d := h.global_position - at; if Vector2(d.x, d.z).length() < 1.5 and h.state in [Human.WALK, Human.FLOP]: h.flung(Vector3(d.x, 0, d.z).normalized() * 3.0 + Vector3.UP * (11.0 if d.y > 1.4 else 4.0))
		"up":
			var u := minf(_f / UP, 1.0); rocket.position = at + Vector3(sin(_f * 2.3) * 0.5 * u, SKY * u * u * (3.0 - 2.0 * u), cos(_f * 1.9) * 0.5 * u - 0.5 * u); rocket.rotation = Vector3(sin(_f * 3.1) * 0.06, _pad.basis.get_euler().y + _f * 0.8, cos(_f * 2.7) * 0.06)
			if _tick % 22 == 0 and u < 0.85: Fx.dust(fun.main.world, rocket.position, Color(0.84, 0.82, 0.80))
			if u >= 1.0: _fly = "down"; _f = 0.0; _fire.visible = false; _chute.visible = true; _chute.scale = Vector3.ONE * 0.05; Sfx.play("pop", rocket.position, 6.0, 0.7)
		"down":
			var u := minf(_f / DOWN, 1.0); var from := at + Vector3(sin(UP * 2.3) * 0.5, SKY, cos(UP * 1.9) * 0.5 - 0.5); var swing := (1.0 - u) * smoothstep(0.0, 0.1, u); rocket.position = from.lerp(at, u) + Vector3(sin(_f * 1.3) * 1.6, 0, cos(_f * 0.9) * 1.6 - 1.6 * (1.0 - u)) * swing * smoothstep(1.0, 0.8, u); _chute.scale = Vector3.ONE * smoothstep(0.0, 0.7, _f)
			rocket.rotation = Vector3(sin(_f * 1.7) * 0.12 * swing, lerp_angle(rocket.rotation.y, _pad.basis.get_euler().y, u * u * 0.05), cos(_f * 1.4) * 0.12 * swing)
			if u > 0.93: for h in Human.all: if is_instance_valid(h) and h.state == Human.WALK: var d := h.global_position - at; if Vector2(d.x, d.z).length() < 0.95 and d.y < rocket.position.y - at.y + 2.2: h.flung((Vector3(d.x, 0, d.z).normalized() if d.length() > 0.1 else Vector3.BACK) * 3.4 + Vector3.UP * 3.0)
			if u < 1.0: return
			_fly = ""; rocket.transform = _pad; rocket.collision_layer = 1; Sfx.play("city_clonk", at, 0.0, 0.7); Fx.dust(fun.main.world, at + Vector3.UP * 0.1); var t := create_tween(); t.tween_property(_chute, "scale", Vector3(1.0, 0.03, 1.0), 0.8); t.tween_callback(func() -> void: _chute.visible = false)
			if is_instance_valid(_pilot) and _pilot.global_position.distance_to(at) < 30.0: fun.tell(_pilot, "It is back! On the spot. Now it has been tested.", 4.0)


# ---- goals and beds ------------------------------------------------------------------------------------------------------
var _mouths: Array[Transform3D] = []
var _in := {}
var goals := 0
func _build_nets() -> void:
	for q: Array in fun.plan.get("goals", []):
		var b := _boxes("Net%d" % _mouths.size(), NibbleFun.place(q), [[Vector3(3.0, 1.85, 0.06), Vector3(0, 0.93, -0.93)], [Vector3(0.05, 1.85, 0.86), Vector3(-1.5, 0.93, -0.48)], [Vector3(0.05, 1.85, 0.86), Vector3(1.5, 0.93, -0.48)]]); _mouths.append(b.transform)
		var m := PhysicsMaterial.new(); m.bounce = 0.0; m.friction = 1.0; b.physics_material_override = m
func _boxes(called: String, at: Transform3D, list: Array) -> StaticBody3D:
	var b := StaticBody3D.new(); b.name = called; b.collision_layer = 1; b.collision_mask = 0; b.transform = at; for d: Array in list: var s := BoxShape3D.new(); s.size = d[0]; var c := CollisionShape3D.new(); c.shape = s; c.position = d[1]; b.add_child(c)
	add_child(b); return b
func _goals() -> void:
	for t in _mouths:
		if not fun.near(t.origin, 26.0): continue
		var inv := t.affine_inverse()
		for p: Prop in fun.loose.near_by(t.origin, 2.4):
			var q := inv * p.global_position
			if _in.has(p):
				if q.z > 0.35: _in.erase(p)
			elif q.z < -0.08 and q.z > -0.95 and absf(q.x) < 1.42 and q.y < 1.9: _in[p] = true; if p.has_meta("by") or p.linear_velocity.length() > 1.0: _goal(p, t)
func _goal(p: Prop, t: Transform3D) -> void:
	goals += 1; var h := fun.loose.who(p); Sfx.play("city_clap", t.origin, 0.0, randf_range(0.95, 1.05)); if goals % 3 == 1: Fx.confetti(fun.main.world, t * Vector3(0, 2.0, 0.4))
	var round_thing := p.kind in ["nib_ball", "nib_beach"]; fun.tell(h, "GOAL! That makes %d." % goals if round_thing else ["GOAL! It was not even a ball.", "It counts! Whatever it is, it is in.", "GOAL! The goalkeeper is lying in it."][randi() % 3], 2.8)


func _build_beds() -> void:
	for q: Array in fun.plan.get("beds", []): _boxes("Bed", NibbleFun.place(q), [[Vector3(2.0, 0.2, 1.95), Vector3(0.1, 0.112, 0)], [Vector3(1.95, 0.2, 1.35), Vector3(0.02, 0.312, 0)]]).set_meta("bounce", 1.0)


# ---- and smaller ones ----------------------------------------------------------------------------------------------------
func do_time(h: Human, _thing: NibbleTalk.Thing) -> void: var n := Time.get_time_dict_from_system(); var m := int(fun.main.world.mood.hour * 60.0); Sfx.play("city_ring", h.global_position, -8.0); fun.tell(h, "Here it is %d:%02d. Where you are sitting it is %d:%02d. Both are nearly snack time." % [m / 60 % 24, m % 60, n.hour, n.minute], 5.0)


const WINDS := ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
static func street(p: Vector3) -> String:
	var least := INF; var out := ""; if DressPark.inside(p.x, p.z) > 0.0: return "Central Snack"
	for r: Dictionary in MuseCityPlan.read().roads:
		var l: Array = r.line; for i in l.size() - 1: var a := MuseCityPlan.world(l[i]); var b := MuseCityPlan.world(l[i + 1]); var d := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), a, b).distance_to(Vector3(p.x, 0, p.z)); if d < least: least = d; out = r.name
	return out
func do_map(h: Human, t: NibbleTalk.Thing) -> void:
	var goal: Array = [["The fountain", MuseCityPlan.world(MuseCityPlan.read().fountain)], ["The big piano", _piano.origin], ["The bridge", MuseCityPlan.world(MuseCityPlan.read().ring)], ["The pond", Vector3(fun.plan.pond[0], 0, fun.plan.pond[2])]][t.asked % 4]; var d: Vector3 = goal[1] - h.global_position; d.y = 0.0; Sfx.play("city_blip", t.at, -8.0, 1.2)
	fun.tell(h, "You are here: %s. %s." % [street(h.global_position), "%s is right behind you, or in front" % goal[0] if d.length() < 25.0 else "%s is %d metres to the %s" % [goal[0], roundi(d.length() / 10.0) * 10, WINDS[posmod(roundi(atan2(d.x, d.z) / (PI / 4.0)), 8)]]], 5.0)


func do_echo(_h: Human, t: NibbleTalk.Thing) -> void: var p := randf_range(0.9, 1.15); for i in 4: Sfx.play("hello", t.at + Vector3.UP, -2.0 - 7.0 * i, p); await fun.wait(0.42)
var _queue := {}
func do_queue(h: Human, t: NibbleTalk.Thing) -> void:
	if not _queue.has(t.n): _queue[t.n] = [randi_range(8, 30), randi_range(41, 97)]
	var q: Array = _queue[t.n]; q[0] += 1; if t.asked == 1: q[1] = maxi(q[1], q[0] + 7)
	Sfx.play("city_ring", t.at, -6.0, 1.1); fun.tell(h, "Number %d, please! ... That is you! They are closed." % q[1] if t.asked == 5 else "You are number %d. Now serving: number %d." % [q[1], q[0]], 3.6); if t.asked == 5: _queue.erase(t.n); t.asked = 0


static var record := 3140
func do_arcade(h: Human, t: NibbleTalk.Thing) -> void:
	for i in 9: Sfx.play("city_blip", t.at + Vector3.UP, -5.0, randf_range(0.7, 1.7)); await fun.wait(randf_range(0.12, 0.26))
	if not is_instance_valid(h): return
	var n := randi_range(80, 420) * 10; if n > record: record = n; Sfx.play("dump_ding", t.at, -2.0); Fx.confetti(fun.main.world, t.at + Vector3.UP * 2.4); fun.tell(h, "%d points! A new record! The pigeon is furious." % n, 4.0); return
	Sfx.play("city_over", t.at + Vector3.UP, -5.0); fun.tell(h, "%d points. The record is %d. It belongs to a pigeon." % [n, record], 4.0)


func do_throne(_h: Human, t: NibbleTalk.Thing) -> void: Sfx.play("city_knock", t.at, 0.0, 0.9); await fun.wait(0.9); Sfx.play("dump_flush", t.at, 2.0, 0.85); Fx.burst(fun.main.world, t.at - t.out() * 0.5 + Vector3.UP * 0.9, 46, 1.2, Vector2(0.06, 0.06), 4.4, 28.0, [Color(1.0, 0.80, 0.22), Color(0.75, 0.90, 1.0), Color(1, 1, 1)], -8.0, true)
func do_band(_h: Human, t: NibbleTalk.Thing) -> void:
	var beat := ["city_clonk", "city_lid", "city_clonk", "dump_clank", "city_clonk", "city_lid", "city_knock", "dump_clank", "city_clonk", "city_clonk", "dump_toot"]
	for i in beat.size(): Sfx.play(beat[i], t.at + Vector3.UP, -4.0, 0.9 + 0.12 * (i % 3)); Fx.burst(fun.main.world, t.at - t.out() * 0.7 + Vector3(randf_range(-0.9, 0.9), 1.1, 0), 3, 0.9, Vector2(0.09, 0.09), 2.6, 25.0, [Color.from_hsv(i * 0.13, 0.7, 1.0)], -3.0, true); await fun.wait([0.28, 0.28, 0.14][i % 3])
func do_dragon(_h: Human, t: NibbleTalk.Thing) -> void: await fun.wait(0.5); var mouth := t.at - t.out() * 0.35 + Vector3.UP * 1.0; Sfx.play("hiccup", mouth, 2.0, 0.6); Fx.sparks(fun.main.world, mouth, 14, 1.3, 2.0, 30.0, [Color(1.0, 0.62, 0.15), Color(1.0, 0.85, 0.4)]); Fx.dust(fun.main.world, mouth, Color(0.55, 0.53, 0.52))
func do_organ(_h: Human, t: NibbleTalk.Thing) -> void:
	var side := Vector3(t.out().z, 0, -t.out().x); var n := randi() % 4
	for i in 8: n = clampi(n + randi_range(-2, 2), 0, 7); Sfx.play("city_pipe", t.at + Vector3.UP * 2.0, -3.0, pow(2.0, float(WHITE[n]) / 12.0)); Fx.dust(fun.main.world, t.at - t.out() * 1.1 + side * (0.26 * n - 0.9) + Vector3.UP * 3.1, Color(0.9, 0.9, 0.9)); await fun.wait(0.3)
func do_roll(h: Human, _thing: NibbleTalk.Thing) -> void: fun.tell(h, talk.say("lever", talk.words.kinds.lever.say) if fun.roll.start(h) else "There is cheese on its way already. Run!", 2.8)


# ---- the ship on the pavement ----------------------------------------------------------------------------------------------
const LOOKOUT := Vector3(3.6, 7.6, 0)		# from the wheel to the barrel at the top of the mast: ahead, up, to the side
var helm: MeshInstance3D
var _course := 0
var _spin := 0.0
func _build_helm() -> void:
	if not fun.plan.has("helm"): return
	helm = fun.picture("toy_helm", 70.0); helm.transform = NibbleFun.place(fun.plan.helm); helm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(helm)
	fun.talk_later.append(["helm", helm.position + helm.basis.z * 0.12 + Vector3.DOWN * 0.98, float(fun.plan.helm[3])])
func _steer(dt: float) -> void:
	if helm == null or absf(_spin) < 0.02: return
	helm.rotate_object_local(Vector3.BACK, _spin * dt); _spin *= exp(-1.1 * dt)
## Whoever steers sees that something comes of it. Not what they wanted, but something.
func do_helm(h: Human, _thing: NibbleTalk.Thing) -> void:
	var say := ["Hard to port! A pigeon steps aside.", "Full speed ahead! The lookout found lunch.", "Hoooonk! Every seagull is awake now.", "Land ahoy! It is under us.", "Man overboard! No. Boot overboard.", "You have rammed a parking space. Gently.", "The lookout says: squeak.", "Steady as she goes. She does not go."]
	var n := _course % say.size(); _course += 1; _spin = 7.0 * (1.0 if n % 2 == 0 else -1.0); var ahead := -helm.global_basis.z; ahead = Vector3(ahead.x, 0, ahead.z).normalized(); var up := helm.global_position + ahead * LOOKOUT.x + Vector3.UP * (LOOKOUT.y - 1.0); Sfx.play("city_door", helm.global_position, -7.0, 1.5); fun.tell(h, say[n], 3.4); await fun.wait(0.7)
	match n:
		1: for i in 3: fun.loose.pop("fish", up, ahead.rotated(Vector3.UP, 1.4 - 0.5 * i) * 2.2 + Vector3.UP * 3.0); await fun.wait(0.25)
		2: Sfx.play("city_horn", up, 6.0, 0.45); Fx.dust(fun.main.world, up + Vector3.UP * 0.4, Color(0.95, 0.95, 0.95)); await fun.wait(0.8); for i in 3: Sfx.play("dump_gull", up + Vector3(i - 1, 2, i), -2.0, 0.9 + 0.1 * i); await fun.wait(0.4)
		4: fun.loose.pop("boot", up, ahead.rotated(Vector3.UP, -1.5) * 3.0 + Vector3.UP * 3.0)
		5: Sfx.play("city_clonk", helm.global_position + ahead * 7.0 + Vector3.DOWN, 0.0, 0.7)
		6: Sfx.play("dump_squeak", up, 2.0, 1.0); Fx.hearts(fun.main.world, up)


# ---- chutes ----------------------------------------------------------------------------------------------------------------
const SLIP := 4.2					# as fast as it goes down, for whoever does nothing at all
var slips: Array[StaticBody3D] = []
var _on_slip := {}
## The way down, one body from bend to bend. They run away under the feet like the belts in the dump, so one may also run up them.
func _build_slips() -> void:
	for q: Array in fun.plan.get("slips", []):
		for i in range(1, q.size() - 1):
			var a := Vector3(q[i][0], q[i][1], q[i][2]); var b := Vector3(q[i + 1][0], q[i + 1][1], q[i + 1][2]); var s := StaticBody3D.new(); s.name = "Slip%d" % slips.size(); s.collision_layer = 1; s.collision_mask = 0; s.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5)
			var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(q[0], 0.06, a.distance_to(b) + 0.05); c.shape = x; c.position.y = -0.02; s.add_child(c); s.constant_linear_velocity = (b - a).normalized() * SLIP; s.set_meta("first", i == 1); add_child(s); slips.append(s)
	for q: Array in fun.plan.get("lids", []):		# a ceiling that only heads knock against: if the camera could see it as well, it would duck in there
		var s := StaticBody3D.new(); s.name = "Lid"; s.collision_layer = 16; s.collision_mask = 0; s.transform = Transform3D(Basis(Vector3.UP, q[3]) * Basis(Vector3.RIGHT, q[4]), Vector3(q[0], q[1], q[2])); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(q[5], q[6], q[7]); c.shape = x; s.add_child(c); add_child(s)
func _whee() -> void:
	for h in Human.all:
		if not is_instance_valid(h): continue
		var on := false
		for s in slips: if s.global_position.distance_squared_to(h.global_position) < 9.0: var q := s.global_transform.affine_inverse() * h.global_position; var x: BoxShape3D = (s.get_child(0) as CollisionShape3D).shape; on = on or absf(q.x) < x.size.x * 0.5 and absf(q.y) < 0.25 and absf(q.z) < x.size.z * 0.5
		if on and not _on_slip.get(h, false): Sfx.play("dump_whistle", h.global_position + Vector3.UP, -8.0, randf_range(1.1, 1.3))
		_on_slip[h] = on


## The end of the doorbell dash: the whole street has had enough.
func doors_open(h: Human) -> void:
	var o := h.global_position; var list := talk.doors.filter(func(t: NibbleTalk.Thing) -> bool: return t.at.distance_to(o) < 34.0); list.sort_custom(func(a: NibbleTalk.Thing, b: NibbleTalk.Thing) -> bool: return a.at.distance_squared_to(o) < b.at.distance_squared_to(o))
	for t: NibbleTalk.Thing in list.slice(0, 7): talk.doors_open(t); await fun.wait(0.22)
