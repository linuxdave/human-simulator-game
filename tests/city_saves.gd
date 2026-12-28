extends Node
## Games saved in the city of 0.23.0 and earlier, an island of sixty-four square blocks. Where houses, hills and a pond are now there were streets, forecourts and other roofs. Wherever somebody stood, the game goes on
## on dry, free ground with a way out, not too far away. --test-save; "--in <file>" takes a list of places, one "x y z" a line, instead of the old island. That one can really walk to the plaza from there tests/world_polish/traps.gd --saves shows.
const Town := preload("res://tests/city_v24/town.gd")
const Quay := preload("res://expansions/muse_city/scripts/quay.gd")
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
	else: old = Town.old_spots()
	var stuck := []; var wet := []; var shut := []; var far := 0.0; var moved := 0; var home := []; var asked := 0; var furthest := ""
	for i in old.size():
		var p := old[i]; var q: Vector3 = city.safe_start(p); var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.6, q + Vector3.DOWN * 3.0, 1)); var told := "%s -> %s" % [p.snapped(Vector3.ONE * 0.1), q.snapped(Vector3.ONE * 0.1)]
		var sand := Quay.sand(q.x, q.z) > q.y - 0.3		# on the slope of the beach the feet are lower than the heels
		if not city._room(q + Vector3.UP * (0.25 if sand else 0.0)): stuck.append(told)
		elif r.is_empty() or q.y < (MuseCityConfig.SEA_LEVEL + 0.2 if sand else 2.6) and p.y > 0.5: wet.append(told)
		elif q.y < 5.0 and MuseCityConfig.wall(q) > 0.35 and DressPark.inside(q.x, q.z) <= 0.0: shut.append(told)
		var d := Vector2(p.x - q.x, p.z - q.z).length(); if d > far: far = d; furthest = told
		moved += int(d > 0.3)
		if i % 40 == 7: asked += 1; if main.human.way_out.good(q) == WayOut.HOME: home.append(told)
	check(old.size() > 5000 and moved > 100, "every place in the city as a saved game", "%d of them, %d have moved" % [old.size(), moved]); check(stuck.is_empty(), "nobody begins inside a wall", stuck); check(wet.is_empty(), "nobody over the water or in the air", wet)
	check(shut.is_empty(), "nobody behind the houses, in a yard without a way out to the street", shut); check(home.is_empty(), "nobody is sent back to the town for it", home if home else "%d asked" % asked); check(far < 65.0, "and nobody finds themselves far away", "%.0f m at most: %s" % [far, furthest])
	print("CITY_SAVES_RESULT %d/%d" % [total - bad, total]); get_tree().quit(1 if bad else 0)
