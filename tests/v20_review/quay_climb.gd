extends "res://tests/v20_review/base.gd"
## Randomised search for any way to climb from the water back on to the city, with tongue, jumps, flaps and flops. --side 0..3, --seed n
func _ready() -> void:
	await boot("CLIMB"); var p := main.human; var c := MuseCityConfig.CENTER; var half := MuseCityConfig.SIZE * 0.5; var side := int(arg("--side", "0")); var rng := RandomNumberGenerator.new(); rng.seed = int(arg("--seed", "1")) * 977 + side
	var out: Vector3 = [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][side]; var tang := Vector3(out.z, 0, -out.x); var reach := half.y if side < 2 else half.x; var span := half.x if side < 2 else half.y
	var best := -99.0; var won := 0; var tries := 24; var where := []
	for t in tries:
		var at := c + out * (reach + rng.randf_range(0.6, 5.0)) + tang * rng.randf_range(-span * 0.9, span * 0.9); at.y = -3.4; p.put(at, 0.0); still(p); await ticks(20)
		var hang := rng.randi_range(20, 200); var jump_every := rng.randi_range(14, 60); var swing := rng.randf_range(0.5, 6.0); var high := rng.randf_range(0.4, 2.9); var fling := rng.randf() < 0.5
		for i in 720:
			var rim := Vector3(p.global_position.x, high, p.global_position.z); if side < 2: rim.z = c.z + out.z * half.y
			else: rim.x = c.x + out.x * half.x
			rim += tang * sin(i * 0.02 * swing); var ph := i % (hang + 40)
			p.puppet = {"move": (-out + tang * 0.3 * sin(i * 0.05)).normalized(), "run": 1, "aim": rim, "tongue": 2 if ph == 0 else 1 if ph < hang and fling else 0, "jump": 2 if i % jump_every == 0 else 1 if i % jump_every < jump_every / 2 else 0, "flop": 2 if ph == hang + 5 else 0}
			await get_tree().physics_frame; best = maxf(best, p.global_position.y)
			if p.is_on_floor() and p.global_position.y > 2.8: won += 1; where.append(p.global_position); break
	expect(won > 0, "some way back up from the water exists on side %d" % side, "%d of %d six-second attempts got up; highest feet y %.2f, quay top 3.0; %s" % [won, tries, best, where.slice(0, 3)]); done()
