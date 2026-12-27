class_name DumpWhiff extends Node3D
## Whoever has been in the goo smells of it for a while: a cloud goes along with them, and they are brown or green in patches. The sea, the Rinse-O-Matic or half a minute in the wind puts it right.

const FADES := 42.0				# seconds, all of it
var main: Main
var level := {}						# Human -> how much, 0 to 1
var green := {}
var showers: Array = []			# [middle of the plate, Callable: is it on]
var _cloud := {}
var _film := {}
var _worn := {}
var _told := {}
var _trying := true


func setup(m: Main) -> void: main = m; _try_on()
## Each player wears it once while the world is still loading, with nothing on it: otherwise the first one to fall in would wait for the graphics chip.
func _try_on() -> void:
	while Human.all.is_empty(): await get_tree().process_frame
	for h in Human.all: if not _film.has(h): _ready_for(h); (_film[h] as ShaderMaterial).set_shader_parameter("dirt", 0.0); (_cloud[h] as Node3D).position = h.global_position + Vector3.DOWN * 40.0; _wear(h, true)
	DumpGoo.burst(main.world, Human.all[0].global_position + Vector3.DOWN * 40.0, 1, 0.2, 0.05, 1.0, 10.0)
	for i in 6: await get_tree().process_frame
	_trying = false
func _ready_for(h: Human) -> void: _cloud[h] = _puffs(); _film[h] = ShaderMaterial.new(); (_film[h] as ShaderMaterial).shader = preload("res://shaders/dump_film.gdshader")
func of(h: Human) -> float: return float(level.get(h, 0.0))
func add(h: Human, much: float, is_green := false) -> void:
	if not is_instance_valid(h): return
	if of(h) < 0.05: green[h] = is_green
	level[h] = minf(of(h) + much, 1.0)
func clean(h: Human) -> void: if level.has(h): level[h] = 0.0


func _physics_process(dt: float) -> void:
	for h in Human.all:
		var p := h.global_position; var goo := DumpGoo.now.pool(p) if DumpGoo.now else {}
		if not goo.is_empty() and p.y < goo.top - 0.25:
			if of(h) < 0.3 and not _told.has(h): _told[h] = true; main.ui.tell(h.player, "You smell. The sea helps. So does the shower by the loos.", 5.0)
			if not level.has(h) or of(h) < 0.05: green[h] = goo.kind == "green"
			add(h, dt * 0.55, goo.kind == "green"); continue
		if not level.has(h): continue
		var fast := 1.0 / FADES
		if h.state == Human.SWIM: fast = 0.9
		for q: Array in showers: if (q[1] as Callable).call() and Vector2(p.x - q[0].x, p.z - q[0].z).length() < 1.35 and absf(p.y - q[0].y) < 1.6: fast = 0.8; if of(h) > 0.0 and of(h) - fast * dt <= 0.0: main.ui.tell(h.player, "Squeaky clean. For now.", 3.0); Sfx.play("dump_squeak", p, -4.0)
		level[h] = of(h) - fast * dt
		if of(h) <= 0.0: level.erase(h); _told.erase(h)


func _process(_dt: float) -> void:
	for h: Variant in _cloud.keys(): if not is_instance_valid(h): _cloud[h].queue_free(); _cloud.erase(h); _film.erase(h); _worn.erase(h); level.erase(h)
	if _trying: return
	for h in Human.all:
		var on := of(h) > 0.02
		if not on:
			if _worn.has(h): _wear(h, false)
			if _cloud.has(h): _cloud[h].visible = false
			continue
		if not _cloud.has(h): _ready_for(h)
		var g: MultiMeshInstance3D = _cloud[h]; g.visible = of(h) > 0.12; g.global_position = h.get_global_transform_interpolated().origin + Vector3.UP * 1.0; var film: ShaderMaterial = _film[h]; film.set_shader_parameter("dirt", clampf(of(h), 0.0, 1.0)); var c: Array = DumpGoo.GREEN if green.get(h, false) else DumpGoo.BROWN; film.set_shader_parameter("tone", (c[0] as Color).lerp(c[1], 0.45)); film.set_shader_parameter("light_tone", (c[1] as Color).lerp(c[2], 0.25))
		(g.material_override as ShaderMaterial).set_shader_parameter("tone", Color(0.40, 0.62, 0.10) if green.get(h, false) else Color(0.52, 0.56, 0.12))
		if not _worn.has(h) or Engine.get_process_frames() % 45 == 0: _wear(h, true)


## Over whatever the Human is made of just now; not over the tongue, not over what has a skin of its own.
func _wear(h: Human, on: bool) -> void:
	for g: MeshInstance3D in h.rig.find_children("*", "MeshInstance3D", true, false):
		if on and g.material_overlay == null and g.skin != null: g.material_overlay = _film[h]
		elif not on and g.material_overlay == _film.get(h): g.material_overlay = null
	if on: _worn[h] = true
	else: _worn.erase(h)


func _puffs() -> MultiMeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2.ONE; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = 13
	for i in 13: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(fposmod(i * 0.23, 1.0), 0.85 if i < 5 else 0.70 if i < 8 else 0.055, 1.5 if i < 5 else 0.75, 0.0 if i < 5 else 1.0 if i < 8 else 2.0))
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/dump_stink.gdshader"); m.render_priority = 2; m.set_shader_parameter("thick", 1.9); var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = m; g.top_level = true; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.custom_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 8, 8)); add_child(g); return g
