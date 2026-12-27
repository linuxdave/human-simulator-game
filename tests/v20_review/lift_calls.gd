extends "res://tests/v20_review/base.gd"
## Two players, one lift: 0.20.0 had a single slot (call_pending) for both calls.
func _ready() -> void:
	await boot("LIFTCALLS"); var p1 := main.human; var e: MuseElevator = lifts()[5]		# B18, 70 m
	main.duo.start(); var p2 := main.duo.guest
	# P2 rides up first; while the cabin is travelling P1 calls it back from the street, then P2 (now on the roof) calls it too.
	await place(p2, e._street_exit + Vector3(0.6, 0.3, 0)); press_use(p2)
	if p2.city_lift == null: await until(func() -> bool: return e.phase == MuseElevator.Phase.OPEN, 1500); press_use(p2)
	await until(func() -> bool: return e.phase == MuseElevator.Phase.TRAVEL, 900); await place(p1, e._street_exit + Vector3(-0.6, 0.3, 0)); say("P1 street prompt in transit", offer(p1)); press_use(p1); say("call_pending after P1", e.get("calls"))
	await until(func() -> bool: return p2.city_lift == null, 3000); var stolen := false; await ticks(10)
	say("P2 on the roof, prompt", offer(p2)); main._find_use(); e._request(p2, true); say("call_pending after P2 presses Use at the open doors", "%s, P2 riding %s" % [e.get("calls"), p2.city_lift == e])
	# Same again, clean: cabin parked at the street with the doors shut; roof caller first, street caller one moment later.
	p2.put(e._roof_exit + Vector3.UP * 0.2); still(p2); await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED and not e.passengers.size(), 4000)
	if e.at_roof: e._request(p1, false); await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.CLOSED, 4000)
	await ticks(30); say("setup", "cabin at street, %s; P2 waits on the roof, P1 in the street" % MuseElevator.Phase.keys()[e.phase])
	press_use(p2); say("P2 calls from the roof", e.get("calls")); press_use(p1); say("P1 presses Use in the same moment", e.get("calls"))
	var came := await until(func() -> bool: return e.at_roof and e.phase == MuseElevator.Phase.OPEN, 6000)
	expect(came, "the roof caller is served although somebody at the street pressed Use too", "50 s later: at_roof=%s phase=%s pending=%s" % [e.at_roof, MuseElevator.Phase.keys()[e.phase], e.get("calls")])
	done()
