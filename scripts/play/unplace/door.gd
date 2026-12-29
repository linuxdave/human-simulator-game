class_name UnDoor extends Node3D
## A door that stands by itself. Seen from behind it is only a door, and nobody is at home. Seen from the front there is somewhere else in it, and whoever walks through is there.
## Its front is +z. Every door has a twin; one always comes out of that one's front. In the bay there is one of them, deep in the woods, and it is not lit like the others.

const SLOW := 1.25				# seconds until it is quite dark, and as many until it is light again: nobody is thrown into anything
const DARK := Color(0.050, 0.028, 0.056)
const SWING := 1.7				# seconds the door takes
const STAYS := 7.0				# and how long it waits for somebody
const BRIGHT := { "woods": 6.5, "sky": 4.0, "foyer": 2.8, "wings": 2.4, "bed": 2.4 }		# how much light comes out of each picture; the others need no help
var id := ""
var twin: UnDoor
var main: Main
var bay := false				# stands out in the woods, in the light of the bay
var open := 0.0
var want := 0.0
var says := "Open the door"
var _leaf: Node3D
var _pane: MeshInstance3D
var _sight: ShaderMaterial
var _eyes: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _shut: CollisionShape3D
var _stay := 0.0
var _last := {}					# player -> how far before the door they were a moment ago
var _going := {}				# player -> true while it gets dark for them
var _t := randf() * 20.0
var _look := Vector3(0, 0, 1)


## what: the picture of the place it leads to, assets/unplace/view_<what>.webp
static func make(what: String, at: Vector3, yaw: float, m: Main, in_bay := false) -> UnDoor:
	var d := UnDoor.new(); d.name = "DoorTo" + what.to_pascal_case(); d.position = at; d.rotation.y = deg_to_rad(yaw); d.main = m; d.bay = in_bay; d._build(what); return d


func _build(what: String) -> void:
	var o := { "tile": 0.55 }; add_child(UnKit.cast("door_frame", Vector3.ZERO, 1.0, o)); _leaf = Node3D.new(); _leaf.position = Vector3(-0.55, 0.045, 0.095); add_child(_leaf); _leaf.add_child(UnKit.cast("door_leaf", Vector3.ZERO, 1.0, o))
	var ball := SphereMesh.new(); ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 40; ball.rings = 20
	for side: float in [1.0, -1.0]: var e := MeshInstance3D.new(); e.mesh = ball; e.material_override = UnKit.cloth("un_eye", { "iris": Color(0.42, 0.62, 0.50), "wide": 0.74 }); e.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; e.position = Vector3(0.55, 1.52, 0.006 * side); e.scale = Vector3.ONE * 0.054; e.set_meta("side", side); _leaf.add_child(e); _eyes.append(e)
	var q := QuadMesh.new(); q.size = Vector2(1.13, 2.27); q.center_offset = Vector3(0, 1.17, 0); _pane = MeshInstance3D.new(); _pane.name = "Elsewhere"; _pane.mesh = q; _pane.position.z = -0.03; _pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _pane.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; _pane.visible = false; _sight = ShaderMaterial.new(); _sight.shader = preload("res://shaders/un_door.gdshader"); var p := UnKit.HOME + "view_" + what + ".webp"
	if ResourceLoader.exists(p): _sight.set_shader_parameter("view", UnKit.fetch(p))
	_sight.set_shader_parameter("gain", float(BRIGHT.get(what, 2.1)))
	_pane.material_override = _sight; add_child(_pane); _light = OmniLight3D.new(); _light.position = Vector3(0, 1.35, 0.35); _light.omni_range = 6.5; _light.light_color = Color(1.0, 0.70, 0.56) if bay else Color(1.0, 0.86, 0.66); _light.light_energy = 0.0; _light.visible = false; add_child(_light)
	var b := StaticBody3D.new(); b.name = "Frame"; b.collision_layer = 1; b.set_meta("surface", "wood"); for s: Array in [[Vector3(0.69, 1.2, 0), Vector3(0.24, 2.4, 0.26)], [Vector3(-0.69, 1.2, 0), Vector3(0.24, 2.4, 0.26)], [Vector3(0, 2.62, 0), Vector3(1.7, 0.46, 0.36)], [Vector3(0, 0.012, 0), Vector3(1.7, 0.09, 0.46)]]: var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s[1]; c.shape = x; c.position = s[0]; b.add_child(c)
	add_child(b); var l := StaticBody3D.new(); l.name = "Shut"; l.collision_layer = 1; l.set_meta("surface", "wood"); _shut = CollisionShape3D.new(); var y := BoxShape3D.new(); y.size = Vector3(1.10, 2.28, 0.07); _shut.shape = y; _shut.position = Vector3(0, 1.18, 0.09); l.add_child(_shut); add_child(l)
	if bay: _hum()
	for g: Node in find_children("*", "VisualInstance3D", true, false): (g as VisualInstance3D).layers = 1 if bay else Unplace.OWN
	_light.light_cull_mask = 0xFFFFF & ~Unplace.OWN if bay else Unplace.OWN; add_to_group("usable")


## Somebody is humming behind it.
func _hum() -> void:
	var a := AudioStreamPlayer3D.new(); a.name = "Hum"; var n: AudioStream = load("res://assets/sounds/un_door_near.ogg").duplicate(); n.set("loop", true); a.stream = n; a.bus = "SFX"; a.unit_size = 3.2; a.max_distance = 34.0; a.volume_db = -5.0; a.autoplay = true; a.position = Vector3(0, 1.4, 0); add_child(a)


# ---- opening it -------------------------------------------------------------------------------------------------------------
func _before(h: Human) -> bool: return to_local(h.global_position).z > 0.0
func can_use(h: Human) -> bool: var p := to_local(h.global_position); return h.state == Human.WALK and not _going.has(h.player) and Vector2(p.x, p.z).length() < 2.3 and absf(p.y) < 1.8 and (want < 0.5 or p.z < 0.0)
func use_text() -> String: var h := UnStory.nearest(global_position, 4.0); return says if h == null or _before(h) else "Knock"
func use(h: Human) -> void:
	if not _before(h): Sfx.play("city_knock", global_position, 0.0, 0.85); UnStory.said(main, h, ["Nobody is at home on this side.", "You knock. Somebody on the front knocks back.", "It is only the back of a door. It looks a little embarrassed."][randi() % 3], 3.2); return
	unlock()
func unlock(secs := STAYS) -> void:
	if want < 0.5: Sfx.play("city_door", global_position, 0.0, 0.72)
	want = 1.0; _stay = secs


func _process(dt: float) -> void:
	_t += dt; var h := UnStory.nearest(global_position, 9.0); if h and to_local(h.global_position).length() < 3.2 and want > 0.5: _stay = maxf(_stay, 1.2)
	if want > 0.5: _stay -= dt; if _stay <= 0.0 and _going.is_empty(): want = 0.0
	open = move_toward(open, want, dt / SWING); var s := smoothstep(0.0, 1.0, open); _leaf.rotation.y = -deg_to_rad(101.0) * s + 0.006 * sin(_t * 0.8) * (1.0 - s); _pane.visible = open > 0.004; _light.visible = open > 0.01; _light.light_energy = 2.3 * s; _pane.set_instance_shader_parameter("open", open); _shut.set_deferred("disabled", open > 0.06)
	if _pane.visible: _sight.set_shader_parameter("tone", _hour())
	var way := Vector3(0.25 * sin(_t * 0.4), 0.12 * sin(_t * 0.31), 1.0)
	for e in _eyes:
		var side: float = e.get_meta("side"); var w := way
		if h: var g := _leaf.global_transform.affine_inverse() * h.mouth() - e.position; w = Vector3(clampf(g.x / maxf(absf(g.z), 0.5), -0.75, 0.75), clampf(g.y / maxf(absf(g.z), 0.5), -0.6, 0.6), 1.0) if g.z * side > 0.0 else Vector3(0.0, 0.0, 1.0)
		_look = _look.lerp(w, 1.0 - exp(-dt * 6.0)) if side > 0.0 or bay else _look; var f := Vector3(_look.x, _look.y, side).normalized(); e.basis = Basis.looking_at(f, Vector3.UP, true).scaled(Vector3.ONE * 0.054)
## The picture of the woods was taken by day. At night there is less in it.
func _hour() -> Vector3:
	if bay or main == null or twin == null or not twin.bay: return Vector3.ONE if bay or not UnStory.kept().up else Vector3(0.34, 0.32, 0.56)
	var m: Mood = main.world.mood; var k := clampf(m.sun.light_energy / 2.0, 0.0, 1.0); return Vector3(0.05, 0.07, 0.13).lerp(Vector3.ONE, 0.0 if m.night else maxf(k, 0.25))


# ---- going through -----------------------------------------------------------------------------------------------------------------
func _physics_process(dt: float) -> void:
	for h: Human in Human.all:
		if _going.has(h.player): h.global_position -= global_basis.z * 0.30 * dt; continue		# one drifts on a little
		var p := to_local(h.global_position); if p.length_squared() > 36.0: _last.erase(h.player); continue
		var was: float = _last.get(h.player, p.z); _last[h.player] = p.z; if open > 0.55 and was > 0.10 and p.z <= 0.10 and absf(p.x) < 0.62 and p.y > -0.6 and p.y < 1.9: go(h)
func go(h: Human) -> void:
	if twin == null or _going.has(h.player): return
	_going[h.player] = true; h.tongue.let_go(); h.velocity = Vector3.ZERO; h.set_physics_process(false); _stay = maxf(_stay, SLOW + 1.0); Sfx.play("un_door_out" if twin.bay else "un_door_in", global_position, 2.0)
	if main == null or main.ui == null: _through(h); return
	main.ui.cut(_through.bind(h), DARK, SLOW, h.player if main.duo and main.duo.on() else -1)
func _through(h: Variant) -> void:
	if not is_instance_valid(h): _going.clear(); return
	var o: Human = h; _going.erase(o.player); _last.erase(o.player); o.set_physics_process(true); var z := twin.global_basis.z; twin.open = 1.0; twin.unlock(2.2); o.put(twin._step(z), atan2(z.x, z.z))
	if twin._last.has(o.player): twin._last.erase(o.player)
	if o.camera: o.camera.snap()
## Where one comes out of it: a step and a half before it, on whatever is there.
func _step(z: Vector3) -> Vector3:
	var p := global_position + z * 1.55; var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p - Vector3.UP * 1.2, 1)); return hit.position + Vector3.UP * 0.06 if not hit.is_empty() else p + Vector3.UP * 0.10
