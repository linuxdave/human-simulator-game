extends Node
## Rock faces are photographed shells, open at the back. They used to stand in front of the ground with a trench behind them, and whoever fell in stayed there.
## This raises the ground until it lies against the inside of every shell, fills what is left between two of them, and seats the smaller faces on the slopes so that their rims are in the earth.
##   godot --headless --path . res://tools/close_cliffs.tscn -- [--heights <file> --cliffs <file>] --out <folder>
const X0 := 95.0
const Z0 := -6.0
const NX := 172
const NZ := 428
const S := 0.5
const N := 1024
const ORIGIN := Vector2(-200.0, -250.0)
const SEA := -2.6
const Thick := preload("res://tools/thick_rocks.gd")
var h := PackedFloat32Array()		# the whole island
var was := PackedFloat32Array()
func arg(n: String, d: String) -> String: var a := OS.get_cmdline_user_args(); var i := a.find(n); return a[i + 1] if i >= 0 else d
func at(i: int, j: int) -> int: return (j + int((Z0 - ORIGIN.y) / S)) * N + i + int((X0 - ORIGIN.x) / S)
func ground(x: float, z: float, a := h) -> float:
	var u := clampf((x - ORIGIN.x) / S, 0, N - 1.001); var v := clampf((z - ORIGIN.y) / S, 0, N - 1.001); var i := int(u); var j := int(v); var f := u - i; var g := v - j; var k := j * N + i
	return lerpf(lerpf(a[k], a[k + 1], f), lerpf(a[k + N], a[k + N + 1], f), g)
static func place(x: Array) -> Transform3D: return Transform3D(Vector3(x[0], x[1], x[2]), Vector3(x[3], x[4], x[5]), Vector3(x[6], x[7], x[8]), Vector3(x[9], x[10], x[11]))
static func flat(t: Transform3D) -> Array:
	var o := []; for v: Vector3 in [t.basis.x, t.basis.y, t.basis.z, t.origin]: for k in 3: o.append(snappedf(v[k], 0.0001))
	return o
func _ready() -> void:
	var t0 := Time.get_ticks_msec(); var raw := FileAccess.get_file_as_bytes(arg("--heights", "res://data/terrain/height.i16")); h.resize(N * N); for i in h.size(): h[i] = raw.decode_s16(i * 2) / 256.0
	was = h.duplicate(); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arg("--cliffs", "res://data/districts/headland.json"))); var low := []; var high := []
	for it: Dictionary in d.items.duplicate():		# room for the mouth of the cave: one face goes a little south, the one behind it is not needed any more
		if not String(it.asset).begins_with("cliff"): continue
		var at := Vector2(it.x[9], it.x[11]); if at.distance_to(Vector2(139.8, 94.5)) < 0.3: d.items.erase(it); continue
		if at.distance_to(Vector2(134.5, 107.4)) < 0.3: it.x[9] = 133.55; it.x[11] = 111.3
		(low if it.x[10] < -3.0 else high).append(it)
	for it: Dictionary in high: seat(it)
	print("seated %d faces on the slopes, %.1f s" % [high.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	fill(low + high); dell(Vector2(-102.5, -139.5), 33.6); lap(Vector2(134.2, 22.6), 1.8, low); print("filled, %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	var up := 0; var most := 0.0; var cubic := 0.0
	for i in h.size(): if absf(h[i] - was[i]) > 0.02: up += 1; most = maxf(most, h[i] - was[i]); cubic += (h[i] - was[i]) * S * S
	print("the ground changed on %.0f m2, at most %.1f m up, %.0f m3 altogether" % [up * S * S, most, cubic])
	var out := arg("--out", "res://"); DirAccess.make_dir_recursive_absolute(out + "/data/terrain"); DirAccess.make_dir_recursive_absolute(out + "/data/districts"); var b := PackedByteArray(); b.resize(N * N * 2); for i in h.size(): b.encode_s16(i * 2, roundi(h[i] * 256.0))
	var f := FileAccess.open(out + "/data/terrain/height.i16", FileAccess.WRITE); f.store_buffer(b); f.close(); f = FileAccess.open(out + "/data/districts/headland.json", FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); get_tree().quit()
## The rim of a shell: the points of the edges that belong to one triangle only, in its own space.
static var _rims := {}
static func rim(asset: String) -> PackedVector3Array:
	if _rims.has(asset): return _rims[asset]
	var f := Thick.raw(asset).get_faces(); var id := {}; var pts: Array[Vector3] = []; var e := {}; var q := PackedInt32Array(); q.resize(f.size())
	for i in f.size():
		var k := Vector3i((f[i] * 2000.0).round()); if not id.has(k): id[k] = pts.size(); pts.append(f[i])
		q[i] = id[k]
	for t in range(0, q.size(), 3): for c in 3: var a := q[t + c]; var b := q[t + (c + 1) % 3]; var k := Vector2i(mini(a, b), maxi(a, b)); e[k] = e.get(k, 0) + 1
	var out := PackedVector3Array(); for k: Vector2i in e: if e[k] == 1: out.append(pts[k.x]); out.append(pts[k.y])
	_rims[asset] = out; return out
## Looks for the place, near the old one, where the rim of a face lies in the slope and as much of the rock as possible is still seen. First roughly, then in small steps at random (the same ones every time).
var _posts := PackedVector2Array()		# along the fences, which no rock may stand on
func seat(it: Dictionary) -> void:
	if _posts.is_empty(): for f: Array in JSON.parse_string(FileAccess.get_file_as_string("res://data/world_plan.json")).fences: for i in f.size() - 1: var a := Vector2(f[i][0], f[i][2]); var b := Vector2(f[i + 1][0], f[i + 1][2]); for k in 6: _posts.append(a.lerp(b, k / 6.0))
	var t := place(it.x); var r := rim(it.asset); var faces := Thick.raw(it.asset).get_faces(); var inward := t.basis.z.normalized(); var k := t.basis.x.length(); var some := PackedVector3Array(); for i in range(0, faces.size(), 3 * maxi(faces.size() / 3 / 900, 1)): some.append((faces[i] + faces[i + 1] + faces[i + 2]) / 3.0)
	var side := t.basis.x.normalized(); var wide := t.basis.x.length() * 10.0; var close := PackedVector2Array(); for p in _posts: if p.distance_to(Vector2(t.origin.x, t.origin.z)) < wide + 8.0: close.append(p)
	var judge := func(q: Transform3D) -> Array:
		var open := 0.0; var n := 0; var most := 0.0; var seen := 0; var back := q.affine_inverse(); var bad := 0
		for i in range(0, r.size(), 6):
			var p := q * r[i]; var over := p.y - ground(p.x, p.z, was); if over < -0.05: continue
			n += 1; most = maxf(most, over); open += maxf(over - 0.5, 0.0) * maxf(over - 0.5, 0.0) + over * 0.05
		for v in some: var p := q * v; if p.y > ground(p.x, p.z, was) + 0.05: seen += 1
		for p in close:
			var y := ground(p.x, p.y, was); var v := back * Vector3(p.x, y + 0.3, p.y); if absf(v.x) < 10.0 and v.z > -2.6 and v.z < 2.6 and v.y > 0.0 and v.y < 8.0 and v.z * 1.4 + 3.2 > v.y * 0.9 - 1.0: bad += 1
		var moved := (q.origin - t.origin); var score := minf(seen / float(some.size()), 0.6) - open * 6.0 / r.size() * 1.2 - bad * 0.08 - Vector2(moved.x, moved.z).length() * 0.006
		return [score, "%.1f to the side, %.1f in, %.1f up: %.0f%% of the rock seen, %d of %d rim points above ground, at most %.1f m, %d fence points in the way" % [moved.dot(side), moved.dot(inward), moved.y, 100.0 * seen / some.size(), n, r.size() / 6, most, bad]]
	var first: Array = judge.call(t); var best: float = -1e9; var pick := t; var told := ""; var tries := []
	for tilt: float in [0.0, 12.0, 24.0]:
		for inw: float in [-3.0, -1.5, 0.0, 1.5]:
			for dy: float in [-5.0, -3.5, -2.0, -0.5]:
				for turn: float in [-16.0, 0.0, 16.0]:
					for off: float in [-3.5, 0.0, 3.5]: var q := Transform3D(Basis(Vector3.UP, deg_to_rad(turn)) * Basis(side, deg_to_rad(tilt)) * t.basis, t.origin + inward * inw + side * off + Vector3.UP * dy); var s: Array = judge.call(q); tries.append([s[0], q])
	tries.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); var dice := RandomNumberGenerator.new(); dice.seed = 7
	for start: Array in tries.slice(0, 3):
		var now: Transform3D = start[1]; var good: float = start[0]; var wide_ := 1.0
		for n in 220:
			var q := Transform3D(Basis(Vector3.UP, deg_to_rad(dice.randfn(0.0, 7.0 * wide_))) * Basis(now.basis.x.normalized(), deg_to_rad(dice.randfn(0.0, 6.0 * wide_))) * now.basis, now.origin + inward * dice.randfn(0.0, 0.8 * wide_) + side * dice.randfn(0.0, 1.0 * wide_) + Vector3.UP * dice.randfn(0.0, 0.7 * wide_)); if Vector2(q.origin.x - t.origin.x, q.origin.z - t.origin.z).length() > 6.0 or q.basis.y.normalized().y < 0.72: continue
			var s: Array = judge.call(q); if s[0] > good: good = s[0]; now = q
			wide_ = maxf(wide_ * 0.992, 0.2)
		if good > best: best = good; pick = now
	told = judge.call(pick)[1]; print("  %s at %.0f %.0f: %s\n        before: %s" % [it.asset, t.origin.x, t.origin.z, told, first[1]]); it.x = flat(pick)
## The pit in the woods, seventeen metres deep and nothing to climb, becomes a hollow one can walk through.
func dell(mid: Vector2, floor_: float) -> void:
	var c0 := int((mid.x - ORIGIN.x) / S); var r0 := int((mid.y - ORIGIN.y) / S)
	for j in range(r0 - 24, r0 + 25):
		for i in range(c0 - 24, c0 + 25):
			var p := Vector2(ORIGIN.x + i * S, ORIGIN.y + j * S); var d := p.distance_to(mid); if d > 11.0: continue
			var wob := sin(p.x * 0.9) * cos(p.y * 0.7) * 0.18; h[j * N + i] = maxf(h[j * N + i], floor_ + 0.48 * maxf(d - 2.0, 0.0) + 0.04 * minf(d, 2.0) + wob)
	for n in 6:
		var s := h.duplicate()
		for j in range(r0 - 24, r0 + 25): for i in range(c0 - 24, c0 + 25): var k := j * N + i; if h[k] > was[k] + 0.02: s[k] = maxf(lerpf(h[k], (h[k - 1] + h[k + 1] + h[k - N] + h[k + N]) * 0.25, 0.7), was[k])
		h = s
## Where the grass ends at the bare edge of a ledge no higher than a hand is long, it looks like a crack in the ground. The ground rises gently up to such an edge and over it.
func lap(mid: Vector2, wide: float, list: Array) -> void:
	var up := {}		# cell -> how high the ground should come there
	for it: Dictionary in list:
		var t := place(it.x); if Vector2(t.origin.x, t.origin.z).distance_to(mid) > 40.0: continue
		var f := Thick.raw(it.asset).get_faces(); for i in f.size(): f[i] = t * f[i]
		var tm := TriangleMesh.new(); tm.create_from_faces(f); var r := int(wide / S) + 1; var ci := roundi((mid.x - ORIGIN.x) / S); var cj := roundi((mid.y - ORIGIN.y) / S)
		for j in range(cj - r, cj + r + 1):
			for i in range(ci - r, ci + r + 1):
				var x := ORIGIN.x + i * S; var z := ORIGIN.y + j * S; if Vector2(x, z).distance_to(mid) > wide: continue
				for b in range(-1, 2): for a in range(-1, 2):
					var p := Vector2(x + a * 0.2, z + b * 0.2); var hit := tm.intersect_segment(Vector3(p.x, 80, p.y), Vector3(p.x, -20, p.y)); if hit.is_empty(): continue
					var over: float = hit.position.y - ground(p.x, p.y); if over > 0.0 and over < 0.25: up[j * N + i] = maxf(up.get(j * N + i, -99.0), hit.position.y + 0.03)
	var old := h.duplicate()
	for c: int in up:
		for b in range(-5, 6):
			for a in range(-5, 6):
				var d := Vector2(a, b).length() * S; var y: float = up[c] - 0.06 * d - 0.06 * d * d; var k := c + b * N + a; if y - old[k] < 0.3: h[k] = maxf(h[k], y)		# never out over the front of the cliff
func fill(list: Array) -> void:
	var want := PackedFloat32Array(); want.resize(NX * NZ); want.fill(-99.0); var back := PackedFloat32Array(); back.resize(NX * NZ); back.fill(9.0)		# how high the ground may come under a shell; how far the upper rim is
	var own := []; var foot := PackedFloat32Array(); foot.resize(NX * NZ); var tops := PackedFloat32Array(); tops.resize(NX * NZ); tops.fill(-99.0)
	for it: Dictionary in list:
		var t := place(it.x); var f := Thick.raw(it.asset).get_faces(); for i in f.size(): f[i] = t * f[i]
		var tm := TriangleMesh.new(); tm.create_from_faces(f); var box := AABB(f[0], Vector3.ZERO); for p in f: box = box.expand(p)
		var i0 := maxi(int((box.position.x - X0) / S), 1); var i1 := mini(int((box.end.x - X0) / S) + 1, NX - 2); var j0 := maxi(int((box.position.z - Z0) / S), 1); var j1 := mini(int((box.end.z - Z0) / S) + 1, NZ - 2); var mine := {}
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var x := X0 + i * S; var z := Z0 + j * S; var from := Vector3(x, 80, z); var ys := []; var up := []
				for n in 12:
					var hit := tm.intersect_segment(from, Vector3(x, -20, z)); if hit.is_empty(): break
					if t.origin.y < -3.0: foot[j * NX + i] = 1.0; tops[j * NX + i] = maxf(tops[j * NX + i], hit.position.y)
					var c: int = hit.face_index * 3; ys.append(hit.position.y); up.append(-(f[c + 1] - f[c]).cross(f[c + 2] - f[c]).y > 0.0); from = hit.position + Vector3.DOWN * 0.004
				for n in range(ys.size() - 1, -1, -1):		# from below: a foot that curls in under the water or in the earth does not count
					if up[n]: mine[j * NX + i] = ys[n]; break
					if ys[n] > maxf(was[at(i, j)] + 1.0, -2.0): break
		var front := Vector2(-t.basis.z.x, -t.basis.z.z).normalized()
		for c: int in mine:		# one step back from the front, so that the ground never comes through the rock
			var lo: float = mine[c]
			for e: int in [-1, 1, -NX, NX, -NX - 1, -NX + 1, NX - 1, NX + 1]:
				if mine.has(c + e): lo = minf(lo, mine[c + e])
				else:
					var ex := e; var ez := 0; if absi(e) > 2: ez = 1 if e > 0 else -1; ex = e - ez * NX
					if Vector2(ex, ez).normalized().dot(front) > 0.35: lo = -99.0
			want[c] = maxf(want[c], lo)
		if t.origin.y < -3.0: own.append(mine.keys())
		var r := rim(it.asset); var tall := Thick.raw(it.asset).get_aabb().size.y
		for p in r:
			if p.y < tall * 0.45: continue
			var q := t * p; var ci := roundi((q.x - X0) / S); var cj := roundi((q.z - Z0) / S)
			for b in range(-4, 5): for a in range(-4, 5): if ci + a >= 0 and ci + a < NX and cj + b >= 0 and cj + b < NZ: var c := (cj + b) * NX + ci + a; back[c] = minf(back[c], Vector2(X0 + (ci + a) * S - q.x, Z0 + (cj + b) * S - q.z).length())
	var by := PackedInt32Array(); by.resize(NX * NZ); by.fill(-1); var two := PackedByteArray(); two.resize(NX * NZ)		# which shells are within reach, to know the places between two of them
	for k in own.size():
		for c: int in own[k]:
			for b in range(-8, 9):
				for a in range(-8, 9):
					var i := c % NX + a; var j := c / NX + b; if a * a + b * b > 64 or i < 0 or j < 0 or i >= NX or j >= NZ: continue
					var o := j * NX + i
					if by[o] < 0: by[o] = k
					elif by[o] != k: two[o] = 1
	var g := PackedFloat32Array(); g.resize(NX * NZ); var near := PackedByteArray(); near.resize(NX * NZ)
	for c in g.size():
		var y := was[at(c % NX, c / NX)]; g[c] = y
		if want[c] > -90.0: g[c] = maxf(y, want[c] - lerpf(-0.26, 0.30, smoothstep(0.4, 1.5, back[c])))
	const R := 9; for c in g.size(): if want[c] > -90.0: for b in range(-R, R + 1): for a in range(-R, R + 1): if a * a + b * b <= R * R: var i := c % NX + a; var j := c / NX + b; if i >= 0 and j >= 0 and i < NX and j < NZ: near[j * NX + i] = 1
	# whatever is narrower than five metres between two higher places is filled up to the lower of them
	var shut := low_of(high_of(g, 5), 5); var wider := low_of(high_of(g, 10), 10); var out := g.duplicate()
	for c in g.size(): if near[c]: out[c] = maxf(g[c], maxf(shut[c], wider[c] if two[c] else -99.0))
	# where two faces meet, the ledge goes on between them, up to a step behind the front
	var whole := low_of(high_of(foot, 6), 6); var plug := PackedInt32Array(); var level := PackedFloat32Array(); level.resize(NX * NZ); var middle := 0.0; var many := 0
	for c in g.size(): level[c] = maxf(tops[c], out[c])
	for j in range(2, NZ - 2):
		for i in range(2, NX - 2):
			var c := j * NX + i; if whole[c] < 0.5 or foot[c] > 0.5: continue
			var front := false; for b in range(-2, 3): for a in range(-2, 3): if a * a + b * b < 5 and whole[c + b * NX + a] < 0.5 and was[at(i + a, j + b)] < -0.5: front = true
			if not front: plug.append(c)
	for c in plug: level[c] = 3.0
	for turn in 160:
		for c in plug:
			var sum := 0.0; var n := 0
			for e: int in [-1, 1, -NX, NX]: if whole[c + e] > 0.5 or out[c + e] > 1.0: sum += level[c + e]; n += 1
			if n > 0: level[c] = sum / n
	for c in plug: if level[c] - 0.25 > out[c]: out[c] = level[c] - 0.25; near[c] = 1; many += 1
	print("  %.0f m2 between the faces filled up to the ledge" % (many * S * S))
	if arg("--look", "") != "":
		var q := arg("--look", "").split_floats(","); var ci := roundi((q[0] - X0) / S); var cj := roundi((q[1] - Z0) / S)
		for j in range(cj - 9, cj + 10):
			var line := "%6.1f " % (Z0 + j * S)
			for i in range(ci - 9, ci + 10): var c := j * NX + i; line += "%s%5.1f " % ["#" if foot[c] > 0.5 else "p" if plug.has(c) else "w" if whole[c] > 0.5 else " ", out[c]]
			print(line)
	var blunt := high_of(low_of(out, 2), 2)		# no needles of earth in a cleft
	for c in g.size(): if near[c] and foot[c] < 0.5: out[c] = maxf(minf(out[c], blunt[c]), was[at(c % NX, c / NX)])
	for n in 2:		# the new ground is rounded off a little, the old one stays as it was
		var s := out.duplicate()
		for j in range(1, NZ - 1): for i in range(1, NX - 1): var c := j * NX + i; if near[c] and want[c] < -90.0 and out[c] > was[at(i, j)] + 0.05: var m := (out[c - 1] + out[c + 1] + out[c - NX] + out[c + NX]) * 0.25; s[c] = maxf(lerpf(out[c], m, 0.6), was[at(i, j)])
		out = s
	for c in g.size(): h[at(c % NX, c / NX)] = maxf(out[c], was[at(c % NX, c / NX)])
func high_of(a: PackedFloat32Array, r: int) -> PackedFloat32Array: return _most(a, r, 1.0)
func low_of(a: PackedFloat32Array, r: int) -> PackedFloat32Array: return _most(a, r, -1.0)
func _most(a: PackedFloat32Array, r: int, sign_: float) -> PackedFloat32Array:
	var o := PackedFloat32Array(); o.resize(a.size()); var ring := []
	for b in range(-r, r + 1): for c in range(-r, r + 1): if b * b + c * c <= r * r + 1: ring.append(Vector2i(c, b))
	for j in NZ:
		for i in NX:
			var m := -1e9
			for q: Vector2i in ring: var x := i + q.x; var y := j + q.y; if x >= 0 and y >= 0 and x < NX and y < NZ: m = maxf(m, a[y * NX + x] * sign_)
			o[j * NX + i] = m * sign_
	return o
