extends "res://tests/city_v24/base.gd"
## A helicopter comes down on every pad of New Nibbling with two people aboard, and from each pad one gets home without it: by the lift of that roof, over its edge where no lift goes (a fall hurts nobody here), over the gangway of that jetty, or straight down the street. "--part 2/3": every third pad from the second on.
func _init() -> void: tag = "CITY_PADS"
func every() -> String: return "all"


func _lift_near(at: Vector3) -> MuseElevator:
	var best: MuseElevator = null; for e: MuseElevator in main.muse_city.gen.elevators: if absf(e._top.y - at.y) < 6.0 and Town.flat(e._top).distance_to(Town.flat(at)) < 40.0 and (best == null or Town.flat(e._top).distance_to(Town.flat(at)) < Town.flat(best._top).distance_to(Town.flat(at))): best = e
	return best
## Over the edge of the roof, on the side of the street first. Where they are when they have come to rest, or a word about why not.
func _jump(h: Human, at: Vector3) -> String:
	MuseCrowd.lay_ways(); var n := MuseCrowd.nearest(at, 80.0); var out: Vector3 = (MuseCrowd.ways[n[0]].at(n[1]) - at) if not n.is_empty() else Vector3.RIGHT; out.y = 0.0; out = out.normalized(); var began := h.global_position.y
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
		for k in 900:
			h.puppet = {"move": out.rotated(Vector3.UP, turn), "run": 1}.merged({"jump": 2 if k % 100 == 0 else 1} if k % 100 < 25 and k > 60 else {}); await get_tree().physics_frame
			if h.global_position.y < began - 6.0: still(h); await until(func() -> bool: return h.is_on_floor() and h.state == Human.WALK, 2400); await ticks(60); return "" if h.global_position.y < 6.0 and dry(h) and MuseCityConfig.wall(h.global_position) < 0.4 else "jumps down and ends at %s, %.1f m behind the fronts" % [Town.round_(h.global_position), MuseCityConfig.wall(h.global_position)]
	still(h); return "cannot get over the edge, at %s" % Town.round_(h.global_position)


func part_all() -> void:
	var gen := main.muse_city.gen; var p := main.human; var heli: MuseHelicopter = main.muse_city.helis[1]; main.duo.start(); await ticks(10); var g := main.duo.guest; still(g)
	for i in gen.helipads.size():
		if not mine_(i): continue
		var pad: Dictionary = gen.helipads[i]; var at: Vector3 = pad.pos; var wrong := []; for own: MuseHelicopter in main.muse_city.helis: if own.global_position.distance_to(at) < 9.5: heli = own		# the one that stands there: up with it and down again. Two of them on one pad would stand in one another
		var in_ := await aboard(p, heli); var with_ := await aboard(g, heli, 1.0)
		if not in_ or not with_: check(false, "both get in to fly to %s" % pad.name, [offer(p), offer(g), Town.round_(heli.global_position)]); continue
		var began := Engine.get_physics_frames(); var there := await over_there(p, heli, at); var secs := (Engine.get_physics_frames() - began) / 120.0; await ticks(60)
		if not there or heli._landed_pad_name != "Helipad_" + String(pad.name): wrong.append("landed %s on '%s', %.1f m from the middle at %s" % [there, heli._landed_pad_name, Town.flat(heli.global_position).distance_to(Town.flat(at)), Town.round_(heli.global_position)])
		press(g); press(p); await ticks(90); var home := ""; var lift := _lift_near(at) if at.y > 8.0 else null
		for h: Human in [p, g]:
			if h.helicopter != null or not h.is_on_floor() or absf(h.global_position.y - at.y) > 1.0: wrong.append("P%d is not on firm ground beside it: %s" % [h.player + 1, Town.round_(h.global_position)]); continue
			if lift:
				var a := await go(h, lift._roof_exit, 0.6); var words := offer(h); home = "the lift down is %.0f m away" % Town.flat(lift._roof_exit).distance_to(Town.flat(at)); if a > 3.0 or not words.to_lower().contains("lift"): wrong.append("P%d does not get to the lift: %.1f m short at %s, the button says '%s'" % [h.player + 1, a, Town.round_(h.global_position), words])
			elif at.y > 8.0:
				home = "over the edge, no lift goes up there"; var r := await _jump(h, at)
				if r != "": wrong.append("P%d %s" % [h.player + 1, r])
			else:
				var jetty: Array = Town.plan().piers.filter(func(q: Dictionary) -> bool: return Vector2(q.at[0], q.at[1]).distance_to(Town.flat(at)) < 4.0); var to := at + Vector3(0, 0, 14.0); home = "down the street"
				if not jetty.is_empty(): var f := Vector3(jetty[0].from[0], 0, jetty[0].from[1]); var over := (f - Vector3(at.x, 0, at.z)).normalized(); to = f + over * 4.0; home = "over the gangway"; await go(h, f - over * 2.0)
				var a := INF
				for k in (1 if not jetty.is_empty() else 4):		# in the old town it stands between walls and a canal
					if jetty.is_empty(): to = at + Vector3(0, 0, 9.0).rotated(Vector3.UP, k * PI * 0.5)
					a = await go(h, to); if a <= 0.8 and dry(h): break
				if a > 0.8 or not dry(h): wrong.append("P%d does not get off the pad on foot: %.1f m short of %s at %s" % [h.player + 1, a, Town.round_(to), Town.round_(h.global_position)])
		check(wrong.is_empty(), "flown to %s at %s in %.0f s, both out, and home from there: %s" % [pad.name, Town.round_(at), secs, home], wrong)
	main.duo.stop()
