extends "res://tests/v20_review/base.gd"
## Is there anything solid where the street furniture is drawn?
func _ready() -> void:
	await boot("FURNITURE"); var c := MuseCityConfig.CENTER; var space := main.get_world_3d().direct_space_state; var s := SphereShape3D.new(); s.radius = 0.12; var q := PhysicsShapeQueryParameters3D.new(); q.shape = s; q.collision_mask = 1; var tally := {}
	var solid := func(at: Vector3) -> bool: q.transform = Transform3D(Basis(), at); return not space.intersect_shape(q, 1).is_empty()
	for b: MuseBlock in main.muse_city.gen.blocks:		# every block says what it has put where
		for what: String in b.plan.stands:
			for p: Vector3 in b.plan.stands[what]: var t: Array = tally.get_or_add(what, [0, 0]); t[1] += 1; if solid.call(b.position + p + Vector3.UP * (0.4 if what in ["bench", "planter", "hydrant", "rack"] else 0.9)): t[0] += 1
	tally["fountain"] = [int(solid.call(Vector3(c.x + 30.0, 4.1, c.z + 25.0))), 1]; tally["bus shelter glass"] = [int(solid.call(Vector3(c.x - 150.0, 4.7, c.z + 139.3))), 1]
	say("solid / drawn", tally); expect(tally.tree[1] > 200 and tally.lamp[1] > 200 and tally.values().all(func(t: Array) -> bool: return t[0] == t[1]), "trees, lamp posts and all that stands along the kerbs are solid", tally); done()
