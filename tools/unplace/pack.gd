extends SceneTree
## Raw meshes from the bench (.godot/unplace_build/*.bin, see tools/unplace/out.py) into Godot's own, with plainer copies for farther away.
## Godot --headless --path . --script tools/unplace/pack.gd [-- name name ...]
## They come from the bench finer than anybody can see. sizes.json says how large each of them stands in the place; as many triangles stay as it takes to be no more than half a centimetre off at that size, a whole one for what stands twice as large as it was made, and one and a half for what stands four times as large and is seen from further away; but never fewer than LEAST, and never fewer than a quarter.

const KINDS := { "vertex": [Mesh.ARRAY_VERTEX, 12], "normal": [Mesh.ARRAY_NORMAL, 12], "tangent": [Mesh.ARRAY_TANGENT, 16], "uv": [Mesh.ARRAY_TEX_UV, 8], "uv2": [Mesh.ARRAY_TEX_UV2, 8], "color": [Mesh.ARRAY_COLOR, 16] }

const LEAST := 20000
const UNUSED := ["first_*"]
## What is sculpted in its full size, and hangs so high that one only sees it from far.
const HIGH := { "curtain_l": 0.015, "curtain_r": 0.015 }
## Leaves are cards, each of them bent over a good twenty triangles, and simplifying takes whole cards away. So from here on (metres) a card keeps so many squares along its edge, and nothing else of it changes.
const CARDS := { "jacaranda_tree_leaves": [[18.0, 2], [45.0, 1]] }
const DOT := 0.00142		# what one dot of a picture 1080 high covers, a metre away


func _init() -> void:
	var sizes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/unplace/sizes.json"))
	var from := "res://.godot/unplace_build/"; var only := OS.get_cmdline_user_args(); var n := 0; var tris := 0
	for f in DirAccess.get_files_at(from):
		var id := f.get_basename(); if f.get_extension() != "bin" or not only.is_empty() and not Array(only).any(func(o: String) -> bool: return id.match(o)) or UNUSED.any(func(o: String) -> bool: return id.match(o)): continue
		var b := FileAccess.get_file_as_bytes(from + f); var h := b.decode_u32(0); var head: Dictionary = JSON.parse_string(b.slice(4, 4 + h).get_string_from_utf8()); var at := 4 + h; var im := ImporterMesh.new(); var most := 0
		for s: Dictionary in head.surfaces:
			var c := int(s.vertices); var a := []; a.resize(Mesh.ARRAY_MAX)
			for k: String in s.has:
				var part := b.slice(at, at + c * int(KINDS[k][1])); at += c * int(KINDS[k][1]); var to: int = KINDS[k][0]
				match k:
					"vertex", "normal": a[to] = part.to_vector3_array()
					"tangent": a[to] = part.to_float32_array()
					"uv", "uv2": a[to] = part.to_vector2_array()
					"color": a[to] = part.to_color_array()
			a[Mesh.ARRAY_INDEX] = b.slice(at, at + int(s.index) * 4).to_int32_array(); at += int(s.index) * 4; most += int(s.index) / 3; im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, s.name, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		if head.lods: im.generate_lods(head.merge, head.split, []); im = _enough(im, float(sizes.get(id, 1.0)), head, HIGH.get(id, 0.0)); im = _leaves(im, float(sizes.get(id, 1.0)))
		var left := 0; for i in im.get_surface_count(): left += im.get_surface_arrays(i)[Mesh.ARRAY_INDEX].size() / 3
		var m := im.get_mesh(); m.resource_name = id; var to_ := "res://assets/unplace/%s/" % head.folder; DirAccess.make_dir_recursive_absolute(to_); var e := ResourceSaver.save(m, to_ + id + ".res", ResourceSaver.FLAG_COMPRESS)
		if e: push_error("%s: %s" % [f, error_string(e)])
		print("%-22s %7d of %7d triangles, %d plainer copies, %5d KB" % [id, left, most, im.get_surface_lod_count(0), FileAccess.get_file_as_bytes(to_ + id + ".res").size() / 1024]); n += 1; tris += left
	print("PACKED %d meshes, %d triangles" % [n, tris]); quit()


func _enough(im: ImporterMesh, k: float, head: Dictionary, high: float) -> ImporterMesh:
	var best := []; var fine := high if high > 0.0 else 0.015 if k >= 4.0 else 0.010 if k >= 2.0 else 0.005
	for i in im.get_surface_count():
		var l := -1
		for n in mini(im.get_surface_lod_count(i), 2):
			if im.get_surface_lod_size(i, n) * k <= fine and im.get_surface_lod_indices(i, n).size() >= LEAST * 3: l = n
		best.append(l)
	if best.max() < 0: return im
	var out := ImporterMesh.new()
	for i in im.get_surface_count():
		var a := im.get_surface_arrays(i) if best[i] < 0 else _only(im.get_surface_arrays(i), im.get_surface_lod_indices(i, best[i])); out.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, im.get_surface_name(i), Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	out.generate_lods(head.merge, head.split, []); return out
## Those triangles, and of the corners only the ones they have.
func _only(a: Array, index: PackedInt32Array) -> Array:
	var count := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(); var to := PackedInt32Array(); to.resize(count); to.fill(-1); var keep := PackedInt32Array(); var ix := PackedInt32Array(); ix.resize(index.size())
	for i in index.size():
		var v := index[i]
		if to[v] < 0:
			to[v] = keep.size(); keep.append(v)
		ix[i] = to[v]
	var out := []; out.resize(Mesh.ARRAY_MAX); out[Mesh.ARRAY_INDEX] = ix
	for q: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if a[q] == null: continue
		var from = a[q]; var part = from.duplicate(); var wide: int = from.size() / count; part.resize(keep.size() * wide)
		for i in keep.size(): for w in wide: part[i * wide + w] = from[keep[i] * wide + w]
		out[q] = part
	return out


func _leaves(im: ImporterMesh, k: float) -> ImporterMesh:
	if not range(im.get_surface_count()).any(func(i: int) -> bool: return CARDS.has(im.get_surface_name(i))): return im
	var out := ImporterMesh.new()
	for i in im.get_surface_count():
		var a := im.get_surface_arrays(i); var lods := {}; var n := im.get_surface_name(i)
		if CARDS.has(n): for q: Array in CARDS[n]: lods[float(q[0]) * DOT / k] = _cards(a, q[1])
		else: for l in im.get_surface_lod_count(i): lods[im.get_surface_lod_size(i, l)] = im.get_surface_lod_indices(i, l)
		out.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, null, n, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return out
## Every card with only so many squares along its edge: each corner goes to whichever of its corners is nearest to a crossing of that grid, on the picture that is on the card.
func _cards(a: Array, squares: int) -> PackedInt32Array:
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; _up = PackedInt32Array(range(uv.size()))
	for t in range(0, ix.size(), 3): for e in 2: var p := _top(ix[t]); var q := _top(ix[t + 1 + e]); _up[maxi(p, q)] = mini(p, q)
	var low := {}; var high := {}; for v in uv.size(): var c := _top(v); low[c] = (low.get(c, uv[v]) as Vector2).min(uv[v]); high[c] = (high.get(c, uv[v]) as Vector2).max(uv[v])
	var best := {}; var least := {}; var side := squares + 1; var cell := PackedInt32Array(); cell.resize(uv.size())
	for v in uv.size():
		var c := _top(v); var at := (uv[v] - (low[c] as Vector2)) / ((high[c] as Vector2) - (low[c] as Vector2)).max(Vector2(1e-6, 1e-6)) * squares; var node := at.round(); cell[v] = c * side * side + int(node.y) * side + int(node.x); var d := at.distance_squared_to(node)
		if d < float(least.get(cell[v], 9.0)): least[cell[v]] = d; best[cell[v]] = v
	var to := PackedInt32Array(); var had := {}
	for t in range(0, ix.size(), 3):
		var p: int = best[cell[ix[t]]]; var q: int = best[cell[ix[t + 1]]]; var r: int = best[cell[ix[t + 2]]]; if p == q or q == r or r == p: continue
		var key := [mini(p, mini(q, r)), p + q + r, maxi(p, maxi(q, r))]; if had.has(key): continue
		had[key] = true; to.append_array([p, q, r])
	return to
var _up := PackedInt32Array()
func _top(v: int) -> int:
	while _up[v] != v:
		_up[v] = _up[_up[v]]; v = _up[v]
	return v
