extends "res://tests/v20_review/base.gd"
## The pink "you can lick this" ring: does it go away when the player sits in a car or a lift?
func rings(n: Node, out: Array) -> Array:
	if n is AimRing: out.append(n)
	for c in n.get_children(): rings(c, out)
	return out
func _ready() -> void:
	await boot("RING"); var p := main.human; var car: MuseRoadCar = parked()[2]; await to_car(p, car)
	for i in 40: p.puppet = {"move": Vector3.ZERO, "aim": car.global_position + Vector3.UP * 0.8}; await get_tree().physics_frame
	var goal := func() -> String: var g: Dictionary = p.tongue.goal; return "nothing" if g.is_empty() else "the car" if g.get("node") == car else str(g.get("node", g.get("kind")))
	say("aimed at before getting in", goal.call()); press_use(p); await ticks(120); var from := car.global_position; p.puppet = {"drive": Vector2(0, -1)}; await ticks(360); var r: Array = rings(get_tree().root, [])
	say("driving, %.0f m further at %.1f m/s" % [from.distance_to(car.global_position), car.speed], "tongue goal still: %s; rings %s" % [goal.call(), r.map(func(q: AimRing) -> String: return "show %.2f" % q.show)]); expect(p.tongue.goal.is_empty(), "the tongue has no target while driving", goal.call()); done()
