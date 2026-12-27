extends Node
## Two houses of the old town were made as stage sets. The corner house with the green gate (three of them stand in the town) has a front and an inner wall two metres behind it, and the gap between
## them was open at the back: one could walk in and stand behind the house front, which is only painted on one side. The bistro house had no back at all above its dining room.
## This builds the missing walls, with windows, shutters, sills and drainpipes like those of the other backs (tools/town_backs.py), and gives them something solid.
## It also mends solid shapes that did not fit what is drawn: the dining room's floor reached out into the yard and the street, its walls ended at half their height and over it hung an invisible
## ceiling, too low by more than a metre; one could walk through a piece of the house front beside it; under the baker's overhang the air was solid two metres too low; and the awnings, which throw
## one back up, were as high as their highest edge all over, so that one bounced on the air above the cloth.
##   godot --headless --path . res://tools/town_walls.tscn        (after tools/thick_rocks.tscn, which works on the same table)
const TURNS := 0.5			# how often a picture is laid out on every metre of wall
const THICK := 0.3
## In the measure of the house itself. from, to: along the wall, seen from above; out: the side it is seen from; windows: how far along, how high up, shutters closed or not. Without a stone it is
## only solid: there the wall is drawn already. The last one closes the slit between the bistro and its neighbour
const HOUSES := {
	"paris_building_6": [
		{ "from": [8.17, -9.63], "to": [7.55, -7.86], "out": [0.9455, 0.326], "y": [-0.35, 16.45], "stone": "Concrete_smooth_blend_03_084" },
		{ "from": [1.11, 10.86], "to": [0.54, 12.53], "out": [0.9455, 0.326], "y": [-0.35, 16.45], "stone": "Concrete_smooth_blend_03_084" }],
	"paris_building_01_main_1": [
		{ "from": [8.91, -1.50], "to": [1.07, -5.79], "out": [0.48, -0.877], "y": [-0.72, 16.32], "stone": "Concrete_Plaster_034", "shutters": "wood_painted_cian_01_074", "foot": 0.95, "cornice": true, "pipe": 3.34,
		  "windows": [[1.85, 1.95, false], [4.85, 1.95, true], [1.85, 5.35, false], [4.85, 5.35, false], [1.85, 8.70, true], [4.85, 8.70, false], [1.85, 12.05, false], [4.85, 12.05, false]] },
		{ "from": [2.72, 7.36], "to": [5.03, 8.29], "out": [-0.37, 0.93], "y": [-0.72, 4.10] },
		{ "from": [4.47, 8.06], "to": [5.03, 8.29], "out": [-0.37, 0.93], "y": [-0.72, 14.0], "stone": "Concrete_Plaster_034" }],
}
const SILL := "concrete_plaster_grey_01_065"
const FRAME := "wood_painted_grey_01_067"
const ROOM := "window_room"
var parts := {}				# material -> SurfaceTool
var dice := RandomNumberGenerator.new()


func _ready() -> void:
	var text := FileAccess.get_file_as_string("res://data/collision.json"); var table: Dictionary = JSON.parse_string(text); DirAccess.make_dir_recursive_absolute("res://assets/walls"); Packs.need("town")
	for asset: String in HOUSES:
		parts = {}; dice.seed = 11; var solid := []
		for w: Dictionary in HOUSES[asset]:
			var a := Vector3(w.from[0], 0, w.from[1]); var b := Vector3(w.to[0], 0, w.to[1]); var out := Vector3(w.out[0], 0, w.out[1]); var along := (b - a).normalized(); if along.cross(Vector3.UP).dot(out) < 0.0: var c := a; a = b; b = c; along = -along
			out = along.cross(Vector3.UP); var f := Transform3D(Basis(along, Vector3.UP, out), a); var long := a.distance_to(b)
			if w.has("stone"):		# from both sides: over the roofs or through a gap one may see the inner one
				quad(w.stone, f, Vector3(0, w.y[0], 0), Vector3(long, w.y[0], 0), Vector3(long, w.y[1], 0), Vector3(0, w.y[1], 0), Vector3(0, 0, 1)); quad(w.stone, f, Vector3(0, w.y[0], -THICK), Vector3(long, w.y[0], -THICK), Vector3(long, w.y[1], -THICK), Vector3(0, w.y[1], -THICK), Vector3(0, 0, -1)); wall_things(f, w, long)
			solid.append(box_of(f, Vector3(long * 0.5, (w.y[0] + w.y[1]) * 0.5, -THICK * 0.5), Vector3(long, w.y[1] - w.y[0], THICK)))
		var m := ArrayMesh.new(); var tris := 0
		for k: String in parts: var st: SurfaceTool = parts[k]; st.index(); st.generate_tangents(); st.commit(m); m.surface_set_name(m.get_surface_count() - 1, k); tris += m.surface_get_array_index_len(m.get_surface_count() - 1) / 3
		m.resource_name = asset + "__wall"; print("%s: %d walls, %d triangles, materials %s, saved %d" % [asset, HOUSES[asset].size(), tris, parts.keys(), ResourceSaver.save(m, "res://assets/walls/%s.res" % asset, ResourceSaver.FLAG_COMPRESS)])
		var list: Array = table["town/" + asset].filter(func(s: Dictionary) -> bool: return not s.has("wall")); if asset == "paris_building_01_main_1": list = overhang(list, 2.6, 4.07)
		list.append_array(solid); text = put(text, "town/" + asset, list)
	text = put(text, "town/paris_building_10", overhang(table["town/paris_building_10"], 2.6, 4.34)); text = put(text, "town/paris_building_01_interior_1", dining_room(table["town/paris_building_01_interior_1"]))
	for key: String in table: if (table[key] as Array).any(func(s: Dictionary) -> bool: return s.get("bounce", 0) == 1): text = put(text, key, [{ "kind": "hull", "v": cloth(key), "bounce": 1 }])
	var o := FileAccess.open("res://data/collision.json", FileAccess.WRITE); o.store_string(text); o.close(); get_tree().quit()


func box_of(f: Transform3D, at: Vector3, size: Vector3) -> Dictionary:
	var p := f * at; var b := []; for v: Vector3 in [f.basis.x, f.basis.y, f.basis.z]: for k in 3: b.append(snappedf(v[k], 0.0001))
	return { "kind": "box", "at": [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)], "size": [snappedf(size.x, 0.001), snappedf(size.y, 0.001), snappedf(size.z, 0.001)], "b": b, "wall": 1 }


# ---- what is drawn: every length is along the wall, up, and out of the wall ------------------------------------------------
func part(mat: String) -> SurfaceTool:
	if not parts.has(mat): var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); parts[mat] = st
	return parts[mat]
func quad(mat: String, f: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, turns := TURNS, pane := Color(-1, 0, 0, 0)) -> void:
	var st := part(mat); var order := [a, b, c, a, c, d]; if (b - a).cross(c - a).dot(n) > 0.0: order = [a, c, b, a, d, c]		# seen from the side they face, triangles go round with the clock
	var mid := (a + c) * 0.5; var side := Vector3.UP.cross(f.basis * n)
	for p: Vector3 in order:
		st.set_normal((f.basis * n).normalized()); st.set_uv((Vector2(p.x, -p.y) if absf(n.z) > 0.5 else Vector2(p.z, -p.y) if absf(n.x) > 0.5 else Vector2(p.x, p.z)) * turns)
		if pane.r >= 0.0: var o := f.basis * (p - mid); st.set_color(pane); st.set_uv2(Vector2(o.dot(side), o.y))
		st.add_vertex(f * p)
func block(mat: String, f: Transform3D, at: Vector3, size: Vector3, turns := 0.6) -> void:
	var h := size * 0.5
	for k in 3:
		for s: float in [1.0, -1.0]:
			if k == 2 and s < 0.0: continue		# that side is in the wall
			var n := Vector3.ZERO; n[k] = s; var u := Vector3.ZERO; u[(k + 1) % 3] = h[(k + 1) % 3]; var v := Vector3.ZERO; v[(k + 2) % 3] = h[(k + 2) % 3]; var c := at + n * h[k]; quad(mat, f, c - u - v, c + u - v, c + u + v, c - u + v, n, turns)


func wall_things(f: Transform3D, w: Dictionary, long: float) -> void:
	if w.has("foot"): block(SILL, f, Vector3(long * 0.5, w.y[0] + (w.foot as float) * 0.5, 0.03), Vector3(long, w.foot, 0.06), 0.5)
	if w.has("cornice"): block(SILL, f, Vector3(long * 0.5, w.y[1] - 0.13, 0.07), Vector3(long, 0.30, 0.16), 0.5); block(SILL, f, Vector3(long * 0.5, w.y[1] - 0.36, 0.035), Vector3(long, 0.16, 0.08), 0.5)
	if w.has("pipe"):
		for k in 8:
			var a := TAU * k / 8.0; var b := TAU * (k + 1) / 8.0; var p := Vector3(cos(a), 0, sin(a)) * 0.055 + Vector3(w.pipe, 0, 0.09); var q := Vector3(cos(b), 0, sin(b)) * 0.055 + Vector3(w.pipe, 0, 0.09); var up: Vector3 = Vector3.UP * (w.y[1] - 0.4); var low: Vector3 = Vector3.UP * (w.y[0] + 0.3)
			quad(FRAME, f, p + low, q + low, q + up, p + up, Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5)))
		var y: float = w.y[0] + 1.2
		while y < w.y[1] - 0.6: block(FRAME, f, Vector3(w.pipe, y, 0.06), Vector3(0.16, 0.05, 0.12)); y += 2.4
	for o: Array in w.get("windows", []): window(f, o[0], o[1], o[2], w.shutters)


func window(f: Transform3D, u: float, v: float, closed: bool, shutter: String) -> void:
	const W := 1.15; const H := 1.75; const F := 0.09
	block(SILL, f, Vector3(u, v - H / 2 - 0.06, 0.07), Vector3(W + 0.36, 0.11, 0.24)); block(SILL, f, Vector3(u, v + H / 2 + 0.10, 0.035), Vector3(W + 0.30, 0.17, 0.12))
	for s: float in [-1.0, 1.0]: block(FRAME, f, Vector3(u + s * (W / 2 - F / 2), v, 0.02), Vector3(F, H, 0.10)); block(FRAME, f, Vector3(u, v + s * (H / 2 - F / 2), 0.02), Vector3(W - F * 2, F, 0.10))
	if not closed:
		block(FRAME, f, Vector3(u, v, 0.012), Vector3(0.06, H - F * 2, 0.07)); block(FRAME, f, Vector3(u, v + H * 0.16, 0.010), Vector3(W - F * 2, 0.045, 0.06)); var h := Vector3((W - F * 1.6) * 0.5, (H - F * 1.6) * 0.5, 0); var c := Vector3(u, v, 0.008)
		quad(ROOM, f, c - h, c + Vector3(h.x, -h.y, 0), c + h, c + Vector3(-h.x, h.y, 0), Vector3(0, 0, 1), 0.0, Color(dice.randi_range(0, 255) / 255.0, dice.randi_range(0, 255) / 255.0, W / 5.0, H / 5.0))
	for s: float in [-1.0, 1.0]:
		var at := Vector3(u + s * (W * 0.245 if closed else W * 0.76), v, 0.06 if closed else 0.035); var tall := H - (0.10 if closed else 0.04); block(shutter, f, at, Vector3(W * (0.475 if closed else 0.49), tall, 0.045), 0.9); var y := -H / 2 + 0.18
		while y < H / 2 - 0.1: block(shutter, f, at + Vector3(0, y, 0.03), Vector3(W * 0.405, 0.035, 0.02), 0.9); y += 0.17


# ---- what is solid -----------------------------------------------------------------------------------------------------------
## The lower storey goes on up to the overhang, and the overhang begins where it is drawn.
func overhang(list: Array, was: float, now: float) -> Array:
	for s: Dictionary in list:
		for i in range(1, s.v.size(), 3): if absf(s.v[i] - was) < 0.03: s.v[i] = now if s.v[i] <= was + 0.001 else now + 0.01
	return list


## The dining room: a floor of its own shape, and walls and a ceiling as high as they are drawn.
func dining_room(list: Array) -> Array:
	var m := Packs.mesh("town", "paris_building_01_interior_1"); var all := m.get_faces(); var floor_ := []; var tall := []
	for t in range(0, all.size(), 3):
		var a := all[t]; var b := all[t + 1]; var c := all[t + 2]; var n := -(b - a).cross(c - a); var area := n.length() * 0.5; n = n.normalized(); var hi := maxf(a.y, maxf(b.y, c.y)); var lo := minf(a.y, minf(b.y, c.y))
		if n.y > 0.95 and absf(lo - 4.25) < 0.04 and area > 0.02: for p: Vector3 in [a, b, c]: floor_.append_array([p.x, 0.28, p.z]); tall.append_array([p.x, p.y, p.z])		# its flat roof has the outline of the whole room
		elif n.y > 0.95 and lo > 0.30 and hi < 0.45 and area > 0.1: for p: Vector3 in [a, b, c]: floor_.append_array([p.x, p.y, p.z])		# the step behind the bar
		elif absf(n.y) < 0.2 and hi > 2.6 and area > 0.25 or n.y < -0.9 and lo > 3.4 and area > 0.25: for p: Vector3 in [a, b, c]: tall.append_array([p.x, p.y, p.z])
	print("dining room: %d triangles of floor, %d of walls and ceiling" % [floor_.size() / 9, tall.size() / 9]); return [list[0], { "kind": "mesh", "v": floor_ }, { "kind": "mesh", "v": tall }]
## An awning is as solid as the simplest body around its cloth.
func cloth(key: String) -> Array:
	var all := Packs.mesh(key.get_slice("/", 0), key.get_slice("/", 1)).create_convex_shape(true, false).points; var p := all; var near := 0.03
	while p.size() > 64 or near == 0.03:
		p = PackedVector3Array(); for q in all: if not Array(p).any(func(o: Vector3) -> bool: return o.distance_to(q) < near): p.append(q)
		near += 0.01
	var out := []; for q in p: out.append_array([q.x, q.y, q.z])
	print("%s: %d corners" % [key, p.size()]); return out


## Writes one entry of the table; the rest of the file stays as it is, letter for letter.
func put(text: String, key: String, list: Array) -> String:
	var rows := PackedStringArray()
	for s: Dictionary in list:
		var bits := PackedStringArray()
		for k: String in s: var x: Variant = s[k]; bits.append('"%s":%s' % [k, '"%s"' % x if x is String else "[%s]" % ",".join((x as Array).map(func(q: float) -> String: return String.num(snappedf(q, 0.0001), 4))) if x is Array else String.num(x, 4)])
		rows.append("{%s}" % ",".join(bits))
	var from := text.find('"%s"' % key); from = text.find("[", from); var end := from; var deep := 0
	while true:
		var c := text[end]; if c == "[": deep += 1
		elif c == "]": deep -= 1
		end += 1; if deep == 0: break
	return text.substr(0, from) + "[%s]" % ",".join(rows) + text.substr(end)
