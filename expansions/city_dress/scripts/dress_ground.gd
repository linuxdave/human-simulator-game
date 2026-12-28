class_name DressGround extends RefCounted
## What one walks and drives on in New Nibbling: streets, kerbs, pavements and the wall of the quay, laid by tools/city_dress/lay_ground.py from the survey. One picture of the ground (shaders/city_ground.gdshader) for all of it.
enum { STREET, WALK, QUAY }
const AT := "res://assets/city_dress/"
## What a street is paved with, where it is not asphalt: the kinds of lane() in the shader.
const PAVED := { "Market Row": 1, "Umbrella Lane": 2, "Crumble Alley": 13, "Button Alley": 6, "Herring Steps": 13, "Owl Alley": 5, "Pickle Alley": 10, "Smudge Lane": 3, "Crooked Lane": 13, "Mews Lane": 8, "Park South": 9, "Rind Street": 8, "Lamplight Lane": 13 }
const UNDER := 3.25				# boxes under all of it, should anybody ever find the gap between two triangles
const BED := -14.6
static var _made: Array[ShaderMaterial] = []


## Nothing of this may outlive the world it was made for.
static func forget() -> void: _made.clear(); MuseCityConfig.forget()


static func material(part: int) -> ShaderMaterial:
	if _made.is_empty():
		var town := "res://assets/town/textures/"; var maps: Resource = load(AT + "maps.res"); var all := {}; for k: String in ["near", "way", "kind"]: all[k + "_map"] = ImageTexture.create_from_image(maps.get_meta(k))
		var pieces := PackedVector4Array(); var stripes := PackedVector4Array(); var kinds := PackedInt32Array(); pieces.resize(64); stripes.resize(64); kinds.resize(48); var roads: Array = maps.get_meta("roads"); var of: Array = MuseCityPlan.read().pieces
		for i in roads.size(): kinds[i] = PAVED.get(roads[i][0], 0)
		var i := 0
		for q: Array in maps.get_meta("pieces"):
			var s: Array = q.slice(3); while s.size() < 4: s.append(1e5)
			pieces[i] = Vector4(q[0], q[1], q[2], 1.0 if roads[int(of[i].road)][0] in ["Park South", "Rind Street", "Lamplight Lane", "Bridge Street"] else 0.0); stripes[i] = Vector4(s[0], s[1], s[2], s[3]); i += 1
		var plan := MuseCityPlan.read(); var heart: Array = plan.fountain
		all.merge({ "ground": load(AT + "ground_color.webp"), "relief": load(AT + "ground_surface.webp"), "cover": load(town + "paris_manholecover_01b_diff.webp"), "cover_bump": load(town + "paris_manholecover_01b_ddna.jpg"), "map_from": maps.get_meta("from"), "map_step": maps.get_meta("step"), "pieces": pieces, "stripes": stripes, "way_kind": kinds, "heart": Vector2(heart[0], heart[1]), "lamp_map": load(AT + "lamps.png") }); all.merge(lying())
		for part_ in 3:
			var m := ShaderMaterial.new(); m.resource_name = ["city street", "city pavement", "city quay"][part_]; m.shader = preload("res://shaders/city_ground.gdshader"); for k: String in all: m.set_shader_parameter(k, all[k])
			m.set_shader_parameter("part", part_); _made.append(m)
	return _made[part]


## What lies about, for every shader that includes city_drops.
static func lying() -> Dictionary: return { "drops": load(AT + "drops_color.webp"), "drops_feel": load(AT + "drops_feel.webp"), "strewn": load(AT + "strewn.png") }


static func build(parent: Node3D) -> Node3D:
	var res: Resource = load(AT + "ground.res"); var root := Node3D.new(); root.name = "Ground"; parent.add_child(root)
	for part: Array in [["street", STREET], ["walk", WALK], ["wall", QUAY]]:
		for m: ArrayMesh in res.get_meta(part[0]):
			var q := MeshInstance3D.new(); q.name = m.resource_name; q.mesh = m; q.material_override = material(part[1]); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.gi_mode = GeometryInstance3D.GI_MODE_STATIC; root.add_child(q)
	var body := StaticBody3D.new(); body.name = "Floor"; body.collision_layer = 1; body.collision_mask = 0; root.add_child(body); var c := MuseCityConfig.CENTER
	for faces: PackedVector3Array in res.get_meta("solid"): var s := ConcavePolygonShape3D.new(); s.set_faces(faces); s.backface_collision = false; body.shape_owner_add_shape(body.create_shape_owner(body), s)
	var under := StaticBody3D.new(); under.name = "Quay"; under.collision_layer = 1; under.collision_mask = 0; root.add_child(under); var b: PackedFloat32Array = res.get_meta("boxes")
	# but under the pond of the park they lie below its bed, or one would stand on them above the water
	var shore: Array = DressPark.plan().shore; var pond := Rect2(shore[0][0] - c.x, shore[0][1] - c.z, 0, 0); for q: Array in shore: pond = pond.expand(Vector2(q[0] - c.x, q[1] - c.z))
	pond = pond.grow(1.0)
	for i in range(0, b.size(), 4):
		var r := Rect2(b[i], b[i + 1], b[i + 2], b[i + 3]); var cut := r.intersection(pond); var parts := [[r, UNDER]]
		if cut.has_area(): parts = [[cut, 1.6], [Rect2(r.position, Vector2(cut.position.x - r.position.x, r.size.y)), UNDER], [Rect2(cut.end.x, r.position.y, r.end.x - cut.end.x, r.size.y), UNDER], [Rect2(cut.position.x, r.position.y, cut.size.x, cut.position.y - r.position.y), UNDER], [Rect2(cut.position.x, cut.end.y, cut.size.x, r.end.y - cut.end.y), UNDER]]
		for q: Array in parts:
			var f: Rect2 = q[0]; var top: float = q[1]; if not f.has_area(): continue
			var s := BoxShape3D.new(); s.size = Vector3(f.size.x, top - BED, f.size.y); var o := under.create_shape_owner(under); under.shape_owner_set_transform(o, Transform3D(Basis(), Vector3(c.x + f.get_center().x, (top + BED) * 0.5, c.z + f.get_center().y))); under.shape_owner_add_shape(o, s)
	b = res.get_meta("sides")		# the wall itself, a metre and a half thick behind its face
	for i in range(0, b.size(), 4): var s := BoxShape3D.new(); s.size = Vector3(b[i + 2] + 0.02, UNDER - BED, 1.5); var o := under.create_shape_owner(under); under.shape_owner_set_transform(o, Transform3D(Basis(Vector3.UP, b[i + 3]), Vector3(c.x + b[i], (UNDER + BED) * 0.5, c.z + b[i + 1])) * Transform3D(Basis(), Vector3(0, 0, -0.75))); under.shape_owner_add_shape(o, s)
	return root
