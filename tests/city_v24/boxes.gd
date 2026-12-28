extends "res://tests/v20_review/base.gd"
## The boxes that tell the engine what is hidden behind the houses have to begin where the camera cannot get: from inside one it leaves out everything outside, and for as long as the camera stands in a doorway there is no street and no player.
## Is there any place in one of them, up to the height of a jump, where the camera fits and where it can come from the street? (The idea is the V23 session's, for houses with four corners; these have as many as they like.)
##   Godot --headless --path . res://tests/city_v24/boxes.tscn -- --test-save
func _ready() -> void:
	await boot("BOXES"); var space := main.human.get_world_3d().direct_space_state; var ball := SphereShape3D.new(); ball.radius = 0.2; var q := PhysicsShapeQueryParameters3D.new(); q.shape = ball; q.collision_mask = 1 | CameraRig.SCREENS
	var boxes := 0; var open := 0; var bad := {}; var tried := 0; var tops := 0; var through := 0; var holes := {}
	for g: OccluderInstance3D in main.find_children("Hides", "OccluderInstance3D", true, false):
		if not g.get_parent() is MuseBlock: continue
		var v := (g.occluder as ArrayOccluder3D).vertices; var n := 0
		for c: int in g.get_meta("corners"):
			var ring := PackedVector3Array(); var mid := Vector3.ZERO; for i in c: ring.append(g.global_transform * v[n + i * 2]); mid += ring[i] / c
			var high := v[n + 1].y - v[n].y; n += c * 2; boxes += 1
			for i in c:
				var a := ring[i]; var b := ring[(i + 1) % c]; var along := (b - a).normalized(); var wide := a.distance_to(b); var side := along.cross(Vector3.UP); if side.dot(a - mid) < 0.0: side = -side
				for s in int(wide / 0.45) + 1: for y: float in [0.6, 1.3, 2.1, 2.9, 4.0]: for into: float in [0.02, 0.3, 0.6]:
					if y > high: continue
					var at := a + along * minf(s * 0.45 + 0.02, wide - 0.02) + Vector3.UP * y - side * into; tried += 1; q.transform = Transform3D(Basis(), at); q.motion = Vector3.ZERO
					if space.intersect_shape(q, 1).size(): continue
					var from := at + side * (into + 2.4); q.transform.origin = from
					if space.intersect_shape(q, 1).size(): continue
					q.motion = at - from
					if space.cast_motion(q)[0] > 0.999: open += 1; bad["%s %d" % [g.get_parent().name, boxes]] = at.snapped(Vector3.ONE * 0.1)
			var flat := PackedVector2Array(); var lo := Vector2.INF; var hi := -Vector2.INF; for p in ring: flat.append(Vector2(p.x, p.z)); lo = lo.min(flat[-1]); hi = hi.max(flat[-1])		# and from above, off its roof
			for x in range(1, int((hi.x - lo.x) / 0.9) + 1): for z in range(1, int((hi.y - lo.y) / 0.9) + 1):
				var p := lo + Vector2(x, z) * 0.9 - Vector2.ONE * 0.45; if not Geometry2D.is_point_in_polygon(p, flat): continue
				var at := Vector3(p.x, ring[0].y + high - 0.02, p.y); tops += 1; q.transform = Transform3D(Basis(), at); q.motion = Vector3.ZERO
				if space.intersect_shape(q, 1).size(): continue
				q.transform.origin = at + Vector3.UP * 3.0
				if space.intersect_shape(q, 1).size(): continue
				q.motion = Vector3.DOWN * 3.0
				if space.cast_motion(q)[0] > 0.999: through += 1; holes["%s %d" % [g.get_parent().name, boxes]] = at.snapped(Vector3.ONE * 0.1)
	expect(tops > 20000 and holes.is_empty(), "nor through a roof", "%d places on the roofs, %d open, in %d of them %s" % [tops, through, holes.size(), str(holes).left(600)])
	expect(boxes > 600 and bad.is_empty(), "the camera cannot get into anything that hides the houses", "%d boxes, %d places tried, %d reached in %d of them %s" % [boxes, tried, open, bad.size(), str(bad).left(600)])
	done()
