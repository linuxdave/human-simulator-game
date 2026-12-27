extends "res://tests/v20_review/base.gd"
## Somebody steps off the edge of the city island.
func _ready() -> void:
	await boot("QUAY"); var p := main.human; var c := MuseCityConfig.CENTER; var half := MuseCityConfig.SIZE * 0.5; var space := main.get_world_3d().direct_space_state
	# Is there any rail? Cast outwards across the rim every 2 m, at knee and chest height.
	var railed := 0; var n := 0; var low := []; 
	for side in 4:
		var l := MuseCityConfig.SIZE.x if side % 2 == 0 else MuseCityConfig.SIZE.y; var t := -l * 0.5 + 1.0
		while t < l * 0.5:
			var o := Vector3(c.x + t, 0, c.z - half.y) if side == 0 else Vector3(c.x + half.x, 0, c.z + t) if side == 1 else Vector3(c.x + t, 0, c.z + half.y) if side == 2 else Vector3(c.x - half.x, 0, c.z + t); var out := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][side] as Vector3
			n += 1; var hit := false
			for y in [3.5, 4.1]: if not space.intersect_ray(PhysicsRayQueryParameters3D.create(o - out * 1.5 + Vector3.UP * y, o + out * 1.5 + Vector3.UP * y, 1)).is_empty(): hit = true
			if hit: railed += 1
			# Anything just outside the wall that a swimmer could step or jump on to: solid between 1.2 m under and 2.4 m over the water.
			for d in [0.4, 1.0, 2.0, 4.0]:
				var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(o + out * d + Vector3.UP * 0.2, o + out * d + Vector3.UP * -4.2, 1)); if not r.is_empty(): low.append(r.position)
			t += 2.0
	say("rim", "%d points round 1760 m of rim, %d with anything to stop a fall, %d spots a swimmer could climb on: %s" % [n, railed, low.size(), low.slice(0, 8)])
	# Walk off for real, in the middle of the south quay.
	await place(p, Vector3(c.x + 60.0, 4.0, c.z + half.y - 4.0)); await walk(p, Vector3(c.x + 60.0, 0, c.z + half.y + 8.0), 400); await ticks(240)
	say("walked off the south quay", "at %s state %d (2 = swimming), water %.1f, quay top 3.0" % [p.global_position, p.state, main.world.surface(p.global_position)])
	# 25 s of honest effort at the wall: swim along it, jump, flap, tongue at the rim.
	var best := -99.0; var got := false
	for i in 3000:
		var phase := i % 90; p.puppet = {"move": Vector3(0.5 if i % 1200 < 600 else -0.5, 0, -1).normalized(), "run": 1, "jump": 2 if phase in [0, 22, 40] else 1 if phase < 60 else 0, "tongue": 2 if phase == 5 else 1 if phase > 5 and phase < 80 else 0, "aim": Vector3(p.global_position.x, 3.0, c.z + half.y - 0.5)}
		await get_tree().physics_frame; best = maxf(best, p.global_position.y); if p.global_position.y > 2.9 and p.is_on_floor(): got = true; break
	expect(got, "a player who falls off the quay can climb back up", "highest point reached y %.2f, now %s" % [best, p.global_position])
	say("prompt in the water", "'%s'" % offer(p)); var near := 1e9; for s: Transform3D in main.deep.shores: near = minf(near, Vector2(s.origin.x - p.global_position.x, s.origin.z - p.global_position.z).length())
	say("nearest beach the game knows", "%.0f m away, %.0f s of fast swimming at 3.6 m/s" % [near, near / 3.6]); done()
