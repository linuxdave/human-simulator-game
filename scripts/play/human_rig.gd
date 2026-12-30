class_name HumanRig extends Node3D
## How the Human moves its long rubbery limbs. There are no recorded animations: every pose is worked out from what the body is doing.

var human: Human
var sk: Skeleton3D
var b := {}							# bone name -> index
var rest: Array[Vector3] = []		# where each bone sits in the standing pose
var up_of: PackedInt32Array			# parent of each bone
var pose: Array[Transform3D] = []	# this frame's pose, in the rig's own space
var parts := {}						# skinned meshes by name
var worn := {}						# slot -> nodes hung on bones
var face: ShaderMaterial
var _skin_material: StandardMaterial3D
var _trouser_legs: MeshInstance3D
var phase := 0.0
var turn := 0.0
var hang := Vector2.ZERO			# how far it swings under the zipline
var show_off := 0.0					# twirl after dressing up
var _hip := 0.0; var _hip_v := 0.0
var _lean := Vector2.ZERO
var _last_v := Vector3.ZERO
var _flap := 0.0; var _lick := 0.0; var _blink := 2.0; var _open := 0.0; var _air := 0.0; var _run := 0.0; var _flop := 0.0; var _swim := 0.0; var _ride := 0.0; var _drive := 0.0; var _helm := 0.0; var _t := 0.0; var _look := Vector2.ZERO; var _yaw_v := 0.0


func _ready() -> void:
	var s := (load("res://assets/characters/human.gltf") as PackedScene).instantiate(); add_child(s); sk = s.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count(): b[sk.get_bone_name(i)] = i; up_of.append(sk.get_bone_parent(i)); rest.append(sk.get_bone_global_rest(i).origin); pose.append(Transform3D(Basis(), rest[i]))
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): parts[String(m.name).trim_prefix("m_")] = m; m.custom_aabb = AABB(Vector3(-2.5, -1.5, -2.5), Vector3(5, 5, 5)); m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	face = ShaderMaterial.new(); face.shader = preload("res://shaders/face.gdshader"); parts.head.material_override = face
	var skin := StandardMaterial3D.new(); skin.albedo_color = Color(0.055, 0.20, 0.80) if human.player == 0 else Color(0.78, 0.17, 0.03); skin.roughness = 0.44; skin.clearcoat_enabled = true; skin.clearcoat = 0.35; skin.clearcoat_roughness = 0.25; skin.rim_enabled = true; skin.rim = 0.22; skin.rim_tint = 0.6; near(skin); parts.body.material_override = skin; _skin_material = skin
	Bus.outfit_changed.connect(_changed); dress()


func _changed(who: int) -> void: if who == human.player: dress(); show_off = 1.0


## The guest's first shirt and shorts are the same ones in other colours, until there is a drawing.
const GUEST := { "top_red": [[0.86, 0.50, 0.03], [0.95, 0.80, 0.30]], "bot_green": [[0.26, 0.06, 0.42], [0.95, 0.55, 0.10]] }
static var _cloth := {}
static var _dyed_cloth := {}
static var _worn_materials := {}
static func cloth(id: String, guest := false, dye := "") -> ShaderMaterial:
	if dye != "" and StylePalette.valid(dye):
		var cache_key := "%s/%s/%s" % [id, guest, dye]
		if _dyed_cloth.has(cache_key): return _dyed_cloth[cache_key]
		var result := cloth(id, guest).duplicate() as ShaderMaterial
		var c := StylePalette.color(dye)
		if int(Data.items[id].wear.cloth.kind) == 3:
			result.set_shader_parameter("photo_dye", c)
			result.set_shader_parameter("photo_dye_strength", 0.88)
		else:
			result.set_shader_parameter("base", c)
			result.set_shader_parameter("trim", c.darkened(0.38) if c.get_luminance() > 0.28 else c.lightened(0.42))
		_dyed_cloth[cache_key] = result
		return result
	if guest and GUEST.has(id):
		var k := "2 " + id; if not _cloth.has(k): var g := cloth(id).duplicate() as ShaderMaterial; var c: Array = GUEST[id]; g.set_shader_parameter("base", Color(c[0][0], c[0][1], c[0][2])); g.set_shader_parameter("trim", Color(c[1][0], c[1][1], c[1][2])); _cloth[k] = g
		return _cloth[k]
	if _cloth.has(id): return _cloth[id]
	var d: Dictionary = Data.items[id].wear.cloth; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/cloth.gdshader"); m.set_shader_parameter("base", Color(d.base[0], d.base[1], d.base[2])); m.set_shader_parameter("trim", Color(d.trim[0], d.trim[1], d.trim[2])); m.set_shader_parameter("kind", int(d.kind)); if d.has("picture"): m.set_shader_parameter("hide", load(d.picture))
	if d.has("rect"): m.set_shader_parameter("rect", Vector4(d.rect[0], d.rect[1], d.rect[2], d.rect[3])); m.set_shader_parameter("fit", Vector2(d.fit[0], d.fit[1]))
	_cloth[id] = m; return m


func kick(v: float) -> void: _hip_v += v * 2.4
func land(v: float) -> void: _hip_v -= clampf(v, 0.0, 16.0) * 0.17
func step(h: float) -> void: _hip = maxf(_hip - h * 0.55, -0.30)		# the body glides up after the feet
func flap() -> void: _flap = 1.0
## Sent flying: over it goes, forwards or backwards.
func tossed() -> bool: return _spin != 0.0
func bump() -> void: _spin *= 0.45
func toss(v: Vector3) -> void: _spin = clampf(v.length() * 0.62 + 1.5, 4.5, 9.5) * (1.0 if v.dot(human.facing()) >= 0.0 else -1.0)
func lick() -> void: _lick = 1.0
func mouth_point() -> Vector3: return sk.global_transform * (pose[b.head] * Vector3(0, 0.150, 0.235))
func mouth_forward() -> Vector3: return (sk.global_basis * pose[b.head].basis.z).normalized()


## Puts on whatever the save says is being worn.
func dress(outfit: Dictionary = human.outfit()) -> void:
	var body_dye := Save.dye_for("body", human.player)
	_skin_material.albedo_color = StylePalette.color(body_dye) if body_dye != "" else Color(0.055, 0.20, 0.80) if human.player == 0 else Color(0.78, 0.17, 0.03)
	if _trouser_legs: _trouser_legs.visible = false
	for q: Array in [["top", "top_red"], ["bottom", "bot_green"]]:
		var id: String = outfit[q[0]]
		var on: bool = id != "" and Data.items.has(id) and Data.items[id].wear.has("cloth")
		parts[q[1]].visible = on
		if on:
			var m := cloth(id, human.player == 1, Save.dye_for(id, human.player))
			parts[q[1]].material_override = m
			if q[0] == "bottom" and Data.items[id].wear.get("trousers", false):
				if _trouser_legs == null: _make_trousers()
				_trouser_legs.visible = true
				_trouser_legs.material_override = m
	for s in worn:
		for n: Node3D in worn[s]: n.hide(); n.queue_free()
	worn.clear()
	for slot: String in outfit:
		var id: String = outfit[slot]; if id == "" or not Data.items.has(id): continue
		var w: Dictionary = Data.items[id].wear; if w.has("skin"): continue
		if w.get("kind", "") == "pigeon":
			var on := BoneAttachment3D.new(); on.bone_name = w.bone; sk.add_child(on); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Birds.bird_mesh(); mm.instance_count = 1; mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 0.95), Vector3(w.at[0], w.at[1], w.at[2]) - sk.get_bone_global_rest(sk.find_bone(w.bone)).origin)); mm.set_instance_custom_data(0, Color(0, 0, 1, 1)); var g := MultiMeshInstance3D.new(); g.multimesh = mm; on.add_child(g); worn[slot] = [on]; continue
		if w.get("kind", "") == "wool": worn[slot] = [_fleece()]; continue
		if w.get("kind", "") == "carrot": var nose := BoneAttachment3D.new(); nose.bone_name = w.bone; sk.add_child(nose); var g := Snowman.carrot(0.32); g.position = Vector3(w.at[0], w.at[1], w.at[2]) - rest[b[w.bone]]; nose.add_child(g); worn[slot] = [nose]; continue
		if w.get("kind", "") == "beard": worn[slot] = [Beard.hang(sk, w.bone, "human")]; continue
		if w.get("kind", "") == "lure": var lamp := Lure.new(); lamp.bone_name = w.bone; lamp.human = human; sk.add_child(lamp); worn[slot] = [lamp]; continue
		if w.get("kind", "") == "scarf": var long := Scarf.new(); long.rig = self; add_child(long); worn[slot] = [long]; continue
		var mesh := Packs.mesh(w.pack, w.mesh) if not w.has("beast") else _still(w.beast); if mesh == null: continue
		var list: Array[Node3D] = []
		for bone: String in (["footL", "footR"] if w.get("pair", false) else [w.bone]):
			var a := BoneAttachment3D.new(); a.bone_name = bone; sk.add_child(a); var g := MeshInstance3D.new(); g.mesh = mesh; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; if w.has("paint"): _felt(g, w)
			for q: Array in w.get("also", []): var e := MeshInstance3D.new(); e.mesh = Packs.mesh(w.pack, q[0]); e.position.y = q[1]; g.add_child(e)
			var dye := Save.dye_for(id, human.player)
			if dye != "" and StylePalette.dyeable(id): _dye_mesh(g, StylePalette.color(dye))
			var k: float = w.get("k", 1.0); var o := Vector3.ZERO; if w.has("at"): o = Vector3(w.at[0], w.at[1], w.at[2]) - rest[b[bone]]
			var r := Basis(); if w.has("turn"): r = Basis.from_euler(Vector3(deg_to_rad(w.turn[0]), deg_to_rad(w.turn[1]), deg_to_rad(w.turn[2])))
			if w.get("pair", false): r = Basis(Vector3.UP, -PI / 2.0 if not w.has("beast") else deg_to_rad(w.get("yaw", 0.0))); o = Vector3(0, -0.100, 0.075) if not w.has("sole") else Vector3(w.sole[0], w.sole[1], w.sole[2])
			if slot == "hand": o = Vector3(-0.045, -0.055, 0.02); r = Basis.from_euler(Vector3(deg_to_rad(90), 0, 0))
			g.transform = Transform3D(r.scaled(Vector3.ONE * k), o); a.add_child(g); list.append(a)
			if w.has("light"): var l := SpotLight3D.new(); l.light_color = Color(1.0, 0.86, 0.62); l.light_energy = w.light[0]; l.spot_range = w.light[1]; l.spot_angle = w.light[2]; l.spot_attenuation = 0.8; l.position = o + Vector3(w.light[3], w.light[4], w.light[5]); l.rotation = Vector3(deg_to_rad(-w.light[6]), PI, 0); a.add_child(l)
		worn[slot] = list
	thin(self)


## Whatever of a body is right in front of the lens thins out: see shaders/near.gdshaderinc. The materials of the world stay as they are, a body gets its own copies of what it wears.
const DUMP := preload("res://shaders/dump.gdshader")
const DUMP_WORN := preload("res://shaders/dump_worn.gdshader")
const DRESS := preload("res://shaders/dress.gdshader")
const DRESS_WORN := preload("res://shaders/dress_worn.gdshader")
static var _thinned := {}
static func thin(all: Node) -> void:
	for g: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		if g.material_override: g.material_override = _thin(g.material_override)
		elif g.mesh: for i in g.mesh.get_surface_count(): g.set_surface_override_material(i, _thin(g.get_active_material(i)))
static func _thin(m: Material) -> Material:
	var s := m as BaseMaterial3D; var found := m as ShaderMaterial; if found and found.shader != DUMP and found.shader != DRESS or s and s.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED or m == null: return m
	var key := m.get_instance_id()
	if not _thinned.has(key):
		var c := m.duplicate() as Material; _thinned[key] = c
		if s: near(c)
		else: (c as ShaderMaterial).shader = DUMP_WORN if found.shader == DUMP else DRESS_WORN
	return _thinned[key]
static func near(m: BaseMaterial3D, gone := 0.5, there := 1.0) -> void: m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; m.distance_fade_min_distance = gone; m.distance_fade_max_distance = there


## The same hat in other colours, perhaps with a bobble.
func _felt(g: MeshInstance3D, w: Dictionary) -> void:
	for i in mini(w.paint.size(), g.mesh.get_surface_count()):
		var source := g.mesh.surface_get_material(i) as StandardMaterial3D
		var keep_texture: bool = w.get("style_texture", false)
		var key := "felt/%s/%s/%s/%s" % [g.mesh.get_instance_id(), i, w.paint[i], keep_texture]
		if not _worn_materials.has(key):
			var m := source.duplicate() as StandardMaterial3D if source and keep_texture else StandardMaterial3D.new()
			m.albedo_color = Color(w.paint[i])
			if not keep_texture: m.roughness = 1.0; m.metallic_specular = 0.2
			_worn_materials[key] = m
		g.set_surface_override_material(i, _worn_materials[key])
	if w.has("bobble"):
		var b := MeshInstance3D.new()
		var sphere := SphereMesh.new(); sphere.radius = w.bobble[3]; sphere.height = sphere.radius * 2.0
		var key := "bobble/" + String(w.paint[-1])
		if not _worn_materials.has(key):
			var m := StandardMaterial3D.new(); m.albedo_color = Color(w.paint[-1]); m.roughness = 1.0; m.metallic_specular = 0.2
			_worn_materials[key] = m
		sphere.material = _worn_materials[key]; b.mesh = sphere
		b.position = Vector3(w.bobble[0], w.bobble[1], w.bobble[2]); g.add_child(b)


## Each visible player has private material overrides. Never mutate shared
## imported materials, texture maps, windows, lights or other world props.
func _dye_mesh(g: MeshInstance3D, color: Color) -> void:
	if g.mesh:
		for i in g.mesh.get_surface_count():
			var source := g.get_active_material(i) as StandardMaterial3D
			if source == null or source.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or source.resource_name.to_lower().contains("glass"): continue
			var key := "dye/%s/%s" % [source.get_instance_id(), color.to_html()]
			if not _worn_materials.has(key):
				var m := source.duplicate() as StandardMaterial3D
				var a := source.albedo_color; m.albedo_color = Color(color.lerp(a, 0.20), a.a)
				_worn_materials[key] = m
			g.set_surface_override_material(i, _worn_materials[key])
	for n: Node in g.get_children():
		if n is MeshInstance3D: _dye_mesh(n, color)


## Two soft trouser legs, going underneath the existing weighted shorts and
## following the original leg and shin bones as the player runs or tumbles.
func _make_trousers() -> void:
	var original: MeshInstance3D = parts.body
	var mesh := ArrayMesh.new()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var tangents := PackedFloat32Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	const RINGS := 16
	const SIDES := 32
	for side: String in ["L", "R"]:
		var offset := vertices.size()
		var sign_x := 1.0 if side == "L" else -1.0
		var upper := _skin_bind(original.skin, "leg" + side)
		var lower := _skin_bind(original.skin, "shin" + side)
		for y_i in RINGS + 1:
			var f := float(y_i) / RINGS
			var y := lerpf(0.137, 0.655, f)
			var center := sign_x * lerpf(0.096, 0.088, f)
			var radius := lerpf(0.061, 0.074, f)
			var mix_bone := smoothstep(0.33, 0.53, y)
			for a_i in SIDES + 1:
				var a := TAU * float(a_i) / SIDES
				var normal := Vector3(cos(a), 0, sin(a))
				vertices.append(Vector3(center, y, 0) + radius * normal)
				normals.append(normal); uv.append(Vector2(float(a_i) / SIDES, y - 0.137)); tangents.append_array(PackedFloat32Array([-sin(a), 0, cos(a), 1]))
				colors.append(Color.WHITE)
				bones.append_array(PackedInt32Array([upper, lower, upper, lower]))
				weights.append_array(PackedFloat32Array([mix_bone, 1.0 - mix_bone, 0, 0]))
		for iy in RINGS:
			for ix in SIDES:
				var i := offset + iy * (SIDES + 1) + ix
				indices.append_array(PackedInt32Array([i, i + 1, i + SIDES + 1, i + 1, i + SIDES + 2, i + SIDES + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices; arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv; arrays[Mesh.ARRAY_COLOR] = colors; arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_BONES] = bones; arrays[Mesh.ARRAY_WEIGHTS] = weights; arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_trouser_legs = MeshInstance3D.new()
	_trouser_legs.name = "Trousers"; _trouser_legs.mesh = mesh
	_trouser_legs.skin = original.skin; _trouser_legs.transform = original.transform
	_trouser_legs.custom_aabb = original.custom_aabb; _trouser_legs.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	original.get_parent().add_child(_trouser_legs)
	_trouser_legs.skeleton = _trouser_legs.get_path_to(sk)


func _skin_bind(skin: Skin, bone: String) -> int:
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == bone or skin.get_bind_bone(i) == b[bone]: return i
	return int(b[bone])


## An animal that has agreed to keep still.
static var _stiff := {}
func _still(kind: String) -> Mesh:
	if _stiff.has(kind): return _stiff[kind]
	if Beast.kinds.is_empty(): Beast.kinds = Data.read("beasts").kinds
	var b := Beast.body(kind, 0); var m: MeshInstance3D = b.find_children("*", "MeshInstance3D", true, false)[0]; var out: Mesh = m.mesh.duplicate(); for i in out.get_surface_count(): out.surface_set_material(i, m.get_active_material(i))
	b.free(); _stiff[kind] = out; return out


## The same wool as the sheep's, on a round head: thin layers, with the hairline higher over the face.
static var _wool: Array = []
func _fleece() -> Node3D:
	const LAYERS := 16; const RINGS := 26; const SIDES := 40
	if _wool.is_empty():
		var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in RINGS + 1:
			for j in SIDES + 1:
				var a := deg_to_rad(125.0) * i / RINGS; var b := TAU * j / SIDES; var n := Vector3(sin(a) * sin(b), cos(a), sin(a) * cos(b)); var line := lerpf(121.0, 50.0, smoothstep(-0.35, 0.85, cos(b))); var p := n * 0.252
				t.set_normal(n); t.set_uv(Vector2(0.5, 0.5)); t.set_uv2(Vector2(p.x, p.y)); t.set_color(Color(p.z / 1.4 + 0.5, smoothstep(line, line - 16.0, rad_to_deg(a)), 0)); t.add_vertex(p)
		for i in RINGS: for j in SIDES: var k := i * (SIDES + 1) + j; for q in [k, k + 1, k + SIDES + 1, k + 1, k + SIDES + 2, k + SIDES + 1]: t.add_index(q)
		var white := Image.create(4, 4, false, Image.FORMAT_RGB8); white.fill(Color(0.93, 0.91, 0.86)); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/wool.gdshader"); m.set_shader_parameter("albedo_map", ImageTexture.create_from_image(white)); m.set_shader_parameter("deep", 0.085); _wool = [t.commit(), m]
	var on := BoneAttachment3D.new(); on.bone_name = "head"; sk.add_child(on)
	for i in LAYERS: var g := MeshInstance3D.new(); g.mesh = _wool[0]; g.material_override = _wool[1]; g.position = Vector3(0, 1.505, 0) - rest[b["head"]]; g.set_instance_shader_parameter("layer", float(i + 1) / LAYERS); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i == LAYERS / 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; on.add_child(g)
	return on


func _process(dt: float) -> void: animate(minf(dt, 0.05))


## Thrown about: the body turns over in the air and ends up on its front or its back, and the arms and legs go where they like.
var floppy := Floppy.new()
var loose := 0.0				# 0: arms and legs do as they are told
var pitch := 0.0				# how far it has turned over, forwards
var _spin := 0.0; var _pitch_v := 0.0; var _low := 0.0
var _long := PackedFloat32Array()
const MIDDLE := 0.95			# what it turns about, above the feet
const LYING := 1.42
func _turn_over(dt: float, on: bool) -> void:
	if human.state == Human.FLOP:
		if on:
			var front := LYING + roundf((pitch - LYING) / TAU) * TAU; var back := -LYING + roundf((pitch + LYING) / TAU) * TAU; var to := front if absf(front - pitch) < absf(back - pitch) or _spin == 0.0 else back
			_pitch_v += ((to - pitch) * 210.0 - _pitch_v * 19.0) * dt; pitch += _pitch_v * dt
		elif _spin != 0.0: _pitch_v = _spin; pitch += _spin * dt
		else: _pitch_v = 0.0; pitch = lerpf(pitch, LYING, 1.0 - exp(-dt * 11.0))
	else:
		_spin = 0.0; _pitch_v = 0.0; var up := roundf(pitch / TAU) * TAU
		if pitch != 0.0: pitch = lerpf(pitch, up, 1.0 - exp(-dt * 12.0))
		if absf(pitch - up) < 0.004: pitch = 0.0
	_low = lerpf(_low, 1.0 if human.state == Human.FLOP and on else 0.0, 1.0 - exp(-dt * 14.0)); if _low < 0.002: _low = 0.0
	var limp := human.state == Human.FLOP or (human.state == Human.PREY and human.world.deep.fate(human) in [&"stuck", &"fly", &"flop"]); loose = move_toward(loose, 1.0 if limp else 0.0, dt * (12.0 if limp else 5.0))


## Where the hands and feet want to be, in the rig's own space.
func _limbs_loose(dt: float, world := sk.global_transform) -> PackedVector3Array:
	var roots := PackedVector3Array(); var ends := PackedVector3Array(); const LIMBS := [["chest", "armL", "foreL", "handL"], ["chest", "armR", "foreR", "handR"], ["hips", "legL", "shinL", "footL"], ["hips", "legR", "shinR", "footR"]]
	if _long.is_empty(): for q: Array in LIMBS: _long.append((rest[b[q[1]]].distance_to(rest[b[q[2]]]) + rest[b[q[2]]].distance_to(rest[b[q[3]]])) * 1.04)
	for q: Array in LIMBS: roots.append(world * _from(q[0], q[1])); ends.append(world * pose[b[q[3]]].origin)
	if floppy.at.is_empty(): floppy.take(ends, roots, human.velocity)
	floppy.step(dt, roots, _long, human.under, human.slope, world * pose[b.hips].origin, world * pose[b.neck].origin); var back := world.affine_inverse(); var out := PackedVector3Array(); for p in floppy.at: out.append(back * p)
	return out


## What has been swallowed and is still on.
var tummy := 0.0
var gape := 0.0				# seconds with the mouth wide open
var _tum := 0.0
var _tum_light: OmniLight3D
var _tum_halo: MeshInstance3D
func _shine(dt: float) -> void:
	gape = maxf(gape - dt, 0.0); _tum = move_toward(_tum, minf(tummy, 12.0), dt * 5.0); if _tum <= 0.0 and _tum_light == null: return
	if _tum_light == null: _tum_light = OmniLight3D.new(); _tum_light.light_color = Color(0.74, 1.0, 0.34); _tum_light.position = Vector3(0, 0.98, 0.10); add_child(_tum_light); _tum_halo = Glowfly.halo(0.86, 0.30); _tum_halo.position = Vector3(0, 0.95, 0.04); add_child(_tum_halo)
	var late := 1.0 if human.world.mood and human.world.mood.lamp_power > 0.0 else 0.45; var pulse := 0.86 + 0.14 * sin(_t * 2.8); _tum_light.visible = _tum > 0.0; _tum_halo.visible = _tum > 0.0; _tum_light.light_energy = _tum * 0.13 * pulse * late; _tum_light.omni_range = 3.0 + _tum * 0.4; _tum_halo.set_instance_shader_parameter("power", minf(_tum * 0.085, 0.85) * pulse * late); _tum_halo.set_instance_shader_parameter("core", 0.16)


# ---- thrown clear: they are drawn as their body lies (ThrownClear) ------------------------------------------------------------
## How somebody gets up who lies on the front, seen from the place where they will stand, their head pointing ahead: when; the hips, up and ahead; how far the trunk is bent over, in degrees, how much more the chest is, and the head;
## the left hand (out, up, ahead), the right one; the left foot, the right one; and how far these two stand on their toes. On the floor, hands to the shoulders, up on hands and knees, one foot forward, hands on the thighs. The rest is standing.
const UP_KEYS := [
	[0.00, 0.185, 0.00, 88.0, -3.0, -8.0, 0.42, 0.06, 0.46, -0.42, 0.06, 0.46, 0.13, 0.09, -0.72, -0.13, 0.09, -0.72, 1.2, 1.2],
	[0.27, 0.190, -0.02, 84.0, -10.0, -18.0, 0.30, 0.05, 0.36, -0.30, 0.05, 0.36, 0.12, 0.09, -0.72, -0.12, 0.09, -0.71, 1.2, 1.2],
	[0.47, 0.400, -0.14, 57.0, -8.0, -24.0, 0.23, 0.05, 0.33, -0.23, 0.05, 0.33, 0.11, 0.08, -0.60, -0.11, 0.09, -0.54, 1.1, 1.0],
	[0.66, 0.450, -0.10, 42.0, 0.0, -18.0, 0.17, 0.42, 0.27, -0.24, 0.06, 0.30, 0.12, 0.085, 0.08, -0.11, 0.10, -0.40, 0.0, 0.8],
	[0.84, 0.640, -0.05, 25.0, 4.0, -10.0, 0.17, 0.52, 0.24, -0.17, 0.50, 0.22, 0.11, 0.085, 0.03, -0.11, 0.085, -0.05, 0.0, 0.1],
	[1.00, 0.790, 0.00, 2.0, 0.0, 0.0, 0.30, 0.58, 0.06, -0.30, 0.58, 0.06, 0.105, 0.085, 0.02, -0.105, 0.085, -0.02, 0.0, 0.0]]
var woozy := 0.0				# for so much longer they shake their head clear
var _was_pose: Array[Transform3D] = []	# how they sat, stood or lay when that began,
var _was_root := Transform3D()			# and where that was
var _bend := Vector3.ZERO				# how far the trunk hangs over: forwards, round, sideways
var _bend_v := Vector3.ZERO
var _nod := Vector3.ZERO				# and the head
var _dizzy := 0.0


## Where the figure is in the world just now.
func seen_root() -> Transform3D:
	var o := human.flight; if human.state != Human.OUT or not is_instance_valid(o): return _drawn if _drawn.origin.distance_to(global_position) < 0.5 + human.velocity.length() * 0.07 else global_transform		# in the last picture, that is: at twenty metres a second they are already a good step further than anybody has seen
	return Transform3D(Basis(Vector3.UP, human.heading), human.global_position) if o.stage in [ThrownClear.RISE, ThrownClear.WAKE] else o.global_transform * Transform3D(Basis(), Vector3.DOWN * MIDDLE)


func let_loose(_seen: bool) -> void: limp_again(); _bend = Vector3.ZERO; _bend_v = Vector3.ZERO; _nod = Vector3.ZERO; pitch = 0.0; _spin = 0.0; _pitch_v = 0.0; _low = 0.0; loose = 0.0; woozy = 0.0; gape = 0.0
## The arms and legs begin to hang from wherever they are.
func limp_again() -> void: _was_pose = pose.duplicate(); _was_root = Transform3D(); floppy.at.clear(); _limp_for = 0.0
var _limp_for := 0.0
## They begin to get up: from here on it goes from how they lie to how they stand.
func gather() -> void: _was_pose = pose.duplicate(); _was_root = _drawn; floppy.at.clear()
var _drawn := Transform3D()
func found_feet() -> void: floppy.at.clear(); loose = 0.0; pitch = 0.0; _spin = 0.0; _pitch_v = 0.0; _low = 0.0; _dizzy = 0.0
## Down on something hard: the trunk folds a little.
func jolt(hard: float) -> void: _bend_v += Vector3(clampf(hard, 0.0, 14.0) * 0.42, randf_range(-1.0, 1.0) * hard * 0.12, randf_range(-1.0, 1.0) * hard * 0.16)
func kick_out() -> void: if floppy.speed.size() > 3: for i in [2, 3]: floppy.speed[i] += _drawn.basis * Vector3(0.0, -0.8, 1.6) + Vector3.UP * 3.6


## Out of a seat and onto one's feet beside it: a hop, instead of standing there from one picture to the next.
func hop_out() -> void: _came = 0.0; _came_from = _drawn; _was_pose = pose.duplicate()
var _came := 1.0
var _came_from := Transform3D()
## How far the figure one sees is from where they are said to stand already, for the camera.
func still_to_go() -> Vector3: return position if _came < 1.0 and human.state != Human.OUT else Vector3.ZERO
func _on_its_way(dt: float) -> void:
	var here := human.get_global_transform_interpolated().origin; if human.state == Human.OUT or _came_from.origin.distance_to(here) > 9.0: _came = 1.0; return
	_came = minf(_came + dt / 0.5, 1.0); var w := smoothstep(0.0, 1.0, _came); global_basis = Basis(_came_from.basis.orthonormalized().get_rotation_quaternion().slerp(global_basis.orthonormalized().get_rotation_quaternion(), w)); position = (_came_from.origin - here).lerp(position, w) + Vector3.UP * sin(PI * w) * 0.30
	for i in pose.size(): pose[i] = _was_pose[i].interpolate_with(pose[i], w)


func _as_thrown(dt: float, o: ThrownClear) -> void:
	var here := human.get_global_transform_interpolated().origin; var stood := Transform3D(Basis(Vector3.UP, human.heading), here); human.under = o.under; human.slope = o.slope
	if o.stage == ThrownClear.RISE or o.stage == ThrownClear.WAKE: _gets_up(o, stood); return
	var root := o.get_global_transform_interpolated() * Transform3D(Basis(), Vector3.DOWN * MIDDLE); _drawn = root; global_basis = root.basis; position = root.origin - here
	# The trunk hangs over the way it is flung round, and lies flat once it lies. While they lie there they breathe.
	var spin := root.basis.inverse() * o.angular_velocity; var g := root.basis.inverse() * Vector3.DOWN; var lies := smoothstep(0.3, 0.9, o.sink); var breath := sin(o.age * 2.5) * 0.035 * lies
	var to := Vector3(0.22 + clampf(spin.x * 0.05, -0.35, 0.4), clampf(-spin.y * 0.10, -0.4, 0.4), clampf(spin.z * 0.08 - g.x * 0.2, -0.4, 0.4)) * (1.0 - lies); _bend_v += ((to - _bend) * 95.0 - _bend_v * 9.0) * dt; _bend = (_bend + _bend_v * dt).clamp(Vector3.ONE * -0.7, Vector3.ONE * 0.75)
	var over := signf(g.z) if absf(g.z) > 0.4 else 0.0; var loll := Vector3(g.z * 0.30, -_bend.y * 0.6, -g.x * 0.45).lerp(Vector3(0.10 if over > 0.0 else -0.10, 0.95 if over > 0.0 else sin(o.age * 1.1) * 0.12, -g.x * 0.3), lies); _nod = _nod.lerp(loll - _bend * 0.4, 1.0 - exp(-dt * 7.0))
	_put("hips", rest[b.hips], Basis.from_euler(Vector3(-_bend.x * 0.40, _bend.y * 0.2, _bend.z * 0.4))); _put("spine", _from("hips", "spine"), Basis.from_euler(Vector3(_bend.x * 0.20, _bend.y * 0.5, _bend.z * 0.7))); var rc := Basis.from_euler(Vector3(_bend.x * 0.75 + breath, _bend.y, _bend.z)); _put("chest", _from("spine", "chest"), rc); _put("neck", _from("chest", "neck"), rc * Basis.from_euler(_nod * 0.4)); _put("head", _from("neck", "head"), rc * Basis.from_euler(_nod))
	for s in 2:		# from where the last picture left them, or straight down
		var L := "L" if s == 0 else "R"; if floppy.at.is_empty(): _put("hand" + L, _was_pose[b["hand" + L]].origin, Basis()); _put("foot" + L, _was_pose[b["foot" + L]].origin, Basis())
	var free := _limbs_loose(dt, root); _limp_for += dt; var rh := pose[b.hips].basis
	for s in 2:
		var L := "L" if s == 0 else "R"; var x := 1.0 if s == 0 else -1.0
		_limb("leg" + L, "shin" + L, _from("hips", "leg" + L), free[2 + s], rh * Vector3(x * 0.25, 0, 1)); _put("foot" + L, _end("shin" + L, "foot" + L), pose[b["shin" + L]].basis * Basis(Vector3.RIGHT, 0.45))
		_limb("arm" + L, "fore" + L, _from("chest", "arm" + L), free[s], rc * Vector3(x * 0.35, -0.15, -1)); _put("hand" + L, _end("fore" + L, "hand" + L), pose[b["fore" + L]].basis)
	var w := smoothstep(0.0, 0.24, _limp_for); if w < 1.0: for i in pose.size(): pose[i] = _was_pose[i].interpolate_with(pose[i], w)


## From how they lie to how they stand. The trunk, the hands and the feet are led; the arms and legs follow, so nobody gets shorter on the way.
func _gets_up(o: ThrownClear, stood: Transform3D) -> void:
	var u := o.along(); var normal := pose.duplicate(); global_basis = stood.basis; position = Vector3.ZERO; _drawn = stood; var back := stood.affine_inverse() * o.drift() * _was_root
	if o.stage == ThrownClear.WAKE:		# in the water: upright, and one begins to paddle
		var w := smoothstep(0.0, 1.0, u); var mid := (back * Vector3(0, MIDDLE, 0)).lerp(Vector3(0, MIDDLE, 0), w); var turn := Basis(back.basis.orthonormalized().get_rotation_quaternion().slerp(Quaternion.IDENTITY, w)); var all := Transform3D(turn, mid - turn * Vector3(0, MIDDLE, 0))
		for i in pose.size(): pose[i] = all * _was_pose[i].interpolate_with(normal[i], w)
		return
	if u > 0.80 and woozy <= 0.0: woozy = 1.0
	var k := _up_key(u); var w := smoothstep(o.skip, o.skip + 0.27, u); var tilt := Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, (stood.basis.inverse() * o.slope).normalized()), 1.0 - smoothstep(0.30, 0.80, u))); var turn := Basis(Vector3.BACK, o.roll * (1.0 - smoothstep(0.02, 0.28, u))); var axis := Vector3(0, 0.185, 0)
	var trunk := tilt * turn * Basis(Vector3.RIGHT, deg_to_rad(k[3])); var chest := trunk * Basis(Vector3.RIGHT, deg_to_rad(k[4])); var head := chest * Basis(Vector3.RIGHT, deg_to_rad(k[5]))
	var was := func(n: String) -> Transform3D: return back * _was_pose[b[n]]
	var mix := func(n: String, to: Basis) -> Basis: return Basis((was.call(n) as Transform3D).basis.orthonormalized().get_rotation_quaternion().slerp(to.orthonormalized().get_rotation_quaternion(), w))
	_put("hips", ((was.call("hips") as Transform3D).origin).lerp(tilt * Vector3(0, k[1], k[2]), w), mix.call("hips", trunk)); _put("spine", _from("hips", "spine"), mix.call("spine", trunk * Basis(Vector3.RIGHT, deg_to_rad(k[4] * 0.4)))); _put("chest", _from("spine", "chest"), mix.call("chest", chest)); _put("neck", _from("chest", "neck"), mix.call("neck", chest * Basis(Vector3.RIGHT, deg_to_rad(k[5] * 0.5)))); _put("head", _from("neck", "head"), mix.call("head", head))
	var rh := pose[b.hips].basis; var rc := pose[b.chest].basis
	for s in 2:
		var L := "L" if s == 0 else "R"; var x := 1.0 if s == 0 else -1.0; var led := func(n: String, i: int) -> Vector3: var p := turn * (Vector3(k[i], k[i + 1], k[i + 2]) - axis) + axis; p.y = maxf(p.y, 0.05); return ((was.call(n) as Transform3D).origin).lerp(tilt * p, w)
		var f: Vector3 = led.call("foot" + L, 12 + 3 * s); var h: Vector3 = led.call("hand" + L, 6 + 3 * s)
		_limb("leg" + L, "shin" + L, _from("hips", "leg" + L), f, rh * Vector3(x * 0.2, 0, 1)); var sole := Basis(Vector3.UP, x * 0.12) * Basis(Vector3.RIGHT, float(k[18 + s])); _put("foot" + L, _end("shin" + L, "foot" + L), mix.call("foot" + L, (tilt * turn * sole)))
		_limb("arm" + L, "fore" + L, _from("chest", "arm" + L), h, rc * Vector3(x * 0.5, 0.1, -1)); _put("hand" + L, _end("fore" + L, "hand" + L), pose[b["fore" + L]].basis)
	var last := smoothstep(0.80, 1.0, u); if last > 0.0: for i in pose.size(): pose[i] = pose[i].interpolate_with(normal[i], last)


func _up_key(u: float) -> PackedFloat32Array:
	var i := 0
	while i < UP_KEYS.size() - 2 and u > UP_KEYS[i + 1][0]: i += 1
	var a: Array = UP_KEYS[maxi(i - 1, 0)]; var p: Array = UP_KEYS[i]; var q: Array = UP_KEYS[i + 1]; var z: Array = UP_KEYS[mini(i + 2, UP_KEYS.size() - 1)]; var long: float = q[0] - p[0]; var x := clampf((u - p[0]) / long, 0.0, 1.0); var out := PackedFloat32Array(); out.resize(p.size())
	for j in range(1, p.size()): out[j] = lerpf(p[j], q[j], smoothstep(0.0, 1.0, x)) * 0.5 + 0.5 * cubic_interpolate_in_time(p[j], q[j], a[j], z[j], x, long, a[0] - p[0], z[0] - p[0])
	return out


func animate(dt: float) -> void:
	_t += dt; var on_it: Variant = human.perch() if human.state != Human.HELICOPTER or not is_instance_valid(human.helicopter) else human.helicopter.chair_of(human); var v := human.velocity if human.state != Human.OUT else Vector3.ZERO; var flat := Vector3(v.x, 0, v.z); if human.state == Human.HELM: flat = Vector3.ZERO; if human.ship and human.ship._hop < 0.0: v = Vector3.ZERO
	var sp := flat.length(); var on := human.is_on_floor() or human.state == Human.RIDE or human.state == Human.CITY_LIFT or human.state in [Human.DRIVE, Human.MOUNT, Human.BEHIND, Human.SIT, Human.OUT] or (human.state == Human.HELM and human.ship and human.ship._hop < 0.0); var st := human.state; var fwd := human.facing(); var k := 1.0 - exp(-dt * 11.0)
	_air = lerpf(_air, 0.0 if on or st == Human.SWIM else 1.0, k); _run = lerpf(_run, smoothstep(5.2, 8.0, sp), k * 0.6); _flop = lerpf(_flop, 1.0 if st == Human.FLOP else 0.0, k); _swim = lerpf(_swim, 1.0 if st == Human.SWIM or st == Human.OUT and human.flight and human.flight.stage == ThrownClear.WAKE else 0.0, k); _ride = lerpf(_ride, 1.0 if st == Human.RIDE else 0.0, k)
	_drive = lerpf(_drive, 1.0 if on_it else 0.0, 1.0 - exp(-dt * 16.0)); if on_it: _flop = 0.0; _air = 0.0; _run = 0.0
	_turn_over(dt, on); if on_it: pitch = 0.0; _low = 0.0; loose = 0.0
	_flap = maxf(_flap - dt * 2.0, 0.0); _lick = maxf(_lick - dt * 3.5, 0.0); show_off = maxf(show_off - dt * 1.1, 0.0); var acc := (v - _last_v) / maxf(dt, 0.001); _last_v = v; acc.y = 0.0; acc = acc.limit_length(40.0)
	var side := Vector3(fwd.z, 0, -fwd.x); _lean = _lean.lerp(Vector2(clampf(acc.dot(fwd) * 0.008 + sp * 0.022, -0.35, 0.42), clampf(-acc.dot(side) * 0.012, -0.35, 0.35)), 1.0 - exp(-dt * 7.0)); _hip_v += (-_hip * 260.0 - _hip_v * 15.0) * dt; _hip = clampf(_hip + _hip_v * dt, -0.34, 0.16)
	rotation = Vector3.ZERO; global_basis = Basis(Vector3.UP, human.heading + show_off * show_off * TAU) * Basis(Vector3.RIGHT, pitch + _swim * 0.95 * minf(sp / 1.5, 1.0) + hang.x * _ride) * Basis(Vector3.BACK, hang.y * _ride); position = Vector3(0, 0.35 * _swim * minf(sp / 1.5, 1.0), 0)
	if pitch != 0.0 or _low > 0.0:		# it turns about its middle, and lies flat on whatever is there
		if _low > 0.0: global_basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, human.slope), _low)) * global_basis
		position += Vector3.UP * lerpf(MIDDLE, 0.25, _low) - global_basis * Vector3.UP * MIDDLE
	if on_it: global_basis = global_basis * on_it.tilt; position = Vector3(0, on_it.lift, 0)
	if st == Human.PREY: global_basis = human.tumble; position = Vector3.ZERO; gape = 0.2; _swim = 0.0; _run = 0.0; _flop = lerpf(_flop, 1.0 if human.world.deep.fate(human) == &"ride" else 0.0, k)		# arms up: it is that kind of ride
	if st == Human.NAP and human.bed: global_basis = human.bed.bed().basis; position = Vector3.ZERO; _air = 0.0; _flop = 0.0
	_helm = lerpf(_helm, 1.0 if human.state == Human.HELM and human.ship and human.ship._hop < 0.0 else 0.0, 1.0 - exp(-dt * 9.0)); if human.state == Human.HELM and human.ship: global_basis = Basis(human.ship.global_basis.get_rotation_quaternion() * Quaternion(Vector3.UP, human.heading - human.ship.yaw))
	var stride := lerpf(1.05, 2.5, smoothstep(1.0, 8.4, sp)); if on or st == Human.SWIM: phase = fposmod(phase + maxf(sp, 0.0) * dt / stride, 1.0)
	var go := smoothstep(0.15, 1.2, sp) * (1.0 - _air) * (1.0 - _ride) * (1.0 - _flop) * (1.0 - _drive); var idle := 1.0 - go; var breath := sin(_t * 1.9) * 0.006 * idle
	# hips and back
	var bob := absf(sin(phase * TAU)) * lerpf(0.030, 0.085, _run) * go; var sway := sin(phase * TAU) * go; var hips := rest[b.hips] + Vector3(sin(_t * 0.8) * 0.012 * idle, _hip - 0.035 * go - 0.02 * _run + bob + breath, 0); var lean := _lean.x * (1.0 - _air * 0.5) - 0.12 * _air * signf(v.y) * minf(absf(v.y) / 6.0, 1.0)
	if _drive > 0.001 and on_it: hips = hips.lerp(on_it.seat() + Vector3(0, 0.075 + _hip * 0.4, 0), _drive); lean = lerpf(lean, 0.10 + clampf(_lean.x, -0.2, 0.25) * 0.5, _drive); _lean.y *= 1.0 - _drive * 0.8
	var rh := Basis.from_euler(Vector3(lean * 0.55, sway * 0.16, _lean.y * 0.6 + sway * 0.05)); var rs := Basis.from_euler(Vector3(lean * 0.95, 0.0, _lean.y)); var rc := Basis.from_euler(Vector3(lean * 1.25 + _lick * 0.25, -sway * 0.20, _lean.y * 1.2 - sway * 0.04)); _put("hips", hips, rh); _put("spine", _from("hips", "spine"), rs); _put("chest", _from("spine", "chest"), rc); _put("neck", _from("chest", "neck"), rc)
	# head: looks where the tongue or the player is going
	var to := Vector2.ZERO; var aim := Vector3.ZERO; if human.tongue.busy(): aim = human.tongue.tip
	elif not human.tongue.goal.is_empty(): aim = human.tongue._goal_point()
	if aim != Vector3.ZERO: var d := global_basis.inverse() * (aim - human.mouth()); to = Vector2(clampf(atan2(d.x, maxf(d.z, 0.01)), -1.1, 1.1), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.8, 0.6)) * (1.0 if human.tongue.busy() else 0.45)
	elif sp < 0.3: to = Vector2(sin(_t * 0.37) * 0.45 * smoothstep(0.2, 0.6, sin(_t * 0.21)), sin(_t * 0.29) * 0.08)
	woozy = maxf(woozy - dt, 0.0); var no := sin(_t * 23.0) * 0.52 * sin(PI * woozy) if woozy > 0.0 else 0.0
	_look = _look.lerp(to, 1.0 - exp(-dt * 9.0)); _put("head", _from("neck", "head"), Basis.from_euler(Vector3(_look.y - _flop * 0.9 - _swim * 0.8 * minf(sp / 1.5, 1.0), _look.x + no, sway * 0.05 + sin(_t * 0.9) * 0.02)))
	var free := _limbs_loose(dt) if loose > 0.0 else PackedVector3Array(); if loose <= 0.0 and not floppy.at.is_empty(): floppy.at.clear()
	# legs
	for s in 2:
		var L := "L" if s == 0 else "R"; var x := 1.0 if s == 0 else -1.0; var p := fposmod(phase + 0.5 * s, 1.0); var duty := lerpf(0.60, 0.40, _run); var reach := stride * 0.30; var f := Vector3(x * lerpf(0.105, 0.075, _run), 0.085, 0); var tip := 0.0
		if p < duty: f.z = lerpf(reach, -reach, p / duty); tip = smoothstep(0.7, 1.0, p / duty) * 0.6
		else: var q := (p - duty) / (1.0 - duty); f.z = lerpf(-reach, reach, q * q * (3.0 - 2.0 * q)); f.y += sin(q * PI) * lerpf(0.11, 0.34, _run); tip = lerpf(0.75, -0.35, q)
		f = Vector3(x * 0.105 + sin(_t * 0.8) * 0.0, 0.085, 0.0 + x * 0.02).lerp(f, go); tip *= go
		var up := clampf(v.y / 8.0, -1.0, 1.0); var fall := Vector3(x * 0.16, 0.30 + 0.16 * (x if up > 0 else -x) * 0.7 + 0.10 * up, 0.16 * x + sin(_t * 9.0 + s * PI) * 0.16 * smoothstep(0.0, -0.6, up)); f = f.lerp(fall, _air * (1.0 - _flop)); tip = lerpf(tip, 0.55, _air)
		var dangle := Vector3(x * 0.10, 0.12 + 0.05 * sin(_t * 5.0 + s * 2.0), -hang.x * 0.55 + 0.10 * sin(_t * 3.6 + s * 1.7)); f = f.lerp(dangle, _ride); tip = lerpf(tip, 0.7, _ride); var kickl := Vector3(x * 0.10, 0.10 + sin(_t * 9.0 + s * PI) * 0.13, -0.10); f = f.lerp(kickl, maxf(_swim * 0.9, _flop)); tip = lerpf(tip, 0.8, maxf(_swim, _flop))
		if loose > 0.0: f = f.lerp(free[2 + s], loose); tip = lerpf(tip, 0.5, loose)
		if _drive > 0.001 and on_it: f = f.lerp(on_it.foot(s), _drive); tip = lerpf(tip, -0.05, _drive)
		var a := _from("hips", "leg" + L); _limb("leg" + L, "shin" + L, a, f, Vector3(x * lerpf(0.12, 0.55, _drive), _drive * 0.6, 1)); _put("foot" + L, _end("shin" + L, "foot" + L), Basis(Vector3.UP, x * 0.12) * Basis(Vector3.RIGHT, tip))
	# arms
	for s in 2:
		var L := "L" if s == 0 else "R"; var x := 1.0 if s == 0 else -1.0; var a := _from("chest", "arm" + L); var c := cos(phase * TAU + (PI if s == 0 else 0.0)); var wob := Vector3(sin(_t * 1.3 + s) * 0.012, sin(_t * 1.9) * 0.008, cos(_t * 1.1 + s * 2.0) * 0.02) * idle
		var h := a + Vector3(x * 0.17, -0.545, 0.05) + wob; var walk := a + Vector3(x * 0.16, -0.50 + absf(c) * 0.05, c * 0.30); var pump := a + Vector3(x * 0.17, -0.30 + c * 0.17, 0.08 + c * 0.36); var noodle := a + rc * Vector3(x * 0.30 + sin(_t * 17.0 + s * 2.0) * 0.05, 0.05 + sin(_t * 23.0 + s) * 0.07, -0.56)
		h = h.lerp(walk.lerp(pump.lerp(noodle, smoothstep(0.82, 1.0, _run)), minf(_run * 1.6, 1.0)), go); var fly := a + Vector3(x * 0.46, 0.30 + 0.12 * sin(_t * 15.0 + s * 1.4), 0.05 * cos(_t * 13.0 + s)) if v.y < 0.0 else a + Vector3(x * 0.30, 0.42, 0.10); h = h.lerp(fly, _air * (1.0 - _flop)); if _flap > 0.0: h = h.lerp(a + Vector3(x * 0.52, sin(_flap * 26.0) * 0.38, 0.0), minf(_flap * 2.0, 1.0))
		h = h.lerp(a + Vector3(x * 0.34, 0.46, 0.12), _flop); h = h.lerp(a + Vector3(x * (0.22 + 0.22 * sin(_t * 6.0)), 0.10 * cos(_t * 6.0), 0.36 * cos(_t * 6.0 + 0.8) + 0.10), _swim)
		if loose > 0.0: h = h.lerp(free[s], loose)
		if _ride > 0.01 and human.ride: h = h.lerp(sk.global_transform.affine_inverse() * human.ride.grip(s), _ride)
		if _drive > 0.001 and on_it: h = h.lerp(on_it.grip(s), _drive)
		if _helm > 0.001 and human.ship: h = h.lerp(human.ship.grip(s), _helm)
		if human.tongue.state == Tongue.STUCK and _ride < 0.1 and _drive < 0.1: h = h.lerp(a + Vector3(x * 0.34, 0.02 + 0.03 * sin(_t * 11.0 + s), 0.26), 0.55 * (1.0 - _air))
		if s == 1 and human.outfit().hand != "" and _air < 0.5 and _ride < 0.1 and _flop < 0.1 and _drive < 0.1: h = h.lerp(a + Vector3(-0.16, -0.36, 0.30 + 0.06 * c * go), 0.75)
		_limb("arm" + L, "fore" + L, a, h, Vector3(x * 0.35, -0.15 - 0.5 * _air, -1)); _put("hand" + L, _end("fore" + L, "hand" + L), pose[b["fore" + L]].basis)
	var thrown := st == Human.OUT and is_instance_valid(human.flight); if thrown: _as_thrown(dt, human.flight)
	if _came < 1.0: _on_its_way(dt)
	if not thrown: _drawn = Transform3D(global_basis, human.get_global_transform_interpolated().origin + position)
	for i in pose.size():
		var u := up_of[i]; var loc := pose[i] if u < 0 else pose[u].affine_inverse() * pose[i]; sk.set_bone_pose_position(i, loc.origin); sk.set_bone_pose_rotation(i, loc.basis.get_rotation_quaternion())
	_shine(dt); _blink -= dt; if _blink < -0.13: _blink = randf_range(1.6, 5.0)
	_dizzy = move_toward(_dizzy, 1.0 if thrown and human.flight.stage in [ThrownClear.LIE, ThrownClear.FLOAT] else 0.0, dt * 5.0)
	_open = lerpf(_open, (0.95 if human.flight.stage == ThrownClear.FLY else 0.2) if thrown else 1.0 if human.tongue.busy() or gape > 0.0 else (0.75 if _air > 0.6 and v.y < -9.0 else (0.55 if _flop > 0.5 or _ride > 0.5 else 0.0)), 1.0 - exp(-dt * 20.0)); face.set_shader_parameter("open", _open); face.set_shader_parameter("blink", 1.0 if _blink < 0.0 or st == Human.NAP else 0.0); face.set_shader_parameter("look", _look * 0.35); face.set_shader_parameter("dizzy", _dizzy)


func _put(n: String, at: Vector3, r: Basis) -> void: pose[b[n]] = Transform3D(r, at)
func _from(p: String, n: String) -> Vector3: return pose[b[p]] * (rest[b[n]] - rest[b[p]])
func _end(p: String, _n: String) -> Vector3: return _tip[p]
var _tip := {}


## Two bones that reach for a point, bending towards the pole, and stretching a little when it is too far.
func _limb(p: String, q: String, a: Vector3, t: Vector3, pole: Vector3) -> void:
	var n := q.replace("shin", "foot").replace("fore", "hand"); var r1 := rest[b[q]] - rest[b[p]]; var r2 := rest[b[n]] - rest[b[q]]; var l1 := r1.length(); var l2 := r2.length(); var d := t - a; var far := d.length(); if far < 0.02: d = Vector3.DOWN * 0.02; far = 0.02
	var k := clampf(far / (l1 + l2) / 0.985, 1.0, 1.28); l1 *= k; l2 *= k; far = minf(far, (l1 + l2) * 0.999); var dir := d.normalized(); var x := (far * far + l1 * l1 - l2 * l2) / (2.0 * far); var h := sqrt(maxf(l1 * l1 - x * x, 0.0)); var side := (pole - dir * pole.dot(dir)).normalized(); var knee := a + dir * x + side * h; var end := a + dir * far
	var rp := Vector3(0, 0, 1) if p.begins_with("leg") else Vector3(0, 0, -1); _put(p, a, _turn(r1.normalized(), rp, (knee - a).normalized(), side)); _put(q, knee, _turn(r2.normalized(), rp, (end - knee).normalized(), side)); _tip[q] = end


static func _turn(d0: Vector3, p0: Vector3, d1: Vector3, p1: Vector3) -> Basis: return _frame(d1, p1) * _frame(d0, p0).transposed()
static func _frame(d: Vector3, p: Vector3) -> Basis: var z := (p - d * p.dot(d)).normalized(); return Basis(d.cross(z), d, z)
