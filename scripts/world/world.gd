class_name World extends Node3D
## Great Nibbling Bay. Districts are data files; whichever are near the player are built, and far ones are taken down again.

signal district_ready(id: String)
var terrain: Terrain
var mood: Mood
var districts := {}		# id -> District
var index: Array = []	# from data/world.json
var busy := false
var plan: Dictionary		# where the home, the zipline and the promenade are
var props: Node3D
var wheat: Wheat
var flutter: Flutter
var drains: Drains
var giants: GiantsHost
var deep: Deep
var unplace: Unplace
var goo: DumpGoo			# the tanks of the sewage works


func _exit_tree() -> void: Signs.forget(); MuseBlock.forget(); MuseSquare.forget(); MuseCars.forget(); MuseCrowd.forget(); MuseSkin.forget(); DressGround.forget(); DressPark.forget(); DressGreens.forget(); DressCells.forget(); NibbleShops.forget(); MuseCityPlan.forget(); NibbleDrive.forget()


func setup(all_at_once := true) -> void:
	index = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")).districts
	var a := OS.get_cmdline_user_args()		# "-- --districts old_town,hills" builds only those: quicker while working on one
	if a.has("--districts") and a.find("--districts") + 1 < a.size(): var few := a[a.find("--districts") + 1].split(","); index = index.filter(func(d: Dictionary) -> bool: return few.has(d.id))
	plan = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_plan.json")); props = Node3D.new(); props.name = "Props"; add_child(props)
	terrain = Terrain.new(); terrain.name = "Terrain"; add_child(terrain); terrain.setup(["res://data/terrain/terrain.json", "res://data/terrain/mooring.json", "res://data/terrain/sweltering.json", "res://data/terrain/landfill.json"])
	mood = Mood.new(); mood.name = "Mood"; add_child(mood); mood.setup(self); flutter = Flutter.new(); add_child(flutter); flutter.setup(terrain)
	if all_at_once: for d: Dictionary in index: raise(d.id)
	_far()


func raise(id: String, budget := 0.0) -> District:
	if districts.has(id): return districts[id]
	var info: Dictionary = {}
	for d: Dictionary in index: if d.id == id: info = d
	var n := District.new(); districts[id] = n; add_child(n); var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(info.file))
	if budget > 0.0: await n.build(data, terrain, budget)
	else: n.build(data, terrain)
	if mood: n.set_lamps(mood.lamp_power)
	for m in Packs.stones: terrain.share(m); m.set_shader_parameter("ground_color", terrain.mat.get_shader_parameter("ground_color"))
	district_ready.emit(id); return n


func drop(id: String) -> void:
	if districts.has(id): districts[id].queue_free(); districts.erase(id)


## Which districts should be standing for someone at p. Something already standing is kept a while longer, so that nothing flickers at the edge.
func wanted(p: Vector3) -> PackedStringArray:
	var out := PackedStringArray()
	for d: Dictionary in index:
		var c := Vector3(d.centre[0], p.y, d.centre[2]); var gap: float = c.distance_to(p) - d.radius
		if gap < (d.keep if districts.has(d.id) else d.near): out.append(d.id)
	return out


func stream(p: Vector3) -> void:
	if busy: return
	var w := wanted(p)
	for id: String in districts.keys(): if not w.has(id): drop(id); return
	for id in w:
		if not districts.has(id): busy = true; await raise(id, 3.0); busy = false; return


## Whether the island that a spot is on has been built.
func here(x: float, z: float) -> bool: return districts.has("mooring") if x > 440.0 else districts.has("sweltering") if z < -290.0 else true


## The top of the water at a spot, and the bottom of it: the bay, the drains, or the pond in the park of the city.
func surface(p: Vector3) -> float:
	if drains and drains.holds(p): return drains.surface(p)
	if deep and deep.holds(p): return deep.surface(p)
	if unplace and unplace.holds(p): return unplace.surface(p)
	if goo and goo.bounds.has_point(p): return goo.top(p)
	return float(DressPark.plan().water) if DressPark.water(p.x, p.z) > 0.0 else terrain.sea
func bed(p: Vector3) -> float:
	if drains and drains.holds(p): return drains.bed(p)
	if deep and deep.holds(p): return deep.bed(p)
	if unplace and unplace.holds(p): return unplace.bed(p)
	if DressPark.inside(p.x, p.z) > 0.45: return DressPark.height(p.x, p.z)
	if MuseCityConfig.is_city_solid(p.x,p.z): var lawn := MuseCityConfig.ground(p.x,p.z); return lawn if lawn > MuseCityConfig.WALK_Y + 0.02 else MuseCityConfig.foundation_height_at(p.x,p.z)
	if goo and goo.bounds.has_point(p): return goo.bed(p)
	return terrain.height_at(p.x,p.z)


## Puts something loose down on whatever is solid at a spot.
func loose(kind: String, x: float, z: float, yaw := 0.0, above := 0.05) -> Prop:
	var y := terrain.height_at(x, z); var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 2.6, z), Vector3(x, y - 1.5, z), 1); var r := get_world_3d().direct_space_state.intersect_ray(q); if not r.is_empty(): y = r.position.y
	var p := Prop.make(kind, Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y + above, z))); props.add_child(p); return p


func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d(); if c == null: return
	var e := c.global_position; var o := second_eye(e); var dark := e.y > Belly.LOW; var dark_too := o.y > Belly.LOW
	if dark and not dark_too: e = o			# whoever is inside something has no use for the ground outside
	elif dark_too and not dark: o = e
	terrain.follow(e, o); flutter.follow(e if e.distance_to(o) > 24.0 else (e + o) * 0.5, mood.lamp_power > 0.0)


## Where the second player looks from, or the same place again if there is only one.
static func second_eye(first: Vector3) -> Vector3:
	for h in Human.all: if h.player == 1 and h.camera and h.camera.cam: return h.camera.cam.global_position
	return first


func _far() -> void:
	var f := Node3D.new(); f.name = "Skyline"; add_child(f); var made := {}
	for q: String in ["glass", "frame"]: made[q] = ShaderMaterial.new(); made[q].shader = preload("res://shaders/far_tower.gdshader"); made[q].set_shader_parameter("glass", 1.0 if q == "glass" else 0.0)
	for t in [["tower_1", Vector3(196, -4, -690), 14.0, 1.0], ["tower_2", Vector3(258, -4, -730), -6.0, 1.0], ["tower_3", Vector3(318, -4, -676), 24.0, 1.0]]:
		var g := MeshInstance3D.new(); g.mesh = Packs.mesh("level", t[0]); g.position = t[1]; g.rotation_degrees.y = t[2]; g.scale = Vector3.ONE * t[3]; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; f.add_child(g)
		for i in g.mesh.get_surface_count(): g.set_surface_override_material(i, made["glass" if g.mesh.surface_get_material(i).resource_name.contains("glass") else "frame"])
		var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; var sh := g.mesh.create_trimesh_shape(); sh.backface_collision = true; var c := CollisionShape3D.new(); c.shape = sh; body.add_child(c); g.add_child(body)		# a helicopter gets that far
