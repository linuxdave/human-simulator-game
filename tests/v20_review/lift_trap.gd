extends "res://tests/v20_review/base.gd"
## A player who walks into the open cabin on the roof (the obvious thing to do) instead of pressing Use 8 m away from it.
func _ready() -> void:
	await boot("LIFTTRAP"); var p := main.human; var e: MuseElevator = lifts()[11]		# B36, the shortest tower lift: 9 m
	await place(p, e._street_exit + Vector3.UP * 0.3); say("street prompt", offer(p)); press_use(p)
	if p.city_lift == null: await until(func() -> bool: return e.phase == MuseElevator.Phase.OPEN, 1500); press_use(p)
	expect(p.city_lift == e, "boards at the street"); await until(func() -> bool: return p.city_lift == null and e.at_roof, 3000)
	say("arrived", "at %s, %.1f m from the cabin, prompt '%s'" % [p.global_position, p.global_position.distance_to(e.cabin.global_position), offer(p)])
	# Wait for the doors to shut, press Use once ("Open lift doors"), then walk in like anybody would.
	await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 900); say("prompt with doors shut", offer(p)); press_use(p)
	await until(func() -> bool: return e.phase == MuseElevator.Phase.OPEN, 300); say("prompt with doors open", offer(p))
	var gap := await walk(p, e.cabin.global_position, 420, false, 0.25); say("walked into the cabin, distance to its middle", "%.2f m, y %.2f, state %d, phase %s" % [gap, p.global_position.y, p.state, MuseElevator.Phase.keys()[e.phase]])
	expect(offer(p) != "", "a prompt is offered while standing inside the open cabin at the roof", "prompt '%s'" % offer(p))
	await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 900); await ticks(60)
	say("doors shut with the player inside", "phase %s, at %s" % [MuseElevator.Phase.keys()[e.phase], p.global_position]); say("prompt inside the shut cabin", "'%s'" % offer(p))
	var inside := func() -> bool: var d := p.global_position - e.cabin.global_position; return absf(d.x) < 1.7 and absf(d.z) < 1.65 and absf(d.y) < 2.6
	# Try everything a player has: walk and run at all four sides, jump, flop, tongue, Use every half second. 40 s.
	var free := false
	for s in 40:
		var a := s * TAU / 8.0; p.puppet = {"move": Vector3(sin(a), 0, cos(a)), "run": 1, "jump": 2 if s % 2 else 0, "flop": 2 if s % 5 == 4 else 0, "tongue": 2 if s % 3 == 0 else 0, "aim": p.global_position + Vector3(sin(a) * 6.0, 3.0, cos(a) * 6.0)}
		for i in 120:
			await get_tree().physics_frame
			if i % 60 == 0 and offered(p) != null: press_use(p)
			if not inside.call(): free = true; break
		if free: break
	expect(free, "player can get out of the cabin again by himself", "after 40 s: inside=%s at %s phase %s" % [inside.call(), p.global_position, MuseElevator.Phase.keys()[e.phase]])
	done()
