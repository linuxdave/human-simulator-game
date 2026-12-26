class_name MissionCrop extends Node3D
## Crop Circles: gold bits float over the wheat. Go through them all, and there is a very large smile in the field, best seen from above.
signal finished(id: String)
const ID := "crop_circles"
const WIDE := 0.95			# metres to each side of the line that end up flat
var farm: Farm
var human: Human
var wheat: Wheat
var spots: Array[Vector3] = []
var lines: Array[PackedVector2Array] = []		# the drawing, stroke by stroke
var of: Array[Vector2i] = []				# which stroke a gold bit belongs to, and which point of it
var taken := {}
var done := false
var time := 0.0
var film := 0.0					# seconds left of looking at it from above
var _mm: MultiMesh
var _node: MultiMeshInstance3D
var _t := 0.0


func setup(f: Farm) -> void:
	farm = f; human = f.human; wheat = f.wheat; done = Save.state.missions.get(ID, {}).get("done", false); if not done: Save.state.missions.erase(ID)
	_stroke(func(t: float) -> Vector2: return Vector2(cos(t * TAU), sin(t * TAU)) * 15.0, 38, true); _stroke(func(t: float) -> Vector2: return Vector2(-5.2, 4.6) + Vector2(cos(t * TAU), sin(t * TAU)) * 1.15, 3, true); _stroke(func(t: float) -> Vector2: return Vector2(5.2, 4.6) + Vector2(cos(t * TAU), sin(t * TAU)) * 1.15, 3, true); _stroke(func(t: float) -> Vector2: return Vector2(0, 0.6) + Vector2(cos(lerpf(PI * 1.12, PI * 1.88, t)), sin(lerpf(PI * 1.12, PI * 1.88, t))) * 9.2, 9, false)
	var t := TorusMesh.new(); t.inner_radius = 0.16; t.outer_radius = 0.27; t.rings = 20; t.ring_segments = 8; var gold := StandardMaterial3D.new(); gold.albedo_color = Color(1.0, 0.72, 0.16); gold.metallic = 0.7; gold.roughness = 0.25; gold.emission_enabled = true; gold.emission = Color(1.0, 0.62, 0.10); gold.emission_energy_multiplier = 0.9; t.material = gold
	_mm = MultiMesh.new(); _mm.transform_format = MultiMesh.TRANSFORM_3D; _mm.mesh = t; _mm.instance_count = spots.size(); _node = MultiMeshInstance3D.new(); _node.multimesh = _mm; _node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; _node.custom_aabb = AABB(Vector3(wheat.middle.x - 20, -3, wheat.middle.y - 20), Vector3(40, 20, 40)); add_child(_node); _node.visible = not done
	if done: for i in spots.size(): _press(i)


## One line of the drawing. Up in the picture is south, so that it is the right way up from the windmill.
func _stroke(line: Callable, n: int, closed: bool) -> void:
	var pts := PackedVector2Array(); for i in n: var q: Vector2 = line.call(float(i) / (n if closed else n - 1)); pts.append(wheat.middle + Vector2(-q.x, q.y))
	for i in n: of.append(Vector2i(lines.size(), i)); spots.append(Vector3(pts[i].x, farm.world.terrain.height_at(pts[i].x, pts[i].y) + 1.45, pts[i].y))
	if closed: pts.append(pts[0])
	lines.append(pts)


func _process(dt: float) -> void:
	_t += dt; if film > 0.0: _roll(dt)
	if done or human.global_position.distance_to(spots[0]) > 140.0: return
	for i in spots.size(): _mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _t * 1.8 + i * 0.5) * Basis(Vector3.RIGHT, PI / 2.0) if not taken.has(i) else Basis.from_scale(Vector3.ONE * 0.0001), spots[i] + Vector3.UP * sin(_t * 2.0 + i * 0.7) * 0.08))


func _physics_process(dt: float) -> void:
	if done or not human.playing(): return
	if taken.size(): time += dt
	for who: Human in Human.all: _tread(who)


func _tread(human: Human) -> void:
	var h := human.global_position; if not wheat.has(h): return
	var wide := 1.15 if human.perch() == null else 1.7
	for i in spots.size(): if not taken.has(i) and Vector2(h.x - spots[i].x, h.z - spots[i].z).length() < wide: _take(i)


func start() -> void:
	if done or Save.state.missions.has(ID): return
	Save.state.missions[ID] = { "done": false, "count": 0, "best": 0.0 }; Bus.toast.emit(Data.missions[ID].name, "mission"); Bus.mission_changed.emit(ID)


func _take(i: int) -> void:
	start(); taken[i] = true; _press(i); Fx.burst(farm.world, spots[i], 16, 0.7, Vector2(0.05, 0.05), 3.2, 70.0, [Color(1.0, 0.8, 0.2), Color(1.0, 0.95, 0.6)], -5.0, true); Save.state.missions[ID] = { "done": taken.size() == spots.size(), "count": taken.size(), "best": time }; Bus.mission_changed.emit(ID)
	if taken.size() == spots.size(): _finish()


## Lays the wheat flat along the line, half way to the next gold bit on both sides, and all the way round in the same direction.
func _press(i: int) -> void:
	var p := lines[of[i].x]; var k := of[i].y; var last := p.size() - 1; var before := p[k - 1] if k > 0 else p[last - 1] if p[0] == p[last] else p[k]; var after := p[mini(k + 1, last)]
	for s in 7: var u := s / 6.0; var q := before.lerp(p[k], 0.5 + u) if u < 0.5 else p[k].lerp(after, u - 0.5); var way := (after - before).normalized(); wheat.tread(Vector3(q.x, 0, q.y), way, WIDE)


func _finish() -> void:
	done = true; _node.visible = false; Save.touch(); finished.emit(ID); film = 7.5
	if human.camera: human.asleep = true; var c := Vector3(wheat.middle.x, farm.world.terrain.height_at(wheat.middle.x, wheat.middle.y), wheat.middle.y); human.camera.view({ "from": c + Vector3(0, 40, -11), "to": c + Vector3(0, 0, 0.5), "fov": 52.0 })


func _roll(dt: float) -> void:
	film -= dt
	if film <= 0.0 and human.camera: human.camera.view({}); human.asleep = false
