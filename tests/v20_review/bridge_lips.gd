extends "res://tests/v20_review/base.gd"
## Height profile of the bridge deck along driving lines, both ways: every upward step that a flat-bottomed box has to get over.
func _ready() -> void:
	await boot("LIPS"); var space := main.get_world_3d().direct_space_state; var ex := [main.human.get_rid()]; var path: Array = MuseBridge.PATH
	for lane: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		var pts := []; 
		for i in path.size() - 1:
			var a: Vector3 = path[i]; var b: Vector3 = path[i + 1]; var u := Vector2(b.x - a.x, b.z - a.z); var l := u.length(); u /= l; var s := 0.0
			while s < l: var q := Vector2(a.x, a.z) + u * s + Vector2(-u.y, u.x) * lane; var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, 9, q.y), Vector3(q.x, -3, q.y), 1, ex)); pts.append([i, s, r.position.y if not r.is_empty() else NAN, q]); s += 0.05
		var up := []; var down := []
		for k in range(1, pts.size()):
			var d: float = pts[k][2] - pts[k - 1][2]; var row := "seg %d +%.1f m: %.0f cm at (%.1f, %.1f)" % [pts[k][0], pts[k][1], d * 100.0, pts[k][3].x, pts[k][3].y]
			if d > 0.02: up.append(row)
			elif d < -0.02: down.append(row)
		say("lane %+.0f m, town to city" % lane, "steps up %s" % [up]); say("lane %+.0f m, city to town" % lane, "steps up %s" % [down])
	done()
