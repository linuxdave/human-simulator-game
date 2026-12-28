extends "res://tests/city_v24/base.gd"
## The three missions of the city played from the board to the reward: the landings and the letters with a real helicopter, the stars of the hunt by lift and on foot (or by air, where no lift goes). Both players, one after the other.
func _init() -> void: tag = "CITY_MISSIONS"
func every() -> String: return "school,mail,hunt"


## At the board on the plaza: press, and the first target is there.
func _begin(h: Human, id: String) -> bool:
	var b := notice(id); await place(h, b.global_position + Vector3(0, 0.3, 1.6)); press(h); await ticks(6); return main.muse_city.missions.active_mission.get(h.player, "") == id
func _fly_all(id: String, wearable: String, saved: String, h: Human) -> void:
	var ms := main.muse_city.missions; var heli: MuseHelicopter = main.muse_city.helis[2]; var need: int = ms.NEED[id]; var had := Save.has(wearable); check(await _begin(h, id), "P%d starts '%s' at the board" % [h.player + 1, id], ms.current_target.get(h.player, {})); var stops := []; var bad_ := []
	if not await aboard(h, heli): check(false, "and gets into a helicopter", offer(h)); return
	for i in need:
		if not ms.current_target.has(h.player): bad_.append("no target at %d" % i); break
		var t: Dictionary = ms.current_target[h.player]; stops.append(String(t.label)); if ms.done_so_far(h.player, id) != i: bad_.append("%d done instead of %d" % [ms.done_so_far(h.player, id), i])
		if not await over_there(h, heli, t.pos): bad_.append("not landed at %s but at %s" % [t.label, Town.round_(heli.global_position)]); break
		await ticks(20)
	check(bad_.is_empty() and not ms.current_target.has(h.player) and Save.has(wearable) and Save.state.missions.get(saved, {}).get("done", false), "P%d flies to all %d and has what one gets for it%s" % [h.player + 1, need, " already" if had else ""], bad_ if bad_ else stops); press(h); await ticks(60)
func part_school() -> void: await _fly_all("landing_school", "hat_city_rotor", "city_landing", main.human)
func part_mail() -> void: main.duo.start(); await ticks(10); await _fly_all("air_mail", "top_city_mail", "city_mail", main.duo.guest); main.duo.stop()


func part_hunt() -> void:
	var gen := main.muse_city.gen; var ms := main.muse_city.missions; var p := main.human; check(await _begin(p, "scavenger"), "P1 starts the hunt at the board", ms.current_target.get(0, {})); var ways := []; var bad_ := []
	for i in ms.NEED.scavenger:
		if not ms.current_target.has(0): bad_.append("no target at %d" % i); break
		var t: Dictionary = ms.current_target[0]; var star: Vector3 = t.pos
		if t.fly:
			var heli: MuseHelicopter = main.muse_city.helis[2]; if not await aboard(p, heli): bad_.append("not aboard for %s, at %s, the button says '%s'; so far %s" % [t.label, Town.round_(heli.global_position), offer(p), ways]); break
			await over_there(p, heli, star); press(p); await ticks(60); ways.append("%d by air" % (i + 1))
		else:
			var lift: MuseElevator = gen.elevators.filter(func(e: MuseElevator) -> bool: return absf(e.roof_pos.y - star.y) < 4.0 and Town.flat(e.roof_pos).distance_to(Town.flat(star)) < 12.0)[0]; await place(p, lift._street_exit + Vector3.UP * 0.2, lift.yaw + PI)
			if not await board(p, lift, false): bad_.append("not aboard the lift to %s" % t.label); break
			await until(func() -> bool: return p.city_lift == null, 6000); ways.append("%d by lift, %.0f m up" % [i + 1, star.y])
		var short := await go(p, star, 0.5); await ticks(20); if ms.done_so_far(0, "scavenger") != (i + 1) % int(ms.NEED.scavenger): bad_.append("star %d not taken, %.1f m short of it at %s" % [i + 1, short, Town.round_(p.global_position)]); break
	check(bad_.is_empty() and not ms.current_target.has(0) and Save.has("hat_city_scout") and Save.state.missions.get("city_scout", {}).get("done", false), "P1 gets all six stars and the cap", bad_ if bad_ else ways)
	check(Save.state.home.given.has("city_scout") and main.house.plan.gifts.has("city_scout"), "and something for the house at home")
