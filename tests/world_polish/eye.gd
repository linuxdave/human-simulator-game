extends "res://tests/world_polish/seen.gd"
## What the camera sees when somebody stands with their back to something. At thousands of places (a list of traps.gd) the player is put down, the camera of the game is turned in twelve directions and left to settle, and then:
##   hidden    something is drawn between the camera and at least four of five points of the head and chest it looks at: one sees the inside of a rock instead of oneself
##   blind     the same, or more than half of the picture is filled by something nearer than a metre that is not the player
## A tree one stands under may do that now and then; a rock or a house must not. Like seen.gd it needs a window, which stays grey.
##   --list <file.good> [--every 1] [--lane 0/4] [--show 20]     or a few places in every direction: --at x,y,z/x,y,z
const TURNS := 12
const GROWS := ["oak", "pine", "ash", "birch", "aspen", "bush", "quiver", "teak", "fig", "banyan", "baobab", "tree"]


func _ready() -> void:
	_cover(); if DisplayServer.get_name() == "headless": print("This needs a graphics chip, but no eyes: run it in a window, which stays grey."); get_tree().quit(2); return
	await boot("EYE"); _cover(); var all := PackedVector3Array(); var rocks := 0
	if arg("--at", "") != "": for q in arg("--at", "").split("/"): var v := q.split_floats(","); all.append(Vector3(v[0], v[1], v[2]))
	else: var f := FileAccess.open(arg("--list", ""), FileAccess.READ); all = f.get_var(); f.close()
	var every := int(arg("--every", "1")); var lane := arg("--lane", "0/1").split("/"); var places := PackedVector3Array(); for i in all.size(): if i % (every * int(lane[1])) == every * int(lane[0]): places.append(all[i])
	var box := AABB(places[0], Vector3.ZERO); for p in places: box = box.expand(p)
	main.human.put(places[places.size() / 2] + Vector3.UP * 0.1); still(main.human); await ticks(30)
	_solids(); _drawn(box.grow(40.0)); await ticks(3); space = main.human.get_world_3d().direct_space_state; var rig: CameraRig = main.camera; var n := 0; var close := 0; var hidden := 0; var blind := 0; var worst := []
	for p in places:
		var foot := _ray(p + Vector3.UP * 0.6, p + Vector3.DOWN * 0.5, SOLID, true, moving); if foot.is_empty() or absf(foot.position.y - p.y) > 0.3 or main.world.surface(p) > p.y + 0.9: continue		# another world's list
		main.human.put(p + Vector3.UP * 0.03); still(main.human); await ticks(4); if main.human.global_position.distance_to(p) > 0.4: continue
		for k in TURNS:
			var yaw := TAU * k / TURNS; rig.snap(); rig.yaw = yaw; for i in 60: rig._process(0.05)
			var focus := main.human.global_position + Vector3.UP * CameraRig.HIGH; var at := rig.cam.global_position; var free := focus.distance_to(at); n += 1; if free < 0.71 or rig.get("_over") and rig.get("_over") > 0.1: close += 1
			var b := rig.cam.global_basis; var h := {}; var shut := 0; var full := 0
			if at.distance_to(focus) > 0.35: for v: Vector3 in [Vector3.ZERO, Vector3(0.2, 0, 0), Vector3(-0.2, 0, 0), Vector3(0, 0.2, 0), Vector3(0, -0.45, 0)]: var g := focus + Basis(Vector3.UP, yaw) * v; var w := _seen(at, g + (at - g).normalized() * minf(0.3, at.distance_to(g) * 0.5)); if not w.is_empty(): shut += 1; if h.is_empty(): h = w
			if shut < 4: h = {}
			for x: float in [-0.75, -0.25, 0.25, 0.75]: for y: float in [-0.4, 0.0, 0.4]: if not _seen(at, at + b * Vector3(x, y, -1.0).normalized()).is_empty(): full += 1
			if arg("--at", "") != "": say("at %s yaw %.0f" % [p.snappedf(0.01), rad_to_deg(yaw)], "arm %.2f, camera %s, head behind %s, %d of 12 full" % [free, at.snappedf(0.01), "nothing" if h.is_empty() else "%s at %.2f m" % [_drawn_name(h), at.distance_to(h.position)], full])
			if not h.is_empty() and not GROWS.any(func(g: String) -> bool: return _drawn_name(h).begins_with(g)) and not _drawn_name(h).contains("Friend") and not _drawn_name(h).contains("Race"): rocks += 1
			if not h.is_empty(): hidden += 1; _note("hidden", _drawn_name(h), p, h.position, "yaw %.2f arm %.2f" % [yaw, free])
			if not h.is_empty() or full > 6: blind += 1; if h.is_empty(): _note("blind", "full", p, at, "yaw %.2f arm %.2f" % [yaw, free])
		if n % 480 == 0: await get_tree().physics_frame
	_report(places.size()); say("views", "%d, no room for the arm in %d (%.2f %%), the head hidden in %d (%.2f %%), blind in %d (%.2f %%)" % [n, close, 100.0 * close / n, hidden, 100.0 * hidden / n, blind, 100.0 * blind / n]); expect(rocks * 2000 <= maxi(n, 2000), "no rock and no house stands between the camera and the player", "%d of %d views" % [rocks, n]); done()


## The first thing that is really drawn on the way: most surfaces have only a front, rocks and leaves have two.
func _seen(a: Vector3, b: Vector3) -> Dictionary:
	var one := _ray(a, b, HARD | GROUND, false); var two := _ray(a, one.position if not one.is_empty() else b, TWO, true); return two if not two.is_empty() else one
