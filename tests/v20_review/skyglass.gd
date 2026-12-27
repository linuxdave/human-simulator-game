extends "res://tests/v20_review/base.gd"
## The Skyglass Lobby lift: what is round its street door, and what happens to somebody who rides down from its roof end.
func _ready() -> void:
	await boot("SKYGLASS"); var p := main.human; var e: MuseElevator = lifts()[15]; var space := main.get_world_3d().direct_space_state
	say("street door at", e._street_exit); var walls := []
	for i in 8: var a := i * TAU / 8.0; var d := Vector3(sin(a), 0, cos(a)); var from := e._street_exit + Vector3.UP * 1.0 + d * 24.0; var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, e._street_exit + Vector3.UP * 1.0, 1)); walls.append("from %3.0f deg: blocked %.1f m short by %s" % [rad_to_deg(a), r.position.distance_to(e._street_exit + Vector3.UP), r.collider.get_parent().name] if not r.is_empty() else "from %3.0f deg: free" % rad_to_deg(a))
	for w in walls: say("   line of approach", w)
	await place(p, e._roof_exit + Vector3.UP * 0.3); say("on its roof landing", "%s prompt '%s'" % [p.global_position, offer(p)]); press_use(p)
	if p.city_lift == null: await until(func() -> bool: return e.at_roof and e.phase == MuseElevator.Phase.OPEN, 3000); press_use(p)
	expect(p.city_lift == e, "boards at the roof end"); await until(func() -> bool: return p.city_lift == null, 4000); await ticks(60); say("rode down, put out at", "%s prompt '%s'" % [p.global_position, offer(p)]); var far := 0.0; var from2 := p.global_position
	for s in 24:
		var a := s * TAU / 8.0; p.puppet = {"move": Vector3(sin(a), 0, cos(a)), "run": 1, "jump": 2 if s % 2 else 0}
		for i in 100: await get_tree().physics_frame; far = maxf(far, Vector2(p.global_position.x - from2.x, p.global_position.z - from2.z).length())
	expect(far > 6.0, "the rider can walk away from the street door", "20 s of running and jumping in all directions: at most %.1f m; now %s" % [far, p.global_position]); done()
