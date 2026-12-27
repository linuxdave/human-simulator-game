extends Node
## Rock faces come from photographs: thin as paper, open at the back and torn along the edges. This gives them edges as thick as a rock.
## The torn rim is smoothed, and from there the stone goes on into the hill. The solid copy in data/collision.json gets the very same edge.
##   godot --headless --path . res://tools/thick_rocks.tscn
const ROCKS := ["cliff_a", "cliff_b"]
const ROWS := [0.0, 0.30, 0.95, 1.9]		# how far behind the rim each row of the new edge lies, in metres
const FOOT := 0.6		# lower than this it stands in the sea bed or in the earth
func arg(n: String, d: String) -> String: var a := OS.get_cmdline_user_args(); var i := a.find(n); return a[i + 1] if i >= 0 else d
static func raw(asset: String) -> Mesh:
	var root := (load("res://assets/nature/nature.gltf") as PackedScene).instantiate(); var m: Mesh = (root.find_child(asset, true, false) as MeshInstance3D).mesh; root.free(); return m
## Points that lie in the same place get the same number.
static func weld(v: PackedVector3Array) -> PackedInt32Array:
	var id := {}; var out := PackedInt32Array(); out.resize(v.size())
	for i in v.size(): out[i] = id.get_or_add(Vector3i((v[i] * 2000.0).round()), id.size())
	return out
## The longest rim of a shell in order: [welded point, corner of the triangle at that edge, the corner opposite of it].
static func rim(idx: PackedInt32Array, w: PackedInt32Array) -> Array:
	var e := {}; for t in range(0, idx.size(), 3): for c in 3: e[Vector2i(w[idx[t + c]], w[idx[t + (c + 1) % 3]])] = [idx[t + c], idx[t + (c + 1) % 3], idx[t + (c + 2) % 3]]
	var next := {}; for k: Vector2i in e: if not e.has(Vector2i(k.y, k.x)): (next.get_or_add(k.x, []) as Array).append(k)
	var best := []
	while not next.is_empty():
		var first: int = next.keys()[0]; var at := first; var loop := []
		while next.has(at):
			var k: Vector2i = next[at].pop_back(); if next[at].is_empty(): next.erase(at)
			loop.append([k.x, e[k][0], e[k][1], e[k][2]]); at = k.y
			if at == first: break
		if loop.size() > best.size(): best = loop
	return best
static func normal(a: Vector3, b: Vector3, c: Vector3) -> Vector3: return -(b - a).cross(c - a)
func _ready() -> void:
	var text := FileAccess.get_file_as_string(arg("--table", "res://data/collision.json")); var table: Dictionary = JSON.parse_string(text); DirAccess.make_dir_recursive_absolute("res://assets/rocks")
	for asset: String in ROCKS:
		var m := raw(asset); var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var w := weld(v); var loop := rim(idx, w)
		var guide := smooth(v, idx, w, loop); a[Mesh.ARRAY_VERTEX] = v
		var way := ways(v, idx, w, loop, guide); var old := idx.size() / 3; var skirt := edge(guide, way, loop, uv, v)
		var count := v.size(); var b := skirt.commit_to_arrays(); var more: PackedInt32Array = b[Mesh.ARRAY_INDEX]; for i in more.size(): more[i] += count
		for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV]: a[k].append_array(b[k])
		for k in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0]: a[k] = null
		var lods := {}; for q: Dictionary in RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", []): var l := Packs._numbers(q.index_data, count); l.append_array(more); lods[q.edge_length] = l
		idx.append_array(more); a[Mesh.ARRAY_INDEX] = idx; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods); out.surface_set_name(0, m.surface_get_material(0).resource_name); out.resource_name = asset
		var err := ResourceSaver.save(out, "res://assets/rocks/%s.res" % asset, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d triangles and %d for the edge, %d points on the rim, levels %s, saved %d" % [asset, old, more.size() / 3, loop.size(), lods.keys(), err])
		# and the solid one
		var flat: Array = table["nature/" + asset][0].v; var sv := PackedVector3Array(); for i in range(0, flat.size(), 3): sv.append(Vector3(flat[i], flat[i + 1], flat[i + 2]))
		var si := PackedInt32Array(range(sv.size())); var sw := weld(sv); var sl := rim(si, sw); var far := 0.0; var to := {}; var sway := []; var sg := PackedVector3Array()
		for r: Array in sl:
			var p := sv[r[1]]; var near := 0; for i in guide.size(): if guide[i].distance_squared_to(p) < guide[near].distance_squared_to(p): near = i
			var q := p; if p.y > FOOT: q = guide[near]; for i: int in [near - 1, near]: var c := Geometry3D.get_closest_point_to_segment(p, guide[posmod(i, guide.size())], guide[(i + 1) % guide.size()]); if c.distance_to(p) < q.distance_to(p): q = c
			far = maxf(far, p.distance_to(q)); to[r[0]] = q; sg.append(q); sway.append(way[near])
		for i in sv.size(): if to.has(sw[i]): sv[i] = to[sw[i]]
		var faces := edge(sg, sway, sl, PackedVector2Array(), sv, [0.0, 0.95, 1.9]).commit().get_faces(); sv.append_array(faces); var row := PackedStringArray(); for p in sv: for k in 3: row.append(String.num(snappedf(p[k], 0.001), 3))
		var from := text.find('"nature/%s"' % asset); from = text.find("[", from); var end := from; var deep := 0
		while true:
			var c := text[end]; if c == "[": deep += 1
			elif c == "]": deep -= 1
			end += 1; if deep == 0: break
		text = text.substr(0, from) + '[{"kind":"mesh","v":[%s]}]' % ",".join(row) + text.substr(end)
		print("  solid: %d triangles, %d of them for the edge; its rim moved %.2f m at most" % [sv.size() / 3, faces.size() / 3, far])
	var f := FileAccess.open("res://data/collision.json", FileAccess.WRITE); f.store_string(text); f.close(); get_tree().quit()
## Takes the teeth out of the rim: every point goes a little towards its neighbours, many times, but no triangle may turn over. Changes v and gives back the rim.
func smooth(v: PackedVector3Array, idx: PackedInt32Array, w: PackedInt32Array, loop: Array) -> PackedVector3Array:
	var n := loop.size(); var p := PackedVector3Array(); for r: Array in loop: p.append(v[r[1]])
	var was := p.duplicate(); var length := 0.0; for i in n: length += p[i].distance_to(p[(i + 1) % n])
	var turns := int(60.0 / pow(length / n / 0.1, 0.9)) + 4
	for k in turns * 2:
		var q := p.duplicate(); var much := 0.5 if k % 2 == 0 else -0.47
		for i in n: if was[i].y > FOOT: q[i] = p[i].lerp((p[posmod(i - 1, n)] + p[(i + 1) % n]) * 0.5, much)
		p = q
	for i in n: if p[i].distance_to(was[i]) > 0.75: p[i] = was[i] + (p[i] - was[i]).limit_length(0.75)
	var part := PackedFloat32Array(); part.resize(n); part.fill(1.0); var row := {}; for i in n: row[loop[i][0]] = i
	var touch := []; for t in range(0, idx.size(), 3): if row.has(w[idx[t]]) or row.has(w[idx[t + 1]]) or row.has(w[idx[t + 2]]): touch.append(t)
	var place := func(k: int) -> Vector3: var i: int = row.get(w[k], -1); return v[k] if i < 0 else was[i].lerp(p[i], part[i])
	for turn in 12:
		var bad := 0
		for t: int in touch:
			var x := normal(v[idx[t]], v[idx[t + 1]], v[idx[t + 2]]); var y := normal(place.call(idx[t]), place.call(idx[t + 1]), place.call(idx[t + 2])); if y.length() > 1e-7 and x.normalized().dot(y.normalized()) > 0.25: continue
			bad += 1; for c in 3: var i: int = row.get(w[idx[t + c]], -1); if i >= 0: part[i] *= 0.6
		if bad == 0: break
	var most := 0.0; for i in n: p[i] = was[i].lerp(p[i], part[i]); most = maxf(most, p[i].distance_to(was[i]))
	for k in v.size(): if row.has(w[k]): v[k] = p[row[w[k]]]
	print("  rim of %.1f m smoothed, at most %.2f m" % [length, most]); return p
## Which way the stone goes on behind each point of the rim: away from the face, into the hill and a little down.
func ways(v: PackedVector3Array, idx: PackedInt32Array, w: PackedInt32Array, loop: Array, g: PackedVector3Array) -> Array:
	var n := loop.size(); var sum := {}; for r: Array in loop: sum[r[0]] = Vector3.ZERO
	for t in range(0, idx.size(), 3): for c in 3: if sum.has(w[idx[t + c]]): sum[w[idx[t + c]]] += normal(v[idx[t]], v[idx[t + 1]], v[idx[t + 2]])
	var out := []; for r: Array in loop: out.append((-(sum[r[0]] as Vector3).normalized() + Vector3(0, -0.15, 0.7)).normalized())
	for k in 3:
		var q := out.duplicate()
		for i in n:
			var s := Vector3.ZERO; var j := i; var gone := 0.0
			while gone < 0.9 and j < i + n: s += out[j % n]; gone += g[j % n].distance_to(g[(j + 1) % n]); j += 1
			j = i; gone = 0.0
			while gone < 0.9 and j > i - n: s += out[posmod(j, n)]; gone += g[posmod(j, n)].distance_to(g[posmod(j - 1, n)]); j -= 1
			q[i] = s.normalized()
		out = q
	return out
func edge(g: PackedVector3Array, way: Array, loop: Array, uv: PackedVector2Array, v: PackedVector3Array, rows := ROWS) -> SurfaceTool:
	var n := g.size(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var rough := FastNoiseLite.new(); rough.seed = 4; rough.frequency = 0.55
	var at := func(i: int, r: int) -> Vector3: var d: float = rows[r]; var p: Vector3 = g[i] + (way[i] as Vector3) * d; var q := p * 1.0; return p + Vector3(rough.get_noise_3dv(q), rough.get_noise_3dv(q + Vector3(31, 0, 0)) * 0.6, rough.get_noise_3dv(q + Vector3(0, 0, 47))) * 0.55 * minf(d, 1.0)
	var look := func(i: int, r: int) -> Vector2:
		if uv.is_empty(): return Vector2.ZERO
		var c: Array = loop[i]; var mid := (v[c[1]] + v[c[2]]) * 0.5; var u := (uv[c[1]] + uv[c[2]]) * 0.5; var slope := (uv[c[3]] - u) / maxf(v[c[3]].distance_to(mid), 0.05); return uv[c[1]] + slope.limit_length(0.12) * float(rows[r])
	for i in n:
		var j := (i + 1) % n; if g[i].y < FOOT and g[j].y < FOOT: continue
		for r in rows.size() - 1:
			for q: Array in [[j, r], [i, r], [i, r + 1], [j, r], [i, r + 1], [j, r + 1]]: st.set_uv(look.call(q[0], q[1])); st.add_vertex(at.call(q[0], q[1]))
	st.generate_normals(); st.index()
	if not uv.is_empty(): st.generate_tangents()
	return st
