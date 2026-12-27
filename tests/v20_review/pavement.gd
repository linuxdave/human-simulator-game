extends "res://tests/v20_review/base.gd"
## Where do feet, props and the visible pavement end up?
func _ready() -> void:
	await boot("PAVEMENT"); var p := main.human; var c := MuseCityConfig.CENTER; var deck := 3.245
	for q: Array in [["beside a N/S road", Vector3(c.x - 52.0, 4.0, c.z + 30.0)], ["beside an E/W road", Vector3(c.x + 30.0, 4.0, c.z + 57.0)], ["quay, south rim", Vector3(c.x + 60.0, 4.0, c.z + 190.0)], ["mission boards", Vector3(c.x + 34.0, 4.5, c.z + 43.0)], ["on a road", Vector3(c.x, 4.0, c.z + 20.0)], ["on a lot", Vector3(c.x + 30.0, 4.5, c.z + 62.0)]]:
		await place(p, q[1]); say(q[0], "soles at y %.3f (visible pavement deck %.3f, so %.0f cm %s it)" % [p.global_position.y, deck, absf(p.global_position.y - deck) * 100.0, "below" if p.global_position.y < deck else "above"])
	# how much of the city floor is like that?
	var n := 0; var sunk := 0; var space := main.get_world_3d().direct_space_state; var half := MuseCityConfig.SIZE * 0.5; var x := -half.x + 2.0
	while x < half.x - 2.0:
		var z := -half.y + 2.0
		while z < half.y - 2.0:
			var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(c.x + x, 8.0, c.z + z), Vector3(c.x + x, 2.0, c.z + z), 1))
			if not r.is_empty(): n += 1; if absf(r.position.y - 3.0) < 0.01: sunk += 1
			z += 2.0
		x += 2.0
	expect(sunk == 0, "the walking surface is where the pavement is drawn", "%d of %d floor samples (%.0f%%) are the foundation at y 3.00 under a deck drawn at y %.3f" % [sunk, n, 100.0 * sunk / n, deck]); done()
