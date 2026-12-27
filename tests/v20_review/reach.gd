extends "res://tests/v20_review/base.gd"
## Which lifts can be walked to? Flood fill over the real collision world with the player's own capsule and 0.40 m step height, from the nearest road.
const CELL := 0.5
func flood(from: Vector3, goal: Vector3, radius: float) -> Dictionary:
	var space := main.get_world_3d().direct_space_state; var cap := CapsuleShape3D.new(); cap.radius = 0.28; cap.height = 1.3; var q := PhysicsShapeQueryParameters3D.new(); q.shape = cap; q.collision_mask = 1; q.exclude = [main.human.get_rid()]
	var o := Vector2(goal.x, goal.z); var seen := {}; var start := Vector2i(roundi((from.x - o.x) / CELL), roundi((from.z - o.y) / CELL)); seen[start] = from.y; var todo: Array[Vector2i] = [start]; var best := 1e9; var i := 0
	while i < todo.size() and todo.size() < 40000:
		var k := todo[i]; i += 1; var y: float = seen[k]; var w := Vector3(o.x + k.x * CELL, y, o.y + k.y * CELL); best = minf(best, w.distance_to(goal))
		if best < 0.5: break
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := k + d; if seen.has(n) or absf(n.x * CELL) > radius or absf(n.y * CELL) > radius: continue
			var g := Vector3(o.x + n.x * CELL, 0, o.y + n.y * CELL); var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(g.x, y + 1.2, g.z), Vector3(g.x, y - 1.2, g.z), 1))
			if r.is_empty() or r.normal.y < 0.6 or r.position.y - y > 0.40: continue
			q.transform = Transform3D(Basis(), Vector3(g.x, r.position.y + 0.42 + 0.65, g.z)); if not space.intersect_shape(q, 1).is_empty(): continue
			seen[n] = r.position.y; todo.append(n)
	return {"best": best, "cells": todo.size()}
func _ready() -> void:
	await boot("REACH"); var c := MuseCityConfig.CENTER; var bad := []
	for e: MuseElevator in lifts():
		var g := e._ground; var rz := c.z + roundf((g.z + 9.0 - c.z) / 50.0) * 50.0; var from := Vector3(g.x + 9.0, 3.31, rz)		# on the asphalt of the street in front
		var street := flood(from, e._street_exit, 45.0); var roof := flood(e._roof_exit, Vector3(e.roof_pos.x, e.roof_pos.y, e.roof_pos.z) + Vector3(0, 0, -2.0), 22.0)
		var ok: bool = street.best < 0.6; var usable: bool = street.best < 4.1; if not ok: bad.append(e.building_name)
		say(e.building_name, "nearest walkable point to the street door %.2f m (%s), prompt reachable %s; roof landing to roof centre %.2f m" % [street.best, "ok" if ok else "NOT REACHABLE", usable, roof.best])
	expect(bad.is_empty(), "every lift's street door can be reached on foot", bad); done()
