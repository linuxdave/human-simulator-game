extends Node
## Beside the houses of the farm stand carts, crates, heaps of hay and fences, and they belong to the models of the houses. In the table of solid shapes everything that is drawn there up to a man's height was
## one column of 2.1 metres, so above a fence that reaches to the hips there was an invisible wall. This makes the lower part of each house anew: what is tall stays as it was, and what is low is
## solid just as high as it is drawn, in steps of a hand's breadth or two.
##   godot --headless --path . res://tools/farm_shapes.tscn [-- --look <folder>]        (the look is a plan of every house: the lighter, the higher; red is as tall as a man)
const Walls := preload("res://tools/town_walls.gd")
const HOUSES := { "farmhouse": true, "barn": true, "stable": true, "store": true, "cottage": true, "dairy": false, "sty": false, "hayshed": false }		# true: closed houses are solid inside
const PX := 0.05; const LOW := 0.12; const HIGH := 2.1; const N := 9; const STEP := (HIGH - LOW) / N
const CRAWL := 1.3			# nobody gets through under anything that is lower
const TILE := 1.0
var w := 0; var h := 0; var lo := Vector2.ZERO


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var look := a[a.find("--look") + 1] if a.has("--look") else ""; var file := "res://data/collision.json"; var text := FileAccess.get_file_as_string(file); var table: Dictionary = JSON.parse_string(text); var put := Walls.new()
	for asset: String in HOUSES:
		var t0 := Time.get_ticks_msec(); var faces := _hard(asset); var bands := _bands(faces); var occ: Array = bands[0]; var top: Array = bands[1]
		if HOUSES[asset]: _core(occ, top)
		_under(occ, top); for k in N: occ[k] = _close(occ[k], 3)
		if not HOUSES[asset]: for k in N: occ[k] = _wide(occ[k], 1)
		var high := _heights(occ); var out := []; var n := 0; var m := 0
		for k in N:
			var map := PackedByteArray(); map.resize(w * h)
			for c in w * h: if high[c] == k + 1: map[c] = 1; n += int(k == N - 1); m += int(k < N - 1)
			_solid(out, map, LOW, LOW + (k + 1) * STEP, top[k], false)
		var hung := {}		# beams and eaves: from which layer to which
		for c in w * h:
			var k := 0
			while k < N:
				if occ[k][c] == 0: k += 1; continue
				var from := k; while k < N and occ[k][c]: k += 1
				if from > 0: (hung.get_or_add(Vector2i(from, k), []) as Array).append(c)
		for s: Vector2i in hung:
			var map := PackedByteArray(); map.resize(w * h); for c: int in hung[s]: map[c] = 1
			_solid(out, map, LOW + s.x * STEP, LOW + s.y * STEP, top[s.y - 1], true)
		if look != "": _plan(look + "/" + asset + ".png", occ, high, table["farm/" + asset][0])
		print("%s: %.1f m2 as tall as a man, %.1f m2 low things, %d triangles (before %d), %d ms" % [asset, n * PX * PX, m * PX * PX, out.size() / 9, table["farm/" + asset][0].v.size() / 9, Time.get_ticks_msec() - t0])
		text = put.put(text, "farm/" + asset, [{ "kind": "mesh", "v": out }] + (table["farm/" + asset] as Array).slice(1))
	put.free(); var o := FileAccess.open(file, FileAccess.WRITE); o.store_string(text); o.close(); get_tree().quit()


func _hard(asset: String) -> PackedVector3Array:
	var m := Packs.mesh("farm", asset); var f := PackedVector3Array()
	for s in m.get_surface_count():
		if m.surface_get_material(s) is ShaderMaterial: continue		# leaves
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; for i: int in a[Mesh.ARRAY_INDEX]: f.append(v[i])
	return f


## Which cells of the plan are touched by something drawn, in every layer, and how high it reaches there.
func _bands(f: PackedVector3Array) -> Array:
	var a := Vector2(INF, INF); var b := -a; for p in f: a = a.min(Vector2(p.x, p.z)); b = b.max(Vector2(p.x, p.z))
	lo = a - Vector2(0.5, 0.5); w = ceili((b.x - lo.x + 0.5) / PX); h = ceili((b.y - lo.y + 0.5) / PX); var occ := []; var top := []
	for k in N: var o := PackedByteArray(); o.resize(w * h); occ.append(o); var t := PackedFloat32Array(); t.resize(w * h); top.append(t)
	for t in range(0, f.size(), 3):
		var p := f[t]; var q := f[t + 1]; var r := f[t + 2]; if maxf(p.y, maxf(q.y, r.y)) < LOW or minf(p.y, minf(q.y, r.y)) > HIGH: continue
		var n1 := ceili(p.distance_to(q) / 0.03) + 1; var n2 := ceili(p.distance_to(r) / 0.03) + 1
		for i in n1 + 1:
			for j in n2 + 1:
				var u := i / float(n1); var v := j / float(n2); if u + v > 1.0001: break
				var x := p + (q - p) * u + (r - p) * v; if x.y < LOW or x.y >= HIGH: continue
				var k := mini(int((x.y - LOW) / STEP), N - 1); var c := int((x.z - lo.y) / PX) * w + int((x.x - lo.x) / PX); occ[k][c] = 1; if x.y > top[k][c]: top[k][c] = x.y
	return [occ, top]


## Where the walls of a house close around a room, the room is solid from the floor up.
func _core(occ: Array, top: Array) -> void:
	var core := PackedByteArray(); core.resize(w * h)
	for k in N:
		if LOW + k * STEP < CRAWL: continue
		var c := _close(occ[k], 4); var out := _outside(c); for i in w * h: if out[i] == 0 and c[i] == 0: core[i] = 1
	for i in w * h: if core[i]: for k in N: occ[k][i] = 1; top[k][i] = LOW + (k + 1) * STEP
## Nobody crawls: what hangs low is solid down to the ground, and so is the inside of a heap.
func _under(occ: Array, top: Array) -> void:
	for i in w * h:
		var last := -1; for k in N: if occ[k][i] and LOW + k * STEP <= CRAWL: last = k
		for k in last: if occ[k][i] == 0: occ[k][i] = 1; top[k][i] = LOW + (k + 1) * STEP
	for k in range(N - 2, -1, -1):
		var out := _outside(occ[k]); for i in w * h: if out[i] == 0 and occ[k][i] == 0 and occ[k + 1][i]: occ[k][i] = 1; top[k][i] = LOW + (k + 1) * STEP


## How many layers stand on the ground in each cell, without single teeth.
func _heights(occ: Array) -> PackedByteArray:
	var a := PackedByteArray(); a.resize(w * h)
	for c in w * h: var k := 0; while k < N and occ[k][c]: k += 1; a[c] = k
	for turn in 2:
		var b := a.duplicate()
		for y in range(1, h - 1): for x in range(1, w - 1):
			var c := y * w + x; if a[c] == 0: continue
			var near := []; for d: int in [-w - 1, -w, -w + 1, -1, 0, 1, w - 1, w, w + 1]: if a[c + d] > 0: near.append(a[c + d])
			near.sort(); b[c] = near[near.size() / 2]
		a = b
	return a


# ---- plans, cell by cell ---------------------------------------------------------------------------------------------------
func _outside(map: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray(); out.resize(w * h); var todo := PackedInt32Array([0]); out[0] = 1
	while not todo.is_empty():
		var c := todo[todo.size() - 1]; todo.resize(todo.size() - 1); var x := c % w; var y := c / w
		if x > 0 and out[c - 1] == 0 and map[c - 1] == 0: out[c - 1] = 1; todo.append(c - 1)
		if x < w - 1 and out[c + 1] == 0 and map[c + 1] == 0: out[c + 1] = 1; todo.append(c + 1)
		if y > 0 and out[c - w] == 0 and map[c - w] == 0: out[c - w] = 1; todo.append(c - w)
		if y < h - 1 and out[c + w] == 0 and map[c + w] == 0: out[c + w] = 1; todo.append(c + w)
	return out
func _wide(map: PackedByteArray, r: int, v := 1) -> PackedByteArray:
	var a := map
	for along: int in [1, w]:
		var b := a.duplicate(); for c in w * h: if a[c] == v: for d in range(-r, r + 1): var q := c + d * along; if q >= 0 and q < w * h: b[q] = v
		a = b
	return a
func _close(map: PackedByteArray, r: int) -> PackedByteArray: return _wide(_wide(map, r), r, 0)


# ---- from cells to shapes --------------------------------------------------------------------------------------------------
## Upright walls around every patch and a lid on it, and if it hangs in the air one below.
func _solid(out: Array, map: PackedByteArray, from: float, to: float, tops: PackedFloat32Array, hangs: bool) -> void:
	var loops := _loops(map); var holes := loops.filter(func(l: PackedVector2Array) -> bool: return _area(l) < 0.0)
	for l: PackedVector2Array in loops:
		var a := _area(l); if a * PX * PX < 0.012: continue
		var box := Rect2(l[0], Vector2.ZERO); for p in l: box = box.expand(p)
		var y := to - STEP + 0.03
		for cy in range(int(box.position.y), int(box.end.y)): for cx in range(int(box.position.x), int(box.end.x)): if map[cy * w + cx] and tops[cy * w + cx] > y and Geometry2D.is_point_in_polygon(Vector2(cx + 0.5, cy + 0.5), l): y = minf(tops[cy * w + cx], to)
		var plain := _plain(l); if plain.size() < 3: continue
		var mine := []; for q: PackedVector2Array in holes: if -_area(q) * PX * PX > 0.15 and Geometry2D.is_point_in_polygon(q[0] + (q[1] - q[0]) * 0.5 , l): var s := _plain(q); if s.size() >= 3: mine.append(s)
		for ring: PackedVector2Array in [plain] + mine:
			for i in ring.size(): var p := _at(ring[i]); var q := _at(ring[(i + 1) % ring.size()]); _tri(out, Vector3(p.x, from, p.y), Vector3(q.x, from, q.y), Vector3(q.x, y, q.y)); _tri(out, Vector3(p.x, from, p.y), Vector3(q.x, y, q.y), Vector3(p.x, y, p.y))
		var step := TILE / PX; var x0 := floori(box.position.x / step); var y0 := floori(box.position.y / step)
		for ty in range(y0, floori(box.end.y / step) + 1): for tx in range(x0, floori(box.end.x / step) + 1):
			var tile := PackedVector2Array([Vector2(tx, ty) * step, Vector2(tx + 1, ty) * step, Vector2(tx + 1, ty + 1) * step, Vector2(tx, ty + 1) * step]); var bits := Geometry2D.intersect_polygons(plain, tile)
			for q: PackedVector2Array in mine:
				var left := []; for b: PackedVector2Array in bits: left.append_array(Geometry2D.clip_polygons(b, q).filter(func(e: PackedVector2Array) -> bool: return _area(e) > 0.0))
				bits.assign(left)
			for b: PackedVector2Array in bits:
				var ids := Geometry2D.triangulate_polygon(b)
				for i in range(0, ids.size(), 3):
					var p := _at(b[ids[i]]); var q := _at(b[ids[i + 1]]); var r := _at(b[ids[i + 2]]); if absf((q - p).cross(r - p)) < 0.0004: continue
					_tri(out, Vector3(p.x, y, p.y), Vector3(q.x, y, q.y), Vector3(r.x, y, r.y)); if hangs: _tri(out, Vector3(p.x, from, p.y), Vector3(r.x, from, r.y), Vector3(q.x, from, q.y))
func _at(p: Vector2) -> Vector2: return lo + p * PX
func _tri(out: Array, a: Vector3, b: Vector3, c: Vector3) -> void: for p: Vector3 in [a, b, c]: out.append_array([snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)])
func _area(l: PackedVector2Array) -> float:
	var s := 0.0; for i in l.size(): s += l[i].cross(l[(i + 1) % l.size()])
	return s * 0.5


## The outlines of all patches along the edges of the cells: around a patch one way, around a hole the other way.
func _loops(map: PackedByteArray) -> Array:
	var next := {}
	for y in h: for x in w:
		if map[y * w + x] == 0: continue
		if y == 0 or map[(y - 1) * w + x] == 0: (next.get_or_add(Vector2i(x, y), []) as Array).append(Vector2i(x + 1, y))
		if x == w - 1 or map[y * w + x + 1] == 0: (next.get_or_add(Vector2i(x + 1, y), []) as Array).append(Vector2i(x + 1, y + 1))
		if y == h - 1 or map[(y + 1) * w + x] == 0: (next.get_or_add(Vector2i(x + 1, y + 1), []) as Array).append(Vector2i(x, y + 1))
		if x == 0 or map[y * w + x - 1] == 0: (next.get_or_add(Vector2i(x, y + 1), []) as Array).append(Vector2i(x, y))
	var out := []
	while not next.is_empty():
		var start: Vector2i = next.keys()[0]; var at := start; var way := Vector2i.ZERO; var l := PackedVector2Array()
		while next.has(at):
			var to: Array = next[at]; var k := 0; if to.size() > 1 and way != Vector2i.ZERO: k = maxi(to.find(at + Vector2i(-way.y, way.x)), 0)
			var q: Vector2i = to[k]; to.remove_at(k); if to.is_empty(): next.erase(at)
			if q - at != way: l.append(Vector2(at))
			way = q - at; at = q
			if at == start and not (next.has(at) and l.size() < 3): break
		if l.size() >= 4: out.append(l)
	return out
## The same outline without the teeth of the cells.
func _plain(l: PackedVector2Array) -> PackedVector2Array:
	var far := 0; for i in l.size(): if l[i].distance_squared_to(l[0]) > l[far].distance_squared_to(l[0]): far = i
	var a := _thin(l.slice(0, far + 1)); var b := _thin(l.slice(far) + PackedVector2Array([l[0]])); a.resize(a.size() - 1); b.resize(b.size() - 1); return a + b
func _thin(l: PackedVector2Array) -> PackedVector2Array:
	if l.size() < 3: return l
	var worst := 0.0; var at := 0
	for i in range(1, l.size() - 1): var d := l[i].distance_to(Geometry2D.get_closest_point_to_segment(l[i], l[0], l[l.size() - 1])); if d > worst: worst = d; at = i
	if worst <= 1.15: return PackedVector2Array([l[0], l[l.size() - 1]])
	var a := _thin(l.slice(0, at + 1)); a.resize(a.size() - 1); return a + _thin(l.slice(at))


func _plan(path: String, occ: Array, high: PackedByteArray, was: Dictionary) -> void:
	var i := Image.create(w * 2 + 10, h, false, Image.FORMAT_RGB8); i.fill(Color.WHITE)
	for c in w * h:
		var hangs := false; for k in range(high[c], N): if occ[k][c]: hangs = true
		i.set_pixel(c % w, c / w, Color(0.75, 0.1, 0.1) if high[c] == N else Color(0.2, 0.55, 1.0) if hangs else Color(0.05, 0.12, 0.2) if high[c] == 0 else Color.from_hsv(0.1, 0.5, 0.25 + 0.08 * high[c]))
	var v: Array = was.v
	for t in range(0, v.size(), 9):
		if v[t + 1] < 1.0 or v[t + 4] < 1.0 or v[t + 7] < 1.0: continue
		var p := (Vector2(v[t], v[t + 2]) - lo) / PX; var q := (Vector2(v[t + 3], v[t + 5]) - lo) / PX; var r := (Vector2(v[t + 6], v[t + 8]) - lo) / PX; var b := Rect2(p, Vector2.ZERO).expand(q).expand(r)
		for y in range(int(b.position.y), int(b.end.y) + 1): for x in range(int(b.position.x), int(b.end.x) + 1): if x >= 0 and x < w and y >= 0 and y < h and Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, y + 0.5), p, q, r): i.set_pixel(w + 10 + x, y, Color(0.75, 0.1, 0.1))
	i.save_png(path)
