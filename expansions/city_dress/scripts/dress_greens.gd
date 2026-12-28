class_name DressGreens extends Node3D
## The lawns of New Nibbling outside its park: along the whole shore, with a path winding through them, round the fountain and at the gate of the bridge. Drawn by tools/city_dress/greens.py, laid by lay_greens.py on top of the pavements.
const AT := "res://assets/city_dress/"
static var _high := PackedFloat32Array()
static var _in: Image
static var _from := Vector2.ZERO
static var _step := 0.5
static var _wide := 0
static var _mat: ShaderMaterial
var grass: DressGrass


static func forget() -> void: _high = PackedFloat32Array(); _in = null; _mat = null
static func _read() -> void:
	if not _high.is_empty(): return
	var r: Resource = load(AT + "greens.res"); var h: Image = r.get_meta("high"); _wide = h.get_width(); _high = h.get_data().to_float32_array(); _in = r.get_meta("kind"); _from = r.get_meta("from"); _step = r.get_meta("step")


## How high the ground is on a lawn; what one walks on everywhere else.
static func height(x: float, z: float) -> float:
	_read(); var i := roundi((x - _from.x) / _step); var j := roundi((z - _from.y) / _step); return _high[j * _wide + i] if i >= 0 and j >= 0 and i < _wide and (j * _wide + i) < _high.size() and _in.get_pixel(i, j).a > 0.0 else MuseCityConfig.WALK_Y


static func material() -> ShaderMaterial:
	if _mat == null:
		var r: Resource = load(AT + "greens.res"); _mat = ShaderMaterial.new(); _mat.resource_name = "city lawns"; _mat.shader = preload("res://shaders/city_park.gdshader")
		var all := { "ground": load(AT + "ground_color.webp"), "relief": load(AT + "ground_surface.webp"), "wild_color": load("res://assets/terrain/ground_color.webp"), "wild_surface": load("res://assets/terrain/ground_surface.webp"), "soft_map": ImageTexture.create_from_image(r.get_meta("soft")), "kind_map": ImageTexture.create_from_image(r.get_meta("kind")), "map_from": r.get_meta("from"), "map_step": r.get_meta("step"), "water": -50.0, "lamp_map": load(AT + "lamps.png") }
		for k: String in all: _mat.set_shader_parameter(k, all[k])
	return _mat


static func build(parent: Node3D) -> DressGreens:
	var g := DressGreens.new(); g.name = "Greens"; parent.add_child(g); var r: Resource = load(AT + "greens.res")
	for part: Array in [["ground", material()], ["rims", DressGround.material(DressGround.QUAY)]]:
		for m: ArrayMesh in r.get_meta(part[0]): var q := MeshInstance3D.new(); q.name = m.resource_name; q.mesh = m; q.material_override = part[1]; q.gi_mode = GeometryInstance3D.GI_MODE_STATIC; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.visibility_range_end = 0.0 if part[0] == "ground" else 150.0; g.add_child(q)
	var b := StaticBody3D.new(); b.name = "Lawns"; b.collision_layer = 1; b.collision_mask = 0; g.add_child(b); for f: PackedVector3Array in r.get_meta("solid"): var s := ConcavePolygonShape3D.new(); s.set_faces(f); s.backface_collision = false; b.shape_owner_add_shape(b.create_shape_owner(b), s)
	g.grass = DressGrass.new(); g.grass.name = "Grass"; g.add_child(g.grass); g.grass.sow(r.get_meta("tall"), r.get_meta("cover"), r.get_meta("from"), r.get_meta("step")); return g


func _process(_dt: float) -> void:
	var who := get_tree().get_nodes_in_group("human"); if who.is_empty(): return
	var a := (who[0] as Node3D).global_position; var b := (who[-1] as Node3D).global_position; var near := func(p: Vector3) -> bool: return p.x > -860.0 and p.x < -200.0 and p.z > -792.0 and p.z < -214.0
	grass.visible = near.call(a) or near.call(b); if grass.visible: grass.walk(a, b)
