class_name DressPark extends Node3D
## Central Snack, the great park: a hill to roll cheese down, a pond one can wade through, woods, lawns, and paths from seven gates. Drawn by tools/city_dress/park.py.
const AT := "res://assets/city_dress/"
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
static var _high := PackedFloat32Array()
static var _wide := 0
static var _tall := 0
static var _from := Vector2.ZERO
static var _step := 0.5
static var _in: Image		# what the maps say about a spot: kind, bed, water, how far in
static var _soft: Image
static var _plan := {}
static var _mat: ShaderMaterial
var gen: Node3D
var grass: DressGrass
var stand: MuseSquare


static func forget() -> void: _high = PackedFloat32Array(); _in = null; _soft = null; _plan = {}; _mat = null
static func _read() -> void:
	if not _high.is_empty(): return
	var r: Resource = load(AT + "park.res"); var h: Image = r.get_meta("high"); _wide = h.get_width(); _tall = h.get_height(); _high = h.get_data().to_float32_array(); _from = r.get_meta("from"); _step = r.get_meta("step"); _in = r.get_meta("kind"); _soft = r.get_meta("soft")
static func plan() -> Dictionary:
	if _plan.is_empty(): _plan = Data.read("city_dress/park")
	return _plan


## How high the ground is: in the park its own, everywhere else on land what people walk on.
static func height(x: float, z: float) -> float:
	_read(); var u := (x - _from.x) / _step; var v := (z - _from.y) / _step; if u < 0.0 or v < 0.0 or u >= _wide - 1 or v >= _tall - 1 or inside(x, z) < 0.45: return MuseCityConfig.WALK_Y
	var i := int(u); var j := int(v); u -= i; v -= j; var at := j * _wide + i; return lerpf(lerpf(_high[at], _high[at + 1], u), lerpf(_high[at + _wide], _high[at + _wide + 1], u), v)
## How far inside the park, in metres; nothing outside.
static func inside(x: float, z: float) -> float: _read(); var i := roundi((x - _from.x) / _step); var j := roundi((z - _from.y) / _step); return _in.get_pixel(i, j).a * 25.5 if i >= 0 and j >= 0 and i < _wide and j < _tall else 0.0
func _pond_look() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/city_pond.gdshader"); var q := Packs.drain_water(); for k: String in ["ripple_a", "ripple_b", "foam_map"]: m.set_shader_parameter(k, q.get_shader_parameter(k))
	return m
## How deep the water is there; less than nothing on land.
static func water(x: float, z: float) -> float: return float(plan().water) - height(x, z) if inside(x, z) > 0.45 and _in.get_pixel(clampi(roundi((x - _from.x) / _step), 0, _wide - 1), clampi(roundi((z - _from.y) / _step), 0, _tall - 1)).b < 0.5 else -1.0


static func build(gen_: Node3D) -> DressPark:
	var p := DressPark.new(); p.name = "Park"; p.gen = gen_; gen_.add_child(p); p._ground(); p._pond(); p._places(); p.grass = DressGrass.new(); p.grass.name = "Grass"; p.add_child(p.grass); p.grass.plant(); return p


static func material() -> ShaderMaterial:
	if _mat == null:
		_read(); var r: Resource = load(AT + "park.res"); _mat = ShaderMaterial.new(); _mat.resource_name = "park ground"; _mat.shader = preload("res://shaders/city_park.gdshader")
		var all := { "ground": load(AT + "ground_color.webp"), "relief": load(AT + "ground_surface.webp"), "wild_color": load("res://assets/terrain/ground_color.webp"), "wild_surface": load("res://assets/terrain/ground_surface.webp"), "soft_map": ImageTexture.create_from_image(r.get_meta("soft")), "kind_map": ImageTexture.create_from_image(r.get_meta("kind")), "map_from": _from, "map_step": _step, "water": float(plan().water), "lamp_map": load(AT + "lamps.png") }
		all.merge(DressGround.lying())
		for k: String in all: _mat.set_shader_parameter(k, all[k])
	return _mat


func _ground() -> void:
	var r: Resource = load(AT + "park.res"); for m: ArrayMesh in r.get_meta("ground"): var g := MeshInstance3D.new(); g.name = m.resource_name; g.mesh = m; g.material_override = material(); g.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(g)
	var b := StaticBody3D.new(); b.name = "ParkGround"; b.collision_layer = 1; b.collision_mask = 0; add_child(b); for f: PackedVector3Array in r.get_meta("solid"): var s := ConcavePolygonShape3D.new(); s.set_faces(f); s.backface_collision = false; b.shape_owner_add_shape(b.create_shape_owner(b), s)


func _pond() -> void:
	var m := MeshInstance3D.new(); m.name = "Pond"; m.mesh = load(AT + "park.res").get_meta("water"); m.material_override = _pond_look(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 420.0; add_child(m)


func _places() -> void:
	var p: Dictionary = plan().pads; var put := func(n: String, turn: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, turn), Vector3(p[n][0], p[n][1], p[n][2]))
	stand = MuseSquare.bandstand(self, put.call("bandstand", 0.6)); var k := MuseKit.new(); MuseSquare.telescope(k); var t := MeshInstance3D.new(); t.name = "Telescope"; t.mesh = k.mesh(); t.transform = put.call("lookout", 2.2); add_child(t)


func _process(_dt: float) -> void:
	var who := get_tree().get_nodes_in_group("human"); if who.is_empty(): return
	var a := (who[0] as Node3D).global_position; var b := (who[-1] as Node3D).global_position; var near := func(p: Vector3) -> bool: return p.x > -745.0 and p.x < -245.0 and p.z > -740.0 and p.z < -360.0
	grass.visible = near.call(a) or near.call(b); if grass.visible: grass.walk(a, b)
