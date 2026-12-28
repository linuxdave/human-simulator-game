extends Node
## Games saved in the city of 0.21.1 and earlier: where houses stand now there were forecourts, terraces and other roofs. Wherever somebody stood, the game goes on on dry, free ground
## with a way out, close by. --test-save; "--in <file>" takes a list of places, one "x y z" a line, instead of a grid over all blocks.
var main: Main
var total := 0
var bad := 0


func check(ok: bool, what: String, detail: Variant = "") -> void: total += 1; bad += int(not ok); print("CITY_SAVES %s %s%s" % ["PASS" if ok else "FAIL", what, "" if str(detail) == "" else " (%s)" % str(detail).left(700)])


func _ready() -> void:
	var args := OS.get_cmdline_user_args(); if not args.has("--test-save"): print("refusing to run without --test-save"); get_tree().quit(2); return
	Save.state = Save.fresh(); var s: Dictionary = Save.state.settings; s.mood = "morning"; s.snow = "off"; s.music = 0.0; s.giant_ocean = "asleep"; s.giant_forest = "asleep"; Save.state.stats.seconds = 100.0; Quality.hold = true
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); add_child(main)
	while not main.ready_to_play: await get_tree().process_frame
	main.play(); for i in 30: await get_tree().physics_frame
	var city := main.muse_city; var space := main.get_world_3d().direct_space_state; var old := PackedVector3Array()
	if args.has("--in"): for line in FileAccess.get_file_as_string(args[args.find("--in") + 1]).split("\n", false): var v := line.split(" "); old.append(Vector3(float(v[0]), float(v[1]), float(v[2])))
	else:
		var c := MuseCityConfig.CENTER; var half := MuseCityConfig.SIZE * 0.5		# the walk along the water, and every block
		for along in range(-238, 239, 2):
			for deep: float in [1.0, 2.0, 3.5, 5.0]:
				for side: float in [-1.0, 1.0]: old.append(Vector3(c.x + along, 3.4, c.z + side * (half.y - deep))); old.append(Vector3(c.x + side * (half.x - deep), 3.4, c.z + along * half.y / half.x))
		for bx in range(MuseCityPlan.LOW, 4):
			for bz in range(MuseCityPlan.LOW, 4):
				var m := MuseCrowd.middle_of(Vector2i(bx, bz)); for x in range(-24, 25, 3): for z in range(-20, 21, 3): for y: float in [0.0, 1.3, 9.0]: old.append(m + Vector3(x, y, z))
	var stuck := []; var wet := []; var shut := []; var far := 0.0; var moved := 0; var home := []; var asked := 0; var furthest := ""
	for i in old.size():
		var p := old[i]; var q: Vector3 = city.safe_start(p); var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.6, q + Vector3.DOWN * 3.0, 1)); var told := "%s -> %s" % [p.snapped(Vector3.ONE * 0.1), q.snapped(Vector3.ONE * 0.1)]
		if not city._room(q + Vector3.UP * 0.02): stuck.append(told)
		elif r.is_empty() or q.y < 0.5 and p.y > 0.5: wet.append(told)
		elif city._walled_in(q): shut.append(told)
		var d := Vector2(p.x - q.x, p.z - q.z).length(); if d > far: far = d; furthest = told
		moved += int(d > 0.3)
		if i % 40 == 7: asked += 1; if main.human.way_out.good(q) == WayOut.HOME: home.append(told)
	check(old.size() > 5000 and moved > 100, "every place in the city as a saved game", "%d of them, %d have moved" % [old.size(), moved]); check(stuck.is_empty(), "nobody begins inside a wall", stuck); check(wet.is_empty(), "nobody over the water or in the air", wet)
	check(shut.is_empty(), "nobody between houses, without a way out to the street", shut); check(home.is_empty(), "nobody is sent back to the town for it", home if home else "%d asked" % asked); check(far < 25.0, "and nobody finds himself far away", "%.0f m at most: %s" % [far, furthest])
	print("CITY_SAVES_RESULT %d/%d" % [total - bad, total]); get_tree().quit(1 if bad else 0)
