class_name Flutter extends MultiMeshInstance3D
## Butterflies over the grass by day and fireflies in the evening. The shaders place and move every one of them.

const MANY := 240
var day := ShaderMaterial.new()
var evening := ShaderMaterial.new()


func setup(t: Terrain) -> void:
	name = "Flutter"; day.shader = preload("res://shaders/butterfly.gdshader"); evening.shader = preload("res://shaders/firefly.gdshader"); t.share(day); t.share(evening); material_override = day
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var n := PackedVector3Array()		# two wings, joined along the body
	for s: float in [-1.0, 1.0]: for q: Vector2 in [Vector2(0, -1), Vector2(1, -1), Vector2(1, 1), Vector2(0, -1), Vector2(1, 1), Vector2(0, 1)]: v.append(Vector3(q.x * s, 0, q.y)); uv.append(Vector2(q.x * s, q.y)); n.append(Vector3.UP)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_NORMAL] = n; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.mesh = m; multimesh.instance_count = MANY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gi_mode = GeometryInstance3D.GI_MODE_DISABLED; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func follow(e: Vector3, late: bool) -> void:
	var m := evening if late else day; if material_override != m: material_override = m
	m.set_shader_parameter("eye", Vector2(e.x, e.z)); custom_aabb = AABB(e - Vector3(22, 40, 22), Vector3(44, 80, 44))
