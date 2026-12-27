extends "res://tests/v20_review/base.gd"
## Falls into the water at random places round the city, swims to the nearest ring and walks up, with ordinary movement only. --side 0..3, --seed n, --starts n
const Quay := preload("res://expansions/muse_city/scripts/quay.gd")
func _ready() -> void:
	await boot("WAYSUP"); var p := main.human; var side := int(arg("--side", "0")); var rng := RandomNumberGenerator.new(); rng.seed = int(arg("--seed", "1")) * 131 + side; var c := MuseCityConfig.CENTER; var half := MuseCityConfig.SIZE * 0.5
	var out: Vector3 = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT][side]; var along := Vector3(absf(out.z), 0, absf(out.x)); var reach := half.y if side < 2 else half.x; var span := half.x if side < 2 else half.y; var starts := int(arg("--starts", "6")); var up := 0; var slowest := 0.0; var bad := []; var far := 0.0
	for t in starts:
		var at := c + out * (reach + rng.randf_range(1.0, 12.0)) + along * rng.randf_range(-span * 0.98, span * 0.98); at.y = 0.5; p.put(at, 0.0); still(p); await until(func() -> bool: return p.state == Human.SWIM or p.is_on_floor(), 400)
		var w := Quay.nearest(p.global_position); var n := 0; var here := p.global_position
		var foot: Vector3 = w.feet[0]; for q: Vector3 in w.feet: if Vector2(q.x - here.x, q.z - here.z).length() < Vector2(foot.x - here.x, foot.z - here.z).length(): foot = q
		far = maxf(far, Vector2(here.x - foot.x, here.z - foot.z).length()); var goals: Array = [foot, w.landing, w.top]
		for g: Vector3 in goals:
			while n < 4000:
				var d := g - p.global_position; d.y = 0.0; if d.length() < 0.7: break
				p.puppet = {"move": d.normalized()}; await get_tree().physics_frame; n += 1
		still(p); await ticks(20); slowest = maxf(slowest, n / 120.0)
		if p.is_on_floor() and p.global_position.y > MuseCityConfig.DECK_Y + 0.1 and p.state == Human.WALK: up += 1
		else: bad.append([at.snapped(Vector3.ONE * 0.1), p.global_position.snapped(Vector3.ONE * 0.1), p.state])
	expect(up == starts, "from anywhere in the water on side %d the nearest ring leads back up" % side, "%d of %d, the slowest took %.0f s at a walk, the farthest ring was %.0f m away %s" % [up, starts, slowest, far, bad]); done()
