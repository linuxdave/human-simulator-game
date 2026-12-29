extends SceneTree
## Raw meshes from tools/drive (.godot/drive_build/*.bin) into Godot's own, one surface each with its plainer copies; and what is solid of them into one list for the game.
## Godot --headless --path . --script tools/drive/pack.gd [-- name name ...]
const FROM := "res://.godot/drive_build/"
const TO := "res://assets/drive/mesh/"

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(TO); var only := Array(OS.get_cmdline_user_args()).filter(func(s: String) -> bool: return not s.begins_with("--")); var n := 0; var tris := 0
	for f in DirAccess.get_files_at(FROM):
		if f.get_extension() != "bin" or not only.is_empty() and not only.has(f.get_basename()): continue
		var b := FileAccess.get_file_as_bytes(FROM + f); var h := b.decode_u32(0); var head: Dictionary = JSON.parse_string(b.slice(4, 4 + h).get_string_from_utf8()); var at := 4 + h; var c := int(head.vertices); var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.slice(at, at + c * 12).to_vector3_array(); at += c * 12
		a[Mesh.ARRAY_NORMAL] = b.slice(at, at + c * 12).to_vector3_array(); at += c * 12
		a[Mesh.ARRAY_TANGENT] = b.slice(at, at + c * 16).to_float32_array(); at += c * 16
		a[Mesh.ARRAY_TEX_UV] = b.slice(at, at + c * 8).to_vector2_array(); at += c * 8
		a[Mesh.ARRAY_TEX_UV2] = b.slice(at, at + c * 8).to_vector2_array(); at += c * 8
		a[Mesh.ARRAY_COLOR] = b.slice(at, at + c * 16).to_color_array(); at += c * 16
		var lods := {}; var first := true; var last := 0
		for l: Dictionary in head.levels:
			var i := b.slice(at, at + int(l.index) * 4).to_int32_array(); at += int(l.index) * 4
			if first: a[Mesh.ARRAY_INDEX] = i; first = false; tris += i.size() / 3
			elif i.size() < last: lods[float(l.error)] = i
			last = i.size()
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); m.resource_name = f.get_basename()
		var e := ResourceSaver.save(m, TO + f.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
		if e: push_error("%s: %s" % [f, error_string(e)])
		n += 1
	var solids := {}; var was := FileAccess.get_file_as_string("res://data/drive/solids.json") if FileAccess.file_exists("res://data/drive/solids.json") else "{}"; solids = JSON.parse_string(was)
	for f in DirAccess.get_files_at(FROM + "solids/"):
		if only.is_empty() or only.has(f.get_basename()): solids[f.get_basename()] = JSON.parse_string(FileAccess.get_file_as_string(FROM + "solids/" + f))
	DirAccess.make_dir_recursive_absolute("res://data/drive/"); var out := FileAccess.open("res://data/drive/solids.json", FileAccess.WRITE); out.store_string(JSON.stringify(solids, "", true)); out.close()
	print("PACK %d meshes, %d triangles" % [n, tris]); quit()
