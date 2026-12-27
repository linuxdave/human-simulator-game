extends "res://tests/v20_review/base.gd"
## Is there deck everywhere inside the 12 m corridor? And do rails run across the deck in the bends?
func _ready() -> void:
	await boot("HOLES"); var space := main.get_world_3d().direct_space_state; var ex := [main.human.get_rid()]; var path: Array = MuseBridge.PATH; var worst := {}
	for k in range(1, path.size() - 1):
		var P: Vector3 = path[k]; var u: Vector3 = (P - path[k - 1]).normalized(); var v: Vector3 = (path[k + 1] - P).normalized(); var turn := rad_to_deg(Vector2(u.x, u.z).angle_to(Vector2(v.x, v.z))); var open := 0; var rails := 0; var far := 0.0; var where := Vector3.ZERO
		var x := -7.0
		while x <= 7.0:
			var z := -7.0
			while z <= 7.0:
				var q := Vector3(P.x + x, 0, P.z + z); if Vector2(x, z).length() < 6.0:
					var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 12.0, q + Vector3.UP * -2.0, 1, ex))
					if r.is_empty():
						open += 1
						if 6.0 - Vector2(x, z).length() > far: far = 6.0 - Vector2(x, z).length(); where = q
					elif r.position.y > MuseBridge.deck_height_at(q) + 0.5: rails += 1
				z += 0.25
			x += 0.25
		if open > 0 or rails > 0: say("bend %d at (%.0f, %.0f), turns %.0f deg" % [k, P.x, P.z, turn], "open water %.1f m2 inside the 6 m radius, reaching to %.1f m from the centre line; rail standing on the deck %.1f m2" % [open / 16.0, 6.0 - far, rails / 16.0])
	# walk the outside of the sharpest bend
	var p := main.human; await place(p, Vector3(30.0, 3.6, -262.0)); var a := p.global_position; for w in [Vector3(26.5, 0, -277.0), Vector3(18.0, 0, -283.5)]: await walk(p, w, 420, false, 0.8)
	await ticks(240); expect(p.global_position.y > 2.0, "walking round the outside of the bend, 1-2 m from the deck edge, is safe", "from %s to %s state %d" % [a, p.global_position, p.state]); done()
