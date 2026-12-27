extends Node
## Digs the caves: a walk through the rock, wide and high enough for a child, a pet and a scooter side by side, with a mouth at each end.
## The ground itself goes down to the floor of the cave, so everything that asks how high the ground is gets the floor. What was above it is put back as rock:
## a vault inside, the hillside on top, and between them two mouths as thick as a wall. It is one closed shape, and it is solid exactly where it is seen.
##   godot --headless --path . res://tools/dig_caves.tscn -- [--heights <file> --cliffs <file>] --out <folder>
const N := 1024
const S := 0.5
const ORIGIN := Vector2(-200.0, -250.0)
const PIECES := 26			# round the vault
const STEP := 0.42
const SEA := -2.6
const CRUMB := 12.0			# square metres
## Each point: x, floor, z, half the width, height; "path" is the footpath from the upper mouth to the old one on the lawn: x, z. The roof goes from one arc length to another; before and after it the walk lies open.
const CAVES := [{ "id": "cove", "roof": [1, 5], "walk": [[147.6, -4.25, 97.3, 2.6, 3.6], [142.5, -2.75, 98.1, 2.6, 3.7], [138.8, -1.95, 99.6, 2.5, 3.7], [135.4, -0.55, 102.6, 3.2, 4.1], [133.5, 1.3, 106.7, 2.9, 3.8], [132.0, 3.25, 111.0, 2.2, 3.3], [130.9, 4.95, 114.7, 2.0, 3.0], [129.3, 6.95, 118.9, 2.1, 3.0]],
	"lamps": [[2, 0.5], [3, -0.55], [4, 0.55], [4.75, -0.35]], "things": [["farm", "crate", 3.15, 2.45, 20.0], ["farm", "crate", 3.35, 2.5, 65.0], ["farm", "basket", 2.9, 2.55, 0.0], ["farm", "sack", 3.6, 2.3, 110.0]],
	"path": [[129.6, 118.2], [128.6, 119.7], [126.7, 119.1], [125.4, 116.0], [124.6, 112.6], [123.2, 109.3], [120.6, 107.0], [115.5, 105.2], [110.2, 101.8], [105.0, 97.2], [100.4, 91.8], [97.9, 86.5]] }]
var h := PackedFloat32Array(); var hill := PackedFloat32Array(); var rough := FastNoiseLite.new(); var cover: Image		# red grass, green sand, blue path, alpha woodland; all but the first at once: the floor of a cave
var faces := []				# the photographed rock faces as they were: [TriangleMesh, box]
func arg(n: String, d: String) -> String: var a := OS.get_cmdline_user_args(); var i := a.find(n); return a[i + 1] if i >= 0 else d
func ground(a: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x - ORIGIN.x) / S, 0, N - 1.001); var v := clampf((z - ORIGIN.y) / S, 0, N - 1.001); var i := int(u); var j := int(v); var f := u - i; var g := v - j; var k := j * N + i
	return lerpf(lerpf(a[k], a[k + 1], f), lerpf(a[k + N], a[k + N + 1], f), g)
## The highest rock face over a spot, or -99.
func top(x: float, z: float) -> float:
	var y := -99.0
	for r: Array in faces:
		var b: AABB = r[1]; if x < b.position.x or z < b.position.z or x > b.end.x or z > b.end.z: continue
		var q: Dictionary = r[0].intersect_segment(Vector3(x, 60, z), Vector3(x, -12, z)); if not q.is_empty(): y = maxf(y, q.position.y)
	return y
func place(x: Array) -> Transform3D: return Transform3D(Vector3(x[0], x[1], x[2]), Vector3(x[3], x[4], x[5]), Vector3(x[6], x[7], x[8]), Vector3(x[9], x[10], x[11]))
func _ready() -> void:
	var raw := FileAccess.get_file_as_bytes(arg("--heights", "res://data/terrain/height.i16")); h.resize(N * N); for i in h.size(): h[i] = raw.decode_s16(i * 2) / 256.0
	hill = h.duplicate(); rough.seed = 11; rough.frequency = 0.28; rough.fractal_octaves = 3; var file := arg("--cliffs", "res://data/districts/headland.json"); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file)); DirAccess.make_dir_recursive_absolute("res://assets/rocks"); d.lights = []
	cover = Image.load_from_file(arg("--control", "res://assets/terrain/control.png")); cover.convert(Image.FORMAT_RGBA8)
	for it: Dictionary in d.items:
		if it.pack != "nature" or not String(it.asset).begins_with("cliff"): continue
		var at := place(it.x); var f := (load("res://assets/rocks/%s.res" % it.asset) as Mesh).get_faces(); for i in f.size(): f[i] = at * f[i]
		var b := AABB(f[0], Vector3.ZERO); for p in f: b = b.expand(p)
		var tm := TriangleMesh.new(); tm.create_from_faces(f); faces.append([tm, b])
	for c: Dictionary in CAVES: _cave(c, d); _path(c)
	cover.save_png("res://assets/terrain/control.png")
	var out := arg("--out", "res://"); var b := PackedByteArray(); b.resize(N * N * 2); for i in h.size(): b.encode_s16(i * 2, roundi(h[i] * 256.0))
	var f := FileAccess.open(out + "/data/terrain/height.i16", FileAccess.WRITE); f.store_buffer(b); f.close(); f = FileAccess.open(out + "/data/districts/headland.json", FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); get_tree().quit()
## The walk as a smooth line: [point on the floor, way, half the width, height, arc length, number of the point it comes from]
func line(w: Array) -> Array:
	var out := []; var n := w.size(); var s := 0.0
	for k in n - 1:
		var parts := maxi(int(Vector3(w[k][0], w[k][1], w[k][2]).distance_to(Vector3(w[k + 1][0], w[k + 1][1], w[k + 1][2])) / STEP), 2)
		for i in parts + (1 if k == n - 2 else 0):
			var t := float(i) / parts; var v := []; for c in 5: v.append(cubic_interpolate(w[k][c], w[k + 1][c], w[maxi(k - 1, 0)][c], w[mini(k + 2, n - 1)][c], t))
			var p := Vector3(v[0], v[1], v[2]); if not out.is_empty(): s += p.distance_to(out[-1][0])
			out.append([p, Vector3.ZERO, v[3], v[4], s, k + t])
	for i in out.size(): var a: Vector3 = out[maxi(i - 1, 0)][0]; var b: Vector3 = out[mini(i + 1, out.size() - 1)][0]; out[i][1] = Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	return out
func _cave(c: Dictionary, d: Dictionary) -> void:
	var l := line(c.walk); var first := 0; var last := 0
	for i in l.size():
		if l[i][5] <= c.roof[0] + 0.001: first = i
		if l[i][5] <= c.roof[1] + 0.001: last = i
	_floor(l, first, last); var m := _rock(l, first, last); m.resource_name = c.id; var err := ResourceSaver.save(m, "res://assets/rocks/%s.res" % c.id, ResourceSaver.FLAG_COMPRESS)
	d.items.append({ "pack": "rocks", "asset": c.id, "x": [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0] }); _cut(c.id, l, first, last, d)
	var vault := TriangleMesh.new(); vault.create_from_faces(_faces_of(m, 1)); var lamp := Packs.mesh("drains", "lamp").get_aabb()
	for q: Array in c.lamps:
		var r: Array = _spot(l, q[0], 0.0); var at: Vector3 = r[0] + Vector3(-r[1].z, 0, r[1].x) * (r[2] * float(q[1])); var up: Dictionary = vault.intersect_segment(at + Vector3.UP * 1.0, at + Vector3.UP * 8.0); if up.is_empty(): push_error("nothing to hang a lamp on"); continue
		at.y = up.position.y - lamp.end.y + 0.04; d.items.append({ "pack": "drains", "asset": "lamp", "x": [1, 0, 0, 0, 1, 0, 0, 0, 1, snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)] })
		at.y += lamp.position.y + lamp.size.y * 0.35; d.lights.append([snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01), 7.0, 2.6, 1.0, 0.70, 0.40])
	for q: Array in c.things:
		var r: Array = _spot(l, q[2], q[3]); var p: Vector3 = r[0]; var y := ground(h, p.x, p.z); var b := Basis(Vector3.UP, deg_to_rad(q[4])); var x := []; for v: Vector3 in [b.x, b.y, b.z, Vector3(p.x, y, p.z)]: for k in 3: x.append(snappedf(v[k], 0.001))
		d.items.append({ "pack": q[0], "asset": q[1], "x": x })
	print("%s: %.1f m long, %.1f m of it under a roof, from %.1f to %.1f m high, %d triangles, saved %d" % [c.id, l[-1][4], l[last][4] - l[first][4], l[first][0].y, l[last][0].y, m.surface_get_array_index_len(0) / 3 + m.surface_get_array_index_len(1) / 3, err])
	var steep := 0.0; for i in range(1, l.size()): steep = maxf(steep, rad_to_deg(asin((l[i][0].y - l[i - 1][0].y) / l[i][0].distance_to(l[i - 1][0]))))
	print("  steepest %.0f degrees" % steep)
## A footpath, a little cut into the slope, so that one walks up it without sliding off sideways.
func _path(c: Dictionary) -> void:
	var pts := PackedVector2Array(); var n: int = c.path.size(); var walk := line(c.walk)
	for k in n - 1:
		for i in 12:
			var t := i / 12.0; var v := []; for e in 2: v.append(cubic_interpolate(c.path[k][e], c.path[k + 1][e], c.path[maxi(k - 1, 0)][e], c.path[mini(k + 2, n - 1)][e], t))
			pts.append(Vector2(v[0], v[1]))
	var before := h.duplicate(); var tall := PackedFloat32Array(); for p in pts: tall.append(ground(before, p.x, p.y))
	for turn in 14:
		var next := tall.duplicate(); for i in range(1, tall.size() - 1): next[i] = (tall[i - 1] + tall[i] * 2.0 + tall[i + 1]) * 0.25
		tall = next
	var box := Rect2(pts[0], Vector2.ZERO); for p in pts: box = box.expand(p)
	box = box.grow(3.5)
	for j in range(int((box.position.y - ORIGIN.y) / S), int((box.end.y - ORIGIN.y) / S)):
		for i in range(int((box.position.x - ORIGIN.x) / S), int((box.end.x - ORIGIN.x) / S)):
			var p := Vector2(ORIGIN.x + i * S, ORIGIN.y + j * S); var gap := 1e9; var y := 0.0
			for k in pts.size() - 1:
				var q := Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1]); var g := p.distance_to(q); if g < gap: gap = g; y = lerpf(tall[k], tall[k + 1], q.distance_to(pts[k]) / maxf(pts[k].distance_to(pts[k + 1]), 0.001))
			if gap > 3.0: continue
			var near := 0; for k in walk.size(): if p.distance_squared_to(Vector2(walk[k][0].x, walk[k][0].z)) < p.distance_squared_to(Vector2(walk[near][0].x, walk[near][0].z)): near = k
			if near < walk.size() - 4 and p.distance_to(Vector2(walk[near][0].x, walk[near][0].z)) < walk[near][2] + 1.2: continue		# there the walk itself has set the ground
			var cell := j * N + i; h[cell] = lerpf(h[cell], y, 1.0 - smoothstep(0.9, 2.6, gap)); var worn := 1.0 - smoothstep(0.45, 1.35, gap + rough.get_noise_2d(p.x * 3.0, p.y * 3.0) * 0.5); var was := cover.get_pixel(i, j); cover.set_pixel(i, j, was.lerp(Color(0, 0, 1, 0), worn * 0.9))
func _faces_of(m: ArrayMesh, i: int) -> PackedVector3Array:
	var a := m.surface_get_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var out := PackedVector3Array()
	for k: int in a[Mesh.ARRAY_INDEX]: out.append(v[k])
	return out
## A place on the walk, given as the number of a point of it and something in between, and how far to the right.
func _spot(l: Array, k: float, side: float) -> Array:
	var i := 0
	for j in l.size(): if absf(l[j][5] - k) < absf(l[i][5] - k): i = j
	var t: Vector3 = l[i][1]; return [l[i][0] + Vector3(-t.z, 0, t.x) * side, t, l[i][2], l[i][3]]
## How far a place is inside the walk: 0 or more is in the way. Under the roof that is the vault and a little more, in the open everything over the ground.
func _within(p: Vector3, l: Array, first: int, last: int) -> bool:
	var best := 0; var near := 1e9
	for k in l.size(): var e: float = (l[k][0].x - p.x) * (l[k][0].x - p.x) + (l[k][0].z - p.z) * (l[k][0].z - p.z); if e < near: near = e; best = k
	var q: Array = l[best]; var gap := sqrt(near); var y: float = p.y - q[0].y
	if best > last: return gap < q[2] + (1.5 if l[-1][4] - q[4] > 1.8 else 0.1) and p.y > ground(h, p.x, p.z) - 0.25 and best < l.size() - 1		# the bank ends in a rock face that is still whole
	if best < first: return gap < q[2] + 0.2 and y > -0.7 and y < q[3] + 0.3
	if y < -0.9 or gap > q[2] + 0.35: return false
	return y < (q[3] + 0.4) * pow(maxf(1.0 - pow(gap / (q[2] + 0.36), 2.4), 0.0), 0.36)
## Rock faces that reach into the walk are cut off there. The cut lies inside the rock round the vault, where nobody sees it.
func _cut(id: String, l: Array, first: int, last: int, d: Dictionary) -> void:
	var box := AABB(l[0][0], Vector3.ZERO); for q: Array in l: box = box.expand(q[0])
	box = box.grow(5.0); var text := FileAccess.get_file_as_string("res://data/collision.json"); var table: Dictionary = JSON.parse_string(text); var number := 0
	for it: Dictionary in d.items:
		if it.pack != "nature" or not String(it.asset).begins_with("cliff"): continue
		var at := place(it.x); var m := load("res://assets/rocks/%s.res" % it.asset) as ArrayMesh
		if not (at * m.get_aabb()).intersects(box): continue
		var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var way := PackedByteArray(); way.resize(v.size()); var world := PackedVector3Array(); world.resize(v.size()); var any := 0
		for i in v.size(): world[i] = at * v[i]; if box.has_point(world[i]) and _within(world[i], l, first, last): way[i] = 1; any += 1
		if any == 0: continue
		number += 1; var name_ := "%s_cliff_%d" % [id, number]; var lods := {}
		for q: Dictionary in RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", []): lods[q.edge_length] = _left(Packs._numbers(q.index_data, v.size()), way, world, l, first, last)
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var before := idx.size() / 3; idx = _left(idx, way, world, l, first, last); a[Mesh.ARRAY_INDEX] = idx; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods); out.surface_set_name(0, m.surface_get_name(0)); ResourceSaver.save(out, "res://assets/rocks/%s.res" % name_, ResourceSaver.FLAG_COMPRESS)
		var flat: Array = table["nature/" + it.asset][0].v; var kept := PackedVector3Array(); var gone := 0; var keep := PackedStringArray()
		for t in range(0, flat.size(), 9):
			for piece: Array in _halves([Vector3(flat[t], flat[t + 1], flat[t + 2]), Vector3(flat[t + 3], flat[t + 4], flat[t + 5]), Vector3(flat[t + 6], flat[t + 7], flat[t + 8])], at, l, first, last, box, 0):
				if piece.is_empty(): gone += 1
				else: kept.append_array(piece)
		var there := PackedVector3Array(); for p in kept: there.append(at * p)
		var drop := _crumbs(there)
		for t in drop.size():
			if drop[t]: gone += 1; continue
			for k in 3: for c in 3: keep.append(String.num(snappedf(kept[t * 3 + k][c], 0.001), 3))
		text = text.strip_edges().trim_suffix("}") + ',"rocks/%s":[{"kind":"mesh","v":[%s]}]}' % [name_, ",".join(keep)]
		print("  %s at %.0f %.0f: %d of %d triangles cut away, and %d solid ones" % [it.asset, at.origin.x, at.origin.z, before - idx.size() / 3, before, gone]); it.pack = "rocks"; it.asset = name_
	var f := FileAccess.open("res://data/collision.json", FileAccess.WRITE); f.store_string(text); f.close()
func _left(idx: PackedInt32Array, way: PackedByteArray, world: PackedVector3Array, l: Array, first: int, last: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if way[idx[t]] or way[idx[t + 1]] or way[idx[t + 2]]: continue
		out.append(idx[t]); out.append(idx[t + 1]); out.append(idx[t + 2])
	var at := PackedVector3Array(); at.resize(out.size()); for i in out.size(): at[i] = world[out[i]]
	var drop := _crumbs(at); var whole := PackedInt32Array()
	for t in drop.size(): if not drop[t]: whole.append_array(out.slice(t * 3, t * 3 + 3))
	return whole
## What is left hanging in the air after a cut, too small to be a rock: gone too. Corners in the same place belong together.
func _crumbs(at: PackedVector3Array) -> PackedByteArray:
	var number := {}; var of := PackedInt32Array(); of.resize(at.size()); var up := PackedInt32Array()
	for i in at.size():
		var k := Vector3i((at[i] * 200.0).round()); if not number.has(k): number[k] = up.size(); up.append(up.size())
		of[i] = number[k]
	for t in range(0, at.size(), 3):
		for k in 2:
			var a := of[t + k]; var b := of[t + k + 1]
			while up[a] != a: up[a] = up[up[a]]; a = up[a]
			while up[b] != b: up[b] = up[up[b]]; b = up[b]
			up[a] = b
	var big := {}; var root := PackedInt32Array(); root.resize(at.size() / 3); var drop := PackedByteArray(); drop.resize(at.size() / 3)
	for t in root.size():
		var a := of[t * 3]
		while up[a] != a: a = up[a]
		root[t] = a; big[a] = big.get(a, 0.0) + (at[t * 3 + 1] - at[t * 3]).cross(at[t * 3 + 2] - at[t * 3]).length() * 0.5
	for t in root.size(): drop[t] = 1 if big[root[t]] < CRUMB else 0
	return drop
## A solid triangle that is only partly in the way is halved a few times, so that the cut is as fine as the drawn one.
func _halves(t: Array, at: Transform3D, l: Array, first: int, last: int, box: AABB, deep: int) -> Array:
	var n := 0; var pts := [at * t[0], at * t[1], at * t[2]]; var hit := AABB(pts[0], Vector3.ZERO).expand(pts[1]).expand(pts[2]); if not hit.intersects(box): return [t]
	for p: Vector3 in [pts[0], pts[1], pts[2], (pts[0] + pts[1]) * 0.5, (pts[1] + pts[2]) * 0.5, (pts[2] + pts[0]) * 0.5, (pts[0] + pts[1] + pts[2]) / 3.0]: if _within(p, l, first, last): n += 1
	if n == 0: return [t]
	if n == 7 or deep > 4: return [[]]
	var long := 0; for k in 3: if pts[k].distance_to(pts[(k + 1) % 3]) > pts[long].distance_to(pts[(long + 1) % 3]): long = k
	var a: Vector3 = t[long]; var b: Vector3 = t[(long + 1) % 3]; var c: Vector3 = t[(long + 2) % 3]; var m := (a + b) * 0.5
	return _halves([a, m, c], at, l, first, last, box, deep + 1) + _halves([m, b, c], at, l, first, last, box, deep + 1)
## The ground goes down to the walk, between walls that the rock hides. Where the hill is hardly higher than the walk it slopes up to it, and in front of the mouth the sand slopes down into the sea.
func _floor(l: Array, first: int, last: int) -> void:
	var box := Rect2(l[0][0].x, l[0][0].z, 0, 0); for q: Array in l: box = box.expand(Vector2(q[0].x, q[0].z))
	box = box.grow(9.0)
	for j in range(int((box.position.y - ORIGIN.y) / S), int((box.end.y - ORIGIN.y) / S)):
		for i in range(int((box.position.x - ORIGIN.x) / S), int((box.end.x - ORIGIN.x) / S)):
			var p := Vector2(ORIGIN.x + i * S, ORIGIN.y + j * S); var best := -1; var near := 1e9
			for k in l.size(): var e := p.distance_squared_to(Vector2(l[k][0].x, l[k][0].z)); if e < near: near = e; best = k
			var q: Array = l[best]; var gap := sqrt(near); var c := j * N + i; var ahead := Vector2(q[1].x, q[1].z).dot(p - Vector2(q[0].x, q[0].z)); if (best == 0 or best == l.size() - 1) and absf(ahead) > 0.6: continue
			var in_ := minf(q[4] - l[first][4], l[last][4] - q[4]); var was := cover.get_pixel(i, j); var half: float = q[2]		# in_: metres from the nearer mouth
			var y: float = q[0].y + 0.10 * pow(minf(gap / half, 1.0), 2.0) + rough.get_noise_2d(p.x * 2.2, p.y * 2.2) * 0.05
			if best < first:
				if gap < half + 1.5: cover.set_pixel(i, j, Color(0, 1, 0, 0))
				if gap < half:
					if h[c] < y or h[c] > y + 0.4: h[c] = y
				elif gap < half + 4.0: h[c] = maxf(h[c], y - (gap - half) * 0.8) if h[c] < y else minf(h[c], y + (gap - half) * 1.05)
				continue
			if gap < half + 1.4: var t := smoothstep(0.8, 5.0, in_); var path := smoothstep(half + 1.0, half * 0.6, gap); cover.set_pixel(i, j, Color(0, 1, maxf(t, 0.3), t) if best <= last else Color(0, was.g, was.b, was.a).lerp(Color(0, 0.15, 1, 0), path))
			elif gap < half + 2.8: cover.set_pixel(i, j, Color(0, was.g, was.b, was.a))
			if best > last and h[c] > y and (h[c] < y + 1.2 or l[-1][4] - q[4] < 2.6): h[c] = minf(h[c], y + maxf(gap - half, 0.0) * 1.05)
			elif gap < half + (1.15 if h[c] > y or best <= last else 0.5): h[c] = y
			elif in_ < 6.0 and best <= last and h[c] < SEA - 0.2: h[c] = maxf(h[c], minf(y, SEA - 0.25) - (gap - half) * 0.8)
## How high the hill was at a place; with over = 1 the rock faces standing on it count too.
func _high(p: Vector3, over: float) -> float:
	var g := ground(hill, p.x, p.z); return g if over <= 0.0 else lerpf(g, maxf(g, top(p.x, p.z) + 0.10), over)
## A sheet of rock between rows of points. Which side of it is seen is decided once for all of it: at every quad it is asked where the open air is.
func _sheet(st: SurfaceTool, rows: Array, shade: Array, air: Callable, ring := false) -> void:
	var m: int = rows[0].size(); var n := m if ring else m - 1; var sum := 0.0
	for i in rows.size() - 1:
		for j in n:
			var a: Vector3 = rows[i][j]; var b: Vector3 = rows[i][(j + 1) % m]; var c: Vector3 = rows[i + 1][(j + 1) % m]; var e: Vector3 = rows[i + 1][j]; var to: Vector3 = air.call((a + b + c + e) * 0.25, i)
			sum -= ((b - a).cross(c - a) + (c - a).cross(e - a)).dot(to)
	for i in rows.size() - 1:
		for j in n:
			var p := [rows[i][j], rows[i][(j + 1) % m], rows[i + 1][(j + 1) % m], rows[i + 1][j]]; var s := [shade[i], shade[i], shade[i + 1], shade[i + 1]]
			for k: int in ([0, 1, 2, 0, 2, 3] if sum > 0.0 else [0, 2, 1, 0, 3, 2]): st.set_color(Color(s[k], 0, 0)); st.add_vertex(p[k])
func _lid(st: SurfaceTool, ring: PackedVector3Array, air: Vector3) -> void:
	var mid := Vector3.ZERO; var sum := Vector3.ZERO; for p in ring: mid += p / ring.size()
	for j in ring.size(): sum -= (ring[j] - mid).cross(ring[(j + 1) % ring.size()] - mid)
	for j in ring.size():
		for p: Vector3 in ([mid, ring[j], ring[(j + 1) % ring.size()]] if sum.dot(air) > 0.0 else [mid, ring[(j + 1) % ring.size()], ring[j]]): st.set_color(Color.WHITE); st.add_vertex(p)
## Where the walk comes out and lies open, a bank of rock stands on each side of it, as high as the hill was there. It grows out of the mouth and ends in the ground.
func _banks(st: SurfaceTool, l: Array, last: int) -> void:
	const ROWS := 10
	for side: float in [-1.0, 1.0]:
		var from := last - 3; var tall := PackedFloat32Array(); var rows := []; var white := []; var middle := PackedVector3Array()
		for i in range(from, l.size()):
			var p: Vector3 = l[i][0] + Vector3(-l[i][1].z, 0, l[i][1].x) * side * (l[i][2] + 1.15); tall.append(_high(p, 1.0) - l[i][0].y + 0.08)
		for i in range(from, l.size()):
			var q: Array = l[i]; var right := Vector3(-q[1].z, 0, q[1].x) * side; var o: Vector3 = q[0]; var a: float = q[2]; var up := 0.0; var n := 0
			for k in range(maxi(i - from - 2, 0), mini(i - from + 3, tall.size())): up += tall[k]; n += 1
			up /= n; var here := smoothstep(0.0, 1.8, l[-1][4] - q[4])		# 0: the bank is under the ground
			if side < 0.0: up = maxf(up, 0.8)
			else: here = smoothstep(1.6, 3.4, l[-1][4] - q[4]) * smoothstep(0.4, 1.1, up); if here < 0.02 and i > last + 2: break		# on the side of the hill it stops earlier: there the footpath turns off
			var low := (1.0 - here) * (up + 0.7); var back := 0.7 * smoothstep(0.0, 2.0, float(last - i)); var row := PackedVector3Array([o + right * (a + 0.10 + back) + Vector3.DOWN * 0.9])
			for k in ROWS + 1: var t := float(k) / ROWS; var p := o + right * (a + 0.10 + back + 0.55 * pow(t, 1.7)) + Vector3.UP * (up * t - low * t); row.append(p + right * (0.42 * absf(rough.get_noise_3dv(p * 1.3)) + 0.09 * rough.get_noise_3dv(p * 5.0)))
			for u: Vector2 in [Vector2(1.35, 0.08), Vector2(1.9, 0.12), Vector2(2.4, 0.06), Vector2(3.0, -0.35), Vector2(3.6, -1.3)]:
				var p := o + right * (a + u.x + back); var y := _high(p, 1.0) - o.y + u.y; if u.x < 1.5: y = maxf(y, up)
				row.append(p + Vector3.UP * (y - low + 0.08 * rough.get_noise_3dv(p * 2.0)))
			rows.append(row); white.append(1.0); middle.append(o + right * (a + 1.8 + back) + Vector3.UP * (up * 0.3 - low))
		_sheet(st, rows, white, func(p: Vector3, i: int) -> Vector3: return p - middle[i], true)
		_lid(st, rows[0], -l[from][1]); _lid(st, rows[-1], l[-1][1])
## One shape: surface 0 is what is seen from outside, surface 1 the vault.
func _rock(l: Array, first: int, last: int) -> ArrayMesh:
	var n := last - first; var m := PIECES + 2; var arch := []; var lid := []; var dark := []; var white := []; var middle := PackedVector3Array()
	for i in n + 1:
		var q: Array = l[first + i]; var t: Vector3 = q[1]; var right := Vector3(-t.z, 0, t.x); var a: float = q[2]; var up: float = q[3]; var o: Vector3 = q[0]; var in_ := minf(q[4] - l[first][4], l[last][4] - q[4])		# metres from the nearer mouth
		var thick := lerpf(1.5 if q[4] - l[first][4] < l[last][4] - q[4] else 0.8, 0.6, smoothstep(0.0, 4.0, in_)); var over := 1.0 - smoothstep(0.8, 3.0, l[last][4] - q[4]); var ring := PackedVector3Array(); var rim := PackedVector3Array()
		for j in m + 1:
			if j == 0 or j == m: var side := -1.0 if j == 0 else 1.0; ring.append(o + right * (a + 0.12) * side + Vector3.DOWN * 0.8); var e := o + right * (a + 3.4) * side; rim.append(Vector3(e.x, minf(_high(e, over), o.y + 6.0) - 0.7, e.z)); continue
			var f := PI * (j - 1) / float(PIECES); var x := -signf(cos(f)) * pow(absf(cos(f)), 0.82); var y := pow(maxf(sin(f), 0.0), 0.72); var p := o + right * a * x + Vector3.UP * up * y; var out := (right * x * 0.9 + Vector3.UP * y).normalized()
			ring.append(p + out * (0.16 + 0.42 * absf(rough.get_noise_3dv(p * 1.3)) + 0.10 * rough.get_noise_3dv(p * 5.0)))
			var u := -cos(f) * (a + 2.6); var w := o + right * u; var dome := o.y + (up + thick) * pow(maxf(1.0 - pow(u / (a + 1.75), 2.0), 0.0), 0.42) + rough.get_noise_3dv(w * 1.1) * 0.45 if absf(u) < a + 1.75 else -99.0
			var sink := lerpf(0.05, -0.25, smoothstep(a + 1.7, a + 2.6, absf(u))); rim.append(Vector3(w.x, maxf(_high(w, over) + sink, dome), w.z))
		arch.append(ring); lid.append(rim); dark.append(lerpf(1.0, 0.24, smoothstep(0.0, 5.5, in_))); white.append(1.0); middle.append(o + Vector3.UP * up * 0.45)
	var outside := SurfaceTool.new(); outside.begin(Mesh.PRIMITIVE_TRIANGLES); outside.set_smooth_group(0); var inside := SurfaceTool.new(); inside.begin(Mesh.PRIMITIVE_TRIANGLES); inside.set_smooth_group(0)
	_sheet(outside, lid, white, func(_p: Vector3, _i: int) -> Vector3: return Vector3.UP); _sheet(inside, arch, dark, func(p: Vector3, i: int) -> Vector3: return middle[i] - p)
	for e in 2:		# the two mouths, swelling outwards like a lip
		var i := 0 if e == 0 else n; var way: Vector3 = l[first + i][1] * (-1.0 if e == 0 else 1.0); const ROWS := 6; var lip := []
		for r in ROWS + 1:
			var t := float(r) / ROWS; var row := PackedVector3Array()
			for j in m + 1:
				var p: Vector3 = arch[i][j].lerp(lid[i][j], t); if r > 0 and r < ROWS: p += way * sin(PI * pow(t, 0.7)) * (0.55 + 0.35 * rough.get_noise_3dv(p * 1.7)) + Vector3.UP * rough.get_noise_3dv(p * 2.3 + Vector3(40, 0, 0)) * 0.18
				row.append(p)
			lip.append(row)
		var ones := []; ones.resize(ROWS + 1); ones.fill(1.0); _sheet(outside, lip, ones, func(_p: Vector3, _i: int) -> Vector3: return way)
	_banks(outside, l, last)
	var mesh := ArrayMesh.new()
	for st: SurfaceTool in [outside, inside]: st.generate_normals(); st.index(); st.commit(mesh)
	mesh.surface_set_name(0, "outside"); mesh.surface_set_name(1, "inside"); return mesh
