extends "res://tests/v20_review/base.gd"
## People who are in, under or above the cabin without having pressed Use.
func _ready() -> void:
	await boot("LIFTBODY"); var p1 := main.human; var e: MuseElevator = lifts()[11]; main.duo.start(); var p2 := main.duo.guest
	# a) P1 simply walks through the open street doors; P2 calls the cabin from the roof.
	await place(p2, e._roof_exit + Vector3.UP * 0.2); await place(p1, e._street_exit + Vector3.UP * 0.3); press_use(p1)
	if p1.city_lift: p1.put(e._street_exit + Vector3.UP * 0.3); still(p1)
	await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 2000); if e.at_roof: e._request(p1, false); await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.CLOSED, 3000)
	press_use(p1); await until(func() -> bool: return e.phase == MuseElevator.Phase.OPEN, 600); var gap := await walk(p1, e._ground, 300, false, 0.2); say("P1 walked in", "%.2f m from the middle, state %d" % [gap, p1.state])
	press_use(p2); var low := 99.0; var high := -99.0
	await until(func() -> bool: return e.phase == MuseElevator.Phase.TRAVEL, 900)
	while e.phase == MuseElevator.Phase.TRAVEL: await get_tree().physics_frame; var d := p1.global_position.y - e.cabin.global_position.y; low = minf(low, d); high = maxf(high, d)
	expect(low > -0.2 and high < 0.4, "a walking player is carried by the cabin floor", "height above cabin floor between %.2f and %.2f; ended at %s, cabin %s" % [low, high, p1.global_position, e.cabin.global_position])
	say("prompt for P1 in the cabin at the roof", "'%s'" % offer(p1))
	# b) the cabin comes down on somebody who stands in the shaft
	p1.put(e._ground + Vector3.UP * 0.2); still(p1); await ticks(30); say("P1 stands in the open shaft", "%s on floor %s" % [p1.global_position, p1.is_on_floor()])
	await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 900); e._request(p1, false); await until(func() -> bool: return not e.at_roof and e.phase in [MuseElevator.Phase.OPENING, MuseElevator.Phase.OPEN], 3000); await ticks(60)
	var d2 := p1.global_position - e._ground; expect(d2.y > -0.3 and p1.global_position.is_finite(), "somebody under the descending cabin is not pushed through the ground", "ended at %s, %.2f above the street, state %d" % [p1.global_position, d2.y, p1.state])
	# c) walking off the catwalk into the empty shaft: is there anything in the way?
	p1.put(e._roof_exit + Vector3.UP * 0.2); still(p1); await until(func() -> bool: return p1.is_on_floor(), 200); say("cabin is at the street", not e.at_roof); var top := p1.global_position.y
	await walk(p1, e._top, 600, false, 0.3); await ticks(240)
	expect(p1.global_position.y > top - 2.0, "the roof landing has a gate, so nobody walks into the empty shaft", "fell %.1f m to %s" % [top - p1.global_position.y, p1.global_position])
	done()
