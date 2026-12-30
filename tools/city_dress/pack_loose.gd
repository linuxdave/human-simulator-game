extends Node
## What can be knocked over, from the workbench (tools/city_dress/loosen.py) into Godot's own: assets/city_dress/loose/<kind>.res holds the parts with their solid shapes, data/city_dress/loose.json says what they are called, what they weigh and what comes out of them.
## What does not come from the workbench (the bins of the old town, the benches laid by MuseKit) is taken apart right here.
## Godot --headless --path . res://tools/city_dress/pack_loose.tscn [-- --test-save]
const FROM := "res://.godot/city_build/loose/"
const TO := "res://assets/city_dress/loose/"
const LIST := "res://data/city_dress/loose.json"
## kind -> how fast, points, what comes out, and its parts: name, weight, sort, and from which height up a bit of the mesh belongs to it
const FOUND := {
	"town/paris_trashcan_01a_1": { "speed": 1.2, "points": 25, "out": ["rubbish", 16], "parts": [["bin", 13.0, "bin", -1.0], ["lid", 2.1, "lid", 1.15]] },
	"kit/bench_0": { "speed": 4.0, "points": 20, "out": [], "parts": [["bench", 40.0, "wood", -1.0]], "cut": 0.47 },
}
## From the landfill, where people have thrown it away already: how much larger than there, weight, sort, and how often it lies in a bin.
const DUMP := {
	"one_banana": [1.6, 0.18, "fruit", 2], "one_fishbone": [1.05, 0.06, "card", 4], "one_pizza": [1.0, 0.35, "card", 3], "one_pizza_shut": [1.0, 0.45, "card", 3], "one_news_a": [0.85, 0.12, "sheet", 4], "one_news_b": [0.85, 0.12, "sheet", 4], "one_flyer": [1.2, 0.04, "sheet", 4],
	"one_wrapper": [1.0, 0.03, "sheet", 3], "one_soda_a": [1.35, 0.05, "tin", 5], "one_soda_b": [1.35, 0.05, "tin", 5], "one_soda_c": [1.35, 0.05, "tin", 5], "one_tin_c": [1.25, 0.2, "tin", 3], "one_can": [1.1, 0.35, "tin", 3], "one_bottle_a": [1.1, 0.5, "bottle", 4], "one_bottle_b": [1.1, 0.5, "bottle", 4],
	"one_jug": [0.9, 0.2, "tin", 2], "one_spray": [0.9, 0.2, "tin", 2], "one_carrier_a": [0.75, 0.3, "bag", 3], "one_carrier_b": [0.75, 0.3, "bag", 3], "one_carrier_c": [0.75, 0.3, "bag", 2], "one_roll": [0.8, 0.1, "sheet", 2], "one_teddy": [0.7, 0.4, "soft", 1], "one_plunger": [0.9, 0.5, "rubber", 1], "one_duck": [0.8, 0.15, "duck", 1],
}
var list := {}


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(TO); var n := 0
	for f in DirAccess.get_files_at(FROM): if f.get_extension() == "bin": _pack(FROM + f); n += 1
	for k: String in FOUND: _found(k, FOUND[k]); n += 1
	_dump(); n += 1
	var out := FileAccess.open(LIST, FileAccess.WRITE); var rows := PackedStringArray(); var names := list.keys(); names.sort(); for k: String in names: rows.append("%s: %s" % [JSON.stringify(k), JSON.stringify(list[k])])
	out.store_string("{\"v\": 1, \"kinds\": {\n%s\n}}\n" % ",\n".join(rows)); out.close(); print("LOOSE | %d kinds, %d parts" % [n, list.values().reduce(func(s: int, d: Dictionary) -> int: return s + d.parts.size(), 0)]); get_tree().quit()


## The meshes stay where they are; only how they are solid, and what they weigh, is new.
func _dump() -> void:
	var lib := MeshLibrary.new(); var rows := []
	for k: String in DUMP:
		var m: ArrayMesh = load("res://assets/landfill/mesh/%s.res" % k); var pts := PackedVector3Array(); for s in m.get_surface_count(): pts.append_array(m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
		var mid := m.get_aabb().get_center(); var h := ConvexPolygonShape3D.new(); h.margin = 0.006; h.points = _thick(PackedVector3Array(Array(_corners(pts, 0.004)).map(func(q: Vector3) -> Vector3: return q - mid))); var id := rows.size(); lib.create_item(id); lib.set_item_name(id, k); lib.set_item_mesh(id, m); lib.set_item_shapes(id, [h, Transform3D()]); var d: Array = DUMP[k]
		rows.append({ "n": k, "kg": d[1], "sort": d[2], "at": [0, 0, 0], "k": d[0], "often": d[3] })
	_keep("dump", lib, rows, { "speed": 0, "points": 0, "out": [] })
## Paper is as thick as paper board, or it would fall through the ground.
func _thick(v: PackedVector3Array) -> PackedVector3Array:
	var b := AABB(v[0], Vector3.ZERO); for q in v: b = b.expand(q)
	if b.size.y >= 0.03: return v
	for i in v.size(): v[i].y = signf(v[i].y - b.get_center().y + 1e-6) * 0.015 + b.get_center().y
	return v


static func file(kind: String) -> String: return TO + kind.replace("/", "_") + ".res"


func _pack(path: String) -> void:
	var b := FileAccess.get_file_as_bytes(path); var h := b.decode_u32(0); var head: Dictionary = JSON.parse_string(b.slice(4, 4 + h).get_string_from_utf8()); var at := 4 + h; var lib := MeshLibrary.new(); var rows := []
	for q: Dictionary in head.parts:
		var m := ArrayMesh.new(); var id := rows.size(); lib.create_item(id); lib.set_item_name(id, q.name); var mid := Vector3(q.at[0], q.at[1], q.at[2])
		for s: Dictionary in q.surfaces:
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
				if k == 0: a[Mesh.ARRAY_INDEX] = i
				else: lods[float(s.errors[k])] = i
				k += 1
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); m.surface_set_name(m.get_surface_count() - 1, s.part)
		m.resource_name = q.name; lib.set_item_mesh(id, m); lib.set_item_shapes(id, q.shapes.map(func(s: Array) -> Array: return _shape(s, mid)).reduce(func(o: Array, s: Array) -> Array: return o + s, []))
		var row := { "n": q.name, "kg": q.kg, "sort": q.sort, "at": [mid.x, mid.y, mid.z].map(func(x: float) -> float: return snappedf(x, 0.0001)) }; if int(q.get("often", 2)) != 2: row.often = int(q.often)
		rows.append(row)
	_keep(head.kind, lib, rows, head)


func _keep(kind: String, lib: MeshLibrary, rows: Array, d: Dictionary) -> void:
	var e := ResourceSaver.save(lib, file(kind), ResourceSaver.FLAG_COMPRESS); if e: push_error("%s: %s" % [kind, error_string(e)])
	list[kind] = { "speed": d.speed, "points": d.points, "out": d.out, "parts": rows }


## What is solid of a part, about its own middle.
static func _shape(s: Array, mid: Vector3) -> Array:
	match s[0]:
		"hull":
			var h := ConvexPolygonShape3D.new(); var v := PackedVector3Array(); var a: Array = s[1]; for i in range(0, a.size(), 3): v.append(Vector3(a[i], a[i + 1], a[i + 2]) - mid)
			h.points = v; h.margin = 0.01; return [h, Transform3D()]
		"ball": var o := SphereShape3D.new(); o.radius = s[4]; return [o, Transform3D(Basis(), Vector3(s[1], s[2], s[3]) - mid)]
		"cyl": var y := Vector3(s[4], s[5], s[6]).normalized(); var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized(); var c := CylinderShape3D.new(); c.radius = s[7]; c.height = s[8]; c.margin = 0.01; return [c, Transform3D(Basis(x, y, x.cross(y)), Vector3(s[1], s[2], s[3]) - mid)]
	return []


# ---- what was not made at the workbench ------------------------------------------------------------------------------------
func _found(kind: String, d: Dictionary) -> void:
	var p := DressCells.piece(kind); var m: ArrayMesh = p.mesh; var lib := MeshLibrary.new(); var rows := []; var sets := []; var all: Array = d.parts
	for part in all.size(): sets.append(ArrayMesh.new())
	var pts := []; for part in all.size(): pts.append(PackedVector3Array())
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var whose := _bits(v, a[Mesh.ARRAY_INDEX]); var cut: Array[PackedInt32Array] = []; for part in all.size(): cut.append(PackedInt32Array())
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var low := {}; for i in idx: low[whose[i]] = minf(low.get(whose[i], INF), v[i].y)
		for t in range(0, idx.size(), 3):
			var to := 0; for part in all.size(): if low[whose[idx[t]]] >= float(all[part][3]): to = part
			for j in 3: cut[to].append(idx[t + j]); pts[to].append(v[idx[t + j]])
		for part in all.size():
			if cut[part].is_empty(): continue
			var o := a.duplicate(); o[Mesh.ARRAY_INDEX] = cut[part]; var st := SurfaceTool.new(); st.create_from_arrays(o); st.optimize_indices_for_cache(); (sets[part] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _used(o), [], {}, m.surface_get_format(s) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); (sets[part] as ArrayMesh).surface_set_name((sets[part] as ArrayMesh).get_surface_count() - 1, "=%d" % s)
	for part in all.size():
		var layers := [pts[part]]; if d.has("cut"): layers = [PackedVector3Array(Array(pts[part]).filter(func(q: Vector3) -> bool: return q.y <= d.cut)), PackedVector3Array(Array(pts[part]).filter(func(q: Vector3) -> bool: return q.y >= d.cut - 0.05))]
		var box := AABB(pts[part][0], Vector3.ZERO); for q: Vector3 in pts[part]: box = box.expand(q)
		var mid := box.get_center(); var shapes := []; for l: PackedVector3Array in layers: var h := ConvexPolygonShape3D.new(); h.margin = 0.01; h.points = PackedVector3Array(Array(_corners(l)).map(func(q: Vector3) -> Vector3: return q - mid)); shapes.append_array([h, Transform3D()])
		var own := _moved(sets[part], -mid); if d.parts[part][0] == "bin": _hollow(own, mid)
		lib.create_item(part); lib.set_item_name(part, all[part][0]); lib.set_item_mesh(part, own); lib.set_item_shapes(part, shapes); rows.append({ "n": all[part][0], "kg": all[part][1], "sort": all[part][2], "at": [snappedf(mid.x, 0.0001), snappedf(mid.y, 0.0001), snappedf(mid.z, 0.0001)] })
	_keep(kind, lib, rows, d)


## Which corners hang together.
func _bits(v: PackedVector3Array, idx: PackedInt32Array) -> PackedInt32Array:
	var key := {}; var w := PackedInt32Array(); w.resize(v.size()); for i in v.size(): var k := (v[i] * 2000.0).round(); if not key.has(k): key[k] = key.size()
	for i in v.size(): w[i] = key[(v[i] * 2000.0).round()]
	var up := PackedInt32Array(range(key.size())); var changed := true
	while changed:
		changed = false
		for t in range(0, idx.size(), 3):
			var a := w[idx[t]]; var b := w[idx[t + 1]]; var c := w[idx[t + 2]]; var l := mini(up[a], mini(up[b], up[c])); if up[a] != l or up[b] != l or up[c] != l: up[a] = l; up[b] = l; up[c] = l; changed = true
	for i in v.size(): w[i] = up[w[i]]
	return w


## The same surface with only those corners that a triangle still needs.
func _used(a: Array) -> Array:
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var to := {}; var from := PackedInt32Array(); var out := PackedInt32Array(); for i in idx: if not to.has(i): to[i] = from.size(); from.append(i)
	for i in idx: out.append(to[i])
	var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(); var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_INDEX] = out
	for k in Mesh.ARRAY_MAX:
		if k == Mesh.ARRAY_INDEX or a[k] == null: continue
		var src: Variant = a[k]; var wide: int = src.size() / n; var o: Variant = src.duplicate(); o.resize(from.size() * wide); for i in from.size(): for j in wide: o[i * wide + j] = src[from[i] * wide + j]
		r[k] = o
	return r
func _moved(m: ArrayMesh, by: Vector3) -> ArrayMesh:
	var r := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; for i in v.size(): v[i] += by
		a[Mesh.ARRAY_VERTEX] = v; r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(s) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); r.surface_set_name(s, m.surface_get_name(s))
	return r


## A few corners that say how large something is.
func _corners(v: PackedVector3Array, near := 0.01) -> PackedVector3Array:
	var r := {}; for e: float in [-72.0, -36.0, -4.0, 4.0, 36.0, 72.0]: for i in 12:
		var a := TAU * i / 12.0; var d := Vector3(cos(deg_to_rad(e)) * sin(a), sin(deg_to_rad(e)), cos(deg_to_rad(e)) * cos(a)); var best := v[0]; for q in v: if q.dot(d) > best.dot(d): best = q
		r[best.snapped(Vector3.ONE * near)] = best
	return PackedVector3Array(r.values())


## What one sees of a bin once its lid has gone: walls, a floor, and the dark. It is as wide as the bin at that height, a finger's breadth less.
func _hollow(m: ArrayMesh, mid: Vector3) -> void:
	var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var top := -INF; for q in v: top = maxf(top, q.y)
	print("bin: from %.2f to %.2f" % [m.get_aabb().position.y + mid.y, top + mid.y])
