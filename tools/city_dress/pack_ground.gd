extends SceneTree
## What tools/city_dress/lay_ground.py has laid (.godot/city_build/ground.json, ground.bin) into Godot's own: assets/city_dress/ground.res (meshes and what is solid) and maps.res (what the shader reads).
## Godot --headless --path . --script tools/city_dress/pack_ground.gd

func _init() -> void:
	var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/city_build/ground.json")); var b := FileAccess.get_file_as_bytes("res://.godot/city_build/ground.bin"); var cut := func(q: Array) -> PackedByteArray: return b.slice(int(q[0]), int(q[0]) + int(q[1]))
	var out := Resource.new(); var n := 0
	for part: String in ["street", "walk", "wall"]:
		var list := []
		for key: String in head.cells:
			if not key.begins_with(part): continue
			var c: Dictionary = head.cells[key]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = (cut.call(c.v) as PackedByteArray).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = (cut.call(c.nrm) as PackedByteArray).to_vector3_array(); a[Mesh.ARRAY_INDEX] = (cut.call(c.i) as PackedByteArray).to_int32_array()
			var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.resource_name = key; list.append(m); n += 1
		out.set_meta(part, list)
	var solid := []; for q: Array in head.solid: solid.append((cut.call(q) as PackedByteArray).to_vector3_array())
	out.set_meta("solid", solid)
	for k: String in ["boxes", "sides"]: var flat := PackedFloat32Array(); for q: Array in head[k]: flat.append_array(PackedFloat32Array(q)); out.set_meta(k, flat)
	var e := ResourceSaver.save(out, "res://assets/city_dress/ground.res", ResourceSaver.FLAG_COMPRESS); if e: push_error(error_string(e))
	var maps := Resource.new(); var w := int(head.maps.w); var h := int(head.maps.h)
	for k: Array in [["near", Image.FORMAT_RGBAH], ["way", Image.FORMAT_RGF], ["kind", Image.FORMAT_RGBA8]]: maps.set_meta(k[0], Image.create_from_data(w, h, false, k[1], cut.call(head.maps[k[0]])))
	maps.set_meta("from", Vector2(head.maps.from[0], head.maps.from[1])); maps.set_meta("step", float(head.maps.step)); maps.set_meta("pieces", head.pieces); maps.set_meta("roads", head.roads)
	e = ResourceSaver.save(maps, "res://assets/city_dress/maps.res", ResourceSaver.FLAG_COMPRESS); if e: push_error(error_string(e))
	_park(); _greens()
	print("GROUND %d meshes, %d solid pieces, maps %d x %d" % [n, solid.size(), w, h]); quit()


## The great park (lay_park.py).
func _park() -> void:
	if not FileAccess.file_exists("res://.godot/city_build/park.json"): return
	var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/city_build/park.json")); var b := FileAccess.get_file_as_bytes("res://.godot/city_build/park.bin"); var cut := func(q: Array) -> PackedByteArray: return b.slice(int(q[0]), int(q[0]) + int(q[1]))
	var out := Resource.new(); var list := []; var solid := []
	for key: String in head.cells:
		var c: Dictionary = head.cells[key]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = (cut.call(c.v) as PackedByteArray).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = (cut.call(c.nrm) as PackedByteArray).to_vector3_array(); a[Mesh.ARRAY_INDEX] = (cut.call(c.i) as PackedByteArray).to_int32_array()
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.resource_name = key; list.append(m); solid.append((cut.call(c.solid) as PackedByteArray).to_vector3_array())
	out.set_meta("ground", list); out.set_meta("solid", solid); var w := []; w.resize(Mesh.ARRAY_MAX); var v := (cut.call(head.water.v) as PackedByteArray).to_vector3_array(); var uv := PackedVector2Array(); var n := PackedVector3Array(); for p in v: uv.append(Vector2(p.x, p.z)); n.append(Vector3.UP)
	w[Mesh.ARRAY_VERTEX] = v; w[Mesh.ARRAY_NORMAL] = n; w[Mesh.ARRAY_TEX_UV] = uv; w[Mesh.ARRAY_INDEX] = (cut.call(head.water.i) as PackedByteArray).to_int32_array(); var pond := ArrayMesh.new(); pond.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, w); out.set_meta("water", pond)
	for k: Array in [["high", Image.FORMAT_RF], ["soft", Image.FORMAT_RGBA8], ["kind", Image.FORMAT_RGBA8]]: out.set_meta(k[0], Image.create_from_data(int(head.maps.w), int(head.maps.h), false, k[1], cut.call(head.maps[k[0]])))
	out.set_meta("from", Vector2(head.maps.from[0], head.maps.from[1])); out.set_meta("step", float(head.maps.step)); var e := ResourceSaver.save(out, "res://assets/city_dress/park.res", ResourceSaver.FLAG_COMPRESS); if e: push_error(error_string(e))
	print("PARK %d meshes" % list.size())


## The lawns on the squares and along the shore (lay_greens.py).
func _greens() -> void:
	if not FileAccess.file_exists("res://.godot/city_build/greens.json"): return
	var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/city_build/greens.json")); var b := FileAccess.get_file_as_bytes("res://.godot/city_build/greens.bin"); var out := Resource.new(); var solid := []; var n := 0
	var cut := func(q: Array) -> PackedByteArray: return b.slice(int(q[0]), int(q[0]) + int(q[1]))
	for part: String in ["cells", "rims"]:
		var list := []
		for key: String in head[part]:
			var c: Dictionary = head[part][key]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = (cut.call(c.v) as PackedByteArray).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = (cut.call(c.nrm) as PackedByteArray).to_vector3_array(); a[Mesh.ARRAY_INDEX] = (cut.call(c.i) as PackedByteArray).to_int32_array(); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.resource_name = key; list.append(m); n += 1
			if c.has("solid"): solid.append((cut.call(c.solid) as PackedByteArray).to_vector3_array())
		out.set_meta("ground" if part == "cells" else "rims", list)
	for q: Array in head.solid: solid.append((cut.call(q) as PackedByteArray).to_vector3_array())
	out.set_meta("solid", solid); var w := int(head.maps.w); var h := int(head.maps.h); var full := int(head.maps.n)
	for k: Array in [["high", Image.FORMAT_RF, w, h], ["soft", Image.FORMAT_RGBA8, w, h], ["kind", Image.FORMAT_RGBA8, w, h], ["tall", Image.FORMAT_RF, full, full], ["cover", Image.FORMAT_RG8, full, full]]: out.set_meta(k[0], Image.create_from_data(k[2], k[3], false, k[1], cut.call(head.maps[k[0]])))
	out.set_meta("from", Vector2(head.maps.from[0], head.maps.from[1])); out.set_meta("step", float(head.maps.step)); var e := ResourceSaver.save(out, "res://assets/city_dress/greens.res", ResourceSaver.FLAG_COMPRESS); if e: push_error(error_string(e))
	print("GREENS %d meshes" % n)
