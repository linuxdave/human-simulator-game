class_name RoleHat extends FriendRole
## What is in the hat? He waves the wand, there is a roll on the drum, and out comes something: never the same thing twice running, and everybody who stands by gets some of it. Every fifth time it is a hat one may keep, until one has it.
const MOUTH := Vector3(0.15, 1.22, -2.75)		# of the big hat in the middle of the room
const PARTY := 5.0								# metres: whoever is that near to the hat is part of the trick
const TADA := 0.95
const FIRST := ["doves", "fish", "silk", "rabbit", "you", "soap", "hats", "three", "burp"]		# in this order at the beginning, afterwards as they like
const LASTS := { "doves": 3.6, "fish": 1.6, "silk": 5.4, "rabbit": 2.8, "you": 1.6, "soap": 2.6, "hats": 4.2, "three": 1.6, "burp": 1.8, "own": 2.2, "keep": 2.2 }
const KEEP := "hat_tiny"
var bag: Array[String] = []		# what comes next
var last := ""
var seen: Array[String] = []		# what has come out of it so far; kept in the save
var tricks := 0
var _left := 0.0
var _bare: Array[Human] = []		# their hat is on its way
var _soap: Array[Dictionary] = []
var _skin: ShaderMaterial


func ours(t: NibbleTalk.Thing) -> bool: return t.kind == "tophat"
func ask(_h: Human) -> String: return "" if _left > 0.0 else "What is in the hat?" if tricks == 0 else "And what now?"
func going() -> bool: return super() or _left > 0.0 or not _soap.is_empty()
func tick(dt: float) -> void: _left -= dt
func start(h: Human) -> void:
	if _left > 0.0: return
	var what := _pick(h); last = what; tricks += 1; _left = TADA + float(LASTS[what]); var k := keeper(); var m := _mouth(); k.perform("swat", TADA + 0.1, 1.25, m); k.mood("cheeky", TADA); var a := act(h)
	for i in 9: a.at(0.08 + 0.095 * i, func() -> void: Sfx.play("city_snare", m, -11.0 + i, 1.05 + 0.02 * i); Fx.sparks(world(), m + Vector3.UP * 0.05, 4, 0.5, 1.6, 40.0, [Color(1.0, 0.85, 0.35), Color(1, 1, 1)]))
	a.at(TADA, func() -> void: _out(h, what))


## Whoever stands near enough, the one who asked first.
func party(h: Human) -> Array[Human]:
	var a: Array[Human] = [h]; for o in Human.all: if o != h and is_instance_valid(o) and o.player < 2 and o.state == Human.WALK and o.global_position.distance_to(_mouth()) < PARTY: a.append(o)
	return a
func _pick(h: Human) -> String:
	if tricks % 5 == 4 and not Save.has(KEEP): return "keep"
	if bag.is_empty(): bag.assign(FIRST); if tricks > 0: bag.shuffle(); if bag[0] == last: bag.reverse()
	var w: String = bag.pop_front(); if w == "fish" and party(h).any(func(o: Human) -> bool: return String(o.outfit().get("hat", "")) != "" and o.rig.worn.has("hat")) and last != "own" and randf() < 0.6: bag.push_back("fish"); return "own"		# somebody came with a hat
	return w
func _mouth() -> Vector3: return at(MOUTH.x, MOUTH.y, MOUTH.z)


func _out(h: Human, what: String) -> void:
	var m := _mouth(); var k := keeper(); Sfx.play("city_cymbal", m, -2.0); Sfx.play("city_puff", m, -4.0, 1.1); Fx.burst(world(), m, 44, 0.9, Vector2(0.05, 0.05), 4.0, 38.0, [Color(1.0, 0.82, 0.25), Color(1, 1, 1), Color(0.80, 0.62, 1.0)], -6.0, true); Fx.dust(world(), m + Vector3.UP * 0.1, Color(0.86, 0.80, 0.94))
	k.perform("happy", 2.2, 1.0, h.global_position); k.mood("proud", 2.5); if not seen.has(what): seen.append(what); shops.keep()
	call("_" + what, h) if what != "soap" else _bubbles(); k.tell(what, 3.8)


# ---- what can come out ---------------------------------------------------------------------------------------------------
## He lives there.
func _rabbit(_h: Human) -> void: room().m.rabbit = 2.8; Sfx.play("dump_squeak", _mouth(), 0.0, 1.6)
## It has nothing to do with the trick.
func _burp(h: Human) -> void: act(h).at(0.7, func() -> void: Sfx.play("burp", _mouth(), 2.0, 0.75); Fx.dust(world(), _mouth(), Color(0.66, 0.86, 0.50)); Fx.burst(world(), _mouth(), 8, 1.2, Vector2(0.07, 0.07), 1.4, 30.0, [Color(0.6, 0.9, 0.4), Color(0.8, 1.0, 0.6)], -1.0, true); for o in party(h): o.rig.kick(1.2))
func _three(_h: Human) -> void:
	var all := ["trumpet", "teapot", "boot", "clock", "gnome", "globe", "boombox", "pants", "sausage", "duck", "bananas", "lid"]; all.shuffle()
	for i in 3: var a := -0.9 + 0.9 * i + randf_range(-0.2, 0.2); shops.fun.loose.pop(all[i], _mouth() + Vector3.UP * 0.25 * i, room().global_basis * Vector3(sin(a) * 1.5, 3.6 + 0.4 * i, cos(a) * 1.7))
	Sfx.play("dump_clank", _mouth(), -4.0)
## Straight into the face, for everybody. It is a fish.
func _fish(h: Human) -> void:
	for o in party(h):
		var f := NibbleShops.picture(NibbleFun.mesh("loose_fish"), true); f.scale = Vector3.ONE * 1.25; Sfx.play("city_boing", _mouth(), -4.0, 1.3)
		fly(f, _mouth(), func() -> Vector3: return o.rig.mouth_point() if is_instance_valid(o) else _mouth(), 0.55, 0.55, func() -> void: _slap(o), 13.0)
func _slap(o: Human) -> void:
	if not plays(o): return
	var p := o.rig.mouth_point(); Sfx.play("splat", p, 0.0, 1.2); o.rig.kick(3.0); o.rig.gape = 0.5; if o.camera: o.camera.shake(0.25)
	Fx.burst(world(), p, 26, 0.8, Vector2(0.05, 0.05), 2.4, 70.0, [Color(0.75, 0.90, 1.0), Color(1, 1, 1)], -8.0, true); shops.fun.loose.pop("fish", p + o.rig.mouth_forward() * 0.35, o.rig.mouth_forward() * 1.2 + Vector3.UP * 2.4)
## The hat one came with is in the hat.
func _own(h: Human) -> void:
	for o in party(h):
		if String(o.outfit().get("hat", "")) == "" or not o.rig.worn.has("hat"): continue
		var on: Node3D = o.rig.worn.hat[0]; var g: Node3D = on.duplicate() if on.get_child_count() == 0 else on.get_child(0).duplicate(); var less := o.outfit().duplicate(); less.hat = ""; Fx.burst(world(), o.global_position + Vector3.UP * 1.85, 16, 0.6, Vector2(0.06, 0.06), 1.4, 60.0, [Color(1, 1, 1), Color(0.8, 0.62, 1.0)], -1.0, true); o.rig.dress(less); _bare.append(o); Sfx.play("pop", o.global_position + Vector3.UP * 1.8, 0.0, 1.3)
		act(o).at(0.9, func() -> void: Sfx.play("city_boing", _mouth(), -2.0, 1.1); fly(g, _mouth(), func() -> Vector3: return o.global_position + Vector3.UP * 1.72 if is_instance_valid(o) else _mouth(), 0.75, 0.6, func() -> void: _dressed(o), 9.0))
func _dressed(o: Human) -> void: _bare.erase(o); if plays(o): o.rig.dress(); o.rig.bump(); Sfx.play("city_clonk", o.global_position + Vector3.UP * 1.8, -8.0, 1.4)
## One to keep. There is a very small rabbit in it.
func _keep(h: Human) -> void:
	var g := NibbleShops.picture(NibbleFun.mesh(KEEP), true); g.scale = Vector3.ONE * 1.5; Sfx.play("city_ring", _mouth(), -4.0, 1.4)
	fly(g, _mouth(), func() -> Vector3: return h.global_position + Vector3.UP * 1.75 if is_instance_valid(h) else _mouth(), 0.9, 0.7, func() -> void: if plays(h): shops.fun.main.give(KEEP, h); Fx.confetti(world(), h.global_position + Vector3.UP * 2.0), 5.0)
## Gone, and out of the hat. With two of them each is where the other was, in the wrong hat.
func _you(h: Human) -> void:
	var a := party(h); for o in a: if o.state != Human.WALK: return
	for o in a: _poof(o.global_position + Vector3.UP * 0.9)
	if a.size() > 1:
		var p := a[0].global_transform.origin; var q := a[1].global_transform.origin; var ya := a[0].heading; var yb := a[1].heading; var wa := a[0].outfit().duplicate(); var wb := a[1].outfit().duplicate()
		a[0].put(q + Vector3.UP * 0.05, yb); a[1].put(p + Vector3.UP * 0.05, ya); for s: String in ["hat", "hair", "face"]: var x: String = wa[s]; wa[s] = wb[s]; wb[s] = x
		shops.fun.shops.borrow(a[0], wa); shops.fun.shops.borrow(a[1], wb); for o in a: o.flung(Vector3.UP * 4.2); Sfx.play("city_boing", o.global_position, -2.0, 1.2)
		return
	h.put(_mouth() + Vector3.UP * 0.12, room().global_rotation.y); h.flung(room().global_basis * Vector3(0.0, 3.0, 7.5)); _poof(_mouth() + Vector3.UP * 0.3); Sfx.play("city_boing", _mouth(), 0.0, 0.9)
func _poof(p: Vector3) -> void: Sfx.play("city_puff", p, 0.0, 0.8); for i in 4: Fx.dust(world(), p + Vector3(randf_range(-0.3, 0.3), randf_range(-0.6, 0.6), randf_range(-0.3, 0.3)), Color(0.90, 0.86, 0.97))


## White ones, round the room and out of the door. They were in there since Tuesday.
func _doves(_h: Human) -> void:
	var n := 18; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Birds.bird_mesh(); mm.instance_count = n; var g := MultiMeshInstance3D.new(); g.multimesh = mm; var white := ShaderMaterial.new(); white.shader = preload("res://shaders/dove.gdshader"); g.material_override = white; g.custom_aabb = AABB(Vector3.ONE * -40, Vector3.ONE * 80); g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; room().add_child(g); var wide := room().wide * 0.5 - 0.9; var way := []
	for i in n: way.append([randf() * TAU, randf_range(0.65, 1.0), randf_range(1.95, 2.75), randf_range(-5.0, 5.0), randf_range(5.0, 11.0), 0.075 * i, randf_range(0.85, 1.15)])
	for i in 4: Sfx.play("city_wings", _mouth(), -2.0, 0.9 + 0.1 * i)
	swarm([g], 4.6, func(_i: int, t: float, _n: Node3D) -> void:
		for i in n: var w: Array = way[i]; var u := (t - float(w[5])) * float(w[6]); var p := _wing(w, u, wide); var d := _wing(w, u + 0.04, wide) - p; mm.set_instance_transform(i, Transform3D(Basis.looking_at(d if d.length_squared() > 0.000001 else Vector3.FORWARD, Vector3.UP, true).scaled(Vector3.ONE * (0.86 * clampf(u * 5.0, 0.01, 1.0) if u > 0.0 else 0.0001)), p)); mm.set_instance_custom_data(i, Color(t * 31.0 + i * 1.7, 1.0, 0.0, 0.0)))
func _wing(w: Array, u: float, wide: float) -> Vector3:		# up, once and a half round the lamps, and away over the street
	u = maxf(u, 0.0); var round_ := Vector3(MOUTH.x + sin(float(w[0]) + u * 4.4) * wide * float(w[1]), float(w[2]) + 0.12 * sin(u * 5.0 + float(w[0])), -3.6 + cos(float(w[0]) + u * 4.4) * 2.3 * float(w[1])); var p := MOUTH.lerp(round_, smoothstep(0.0, 0.75, u)); var off := smoothstep(2.1, 2.9, u); var door := Vector3(float(w[3]) * 0.35, 2.2, 0.6); p = p.lerp(door, off)
	return p + Vector3(float(w[3]), float(w[4]), 13.0) * pow(maxf(u - 2.55, 0.0), 1.35)


## Handkerchiefs, every one knotted to the next: over to whoever asked, round and round them, and in the end they all let go.
func _silk(h: Human) -> void:
	var n := 54; var all: Array[Node3D] = []; for i in n: all.append(piece("silk_%d" % (i % 6)))
	var gone_ := []; for i in n: gone_.append(Vector3(randf_range(-1, 1), randf_range(0.6, 1.8), randf_range(-1, 1)) * 2.1)
	for i in 14: act(h).at(0.05 + 0.27 * i, func() -> void: Sfx.play("city_rustle", _mouth(), -10.0, 1.0 + 0.04 * i))
	act(h).at(4.1, func() -> void: h.rig.show_off = 1.0; Sfx.play("city_wings", h.global_position + Vector3.UP, -2.0, 1.3); Fx.confetti(world(), h.global_position + Vector3.UP * 1.2))
	swarm(all, 5.3, func(i: int, t: float, g: Node3D) -> void:
		var s := minf(t, 4.1) * 3.6 - i * 0.262; g.visible = s > 0.0 and is_instance_valid(h); if not g.visible: return
		var p := _along(h, s); var d := _along(h, s + 0.10) - p; var turn := Basis(Quaternion(Vector3.UP, d.normalized())) * Basis(Vector3.UP, i * 0.7) if d.length_squared() > 0.000001 else Basis()
		if t > 4.1: var u := t - 4.1; p += gone_[i] * u + Vector3.DOWN * 4.0 * u * u; turn = turn.rotated((gone_[i] as Vector3).normalized(), u * 6.0).scaled(Vector3.ONE * clampf((1.2 - u) * 2.5, 0.01, 1.0))
		g.global_transform = Transform3D(turn, p), h)
func _along(h: Human, s: float) -> Vector3:
	var m := _mouth(); var c := h.global_position; var to := m - c; var a0 := atan2(to.x, to.z); const HIGH := 1.42; const R := 0.42; const TURNS := 5.0; var a := c + Vector3(sin(a0) * R, HIGH, cos(a0) * R); var l := maxf(m.distance_to(a) * 1.25, 1.0)
	if s < l: var u := s / l; var b := m + Vector3.UP * 1.5; var e := a + Vector3.UP * 1.1; return m * pow(1 - u, 3) + b * 3 * u * pow(1 - u, 2) + e * 3 * u * u * (1 - u) + a * pow(u, 3)
	var v := (s - l) / (TAU * R); var w := a0 + v * TAU; var low := minf(v / TURNS, 1.0); var r := R + 0.05 * sin(v * 9.0) + (0.16 * minf(v - TURNS, 1.6) if v > TURNS else 0.0); return c + Vector3(sin(w) * r, lerpf(HIGH, 0.09, low), cos(w) * r)


## In the hat there is a hat, and in that one …
func _hats(h: Human) -> void:
	const N := 7; var all: Array[Node3D] = []; var high: Array[float] = []; var y := MOUTH.y - 0.05; for i in N: var k := 1.9 * pow(0.70, i); var g := piece("topper"); all.append(g); high.append(y); y += 0.185 * k
	for i in N: act(h).at(0.02 + 0.30 * i, func() -> void: Sfx.play("pop", _mouth() + Vector3.UP * (high[i] - MOUTH.y), 0.0, 0.62 * pow(1.155, i)); Fx.burst(world(), at(MOUTH.x, high[i] + 0.1, MOUTH.z), 8, 0.5, Vector2(0.03, 0.03), 1.6, 70.0, [Color(1.0, 0.85, 0.3), Color(1, 1, 1)], -4.0, true))
	act(h).at(2.75, func() -> void: Sfx.play("dump_squeak", at(MOUTH.x, y, MOUTH.z), 0.0, 2.2); word("boo", at(MOUTH.x, y + 0.15, MOUTH.z), Color(1.0, 0.9, 0.95), 0.6, 1.2)).at(3.45, func() -> void: Sfx.play("slurp", _mouth(), 0.0, 1.3)).at(3.95, func() -> void: Sfx.play("gulp", _mouth(), 2.0, 0.8); Fx.dust(world(), _mouth(), Color(0.86, 0.80, 0.94)))
	swarm(all, 4.0, func(i: int, t: float, g: Node3D) -> void:
		var k := 1.9 * pow(0.70, i); var u := t - 0.02 - 0.30 * i; g.visible = u > 0.0; if not g.visible: return
		var up := 1.0 - exp(-u * 9.0) * cos(u * 24.0); var in_ := smoothstep(0.0, 1.0, (t - 3.35 - 0.05 * (N - i)) / 0.35); var lean := 0.035 * sin(t * 3.1 + i * 0.6) * i; g.global_transform = room().global_transform * Transform3D((Basis(Vector3.FORWARD, lean) * Basis(Vector3.UP, 0.5 * sin(t * 1.3 + i))).scaled(Vector3.ONE * k * (0.35 + 0.65 * minf(up, 1.15)) * (1.0 - 0.7 * in_)), Vector3(MOUTH.x + lean * 0.35 * i, lerpf(lerpf(high[maxi(i - 1, 0)], high[i], minf(up, 1.12)), MOUTH.y - 0.5, in_), MOUTH.z)))


## Soap. They are for poking.
func _bubbles() -> void:
	var g := MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var b := SphereMesh.new(); b.radius = 1.0; b.height = 2.0; b.radial_segments = 28; b.rings = 14; if _skin == null: _skin = ShaderMaterial.new(); _skin.shader = preload("res://shaders/soap.gdshader")
	b.material = _skin; mm.mesh = b; mm.instance_count = 64; g.multimesh = mm; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3.ONE * -12, Vector3.ONE * 24); g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; room().add_child(g); var all := []
	for i in 64: mm.set_instance_custom_data(i, Color(randf(), 0, 0, 0)); mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), MOUTH)); all.append({ "p": MOUTH + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), "v": Vector3(randf_range(-0.9, 0.9), randf_range(0.9, 1.9), randf_range(-0.7, 1.1)), "r": randf_range(0.05, 0.17) if i % 9 else 0.30, "born": 0.05 * i, "ends": 0.05 * i + randf_range(4.0, 10.0), "on": true })
	_soap.append({ "g": g, "all": all, "t": 0.0 })
func _soap_move(dt: float) -> void:
	for s: Dictionary in _soap.duplicate():
		s.t += dt; var t: float = s.t; var mm := (s.g as MultiMeshInstance3D).multimesh; var any := false; var top := 2.9
		for i in s.all.size():
			var b: Dictionary = s.all[i]; if not b.on: continue
			any = true; if t < float(b.born): continue
			b.v = (b.v as Vector3).lerp(Vector3(0.28 * sin(t * 0.8 + i), 0.16 + 0.10 * sin(t * 1.3 + i * 2.0), 0.22 * cos(t * 0.7 + i * 1.7)), 1.0 - exp(-dt * 1.1)); b.p += (b.v as Vector3) * dt; var pop: bool = t > float(b.ends) or b.p.y > top - float(b.r) and b.p.z < 0.0
			var w := room().global_transform * (b.p as Vector3); if not pop: for h in Human.all: var c := h.global_position; if absf(w.y - c.y - 0.95) < 1.0 + float(b.r) and Vector2(w.x - c.x, w.z - c.z).length() < 0.30 + float(b.r) and t - float(b.born) > 0.5: pop = true
			if pop: b.on = false; mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), MOUTH)); Sfx.play("pop", w, -13.0, 2.4 - 3.0 * float(b.r)); Fx.burst(world(), w, 5, 0.35, Vector2(0.02, 0.02), 0.9, 90.0, [Color(0.85, 0.95, 1.0), Color(1, 1, 1)], -3.0, true); continue
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(b.r) * clampf((t - float(b.born)) * 3.0, 0.05, 1.0)), b.p))
		if not any: _soap.erase(s); s.g.queue_free()
func frame(dt: float) -> void: if not _soap.is_empty(): _soap_move(dt)


func gone(who: int) -> void: for h: Human in _bare.duplicate(): if not is_instance_valid(h) or h.player == who: _bare.erase(h)
func shut() -> void:
	super(); _left = 0.0; for s: Dictionary in _soap: if is_instance_valid(s.g): s.g.queue_free()
	_soap.clear(); for h: Human in _bare: if plays(h): h.rig.dress()
	_bare.clear()
func save_data() -> Variant: return { "seen": seen.duplicate() }
func load_data(d: Variant) -> void:
	seen.clear(); var a: Variant = d.get("seen") if d is Dictionary else null; if a is Array: for v: Variant in a: if v is String and LASTS.has(v) and not seen.has(v): seen.append(v)
