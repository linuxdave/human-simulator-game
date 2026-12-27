extends "res://tests/v20_review/base.gd"
## Is there anything solid where the street furniture is drawn?
func _ready() -> void:
	await boot("FURNITURE"); var c := MuseCityConfig.CENTER; var space := main.get_world_3d().direct_space_state; var s := SphereShape3D.new(); s.radius = 0.12; var q := PhysicsShapeQueryParameters3D.new(); q.shape = s; q.collision_mask = 1; var tally := {}
	var solid := func(at: Vector3) -> bool: q.transform = Transform3D(Basis(), at); return not space.intersect_shape(q, 1).is_empty()
	for b in main.muse_city.gen.get_children():
		var n := String(b.name); if not (n.begins_with("B") and n.count("_") >= 2): continue
		var bx: float = b.position.x; var bz: float = b.position.z
		for w: Array in [["tree trunk", Vector3(bx - 10.0, 4.4, bz + 16.5)], ["bench", Vector3(bx + 6.0, 3.7, bz + 16.5)], ["planter", Vector3(bx + 10.0, 3.62, bz + 16.5)], ["street lamp", Vector3(bx - 14.0, 4.4, bz + 15.0)]]:
			var t: Array = tally.get_or_add(w[0], [0, 0]); t[1] += 1; if solid.call(w[1]): t[0] += 1
	tally["fountain"] = [int(solid.call(Vector3(c.x + 30.0, 4.1, c.z + 25.0))), 1]; tally["bus shelter glass"] = [int(solid.call(Vector3(c.x - 150.0, 4.7, c.z + 139.3))), 1]
	say("solid / drawn", tally); expect(tally["tree trunk"][0] > 40 and tally["street lamp"][0] > 40, "trees and lamp posts are solid", ""); done()
