class_name RoleRobot extends FriendRole
## Repairs, for cars and for people. Whoever comes with a dented car gets it back as good as new, wherever it stands in the street outside. Everybody else may lead the dance of the tin robots, who do whatever one does, or be charged: then the fingers glow, and it jumps over to the next one who is touched.
const REACHES := 40.0			# metres: so far his hammer flies
const DANCE := 15.4
const FULL := 26.0				# seconds
const STEP := 0.236				# half a beat
const TUNE := [0, -99, 7, -99, 10, 7, -99, 5, 0, -99, 7, -99, 12, 10, 7, 5]
const FLOOR := [[-3.9, -1.25], [-3.15, -1.80], [-2.5, -1.15], [-1.75, -1.75], [1.15, -1.70], [1.75, -1.15], [2.45, -1.70], [3.3, -1.15]]		# where the dancers stand
const HOME := [[-4.75, 1.30, -1.6], [4.75, 1.45, -2.2]]		# and the shelves they live on
const ZAPPED := ["BZZT!", "My hair!", "BEEP. I mean: hello.", "Do that again.", "Now I am awake."]
const CYAN := Color(0.40, 0.95, 1.0)
var fixed := 0					# cars, so far. Kept in the save
var charged: Array[float] = [0.0, 0.0]
var car: MuseRoadCar				# which he is at
var _left := 0.0				# for so long the floor is full of robots
var _turn := 0
var _seen := [[], []]			# what each player did in the last second: [when, where, how high, which way, how fast, lying]
var _from := [Vector3.ZERO, Vector3.ZERO]
var _dancing: Array[Human] = []
var _glow := [[], []]
var _wait := 0.0
var _spark := 0.0
var _shocked := {}
var _filming: Array[Human] = []


func ask(h: Human) -> String:
	if _dented(): return "Mend the car"
	if _left > 0.0: return ""
	return "Robot dance" if _turn % 2 == 0 or charged[h.player] > 0.0 else "Charge me"
func _dented() -> MuseRoadCar: return shops.dented(keeper().global_position, REACHES) if car == null else null
func start(h: Human) -> void:
	var c := _dented(); if c: _mend(h, c); return
	if _turn % 2 == 0 or charged[h.player] > 0.0: _dance(h)
	else: _charge(h)
	_turn += 1
func going() -> bool: return super() or _left > 0.0 or charged.max() > 0.0


# ---- cars ----------------------------------------------------------------------------------------------------------------
## The hammer flies there, and so does the view of whoever asked: ten blows, sparks, and it is new.
func _mend(h: Human, c: MuseRoadCar) -> void:
	car = c; var k := keeper(); k.tell("mend", 3.0); k.perform("look", 1.0, 1.2, c.global_position); var box: Array = MuseCars.boxes(c.make); var low: Vector3 = box[0][1]; var mid: Vector3 = box[0][0]; var top: float = box[1][0].y + box[1][1].y * 0.5; var hits := []; var r := RandomNumberGenerator.new(); r.seed = 7 + fixed
	for i in 10:		# where he hits: in turn the bonnet, the near side, the roof
		var s := -1.0 if i % 4 < 2 else 1.0; var where: Vector3; var out: Vector3
		if i % 3 == 0: where = Vector3(r.randf_range(-0.5, 0.5), low.y + 0.02, mid.z - low.z * r.randf_range(0.32, 0.42)); out = Vector3.UP
		elif i % 3 == 1: where = Vector3(s * low.x * 0.5, r.randf_range(0.45, 0.75), mid.z + low.z * r.randf_range(-0.36, 0.36)); out = Vector3(s, 0.25, 0).normalized()
		else: where = Vector3(r.randf_range(-0.35, 0.35), top - 0.02, box[1][0].z + r.randf_range(-0.4, 0.4)); out = Vector3.UP
		hits.append([where, out])
	var near := func(p: Vector3) -> Vector3: return c.global_transform * p if is_instance_valid(c) else k.global_position
	var a := act(h).at(0.15, func() -> void: _film(h, c)); for i in 10: a.at(1.10 + 0.27 * i, func() -> void: _blow(c, near.call(hits[i][0]), i))
	a.at(3.95, func() -> void: _new(h, c)).at(5.3, func() -> void: _cut(h)).at(5.4, func() -> void: car = null)
	var hand := k.hand(); var wheel := Vector3(low.x * 0.5 + 0.12, 0.33, mid.z - low.z * 0.31)
	swarm([piece("hammer"), piece("wrench")], 4.9, func(i: int, t: float, g: Node3D) -> void:
		if not is_instance_valid(c): g.visible = false; return
		var there := _swing(c, hits, t) if i == 0 else c.global_transform * (Transform3D(Basis(Vector3.RIGHT, t * 7.0), wheel) * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -0.372, 0))); there.basis = there.basis.orthonormalized().scaled(Vector3.ONE * 1.35)
		var u := smoothstep(0.0, 0.95, t - 0.12 * i) * (1.0 - smoothstep(3.95, 4.75, t)); var back := Transform3D(Basis(Vector3(0.4, 1, 0.2).normalized(), t * 9.0), hand); g.global_transform = back.interpolate_with(there, u) if u < 1.0 else there; g.global_position += Vector3.UP * 4.0 * u * (1.0 - u) * 1.5; g.visible = t > 0.02 and t < 4.72, h)
func _swing(c: MuseRoadCar, hits: Array, t: float) -> Transform3D:
	var f := clampf((t - 1.10) / 0.27, 0.0, 8.999); var i := int(f); var v := f - i; var p: Vector3 = (hits[i][0] as Vector3).lerp(hits[i + 1][0], smoothstep(0.1, 0.9, v)); var n: Vector3 = (hits[i][1] as Vector3).slerp(hits[i + 1][1], smoothstep(0.1, 0.9, v)).normalized(); var lift := sin(v * PI); var u := n.cross(Vector3.BACK).normalized(); var b := Basis(u.cross(-n), u, -n)
	b = b * Basis(Vector3.RIGHT, -1.25 * lift); return c.global_transform * Transform3D(b, p + n * (0.12 + 0.25 * lift) - u * 0.42)
func _blow(c: MuseRoadCar, p: Vector3, i: int) -> void:
	if not is_instance_valid(c): return
	Sfx.play("dump_clank" if i % 3 else "city_clonk", p, 0.0, randf_range(0.85, 1.35)); Fx.sparks(world(), p, 22, 0.7, 3.4, 60.0, [Color(1.0, 0.82, 0.35), Color(1.0, 0.95, 0.8), Color(1.0, 0.55, 0.2)]); if c.is_physics_processing(): c.squash = 0.05
func _new(h: Human, c: MuseRoadCar) -> void:
	if not is_instance_valid(c): return
	if c.has_method("mend"): c.call("mend")
	c.remove_meta("harm"); var p := c.global_position; Sfx.play("dump_ding", p, 3.0, 1.2); Sfx.play("city_horn", p, -4.0); if c.is_physics_processing(): c.squash = 0.16
	for x: float in [-1.0, 0.0, 1.0]: Fx.burst(world(), c.global_transform * Vector3(0, 1.0, x * 1.5), 26, 1.3, Vector2(0.07, 0.07), 2.8, 80.0, [Color(1, 1, 1), Color(0.7, 0.95, 1.0), Color(1.0, 0.95, 0.6)], -1.5, true)
	fixed += 1; shops.keep(); var k := keeper(); k.tell("mended", 3.6); k.perform("happy", 2.4); k.mood("proud", 2.6); tell(h, "As good as new. That was car number %d." % fixed, 3.4)
func _film(h: Human, c: MuseRoadCar) -> void:
	if not is_instance_valid(h) or not is_instance_valid(c) or h.camera == null or h.state != Human.WALK: return
	var p := c.global_position + Vector3.UP * 0.8; var to := room().global_transform * Vector3(0, 0, 1.0) - p; to.y = 0.0; to = to.normalized(); var from := p; var best := -1.0; var space := c.get_world_3d().direct_space_state
	for turn: float in [0.45, -0.45, 1.1, -1.1, 1.8, -1.8, 2.5, -2.5]:		# from the side where the shop is, unless something stands in the way there
		var f := p + to.rotated(Vector3.UP, turn) * 5.4 + Vector3.UP * 1.9; var free := 0.0
		for q: Vector3 in [Vector3.UP * 0.7, Vector3.DOWN * 0.2, c.global_basis.z * 1.6, c.global_basis.z * -1.6]: var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(f, p + q, 1 | 4 | 32, [c.get_rid()])); free += 1.0 if hit.is_empty() else 0.0
		if free > best: best = free; from = f
		if best > 3.5: break
	h.camera.view({ "from": from, "to": p, "fov": 55.0 }); _filming.append(h)
func _cut(h: Human) -> void: _filming.erase(h); if is_instance_valid(h) and h.camera: h.camera.view({})


# ---- the dance -----------------------------------------------------------------------------------------------------------
func _dance(h: Human) -> void:
	_left = DANCE + 0.95; _dancing = [h]; for o in Human.all: if o != h and o.player < 2 and o.state == Human.WALK and within(o, 9.0): _dancing.append(o)
	var r := room(); var inv := r.global_transform.affine_inverse(); for o in _dancing: _seen[o.player] = []; _from[o.player] = inv * o.global_position
	var k := keeper(); k.tell("dance", 3.4); k.perform("dance_b", DANCE, 1.2); k.mood("happy", DANCE); tell(h, "They do whatever you do. Jump!", 4.0); var a := act(h)
	for i in 62:
		var tone: int = TUNE[i % 16] + (5 if i / 16 == 2 else 0); a.at(0.9 + STEP * i, _beat.bind(i, tone))
	a.at(DANCE - 0.1, func() -> void: Sfx.play("city_cymbal", at(0, 1.5, -3.0)); Fx.confetti(world(), at(0, 2.2, -1.6)); k.tell("danced", 3.0))
	var bots: Array[Node3D] = []
	for i in FLOOR.size():
		var b := piece("tin_%d" % (i % 4)); bots.append(b); for s in 2: var arm := piece("tin_arm"); arm.position = Vector3(-0.112 if s == 0 else 0.112, 0.318, 0); b.add_child(arm)
	swarm(bots, DANCE + 0.9, _bot)
func _beat(i: int, tone: int) -> void:
	var p := at(0, 1.5, -3.0); var q: Array = [["city_drum", -3.0, 0.9], ["city_tick", -10.0, 1.6], ["city_snare", -7.0, 1.1], ["city_tick", -10.0, 1.6]][i % 4]; Sfx.play(q[0], p, q[1], q[2])
	if tone > -50: Sfx.play("city_blip", p, -5.0, 0.72 * pow(2.0, tone / 12.0))
## One of them: out of the shelf, on to the floor, and there it does what its player has done a moment ago.
func _bot(i: int, t: float, g: Node3D) -> void:
	var spot := Vector3(FLOOR[i][0], 0.012, FLOOR[i][1]); var home := Vector3(HOME[0 if i < 4 else 1][0], HOME[0 if i < 4 else 1][1] - 0.45 * (i % 2), HOME[0 if i < 4 else 1][2] - 0.35 * (i % 4)); var on := smoothstep(0.0, 1.0, (t - 0.09 * i) / 0.75) * (1.0 - smoothstep(0.0, 1.0, (t - DANCE - 0.03 * i) / 0.6)); var hop := 4.0 * on * (1.0 - on)
	var who := _dancing[(0 if i < 4 else 1) % _dancing.size()] if not _dancing.is_empty() else null; var s: Array = _was(who.player, 0.05 + 0.055 * (i % 4)) if is_instance_valid(who) else []; var off := Vector3.ZERO; var up := 0.0; var yaw := 0.0; var fast := 0.0; var flat := 0.0
	if not s.is_empty(): off = (s[1] as Vector3) * 0.6; off = Vector3(off.x, 0, off.z).limit_length(0.62); up = clampf(s[2], 0.0, 2.2) * 0.8; yaw = s[3]; fast = s[4]; flat = s[5]
	var beat := t / (STEP * 4.0) * TAU; var bounce := 0.035 * absf(sin(beat * 0.5)); var lean := 0.12 * sin(beat * 0.5 + i) if fast < 0.6 else 0.20 * sin(t * 15.0 + i); g.transform = Transform3D(); var b := Basis(Vector3.UP, lerp_angle(0.0, yaw, on)) * Basis(Vector3.RIGHT, 1.45 * flat) * Basis(Vector3.BACK, lean)
	g.global_transform = room().global_transform * Transform3D(b.scaled(Vector3.ONE * 1.12), home.lerp(spot + off, on) + Vector3.UP * (0.9 * hop + (up + bounce) * on + 0.10 * flat)); g.visible = t > 0.02 and on > 0.001 or t < 1.0
	for q in 2: var side := -1.0 if q == 0 else 1.0; var arm := g.get_child(q) as Node3D; var high := clampf(up * 3.0, 0.0, 1.0); var swing := sin(t * 15.0 + PI * q) * 0.9 if fast > 0.6 else (-2.6 if (int(t / (STEP * 4.0)) + q) % 2 == 0 else -0.4); arm.rotation = Vector3(lerpf(swing, -2.9, high), 0, side * lerpf(0.15, 0.45, high))
## What that player did so many seconds ago.
func _was(who: int, ago: float) -> Array:
	var a: Array = _seen[who]; for i in range(a.size() - 1, -1, -1): if shops._t - float(a[i][0]) >= ago: return a[i]
	return a[0] if not a.is_empty() else []
func _watch() -> void:
	var inv := room().global_transform.affine_inverse(); var turn := room().global_rotation.y
	for h in _dancing:
		if not plays(h): continue
		var p := inv * h.global_position; var a: Array = _seen[h.player]; a.append([shops._t, p - (_from[h.player] as Vector3), maxf(p.y - 0.03, 0.0) if h.state != Human.FLOP else 0.0, h.heading - turn, Vector2(h.velocity.x, h.velocity.z).length(), 1.0 if h.state == Human.FLOP else 0.0]); while a.size() > 60: a.pop_front()


# ---- full of beans -------------------------------------------------------------------------------------------------------
## The plug goes in at the back. It tickles.
func _charge(h: Human) -> void:
	var k := keeper(); k.tell("charge", 3.0); k.perform("talk", 2.0, 1.2, h.global_position); var a := act(h)
	var dock := func() -> Vector3: return at(-0.70, 0.22, -2.30)
	var end := func() -> Vector3: return h.global_position + Vector3.UP * 0.74 - h.facing() * 0.21
	a.at(0.62, func() -> void: Sfx.play("city_clonk", h.global_position, 0.0, 1.5); h.rig.kick(2.4); h.rig.gape = 0.4)
	for i in 14: a.at(0.80 + 0.14 * i, func() -> void: Sfx.play("city_buzz", h.global_position + Vector3.UP, -13.0 + 0.5 * i, 0.8 + 0.07 * i); h.rig.kick(0.5 + 0.06 * i); _crackle(end.call(), 5))
	a.at(2.85, func() -> void: Sfx.play("dump_ding", h.global_position + Vector3.UP, 0.0, 1.5); Sfx.play("pop", h.global_position, 0.0, 1.2); h.rig.kick(2.0); _fill(h); k.tell("charged", 3.4); tell(h, "Full. Quick, touch somebody." if shops.fun.human(1 - h.player) == null else "Full. Quick, touch %s." % WHO[1 - h.player], 3.6))
	var tube := MeshInstance3D.new(); tube.mesh = Tongue._tube(); tube.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/friend_cable.gdshader"); tube.material_override = m; tube.custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)
	swarm([piece("plug"), tube], 3.6, func(i: int, t: float, g: Node3D) -> void:
		var u := smoothstep(0.05, 0.62, t) * (1.0 - smoothstep(2.85, 3.5, t)); var d: Vector3 = dock.call(); var e: Vector3 = end.call(); var p := d.lerp(e, u) + Vector3.UP * 2.2 * u * (1.0 - u); var f: Vector3 = h.facing() if u > 0.6 else (e - d).normalized()
		if i == 0: g.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP, true).scaled(Vector3.ONE * 1.5), p); return
		g.global_transform = Transform3D(); m.set_shader_parameter("p0", d); m.set_shader_parameter("p1", d + Vector3.UP * 0.7); m.set_shader_parameter("p2", p - f * 0.75 + Vector3.DOWN * 0.35); m.set_shader_parameter("p3", p - f * 0.11); m.set_shader_parameter("flow", smoothstep(0.62, 0.9, t) * (1.0 - smoothstep(2.6, 2.85, t))), h)
func _fill(h: Human) -> void:
	var who := h.player; charged[who] = FULL; _wait = maxf(_wait, 0.6); _dim(who)
	for bone: String in ["handL", "handR"]:
		var on := BoneAttachment3D.new(); on.bone_name = bone; h.rig.sk.add_child(on); var g := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * 2.0; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/halo.gdshader"); m.set_shader_parameter("tone", CYAN); m.set_shader_parameter("nearer", 0.12); q.material = m; g.mesh = q; g.scale = Vector3.ONE * 0.20; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.set_instance_shader_parameter("core", 0.10); on.add_child(g); var l := OmniLight3D.new(); l.light_color = CYAN; l.omni_range = 1.9; l.light_energy = 0.9; l.shadow_enabled = false; l.light_bake_mode = Light3D.BAKE_DISABLED; on.add_child(l); _glow[who].append(on)
func _crackle(p: Vector3, n: int) -> void: Fx.burst(world(), p, n, 0.4, Vector2(0.022, 0.022), 1.7, 95.0, [CYAN, Color(1, 1, 1), Color(0.6, 0.75, 1.0)], -4.0, true)
func _dim(who: int) -> void:
	for n: Variant in _glow[who]: if is_instance_valid(n): n.queue_free()
	_glow[who] = []
func _empty(who: int) -> void: charged[who] = 0.0; _dim(who)
func _bzzt(p: Vector3) -> void: Sfx.play("city_buzz", p, 2.0, 1.3); Sfx.play("fizz", p, -2.0, 1.5); Fx.sparks(world(), p, 60, 0.6, 3.0, 90.0, [CYAN, Color(1, 1, 1), Color(0.7, 0.8, 1.0)]); word("BZZT", p + Vector3.UP * 0.5, CYAN, 1.3, 1.1)
func _touch(h: Human) -> void:
	var who := h.player; var p := h.global_position; if h.state == Human.SWIM: _empty(who); Sfx.play("fizz", p, 2.0, 0.7); Fx.burst(world(), p + Vector3.UP * 0.6, 50, 1.2, Vector2(0.08, 0.08), 3.0, 60.0, [CYAN, Color(1, 1, 1)], -3.0, true); tell(h, "That was the battery.", 3.0); return
	if _wait > 0.0: return
	var o := shops.fun.human(1 - who); if o and o.state == Human.WALK and o.global_position.distance_to(p) < 1.05: _wait = 1.6; _bzzt(p.lerp(o.global_position, 0.5) + Vector3.UP); _empty(who); _fill(o); var out := (o.global_position - p); out.y = 0.0; out = out.normalized() if out.length() > 0.05 else h.facing(); o.flung(out * 3.4 + Vector3.UP * 4.0); h.flung(-out * 3.4 + Vector3.UP * 4.0); tell(o, "Now you have it. Give it back.", 2.6); return
	if shops._tick % 6: return
	for n in shops.get_tree().get_nodes_in_group("people"):
		var c := n as Person; if c == null or not c.visible or not c.calm() or c.state == Person.SIT or c.global_position.distance_to(p) > 1.0 or shops._t - float(_shocked.get(c.get_instance_id(), -99.0)) < 7.0: continue
		_shocked[c.get_instance_id()] = shops._t; _wait = 0.8; _bzzt(c.global_position + Vector3.UP * 1.1); c.say(ZAPPED[randi() % ZAPPED.size()], 2.6); c._go(Person.WATCH, 2.6); c.play("scared", 0.08, 1.4); charged[who] = maxf(charged[who] - 4.0, 0.5); return


func tick(dt: float) -> void:
	_wait -= dt; if _left > 0.0: _left -= dt; _watch(); if _left <= 0.0: _dancing.clear()
	if not is_instance_valid(car): car = null
	else: car._idle = 0.0		# nobody tidies it away meanwhile
	for who in 2:
		if charged[who] <= 0.0: continue
		var h := shops.fun.human(who); charged[who] -= dt; if h and charged[who] > 0.0: _touch(h); continue
		_empty(who); if h: Sfx.play("city_off", h.global_position, -8.0, 1.4); tell(h, "Empty. You are only you again.", 2.4)
func frame(dt: float) -> void:
	_spark -= dt
	for who in 2: for n: Variant in _glow[who]:
		if is_instance_valid(n): var k := minf(charged[who] * 0.4, 1.0) * (0.85 + 0.15 * sin(shops._t * 4.0)); (n.get_child(0) as MeshInstance3D).set_instance_shader_parameter("power", k); (n.get_child(1) as OmniLight3D).light_energy = 0.9 * k; if _spark <= 0.0: _crackle(n.global_position, 3)
	if _spark <= 0.0: _spark = randf_range(0.25, 0.6)
func gone(who: int) -> void: _empty(who); _dancing.assign(_dancing.filter(func(h: Variant) -> bool: return is_instance_valid(h) and h.player != who)); _filming.assign(_filming.filter(func(h: Variant) -> bool: return is_instance_valid(h)))
func shut() -> void:
	super(); _left = 0.0; _dancing.clear(); car = null; for h: Human in _filming.duplicate(): _cut(h)
func save_data() -> Variant: return { "fixed": fixed }
func load_data(d: Variant) -> void: fixed = whole(d.get("fixed") if d is Dictionary else null)
## How high that robot jumps just now.
func _bot_high(i: int) -> float: var who := _dancing[(0 if i < 4 else 1) % _dancing.size()] if not _dancing.is_empty() else null; var s: Array = _was(who.player, 0.05) if who else []; return s[2] if s.size() else 0.0
