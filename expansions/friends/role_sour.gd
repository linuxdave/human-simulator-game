class_name RoleSour extends FriendRole
## The sour test. There are three kinds of drops, one after the other: the green one drips, the red one jumps, the blue one hiccups. Each goes on for a while, and whoever takes all three has all three. The thing on the counter shows how brave somebody is.
const LASTS := 28.0
const MOST := 10
const TINT := [Color(0.66, 0.96, 0.10), Color(1.0, 0.34, 0.20), Color(0.36, 0.70, 1.0)]
const FIRST := ["The green one drips. Do not look down.", "The red one goes up. Mind the lamp.", "The blue one goes hic. You will see. Hic."]
const COUNT := { 3: "Three. My cat stops at three.", 5: "Five. Your ears are smoking.", 7: "Seven. Can you still see me?", 9: "Nine. I am going to need a bigger tube.", 10: "TEN. You are a lemon now. Officially." }
const PINK := Color(0.93, 0.28, 0.38)
const LIME := preload("res://shaders/lime_tongue.gdshader")
const TONGUE := preload("res://shaders/tongue.gdshader")
var brave: Array[int] = [0, 0]	# drops in a row
var best: Array[int] = [0, 0]	# and the most there ever were
var left := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]		# for how long each kind still works in whom
var _next: Array[int] = [0, 0]
var _hang: Array[MeshInstance3D] = [null, null]
var _lag: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hic: Array[float] = [0.0, 0.0]
var _drip: Array[float] = [0.0, 0.0]
var _stood: Array[bool] = [true, true]
var _meter: Node3D
var _juice: Array[MeshInstance3D] = []
var _shown: Array[float] = [0.0, 0.0]
var _signs: Array[Label3D] = []


func ask(h: Human) -> String: return "Try a sour drop" if brave[h.player] == 0 else "One more! (%d so far)" % brave[h.player]
func start(h: Human) -> void:
	var who := h.player; var kind := _next[who] % 3; _next[who] += 1; var k := keeper(); k.perform("talk", 1.5, 1.4, h.global_position); k.mood("cheeky", 3.0); if brave[who] < 3 and kind < 3: k.speak(FIRST[kind], 3.0)
	var drop := piece("drop_%d" % kind); drop.scale = Vector3.ONE * 1.7; Sfx.play("city_rustle", k.global_position + Vector3.UP, -6.0, 1.5)
	act(h).at(0.35, func() -> void: h.rig.gape = 0.9; fly(drop, k.hand() + Vector3.UP * 0.1, func() -> Vector3: return h.rig.mouth_point(), 0.55, 0.45, _down.bind(h, kind))).at(1.2, func() -> void: pass)


## It is in the mouth.
func _down(h: Human, kind: int) -> void:
	if not plays(h): return
	var who := h.player; brave[who] += 1; left[who][kind] = LASTS; var m := h.rig.mouth_point(); Sfx.play("gulp", m, -2.0, 1.15); Sfx.play("fizz", m, -8.0, 1.2); Fx.burst(world(), m, 26, 0.7, Vector2(0.045, 0.045), 2.6, 70.0, [TINT[kind], Color.WHITE], -6.0, true); h.rig.kick(1.6); if h.camera: h.camera.shake(0.18)
	var k := keeper(); k.perform("laugh_big" if brave[who] % 2 else "happy", 2.6, 1.0, h.global_position); k.mood("proud", 2.6); if COUNT.has(brave[who]): k.speak(COUNT[brave[who]], 3.6)
	word(str(brave[who]), h.global_position + Vector3.UP * 2.1, TINT[kind], 1.8)
	match kind:
		0: _lime(h, true)
		1: _stood[who] = false; h.floor_snap_length = 0.0; h.velocity.y = 6.4; h._bounce = 0.5; Sfx.play("city_boing", h.global_position, -2.0, 1.1)
		2: _hic[who] = 0.5
	if brave[who] > best[who]: best[who] = brave[who]; shops.keep()
	if brave[who] >= MOST: brave[who] = 0; Sfx.play("city_ring", at(0.15, 1.9, -5.4)); Sfx.play("city_clap", h.global_position); Fx.confetti(world(), h.global_position + Vector3.UP * 2.0); if _meter: Fx.burst(world(), _meter.global_position + Vector3.UP * 0.9, 90, 1.2, Vector2(0.06, 0.06), 4.0, 40.0, [TINT[0], Color(0.85, 1.0, 0.4)], -7.0, true)


func going() -> bool: return super() or left.any(func(a: Array) -> bool: return a.max() > 0.0)
func tick(dt: float) -> void:
	for h in Human.all:
		if not is_instance_valid(h) or h.player > 1: continue
		var who := h.player; var l: Array = left[who]; if brave[who] > 0 and not within(h, 24.0) and l.max() <= 0.0: brave[who] = 0
		for i in 3: if l[i] > 0.0: l[i] -= dt; if l[i] <= 0.0: l[i] = 0.0; _over(h, i)
		var on := h.is_on_floor(); if l[1] > 0.0 and h.state == Human.WALK and _stood[who] and not on and h.velocity.y > 5.0 and h.velocity.y < 10.5: _up(h)
		_stood[who] = on
		if l[2] > 0.0: _hic[who] -= dt; if _hic[who] <= 0.0: _hic[who] = randf_range(0.9, 2.1); _hiccup(h)
func _up(h: Human) -> void: h.velocity.y = 14.6; h._bounce = 0.6; h.floor_snap_length = 0.0; h.flapped = false; h.rig.show_off = 1.0; Sfx.play("city_boing", h.global_position, 0.0, randf_range(1.2, 1.4)); Fx.burst(world(), h.global_position + Vector3.UP * 0.1, 26, 0.7, Vector2(0.06, 0.06), 2.6, 80.0, [TINT[1], Color(1.0, 0.8, 0.3)], -4.0, true)
func _hiccup(h: Human) -> void:
	var m := h.rig.mouth_point(); Sfx.play("hiccup", m, -1.0, randf_range(1.0, 1.35)); h.rig.gape = 0.22; h.rig.kick(1.0); Fx.burst(world(), m, 5, 1.7, Vector2(0.10, 0.10), 0.9, 35.0, [Color(0.75, 0.92, 1.0, 0.85), Color(0.55, 0.80, 1.0, 0.8)], 1.1, true); word("hic", m + Vector3.UP * 0.35, TINT[2], 0.75, 1.0)
	if h.state == Human.WALK and h.is_on_floor() and not h.tongue.swinging(): _stood[h.player] = false; h.floor_snap_length = 0.0; h.velocity.y = 4.4; h._bounce = 0.25
func _over(h: Human, kind: int) -> void:
	Sfx.play("pop", h.rig.mouth_point(), -6.0, 0.8); if kind == 0: _lime(h, false)
	if left[h.player].max() <= 0.0: tell(h, "The sour is gone. You are sweet again.", 2.6)


## The tongue hangs out, green and dripping; and the real one is green as well.
func _lime(h: Human, on: bool) -> void:
	var who := h.player; if is_instance_valid(h.tongue) and h.tongue.mat: h.tongue.mat.shader = LIME if on else TONGUE
	if _hang[who]: _hang[who].queue_free(); _hang[who] = null
	if not on: return
	var g := MeshInstance3D.new(); g.top_level = true; g.mesh = Tongue._tube(); g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; var m := ShaderMaterial.new(); m.shader = LIME; g.material_override = m; g.custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000); h.rig.add_child(g); g.global_transform = Transform3D(); _hang[who] = g; _lag[who] = Vector3.ZERO
func frame(dt: float) -> void:
	for h in Human.all:
		var who := h.player; if who > 1 or _hang[who] == null: continue
		var g := _hang[who]; g.visible = not h.tongue.busy() and h.state != Human.PREY; var a := h.rig.mouth_point(); var f := h.rig.mouth_forward(); var t := shops._t; var v := h.velocity * -0.022; _lag[who] = _lag[who].lerp(v.limit_length(0.22), 1.0 - exp(-dt * 7.0)); var sway := h.rig.global_basis.x * 0.035 * sin(t * 2.1) + _lag[who]
		var m := g.material_override as ShaderMaterial; m.set_shader_parameter("p0", a - f * 0.03); m.set_shader_parameter("p1", a + f * 0.16 + Vector3.UP * 0.015); m.set_shader_parameter("p2", a + f * 0.20 + Vector3.DOWN * 0.13 + sway * 0.5); m.set_shader_parameter("p3", a + f * 0.155 + Vector3.DOWN * (0.33 + 0.02 * sin(t * 3.3)) + sway)
		_drip[who] -= dt; if g.visible and _drip[who] <= 0.0: _drip[who] = randf_range(0.18, 0.42); Fx.burst(world(), a + f * 0.155 + Vector3.DOWN * 0.40 + sway, 2, 0.8, Vector2(0.035, 0.05), 0.15, 25.0, [TINT[0], Color(0.82, 1.0, 0.25)], -8.0, true)
	if _meter == null: return
	for who in 2:
		var want := float(brave[who]) / MOST; if absf(_shown[who] - want) > 0.0005: _shown[who] = move_toward(_shown[who], want, dt * 0.35)
		_juice[who].scale.y = maxf(_shown[who], 0.012) * 0.60; _signs[who].text = str(brave[who]) if brave[who] else ""; _signs[who + 2].text = "best %d" % best[who] if best[who] else ""


# ---- the thing on the counter --------------------------------------------------------------------------------------------
func open() -> void:
	_meter = Node3D.new(); _meter.position = Vector3(0.10, 1.045, -5.52); room().add_child(_meter); _meter.add_child(piece("sour", false)); _juice.clear(); _signs.clear(); var clear := glass()
	for who in 2:
		var x := -0.15 if who == 0 else 0.15; var j := piece("juice"); j.position = Vector3(x, 0.105, 0.020); _meter.add_child(j); _juice.append(j); var tube := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.0415; c.bottom_radius = 0.0415; c.height = 0.655; c.radial_segments = 32; c.cap_top = false; c.cap_bottom = false; tube.mesh = c; tube.material_override = clear; tube.layers = NibbleShops.LAYER; tube.position = Vector3(x, 0.430, 0.020); tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _meter.add_child(tube)
	for i in 4: var who := i % 2; var l := label("", 0.085 if i < 2 else 0.036, COLOR[who]); l.position = Vector3((-0.15 if who == 0 else 0.15) - (0.085 if i < 2 else 0.0), 0.60 if i < 2 else 0.052, -0.029 if i < 2 else 0.128); l.outline_size = 14; l.outline_modulate = Color(0.10, 0.07, 0.10); _meter.add_child(l); _signs.append(l)
static func glass() -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.86, 0.95, 1.0, 0.17); m.roughness = 0.04; m.metallic_specular = 0.9; m.rim_enabled = true; m.rim = 0.5; return m
func shut() -> void: super(); if _meter: _meter.queue_free(); _meter = null; _juice.clear(); _signs.clear()
func gone(who: int) -> void:
	left[who] = [0.0, 0.0, 0.0]; brave[who] = 0; if is_instance_valid(_hang[who]): _hang[who].queue_free()
	_hang[who] = null
func save_data() -> Variant: return { "best": best.duplicate() }
func load_data(d: Variant) -> void: best = pair(d.get("best") if d is Dictionary else null, MOST)
