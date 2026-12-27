class_name DumpLife extends Node3D
## What moves by itself: the arms that go round in the tanks, the screws, the belt, the digger; smells, flies and gulls. The crowds of small things are worked out by their shaders and cost the processor nothing.

const ROUND := 0.055				# radians a second: the arms of the tanks. One can stand on them.
const AWAKE := 170.0				# nothing turns when nobody is this near
var main: Main
var works: DumpWorks
var arms: Array[AnimatableBody3D] = []
var screws: Array[MeshInstance3D] = []
var lift: StaticBody3D				# the screws once more, as something to stand on: whatever lies on it goes up
var digger: MeshInstance3D
var _t := 0.0


func setup(m: Main, w: DumpWorks, heaps: Dictionary) -> void:
	main = m; works = w; _arms(); _screws(); _belt(); _smells(heaps); _gulls(); _flames(); _sounds()
	digger = works.picture("digger_top"); digger.transform = works.spot("digger"); add_child(digger)


func _arms() -> void:
	for i in works.plan.at.clarifier.size():
		var b := AnimatableBody3D.new(); b.name = "Arm%d" % i; b.collision_layer = 1; b.collision_mask = 0; b.sync_to_physics = true; b.position = works.spot("clarifier", i).origin; b.rotation.y = 0.7 + i * 2.1; b.add_child(works.picture("skimmer")); works.fill(b, "skimmer"); add_child(b); arms.append(b)


func _screws() -> void:
	var t := works.spot("headworks"); var tilt := atan2(-9.0, 5.0)
	for x: float in [-2.4, 0.0, 2.4]: var g := works.picture("screw", 130.0); g.transform = t * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(x, 3.18, -4.5)); g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(g); screws.append(g)
	var b := StaticBody3D.new(); b.name = "ScrewLift"; b.collision_layer = 1; b.collision_mask = 0; b.transform = t; b.constant_linear_velocity = t.basis * Vector3(0, 5.0, -9.0).normalized() * 1.7; add_child(b); lift = b
	for x: float in [-2.4, 0.0, 2.4]: var s := CylinderShape3D.new(); s.radius = 0.86; s.height = 9.6; var c := CollisionShape3D.new(); c.shape = s; c.transform = Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(x, 3.18, -4.5)); b.add_child(c)
	for x: float in [-3.5, -1.2, 1.2, 3.5]: var s := BoxShape3D.new(); s.size = Vector3(0.52 if absf(x) < 2.0 else 0.24, 9.9, 0.3); var c := CollisionShape3D.new(); c.shape = s; c.transform = Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(x, 3.68 - 0.12, -4.5)); b.add_child(c)
	# round things would roll back down: over the screws whatever is loose is pulled up the slope, as the blades would push it
	var up := t.basis * Vector3(0, 5.0, -9.0).normalized(); var out := t.basis * Vector3(0, 9.0, 5.0).normalized(); var a := Area3D.new(); a.name = "ScrewPull"; a.collision_layer = 0; a.collision_mask = 4; a.monitorable = false; a.gravity_space_override = Area3D.SPACE_OVERRIDE_REPLACE; var pull := up * 5.0 - out * 13.0; a.gravity = pull.length(); a.gravity_direction = pull.normalized(); a.linear_damp_space_override = Area3D.SPACE_OVERRIDE_COMBINE; a.linear_damp = 2.6; a.transform = t * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, 3.18, -4.5) + Vector3(0, 9.0, 5.0).normalized() * 1.25); var s := BoxShape3D.new(); s.size = Vector3(7.0, 9.8, 1.6); var c := CollisionShape3D.new(); c.shape = s; a.add_child(c); add_child(a)


## The belt, and what lies on it.
func _belt() -> void:
	var t := works.spot("conveyor"); var road := PackedVector3Array([Vector3(0.3, 0.86, 0), Vector3(0.6, 0.98, 0), Vector3(7.2, 3.62, 0), Vector3(19.6, 3.62, 0), Vector3(20.5, 3.0, 0), Vector3(20.9, 1.3, 0)])
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var line := [Vector3(0.42, 0.72, 0), Vector3(0.60, 0.93, 0), Vector3(7.2, 3.61, 0), Vector3(19.5, 3.61, 0), Vector3(19.70, 3.42, 0)]; var v := 0.0
	for i in line.size() - 1:
		var a: Vector3 = line[i]; var b: Vector3 = line[i + 1]; var l := a.distance_to(b); var n := (b - a).normalized().cross(Vector3.BACK) * -1.0; if n.y < 0.0: n = -n
		for q: Array in [[a, -0.5, v], [b, -0.5, v + l], [b, 0.5, v + l], [a, -0.5, v], [b, 0.5, v + l], [a, 0.5, v]]: s.set_normal(n); s.set_tangent(Plane(0, 0, 1, 1)); s.set_uv(Vector2(q[1] + 0.5, q[2])); s.add_vertex(q[0] + Vector3(0, 0, q[1] * 1.06))
		v += l
	var g := MeshInstance3D.new(); g.mesh = s.commit(); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/dump_belt.gdshader"); for k: String in ["book_color", "book_surface"]: m.set_shader_parameter(k, works.look.get_shader_parameter(k))
	g.material_override = m; g.transform = t; g.visibility_range_end = 160.0; g.set_meta("asset", "belt"); add_child(g)
	var things: ShaderMaterial = load("res://assets/landfill/things.tres"); var world_road := PackedVector3Array(); for p in road: world_road.append(t * p)
	var load_ := ["bag", "bag_blue", "carton", "bottle_a", "soda_a", "teddy", "carrier_a", "tin_a", "pizza", "bag_white", "jug", "swirl", "bucket", "bag_yellow", "news_a", "football"]; var r := RandomNumberGenerator.new(); r.seed = 5
	for i in load_.size():
		var ride := ShaderMaterial.new(); ride.shader = preload("res://shaders/dump_ride.gdshader"); for k: String in ["book_color", "book_surface", "dirt"]: ride.set_shader_parameter(k, things.get_shader_parameter(k))
		ride.set_shader_parameter("road", world_road); ride.set_shader_parameter("pace", 0.9); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = load("res://assets/landfill/mesh/one_%s.res" % load_[i]); mm.instance_count = 2
		var high := mm.mesh.get_aabb().size.y * 0.5
		for j in 2: mm.set_instance_transform(j, Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(0, high - 0.02, 0))); mm.set_instance_custom_data(j, Color((i + j * load_.size() + r.randf_range(-0.2, 0.2)) / (load_.size() * 2.0), r.randf_range(-0.22, 0.22), 0, 0))
		var c := MultiMeshInstance3D.new(); c.multimesh = mm; c.material_override = ride; c.custom_aabb = AABB(t.origin - Vector3(3, 1, 3), Vector3(28, 8, 6)); c.visibility_range_end = 110.0; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.set_meta("asset", "belt"); add_child(c)


## Puffs and wavy lines over whatever deserves them, and flies.
func _smells(heaps: Dictionary) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 11; var from: Array[Vector4] = []			# place, and how strong
	for k: String in heaps.heaps:
		var every: int = {"bags_a": 7, "bags_b": 7, "mixed_a": 11, "mixed_b": 11, "loos": 3}.get(k, 0)
		if every: for i in range(r.randi() % every, heaps.heaps[k].size(), every): var h: Array = heaps.heaps[k][i]; from.append(Vector4(h[0], h[1] + 0.9, h[2], 1.0))
	for q: Dictionary in works.plan.goo:
		var half := Vector2(q.r, q.r) if q.has("r") else Vector2(q.half[0], q.half[1]) * (0.72 if q.id == "pond" else 1.0)
		for i in 7: var a := r.randf() * TAU; var d := sqrt(r.randf()) * 0.85; from.append(Vector4(q.at[0] + cos(a) * half.x * d, q.top + 0.15, q.at[1] + sin(a) * half.y * d, 1.5))
	for p: Array in [["hopper", Vector3(0, 1.2, 0)], ["king", Vector3(0, 4.6, 0)], ["spout", Vector3(0, 2.2, 0)], ["meter", Vector3(0, 10.0, 0)], ["outfall", Vector3(-0.8, 0.4, 0)], ["headworks", Vector3(0, 2.0, 1.0)], ["lorry", Vector3(0, 2.6, -3.6)], ["museum", Vector3(5.23, 1.7, 0.83)]]: var o: Vector3 = works.spot(p[0]) * (p[1] as Vector3); from.append(Vector4(o.x, o.y, o.z, 1.6))
	var cells := {}; for f in from: (cells.get_or_add(Vector2i(floori(f.x / 48.0), floori(f.z / 48.0)), []) as Array).append(f)
	var coat := {}; for green: bool in [false, true]: var m := ShaderMaterial.new(); m.shader = preload("res://shaders/dump_stink.gdshader"); m.set_shader_parameter("tone", Color(0.42, 0.60, 0.13) if green else Color(0.60, 0.60, 0.20)); m.render_priority = 2; coat[green] = m
	var fly := ShaderMaterial.new(); fly.shader = preload("res://shaders/dump_fly.gdshader"); var card := QuadMesh.new(); card.size = Vector2(1, 1); var speck := QuadMesh.new(); speck.size = Vector2(1, 1)
	for c: Vector2i in cells:
		var list: Array = cells[c]; var mid := Vector3(list[0].x, list[0].y, list[0].z); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = card; mm.instance_count = list.size() * 5; var ff := MultiMesh.new(); ff.transform_format = MultiMesh.TRANSFORM_3D; ff.use_custom_data = true; ff.mesh = speck; ff.instance_count = list.size() * 5; var n := 0; var b := 0
		for f: Vector4 in list:
			var o := Vector3(f.x, f.y, f.z) - mid; var x := r.randf()
			for i in 5: mm.set_instance_transform(n, Transform3D(Basis(), o)); mm.set_instance_custom_data(n, Color(fposmod(x + i * 0.25, 1.0), (r.randf_range(0.9, 1.4) if i < 4 else 1.05) * f.w, r.randf_range(2.4, 3.8) * f.w if i < 4 else 0.7, 1.0 if i == 4 else 0.0)); n += 1
			for i in 5: ff.set_instance_transform(b, Transform3D(Basis(), o - Vector3(0, 0.5, 0))); ff.set_instance_custom_data(b, Color(r.randf(), r.randf_range(0.5, 1.5), r.randf_range(0.5, 1.5), r.randf_range(0.0, 0.9))); b += 1
		for q: Array in [[mm, coat[mid.x < -426.0 and mid.z < -60.0], 100.0], [ff, fly, 30.0]]:
			var g := MultiMeshInstance3D.new(); g.multimesh = q[0]; g.position = mid; g.material_override = q[1]; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = float(q[2]) + 34.0; g.custom_aabb = AABB(Vector3(-50, -12, -50), Vector3(100, 40, 100)); g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.set_meta("asset", "stink"); add_child(g)


## What one hears without anybody doing anything: it bubbles where there is goo, machines hum, and now and then a gull has an opinion.
## Two sounds that go round and round, as loud as the nearest place that makes them is near. On the bus of the sounds, so the settings hold for them.
const BEDS := {"dump_bubbles": [-8.0, 4.0, 40.0], "dump_hum": [-16.0, 5.0, 40.0]}		# decibels close by, how close that is, and where it has died away
var beds := {}			# name -> [player or null, places, decibels now]
var _cry := 4.0
func _sounds() -> void:
	var goo: Array[Vector4] = []; for q: Dictionary in works.plan.goo: goo.append(Vector4(q.at[0], q.top, q.at[1], q.r if q.has("r") else minf(q.half[0], q.half[1])))		# the last is how big it is
	for k: String in ["hopper", "spout", "outfall", "king"]: goo.append(_v4(works.spot(k) * Vector3(0, 1.5, 0)))
	var hum: Array[Vector4] = [_v4(works.spot("headworks") * Vector3(0, 2, 0)), _v4(works.spot("control") * Vector3(0, 1.5, 0)), _v4(works.spot("conveyor") * Vector3(4, 2, 0)), _v4(works.spot("baler") * Vector3(0, 1.5, 0))]; for i in (works.plan.at.pump_set as Array).size(): hum.append(_v4(works.spot("pump_set", i) * Vector3(0, 0.8, 0)))
	for k: String in BEDS:
		var p: AudioStreamPlayer = null
		if DisplayServer.get_name() != "headless": var s := (load("res://assets/sounds/%s.ogg" % k) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis; s.loop = true; p = AudioStreamPlayer.new(); p.stream = s; p.bus = "SFX"; p.volume_db = -80.0; add_child(p)
		beds[k] = [p, goo if k == "dump_bubbles" else hum, -80.0]


func _v4(v: Vector3) -> Vector4: return Vector4(v.x, v.y, v.z, 0.0)
func _listen(dt: float) -> void:
	for k: String in beds:
		var bed: Array = beds[k]; var b: Array = BEDS[k]; var far := INF
		for h: Human in Human.all:
			if not is_instance_valid(h): continue
			var ear := h.camera.cam.global_position if h.camera and h.camera.cam else h.global_position
			for o: Vector4 in bed[1]: far = minf(far, maxf(ear.distance_to(Vector3(o.x, o.y, o.z)) - o.w, 0.0))
		var to: float = -80.0 if far > b[2] or not main.playing else b[0] - 20.0 * log(maxf(far, b[1]) / b[1]) / log(10.0) - 30.0 * smoothstep(b[2] * 0.6, b[2], far); bed[2] = move_toward(bed[2], to, 45.0 * dt); var p: AudioStreamPlayer = bed[0]
		if p == null: continue
		p.volume_db = bed[2]; var on := float(bed[2]) > -60.0
		if on != p.playing: p.playing = on
	_cry -= dt
	if _cry > 0.0 or not main.playing: return
	_cry = randf_range(4.0, 11.0); var here := FLOCKS.filter(func(f: Array) -> bool: return near(f[0], 90.0))
	if here.size(): var o: Vector3 = here[randi() % here.size()][0]; Sfx.play("dump_gull", o + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14)), -5.0, randf_range(0.86, 1.18))


const FLOCKS := [[Vector3(-316, 47, -56), 26, 20.0, 46.0], [Vector3(-330, 21, -122), 16, 8.0, 24.0], [Vector3(-456, 31, -14), 16, 14.0, 36.0], [Vector3(-488, 17, -168), 9, 14.0, 34.0]]
func _gulls() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 3; var bird := Birds.bird_mesh(); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/dump_gull.gdshader")
	for f: Array in FLOCKS:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = bird; mm.instance_count = f[1]
		for i in mm.instance_count: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(r.randf_range(-9, 9), r.randf_range(-5, 7), r.randf_range(-9, 9)))); mm.set_instance_custom_data(i, Color(r.randf(), r.randf_range(f[2], f[3]), r.randf_range(5.5, 8.5) * (1.0 if r.randf() < 0.7 else -1.0), r.randf_range(0.8, 3.0)))
		var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.position = f[0]; g.material_override = m; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3(-62, -14, -62), Vector3(124, 30, 124)); g.visibility_range_end = 330.0; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.set_meta("asset", "gull"); add_child(g)


## A small steady flame on top of every vent: a hill like this one has gas.
func _flames() -> void:
	var q := QuadMesh.new(); q.size = Vector2(0.42, 0.62); q.center_offset = Vector3(0, 0.28, 0); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/flame.gdshader"); q.material = m; var list: Array = works.plan.at.vent
	for p: Array in list: var g := MeshInstance3D.new(); g.mesh = q; g.position = DumpWorks.place(p) * Vector3(0, 1.93, 0); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.visibility_range_end = 120.0; g.set_meta("asset", "flame"); add_child(g)


func near(at: Vector3, far: float) -> bool: return Human.all.any(func(h: Human) -> bool: return is_instance_valid(h) and h.global_position.distance_to(at) < far)


func _physics_process(dt: float) -> void:
	_t += dt
	for b in arms: if near(b.global_position, AWAKE): b.rotation.y = wrapf(b.rotation.y - ROUND * dt, -PI, PI)
	if near(digger.global_position, AWAKE): digger.rotation.y = 0.5 + sin(_t * 0.16) * 0.85


func _process(dt: float) -> void:
	_listen(dt)
	if near(screws[0].global_position, 130.0): for g in screws: g.rotate_object_local(Vector3.UP, dt * 1.1)
