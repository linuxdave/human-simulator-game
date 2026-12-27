extends Node
## The castle ruin on the hill was photographed from the town's side only. From behind one looked into an empty shell with torn edges hanging in the air.
## This raises the hill behind it up to the open edge and fills the shell with earth: a knoll with a castle on it, which one can walk up from behind. The side towards the town stays as it was.
## Runs after tools/dig_caves.gd and before tools/settle.gd.
##   godot --headless --path . res://tools/castle_hill.tscn -- [--heights <file>] [--hills <file>] [--out <folder>]
const Close := preload("res://tools/close_cliffs.gd")
const Thick := preload("res://tools/thick_rocks.gd")
const N := 1024
const S := 0.5
const ORIGIN := Vector2(-200.0, -250.0)
const X0 := -46.0			# the piece of ground this is about
const Z0 := 136.0
const NX := 172
const NZ := 160
## The way up: the old trail ends at the foot of the castle; from there it now goes on past the round tower and up the hill behind it into the courtyard.
const PATH := [[-2.6, 155.6], [-7.0, 151.6], [-13.0, 149.8], [-19.0, 151.0], [-23.6, 156.0], [-25.6, 163.0], [-24.6, 171.0], [-20.6, 178.0], [-14.6, 181.0], [-10.2, 179.2], [-8.6, 174.6]]
var h := PackedFloat32Array()
var was := PackedFloat32Array()
func arg(n: String, d: String) -> String: var a := OS.get_cmdline_user_args(); var i := a.find(n); return a[i + 1] if i >= 0 else d
func at(c: int) -> int: return (c / NX + int((Z0 - ORIGIN.y) / S)) * N + c % NX + int((X0 - ORIGIN.x) / S)
func spot(c: int) -> Vector2: return Vector2(X0 + (c % NX) * S, Z0 + (c / NX) * S)
func ground(x: float, z: float) -> float:
	var u := (x - ORIGIN.x) / S; var v := (z - ORIGIN.y) / S; var i := int(u); var j := int(v); var f := u - i; var g := v - j; var k := j * N + i
	return lerpf(lerpf(was[k], was[k + 1], f), lerpf(was[k + N], was[k + N + 1], f), g)
static func rough(p: Vector2) -> float: return sin(p.x * 1.31 + 0.7) * cos(p.y * 1.13) * 0.16 + sin(p.x * 0.53 - p.y * 0.41) * 0.30 + sin(p.y * 0.77 + p.x * 0.29 + 2.0) * 0.22
func _ready() -> void:
	var raw := FileAccess.get_file_as_bytes(arg("--heights", "res://data/terrain/height.i16")); h.resize(N * N); for i in h.size(): h[i] = raw.decode_s16(i * 2) / 256.0
	was = h.duplicate(); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arg("--hills", "res://data/districts/hills.json"))); var t := Transform3D()
	for it: Dictionary in d.items: if it.asset == "ruin_a": t = Close.place(it.x)
	var f := Thick.raw("ruin_a").get_faces(); for i in f.size(): f[i] = t * f[i]
	var tm := TriangleMesh.new(); tm.create_from_faces(f)
	# the open edge: that part of the rim which is not in the earth
	var edge := PackedVector3Array(); var a := Thick.raw("ruin_a").surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for r: Array in Thick.rim(a[Mesh.ARRAY_INDEX], Thick.weld(v)):
		var p := t * v[r[1]]; var q := t * v[r[2]]; for k in 4: var e := p.lerp(q, k / 4.0); if e.y > ground(e.x, e.z) - 0.1: edge.append(e)
	var out := Vector2(t.basis.z.x, t.basis.z.z).normalized(); var steep := PackedFloat32Array()		# out: away from the town; steep: how fast the earth falls away to the sides, which is fast only where the edge is high up
	var reach := PackedFloat32Array()		# and how far away from the edge the ground is touched at all
	for e in edge: var up := maxf(e.y - ground(e.x, e.z), 0.0); steep.append(lerpf(1.0, 3.2, smoothstep(3.0, 9.0, up))); reach.append(1.6 + 1.7 * up)
	# under the shell: what is above the ground there, and is it the outside of the stone (then the ground may come up to it) or an overhang?
	var roof := PackedFloat32Array(); roof.resize(NX * NZ); roof.fill(-99.0); var over := PackedByteArray(); over.resize(NX * NZ)
	for c in roof.size():
		var p := spot(c); var g := was[at(c)]; var from := Vector3(p.x, 90, p.y); var ys := []; var up := []
		for n in 16:
			var hit := tm.intersect_segment(from, Vector3(p.x, g - 0.05, p.y)); if hit.is_empty(): break
			var k: int = hit.face_index * 3; ys.append(hit.position.y); up.append(-(f[k + 1] - f[k]).cross(f[k + 2] - f[k]).y > 0.0); from = hit.position + Vector3.DOWN * 0.004
		if ys.size(): over[c] = 1
		for n in range(ys.size() - 1, -1, -1):
			if up[n]: roof[c] = ys[n]; break
			if ys[n] > g + 0.9: break
	# how high the earth wants to be: a slope away from every point of the open edge, gentle to the back and steep to the sides
	var slope := PackedFloat32Array(); slope.resize(NX * NZ); slope.fill(-99.0); var near := PackedFloat32Array(); near.resize(NX * NZ); near.fill(99.0)
	for c in slope.size():
		var p := spot(c)
		for k in edge.size():
			var e := edge[k]; var o := p - Vector2(e.x, e.z); var r := o.length(); if r < near[c]: near[c] = r
			var way := o.dot(out) / maxf(r, 0.01); var fall := 0.74 if way > 0.75 else lerpf(steep[k], 0.74, smoothstep(-0.35, 0.75, way)); var tall := e.y + 0.24 - fall * maxf(r - 0.7, 0.0) - 3.0 * maxf(r - reach[k], 0.0)
			if tall > slope[c]: slope[c] = tall
	var g := PackedFloat32Array(); g.resize(NX * NZ); var back := PackedByteArray(); back.resize(NX * NZ)		# back: open ground behind the castle
	for c in g.size(): g[c] = was[at(c)]; if roof[c] < -90.0 and not over[c] and slope[c] > g[c]: back[c] = 1
	for c in g.size():
		var j := c / NX; var i := c % NX; if i < 3 or j < 3 or i > NX - 4 or j > NZ - 4: continue
		if back[c]:
			var y := slope[c] + rough(spot(c)) * smoothstep(1.0, 4.0, near[c]); g[c] = y if y > g[c] + 0.6 else maxf(g[c], lerpf(g[c], y, smoothstep(-0.6, 0.6, y - g[c])))		# the foot of the slope runs out softly
		elif roof[c] > -90.0:
			var lid := roof[c]; var open := false
			for b in range(-2, 3): for m in range(-2, 3):
				var o := c + b * NX + m
				if roof[o] < -90.0 and not back[o]: open = true		# too close to a wall that is seen from the front
				if roof[o] > -90.0 and absi(b) < 2 and absi(m) < 2: lid = minf(lid, roof[o])
			if not open or lid < g[c] + 1.4: g[c] = maxf(g[c], lid - lerpf(-0.24, 0.40, smoothstep(0.35, 1.2, near[c])))		# a low foot simply lies in the earth
			if near[c] < 0.75: g[c] = maxf(g[c], minf(slope[c], roof[c] + 0.30))		# the torn edge itself is covered
	for n in 3:		# the new slope is rounded off, but not where it meets the stone
		var s := g.duplicate()
		for c in g.size(): if back[c] and near[c] > 0.8: var m := (g[c - 1] + g[c + 1] + g[c - NX] + g[c + NX]) * 0.25; s[c] = maxf(lerpf(g[c], m, 0.6), was[at(c)])
		g = s
	var many := 0; var most := 0.0; var cubic := 0.0
	for c in g.size(): var up := g[c] - was[at(c)]; if up > 0.02: h[at(c)] = g[c]; many += 1; most = maxf(most, up); cubic += up * S * S
	print("castle hill: the ground went up on %.0f m2, at most %.1f m, %.0f m3; the open edge was %d points long" % [many * S * S, most, cubic, edge.size()]); _through(tm, f, back)
	_path(); var to := arg("--out", "res://"); DirAccess.make_dir_recursive_absolute(to + "/data/terrain"); var b := PackedByteArray(); b.resize(N * N * 2); for i in h.size(): b.encode_s16(i * 2, roundi(h[i] * 256.0))
	var w := FileAccess.open(to + "/data/terrain/height.i16", FileAccess.WRITE); w.store_buffer(b); w.close(); get_tree().quit()
## The trail goes on, up to the castle: trodden earth instead of leaves and grass.
func _path() -> void:
	var cover := Image.load_from_file(arg("--control", "res://assets/terrain/control.png")); cover.convert(Image.FORMAT_RGBA8); var line := Curve2D.new()
	for i in PATH.size():
		var p := Vector2(PATH[i][0], PATH[i][1]); var way := (Vector2(PATH[mini(i + 1, PATH.size() - 1)][0], PATH[mini(i + 1, PATH.size() - 1)][1]) - Vector2(PATH[maxi(i - 1, 0)][0], PATH[maxi(i - 1, 0)][1])) / 6.0; line.add_point(p, -way, way)
	for c in NX * NZ:
		var p := spot(c); var d := line.get_closest_point(p).distance_to(p) + rough(p * 2.3) * 0.5; var on := smoothstep(1.9, 0.9, d); if on < 0.02: continue
		var i := c % NX + int((X0 - ORIGIN.x) / S); var j := c / NX + int((Z0 - ORIGIN.y) / S); var q := cover.get_pixel(i, j); q.b = maxf(q.b, on); q.r *= 1.0 - on; q.a *= 1.0 - on; cover.set_pixel(i, j, q)
	cover.save_png("res://assets/terrain/control.png")
	var steepest := 0.0; var where := Vector2.ZERO; var last := line.sample_baked(0.0); var old := was; was = h
	for m in range(1, int(line.get_baked_length())):
		var p := line.sample_baked(m); var k := (ground(p.x, p.y) - ground(last.x, last.y)) / p.distance_to(last); last = p
		if k > steepest: steepest = k; where = p
	was = old; print("castle hill: the trail up is %.0f m long, and at most %.0f degrees steep, at %s" % [line.get_baked_length(), rad_to_deg(atan(steepest)), where.snappedf(0.1)])
## Does the new earth stick out of the stone anywhere? Looked at every 12 cm, where the ground was raised and is not the open slope.
func _through(tm: TriangleMesh, f: PackedVector3Array, back: PackedByteArray) -> void:
	was = h; var bad := 0; var worst := 0.0; var where := Vector3.ZERO; var hole := 0; var old := FileAccess.get_file_as_bytes(arg("--heights", "res://data/terrain/height.i16"))
	for j in int(NZ * S / 0.12) - 12:
		for i in int(NX * S / 0.12) - 12:
			var x := X0 + 0.6 + i * 0.12; var z := Z0 + 0.6 + j * 0.12; var c := int((z - Z0) / S) * NX + int((x - X0) / S); var k := at(c); var raised := 0.0; for o: int in [0, 1, N, N + 1]: raised = maxf(raised, h[k + o] - old.decode_s16((k + o) * 2) / 256.0)
			if raised < 0.05 or back[c] or back[c + 1] or back[c + NX] or back[c + NX + 1]: continue
			var y := ground(x, z); var hit := tm.intersect_segment(Vector3(x, 90, z), Vector3(x, y, z)); hole += 1
			if hit.is_empty(): bad += 1; var over_ := y - old.decode_s16(k * 2) / 256.0; if over_ > worst: worst = over_; where = Vector3(x, y, z)
	print("castle hill: %d of %d looks at the filled shell find earth outside of the stone, at most %.2f m high, at %s" % [bad, hole, worst, where.snappedf(0.1)])
