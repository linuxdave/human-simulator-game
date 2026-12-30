extends "res://tests/v25/drive_pictures.gd"
## The same places in V25 and in V26, from exactly the same spots, for whoever wants to compare. It runs in both of them (in a checkout of V25 with this file and its scene copied into it), once each, with a window:
##   Godot --windowed --resolution 1600x900 --path . res://tests/v26/pictures.tscn -- --test-save --into /somewhere/ --only roads,roofs,shops,visits [--hours day,night] [--six dax,otto]
const ROOFS := { "cheese": [-546.06, 14.44, -333.51, 0.148], "cheese_2": [-657.91, 24.49, -438.23, 2.738], "fry": [-405.74, 21.14, -473.68, 3.068], "fry_2": [-309.63, 11.04, -437.74, 1.578], "nibble": [-328.31, 11.09, -527.09, 1.885], "nibble_2": [-632.41, 17.79, -591.15, 1.417], "sparkle": [-429.99, 17.79, -681.26, 1.87], "sparkle_2": [-599.13, 22.74, -479.92, 3.122], "two": [-662.89, 21.34, -507.53, -1.395], "two_2": [-723.57, 17.79, -385.48, -1.854] }
const SIX := { "otto": "sweets", "ciaran": "hats", "dax": "games", "roland": "barber", "turtle": "bakery", "ottobot": "robots" }


func hours() -> PackedStringArray: var a := OS.get_cmdline_user_args(); return a[a.find("--hours") + 1].split(",") if a.has("--hours") else PackedStringArray(["day", "night"])


## The boards along the drive as a driver sees them, and each of them from close by.
func pic_roads() -> void:
	for t: String in hours():
		hour(t); await calm(); await line_up([], []); for d: int in [62, 205, 262, 300, 400, 440]: await driving(d, 1.0); await snap("road_%03d_%s" % [d, t], Vector3.INF, Vector3.ZERO, 65.0, 6)
	await clear()


## Those on the roofs, from wherever in the street one sees them best.
func pic_roofs() -> void:
	await clear(); var space := main.get_world_3d().direct_space_state
	for id: String in ROOFS:
		var r: Array = ROOFS[id]; var at_ := Vector3(r[0], r[1], r[2]); var best := Vector3.INF; var score := INF
		for i in range(-13, 14):
			for far in range(14, 80, 4):
				var way := Vector3(sin(r[3] + i * 0.1), 0, cos(r[3] + i * 0.1)); var p := at_ + way * far; p.y = MuseCityConfig.DECK_Y + 1.7
				if MuseCityConfig.wall(p) > -0.2 or MuseCityConfig.shore(p) < 0.0: continue
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(p, at_ + way * 1.2 + Vector3.UP * 1.5, 1)).is_empty(): continue
				var s := absf(far - 40.0) + absf(i) * 2.0; if s < score: score = s; best = p
		if best == Vector3.INF: print("  nowhere to see ", id); continue
		h.put(best - Vector3.UP * 1.4); h.puppet = { "move": Vector3.ZERO }; h.visible = false
		for t: String in hours(): hour(t); await snap("roof_%s_%s" % [id, t], best, at_, 44.0, 24)
		h.visible = true


## The six shops of Otto's friends: the front from across the pavement, and the room from its door.
func pic_shops() -> void:
	await clear(); var rooms := {}; for r: NibbleShops.Room in main.muse_city.fun.shops.rooms: rooms[r.trade] = r
	var a := OS.get_cmdline_user_args(); var six: Array = Array(a[a.find("--six") + 1].split(",")) if a.has("--six") else SIX.keys()
	for id: String in six:
		var r: NibbleShops.Room = rooms[SIX[id]]; var q := func(x: float, y: float, z: float) -> Vector3: return r.global_transform * Vector3(x, y, z)
		h.visible = false; h.put(q.call(0.0, 0.1, 2.6), r.global_rotation.y); h.puppet = { "move": Vector3.ZERO }; await until(func() -> bool: return r.look != null, 900); await ticks(60)
		var back := 9.5; while back > 4.0 and (MuseCityConfig.wall(q.call(2.6, 1.9, back)) > 0.2 or not main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q.call(0.4, 1.9, 1.4), q.call(2.6, 1.9, back + 0.4), 1)).is_empty()): back -= 0.5
		for t: String in hours(): hour(t); await snap("shop_%s_front_%s" % [id, t], q.call(2.6, 1.9, back), q.call(0.0, 2.3, 0.0), 58.0 + (9.5 - back) * 5.0, 24); await snap("shop_%s_room_%s" % [id, t], q.call(0.35, 1.62, 1.0), q.call(-0.1, 0.95, -r.deep), 74.0, 16)
		h.visible = true


## Two of them are in the old town.
func pic_visits() -> void:
	await clear(); for q: Array in [["seafront", Vector3(39.8, 0, 14.4)], ["mooring", Vector3(559.0, 0, 18.0)]]:
		var p: Vector3 = q[1]; h.put(main._floor(p.x + 2.6, p.z + 2.6) + Vector3.UP * 0.1); h.puppet = { "move": Vector3.ZERO }; await ticks(120); var f := main._floor(p.x, p.z)
		h.visible = false; for t: String in hours(): hour(t); await snap("visit_%s_%s" % [q[0], t], f + Vector3(1.5, 1.5, 1.7), f + Vector3(0, 0.75, 0), 55.0, 24)
		h.visible = true
