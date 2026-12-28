extends "res://tests/city_v24/base.gd"
## Every lift of New Nibbling, whichever way it is turned: two people and the gnome go up from the street together, get out on the roof, walk about there, and come down again. "--part 2/4": every fourth lift from the second on.
func _init() -> void: tag = "CITY_LIFTS"
func every() -> String: return "all"


## Outside the gate, on firm ground, on that floor.
func _out(h: Human, e: MuseElevator, roof: bool) -> bool: var o := e._in(h.global_position - (e._top if roof else e._ground)); return h.city_lift == null and h.is_on_floor() and absf(o.y) < 0.35 and (o.z < -1.7 if roof else o.z > 1.7)
func part_all() -> void:
	var gen := main.muse_city.gen
	Controls.pretend = [0, 1]; main.duo.start(); await ticks(30); var p := main.human; var g := main.duo.guest; var pet: Pet = main.pets["gnome"]; pet.join(); var turns := {}
	for i in gen.elevators.size():
		if not mine_(i): continue
		var e := gen.elevators[i]; var who := "lift %d, %s, %.0f m, turned %.0f°" % [i, e.building_name, e._top.y - e._ground.y, rad_to_deg(e.yaw)]; turns[roundi(rad_to_deg(e.yaw))] = true; var wrong := []
		await lift_at(e, false)
		for up: bool in [true, false]:
			var from := e._street_exit if up else e._roof_exit; var face := e.yaw + (PI if up else 0.0); var side := e._way(Vector3(0.7, 0, 0))
			if up: await place(p, from + Vector3.UP * 0.2, face); await place(g, from + side + Vector3.UP * 0.2, face)
			else:
				var mouth := e.roof_pos + e._way(Vector3(e._in(e._ground - e.roof_pos).x, 0, 0)); await walk(p, mouth, 900); await walk(g, mouth + side, 900)		# to where the ramp begins: it has a railing on both sides, and near a corner the lift does not stand in the middle of its roof
				if await walk(p, from, 900) > 0.6: wrong.append("P1 cannot walk back to the gate on the roof: %s" % Town.round_(e._in(p.global_position - e._top)))
				if await walk(g, from + side, 900) > 0.6: wrong.append("P2 cannot walk back to the gate on the roof: %s" % Town.round_(e._in(g.global_position - e._top)))
			await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED and e.calls.is_empty(), 1500); var words := offer(p); var both := await board(p, e, not up); press(g); await ticks(2)
			if not both or g.city_lift != e: wrong.append("%s: aboard %s %s, the button said '%s'" % ["up" if up else "down", both, g.city_lift == e, words]); break
			await until(func() -> bool: return e.phase == MuseElevator.Phase.TRAVEL, 900); await ticks(60); if pet.global_position.distance_to(p.global_position) > 3.5: wrong.append("the gnome does not ride along: %s" % Town.round_(pet.global_position - p.global_position))
			await until(func() -> bool: return p.city_lift == null and g.city_lift == null, 6000); await ticks(30)
			for h: Human in [p, g]: if not _out(h, e, up): wrong.append("%s: P%d is not put down before the gate: %s, on the floor %s" % ["up" if up else "down", h.player + 1, Town.round_(e._in(h.global_position - (e._top if up else e._ground))), h.is_on_floor()])
			var to: Vector3 = e.roof_pos if up else _away_from(e); var a := await walk(p, to, 1500, 0.6); var b := await walk(g, to + side, 1500, 0.9); if a > 0.7 or b > 1.2: wrong.append("%s: from the gate one does not get %s: %.1f m and %.1f m short" % ["up" if up else "down", "on to the roof" if up else "away over the pavement", a, b])
			await ticks(150); var d := pet.global_position - p.global_position; if absf(d.y) > 1.2 or d.length() > 7.0: wrong.append("%s: the gnome is not there: %s" % ["up" if up else "down", Town.round_(d)])
		check(wrong.is_empty(), "both and the gnome ride up, walk about on the roof, and ride down: " + who, wrong)
	print("%s ways they are turned: %s" % [tag, turns.keys()]); main.duo.stop()


## Where people walk past this lift: the nearest place on their way.
func _away_from(e: MuseElevator) -> Vector3: MuseCrowd.lay_ways(); var n := MuseCrowd.nearest(e._street_exit, 30.0); return MuseCrowd.ways[n[0]].at(n[1]) if not n.is_empty() else e._street_exit + e._way(Vector3(0, 0, 3.0))
