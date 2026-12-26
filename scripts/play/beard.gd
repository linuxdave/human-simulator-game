class_name Beard
## A white beard, made like the sheep's wool: thin layers, one over the other. The Captain has two.

const LAYERS := 14
static var _made := {}
static var _coat: ShaderMaterial


## Where the skin of the beard is. a: how far round, 0 in front, 1 at the ear. u: how far down.
static func _at(whose: String, a: float, u: float) -> Vector3:
	var side := absf(a); var turn := a * 1.62
	if whose == "human":		# round a head like a ball, below the smile
		var y := lerpf(1.372, 1.535, smoothstep(0.22, 1.0, side)) - u * lerpf(0.37, 0.05, side * sqrt(side)); var r := sqrt(maxf(0.066 - pow(maxf(y, 1.335) - 1.505, 2.0), 0.0)); var under := smoothstep(1.335, 1.02, y); r *= 1.0 - 0.52 * under; return Vector3(sin(turn) * r, y, cos(turn) * r + 0.085 * under)
	var h := lerpf(1.722, 1.785, smoothstep(0.25, 1.0, side)) - u * lerpf(0.30, 0.07, side * sqrt(side)); var low := smoothstep(1.672, 1.44, h); return Vector3(sin(turn) * 0.088 * (1.0 - 0.45 * low), h, 0.055 + cos(turn) * lerpf(0.112, 0.092, low))


static func _mesh(whose: String) -> ArrayMesh:
	const DOWN := 26; const ROUND := 44; var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in DOWN + 1:
		for j in ROUND + 1:
			var a := lerpf(-1.0, 1.0, float(j) / ROUND); var u := float(i) / DOWN; var p := _at(whose, a, u); var n := (_at(whose, a, u + 0.01) - _at(whose, a, u - 0.01)).cross(_at(whose, a + 0.01, u) - _at(whose, a - 0.01, u)).normalized(); if n.dot(Vector3(p.x, 0, p.z - 0.03)) < 0.0: n = -n
			var side := absf(a); var thick := smoothstep(0.0, 0.10, u) * smoothstep(1.0, 0.86, u) * smoothstep(1.0, 0.90, side) * lerpf(0.72, 1.0, smoothstep(0.1, 0.5, u))
			t.set_normal(n); t.set_uv(Vector2(0.5, 0.5)); t.set_uv2(Vector2(p.x, p.y)); t.set_color(Color(p.z / 1.4 + 0.5, thick, 0)); t.add_vertex(p)
	for i in DOWN: for j in ROUND: var k := i * (ROUND + 1) + j; for q in [k, k + 1, k + ROUND + 1, k + 1, k + ROUND + 2, k + ROUND + 1]: t.add_index(q)
	return t.commit()


## Hangs one on somebody's head bone.
static func hang(sk: Skeleton3D, bone: String, whose: String) -> BoneAttachment3D:
	if not _made.has(whose): _made[whose] = _mesh(whose)
	if _coat == null: var white := Image.create(4, 4, false, Image.FORMAT_RGB8); white.fill(Color(0.93, 0.92, 0.89)); _coat = ShaderMaterial.new(); _coat.shader = preload("res://shaders/wool.gdshader"); _coat.set_shader_parameter("albedo_map", ImageTexture.create_from_image(white)); _coat.set_shader_parameter("deep", 0.034)
	var on := BoneAttachment3D.new(); on.bone_name = bone; sk.add_child(on); var o := -sk.get_bone_global_rest(sk.find_bone(bone)).origin
	for i in LAYERS: var g := MeshInstance3D.new(); g.mesh = _made[whose]; g.material_override = _coat; g.position = o; g.set_instance_shader_parameter("layer", float(i + 1) / LAYERS); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i == LAYERS / 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; on.add_child(g)
	return on
