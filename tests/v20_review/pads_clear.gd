extends "res://tests/v20_review/base.gd"
## Tower helipads: what stands on or right over them (lift catwalks, ramps, railings)?
func _ready() -> void:
	await boot("PADCLEAR"); var space := main.get_world_3d().direct_space_state; var bad := []
	for d: Dictionary in main.muse_city.gen.helipads:
		var at: Vector3 = d.pos; var c := CylinderShape3D.new(); c.radius = 5.0; c.height = 3.0; var q := PhysicsShapeQueryParameters3D.new(); q.shape = c; q.collision_mask = 1; q.transform = Transform3D(Basis(), at + Vector3.UP * 1.75); var hits := []
		for r: Dictionary in space.intersect_shape(q, 12):
			var n := r.collider as Node
			while n and not n is MuseElevator and n != main.muse_city.gen: n = n.get_parent()
			hits.append("LIFT" if n is MuseElevator else String((r.collider as Node).get_parent().name))
		if hits.size(): bad.append(d.name)
		say(d.name, "within 5 m of the pad centre, 0.25-3.25 m above it: %s" % [hits])
	expect(bad.is_empty(), "helipads are clear", bad); done()
