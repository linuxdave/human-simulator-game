extends "res://tests/v20_review/base.gd"
## Houses, sheds, piers and garden walls: they are solid where they are drawn, and drawn where they are solid. What seen.gd found in the whole world is looked at here once more, one thing after the other,
## with real bodies wherever a body was involved. A model turned inside out, a house one can walk into through its wall or a wall that goes on where it is not drawn makes this fail.
var space: PhysicsDirectSpaceState3D


func _ready() -> void:
	await boot("HOUSES"); space = main.get_world_3d().direct_space_state; for id: String in ["old_town", "seafront", "mooring", "sweltering"]: main.world.raise(id)
	await ticks(30); _inside_out(); await _corner_houses(); await _bistro(); await _awnings(); _farm_walls(); _low_things(); await _great_trees(); _far_towers(); _temple(); _pier_steps(); _drains(); done()


func items(land: String, asset: String) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for it: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/%s.json" % land)).items:
		if it.asset == asset: var x: Array = it.x; out.append(Transform3D(Vector3(x[0], x[1], x[2]), Vector3(x[3], x[4], x[5]), Vector3(x[6], x[7], x[8]), Vector3(x[9], x[10], x[11])))
	return out
func hit(a: Vector3, b: Vector3, mask := 1 | 4) -> Dictionary: var q := PhysicsRayQueryParameters3D.create(a, b, mask); q.hit_from_inside = false; return space.intersect_ray(q)
func open_air(p: Vector3, r := 0.25) -> bool: var ball := SphereShape3D.new(); ball.radius = r; var q := PhysicsShapeQueryParameters3D.new(); q.shape = ball; q.transform.origin = p; q.collision_mask = 1; return space.intersect_shape(q, 1).is_empty()


# ---- nothing is turned inside out ------------------------------------------------------------------------------------------
## Every closed piece of every model that stands anywhere: seen from outside its corners go round with the clock, so its volume is positive.
func _inside_out() -> void:
	var seen := {}; var bad := []; var pieces := 0
	for f in DirAccess.get_files_at("res://data/districts"): for it: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/" + f)).items: seen[it.pack + "/" + it.asset] = true
	for more: String in ["level/home_door", "level/wardrobe", "level/parcel_lid", "level/tower_1", "level/tower_2", "level/tower_3", "drains/ladder", "drains/lamp", "drains/pump_room", "drains/chain", "drains/board"]: seen[more] = true
	for key: String in seen:
		var m := Packs.mesh(key.get_slice("/", 0), key.get_slice("/", 1)); if m == null: bad.append("no mesh " + key); continue
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s); if mat is BaseMaterial3D and ((mat as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED or (mat as BaseMaterial3D).transparency) or mat is ShaderMaterial and (mat as ShaderMaterial).shader.code.contains("cull_disabled"): continue
			var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; if idx.is_empty(): idx = PackedInt32Array(range(v.size()))
			var weld := PackedInt32Array(); weld.resize(v.size()); var at := {}; var up := PackedInt32Array(range(v.size())); for i in v.size(): weld[i] = at.get_or_add(Vector3i((v[i] * 2000.0).round()), i)
			var root := func(i: int) -> int:
				while up[i] != i: up[i] = up[up[i]]; i = up[i]
				return i
			var edges := {}; var size := {}
			for t in range(0, idx.size(), 3):
				var x := [weld[idx[t]], weld[idx[t + 1]], weld[idx[t + 2]]]; if x[0] == x[1] or x[1] == x[2] or x[0] == x[2]: continue
				for c in 3:
					var p: int = x[c]; var q: int = x[(c + 1) % 3]; var e := Vector2i(p, q); edges[e] = edges.get(e, 0) + 1; p = root.call(p); q = root.call(q); if p != q: up[p] = q
			for t in range(0, idx.size(), 3): var g: int = root.call(weld[idx[t]]); size[g] = size.get(g, 0.0) - v[idx[t]].dot(v[idx[t + 1]].cross(v[idx[t + 2]])) / 6.0
			for e: Vector2i in edges: if edges.get(Vector2i(e.y, e.x), 0) != edges[e]: size.erase(root.call(e.x))
			pieces += size.size(); for g: int in size: if size[g] < -1e-4: bad.append("%s %s" % [key, mat.resource_name if mat else "?"])
	expect(bad.is_empty(), "no model is turned inside out", "%d models, %d closed pieces, %d wrong: %s" % [seen.size(), pieces, bad.size(), bad.slice(0, 6)])


# ---- the town --------------------------------------------------------------------------------------------------------------
## Runs and jumps at a wall for four seconds, first straight, then at a slant. Gives back how far behind it one got, right where the gap was: less than nothing is outside. (Beside it one may well run around the corner.)
func push(h: Human, from: Vector3, wall: Vector3, out: Vector3) -> float:
	var deep := -INF
	for slant: float in [0.0, 0.5, -0.5]:
		h.put(from, 0.0); still(h); await ticks(30); var way := (-out).rotated(Vector3.UP, slant)
		for i in 480:
			h.puppet = { "move": way, "run": 1, "jump": 2 if i % 150 == 60 or i % 150 == 95 else 1 if i % 150 > 60 and i % 150 < 95 else 0 }; await get_tree().physics_frame; var gone := h.global_position - wall
			if absf(gone.dot(out.cross(Vector3.UP))) < 0.75: deep = maxf(deep, -gone.dot(out))
	still(h); return deep


func _corner_houses() -> void:
	var told := []; var worst := -INF; var out_ := Vector3(0.9455, 0, 0.326)
	for land: String in ["old_town", "seafront"]:
		for t in items(land, "paris_building_6"):
			for mid: Vector3 in [Vector3(7.85, 0, -8.71), Vector3(0.85, 0, 11.62)]:
				var wall := t * mid; var out := (t.basis * out_).normalized(); var from := wall + out * 1.6; var ground := hit(from + Vector3.UP * 2.6, from + Vector3.DOWN * 3.0); if ground.is_empty() or not open_air(ground.position + Vector3.UP * 1.0, 0.3): told.append("%s cannot be reached" % wall.snappedf(0.1)); continue
				var deep := await push(main.human, ground.position + Vector3.UP * 0.1, wall, out); worst = maxf(worst, deep); told.append("%s %.2f m" % [wall.snappedf(0.1), deep])
	expect(worst < 0.0 and worst > -INF, "nobody walks into the corner houses through their open backs", told)


func _bistro() -> void:
	var p := main.human; var g: Human; main.duo.start(); await ticks(20); g = main.duo.guest
	var got := [0.0, 0.0]; var both := func(k: int, h: Human, from: Vector3, wall: Vector3, out: Vector3) -> void: got[k] = await push(h, from, wall, out); got.append(k)
	both.call(0, p, main._on_ground(2.6, 3.6) + Vector3.UP * 0.1, Vector3(0.58, 0, 5.75), Vector3(0.48, 0, -0.877)); both.call(1, g, main._on_ground(-1.1, 19.2) + Vector3.UP * 0.3, Vector3(-0.6, 0, 17.2), Vector3(-0.37, 0, 0.93)); await until(func() -> bool: return got.size() == 4, 4000); main.duo.stop(); await ticks(20)
	expect(got[0] < 0.0, "the bistro has a back wall, and nobody jumps into its upper floors", "%.2f m behind it at most" % got[0]); expect(got[1] < 0.0, "nor does anybody walk through its front, beside the last window", "%.2f m" % got[1])
	var over := hit(Vector3(-6.0, 1.0, 10.4), Vector3(-6.0, 9.0, 10.4)); expect(not over.is_empty() and over.position.y > 3.7, "the dining room is as high as it looks", "%.2f m" % (over.position.y if not over.is_empty() else INF))
	var baker := hit(Vector3(-0.6, 1.0, 1.2), Vector3(-0.6, 9.0, 1.2)); expect(not baker.is_empty() and baker.position.y > 4.3, "and so is the air under the baker's overhang", "%.2f m" % (baker.position.y if not baker.is_empty() else INF))


## One falls on the cloth, not on the air above it, and it throws one back up.
func _awnings() -> void:
	var worst := 0.0; var n := 0; var flat := []; var p := main.human; var body := PhysicsShapeQueryParameters3D.new(); var fat := CapsuleShape3D.new(); fat.radius = 0.3; fat.height = 1.62; body.shape = fat; body.collision_mask = 1
	for asset: String in ["paris_bistroawning_1", "paris_bistroawning_2", "paris_bistroawning_3", "paris_bistroawning_4", "paris_bistroawning_5", "paris_bistroawning_6", "awning_hotel_1", "awning_hotel_2"]:
		var m := Packs.mesh("town", asset); var f := m.get_faces()
		for t in items("old_town", asset):
			var at := Vector3.ZERO; var top := -INF
			for k in 25:		# somewhere on the cloth where nothing hangs over it
				var box := m.get_aabb(); at = t * (box.position + box.size * Vector3(0.3 + 0.1 * (k % 5), 1.0, 0.3 + 0.1 * (k / 5))); at.y += 2.5; top = -INF
				for i in range(0, f.size(), 3): var r: Variant = Geometry3D.ray_intersects_triangle(at, Vector3.DOWN, t * f[i], t * f[i + 1], t * f[i + 2]); if r != null: top = maxf(top, (r as Vector3).y)
				if top == -INF: continue
				body.transform.origin = at + Vector3.UP * 0.81; body.motion = Vector3.DOWN * (at.y - top - 0.7); if space.intersect_shape(body, 1).is_empty() and space.cast_motion(body)[0] == 1.0: break
				top = -INF
			if top == -INF: continue
			p.put(at, 0.0); still(p); var low := INF; var thrown := false
			for i in 200:
				await get_tree().physics_frame; low = minf(low, p.global_position.y); if p.velocity.y > 5.0: thrown = true; break
			n += 1; worst = maxf(worst, absf(low - top)); if not thrown or absf(low - top) > 0.3: flat.append("%s at %s: cloth %.2f, feet %.2f, now %s, on the ground %s" % [asset, at.snappedf(0.1), top, low, p.global_position.snappedf(0.1), p.is_on_floor()])
	expect(n >= 8 and worst < 0.35 and flat.is_empty(), "one lands on the cloth of the awnings, and it throws one back up", "%d awnings, at most %.2f m off, not thrown: %s" % [n, worst, flat])


# ---- the farm and the jungle -----------------------------------------------------------------------------------------------
## A hand's breadth past the end of every wall the air is free, unless the next wall begins there.
func _farm_walls() -> void:
	var all := items("mooring", "wall_long"); var box := Packs.mesh("farm", "wall_long").get_aabb(); var bad := []; var ends := 0; var firm := 0
	for t in all:
		var c := box.get_center(); if not open_air(t * c, 0.05): firm += 1
		for s: float in [-1.0, 1.0]:
			var p := t * Vector3(c.x + s * (box.size.x * 0.5 + 0.45 / t.basis.x.length()), c.y + 0.25 * box.size.y, c.z); if all.any(func(o: Transform3D) -> bool: return o != t and box.grow(0.5).has_point(o.affine_inverse() * p)): continue
			if main.world.terrain.height_at(p.x, p.z) > p.y - 0.25: continue
			ends += 1; if not open_air(p, 0.2): bad.append(p.snappedf(0.1))
	expect(ends > 8 and bad.is_empty() and firm == all.size(), "the farm's walls end where they are seen to end", "%d walls, %d free ends, %d of them blocked: %s" % [all.size(), ends, bad.size(), bad.slice(0, 5)])


## Over a fence, a cart or a heap of hay the air is free: looking straight down on the yards around the farm's houses, one meets what is solid where one meets what is drawn. (Under the roofs one cannot look.)
func _low_things() -> void:
	var told := []; var all := 0; var bad := 0
	for asset: String in ["farmhouse", "barn", "stable", "dairy", "store", "cottage", "sty", "hayshed"]:
		var m := Packs.mesh("farm", asset); var hard := PackedVector3Array(); var wrong := 0; var t := items("mooring", asset)[0]
		for s in m.get_surface_count():
			if m.surface_get_material(s) is ShaderMaterial: continue
			var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; for i: int in a[Mesh.ARRAY_INDEX]: hard.append(v[i])
		var box := m.get_aabb(); var high := {}; var roof := {}
		for i in range(0, hard.size(), 3):		# how high it is drawn, below 2.3 metres, in the middle of every hand's breadth of the yard
			var p := hard[i]; var q := hard[i + 1]; var r := hard[i + 2]; var lo := p.min(q).min(r); var hi := p.max(q).max(r)
			for x in range(ceili(lo.x / 0.2), floori(hi.x / 0.2) + 1): for z in range(ceili(lo.z / 0.2), floori(hi.z / 0.2) + 1):
				var y: Variant = Geometry3D.ray_intersects_triangle(Vector3(x * 0.2, 60.0, z * 0.2), Vector3.DOWN, p, q, r); if y == null: continue
				if (y as Vector3).y > 2.3: roof[Vector2i(x, z)] = true
				else: high[Vector2i(x, z)] = maxf(high.get(Vector2i(x, z), -INF), (y as Vector3).y)
		for c: Vector2i in high:
			if roof.has(c) or high[c] < 0.3: continue
			var near := -INF; for d in 9: near = maxf(near, high.get(c + Vector2i(d % 3 - 1, d / 3 - 1), -INF))
			var from := t * Vector3(c.x * 0.2, 2.3, c.y * 0.2); var h := hit(from, from + Vector3.DOWN * 2.4, 1); all += 1; if h.is_empty() or h.position.y - (t.origin.y + near) > 0.3: wrong += 1
		bad += wrong; told.append("%s %d" % [asset, wrong])
	expect(all > 400 and bad <= all / 50, "over the low things at the farm the air is free", "%d looks down on fences, carts, crates and heaps, %d of them end more than a foot above everything that is drawn there: %s" % [all, bad, told])


## One runs at the great trees of the jungle from every side, and never ends inside of what is drawn.
func _great_trees() -> void:
	var p := main.human; var inside := []; var n := 0; var plants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/sweltering.json")).plants
	for g: Dictionary in plants:
		if not g.asset in ["banyan", "baobab", "teak", "fig"]: continue
		var m := Packs.mesh("jungle", g.asset); var bark := PackedVector3Array()
		for s in m.get_surface_count():
			if m.surface_get_material(s) is ShaderMaterial: continue
			var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; for i: int in a[Mesh.ARRAY_INDEX]: bark.append(v[i])
		for q: Array in g.at.slice(0, 3):
			var t := Transform3D((Basis(Vector3.UP, deg_to_rad(q[3])) * Basis(Vector3.RIGHT, deg_to_rad(q[6]))).scaled(Vector3.ONE * float(q[4])), Vector3(q[0], q[1], q[2])); var here := t * bark
			for k in 8:
				var way := Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)); var from := t.origin + way * (8.0 if g.asset == "banyan" else 5.0); var ground: float = main.world.terrain.height_at(from.x, from.z); if ground < -2.0: continue
				p.put(Vector3(from.x, ground + 0.3, from.z), 0.0); for i in 170: p.puppet = { "move": -way, "run": 1 }; await get_tree().physics_frame
				still(p); n += 1; var eye := p.global_position + Vector3.UP * 1.0; var close := Vector2(eye.x - t.origin.x, eye.z - t.origin.z).length() < 6.5; if close and front(here, eye, way) < 0: inside.append("%s at %s, %s" % [g.asset, t.origin.snappedf(1.0), eye.snappedf(0.1)])
	var cut := false; var tree := Packs.mesh("jungle", "banyan"); for s in tree.get_surface_count(): var look := tree.surface_get_material(s) as BaseMaterial3D; if look and look.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR: cut = true
	expect(n > 60 and inside.is_empty(), "nobody runs into the bark of the great trees", "%d runs, %d ended inside: %s" % [n, inside.size(), inside.slice(0, 5)]); expect(cut, "and the banyan stands on roots, not on boards with roots painted on them")


func _far_towers() -> void:
	var said := []
	for n in (main.world.get_node("Skyline") as Node3D).get_children():
		var box := (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb(); var c := box.get_center(); var met := 0
		for k in 40: var way := Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)); var mid := Vector3(c.x, box.position.y + box.size.y * (0.12 + 0.18 * (k / 8)), c.z); met += int(not hit(mid + way * 60.0, mid - way * 60.0).is_empty())
		said.append(met)
	expect(said.size() == 3 and said.min() >= 36, "the far towers are more than a picture", "of 40 looks at each tower so many end on it: %s" % [said])


## The nearest triangle that a line meets, and whether it shows its front.
func front(faces: PackedVector3Array, from: Vector3, way: Vector3) -> int:
	var near := INF; var face := 0
	for i in range(0, faces.size(), 3):
		var r: Variant = Geometry3D.ray_intersects_triangle(from, way, faces[i], faces[i + 1], faces[i + 2]); if r == null: continue
		var d := from.distance_to(r); if d < near: near = d; face = 1 if -(faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i]).dot(way) < 0.0 else -1
	return face
func _temple() -> void:
	var f := Packs.mesh("jungle", "temple").get_faces(); f.append_array(Packs.wall("jungle", "temple").get_faces()); var bad := 0; var open := 0; var n := 0; seed(2)
	for i in 160: var from := Vector3(randf_range(-2.4, 2.4), 1.8, randf_range(-3.5, 2.0)); var way := Vector3(randf_range(-1, 1), randf_range(0.7, 2.0), randf_range(-1, 1)).normalized(); var k := front(f, from, way); n += 1; bad += int(k < 0); open += int(k == 0)
	expect(bad <= n / 50 and open == 0, "the jungle temple has a ceiling", "%d looks up from inside: %d end on the back of something, %d in the sky" % [n, bad, open])
func _pier_steps() -> void:
	var bad := 0; var n := 0; seed(4)
	var all := {}; for s: MeshInstance3D in main.muse_city.find_children("PierSteps*", "MeshInstance3D", true, false): all[s.mesh] = true
	for mesh: Mesh in all:
		var f := mesh.get_faces()
		for i in 60: var from := Vector3(randf_range(-9, 9), randf_range(-14, -4), randf_range(-6, -1.5)); var way := (Vector3(randf_range(-9, 9), randf_range(-14, -2), 1.2) - from).normalized(); var k := front(f, from, way); if k != 0: n += 1; bad += int(k < 0)
	expect(n > 40 and bad == 0, "the steps at the bridge have a back", "%d looks from under the deck, %d through them" % [n, bad])


# ---- under the street ------------------------------------------------------------------------------------------------------
## The arches look at whoever walks below them, the walks in the tunnels have a front, and the gutter ends at a stone and not under the floor of the pump room.
func _drains() -> void:
	var f := PackedVector3Array(); var all := TriangleMesh.new(); seed(6)
	for asset: String in ["rib", "vault", "vault_hole", "wall", "wall_tunnel", "wall_pipe", "ground", "paths", "tunnel_a", "tunnel_b", "tunnel_c", "tunnel_s", "pump_room"]:
		var faces := Packs.mesh("drains", asset).get_faces(); for t in items("drains", asset): f.append_array(t * faces)
	all.create_from_faces(f)
	var look := func(from: Vector3, to: Vector3) -> int:
		var r := all.intersect_ray(from, (to - from).normalized()); if r.is_empty(): return 0
		var i: int = r.face_index * 3; return 1 if -(f[i + 1] - f[i]).cross(f[i + 2] - f[i]).dot(to - from) < 0.0 else -1
	var told := {}
	for i in 900:
		var from: Vector3; var to: Vector3; var where: String
		if i < 600: where = "arches"; from = Vector3(-4.45 + 6.4 * (i % 6) + randf_range(-1.8, 1.8), 402.3, 10.1 + 6.4 * (i / 6 % 5) + randf_range(-1.8, 1.8)); to = from + Vector3(randf_range(-1, 1), randf_range(0.4, 1.5), randf_range(-1, 1))
		elif i < 700: where = "south tunnel"; from = Vector3(14.75 + randf_range(-1.5, 1.5), 402.3, 37.4); to = Vector3(14.75 + randf_range(-2.1, 2.1), randf_range(400.75, 400.84), 38.9)
		elif i < 800: where = "north tunnel"; from = Vector3(8.35 + randf_range(-1.5, 1.5), 402.3, 8.4); to = Vector3(8.35 + randf_range(-2.1, 2.1), randf_range(400.75, 400.84), 6.9)
		else: where = "gutter"; from = Vector3(randf_range(31, 36), 401.4, -25.1 + randf_range(-0.8, 0.8)); to = Vector3(37.42, randf_range(399.9, 400.8), -25.1 + randf_range(-1.0, 1.0))
		(told.get_or_add(where, [0, 0]) as Array)[0] += 1; if look.call(from, to) != 1: told[where][1] += 1
	var end := hit(Vector3(36.0, 400.3, -25.1), Vector3(39.0, 400.3, -25.1)); expect(told.values().all(func(q: Array) -> bool: return q[1] <= q[0] / 100) and not end.is_empty() and end.position.x < 37.5, "nobody looks through the arches and the tunnels under the street, and the gutter ends", "[looks, through something]: %s; the end of the gutter %s" % [told, "at %.2f" % end.position.x if not end.is_empty() else "open"])
