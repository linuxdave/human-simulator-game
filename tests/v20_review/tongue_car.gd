extends "res://tests/v20_review/base.gd"
## The game's signature verb against V20's moving things: stick the tongue to a passing traffic car.
func _ready() -> void:
	await boot("TONGUE"); var p := main.human; var car: MuseRoadCar = lanes()[3]; p.put(Main.START_AT + Vector3.UP); still(p); await until(func() -> bool: return car.speed > 6.5, 1200)
	var a := car.point_at(car.distance_along + 24.0); var b := car.point_at(car.distance_along + 25.0); var dir := (b - a).normalized(); var side := Vector2(-dir.y, dir.x); var at := a + side * 6.0; p.put(Vector3(at.x, 3.6, at.y), 0.0); still(p); var stuck := 0; var moved := p.global_position; var fastest := 0.0; var v0 := car.speed; var slow := 99.0; var licks: int = Save.state.stats.licks; var touched := {}
	for i in 720:
		var near := car.global_position.distance_to(p.global_position) < 10.0; p.puppet = {"move": Vector3.ZERO, "aim": car.global_position + Vector3.UP * 0.7, "tongue": (2 if stuck == 0 and i % 40 == 0 else 1) if near else 0}; await get_tree().physics_frame
		if near and p.tongue.last != "": touched[p.tongue.last] = true
		if p.tongue.state == Tongue.STUCK and p.tongue.body == car: stuck += 1; fastest = maxf(fastest, p.velocity.length()); slow = minf(slow, car.speed)
	say("licks sent / things touched", "%d / %s (the car is '%s')" % [Save.state.stats.licks - licks, touched.keys(), car.name])
	say("tongue on a car doing %.1f m/s" % v0, "stuck for %.1f s; player dragged %.1f m, top %.1f m/s; car slowest %.1f, now %.1f m/s; player state %d y %.2f" % [stuck / 120.0, p.global_position.distance_to(moved), fastest, slow if stuck else -1.0, car.speed, p.state, p.global_position.y]); done()
