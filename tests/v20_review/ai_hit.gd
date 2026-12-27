extends "res://tests/v20_review/base.gd"
## An AI car meets a pedestrian who stands at a given sideways offset from its lane. --off metres
func _ready() -> void:
	await boot("AIHIT"); var p := main.human; var car: MuseRoadCar = lanes()[3]; var off := float(arg("--off", "0.7"))
	p.put(Main.START_AT + Vector3.UP); still(p); await until(func() -> bool: return car.speed > 6.5, 1200)
	var a := car.point_at(car.distance_along + 26.0); var b := car.point_at(car.distance_along + 27.0); var dir := (b - a).normalized(); var side := Vector2(-dir.y, dir.x); var at := a + side * off
	p.put(Vector3(at.x, 3.5, at.y), 0.0); still(p); var stood := p.global_position; var last := 0.0; var near := 99.0; var v_hit := 0.0; var hard := false
	for i in 1200:
		last = car.speed; await get_tree().physics_frame; var d := car.global_transform.affine_inverse() * p.global_position; var gap := maxf(absf(d.z) - 2.16, absf(d.x) - 0.925) - 0.28
		if gap < near: near = gap; v_hit = last
		if last > 1.0 and car.speed == 0.0: hard = true
	say("offset %.1f m" % off, "closest gap %.2f m at %.1f m/s; car stopped from speed in one tick: %s; car speed after 10 s %.1f; pedestrian moved %.2f m, state %d" % [near, v_hit, hard, car.speed, p.global_position.distance_to(stood), p.state])
	expect(not hard and near > 0.15, "the AI car brakes for a pedestrian before touching", ""); done()
