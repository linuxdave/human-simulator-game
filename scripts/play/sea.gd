class_name Sea extends Node3D
## What lives in the bay besides Mildred: small fish in the shallows, and two sharks, who are lonely. They come to whoever is swimming, and would like to be friends.

var main: Main
var world: World
var beasts: Array[Beast] = []
var _greeted := 0.0
var _shoals: Array[ShaderMaterial] = []


func setup(m: Main) -> void:
	main = m; world = m.world
	for d: Dictionary in Data.read("sea").herd: var b := Beast.make(d, Vector3(d.at[0], world.terrain.sea - 0.6, d.at[1]), world, m.human); b.set_meta("far", b.roam); add_child(b); beasts.append(b)
	for q: Array in Data.read("sea").shoals: _shoal(Vector3(q[0], world.terrain.sea, q[1]), q[2], q[3])


func _shoal(at: Vector3, wide: float, many: int) -> void:
	var g := MultiMeshInstance3D.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = Packs.mesh("sea", "small_fish"); m.instance_count = many; for i in many: m.set_instance_transform(i, Transform3D())
	g.multimesh = m; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/shoal.gdshader"); var own := m.mesh.surface_get_material(0) as StandardMaterial3D
	s.set_shader_parameter("skin", own.albedo_texture if own and own.albedo_texture else load("res://assets/sea/textures/small_fish.webp")); s.set_shader_parameter("middle", at); s.set_shader_parameter("wide", wide); s.set_shader_parameter("low", -maxf(depth(at) - 0.4, 0.5)); s.set_shader_parameter("high", -0.30); g.material_override = s; g.custom_aabb = AABB(at - Vector3(wide * 2.4, 6.0, wide * 2.4), Vector3(wide * 4.8, 7.0, wide * 4.8)); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.visibility_range_end = 75.0; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(g); _shoals.append(s)


func _process(_dt: float) -> void:
	for s in _shoals:
		for i in 2: var h: Human = Human.all[i] if i < Human.all.size() else null; s.set_shader_parameter("who_a" if i == 0 else "who_b", h.global_position + Vector3.UP * 0.5 if h else Vector3(0, 900, 0))


func depth(p: Vector3) -> float: return world.terrain.sea - world.terrain.height_at(p.x, p.z)
func _physics_process(dt: float) -> void:
	_greeted = maxf(_greeted - dt, 0.0); if Engine.get_physics_frames() % 60 != 0: return
	for b in beasts:
		if b.rider or b.state == Beast.HELD: continue
		var who: Human = null; var flee := false; for h in Human.all: if world.deep and world.deep.hunted(h): flee = flee or h.global_position.distance_to(b.global_position) < 70.0
		if flee: b.middle = b._home; b.roam = float(b.get_meta("far")); b.hurry = 4.0; b._goal = b._home; b._go(Beast.WALK, 3.0); continue		# they know what is down there
		for h in Human.all: if h.state == Human.SWIM and depth(h.global_position) > 1.5 and h.global_position.distance_to(b._home) < 95.0: who = h
		b.middle = who.global_position if who else b._home; b.roam = 6.5 if who else float(b.get_meta("far")); b.hurry = 1.0
		if who and b.state in [Beast.REST, Beast.GRAZE, Beast.WALK]:		# somebody is swimming over there!
			var way := b.global_position - who.global_position; way.y = 0.0; if way.length() > 12.0: b.hurry = 3.5; b._goal = who.global_position + way.normalized() * 4.0; b._go(Beast.WALK, 3.0)
		if who and _greeted <= 0.0 and b.global_position.distance_to(who.global_position) < 11.0: _greeted = randf_range(5.0, 9.0); b.say(b.k.say[randi() % b.k.say.size()], 2.6)
