extends "res://tests/v26/pictures.gd"
## The advertisements of the six friends, for whoever wants to look at them: from the wheel as one drives past, from right in front, from behind, on the roofs, and at their shops.
##   Godot --windowed --resolution 1600x900 --path . res://tests/v26/boards_pictures.tscn -- --test-save --into /somewhere/ --only wheel,near,behind,roofs,roofnear,fronts [--hours day,night] [--at otto,dax]


func which() -> PackedStringArray: var a := OS.get_cmdline_user_args(); return a[a.find("--at") + 1].split(",") if a.has("--at") else PackedStringArray()
## Every painted side of every board: name, sheet, where its paper is.
func sides() -> Array:
	var r := []; for q: Dictionary in Data.read("drive/boards").boards:
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(q.turn)), Vector3(q.at[0], q.at[1], q.at[2])); r.append([q.front.trim_prefix("board_"), q.front, t]); if q.back: r.append([q.back.trim_prefix("board_"), q.back, t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -1.24))])
	return r.filter(func(s: Array) -> bool: return which().is_empty() or which().has(s[0]))


## At the wheel, with the game's own camera: as far away as one begins to read, and close.
func pic_wheel() -> void:
	for t: String in hours():
		hour(t); await calm(); await line_up([], [])
		for s: Array in sides():
			var at_: Transform3D = s[2]; for far: float in [62.0, 36.0]:
				var best := INF; var d := 0.0; var way := 1.0
				for w: float in [1.0, -1.0]:
					for i in range(5, 500, 2):
						var p := Wayside.beside(i, w, 3.0); var v := at_.origin - p.origin; var l := v.length(); if (-p.basis.z).dot(v) / l < 0.80 or at_.basis.z.dot(-v) / l < 0.35: continue
						if absf(l - far) < best: best = absf(l - far); d = i; way = w
				if best > 20.0: print("  nobody passes ", s[0]); continue
				await driving(d, way, clampf((d if way > 0.0 else 497.0 - d) / 14.0, 1.0, 3.0)); await snap("wheel_%s_%02d_%s" % [s[0], int(far), t], Vector3.INF, Vector3.ZERO, 65.0, 6)
	await clear()


## Where the road begins: the first thing one sees of it all.
func pic_start() -> void:
	await clear(); var p := Wayside.beside(0.0, 1.0, 3.0); h.put(p.origin); h.puppet = { "move": Vector3.ZERO }; for t: String in hours(): hour(t); await snap("start_%s" % t, p * Vector3(0, 2.7, 7.6), p * Vector3(0, 1.2, -2.4), 65.0, 60)


func pic_near() -> void:
	await clear()
	for s: Array in sides():
		var t_: Transform3D = s[2]; for t: String in hours(): hour(t); await snap("near_%s_%s" % [s[0], t], t_ * Vector3(-2.2, -1.6, 9.5), t_ * Vector3(0, 0.35, 0), 62.0, 20)


func pic_behind() -> void:
	await clear(); hour("day")
	for s: Array in sides(): var t_: Transform3D = s[2]; await snap("behind_%s" % s[0], t_ * Vector3(5.0, 3.6, -7.0), t_ * Vector3(0, 2.4, 0), 58.0, 20); await snap("edge_%s" % s[0], t_ * Vector3(-7.4, 2.2, 3.0), t_ * Vector3(-1.0, 1.8, 0), 40.0, 20)


## Where they stand: from high above, and from far to the side.
func pic_place() -> void:
	await clear(); hour("day")
	for s: Array in sides(): var t_: Transform3D = s[2]; var flat_ := Vector3(t_.origin.x, 0, t_.origin.z); await snap("place_%s_up" % s[0], flat_ + Vector3(0.1, 90, 26), flat_ + Vector3(0, 0, 4), 62.0, 30); await snap("place_%s_side" % s[0], t_ * Vector3(-34.0, 6.0, 30.0), t_ * Vector3(0, -2.0, 0), 58.0, 20)


## Each of the six on a roof, from close by: from the air, a little below the board.
func pic_up() -> void:
	await clear(); var a: Array = Data.read("city_dress/things").sets.billboard
	for id: String in SIX:
		if not which().is_empty() and not which().has(id): continue
		var i := FriendAds.ROOFS.find(id); var t_ := Transform3D(Basis(Vector3.UP, a[i * 5 + 3]), Vector3(a[i * 5], a[i * 5 + 1], a[i * 5 + 2])); h.put(t_ * Vector3(0, -2.0, 24.0)); h.puppet = { "move": Vector3.ZERO }; h.visible = false
		for t: String in hours(): hour(t); await snap("up_%s_%s" % [id, t], t_ * Vector3(-1.6, 1.9, 8.2), t_ * Vector3(0, 3.0, 0), 56.0, 30)
		h.visible = true


## All eighteen on the roofs, from in front, from as far away as somebody in a helicopter: does anything of the house stand before one of them?
func pic_all18() -> void:
	await clear(); hour("day"); var a: Array = Data.read("city_dress/things").sets.billboard; h.visible = false; var some := which()
	for i in a.size() / 5:
		if not some.is_empty() and not some.has(str(i)): continue
		var t_ := Transform3D(Basis(Vector3.UP, a[i * 5 + 3]), Vector3(a[i * 5], a[i * 5 + 1], a[i * 5 + 2])); h.put(t_ * Vector3(0, -2.0, 24.0)); h.puppet = { "move": Vector3.ZERO }; await snap("all_%02d_%s" % [i, FriendAds.ROOFS[i]], t_ * Vector3(-3.0, 2.2, 13.0), t_ * Vector3(0, 2.6, 0), 50.0, 40)
		if not some.is_empty(): await snap("all_%02d_%s_back" % [i, FriendAds.ROOFS[i]], t_ * Vector3(-5.4, -0.3, -4.2), t_ * Vector3(0.2, -0.7, -0.6), 60.0, 20); await snap("all_%02d_%s_side" % [i, FriendAds.ROOFS[i]], t_ * Vector3(5.6, -0.5, -3.4), t_ * Vector3(0.6, -0.9, -0.7), 60.0, 20)
	h.visible = true


## The six shops: from across the street, from the pavement on both sides, and what hangs there from close by.
func pic_fronts() -> void:
	await clear(); var all: Array[Node] = main.find_children("Front*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("friend")); main.muse_city.fun.get_parent().process_mode = Node.PROCESS_MODE_INHERIT		# (whoever has driven before has sent the city to sleep, and then nobody opens the shops)
	for n: Node3D in all:
		var id: String = n.get_meta("friend"); if not which().is_empty() and not which().has(id): continue
		var t_ := n.global_transform; h.put(t_ * Vector3(2.0, 0.1, 7.0)); h.puppet = { "move": Vector3.ZERO }; h.visible = false; var x: float = (n.get_node("Round") as Node3D).position.x
		var r := (main.muse_city.fun as NibbleFun).shops.shop(FriendRoster.all()[id].trade); var since := Time.get_ticks_msec(); await until(func() -> bool: return r.look != null, 3000); print("  %s: the room is %s after %.1f s" % [id, "there" if r.look else "NOT THERE", (Time.get_ticks_msec() - since) * 0.001])
		for t: String in hours():
			hour(t); var ray := main.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(t_ * Vector3(0.4, 1.65, 1.6), t_ * Vector3(0.4, 1.65, 9.4), 1)); var back := 8.4 if ray.is_empty() else clampf((t_.affine_inverse() * (ray.position as Vector3)).z - 0.7, 3.0, 8.4)		# some lanes are narrow
			await snap("front_%s_%s" % [id, t], t_ * Vector3(0.4, 1.65, back), t_ * Vector3(0.0, 3.0, 0), 62.0 if back > 7.0 else 82.0, 60); await snap("side_%s_%s" % [id, t], t_ * Vector3(-x - 1.6, 1.65, 4.6), t_ * Vector3(0.9, 3.9, 0.3), 62.0, 12); await snap("sideb_%s_%s" % [id, t], t_ * Vector3(x + 2.6, 1.65, 4.2), t_ * Vector3(0.6, 4.0, 0.3), 62.0, 12)
			await snap("round_%s_%s" % [id, t], t_ * Vector3(x - 1.9, 4.3, 2.3), t_ * Vector3(x, 4.95, 0.7), 50.0, 6); await snap("poster_%s_%s" % [id, t], t_ * Vector3(-x + 0.5, 1.65, 1.5), t_ * Vector3(-x, 1.66, 0.15), 46.0, 6)
		h.visible = true


## The one that is hidden: from the street, from the mouth of the alley, and as if to read it. It also says where the wall is.
func pic_holiday() -> void:
	await clear(); var g: Node3D = main.find_child("Holiday", true, false); var t_ := g.global_transform; var n: Node3D = main.find_child("FrontDax", true, false); h.put(n.global_transform * Vector3(0.0, 0.1, 7.0)); h.puppet = { "move": Vector3.ZERO }; h.visible = false
	var hit := main.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(t_ * Vector3(0, 0, 1.2), t_ * Vector3(0, 0, -0.6), 1)); print("  the wall is %.3f m behind the paper" % (-(t_.affine_inverse() * (hit.position as Vector3)).z if hit else -9.0))
	for t: String in hours():
		hour(t); await snap("holiday_%s_street" % t, n.global_transform * Vector3(5.6, 1.65, 6.4), n.global_transform * Vector3(4.6, 1.7, -3.0), 50.0, 60); await snap("holiday_%s_mouth" % t, n.global_transform * Vector3(4.9, 1.65, 1.6), t_.origin, 58.0, 12); await snap("holiday_%s_near" % t, t_ * Vector3(0.25, 0.05, 0.95), t_.origin, 50.0, 6)
	h.visible = true
