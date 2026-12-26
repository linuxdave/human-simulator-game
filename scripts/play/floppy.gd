class_name Floppy extends RefCounted
## Arms and legs that nobody is holding: each hand and foot is a weight on a short rope. They lag behind, fly out when the body turns over,
## slap the ground and stay where they fall.

var at := PackedVector3Array()			# where they are, in the world
var speed := PackedVector3Array()
var _from := PackedVector3Array()		# where their ropes were tied a moment ago


func take(points: PackedVector3Array, roots: PackedVector3Array, v: Vector3) -> void:
	at = points.duplicate(); _from = roots.duplicate(); speed.resize(points.size()); speed.fill(v)


## roots: two shoulders, then two hips. long: how far each of them reaches. floor_at and up: a spot of the floor below, and which way it faces.
## low and high: the two ends of the trunk, which nothing goes through. Legs do not go up past the hips.
func step(dt: float, roots: PackedVector3Array, long: PackedFloat32Array, floor_at: Vector3, up: Vector3, low: Vector3, high: Vector3) -> void:
	if dt <= 0.0: return
	var n := clampi(ceili(dt * 120.0), 1, 8); var h := dt / n; var axis := (high - low).normalized(); var thick := low.distance_to(high) * 0.44
	for k in n:
		for i in at.size():
			var root := _from[i].lerp(roots[i], float(k + 1) / n); var pulled := (roots[i] - _from[i]) / dt; var v := (speed[i] + Vector3.DOWN * 15.0 * h) * exp(-h * 0.8); var p := at[i] + v * h
			var d := p - root; var far := d.length(); var out := d / far if far > 0.001 else Vector3.DOWN; var away := (v - pulled).dot(out)
			if far > long[i]: p = root + out * long[i]; v -= out * maxf(away, 0.0) * 1.2
			elif far < long[i] * 0.35: p = root + out * long[i] * 0.35; v -= out * minf(away, 0.0)
			if i > 1: var over := (p - root).dot(axis) - long[i] * 0.22; p -= axis * maxf(over, 0.0); if over > 0.0: v -= axis * maxf((v - pulled).dot(axis), 0.0)
			var near := p - Geometry3D.get_closest_point_to_segment(p, low, high); var deep := thick - near.length(); if deep > 0.0 and near.length() > 0.001: p += near.normalized() * deep; v -= near.normalized() * minf((v - pulled).dot(near.normalized()), 0.0)
			var ground := floor_at.y - (up.x * (p.x - floor_at.x) + up.z * (p.z - floor_at.z)) / up.y + 0.06
			if p.y < ground: p.y = ground; v = Vector3(v.x, 0.0, v.z) * exp(-h * 11.0) + Vector3.UP * (-v.y * 0.3 if v.y < -1.2 else 0.0)
			at[i] = p; speed[i] = v
	_from = roots.duplicate()
