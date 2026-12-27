extends "res://tests/v20_review/base.gd"
## Place names where the lifts put people; what the minimap knows; both save files damaged.
func _ready() -> void:
	await boot("MISC"); var p := main.human; var names := {}
	for e: MuseElevator in lifts(): var n := String(main.area_at(e._roof_exit).get("name", "(none: last name stays)")); names[n] = int(names.get(n, 0)) + 1
	say("place name at the 16 roof landings", names); var e0: MuseElevator = lifts()[7]; await place(p, Vector3(-490, 4, -440)); await ticks(200); var before: String = main.area; p.put(e0._roof_exit + Vector3.UP * 0.3); still(p); await ticks(300); say("area before / after a lift ride to roof B24", "%s / %s" % [before, main.area]); var where := []
	for i in 40: var q := Vector3(-30.0 * i + 60.0, 4.2, -290.0); var n := String(main.area_at(q).get("name", "(none)")); if where.is_empty() or where[-1] != n: where.append(n)
	say("names along the bridge, town to city", where)
	var kinds := {}; for m: Dictionary in main.ui.minimaps[0].fixed_markers: kinds[m.kind] = kinds.get(m.kind, 0) + 1
	say("minimap marker kinds", kinds); expect(main.ui.minimaps[0].fixed_markers.any(func(m: Dictionary) -> bool: return "ift" in String(m.label) or "ark" in String(m.label)), "the V20 lifts or parked cars are on the minimap", "")
	var ms: MuseCityMissions = main.muse_city.missions; var no_lift := []; var silent := []
	for i in int(MuseCityMissions.NEED.scavenger):
		var spot: Vector3 = ms.spots[i]; if not lifts().any(func(e: MuseElevator) -> bool: return Vector2(e.roof_pos.x - spot.x, e.roof_pos.z - spot.z).length() < 12.0) and spot.y > 8.0: no_lift.append("star %d (%.0f m up)" % [i + 1, spot.y - 3.0]); ms.progress[0] = {"scavenger": i}; if not "fly" in String(ms._next_target(0, "scavenger").label).to_lower(): silent.append(i + 1)
	say("stars without a lift", no_lift); expect(silent.is_empty(), "the hunt says so when a star has no lift and one has to fly", silent); var board: MeshInstance3D = (main.muse_city.get_children().filter(func(q: Node) -> bool: return q is MuseCityAdapter.MuseMissionBoard)[0]).board; say("mission board", "%s, %s m, painted; on its strip: %s" % [board.get_meta("sign"), Signs.size(board.get_meta("sign")), board.get_meta("text")]); done()
