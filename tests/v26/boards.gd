extends "res://tests/run_tests.gd"
## The advertisements of Otto's six friends: on every board along the road to New Nibbling but one, on every board on its roofs, and at their own shops. No picture is needed (those are taken by boards_pictures).
##   Godot --headless --fixed-fps 60 --path . res://tests/v26/boards.tscn -- --test-save --only boards_        (or boards_road, boards_roofs, boards_papers, boards_address, boards_fronts, boards_seen)
const SIX := ["otto", "ciaran", "dax", "roland", "turtle", "ottobot"]
const GONE := ["board_unplace", "board_sofa", "board_fish", "board_sock", "board_goat", "board_shhh"]
## Somebody is always watching, and nobody touches him: his picture is the one of 0.25.0, byte for byte.
const CREATOR := { "board_creator.webp": "87850797c35bebf3b6642be366dce919", "board_creator_n.webp": "52fe4e73d86defdd2ec2c65bb9233d42" }
const PLACES := "651a97ccba7b25ddacd0ae444fa6962e"		# where the eighteen on the roofs stood in 0.25.0, in centimetres
const HIGH := 15			# the one that has been lifted since then


func fun() -> NibbleFun: return main.muse_city.fun
## Everything with a sheet on it that is there now: sign -> nodes.
func hung() -> Dictionary:
	var out := {}; for g: Node in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var id: String = g.get_meta("sign", g.get_meta("face", "")); if id != "": if not out.has(id): out[id] = []
		if id != "": out[id].append(g)
	return out
## Whoever stands sawn out of plywood in front of a sheet.
func beside(g: Node3D) -> MeshInstance3D:
	for n: Node in g.get_parent().get_children(): if n is MeshInstance3D and n.has_meta("friends") and n != g and (n as Node3D).position.is_equal_approx(g.position): return n
	return null
## Every house of the city as it is built: number -> what it is.
func houses() -> Dictionary:
	var out := {}; var turns := {}; for b: Dictionary in MuseCityPlan.plots(): for q: Dictionary in MuseCityPlan.houses(b, turns).houses: q.at = Transform3D(Basis(Vector3.UP, b.yaw), b.at) * (q.fronts[0].at as Transform3D); out[int(q.id)] = q
	return out
func inked(g: MeshInstance3D) -> String: var m := (g.get_surface_override_material(0) if g.get_surface_override_material(0) else g.mesh.surface_get_material(0)) as ShaderMaterial; return m.shader.resource_path.get_file() if m else ""


## ---- along the road
func test_boards_road() -> void:
	var all := hung(); var sides := []; for q: Dictionary in Data.read("drive/boards").boards: sides.append(q.front); if q.back: sides.append(q.back)
	var own := []; var ads := sides.filter(func(id: String) -> bool: return id != "board_creator")
	ok(sides.count("board_creator") == 1, "the creator has one board"); ok(ads.size() == sides.size() - 1 and ads.all(func(id: String) -> bool: return Signs.ALL[id].has("ad")), "and all the others belong to the friends")
	for id: String in ads:
		var f := FriendAds.facts(id); var g: MeshInstance3D = all.get(id, [null])[0]; if not ok(g != null, id + " is there"): continue
		var who := beside(g); ok(who != null and who.get_meta("friends") == f.friends and f.friends.size() > 0, "%s: %s in front of it" % [id, f.friends]); ok(inked(g) == "friend_board.gdshader", id + " is printed"); ok(who == null or inked(who) == "friend_board.gdshader", "and they are painted"); if f.friends.size() == 1 and not own.has(f.friends[0]): own.append(f.friends[0])
		ok(who == null or who.mesh.get_surface_count() >= f.friends.size() + 1, "with wood behind them")
	ok(SIX.all(func(q: String) -> bool: return own.has(q)), "each of the six has a board there"); ok(Array(FriendAds.facts("board_all").friends).size() == 6, "and there is one with all of them")
	# nothing is left of what hung there before
	for id: String in GONE: ok(not Signs.ALL.has(id) and not all.has(id), id + " is gone"); ok(not ResourceLoader.exists("res://assets/signs/%s.webp" % id) and not FileAccess.file_exists("res://assets/signs/%s.webp" % id), "and its paper as well")
	# and he goes on watching
	for f: String in CREATOR: if FileAccess.file_exists("res://assets/signs/" + f): ok(FileAccess.get_md5("res://assets/signs/" + f) == CREATOR[f], f + " is as it was")		# an exported game has only the finished picture
	var c: MeshInstance3D = all.get("board_creator", [null])[0]; if ok(c != null and all.board_creator.size() == 1, "he is there"): ok(c.global_position.distance_to(Vector3(28.6, 9.5, -302.0)) < 0.2 and beside(c) == null and inked(c) != "friend_board.gdshader", "in his old place, and nobody stands in front of him")
	note("%d boards, %d sides, %s" % [Data.read("drive/boards").boards.size(), sides.size(), ads])


## ---- on the roofs
func test_boards_roofs() -> void:
	var sets: Dictionary = Data.read("city_dress/things").sets; var a: Array = sets.get("billboard", []); ok(a.size() == 90 and sets.keys().filter(func(q: String) -> bool: return q.begins_with("billboard_")) == ["billboard_trestle"], "eighteen, and none of the old kinds")
	var b: Array = sets.get("billboard_trestle", []); var old_ := a.duplicate(); old_[HIGH * 5 + 1] -= 1.9; ok(b.size() == 5 and range(5).all(func(i: int) -> bool: return absf(float(b[i]) - float(old_[HIGH * 5 + i])) < 0.006), "one stands on a trestle, because the gable of its house was in front of it")
	var where := "|".join(old_.map(func(v: float) -> String: return str(roundi(v * 100.0)))).md5_text(); ok(where == PLACES, "each where it was: %s" % where); for old: String in ["nibble", "two", "cheese", "sparkle", "fry"]: ok(not ResourceLoader.exists("res://assets/city_dress/pieces/billboard_%s.res" % old), "billboard_%s is gone" % old)
	var roofs: Array[Node] = main.find_children("Roof_*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("holds")); ok(roofs.size() == 18, "%d of them carry something" % roofs.size()); var many := {}; var near := INF
	for n: Node3D in roofs:
		var g: MeshInstance3D = null; for q: Node in n.get_children(): if q.has_meta("sign"): g = q
		if not ok(g != null, "%s has paper on it" % n.name): continue
		var id: String = g.get_meta("sign"); var who := beside(g); var f := FriendAds.facts(id); ok(who != null and who.get_meta("friends") == f.friends and f.friends.size() == 1, "%s: %s" % [n.name, f.friends]); many[f.friends[0]] = int(many.get(f.friends[0], 0)) + 1; n.set_meta("who", f.friends[0])
		ok(n.find_children("*", "Light3D", true, false).is_empty(), "%s shines by itself" % n.name)
		var i := int(String(n.name).trim_prefix("Roof_")); ok(n.global_position.distance_to(Vector3(a[i * 5], a[i * 5 + 1], a[i * 5 + 2])) < 0.05, "%s stands on its steel" % n.name)
	for n: Node3D in roofs: for m: Node3D in roofs: if n != m and n.get_meta("who", "") == m.get_meta("who", ""): near = minf(near, n.global_position.distance_to(m.global_position))
	ok(SIX.all(func(q: String) -> bool: return many.get(q, 0) == 3), "three for each: %s" % many); ok(near > 60.0, "never the same two side by side"); note("%s, the nearest two of the same %.0f m apart" % [many, near])


## ---- what is printed on them
func test_boards_papers() -> void:
	var least := { "board": 190.0, "roof": 310.0, "shop": 380.0, "hang": 900.0, "poster": 1400.0 }; var n := 0
	for id: String in FriendAds.sheets():
		var f := FriendAds.facts(id); var kind := id.get_slice("_", 0); n += 1
		for p: String in [id + ".webp", id + "_n.webp"]:
			var t := load(FriendAds.AT + p) as Texture2D; var im := t.get_image() if t else null; if not ok(im != null, p + " is there"): continue
			var dots := im.get_width() / float(f.size[0]); ok(im.has_mipmaps() and im.get_mipmap_count() >= 6, p + " has small copies for the distance"); ok(dots >= float(least[kind]) * (0.5 if p.ends_with("_n.webp") else 1.0), "%s: %.0f dots to the metre" % [p, dots]); ok(absf(dots / (im.get_height() / float(f.size[1])) - 1.0) < 0.02, p + " is not squeezed")
		for l: Array in f.lines: ok(l[0] > 0.0 and l[1] > 0.0 and l[0] + l[2] < f.size[0] and l[1] + l[3] < f.size[1], "%s: a line hangs over its edge" % id)
	for q: String in SIX:
		var im := (load(FriendAds.AT + "cut_%s.webp" % q) as Texture2D).get_image(); ok(im.has_mipmaps() and im.get_width() >= 800, "%s is sharp: %d" % [q, im.get_width()]); ok((load(FriendAds.AT + "badge_%s.webp" % q) as Texture2D).get_width() == 256, q + " has a badge")
	for s: String in ["friend_board", "plywood"]: var code := FileAccess.get_file_as_string("res://shaders/%s.gdshader" % s); ok(not code.contains("TIME") and (s != "friend_board" or code.contains("lights_on")), s + ": the light comes with the lamps of the city and does not flicker")
	if ResourceLoader.exists("res://tools/paint_signs.gd"): var marks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/signs_painted.json")); ok(marks.get("friends", "") == load("res://tools/paint_signs.gd").friends(), "everything that carries a name is painted from data/friends/friends.json as it is now (tools/paint_signs.gd, -- --only friends)")		# an exported game has no tools in it
	note("%d sheets" % n)


## ---- where to find them
func test_boards_address() -> void:
	var street := {}; for p: Dictionary in Data.read("city_dress/plan").plots: for q: Dictionary in p.houses: street[int(q.id)] = q.street
	var who := FriendRoster.all(); var out := {}; var built := houses()
	for id: String in SIX:
		var house: int = who[id].house; var r := fun().shops.shop(who[id].trade); var h: Dictionary = built.get(house, {})
		if not ok(r != null and not h.is_empty(), "%s keeps a shop in house %d" % [id, house]): continue
		ok(h.inside == "in_" + String(who[id].trade), "%s: %s in there" % [id, h.inside]); out[id] = street[house]
		for s: String in FriendAds.sheets():
			var f := FriendAds.facts(s); if f.campaign == id or f.campaign == "home" and id == "otto": ok(f.street == street[house], "%s says %s, and the house stands in %s" % [s, f.street, street[house]]); ok(f.names == [who[id].sign], "%s says %s" % [s, f.names])
	ok(FriendAds.facts("board_all").names.size() == 6 and FriendAds.facts("board_all").names.all(func(q: String) -> bool: return SIX.any(func(id: String) -> bool: return who[id].sign == q)), "all six by name"); note(str(out))
	for id: String in SIX: var same := built.values().filter(func(q: Dictionary) -> bool: return MuseNames.title(q.sign) == who[id].shop).map(func(q: Dictionary) -> int: return q.id); ok(same == [int(who[id].house)], "whoever looks for %s finds one, not %s" % [who[id].shop, same])


## ---- at their shops
func test_boards_fronts() -> void:
	var who := FriendRoster.all(); var built := houses(); var all: Array[Node] = main.find_children("Front*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("friend")); ok(all.size() == 6, "six fronts: %d" % all.size())
	var painted := built.values().filter(func(q: Dictionary) -> bool: return q.ground == "friend"); ok(painted.size() == 6, "and no other shop dresses up as one of theirs: %d" % painted.size())
	for n: Node3D in all:
		var id: String = n.get_meta("friend"); var h: Dictionary = built[int(who[id].house)]; var r := fun().shops.shop(who[id].trade); var c := FriendAds.fronts()[id] as Dictionary; var at_ := n.global_transform
		ok(at_.origin.distance_to(r.global_position) < 0.02 and Vector2(at_.origin.x - h.at.origin.x, at_.origin.z - h.at.origin.z).length() < 0.1, "%s: at their own house" % id); ok((h.wood as Color).is_equal_approx(Color(String(c.wood))) and (h.cloth as Color).is_equal_approx(Color(String(c.cloth))), "%s: in their own colours" % id)
		var floor_ := at_.origin.y; var b: MeshInstance3D = null; for q: Node in n.get_children(): if q.has_meta("sign"): b = q
		if ok(b != null and b.get_meta("sign") == "shop_" + id, "%s: the sign over the door" % id): var s := Signs.size("shop_" + id); ok(b.global_position.y - s.y * 0.5 - floor_ > 3.3, "over the awning"); ok(s.x < r.wide - 0.8, "and no wider than the shop"); var f := beside(b); ok(f != null and f.get_meta("friends") == [id], "and who looks over it"); ok((b.global_basis.z).dot(at_.basis.z) > 0.99, "to the street")
		var faces: Array[Node] = n.find_children("*", "MeshInstance3D", true, false).filter(func(q: Node) -> bool: return q.has_meta("face")); var round_ := faces.filter(func(q: Node) -> bool: return q.get_meta("face") == "hang_" + id); var bills := faces.filter(func(q: Node) -> bool: return q.get_meta("face") == "poster_" + id)
		ok(round_.size() == 2 and absf((round_[0] as Node3D).global_basis.z.dot((round_[1] as Node3D).global_basis.z) + 1.0) < 0.001 and absf((round_[0] as Node3D).global_basis.z.dot(at_.basis.z)) < 0.001, "%s: a round sign that looks both ways along the street" % id); for q: MeshInstance3D in round_: ok(q.global_position.y - 0.46 - floor_ > 2.6, "nobody bumps their head: %.2f m" % (q.global_position.y - 0.46 - floor_))
		ok(bills.size() == 2, "%s: a poster on each pillar" % id); for q: MeshInstance3D in bills: var p := at_.affine_inverse() * q.global_position; ok(absf(p.y - 1.65) < 0.25 and p.z < 0.25 and absf(absf(p.x) - r.wide * 0.5 + 0.2) < 0.03, "at the height of the eyes")
		# whoever walks in or past hits nothing of it
		var space := main.world.get_world_3d().direct_space_state; for x: float in [-1.6, 0.0, 1.6]: var way := PhysicsRayQueryParameters3D.create(at_ * Vector3(x, 1.9, 2.4), at_ * Vector3(x, 1.9, 0.3), 1); ok(space.intersect_ray(way).is_empty(), "%s: the way in is free" % id)



## ---- and the one that is no longer beside the road
## The travel poster of the Unplace was a hint to the door in the woods. It is still there for whoever looks into the alley beside GAME ON.
func test_boards_holiday() -> void:
	var g := main.find_child("Holiday", true, false) as MeshInstance3D; if not ok(g != null, "the poster of the Unplace is still somewhere"): return
	var f := FriendAds.facts("poster_unplace"); var shop := fun().shops.shop("games").global_transform; var p := shop.affine_inverse() * g.global_position; ok(f.friends.is_empty() and f.names.is_empty() and f.size[0] < 0.6, "it is small, and nobody's"); ok(p.x > 3.4 and p.x < 3.7 and p.z < -0.5 and p.z > -3.0, "round the corner from GAME ON: %s" % p.snappedf(0.01)); ok(p.y > 1.2 and p.y < 1.8, "as high as eyes are")
	var hit := main.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g.global_transform * Vector3(0, 0, 1.0), g.global_transform * Vector3(0, 0, -0.3), 1)); ok(not hit.is_empty() and (hit.position as Vector3).distance_to(g.global_position) < 0.02, "it sticks to the wall"); ok(not g.global_transform.basis.x.is_zero_approx() and g.global_basis.z.dot(shop.basis.x) > 0.99, "and looks into the alley")
	ok(g.mesh.get_aabb().size.z > 0.03, "and has come loose here and there")


## ---- from the wheel
## Where the eyes of the game are when somebody drives there, and which way they look.
func eyes(d: float, way: float) -> Transform3D:
	var t := Wayside.beside(maxf(d, 0.0), way, 3.0); if d < 0.0: t.origin += t.basis.z * -d		# still in the old town, but already in line with the road
	return Transform3D(t.basis * Basis(Vector3.RIGHT, -0.15), t.origin + t.basis.z * 7.6 + Vector3.UP * 2.7)
## At 14 metres a second somebody who looks up has two seconds for each of them: so far nothing stands in front of it, it is on the picture, it faces them, and its name is at least as high as a letter in a book.
func test_boards_seen() -> void:
	for n: Node in [main.crowd, main.muse_city.people]: if n: n.process_mode = Node.PROCESS_MODE_DISABLED
	var space := main.world.get_world_3d().direct_space_state; var cars: Array[RID] = []; for q: Node in get_tree().root.find_children("*", "CharacterBody3D", true, false) + get_tree().root.find_children("*", "RigidBody3D", true, false): cars.append((q as CollisionObject3D).get_rid())
	for q: Dictionary in Data.read("drive/boards").boards:
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(q.turn)), Vector3(q.at[0], q.at[1], q.at[2])); var sides := [[q.front, t]]; if q.back: sides.append([q.back, t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -1.24))])
		for s: Array in sides:
			var at_: Transform3D = s[1]; var best := 0.0; var from := 0.0; var to := 0.0; var told := ""
			for way: float in [1.0, -1.0]:
				var run := 0.0; for i in 280:
					var d := -40.0 + i * 2.0 if way > 0.0 else 510.0 - i * 2.0; var e := eyes(d, way); var v := at_.origin - e.origin; var l := v.length(); var p := e.affine_inverse() * at_.origin
					var good := p.z < 0.0 and l < 95.0 and absf(p.x / p.z) < 1.02 and p.y / -p.z < 0.60 and at_.basis.z.dot(-v) / l > 0.42; var free := 0
					if good:
						for x: float in [-5.0, -3.0, -1.0, 1.0, 3.0, 5.0]: for y: float in [-1.5, 0.0, 1.5]:
							var ray := PhysicsRayQueryParameters3D.create(e.origin, at_ * Vector3(x, y, 0.35), 1, cars); if space.intersect_ray(ray).is_empty(): free += 1
						good = free >= 16
					run = run + 2.0 if good else 0.0; if run > best: best = run; to = l; from = (at_.origin - eyes(d - (run - 2.0) * way, way).origin).length(); told = "%s, metre %.0f to %.0f" % ["there" if way > 0.0 else "back", d - (run - 2.0) * way, d]
			note("%s: %.0f m of road, %.0f to %.0f m away (%s);" % [s[0], best, from, to, told]); ok(best >= 28.0, "%s: two seconds to read it" % s[0])
