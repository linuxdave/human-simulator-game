extends "res://tests/v20_review/base.gd"
## Somebody who runs into everything. From places all over a piece of land they go one way and then another, running, walking and jumping, and wherever a wall is they push against it.
## Nobody may ever be held in one place for long, however they got there.
##
##   ... --fixed-fps 60 res://tests/world_polish/roam.tscn -- --test-save --list <file of traps.gd> [--seed 1] [--minutes 6]
const HELD := 12.0			# seconds within two metres of one place, although they want to get away: longer than that is a trap
const ROUND := 24.0			# seconds in one part of the land, then on to the next
const STEP := 1.0 / 120.0

func _ready() -> void:
	await boot("ROAM"); var p := main.human; still(p); await ticks(30)
	var at: PackedVector3Array = FileAccess.open(arg("--list", ""), FileAccess.READ).get_var(); var luck := RandomNumberGenerator.new(); luck.seed = int(arg("--seed", "1")); var ticks_ := int(float(arg("--minutes", "6")) * 60.0 * 120.0)
	var held := []; var hops := []; var longest := 0.0; var where := Vector3.ZERO; var far := 0.0; var t := 0; var rounds := 0; var up := 0.0; var t0 := Time.get_ticks_msec()
	while t < ticks_:
		p.put(at[luck.randi() % at.size()] + Vector3.UP * 0.05); p.way_out.forget(); rounds += 1; var peg := p.global_position; var since := 0.0; var way := luck.randf() * TAU; var turn := 0.0; var hopping := false; var told := false
		for k in int(ROUND * 120.0):
			turn -= STEP; if turn <= 0.0: turn = luck.randf_range(0.8, 4.0); way = luck.randf() * TAU
			up -= STEP; if up < -0.35: up = luck.randf_range(0.1, 1.6)
			p.puppet = {"move": Vector3(sin(way), 0, cos(way)), "run": 1 if fmod(k * STEP, 7.0) > 2.5 else 0, "jump": 2 if up <= 0.0 and up > -STEP else 1 if up <= 0.0 else 0}
			var was := p.global_position; await get_tree().physics_frame; t += 1; far += p.global_position.distance_to(was)
			if p.state == Human.HOP and not hopping: hops.append([was.snappedf(0.1), snappedf(since, 0.1)])
			hopping = p.state == Human.HOP
			if p.global_position.distance_to(peg) > 2.0: peg = p.global_position; since = 0.0; told = false
			else: since += STEP
			if since > longest: longest = since; where = peg
			if since > HELD and not told: told = true; held.append([peg.snappedf(0.1), p.state])
		if Time.get_ticks_msec() - t0 > 170000: break
	say("ran", "%.1f minutes from %d places, %.1f km" % [t / 7200.0, rounds, far / 1000.0]); say("hops", "%d: %s" % [hops.size(), hops.slice(0, 30)])
	expect(held.is_empty() and t > 7200, "nobody is held in one place for longer than %d seconds" % int(HELD), "the longest was %.1f s at %s; %s" % [longest, where.snappedf(0.1), held.slice(0, 12)])
	done()
