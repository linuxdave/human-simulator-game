extends "res://tests/v20_review/base.gd"
## The same way in as the car's, but on foot: bridge end, quay strip, every road end, 6 m into the road. Walking only, then once more with a jump.
func _ready() -> void:
	await boot("WALKIN"); var p := main.human; var c := MuseCityConfig.CENTER; var hx := MuseCityConfig.SIZE.x * 0.5; var hz := MuseCityConfig.SIZE.y * 0.5
	await place(p, Vector3(-280.0, 4.0, -293.5)); say("starts on the bridge", "at %s" % p.global_position); var gap := await walk(p, Vector3(-283.0, 0.0, -305.0), 900); say("bridge to quay strip on foot", "%.1f m from the mark, y %.2f" % [gap, p.global_position.y])
	var ends := []; for k: float in [-150.0, -100.0, -50.0, 0.0, 50.0, 100.0, 150.0]: ends.append([Vector3(c.x + hx - 3.0, 3.6, c.z + k), Vector3(-1, 0, 0)])
	for k: float in [-180.0, -120.0, -60.0, 0.0, 60.0, 120.0, 180.0]: ends.append([Vector3(c.x + k, 3.6, c.z + hz - 3.0), Vector3(0, 0, -1)])
	var walked := 0; var jumped := 0; var seen := []
	for q: Array in ends:
		var at: Vector3 = q[0]; var way: Vector3 = q[1]; await place(p, at); var y0 := p.global_position.y; var left := await walk(p, at + way * 14.0, 420)
		if left < 1.0: walked += 1
		else:
			await place(p, at)
			for i in 420:
				var d := at + way * 14.0 - p.global_position; d.y = 0.0
				if d.length() < 1.0: jumped += 1; break
				p.puppet = {"move": d.normalized(), "jump": 2 if i % 60 == 30 else 0}; await get_tree().physics_frame
			still(p)
		seen.append("%.2f>%.2f" % [y0, p.global_position.y])
	say("14 road ends", "walked up %d, with a jump %d; feet before and after %s" % [walked, jumped, seen]); expect(walked + jumped == ends.size(), "somebody on foot can get from the strip on to every road", "%d of %d" % [walked + jumped, ends.size()]); done()
