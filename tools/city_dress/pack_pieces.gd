extends SceneTree
## Raw pieces from the workbench (.godot/city_build/pieces/*.bin) into Godot's own (assets/city_dress/pieces/<name>.res), and what is solid of them, where one sits and how far one sees them into pieces.json.
## Godot --headless --path . --script tools/city_dress/pack_pieces.gd [-- all]        only what is newer than what is there, unless told otherwise
## room_…: only ever photographed (shoot_rooms.gd), so they stay in .godot/city_build/rooms/.

func _init() -> void:
	var from := "res://.godot/city_build/pieces/"; var to := "res://assets/city_dress/pieces/"; DirAccess.make_dir_recursive_absolute(to); var every := OS.get_cmdline_user_args().has("all"); var n := 0; var tris := 0; var list := "res://assets/city_dress/pieces.json"
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(list)) if FileAccess.file_exists(list) else {}; var here := {}
	var sets := "res://.godot/city_build/rooms/"; DirAccess.make_dir_recursive_absolute(sets)
	for f in DirAccess.get_files_at(from):
		if f.get_extension() != "bin": continue
		var name := f.get_basename(); var set_ := name.begins_with("room_"); var into := (sets if set_ else to) + name + ".res"; here[name] = true
		if not every and (set_ or info.has(name)) and FileAccess.file_exists(into) and FileAccess.get_modified_time(into) >= FileAccess.get_modified_time(from + f): continue
		var b := FileAccess.get_file_as_bytes(from + f); var h := b.decode_u32(0); var head: Dictionary = JSON.parse_string(b.slice(4, 4 + h).get_string_from_utf8()); var at := 4 + h; var m := ArrayMesh.new()
		for s: Dictionary in head.surfaces:
			var c := int(s.vertices); var a := []; a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = b.slice(at, at + c * 12).to_vector3_array(); at += c * 12
			a[Mesh.ARRAY_NORMAL] = b.slice(at, at + c * 12).to_vector3_array(); at += c * 12
			a[Mesh.ARRAY_TANGENT] = b.slice(at, at + c * 16).to_float32_array(); at += c * 16
			a[Mesh.ARRAY_TEX_UV] = b.slice(at, at + c * 8).to_vector2_array(); at += c * 8
			a[Mesh.ARRAY_TEX_UV2] = b.slice(at, at + c * 8).to_vector2_array(); at += c * 8
			a[Mesh.ARRAY_COLOR] = b.slice(at, at + c * 16).to_color_array(); at += c * 16
			var lods := {}; var k := 0
			for size: float in s.levels:
				var i := b.slice(at, at + int(size) * 4).to_int32_array(); at += int(size) * 4
				if k == 0: a[Mesh.ARRAY_INDEX] = i; tris += i.size() / 3
				else: lods[float(head.errors[k])] = i
				k += 1
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); m.surface_set_name(m.get_surface_count() - 1, s.part)
		m.resource_name = name; if not set_: info[name] = head.info
		var e := ResourceSaver.save(m, into, ResourceSaver.FLAG_COMPRESS); if e: push_error("%s: %s" % [name, error_string(e)])
		n += 1
	for name: String in info.keys(): if not here.has(name) and not FileAccess.file_exists(to + name + ".res"): info.erase(name)
	var out := FileAccess.open(list, FileAccess.WRITE); out.store_string(JSON.stringify(info, "", true)); out.close(); print("PACK %d pieces new, %d triangles, %d in all" % [n, tris, info.size()]); quit()
