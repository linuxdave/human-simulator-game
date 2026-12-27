extends Node
## After the ground has changed (tools/close_cliffs.gd, tools/dig_caves.gd, tools/castle_hill.gd): what stood on it stands on it again. Trees and rocks go up or down with it. A rock that is now inside a cliff,
## or in the way of a cave, or would have to stand on top of it, goes out to the foot of the cliff; a tree goes to the nearest free place. The new ledges get their grass.
##   godot --headless --path . res://tools/settle.tscn -- --in <folder with the old height.i16, headland.json, hills.json and seafront.json>
const Dig := preload("res://tools/dig_caves.gd")
const Castle := preload("res://tools/castle_hill.gd")
const N := 1024
const S := 0.5
const ORIGIN := Vector2(-200.0, -250.0)
const SEA := -2.6
var old := PackedFloat32Array(); var now := PackedFloat32Array(); var rocks := []; var cover: Image; var lying := PackedVector2Array()
func arg(n: String, d: String) -> String: var a := OS.get_cmdline_user_args(); var i := a.find(n); return a[i + 1] if i >= 0 else d
func read(p: String) -> PackedFloat32Array:
	var raw := FileAccess.get_file_as_bytes(p); var a := PackedFloat32Array(); a.resize(N * N); for i in a.size(): a[i] = raw.decode_s16(i * 2) / 256.0
	return a
func ground(a: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x - ORIGIN.x) / S, 0, N - 1.001); var v := clampf((z - ORIGIN.y) / S, 0, N - 1.001); var i := int(u); var j := int(v); var f := u - i; var g := v - j; var k := j * N + i
	return lerpf(lerpf(a[k], a[k + 1], f), lerpf(a[k + N], a[k + N + 1], f), g)
func on_map(x: float, z: float) -> bool: return x > ORIGIN.x + 2 and z > ORIGIN.y + 2 and x < ORIGIN.x + N * S - 2 and z < ORIGIN.y + N * S - 2
## The highest rock face over a spot, or -99.
func top(x: float, z: float) -> float:
	var y := -99.0
	for r: Array in rocks:
		var b: AABB = r[1]; if x < b.position.x or z < b.position.z or x > b.end.x or z > b.end.z: continue
		var h: Dictionary = r[0].intersect_segment(Vector3(x, 60, z), Vector3(x, -12, z)); if not h.is_empty(): y = maxf(y, h.position.y)
	return y
## On the way through a cave or up to the castle, or closer to it than this.
func on_walk(x: float, z: float, more: float) -> bool:
	for c: Dictionary in Dig.CAVES:
		for i in c.walk.size() - 1:
			var a := Vector2(c.walk[i][0], c.walk[i][2]); var b := Vector2(c.walk[i + 1][0], c.walk[i + 1][2]); if Geometry2D.get_closest_point_to_segment(Vector2(x, z), a, b).distance_to(Vector2(x, z)) < maxf(c.walk[i][3], c.walk[i + 1][3]) + more: return true
		for i in c.path.size() - 1: if Geometry2D.get_closest_point_to_segment(Vector2(x, z), Vector2(c.path[i][0], c.path[i][1]), Vector2(c.path[i + 1][0], c.path[i + 1][1])).distance_to(Vector2(x, z)) < 0.6 + more: return true
	for i in Castle.PATH.size() - 1: if Geometry2D.get_closest_point_to_segment(Vector2(x, z), Vector2(Castle.PATH[i][0], Castle.PATH[i][1]), Vector2(Castle.PATH[i + 1][0], Castle.PATH[i + 1][1])).distance_to(Vector2(x, z)) < 0.7 + more: return true
	return false
func steep(x: float, z: float) -> float: return Vector2(ground(now, x + 0.6, z) - ground(now, x - 0.6, z), ground(now, x, z + 0.6) - ground(now, x, z - 0.6)).length() / 1.2
func _ready() -> void:
	var from := arg("--in", "") + "/"; old = read(from + "height.i16"); now = read("res://data/terrain/height.i16"); cover = Image.load_from_file("res://assets/terrain/control.png"); cover.convert(Image.FORMAT_RGBA8)
	var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/headland.json"))
	for it: Dictionary in head.items:
		if not (it.pack == "rocks" or String(it.asset).begins_with("cliff")): continue
		var x: Array = it.x; var at := Transform3D(Vector3(x[0], x[1], x[2]), Vector3(x[3], x[4], x[5]), Vector3(x[6], x[7], x[8]), Vector3(x[9], x[10], x[11])); var f := Packs.mesh(it.pack, it.asset).get_faces(); for i in f.size(): f[i] = at * f[i]
		var tm := TriangleMesh.new(); tm.create_from_faces(f); var b := AABB(f[0], Vector3.ZERO); for p in f: b = b.expand(p)
		rocks.append([tm, b])
	var moved := 0; var out := 0; var gone := 0; var lifted := 0
	for file: String in ["headland", "hills", "seafront"]:
		var d: Dictionary = head if file == "headland" else JSON.parse_string(FileAccess.get_file_as_string(from + file + ".json")); var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + file + ".json")); d.plants = was.plants
		for p: Dictionary in d.plants:
			var rock := String(p.asset).begins_with("rock"); var m := Packs.mesh(p.pack, p.asset); var tall := m.get_aabb().size.y; var left := []
			for q: Array in p.at:
				if not on_map(q[0], q[2]): left.append(q); continue
				var g0 := ground(old, q[0], q[2]); var g1 := ground(now, q[0], q[2]); var t := top(q[0], q[2]); var off: float = clampf(q[1] - g0, -0.6, 0.3); var changed := absf(g1 - g0) > 0.03; var room: float = 0.55 * tall * float(q[4]) if rock else 0.55; var over: bool = t > g1 + room; var buried: bool = over and (changed or rock) or rock and g1 - g0 > 0.8 or on_walk(q[0], q[2], 0.6 + (1.1 * float(q[4]) if rock else 0.0))
				if not changed and not buried: left.append(q); lying.append(Vector2(q[0], q[2])); continue
				if not buried: q[1] = snappedf(g1 + off, 0.01); lifted += 1; left.append(q); lying.append(Vector2(q[0], q[2])); continue
				var spot := _free(q[0], q[2], rock, tall * q[4])
				if spot == Vector2.INF: gone += 1; continue
				q[0] = snappedf(spot.x, 0.01); q[2] = snappedf(spot.y, 0.01); q[1] = snappedf(ground(now, spot.x, spot.y) + clampf(off, -0.35, 0.0) - (0.12 * q[4] if rock else 0.0), 0.01); left.append(q); lying.append(spot); moved += 1; if rock: out += 1
			p.at = left
		var f := FileAccess.open("res://data/districts/%s.json" % file, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
	print("%d things went up or down with the ground, %d got a new place (%d rocks at the foot of the cliffs), %d were left out" % [lifted, moved, out, gone])
	# grass where the ledges are new and flat, also under the turf of the rock faces, whose blades then show through
	var green := 0
	for j in range(4, N - 4):
		for i in range(4, N - 4):
			var k := j * N + i; if now[k] < 1.0 or absf(now[k] - old[k]) < 0.05: continue
			var x := ORIGIN.x + i * S; var z := ORIGIN.y + j * S; var c := cover.get_pixel(i, j); if c.b > 0.25 or c.g > 0.9 and c.a > 0.9: continue
			c.a *= 1.0 - smoothstep(0.3, 1.2, now[k] - old[k]) * smoothstep(-90.0, -60.0, x) * smoothstep(40.0, 60.0, Vector2(x, z).distance_to(Vector2(-6, 164)))		# no fallen leaves on the ledges, but in the hollow in the woods and around the castle
			var lawn := smoothstep(0.62, 0.38, steep(x, z)) * (1.0 - smoothstep(0.35, 0.6, c.a)); if lawn < 0.02 and c.g < 0.05: continue
			c.r = maxf(c.r, lawn); c.g *= 1.0 - smoothstep(0.0, 1.5, now[k]); cover.set_pixel(i, j, c); green += 1
	cover.save_png("res://assets/terrain/control.png"); print("%.0f m2 of new grass" % (green * S * S)); get_tree().quit()
## The nearest place with room: for a rock in shallow water at the foot of the cliffs, for a tree on open ground that is not too steep.
func _free(x: float, z: float, rock: bool, size: float) -> Vector2:
	var d := 0.5
	while d < (13.0 if rock else 7.0):
		for a in 24:
			var p := Vector2(x, z) + Vector2.from_angle(TAU * a / 24.0) * d; var g := ground(now, p.x, p.y)
			if rock and (g > SEA - 0.1 or g < SEA - 1.9) or not rock and (g < 0.5 or steep(p.x, p.y) > 0.8): continue
			if top(p.x, p.y) > g + 0.1 or on_walk(p.x, p.y, 2.5): continue
			var room := true
			for k in lying: if p.distance_to(k) < (1.3 if rock else 1.0) + size * 0.4: room = false
			if room: return p
		d += 0.5
	return Vector2.INF
