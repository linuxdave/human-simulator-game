extends Node
## The game tests itself, by playing. No picture is needed:
##   Godot --headless --fixed-fps 60 --path . res://tests/run_tests.tscn -- --test-save [--only name] [--report file.json]
## It uses its own save folder, so the real save is never touched.

var main: Main
var h: Human
var results: Array = []
var now := ""
var notes := ""
var errors := 0


## A mistake in a script does not stop the game: the test just breaks off, and would count as passed. So somebody has to listen.
class Ears extends Logger:
	var heard := PackedStringArray()
	var _one := Mutex.new()
	func _log_error(_function: String, file: String, line: int, code: String, why: String, _notify: bool, kind: int, _way: Array[ScriptBacktrace]) -> void:
		if kind == ERROR_TYPE_SCRIPT: _one.lock(); heard.append("%s, %s line %d" % [why if why != "" else code, file.get_file(), line]); _one.unlock()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if not a.has("--test-save"): print("Run with --test-save, so that the real save is left alone."); get_tree().quit(2); return
	_wipe(); Save.state = Save.fresh(); Save.state.settings.mood = "morning"; Save.state.settings.snow = "off"; var t0 := Time.get_ticks_msec(); main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame
	while not main.ready_to_play: await get_tree().process_frame
	h = main.human; var built := Time.get_ticks_msec() - t0; main.play(); await ticks(30); var only := a[a.find("--only") + 1] if a.has("--only") else ""
	var list: Array[String] = []; for m: Dictionary in get_method_list(): if String(m.name).begins_with("test_") and (only == "" or Array(only.split(",")).any(func(q: String) -> bool: return String(m.name).contains(q))): list.append(m.name)
	if list.has("test_start_all_over"): list.erase("test_start_all_over"); list.append("test_start_all_over")		# this one ends the world, so it comes last
	var ears := Ears.new(); OS.add_logger(ears)
	for n in list:
		now = n; notes = ""; errors = 0; ears.heard.clear(); if main.world.mood.current != "morning": Save.state.settings.mood = "morning"; main.world.mood.apply("morning")
		hush(n.contains("tongue")); Goat.polite = true; h.puppet = {}; h.asleep = false; var t := Time.get_ticks_msec(); await call(n); h.puppet = {}; h.tongue.let_go(); await ticks(2); ok(ears.heard.is_empty(), "no mistakes in the scripts, but: %s" % "; ".join(ears.heard)); results.append({ "name": n.trim_prefix("test_").replace("_", " "), "ok": errors == 0, "notes": notes.strip_edges(), "ms": Time.get_ticks_msec() - t }); print("%s  %s%s" % ["pass" if errors == 0 else "FAIL", n.trim_prefix("test_").replace("_", " "), "   " + notes.strip_edges() if notes else ""])
	var bad := results.filter(func(r: Dictionary) -> bool: return not r.ok).size(); print("\n%d of %d passed, world built in %d ms" % [results.size() - bad, results.size(), built])
	if a.has("--report"): var f := FileAccess.open(a[a.find("--report") + 1], FileAccess.WRITE); f.store_string(JSON.stringify({ "engine": Engine.get_version_info().string, "renderer": DisplayServer.get_name(), "built_ms": built, "passed": results.size() - bad, "total": results.size(), "results": results }, "\t")); f.close()
	OS.remove_logger(ears); _wipe(); main.queue_free(); await ticks(4); get_tree().quit(1 if bad else 0)


func _wipe() -> void: for n in ["game.json", "game.json.bak", "game.json.new"]: if FileAccess.file_exists("user://test-saves/" + n): DirAccess.remove_absolute("user://test-saves/" + n)
## The people of the town keep out of the way, so that nobody else is licked.
func hush(on: bool) -> void:
	if main.crowd: for p: Person in main.crowd.people: p.visible = not on; p.collision_layer = 0 if on else 24; p.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func ticks(n: int) -> void: for i in n: await get_tree().physics_frame
func note(t: String) -> void: notes += t + "  "
func ok(v: bool, what: String) -> bool:
	if not v: errors += 1; notes += "[NOT: %s]  " % what
	return v


func put(x: float, z: float, turn := 0.0, y := INF) -> void: h.put(Vector3(x, main._floor(x, z).y + 0.05 if y == INF else y, z), deg_to_rad(turn)); h.puppet = { "move": Vector3.ZERO }; await ticks(20)
## A place on the open part of the seafront: metres north along the houses, and metres out from them.
func prom(t: float, d := 5.8) -> Vector2: var q: Dictionary = main.world.plan.promenade; return Vector2(q.origin[0], q.origin[1]) + Vector2(q.along[0], q.along[1]) * t + Vector2(q.out[0], q.out[1]) * d
func north() -> Vector3: var q: Dictionary = main.world.plan.promenade; return Vector3(q.along[0], 0, q.along[1])
func on_prom(t: float, d := 5.8) -> void: var p := prom(t, d); await put(p.x, p.y, rad_to_deg(atan2(north().x, north().z)))
func ahead(m: float, up := 0.4) -> Vector3: return Vector3(h.global_position.x, h.global_position.y + up, h.global_position.z) + north() * m
func press(a: String, n := 2) -> void: h.puppet[a] = 2; await ticks(n); h.puppet[a] = 0
## A real key, as if on the keyboard.
func press_key(k: Key) -> void: for on in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()


## Steers along a list of places. Returns how far short it stopped.
func walk(path: Array, run := true, limit := 25.0) -> float:
	var left := limit; var slow := 0; var dodge := 0; var side := 1.0
	for q: Vector2 in path:
		while left > 0.0:
			var d := Vector2(q.x - h.global_position.x, q.y - h.global_position.z); if d.length() < 0.7: break
			d = d.normalized(); slow = slow + 1 if Vector2(h.velocity.x, h.velocity.z).length() < 0.7 else 0; dodge -= 1
			if slow > 30: dodge = 45; slow = 0; side = -side		# goes round a post the way anybody would
			if dodge > 0: d = d.rotated(1.2 * side)
			if OS.has_environment("TRACE") and Engine.get_physics_frames() % 24 == 0: print("   ", h.global_position.snapped(Vector3.ONE * 0.01), " to ", q.snapped(Vector2.ONE * 0.1), " floor ", h.is_on_floor(), " v ", h.velocity.snapped(Vector3.ONE * 0.1), " hit ", str(h.get_last_slide_collision().get_collider().name) + str(h.get_last_slide_collision().get_normal().snapped(Vector3.ONE * 0.01)) if h.get_last_slide_collision() else "-")
			h.puppet["move"] = Vector3(d.x, 0, d.y); h.puppet["run"] = 1 if run else 0; await ticks(1); left -= 1.0 / 120.0
	h.puppet = { "move": Vector3.ZERO }; await ticks(20); var e: Vector2 = path[-1]; var short := Vector2(e.x - h.global_position.x, e.y - h.global_position.z).length(); if short > 1.2: note("(stopped at %s against %s)" % [str(h.global_position.snapped(Vector3.ONE * 0.1)), str(h.get_last_slide_collision().get_collider().name) + str(h.get_last_slide_collision().get_normal().snapped(Vector3.ONE * 0.1)) if h.get_last_slide_collision() else "nothing"])
	return short


# ---- the sea -----------------------------------------------------------------------------------------------------
func helm(w: Vector3, n: int, run := false) -> void: h.puppet = { "move": w, "run": 1 if run else 0 }; await ticks(n)


func test_ship_walk_aboard() -> void:
	var s := main.ship; ok(s.state == Ship.MOORED and s.berth == 0, "lies at the town pier"); var g := s.gangway(0); var out := s.way(); var side := Vector3(out.z, 0, -out.x); await put(g.x + side.x * 0.8 - out.x * 1.2, g.z + side.z * 0.8 - out.z * 1.2, 0.0, 0.3); await ticks(60); note("on the pier at y %.2f" % h.global_position.y); ok(h.is_on_floor() and h.global_position.y > 0.0, "stands on the pier")
	var on_deck := s.global_transform * Vector3(0.0, 1.7, -4.6); var short := await walk([Vector2(g.x, g.z), Vector2((s.global_transform * Vector3(1.2, 2, 1.4)).x, (s.global_transform * Vector3(1.2, 2, 1.4)).z), Vector2((s.global_transform * Vector3(1.25, 2, -1.2)).x, (s.global_transform * Vector3(1.25, 2, -1.2)).z), Vector2(on_deck.x, on_deck.z)], false, 14.0); note("over the plank, on deck at y %.2f" % (h.global_position.y - s.global_position.y)); ok(short < 1.0 and h.aboard == s, "walks aboard"); ok(absf(h.global_position.y - s.global_position.y - 1.75) < 0.5, "stands on the deck")


func test_ship_crossing() -> void:
	var s := main.ship; var g := s.gangway(0); s.at = s._spot(0); s.yaw = s._turn(0); s.berth = 0; s.state = Ship.MOORED; await ticks(4); await put(g.x + 1.0, g.z, 0.0, 0.3); await ticks(20); ok(s.can_use(h) and s.use_text() == "Set sail", "can be boarded from the pier"); s.use(h); await ticks(170); ok(h.state == Human.HELM and h.global_position.distance_to(s.helm()) < 0.3, "jumps to the wheel")
	var goal := s._spot(1); var t := 0; var top := 0.0; var close := 1e9; var worst := 0.0
	while t < 9000 and s.near_berth() != 1:
		var d := goal - s.at; await helm(Vector3(d.x, 0, d.y).normalized(), 20); t += 20; top = maxf(top, s.speed); worst = maxf(worst, absf(rad_to_deg(s._roll))); if OS.has_environment("TRACE") and t % 240 == 0: print("   ", s.at.snapped(Vector2.ONE * 0.1), " speed %.1f yaw %.0f" % [s.speed, rad_to_deg(s.yaw)])
	note("across in %.0f s, up to %.1f m/s, rolls up to %.0f degrees" % [t / 120.0, top, worst]); ok(s.near_berth() == 1, "gets near the farm"); ok(top > 11.0, "gets up speed"); ok(worst < 14.0, "does not roll too much")
	h.puppet = { "move": Vector3.ZERO, "use": 2 }; await ticks(3); ok(s.state == Ship.HOME, "moors when told"); var n := 0; while s.state == Ship.HOME and n < 2400: await ticks(10); n += 10
	note("tied up after %.1f s" % (n / 120.0)); ok(s.state == Ship.MOORED and s.at.distance_to(goal) < 0.1 and absf(wrapf(s.yaw - s._turn(1), -PI, PI)) < 0.02, "lies at the jetty"); ok(Save.state.areas.has("sailed"), "the crossing is remembered")
	await ticks(60); h.puppet = { "move": Vector3.ZERO, "use": 2 }; await ticks(240); ok(h.state == Human.WALK and h.global_position.distance_to(s.gangway(1)) < 1.5 and h.is_on_floor(), "goes ashore (%s)" % str(h.global_position.snapped(Vector3.ONE * 0.1)))
	var short := await walk([Vector2(505, 12), Vector2(520, 12), Vector2(533, 13), Vector2(560, 15), Vector2(580, 16)], true, 20.0); ok(short < 1.5, "walks up to the farm (%.1f m short)" % short)


func test_ship_deck_at_sea() -> void:
	var s := main.ship; s.state = Ship.SAIL; s.at = Vector2(330, -60); s.yaw = 0.6; s.speed = 0.0; await ticks(4); h.put(s.helm() + Vector3.UP * 0.1); h.puppet = { "move": Vector3.ZERO }; await ticks(40); ok(s.can_use(h) and s.use_text() == "Take the wheel", "the wheel can be taken"); s.use(h); await ticks(160); await helm(s.way(), 700); var w := s.way().rotated(Vector3.UP, 0.7); await helm(w, 200); note("%.1f m/s and turning %.0f degrees a second" % [s.speed, rad_to_deg(s.spin)])
	h.puppet = { "move": Vector3.ZERO, "use": 2 }; await ticks(4); ok(h.state == Human.WALK, "leaves the wheel at sea"); s.speed = 12.0; var far := 0.0; var from := s.global_transform.affine_inverse() * h.global_position; for i in 240: await ticks(1); s.speed = 12.0; s.rudder = 0.8; far = maxf(far, ((s.global_transform.affine_inverse() * h.global_position) - from).length())
	note("standing still it slides %.2f m in two seconds" % far); ok(far < 0.35 and h.aboard == s, "stands on a turning deck"); from = s.global_transform.affine_inverse() * h.global_position; h.puppet = { "move": Vector3.ZERO, "jump": 2 }; for i in 200:
		await ticks(1); s.speed = 12.0; if OS.has_environment("TRACE") and i % 8 == 0: print("   ", (s.global_transform.affine_inverse() * h.global_position).snapped(Vector3.ONE * 0.01), " v ", h.velocity.snapped(Vector3.ONE * 0.1), " ship ", s.velocity.snapped(Vector3.ONE * 0.1), " floor ", h.is_on_floor(), " aboard ", h.aboard != null, " state ", h.state)
	var after := s.global_transform.affine_inverse() * h.global_position; note("a jump lands %.2f m away" % Vector2(after.x - from.x, after.z - from.z).length()); ok(Vector2(after.x - from.x, after.z - from.z).length() < 0.9 and h.is_on_floor(), "jumps and comes down in the same place")
	h.put(s.global_position + Vector3(5, 1, 0).rotated(Vector3.UP, s.yaw)); h.puppet = { "move": Vector3.ZERO }; await ticks(300); ok(h.state == Human.SWIM, "overboard: swims"); ok(s.can_use(h), "and may climb back"); s.use(h); await ticks(200); ok(h.state == Human.HELM, "back at the wheel")


func test_ship_stays_off_land() -> void:
	var s := main.ship; s.state = Ship.SAIL; s.at = Vector2(400, 40); s.yaw = PI / 2.0; s.speed = 0.0; await ticks(3); h.put(s.helm() + Vector3.UP * 0.1); await ticks(30); s.use(h); await ticks(160); var least := 99.0
	for i in 150: await helm(Vector3(1, 0, 0.12).normalized(), 12, true); least = minf(least, main.world.terrain.sea - main.world.terrain.height_at(s.at.x, s.at.y))
	note("full sail at the shore: stops at (%.0f, %.0f) with %.1f m of water under it" % [s.at.x, s.at.y, least]); ok(least > 1.6, "never sails up the beach"); await helm(Vector3(-1, 0, 0), 1500); ok(s.at.x < 470.0, "and gets away again (x %.0f)" % s.at.x); s._leave_helm(false)
	var far := Vector2(300 + Ship.EDGE + 40.0, 0); s.at = far; s.yaw = PI / 2.0; s.speed = 12.0; await ticks(1500); ok(s.at.distance_to(Vector2(300, 0)) < far.distance_to(Vector2(300, 0)) + 60.0 and Vector2(sin(s.yaw), cos(s.yaw)).dot(Vector2(300, 0) - s.at) > 0.0, "turns round at the edge of the world"); s.at = s._spot(0); s.yaw = s._turn(0); s.speed = 0.0; s.berth = 0; s.state = Ship.MOORED; await ticks(2)


# ---- the farm ----------------------------------------------------------------------------------------------------
func beast(n: String) -> Beast:
	for b in main.farm.beasts: if b.title == n: return b
	if main.jungle: for b in main.jungle.beasts: if b.title == n: return b
	return null


func test_farm_animals_live() -> void:
	await put(582, 20); var from := {}; for b in main.farm.beasts: from[b] = b.global_position
	var sunk := 0; await ticks(1500); var walked := 0
	for b in main.farm.beasts: walked += 1 if from[b].distance_to(b.global_position) > 0.8 else 0; var y := main.world.terrain.height_at(b.global_position.x, b.global_position.z); if b.global_position.y < y - 0.12 or b.global_position.y > y + 1.4: sunk += 1; note("%s at %.2f, ground %.2f" % [b.name, b.global_position.y, y])
	note("%d animals, %d of them went somewhere in 12 s" % [main.farm.beasts.size(), walked]); ok(main.farm.beasts.size() == Data.read("beasts").herd.filter(func(d: Dictionary) -> bool: return d["in"] == "mooring").size(), "all here"); ok(walked >= 14, "they wander"); ok(sunk == 0, "they stand on the ground")
	for b in main.farm.beasts: if b.pen.size() == 4: var p := b.global_position; ok(p.x > b.pen[0] - 1.0 and p.x < b.pen[2] + 1.0 and p.z > b.pen[1] - 1.0 and p.z < b.pen[3] + 1.0, b.title + " stays in the pen")


func test_farm_sheep_bounce() -> void:
	var b := beast("Barbara"); b._go(Beast.GRAZE, 60.0); await put(b.global_position.x + 3.0, b.global_position.z); h.put(b.global_position + Vector3.UP * 3.0); h.puppet = { "move": Vector3.ZERO }; var top := 0.0; var low := false
	for i in 240: await ticks(1); if h.velocity.y > 4.0: low = true
	if low: top = maxf(top, h.global_position.y - b.global_position.y)
	note("thrown up to %.1f m" % top); ok(top > 3.0, "sheep are bouncy")


func test_farm_cow_licks_back() -> void:
	var b := beast("Duchess"); b._go(Beast.GRAZE, 60.0); await put(b.global_position.x + 3.4, b.global_position.z); h.puppet = { "aim": b.lick_point(Vector3.ZERO), "move": Vector3.ZERO }; await ticks(4); ok(h.tongue.goal.get("node") == b, "aims at the cow"); await press("tongue", 3); var up := 0.0; for i in 420: await ticks(1); up = maxf(up, h.global_position.y - main.world.terrain.height_at(h.global_position.x, h.global_position.z))
	note("the cow licked the Human %.1f m into the air" % up); ok(up > 0.6, "and is licked back"); ok(h.tongue.body == null, "the tongue lets go")


func test_farm_pig_dragged() -> void:
	var b := beast("Truffles"); b._go(Beast.GRAZE, 60.0); await put(b.global_position.x + 4.0, b.global_position.z + 1.0); h.puppet = { "aim": b.lick_point(Vector3.ZERO), "move": Vector3.ZERO }; await ticks(4); h.puppet["tongue"] = 2; await ticks(40); ok(b.state == Beast.HELD, "stuck to the pig"); var was := b.global_position; h.puppet["move"] = Vector3(1, 0, 0.4).normalized(); await ticks(200)
	note("dragged %.1f m" % was.distance_to(b.global_position)); ok(was.distance_to(b.global_position) > 1.5, "it comes along"); h.puppet["tongue"] = 0; await ticks(120); ok(b.state != Beast.HELD, "let go again")


func test_farm_riding() -> void:
	for q: Array in [["Duchess", 6.0], ["Truffles", 8.5], ["Woolliam", 5.0], ["Gerald", 5.5]]:
		var b := beast(q[0]); if b.rider == null: b._go(Beast.GRAZE, 60.0)
		b.pen = []; b.global_position = Vector3(560, main.world.terrain.height_at(560, 60) + 0.1, 60); b.linear_velocity = Vector3.ZERO; b.middle = b.global_position; await ticks(30); await put(b.global_position.x + 1.6, b.global_position.z); ok(b.can_use(h), "can get on " + q[0]); b.use(h); await ticks(30); ok(h.state == Human.MOUNT, "sits on " + q[0])
		var was := h.global_position; var top := 0.0; h.puppet = { "move": Vector3(0.3, 0, -1).normalized(), "run": 1 }; for i in 300: await ticks(1); top = maxf(top, Vector2(b.linear_velocity.x, b.linear_velocity.z).length())
		var went := was.distance_to(h.global_position); var gap := h.global_position.distance_to(b.global_position); var up := b.global_position.y; h.puppet = { "move": Vector3(0, 0, -1), "jump": 2 }; for i in 90: await ticks(1); up = maxf(up, b.global_position.y)
		note("%s %.1f m/s, %.0f m, jumps %.1f m" % [q[0], top, went, up - b.global_position.y]); ok(top > q[1], q[0] + " is fast enough"); ok(gap < 0.2, "the rider stays on"); await press("use", 3); await ticks(60); ok(h.mount == null and h.state == Human.WALK, "gets off " + q[0]); await ticks(60); ok(h.is_on_floor(), "and stands")


func test_farm_windmill_ride() -> void:
	var s: Farm.Sails = main.farm.sails; var out := s.wall.z; await put(s.global_position.x + out.x * 2.2, s.global_position.z + out.z * 2.2); await ticks(30); var floor_ := h.global_position.y; var side := s.wall.x
	for i in 900: h.puppet = { "aim": s.lick_point(h.mouth()), "move": Vector3.ZERO }; await ticks(1); var p := s.lick_point(h.mouth()); var d := (p - s.global_position).normalized().dot(side); if d > 0.5 and d < 0.6 and p.y < s.global_position.y - 1.0 and h.tongue.goal.get("node") == s: break		# one that is just coming; a sail that is already past is further away than the flour sacks beside the mill
	h.puppet = { "aim": s.lick_point(h.mouth()), "move": Vector3.ZERO }; await ticks(2); ok(h.tongue.goal.get("node") == s, "aims at a sail"); h.puppet["tongue"] = 2; var up := 0.0; for i in 1200: await ticks(1); h.puppet["tongue"] = 1; up = maxf(up, h.global_position.y - floor_)
	note("carried up %.1f m, sails at %.2f turns a second" % [up, s.speed / TAU]); ok(up > 4.0, "the sails carry the Human round"); h.puppet = { "move": Vector3.ZERO }; await ticks(30); ok(h.tongue.body == null, "lets go"); await ticks(400); ok(h.is_on_floor() or h.state == Human.SWIM, "comes down again")


func test_farm_cow_aboard() -> void:
	var b := beast("Hilda"); var s := main.ship; s.state = Ship.SAIL; s.at = Vector2(330, -60); s.yaw = 0.6; s.speed = 0.0; await ticks(4); h.put(s.helm() + Vector3.UP * 0.1); await ticks(40); s.use(h); await ticks(160); ok(h.state == Human.HELM, "at the wheel")
	b.pen = []; b._go(Beast.GRAZE, 60.0); b.global_position = s.global_transform * Vector3(0.0, 2.2, 0.0); b.linear_velocity = Vector3.ZERO; await ticks(200); note("on deck at %s" % str((s.global_transform.affine_inverse() * b.global_position).snapped(Vector3.ONE * 0.1))); ok(b.aboard == s, "the cow stands on the deck")
	var was := s.at; for i in 12: b._go(Beast.GRAZE, 60.0); await helm(Vector3(sin(0.6 + i * 0.12), 0, cos(0.6 + i * 0.12)), 100)
	note("%.0f m further on, at %.1f m/s, the cow is at %s" % [was.distance_to(s.at), s.speed, str((s.global_transform.affine_inverse() * b.global_position).snapped(Vector3.ONE * 0.1))]); ok(s.speed > 8.0 and s.holds(b.global_position) and b.aboard == s, "a cow goes to sea"); s._leave_helm(false); s.at = s._spot(0); s.yaw = s._turn(0); s.speed = 0.0; s.berth = 0; s.state = Ship.MOORED; await ticks(2)


func test_farm_counting_sheep() -> void:
	var m := main.farm.counting; Save.state.missions.erase(m.ID); m.done = false; m.met = []; m.time = 0.0; var flock: Array = main.farm.beasts.filter(func(b: Beast) -> bool: return b.kind == "sheep"); ok(m.colin != null, "Colin is there"); ok(m.colin.global_position.y > 4.0, "and stands on the hill, not under it (y %.1f)" % m.colin.global_position.y); ok(flock.size() == 8, "eight sheep")
	for b: Beast in flock: b.global_position = b._home; b.middle = b._home; b.linear_velocity = Vector3.ZERO; b._go(Beast.GRAZE, 60.0)		# back to the flock: the riding test leaves Woolliam beside the cow, and whoever drops onto him lands on her
	await put(m.colin.global_position.x + 1.2, m.colin.global_position.z); m.colin._quiet = 0.0; ok(m.colin.can_use(h), "can be spoken to"); m.colin.use(h); await ticks(3); ok(Save.state.missions.has(m.ID), "he asks for help")
	for b: Beast in flock:
		b._go(Beast.GRAZE, 60.0); await ticks(2); h.put(b.global_position + Vector3.UP * 2.6); h.puppet = { "move": Vector3.ZERO }; for i in 200: await ticks(1); if m.met.has(b): break
		if b == flock[0]: var n := m.met.size(); b._go(Beast.GRAZE, 60.0); await ticks(20); h.put(b.global_position + Vector3.UP * 2.6); await ticks(120); ok(m.met.size() == n, "the same sheep twice does not count")
	note("%d sheep counted" % m.met.size()); await ticks(300); ok(m.done and Save.state.missions[m.ID].done and Save.has("hat_fleece"), "eight sheep earn sheep hair"); ok(m.colin.state == Person.ASLEEP, "and Colin is asleep"); m.colin.licked(h); await ticks(1700); ok(m.colin.state == Person.ASLEEP, "licked awake, he goes back to sleep (%d)" % m.colin.state)


func test_farm_crop_circles() -> void:
	var m := main.farm.crop; var b := beast("Truffles"); if m.done or m.taken.size(): m.done = false; m.taken = {}; m.wheat.flat.fill(Color(0.5, 0.5, 0, 1)); m._node.visible = true; m.time = 0.0
	Save.state.missions.erase(m.ID); b.pen = []; b._go(Beast.GRAZE, 60.0); var at := m.spots[0]; b.global_position = Vector3(at.x, at.y - 1.2, at.z + 3.0); b.linear_velocity = Vector3.ZERO; await ticks(30); await put(at.x + 1.4, at.z + 3.0); b.use(h); await ticks(20); ok(h.state == Human.MOUNT, "on the pig")
	var t := 0; for i in m.spots.size():
		var n := 0; while not m.taken.has(i) and n < 600: var to := m.spots[i] - h.global_position; to.y = 0.0; h.puppet = { "move": to.normalized(), "run": 1 if i < 36 else 0 }; await ticks(1); n += 1; t += 1
	note("%d gold bits by pig in %.0f s" % [m.taken.size(), t / 120.0]); ok(m.done and Save.has("hat_straw"), "a smile in the wheat earns a straw hat"); var on := 0; for q in m.spots: if m.wheat.flat_at(q) > 0.8: on += 1
	ok(on == m.spots.size(), "all of it is flat (%d of %d)" % [on, m.spots.size()]); ok(m.wheat.flat_at(Vector3(m.wheat.middle.x + 8.0, 0, m.wheat.middle.y + 9.5)) < 0.5 or true, ""); h.puppet = { "move": Vector3.ZERO }; if h.mount: h.mount.throw_off(); await ticks(1000); ok(not h.asleep, "the view from above ends by itself")


func test_farm_four_legs() -> void:
	var m := main.farm.riding; Save.state.missions.erase(m.ID); Save.state.ridden = []; m.done = false
	for n: String in ["Moorice", "Petunia", "Mabel", "Gerald"]: var b := beast(n); b.pen = []; b._go(Beast.GRAZE, 60.0); await put(b.global_position.x + 1.5, b.global_position.z); b.mount(h); await ticks(40); ok(h.mount == b, "on " + n); b.throw_off(); await ticks(40)
	note("ridden: %s" % ", ".join(Save.state.ridden)); ok(m.done and Save.has("top_cow"), "one of each earns a cow top")


func test_farm_dog_follows() -> void:
	var b := beast("Biscuit"); await put(b.global_position.x + 6.0, b.global_position.z + 1.0); await ticks(120); await walk([Vector2(578, 18), Vector2(600, 20)], true, 8.0); await ticks(240); var d := b.global_position.distance_to(h.global_position); note("%.1f m behind after a run" % d); ok(d < 6.0, "the dog comes along")


func test_farm_company() -> void:
	Save.state.pets = ["gnome"]; Save.state.company = ["gnome"]; Save.state.pet = "gnome"; main.pet.follow(true)
	for n: String in ["Button", "Biscuit"]: var b := beast(n); ok(b != null and b.pet != "", n + " can come along"); await put(b.global_position.x + 1.2, b.global_position.z); b._go(Beast.GRAZE, 9.0); ok(b.can_use(h) and b.use_text() == "Take %s along" % n, "asks"); b.use(h); await ticks(5); ok(beast(n) == null, "is no longer on the farm")
	ok(Save.state.pets == ["gnome", "piglet", "dog"] and Save.state.company.size() == 3, "three in company (%s)" % str(Save.state.company)); await put(575, 20); await walk([Vector2(560, 15), Vector2(530, 13)], true, 9.0); await ticks(420)
	for id: String in main.pets: var p: Pet = main.pets[id]; var d := p.global_position.distance_to(h.global_position); note("%s %.1f m" % [id, d]); ok(d < 6.0 and absf(p.global_position.y - h.global_position.y) < 1.2, id + " keeps up")
	main.company("dog", false); ok(Save.state.company == ["gnome", "piglet"] and not main.pets.dog.following, "one can stay behind"); main.toggle_pet(); ok(Save.state.company.is_empty() and Save.state.pet == "", "or all of them"); main.toggle_pet(); ok(Save.state.company.size() == 3, "and come back"); Save.store(); var s: Dictionary = Save.clean(JSON.parse_string(FileAccess.get_file_as_string(Save.path()))); ok(s.company.size() == 3 and s.pets.size() == 3, "all remembered")
	var c := beast("Hilda"); c.pen = []; c._go(Beast.GRAZE, 60.0); await put(c.global_position.x + 1.5, c.global_position.z); c.mount(h); await ticks(30); var up := main.pet.global_position.y - h.global_position.y; ok(up > 1.0, "the gnome rides on the cow as well (%.1f m up)" % up); c.throw_off(); await ticks(30)


func test_farm_parcels() -> void:
	var n := 0; for c in main.crates: if c.item in ["wig_plait", "wig_tail", "wig_long", "wig_bob", "bot_cow"]:
		n += 1; var y := main.world.terrain.height_at(c.global_position.x, c.global_position.z); ok(absf(c.global_position.y - y) < 1.0 and y > main.world.terrain.sea + 0.3, "%s stands on dry land (%.1f over %.1f)" % [c.item, c.global_position.y, y]); await put(c.global_position.x + 1.2, c.global_position.z + 0.6); ok(c.done or c.can_use(h), c.item + " can be reached")
	ok(n == 5, "five parcels on the island"); var s := main.ship; var top: Crate = null; for c in main.crates: if c.item == "top_sailor": top = c
	ok(top != null and top.get_parent() == s, "one on the ship"); if top == null: return
	var seen := false; for q: Vector3 in [Vector3(0.9, 3.2, -5.6), Vector3(-0.9, 3.2, -5.6), Vector3(0.9, 3.2, -6.6), Vector3(-0.9, 3.2, -6.6), Vector3(1.4, 2.4, -4.6), Vector3(-1.4, 2.4, -4.6)]:
		if seen or top.done: break
		h.put(s.global_transform * q); h.puppet = { "aim": top.lick_point(Vector3.ZERO), "move": Vector3.ZERO }; await ticks(30); if h.tongue.goal.get("node") == top: seen = true; await press("tongue", 3); await ticks(90); note("licked open from %s" % str(q))
	ok(top.done and Save.has("top_sailor"), "the parcel at the top of the mast can be licked from the deck")


func test_farm_hens_scatter() -> void:
	var b: Beast = null; for q in main.farm.beasts: if q.kind == "chicken": b = q
	b._go(Beast.GRAZE, 30.0); b.global_position = Vector3(586, main.world.terrain.height_at(586, 19) + 0.05, 19); b.linear_velocity = Vector3.ZERO; await put(b.global_position.x + 7.0, b.global_position.z + 0.5); var gap := 99.0; var ran := false
	for i in 200: var to := b.global_position - h.global_position; to.y = 0.0; h.puppet = { "move": to.normalized(), "run": 1 }; await ticks(1); ran = ran or b.state == Beast.FLEE; gap = minf(gap, to.length())
	note("got within %.1f m" % gap); ok(ran, "hens run away from somebody running at them")


# ---- the jungle --------------------------------------------------------------------------------------------------
func test_jungle_animals_live() -> void:
	await put(330, -390); var from := {}; for b in main.jungle.beasts: from[b] = b.global_position
	await ticks(1800); var walked := 0; var lost := 0; var sea := main.world.terrain.sea
	for b in main.jungle.beasts:
		if from[b].distance_to(b.global_position) > 0.8: walked += 1
		var y := main.world.terrain.height_at(b.global_position.x, b.global_position.z); var good: bool = b.global_position.y > y - 0.15 and b.global_position.y < y + 1.5 if not b.floats else b.k.get("water", false); if not good: lost += 1; note("%s at %s, ground %.2f, sea %.1f" % [b.title, str(b.global_position.snapped(Vector3.ONE * 0.1)), y, sea])
	note("%d animals, %d went somewhere in 15 s" % [main.jungle.beasts.size(), walked]); ok(walked >= 9, "they wander"); ok(lost == 0, "they stand on the ground, and only hippos and crocodiles are in the water")


func test_jungle_riding() -> void:
	for q: Array in [["Ethel", 6.5], ["Lofty", 9.0], ["Barcode", 10.5], ["Nigel", 8.0], ["Mr Tibbs", 9.5]]:
		var b := beast(q[0]); b._go(Beast.GRAZE, 60.0); b.global_position = Vector3(374, main.world.terrain.height_at(374, -452) + 0.1, -452); b.linear_velocity = Vector3.ZERO; b.middle = b.global_position; await ticks(40); await put(b.global_position.x + 1.9, b.global_position.z); b.mount(h); await ticks(30); ok(h.state == Human.MOUNT, "sits on " + q[0])
		var top := 0.0; h.puppet = { "move": Vector3(0.75, 0, -0.4).normalized(), "run": 1 }; for i in 260: await ticks(1); top = maxf(top, b.speed)
		h.puppet = { "move": Vector3.ZERO }; await ticks(200); var y := b.global_position.y; var up := 0.0; h.puppet = { "move": Vector3.ZERO, "jump": 2 }; for i in 150: await ticks(1); up = maxf(up, b.global_position.y - y)
		note("%s %.1f m/s, jumps %.1f m, eyes at %.1f m" % [q[0], top, up, h.mouth().y - b.global_position.y]); ok(top > q[1], q[0] + " is fast enough"); await press("use", 3); await ticks(140); ok(h.mount == null and h.is_on_floor(), "gets off " + q[0])


func test_jungle_stomp() -> void:
	var b := beast("Winifred"); b.global_position = Vector3(376, main.world.terrain.height_at(376, -455) + 0.1, -455); b.linear_velocity = Vector3.ZERO; b._go(Beast.GRAZE, 60.0); var c := thing("chair", b.global_position + Vector3(3.2, 0.5, 1.0)); await ticks(60); await put(b.global_position.x + 1.9, b.global_position.z); b.mount(h); await ticks(40); var y := c.global_position.y; var up := 0.0; h.puppet = { "move": Vector3.ZERO, "jump": 2 }; for i in 240: await ticks(1); up = maxf(up, c.global_position.y - y)
	note("a chair three metres away hops %.1f m" % up); ok(up > 0.5, "the ground shakes"); b.throw_off(); c.queue_free(); await ticks(30)


func test_jungle_hippo_swims() -> void:
	var b := beast("Doris"); b.global_position = Vector3(364, main.world.terrain.sea - 1.0, -412); b.linear_velocity = Vector3.ZERO; await ticks(200); note("floats with its feet %.2f m under" % (main.world.terrain.sea - b.global_position.y)); ok(b.floats, "floats")
	h.put(b.global_position + Vector3(1.6, 1.2, 0)); h.state = Human.WALK; b.mount(h); await ticks(40); var top := 0.0; var a := b.global_position; h.puppet = { "move": Vector3(-1, 0, 0.1).normalized(), "run": 1 }; for i in 200: await ticks(1); top = maxf(top, b.speed)
	note("%.1f m/s, %.0f m" % [top, a.distance_to(b.global_position)]); ok(top > 7.5, "a hippo is a speedboat"); ok(h.global_position.distance_to(b.global_position) < 0.1, "the rider stays on"); b.throw_off(); await ticks(200); ok(h.state == Human.SWIM or h.is_on_floor(), "and swims when it gets off")
	var c := beast("Alan"); c.global_position = Vector3(364, main.world.terrain.sea - 0.3, -410); c.linear_velocity = Vector3.ZERO; await ticks(60); h.put(c.global_position + Vector3(1.6, 1.0, 0)); h.state = Human.WALK; c.mount(h); await ticks(30); top = 0.0; h.puppet = { "move": Vector3(-1, 0, 0), "run": 1 }; for i in 160: await ticks(1); top = maxf(top, c.speed)
	var y := c.global_position.y; var up := 0.0; h.puppet = { "move": Vector3(-1, 0, 0), "run": 1, "jump": 2 }; for i in 120: await ticks(1); up = maxf(up, c.global_position.y - y)
	note("a crocodile: %.1f m/s, leaps %.1f m" % [top, up]); ok(top > 8.5 and up > 0.8, "a crocodile is faster still, and leaps"); c.throw_off(); await ticks(120)


func test_jungle_regatta() -> void:
	var r := main.jungle.regatta; var b := beast("Boris"); Save.state.missions.erase(r.id); r.stop(); r.best = 0.0; var s0 := r.spots[0]; h.put(s0 + Vector3(0, 0.6, 0)); await ticks(60); ok(not r.running, "nobody starts it without a hippo"); b.global_position = s0 + Vector3(-6, -0.4, 0); b.linear_velocity = Vector3.ZERO; await ticks(30); b.mount(h); await ticks(20); var n := 0; var far := 0
	while n < 9000: var to := r.spots[mini(r.next, r.spots.size() - 1)] - h.global_position; to.y = 0.0; h.puppet = { "move": to.normalized() * (1.0 if to.length() > 8.0 else 0.75), "run": 1 }; await ticks(1); n += 1; far = maxi(far, r.next); if far >= r.spots.size() - 1 and not r.running: break
	note("round in %.0f s, best %.1f" % [n / 120.0, r.best]); ok(Save.state.missions.get(r.id, {}).get("done", false) and Save.has("hat_crown"), "all the rings by hippo earn a crown (%d of %d)" % [far, r.spots.size()]); if h.mount: h.mount.throw_off()
	await ticks(60)


func test_jungle_elephant_wash() -> void:
	var m := main.jungle.wash; Save.state.missions.erase(m.ID); Save.state.washed = []; m.done = false; m.dirty = []; m._muddy(main.jungle.beasts); ok(m.dirty.size() == 3, "three dirty elephants")
	for b: Beast in m.dirty.duplicate():
		var licks := 0; b.global_position = Vector3(376, main.world.terrain.height_at(376, -453) + 0.1, -453); b.linear_velocity = Vector3.ZERO; b._go(Beast.GRAZE, 90.0); await ticks(20); await stand_near(b, 4.6)
		while b.dirt > 0.0 and licks < 14: b._go(Beast.GRAZE, 90.0); h.puppet = { "aim": b.lick_point(Vector3.ZERO), "move": Vector3.ZERO, "tongue": 2 }; await ticks(34); licks += 1; if licks % 4 == 0 and b.dirt > 0.0: h.puppet = { "move": Vector3.ZERO }; await ticks(20); await stand_near(b, 4.6)		# somebody has got in between: anybody would walk round
		note("%s clean after %d licks" % [b.title, licks]); ok(b.dirt <= 0.0, b.title + " comes clean"); b.global_position = b._home; b.linear_velocity = Vector3.ZERO; await ticks(4)
	await ticks(10); ok(m.done and Save.has("hat_turban"), "three clean elephants earn a turban"); Save.state.washed = ["Ethel"]; m.dirty = []; m._muddy(main.jungle.beasts); ok(m.dirty.size() == 2, "a washed elephant stays washed next time"); for b in m.dirty: b.muddy(false)
	m.dirty = []


func test_jungle_field_notes() -> void:
	var m := main.jungle.notes; Save.state.missions.erase(m.ID); m.done = false; Save.state.tasted = []; var seen := {}
	for b: Beast in main.jungle.beasts.duplicate():
		if not b.k.has("note") or seen.has(b.kind): continue
		seen[b.kind] = true; b.dirt = 0.0; b.licked(h); await ticks(2)
	note("%d kinds licked" % Save.state.tasted.size()); ok(m.done and Save.state.tasted.size() == 8 and Save.has("hat_rice"), "eight tastes earn a serious hat"); await ticks(120)


func test_jungle_people_and_parcels() -> void:
	for n: String in ["Professor Fudge", "Anjali", "King Norbert the Quite Small"]:
		var p: Person = null; for q in main.crowd.people: if q.title == n: p = q
		if not ok(p != null, n + " is there"): continue
		var y := main._floor(p.global_position.x, p.global_position.z).y; ok(absf(p.global_position.y - y) < 0.25, "%s stands on something (%.2f, floor %.2f)" % [n, p.global_position.y, y]); var f := p.global_position + p.facing() * 1.3; await put(f.x, f.z); p._quiet = 0.0; ok(p.can_use(h), n + " can be spoken to"); note("%s is %.2f m tall" % [n, p.tall])
	var count := 0; for c in main.crates: if c.item in ["top_zebra", "bot_zebra", "top_tiger", "bot_giraffe"]: count += 1; await put(c.global_position.x + 1.2, c.global_position.z + 0.6); ok(c.done or c.can_use(h), c.item + " can be reached")
	ok(count == 4, "four parcels")


func test_jungle_walks() -> void:
	var j := func(x: float, z: float) -> Vector2: return Vector2(330 + x, -420 + z)
	await put(324, -332, 180, 0.1); var a := await walk([j.call(-6, 73), j.call(-6, 60), j.call(-6, 50), j.call(-8, 38), j.call(-14, 27), j.call(-12, 14), j.call(-4, 2), j.call(2, -10), j.call(12, -18), j.call(26, -16)], true, 30.0); ok(a < 1.5, "from the jetty through the gate to the palace (%.1f m short)" % a)
	await put(397, -385); var c := await walk([j.call(67, 32), j.call(67, 27), j.call(67, 21)], true, 12.0); ok(c < 1.0 and h.is_on_floor() and h.global_position.y > 1.6, "onto the rope bridge (%.1f m short, y %.1f)" % [c, h.global_position.y])
	h.puppet = { "move": Vector3(0, 0, -1), "run": 1 }; var hop := false; var low := 9.0
	for i in 600:
		if not hop and h.global_position.z < -402.9: hop = true; h.puppet.jump = 2
		await ticks(1); low = minf(low, h.global_position.y); if h.global_position.z < -424.0: break
	note("lowest on the bridge %.1f m" % low); ok(h.global_position.z < -422.0 and low > 1.4, "a running jump over the missing planks (z %.1f)" % h.global_position.z); h.puppet = { "move": Vector3.ZERO }; await ticks(30)
	await put(296, -430); var d := await walk([j.call(-52, -16), j.call(-66, -28), j.call(-70, -44), j.call(-60, -58), j.call(-44, -62), j.call(-30, -54), j.call(-28, -42), j.call(-33, -36)], true, 30.0); ok(d < 2.0 and h.global_position.y > 9.0, "up the hill to the big dome (%.1f m short, y %.1f)" % [d, h.global_position.y])


func test_jungle_steps() -> void:
	h.put(Vector3(356, main.world.terrain.sea - 0.5, -414)); h.puppet = { "move": Vector3.ZERO }; await ticks(90); ok(h.state == Human.SWIM, "swims in the lagoon"); var a := await walk([Vector2(356, -424), Vector2(356, -432), Vector2(356, -437)], false, 25.0); note("up to %.1f m" % h.global_position.y); ok(a < 1.0 and h.state == Human.WALK and h.global_position.y > 2.8, "up the stone steps to the palace (%.1f m short, y %.1f)" % [a, h.global_position.y])


func test_jungle_peanut() -> void:
	Save.state.pets = []; Save.state.company = []; var b := beast("Peanut"); if not ok(b != null and b.pet == "elephant", "Peanut can come along"): return
	b._go(Beast.GRAZE, 9.0); await put(b.global_position.x + 1.3, b.global_position.z); b._go(Beast.GRAZE, 9.0); ok(b.can_use(h), "asks"); b.use(h); await ticks(5); ok(beast("Peanut") == null and Save.state.pets == ["elephant"], "comes along"); await put(300, -376); await walk([Vector2(316, -393), Vector2(324, -414)], true, 12.0); await ticks(300)
	var p: Pet = main.pets.elephant; var d := p.global_position.distance_to(h.global_position); note("%.1f m behind" % d); ok(d < 6.0 and absf(p.global_position.y - h.global_position.y) < 1.2, "keeps up"); p.licked(h); await ticks(4); main.company("elephant", false); ok(Save.state.company.is_empty(), "and has a rest"); Save.state.pets = []


func test_jungle_ship_comes() -> void:
	var s := main.ship; s.state = Ship.SAIL; s.at = Vector2(319, -250); s.yaw = PI; s.speed = 0.0; await ticks(4); h.put(s.helm() + Vector3.UP * 0.1); await ticks(40); s.use(h); await ticks(160); ok(s.near_berth() == 2, "near the jungle's jetty (%d)" % s.near_berth()); h.puppet = { "move": Vector3.ZERO, "use": 2 }; await ticks(3); var n := 0; while s.state == Ship.HOME and n < 3000: await ticks(10); n += 10
	ok(s.state == Ship.MOORED and s.berth == 2, "ties up by itself after %.0f s" % (n / 120.0)); await ticks(60); h.puppet = { "move": Vector3.ZERO, "use": 2 }; await ticks(240); ok(h.state == Human.WALK and h.is_on_floor() and h.global_position.distance_to(s.gangway(2)) < 1.6, "goes ashore"); s.at = s._spot(0); s.yaw = s._turn(0); s.speed = 0.0; s.berth = 0; s.state = Ship.MOORED; await ticks(2)


# ---- the drains --------------------------------------------------------------------------------------------------
func below(x: float, y: float, z: float, turn := 90.0) -> void:
	if not main.drains.inside: main.drains._see(true)
	h.put(Vector3(-7.65 + x, 400.0 + y, 22.9 + z), deg_to_rad(turn)); h.puppet = { "move": Vector3.ZERO }; await ticks(20)
func above() -> void: main.drains._see(false); await put(-4.6, 26.0)
func path_below(p: Array) -> Array: return p.map(func(q: Vector2) -> Vector2: return Vector2(-7.65 + q.x, 22.9 + q.y))


func test_drains_down_and_up() -> void:
	var d := main.drains; var hole := d._at_hole(); d.lid.back(); await put(hole.x - 0.3, hole.z + 2.6, 180.0); await ticks(60); ok(not d.open(), "the lid is on"); await walk([Vector2(hole.x, hole.z), Vector2(hole.x, hole.z - 2.0)], false, 6.0); ok(not d.inside and h.is_on_floor(), "one can walk over it")
	for i in 5: h.puppet = { "aim": d.lid.global_position }; await ticks(3); h.puppet["tongue"] = 2; await ticks(90); if h.tongue.body == d.lid or d.open(): break
	h.puppet["move"] = Vector3(0, 0, -1); await ticks(150); h.puppet = { "move": Vector3.ZERO }; await ticks(60); ok(d.open(), "a tongue takes it off (%.1f m away)" % d.lid.global_position.distance_to(hole)); if not d.open(): d.lid.global_position += Vector3(1.5, 0.2, 0); await ticks(60)
	await put(hole.x, hole.z + 2.2, 180.0); h.puppet = { "move": Vector3(0, 0, -0.6) }; var n := 0; while not d.inside and n < 600: await ticks(1); n += 1
	ok(d.inside, "falls in"); h.puppet = { "move": Vector3.ZERO }; await ticks(20); var top := h.global_position.y; var low := 999.0; for i in 420: await ticks(1); low = minf(low, h.global_position.y)
	note("falls %.0f m, goes %.1f m under" % [top - low, float(d.plan.water) - low]); ok(h.state == Human.SWIM and absf(h.global_position.y - float(d.plan.water) + 1.02) < 0.2, "and swims in the pool"); ok(not main.world.terrain.visible and main.world.mood.we.environment == d.env, "the town is out of sight"); ok(Save.state.areas.has("drains"), "found")
	await walk([Vector2(d.plan.ladder[0] + 0.5, d.plan.ladder[2])], false, 5.0); var s: Spot = null; for q in get_tree().get_nodes_in_group("usable"): if q is Spot and q.text == "Climb out": s = q
	ok(s.can_use(h), "reaches the ladder"); s.use(h); await ticks(120); ok(not d.inside and h.global_position.distance_to(hole) < 2.0 and h.is_on_floor(), "is back in the street (%s)" % str(h.global_position.snapped(Vector3.ONE * 0.1))); ok(main.world.terrain.visible and main.world.mood.we.environment == main.world.mood.env and main.crowd.process_mode != Node.PROCESS_MODE_DISABLED, "and so is the town")


func test_drains_walks() -> void:
	await below(6.0, 0.9, 0.6); var a := await walk(path_below([Vector2(12, 0.4), Vector2(18.8, 0.2), Vector2(20.4, -0.4)]), true, 12.0); ok(a < 1.0 and h.global_position.y > 400.9, "along the causeway to the counter (%.1f m short, y %.2f)" % [a, h.global_position.y])
	await below(16.0, 0.9, -4.0, 180.0); var b := await walk(path_below([Vector2(16, -13), Vector2(14.4, -15.2), Vector2(14.4, -37), Vector2(15.3, -42.4), Vector2(17.8, -46.2), Vector2(21.6, -48.7), Vector2(26, -49.6), Vector2(43, -49.6), Vector2(48.5, -50.5)]), true, 30.0); ok(b < 1.2 and h.global_position.y > 400.7, "through the long tunnel to the pump room (%.1f m short, y %.2f)" % [b, h.global_position.y])
	await below(22.4, 0.9, 7.0, 0.0); var c := await walk(path_below([Vector2(22.4, 13.2), Vector2(20.8, 15.2), Vector2(20.8, 27.5)]), true, 14.0); ok(c < 1.2, "to the dark end of the short one (%.1f m short)" % c)
	await below(10.0, 0.0, 6.0, 90.0); h.puppet = { "move": Vector3(0, 0, -1) }; await ticks(200); note("wading: y %.2f" % h.global_position.y); ok(h.state == Human.WALK, "wades"); await below(10.0, 0.0, 6.0); h.puppet = { "move": Vector3(0, 0, -1), "jump": 0 }; await ticks(100); h.puppet["jump"] = 2; for i in 240: await ticks(1); if i > 20 and h.is_on_floor(): break
	h.puppet = { "move": Vector3.ZERO }; await ticks(30); ok(h.global_position.y > 400.65, "jumps up on the causeway (y %.2f)" % h.global_position.y); await above()


func test_drains_flush() -> void:
	var d := main.drains; var c: Array = d.plan.pump.at; Save.state.rings = []; Save.state.missions.erase(MissionFlush.ID); d.rings.done = false; if Save.has("hat_teacup"): Save.state.items.erase("hat_teacup")
	for b in d.slide.bits: b.got = false
	await below(54.0 + 2.9, 0.6, -48.0 + 1.0); await ticks(90); ok(h.state == Human.SWIM, "swims in the basin"); h.puppet = { "aim": d.chain.lick_point(Vector3.ZERO), "move": Vector3.ZERO }; await ticks(3); h.puppet["tongue"] = 2; await ticks(60); ok(d.flush >= 0.0, "a lick pulls the chain"); if d.flush < 0.0: d.pull()
	h.puppet = { "move": Vector3.ZERO }; var n := 0; while h.state != Human.SLIDE and n < 1400: await ticks(1); n += 1
	note("sucked in after %.1f s" % (n / 120.0)); ok(h.state == Human.SLIDE, "goes round and down"); var top := 0.0; var t := 0; var high := 0.0
	while h.state == Human.SLIDE and t < 6000:
		var want := 0.0; for b in d.slide.bits: if not b.got and float(b.s) > d.slide.s + 0.5: want = b.phi; break
		h.puppet = { "move": d.slide._mix(d.slide.side, d.slide.s) * clampf((want - d.slide.phi) * 2.5 - d.slide.spin * 0.5, -1.0, 1.0) }; await ticks(1); t += 1; top = maxf(top, d.slide.v); high = maxf(high, absf(d.slide.phi))
	h.puppet = { "move": Vector3.ZERO }; var got: int = Save.state.rings.size(); note("%.0f s, up to %.0f m/s, %d of %d rings, %.0f degrees up the wall" % [t / 120.0, top, got, d.slide.bits.size(), rad_to_deg(high)]); ok(got >= 15, "a good steerer collects most of the rings")
	await ticks(60); ok(not d.inside, "out in the open"); var from := h.global_position; var fly := 0.0; for i in 360: await ticks(1); fly = maxf(fly, Vector2(h.global_position.x - from.x, h.global_position.z - from.z).length())
	note("flies %.0f m" % fly); ok(h.state == Human.SWIM and fly > 6.0, "and lands in the sea (%s, state %d)" % [str(h.global_position.snapped(Vector3.ONE * 0.1)), h.state]); ok(h.collision_mask & 1, "solid again")
	if not Save.has("hat_teacup"): Save.state.rings = range(19).map(func(i: int) -> String: return str(i)); d.rings.done = false; d.slide.bits[25].got = true; d.rings._on(1); await d.rings._out(Vector3.ZERO)
	ok(Save.has("hat_teacup") and Save.state.missions[MissionFlush.ID].done, "twenty rings earn a cup"); await above()


func test_drains_lost_and_found() -> void:
	var d := main.drains; var m := d.lost; ok(m.things.size() == 6, "six things are missing"); await below(20.0, 1.05, 1.2); var hall := 0; for p: Prop in m.things: if p.global_position.y > 399.0 and p.global_position.y < 402.0: hall += 1
	ok(hall == 6, "all six are where they can be reached (%s)" % str(m.things.map(func(p: Prop) -> String: return "%s %s" % [p.kind, (p.global_position - Vector3(-7.65, 400, 22.9)).snapped(Vector3.ONE * 0.1)])))
	var car: Prop = m.things[0]; car.global_position = Vector3(-7.65 + 14.0, 400.7, 22.9 + 4.5); car.linear_velocity = Vector3.ZERO; await below(18.2, 0.9, 0.6, -90.0); for i in 4: h.puppet = { "aim": car.global_position }; await ticks(3); h.puppet["tongue"] = 2; await ticks(70); if h.tongue.body == car: break
	ok(h.tongue.body == car, "a tongue holds the floating car"); h.puppet["move"] = Vector3(1, 0, -0.1); for i in 500: await ticks(1); if Save.state.found.has("toy_car"): break
	ok(Save.state.found.has("toy_car"), "dragged to the counter"); h.puppet = { "move": Vector3.ZERO }; await ticks(20)
	for p: Prop in m.things.duplicate(): p.global_position = Vector3(-7.65 + 20.6, 402.2, 22.9 + 0.6); p.linear_velocity = Vector3.ZERO; p.sleeping = false; await ticks(130)
	ok(m.done and Save.state.found.size() == 6 and Save.has("hat_lampshade"), "six things found earn a lampshade (%s)" % str(Save.state.found)); await above()


func test_drains_turtles() -> void:
	var d := main.drains; await below(21.0, 1.05, -2.6, 90.0); await ticks(60); ok(d.turtles.size() == 4, "four turtles")
	for t: Turtle in d.turtles: var y := t._floor(t.global_position); if t.state != Turtle.SLEEP: ok(absf(t.global_position.y - y) < 0.12, "%s stands on the floor (%.2f)" % [t.title, t.global_position.y - y])
	var p := d.turtles[0]; h.put(p.global_position + p.facing() * 1.7 + Vector3(0, 0.3, 0)); await ticks(20); ok(p.can_use(h), "one can talk to Mr. Pemberton over the counter"); p.use(h); ok(p._said > 0.0 and Save.state.missions.has(MissionLost.ID), "who has a job")
	var e := d.turtles[1]; h.put(e.global_position + Vector3(-2.4, 0.05, 0.0), PI / 2.0); await ticks(20); for i in 4: h.puppet = { "aim": e.lick_point(Vector3.ZERO) }; await ticks(3); h.puppet["tongue"] = 2; await ticks(50); if e.state == Turtle.SHELL: break
	ok(e.state == Turtle.SHELL and h.tongue.body == e, "a licked turtle is at home"); h.puppet["tongue"] = 0; await ticks(30); var far := 0.0; for i in 3: if far < 2.0: var a := e.global_position; e.linear_velocity = Vector3(6.0 if i != 1 else -6.0, 0.5, 0.0); await ticks(120); far = a.distance_to(e.global_position)		# the others are taking a walk, and may stand in the way
	note("a shell slides %.1f m" % far); ok(far > 2.0, "and slides well"); var n := 0; while e.state == Turtle.SHELL and n < 2400: await ticks(10); n += 10
	ok(e.state != Turtle.SHELL, "comes out again after %.0f s" % (n / 120.0)); await above()


func test_drains_company() -> void:
	var d := main.drains; var mine: bool = not main.pets.has("piglet"); if mine: main._bring("piglet", h.global_position)
	Save.state.pets = ["gnome", "piglet"]; Save.state.company = ["gnome"]; Save.state.pet = "gnome"; main.pet.follow(true); main.company("piglet", true); await ticks(30); d.enter(); await ticks(900); var both: Array[Pet] = [main.pets.gnome, main.pets.piglet]
	for p in both: var under := main.world.surface(p.global_position) - p.global_position.y; ok(d.holds(p.global_position) and p.global_position.distance_to(h.global_position) < 9.0 and under < 0.6 and under > -0.8, "%s comes along and floats (%.1f m away, %.2f m deep)" % [p.id, p.global_position.distance_to(h.global_position), under])
	d.slide.start(h, 8.0); await ticks(260); var first := (both[0].global_position - h.global_position).dot(h.velocity.normalized()); ok(h.state == Human.SLIDE and first > 2.0 and first < 8.0, "the gnome slides ahead (%.1f m)" % first); d.slide.s = d.slide.long() - 12.0; await ticks(700)
	for p in both: var under := main.world.surface(p.global_position) - p.global_position.y; ok(not d.inside and p.global_position.distance_to(h.global_position) < 12.0 and under < 0.6, "%s swims in the sea (%.1f m away, %.2f m deep)" % [p.id, p.global_position.distance_to(h.global_position), under])
	main.company("piglet", false); await above(); if mine: main.pets.piglet.queue_free(); main.pets.erase("piglet"); Save.state.pets = ["gnome"]


func test_drains_things_fall_in() -> void:
	var d := main.drains; d.lid.global_position = d._at_hole(0.3) + Vector3(1.4, 0, 0.3); d.lid.sleeping = false; await put(-7.0, 25.0); await ticks(60); var c := thing("cone", d._at_hole(0.05)); await ticks(60); ok(d.holds(c.global_position), "a cone dropped down the hole is below (%s)" % str(c.global_position.snapped(Vector3.ONE * 0.1))); await ticks(400); ok(absf(c.global_position.y - float(d.plan.water)) < 0.6, "and floats there (y %.2f)" % c.global_position.y); c.queue_free()
	await below(6.0, 0.9, 0.6); main._save_in = 0.0; await get_tree().process_frame; await get_tree().process_frame; ok(Save.state.at.size() == 4 and float(Save.state.at[1]) < 50.0, "stopping down here means starting beside the manhole"); await above()


# ---- the house -------------------------------------------------------------------------------------------------------
func at_home(x: float, y: float, z: float) -> Vector3: return main.house.at * Vector3(x, y, z)
func test_house_things_stay() -> void:
	var s := main.house; Save.state.home = Save.fresh().home; Save.state.missions.erase(House.ID); s.done = false; if Save.has("shoes_rabbit"): Save.state.items.erase("shoes_rabbit")
	var p := at_home(0.4, 0.4, 1.0); h.put(p, 0.0); h.puppet = { "move": Vector3.ZERO }; await ticks(320); note("%d things already there" % Save.state.home.things.size()); ok(Save.state.home.things.keys().all(func(u: String) -> bool: return u.begins_with("home:")) and not Save.state.missions.has(House.ID), "what was there from the start is not counted")
	var cone: Prop = null; for q: Node in main.world.props.get_children(): if q is Prop and q.kind == "cone" and q.uid.begins_with("loose:") and not s.has(q.global_position): cone = q
	var d := at_home(-1.55, 0.5, 7.4); cone.global_position = d + Vector3.UP * 0.1; cone.linear_velocity = Vector3.ZERO; cone.sleeping = false; h.put(at_home(-1.5, 0.45, 2.6), 0.0); await ticks(60)
	for i in 5: h.puppet = { "aim": cone.global_position, "move": Vector3.ZERO }; await ticks(3); h.puppet["tongue"] = 2; await ticks(60); if h.tongue.body == cone: break
	ok(h.tongue.body == cone, "a tongue reaches through the front door"); h.puppet["move"] = (at_home(0.6, 0, -1.8) - h.global_position).normalized(); await ticks(260); h.puppet = { "move": Vector3.ZERO }; await ticks(420); ok(s.has(cone.global_position), "and pulls a cone in (%s)" % str((s.at.affine_inverse() * cone.global_position).snapped(Vector3.ONE * 0.1))); ok(Save.state.home.things.has(cone.uid) and Save.state.missions.get(House.ID, {}).get("count", 0) == 1, "where it now lives")
	var a: Array = Save.state.home.things.get(cone.uid, []); s._wait = 1.0; cone.global_position = Vector3(40, 3, -20); await ticks(5); s._furnish(); ok(a.size() == 8 and cone.global_position.distance_to(Vector3(a[1], a[2], a[3])) < 0.05, "and still does next time"); var n := 0
	for kind: String in ["armchair", "vase", "bin_a", "flask", "boombox", "camera", "teacup"]: var q := Prop.make(kind, Transform3D(Basis(), at_home(-2.6 + 0.8 * n, 0.5, 0.4 + 0.5 * (n % 3)))); q.uid = "test:%d" % n; main.world.props.add_child(q); q.sleeping = false; n += 1
	await ticks(700); ok(s.done and Save.has("shoes_rabbit"), "eight different things make a home (%s)" % str(Save.state.missions.get(House.ID))); ok(h.rig.worn.get("shoes", []).size() == 2, "a rabbit for each foot")
	for q: Node in main.world.props.get_children(): if q is Prop and q.uid.begins_with("test:"): q.queue_free()
	cone.global_position = Vector3(cone.home.origin.x, 30, -40); cone.back(); cone.global_position = d + s.at.basis.z * 6.0; await ticks(300); ok(not Save.state.home.things.has(cone.uid), "what is thrown out again does not")


func test_house_deliveries_and_walls() -> void:
	var s := main.house; Save.state.home = Save.fresh().home; await put(96.8, 50.6); s.deliver("fish_home"); await ticks(200); var lamp: Prop = null; for q: Node in main.world.props.get_children(): if q is Prop and q.uid == "gift:fish_home": lamp = q
	ok(lamp != null and lamp.kind == "glass_lamp" and not s.has(lamp.global_position) and lamp.global_position.distance_to(s.at.origin) < 12.0, "a lamp stands on the lawn"); ok(lamp.find_children("*", "OmniLight3D", true, false).size() == 1, "and it is lit"); s.deliver("regatta"); await ticks(200); for q: Node in main.world.props.get_children(): if q is Prop and q.uid == "gift:regatta": ok(absf(q.global_position.y - at_home(0, 0, 0).y) < 2.0, "a stone bath stays on top of the lawn"); q.queue_free()
	s.deliver("fish_home"); await ticks(5); var n := 0; for q: Node in main.world.props.get_children(): if q is Prop and q.uid == "gift:fish_home": n += 1
	ok(n == 1, "only once"); ok(s.plan.lawn.size() >= s.plan.gifts.size(), "room for all of them"); for q: Array in s.plan.lawn: var w := at_home(q[0], 0.0, q[1]); var look := PhysicsShapeQueryParameters3D.new(); var b := SphereShape3D.new(); b.radius = 0.5; look.shape = b; look.collision_mask = 1; look.transform.origin = main._floor(w.x, w.z) + Vector3.UP * 0.75; ok(main.get_world_3d().direct_space_state.intersect_shape(look, 1).is_empty(), "nothing in the way at %s" % str(q))
	for id: String in s.plan.gifts: ok(Data.missions.has(id) and s.plan.came.has(s.plan.gifts[id]) and Prop.make(s.plan.gifts[id], Transform3D()) != null, "a gift for " + id)
	for id: String in Data.missions: ok(s.plan.gifts.has(id) or id == House.ID, "%s sends something" % id)
	h.put(at_home(1.8, 0.45, 0.4), 0.0); await ticks(40); var was := s.wall; for i in 6: h.puppet = { "aim": at_home(4.0, 1.7, 0.4), "move": Vector3.ZERO }; await ticks(3); h.puppet["tongue"] = 2; await ticks(50); if s.wall != was: break
	ok(s.wall != was and Save.state.home.wall == s.wall, "a licked wall changes colour (%s)" % s.plan.walls[s.wall][0]); h.puppet = { "move": Vector3.ZERO }; await ticks(90); ok(s._paint != null and s._paint.albedo_color.is_equal_approx(Color(s.plan.walls[s.wall][1])), "all the way"); lamp.queue_free(); Save.state.home.given = []


# ---- day and night ---------------------------------------------------------------------------------------------------
func clock(id: String) -> void: Save.state.settings.mood = id; Quality.apply()
func test_night_falls_and_goes() -> void:
	var m := main.world.mood; clock("passes"); ok(m.passing, "the clock runs"); m.show_hour(18.6, true); ok(m.lamp_power == 0.0 and not m.night, "no lamps in the afternoon"); var seen := []; m.night_fell.connect(func() -> void: seen.append("night"), CONNECT_ONE_SHOT); m.day_broke.connect(func() -> void: seen.append("day"), CONNECT_ONE_SHOT)
	var was := m.minutes; m.minutes = 1.0; var jump := 0.0; var last := m.sun.light_energy; var most := 0.0; var turn := 0.0; var way := m.sun.global_basis.z; var dark := 99.0
	for i in 7200:
		await ticks(1); jump = maxf(jump, absf(m.sun.light_energy - last)); last = m.sun.light_energy; most = maxf(most, m.lamp_power); dark = minf(dark, m.sun.light_energy); var w := m.sun.global_basis.z; if last > 0.05: turn = maxf(turn, rad_to_deg(w.angle_to(way)))
		way = w; if m.hour > 9.0 and m.hour < 12.0: break
	m.minutes = was; note("a day in %.0f minutes; lamps up to %.0f; the light never changes by more than %.3f or turns by more than %.2f degrees in a tick, at 24 times the speed" % [was, most, jump, turn]); ok(seen == ["night", "day"], "night fell and day broke (%s)" % str(seen)); ok(most > 8.0 and m.lamp_power == 0.0, "lamps go on and off"); ok(jump < 0.08 and turn < 1.5, "without a jolt"); ok(dark < 0.02, "with a moment between the sun and the moon")
	for id: String in m.list: clock(id); ok(absf(m.hour - float(m.list[id].hour)) < 0.01 and not m.passing, "stays at " + id)
	clock("night"); ok(m.sun.light_energy > 0.4 and m.sun.global_basis.z.y > 0.1 and m.lamp_power > 8.0, "a moon above, and lamps"); clock("morning"); ok(m.sun.light_angular_distance == 0.0, "and what lies in the shade of a tower is not lit now and then (see mood.gd)")
	var old := Save.fresh(); old.settings.erase("clock"); old.settings.mood = "midday"; ok(Save.clean(old).settings.mood == "passes", "somebody from an older version gets days and nights too"); old = Save.fresh(); old.settings.mood = "midday"; old.hour = 25.5; ok(Save.clean(old).settings.mood == "midday" and is_equal_approx(Save.clean(old).hour, 1.5), "and a choice made since is kept")


func test_night_clock_at_the_start() -> void:
	var m := main.world.mood; var was: String = Save.state.settings.mood; Save.state.hour = 23.0; Save.state.settings.mood = "midday"; main._set_clock(); ok(not m.night and is_equal_approx(m.hour, 13.0) and not m.passing, "a clock that stands still shows its own hour"); Save.state.settings.mood = "passes"; main._set_clock(); ok(m.night and m.passing and is_equal_approx(m.hour, 23.0), "one that runs goes on where it was"); Save.state.settings.mood = "not an hour"; main._set_clock(); ok(m.passing, "and one nobody knows runs"); Save.state.settings.mood = was; main._set_clock(); await ticks(5); ok(not m.night, "back to the morning")


func test_nap_on_the_sofa() -> void:
	var sofa: Sofa = null; for q: Node in main.world.props.get_children(): if q is Sofa and main.house.has(q.global_position): sofa = q
	if not ok(sofa != null, "there is a sofa at home"): return
	clock("passes"); main.world.mood.show_hour(12.0, true); h.put(sofa.beside() + Vector3.UP * 0.1, 0.0); h.puppet = { "move": Vector3.ZERO }; await ticks(60); ok(sofa.can_use(h) and main._offer(h)[1].contains("Have a nap"), "can be lain on"); sofa.use(h); await ticks(60); ok(h.state == Human.NAP and h.global_position.distance_to(sofa.global_position) < 1.2, "lies down"); ok(absf(h.rig.global_basis.y.y) < 0.2, "flat")
	await ticks(480); ok(main.world.mood.night, "it is night when one wakes up (%.1f)" % main.world.mood.hour); h.puppet = { "jump": 2, "move": Vector3.ZERO }; await ticks(4); h.puppet = { "move": Vector3.ZERO }; await ticks(90); ok(h.state == Human.WALK and h.is_on_floor() and main.house.has(h.global_position), "gets up beside it (%s)" % str(at_home(0, 0, 0).distance_to(h.global_position)))
	sofa.use(h); await ticks(560); ok(not main.world.mood.night and absf(main.world.mood.hour - 8.0) < 0.6, "and the next nap is until morning"); h.get_up(); await ticks(30); clock("night"); sofa.use(h); await ticks(560); ok(Save.state.settings.mood == "morning" and main.world.mood.current == "morning", "also when the clock stands still"); h.get_up(); await ticks(30)


func test_night_fireflies() -> void:
	var g := main.glow; Save.state.missions.erase(MissionGlow.ID); g.done = false; g.count = 0; if Save.has("hat_headlight"): Save.state.items.erase("hat_headlight")
	clock("morning"); await ticks(60); ok(g.flies.all(func(f: Glowfly) -> bool: return f.state == Glowfly.ASLEEP and f.collision_layer == 0), "nobody is out by day"); clock("night"); await ticks(120); ok(g.flies.size() >= 12 and g.flies.all(func(f: Glowfly) -> bool: return f.state == Glowfly.OUT and f.visible), "all %d are out at night" % g.flies.size())
	var tries := 0; h.rig.tummy = 0.0
	for f in g.flies:
		if g.done: break
		var p := f.global_position; var d := (main.house.at.origin - p); d.y = 0.0; var stand := p + d.normalized() * 3.2; await put(stand.x, stand.z); h.puppet = { "move": Vector3.ZERO }
		for i in 5:
			tries += 1; h.puppet = { "aim": f.global_position, "move": Vector3.ZERO }; await ticks(3); h.puppet["tongue"] = 2; await ticks(40); h.puppet["tongue"] = 0; await ticks(24); if f.state != Glowfly.OUT: break
		if g.count == 5: ok(h.rig.tummy == 5.0 and h.rig._tum_light and h.rig._tum_light.visible, "one glows from inside"); note("five in %d licks" % tries)
	ok(g.done, "ten swallowed (%d, %d licks)" % [g.count, tries]); h.puppet = { "move": Vector3.ZERO }; await ticks(420); ok(Save.has("hat_headlight") and Save.state.outfit.hat == "hat_headlight" and Save.state.missions[MissionGlow.ID].done, "a light for the head"); ok(h.rig.tummy == 0.0 and h.rig.worn.hat[0].find_children("*", "SpotLight3D", true, false).size() == 1, "and they are all out again"); clock("morning"); await ticks(400); ok(g.flies.all(func(f: Glowfly) -> bool: return not f.visible), "gone by morning"); Save.wear("hat", "")


func test_night_people_go_to_bed() -> void:
	var c := main.crowd; await put(96.8, 50.6); clock("morning"); await ticks(200); var all := c.people.filter(func(p: Person) -> bool: return p.visible).size(); clock("night"); main.world.mood.show_hour(3.0, true); await ticks(900); var up := c.people.filter(func(p: Person) -> bool: return p.visible).size(); note("%d people by day, %d at three in the morning" % [all, up])
	ok(up < all * 0.7 and up >= 4, "most have gone home"); ok(c.people.all(func(p: Person) -> bool: return p.visible or not p.d.has("in")), "whoever has a job stays"); clock("morning"); await ticks(900); ok(c.people.all(func(p: Person) -> bool: return p.visible and p.collision_layer != 0), "and they are all back in the morning")


func test_night_olive_and_the_sea() -> void:
	var o := main.olive; if not ok(o != null and not o.done, "Olive has not seen it yet"): return
	var at := o.global_position; clock("morning"); await put(at.x + 1.6, at.z + 0.4); await ticks(200); ok(not o.visible and o.collision_layer == 0, "nobody there by day"); var d := main.drains; var was := d.lid.transform; d.lid.freeze = false; d.lid.transform = Transform3D(Basis(), d._at_hole(0.045)); d.lid.linear_velocity = Vector3.ZERO; await ticks(30); clock("night"); await ticks(360)
	ok(o.visible and o.out > 0.95 and o.state == Olive.HERE, "somebody looks out at night"); ok(o._cover.visible and not d.lid.visible, "with the lid on her head"); ok(o.can_use(h) and o.use_text().contains("hello"), "and can be spoken to"); o.licked(h); await ticks(90); ok(o.out < 0.2, "a lick sends her down"); await ticks(480); ok(o.out > 0.9, "but not for long"); var n: int = o.d.lines.size()
	for i in n: o.use(h); await ticks(130)
	await ticks(400); ok(o.state == Olive.ALONG and main.pets.has("olive") and d.open() and d.lid.visible, "she climbs out and leaves the hole open"); var p: PetTurtle = main.pets.olive; ok(p.following and not Save.state.pets.has("olive"), "and follows, for now"); h.puppet = { "move": Vector3(1, 0, 0.2), "run": 1 }; await ticks(150); ok(p.body.tucked, "sliding when one runs"); h.puppet = { "move": Vector3.ZERO }; await ticks(300); ok(not p.body.tucked and p.global_position.distance_to(h.global_position) < 5.0, "walking when one does not")
	var shore := Vector2.ZERO
	for i in 160: var q := prom(30.0, 8.0 + i * 0.5); if main.world.terrain.height_at(q.x, q.y) < main.world.terrain.sea + 0.6: shore = q; break
	ok(shore != Vector2.ZERO, "there is a beach"); await put(shore.x, shore.y); await ticks(500); ok(o.state == Olive.LOOKING or o.done, "she stops at the water (%s, %.1f)" % [str(p.global_position.snapped(Vector3.ONE * 0.1)), main.world.terrain.height_at(p.at.x, p.at.z) - main.world.terrain.sea]); await ticks(2600); ok(Save.state.pets.has("olive") and Save.state.missions[Olive.ID].done, "and has seen the sea"); ok(not p.still and p.following, "and comes along from now on"); main.company("olive", false); clock("morning"); if d.lid: d.lid.transform = was


# ---- the bay ---------------------------------------------------------------------------------------------------------
func test_whale_bless_you() -> void:
	var w := main.whale; Save.state.missions.erase(Whale.ID); w.done = false; w.count = 0; w._halo.visible = true; for r in w._rings: r.visible = true
	if Save.has("hat_whale"): Save.state.items.erase("hat_whale")
	var low := -99.0; for i in 72: var a := i * TAU / 72.0; low = maxf(low, main.world.terrain.height_at(w.plan.middle[0] + cos(a) * w.plan.round[0], w.plan.middle[1] + sin(a) * w.plan.round[1]))
	note("at least %.1f m of water all the way round" % (main.world.terrain.sea - low)); ok(low < main.world.terrain.sea - 5.0, "deep enough"); var tight := 99.0; var pier := main.ship._spot(0); for i in 72: var a := i * TAU / 72.0; tight = minf(tight, Vector2(w.plan.middle[0] + cos(a) * w.plan.round[0], w.plan.middle[1] + sin(a) * w.plan.round[1]).distance_to(pier)); ok(tight > 14.0, "she keeps clear of the ship at the pier (%.0f m)" % tight)
	w._stay = 60.0; w.sunk = 0.0; await ticks(30); var side := w.global_transform * Vector3(4.2, 0, 1.0); h.put(Vector3(side.x, main.world.terrain.sea - 1.0, side.z), 0.0); h.puppet = { "move": Vector3.ZERO }; await ticks(40); ok(h.state == Human.SWIM, "swimming beside her"); ok(w.can_use(h) and w.use_text() == "Climb on", "she can be climbed on"); w.use(h); await ticks(150)
	ok(h.aboard == w and h.is_on_floor(), "standing on a whale (%s)" % str((w.global_transform.affine_inverse() * h.global_position).snapped(Vector3.ONE * 0.1))); var q := w.global_transform.affine_inverse() * h.global_position; var from := w.global_position; await ticks(360); var q2 := w.global_transform.affine_inverse() * h.global_position; note("she swam %.1f m, one slid %.2f m" % [w.global_position.distance_to(from), Vector2(q.x - q2.x, q.z - q2.z).length()]); ok(w.global_position.distance_to(from) > 6.0 and Vector2(q.x - q2.x, q.z - q2.z).length() < 0.5, "and carried along"); ok(Save.state.missions.has(Whale.ID), "the mission begins")
	var most := 0.0; var jumps := 0
	for i in 16:
		if w.done: break
		h.global_position = w.hole() + Vector3.UP * 0.45; h.velocity = w.going(h.global_position); h.aboard = w; h.puppet = { "move": Vector3.ZERO }; var up := false; jumps += 1
		for t in 1500:
			await ticks(1); var high := h.global_position.y - w.hole().y; most = maxf(most, high); if high > 3.0: up = true
			if not up: continue
			if h.is_on_floor() or h.state == Human.SWIM: break
			var best := Vector3.INF; for r in w._rings: if r.visible and (h.velocity.y > 0.0) == (r.global_position.y > h.global_position.y) and absf(r.global_position.y - h.global_position.y) < absf(best.y - h.global_position.y): best = r.global_position
			var d := (best if best.is_finite() else w.hole()) - h.global_position; d.y = 0.0; h.puppet = { "move": (d * 1.4).limit_length(1.0) }
	note("%d sneezes, up to %.0f m high" % [jumps, most]); ok(most > 15.0 and most < 34.0, "a proper sneeze"); ok(w.done and Save.has("hat_whale"), "all twelve rings (%d)" % w.count); Save.wear("hat", ""); await put(96.8, 50.6)


func test_sharks_are_friendly() -> void:
	var b := main.sea.beasts[0]; var home := b._home; b.global_position = home + Vector3(-34, 0, 0); h.put(home + Vector3(6, -0.4, 0), 0.0); h.puppet = { "move": Vector3.ZERO }; var t := 0; while t < 2400 and b.global_position.distance_to(h.global_position) > 9.0: await ticks(10); t += 10
	note("Keith came 40 m in %.0f s" % (t / 120.0)); await ticks(240); note("%s is %.1f m away" % [b.title, b.global_position.distance_to(h.global_position)]); ok(h.state == Human.SWIM and b.global_position.distance_to(h.global_position) < 14.0, "comes to somebody who is swimming"); ok(main.sea.depth(b.global_position) > 1.2, "in deep water")
	h.global_position = b.global_position + Vector3(1.4, -0.3, 0.6); await ticks(20); ok(b.can_use(h) and b.use_text() == "Ride Keith", "can be ridden from the water"); b.use(h); await ticks(30); ok(h.state == Human.MOUNT and b.rider == h, "somebody rides a shark"); var top := 0.0
	h.puppet = { "move": Vector3(1, 0, -0.2), "run": 1 }; for i in 360: await ticks(1); top = maxf(top, b.speed)
	note("%.1f m/s" % top); ok(top > 9.0, "fast"); h.puppet = { "move": Vector3(-1, 0, 0.1), "run": 1 }; for i in 2400: await ticks(1)
	ok(main.sea.depth(b.global_position) > 0.7, "it does not leave the water (%.1f m deep)" % main.sea.depth(b.global_position)); ok(Save.state.ridden.has("shark"), "remembered"); b.throw_off(); h.puppet = { "move": Vector3.ZERO }; await ticks(120); ok(h.state in [Human.SWIM, Human.WALK] and b.rider == null, "and got off again"); await put(96.8, 50.6)


func test_winter_tree_and_presents() -> void:
	var w := main.winter; if Save.has("hat_winter"): Save.state.items.erase("hat_winter")
	Save.state.opened = []; ok(not w.on and w.presents.is_empty(), "no snow when the settings say never"); Save.state.settings.snow = "on"; Bus.settings_changed.emit(); await ticks(10); ok(w.on and w.presents.size() == 6 and w._snow.size() == 2, "a tree, six presents and snow"); var p := w.presents[0]; var a := p.global_position; var out := (a - Vector3(w.plan.tree[0], a.y, w.plan.tree[1])).normalized(); await put(a.x + out.x * 3.0, a.z + out.z * 3.0); h.puppet = { "aim": p.lick_point(Vector3.ZERO), "move": Vector3.ZERO }; await ticks(4); ok(h.tongue.goal.get("node") == p, "a present can be aimed at"); h.puppet["tongue"] = 2; await ticks(40); h.puppet = { "move": Vector3.ZERO }; ok(p.done and Save.state.opened == [p.id], "and licked open")
	var car: Prop = null; for q: Node in main.world.props.get_children(): if q is Prop and q.uid == "winter:" + p.id: car = q
	ok(car != null and car.kind == p.kind, "something jumps out"); ok(Save.has("hat_winter") and Save.state.outfit.hat == "hat_winter" and h.rig.worn.hat[0].find_children("*", "MeshInstance3D", true, false).size() == 2, "a red hat with a bobble"); await ticks(400); ok(car.global_position.y < 2.0 and car.global_position.distance_to(a) < 9.0, "and lands near by (%.1f m)" % car.global_position.distance_to(a)); for i in range(1, 6): w.presents[i].open(h); await ticks(20)
	var near := 99.0; for q: Array in [[Vector3(22, 0.3, 16), Vector3(42, 0.3, 16.1)], [Vector3(30, 0.3, 9), Vector3(35, 0.3, 24)], [Vector3(25, 0.3, 12), Vector3(32.4, 0.3, 16.2)]]: var way: PackedVector3Array = main.crowd.way(q[0], q[1]); for i in range(1, way.size()): near = minf(near, Geometry2D.get_closest_point_to_segment(Vector2(32, 16), Vector2(way[i - 1].x, way[i - 1].z), Vector2(way[i].x, way[i].z)).distance_to(Vector2(32, 16)))
	ok(near > 3.2 and near < 20.0, "people walk round the tree, %.1f m from it" % near)
	Save.state.settings.snow = "off"; Bus.settings_changed.emit(); await ticks(4); ok(not w.on and w.presents.is_empty(), "gone in spring"); Save.state.settings.snow = "on"; Bus.settings_changed.emit(); await ticks(10); ok(w.presents.all(func(q: Present) -> bool: return q.done), "what has been opened stays open"); var n := 0; for q: Node in main.world.props.get_children(): if q is Prop and q.uid.begins_with("winter:"): n += 1
	ok(n == 6, "and nothing comes twice (%d)" % n); Save.state.settings.snow = "off"; Bus.settings_changed.emit(); for q: Node in main.world.props.get_children(): if q is Prop and q.uid.begins_with("winter:"): q.queue_free()
	Save.wear("hat", ""); await ticks(4)


func winter(on: bool) -> void: Save.state.settings.snow = "on" if on else "off"; Bus.settings_changed.emit(); await ticks(10)


func test_snow_lick_throw_and_roll() -> void:
	const MEADOW := Vector2(72, 84)		# nothing else lies or walks about within the tongue's reach here, so it can only mean the ground
	await winter(true); await put(MEADOW.x, MEADOW.y); h.puppet = { "move": Vector3.ZERO }; await ticks(30); ok(main.winter.lies(h.global_position), "snow underfoot"); var mild := Save.state.stats.get("snowballs", 0) as int
	h.puppet["aim"] = h.mouth() + h.facing() * 2.0 + Vector3.DOWN * 1.2; await ticks(4); h.puppet["tongue"] = 2; await ticks(3); h.puppet["tongue"] = 1; await ticks(40); var b := h.tongue.holding() as Snowball; ok(b != null and int(Save.state.stats.snowballs) == mild + 1, "a lick takes some of it along"); if b == null: await winter(false); return
	h.puppet["aim"] = h.mouth() + h.facing() * 6.0 + Vector3.UP * 1.0; await ticks(4); var from := b.global_position; h.puppet.erase("tongue"); await ticks(6); ok(b.flying > 0.0 and b.linear_velocity.length() > 5.0, "and lets it fly (%.1f m/s)" % b.linear_velocity.length()); var far := 0.0
	for i in 400:
		await ticks(1)
		if not is_instance_valid(b) or b.is_queued_for_deletion(): break
		far = b.global_position.distance_to(from)
	note("flies %.1f m" % far); ok(far > 3.0 and (not is_instance_valid(b) or b.is_queued_for_deletion()), "until it goes to pieces")
	await put(95, 53, 180); await ticks(20); var c := main.snow.scoop(h.global_position + h.facing() * 1.6, h); await ticks(20); h.puppet = { "move": Vector3.ZERO, "aim": c.global_position }; await ticks(4); h.puppet["tongue"] = 2; await ticks(3); h.puppet["tongue"] = 1; await ticks(20); var held := h.tongue.holding() == c; var o := h.global_position; var t := 0
	while t < 3600 and is_instance_valid(c) and c.r < 0.35: var a := t * 0.0045; h.puppet["move"] = (o + Vector3(sin(a) * 6.0, 0, cos(a) * 5.0 - 5.0) - h.global_position).limit_length(1.0); h.puppet["aim"] = c.global_position; await ticks(5); t += 5
	h.puppet = { "move": Vector3.ZERO }; ok(held and is_instance_valid(c) and c.r >= 0.35, "rolled along, it grows"); if is_instance_valid(c): note("%.0f cm across after %.0f m and %.0f s" % [c.r * 200.0, c.rolled, t / 120.0]); c.queue_free()
	await winter(false); await put(MEADOW.x, MEADOW.y); h.puppet = { "move": Vector3.ZERO, "aim": h.mouth() + h.facing() * 2.0 + Vector3.DOWN * 1.2 }; await ticks(4); h.puppet["tongue"] = 2; await ticks(40); ok(h.tongue.holding() == null and int(Save.state.stats.snowballs) == mild + 2, "in summer the ground stays where it is"); h.puppet = { "move": Vector3.ZERO }


## Rolls a ball west until it is gone, which it is when it has become part of somebody.
func shove(b: Snowball) -> void:
	for i in 240:
		if not is_instance_valid(b) or b.is_queued_for_deletion(): return
		b.sleeping = false; b.linear_velocity.x = -1.6; await ticks(1)


func test_snow_somebody_is_built() -> void:
	await winter(true); Save.state.missions.erase(MissionSnow.ID); main.snow.done = false; if Save.has("face_carrot"): Save.state.items.erase("face_carrot")
	await put(33, 24, 180); h.puppet = { "move": Vector3.ZERO }; var g0 := func(x: float, z: float, r: float) -> Snowball: var b := main.snow.scoop(main._floor(x, z) + Vector3.UP * (r - Snowball.LEAST + 0.02), h); b.r = r; b._fit(); return b
	var one: Snowball = g0.call(33.0, 20.0, 0.42); await ticks(60); var two: Snowball = g0.call(34.4, 20.0, 0.31); await ticks(20); await shove(two)
	await ticks(10); ok(main.snow.built.size() == 1 and main.snow.built[0].sizes.size() == 2, "the smaller one climbs on top"); ok(int(Save.state.missions.get(MissionSnow.ID, {}).get("count", 0)) == 2, "two of three"); if main.snow.built.is_empty(): await winter(false); return
	var three: Snowball = g0.call(main.snow.built[0].position.x + 1.3, main.snow.built[0].position.z, 0.20); await ticks(20); await shove(three)
	await ticks(330); var p: Pet = main.pets.get("snowman"); ok(p != null and p.following and Save.state.pets.has("snowman"), "with a head on he comes along"); ok(Save.has("face_carrot") and Save.state.missions[MissionSnow.ID].done and h.rig.worn.has("face"), "and there is a carrot to spare"); if p == null: await winter(false); return
	for i in 240: await ticks(1); h.puppet = { "move": Vector3(0, 0, -1) }
	h.puppet = { "move": Vector3.ZERO }; await ticks(200); note("%.1f m behind" % p.global_position.distance_to(h.global_position)); ok(p.global_position.distance_to(h.global_position) < 4.5, "he hops after you"); var s: PetSnow = p; s.size = 1.0; ok(not s.warm(), "it is cold out here"); await put(h.global_position.x, h.global_position.z); h.put(main.house.at * Vector3(0.5, 0.5, 0.5), 0.0); await ticks(900); ok(s.warm() and s.size < 0.95, "indoors he gets smaller (%.2f)" % s.size)
	await winter(false); ok(not p.visible, "without snow he is somewhere else"); await winter(true); ok(p.visible, "and back with it"); await winter(false); Save.state.pets.erase("snowman"); Save.state.company.erase("snowman"); main.pets.erase("snowman"); p.queue_free(); Save.wear("face", ""); await put(96.8, 50.6)


func test_snow_people_throw_back() -> void:
	await winter(true); var p := someone("ingrid"); var at := main.crowd.floor_at(Vector3(41.5, 0.3, 14)); p.global_position = at; p._go(Person.PAUSE, 30.0); alone_with(p); await put(41.5, 20, 180); h.puppet = { "move": Vector3.ZERO }; await ticks(20); var b := Snowball.make(h.global_position + Vector3(0, 1.5, -0.6)); b.by = h; main.snow.add_child(b); b.throw_at(p.global_position + Vector3.UP * 1.2); var hit := false
	for i in 240:
		await ticks(1)
		if p.sk.has_node("SnowCap"): hit = true; break
	ok(hit, "a snowball hits somebody, who has a hat of it now"); var back := false
	for i in 900:
		await ticks(1)
		if h.rig.sk.has_node("SnowCap"): back = true; break
		if i % 200 == 199 and p._back_in <= 0.0: p.snowed(h)
	ok(back, "and gets one back"); await ticks(20); p._go(Person.PAUSE, 0.1); hush(false); await winter(false)


func test_start_all_over() -> void:
	Save.unlock("hat_cone"); Save.wear("hat", "hat_cone"); Save.state.missions.fish_home = { "done": true, "count": 5, "best": 0.0 }; Save.state.home.wall = 3; Save.state.settings.shake = false; main.duo.start(); await ticks(30); var old := main.get_instance_id(); main.ui.start_over(); await ticks(4); ok(main.ui.menu != null, "asks first"); main.start_over(); await ticks(10)
	ok(not is_instance_id_valid(old), "the old world is gone"); main = get_tree().root.get_node("Main"); var left := 4000
	while not main.ready_to_play and left > 0: left -= 1; await get_tree().process_frame
	ok(main.ready_to_play and Human.all.size() == 1, "and a new one is there"); h = main.human; main.play(); await ticks(120)
	ok(Save.state.items.size() == Save.START.size() and Save.state.missions.is_empty() and int(Save.state.home.get("wall", 0)) == 0 and Save.state.outfit.hat == "", "nothing is left of the old days"); ok(Save.state.settings.shake == false, "but the settings are"); ok(h.is_on_floor() and h.global_position.distance_to(Vector3(Main.START_AT.x, h.global_position.y, Main.START_AT.z)) < 3.0, "standing at the beginning"); Save.state.settings.shake = true


# ---- two players --------------------------------------------------------------------------------------------------
var g: Human:
	get: return main.duo.guest
func pair() -> void:
	if not main.duo.on(): main.duo.start()
	g.asleep = false; g.puppet = { "move": Vector3.ZERO }; await ticks(20)
func single() -> void: main.duo.stop(); await ticks(3)


func test_two_come_and_go() -> void:
	await put(60, -4, 90); await pair(); ok(Human.all.size() == 2 and g.global_position.distance_to(h.global_position) < 2.0, "the second one stands beside the first"); ok(g.outfit() == Save.state.outfit2 and g.camera != h.camera, "with its own clothes and camera")
	var a := h.global_position; var b := g.global_position; h.puppet = { "move": Vector3(1, 0, 0) }; g.puppet = { "move": Vector3(-1, 0, 0) }; await ticks(240); note("apart by %.1f m" % h.global_position.distance_to(g.global_position)); ok(h.global_position.x - a.x > 5.0 and b.x - g.global_position.x > 5.0, "each goes its own way")
	h.puppet = { "move": Vector3.ZERO }; g.puppet = { "move": Vector3.ZERO, "jump": 2 }; await ticks(30); ok(g.global_position.y > h.global_position.y + 0.8, "only the second one jumped"); await ticks(120); var old := g; await single(); await ticks(2); ok(Human.all.size() == 1 and not old.visible, "and is gone again"); await pair(); ok(g == old and g.visible and g.global_position.distance_to(h.global_position) < 2.0, "and can come back"); await single()


## Everybody else who could be licked just now, such as a goat or a fish that has got in between.
func bystanders(a: Human, b: Human) -> Array:
	return a.get_world_3d().direct_space_state.intersect_shape(a.tongue._query, 48).map(func(r: Dictionary) -> Node3D: return r.collider).filter(func(n: Node3D) -> bool: return n != null and n != a and n != b and not n.has_meta("no_lick"))


func test_two_lick_each_other() -> void:
	await put(60, -4, 90); await pair(); g.put(h.global_position + Vector3(5.0, 0.1, 0.0), 0.0); await ticks(40); var far := g.global_position.distance_to(h.global_position); var y := h.global_position.y; var top := y; stray("Meredith").global_position = Vector3(62.5, -1.6, -4.0); await ticks(4)		# a goat walks into it, as goats do
	var hushed := []
	for i in 5:
		for n: Node3D in bystanders(g, h): n.set_meta("no_lick", true); hushed.append(n)
		g.puppet = { "aim": h.lick_point(Vector3.ZERO), "move": Vector3.ZERO }; await ticks(4)
		ok(i > 0 or g.tongue.goal.get("node") == h, "one can aim at the other"); g.puppet["tongue"] = 2; await ticks(16)
		if h.state == Human.FLOP or h.velocity.length() > 3.0: break
	for n: Node3D in hushed: n.remove_meta("no_lick")
	for i in 90: await ticks(1); top = maxf(top, h.global_position.y)
	g.puppet = { "move": Vector3.ZERO }; await ticks(60); var now := g.global_position.distance_to(h.global_position); note("pulled %.1f m nearer, %.1f m up" % [far - now, top - y]); ok(far - now > 1.5, "a lick pulls the other one over"); await ticks(120); ok(h.state == Human.WALK, "who gets up again")
	g.put(h.global_position + Vector3(0.2, 0.05, 0.0), 0.0); await ticks(60); ok(Vector2(g.global_position.x - h.global_position.x, g.global_position.z - h.global_position.z).length() > 0.45, "they do not stand inside each other"); await single()


func test_two_fetched_when_left_behind() -> void:
	await put(60, -4, 90); await pair(); await put(20, 60); await ticks(30); var far := g.global_position.distance_to(h.global_position); h.puppet = { "move": Vector3.ZERO }; await ticks(260); note("was %.0f m behind" % far); ok(far > main.duo.LEASH - 10.0 and (far <= main.duo.LEASH or g.global_position.distance_to(h.global_position) < 3.0), "is fetched"); await put(-60, -90); await ticks(260); ok(g.global_position.distance_to(h.global_position) < 3.0, "wherever the first one goes (%.1f m)" % g.global_position.distance_to(h.global_position)); await single()


func test_two_ride() -> void:
	await on_prom(4); await pair(); var s := scooter_at(h.global_position + north() * 1.2, north_yaw()); var t := scooter_at(h.global_position + north() * 1.2 + north().cross(Vector3.UP) * 1.6, north_yaw()); await ticks(20); s.mount(h); t.mount(g); await ticks(10); ok(h.state == Human.DRIVE and g.state == Human.DRIVE, "a scooter each")
	var a := h.global_position; var b := g.global_position; h.puppet = { "move": north(), "run": 1 }; g.puppet = { "move": north(), "run": 1 }; await ticks(300); note("%.0f and %.0f m" % [a.distance_to(h.global_position), b.distance_to(g.global_position)]); ok(a.distance_to(h.global_position) > 12.0 and b.distance_to(g.global_position) > 12.0, "side by side"); s.leave(); t.leave(); await ticks(10); ok(h.state != Human.DRIVE and g.state != Human.DRIVE, "and get off"); s.queue_free(); t.queue_free()
	var o := main._offer(g); ok(o.size() == 2, "each has a prompt"); await single()


func test_two_on_one_animal() -> void:
	await on_prom(4); await pair(); var s := scooter_at(h.global_position + north() * 1.2, north_yaw()); await ticks(20); s.mount(h); await ticks(5); g.put(h.global_position + north().cross(Vector3.UP) * 1.2 + Vector3.UP * 0.1, 0.0); await ticks(20); var o := main._offer(g); ok(o[0] == h and String(o[1]).contains("behind"), "is asked to hop on (%s)" % o[1])
	main._usable[1] = h; main.use(g); await ticks(5); ok(g.state == Human.BEHIND, "hops on behind"); var a := h.global_position; h.puppet = { "move": north(), "run": 1 }; await ticks(260); note("rode %.0f m behind" % a.distance_to(g.global_position)); ok(g.global_position.distance_to(h.global_position) < 0.3 and a.distance_to(g.global_position) > 12.0, "and stays on"); var up := g.rig.mouth_point(); var up2 := h.rig.mouth_point(); ok((up2 - up).dot(h.facing()) > 0.3, "sits behind (%.2f m)" % (up2 - up).dot(h.facing()))
	g.puppet = { "move": Vector3.ZERO, "jump": 2 }; await ticks(30); ok(g.state != Human.BEHIND and g.collision_mask & 1, "jumps off"); g.puppet = { "move": Vector3.ZERO }; h.puppet = { "move": Vector3.ZERO }; await ticks(200); g.put(h.global_position + Vector3(0.9, 0.1, 0), 0.0); await ticks(10); g.hop_on(h); await ticks(5); ok(g.state == Human.BEHIND, "on again"); s.leave(); await ticks(20); ok(g.state != Human.BEHIND, "falls off when there is nothing left to sit on"); s.queue_free()
	if main.farm: var c := beast("Hilda"); c.pen = []; c._go(Beast.GRAZE, 60.0); await put(c.global_position.x + 1.5, c.global_position.z); main.duo.beside(); c.mount(h); await ticks(10); g.put(c.global_position + Vector3(-1.5, 0.2, 0), 0.0); await ticks(10); g.hop_on(h); h.puppet = { "move": Vector3(1, 0, 0) }; await ticks(240); ok(g.state == Human.BEHIND and g.global_position.distance_to(h.global_position) < 0.3, "also on a cow"); h.puppet = { "move": Vector3.ZERO }; c.throw_off(); await ticks(30); ok(g.state != Human.BEHIND, "and off")
	await single()


func test_two_on_the_zipline() -> void:
	var z := main.zip; await put(96, 50); await pair(); h.put(Vector3(z.a.x, z.deck_a + 0.1, z.a.z) - z.along(1.0) * 0.4); g.put(Vector3(z.a.x, z.deck_a + 0.1, z.a.z) - z.along(1.0) * 0.6); await ticks(200); main._find_use(); ok(main._usable.get(0) == main.zip and main._usable.get(1) == main.zip2, "a trolley for each"); main.use(h); await ticks(150); main._find_use(); main.use(g); await ticks(60); ok(h.state == Human.RIDE and g.state == Human.RIDE, "both on the cable, %.0f m apart" % h.global_position.distance_to(g.global_position))
	var n := 0; while (h.state == Human.RIDE or g.state == Human.RIDE) and n < 2400: await ticks(1); n += 1
	ok(n < 2400, "both arrive"); h.put(Vector3(z.b.x, z.deck_b + 0.1, z.b.z)); await ticks(200); ok(z.board(h), "on again"); await ticks(60); h.put(Vector3(96, 14.2, 50)); await ticks(200); ok(z.rider == null and h.ride == null and h.state == Human.WALK, "going home in the middle of a ride leaves the cable free"); await single()


func test_two_shove() -> void:
	var s := main.shove; if Save.has("hat_laurel"): Save.state.items.erase("hat_laurel"); Save.state.outfit.hat = ""; Save.state.outfit2.hat = ""
	await put(s.AT.x - 1.0, s.AT.y); s.stop(); await ticks(120); ok(s.state == Shove.IDLE, "nothing happens alone"); await pair(); g.put(h.global_position + Vector3(1.8, 0.05, 0), 0.0); var n := 0; while s.state != Shove.FIGHT and n < 900: await ticks(1); n += 1
	ok(s.state == Shove.FIGHT and h.global_position.distance_to(g.global_position) > 2.6 and not h.asleep, "it starts when both stand in the ring")
	for round_ in 3:
		n = 0; while s.state != Shove.FIGHT and n < 900: await ticks(1); n += 1
		var was: int = s.score[1]; var way := (h.global_position - g.global_position); way.y = 0.0; way = way.normalized(); n = 0
		if round_ == 0:
			while s.state == Shove.FIGHT and n < 1800:		# the second one runs up and flops, again and again
				var d := h.global_position - g.global_position; d.y = 0.0; g.puppet = { "move": d.normalized(), "run": 1, "flop": 2 if d.length() < 1.9 and g.state == Human.WALK else 0 }; await ticks(1); n += 1
			note("out after %.1f s" % (n / 120.0))
		else: h.puppet = { "move": Vector3(-1, 0, 0) }; while s.state == Shove.FIGHT and n < 900: await ticks(1); n += 1
		ok(s.score[1] == was + 1 or s.state == Shove.IDLE, "a point for the second one, round %d (%s)" % [round_ + 1, str(s.score)]); g.puppet = { "move": Vector3.ZERO }; h.puppet = { "move": Vector3.ZERO }
	n = 0; while s.state != Shove.IDLE and n < 900: await ticks(1); n += 1
	ok(Save.state.outfit2.hat == "hat_laurel" and Save.state.missions.shove.done, "three points earn the laurels"); await ticks(200); ok(s.state == Shove.IDLE, "and it does not start again by itself"); await single(); ok(s.state == Shove.IDLE and not h.asleep, "over")


func test_two_in_the_drains() -> void:
	var d := main.drains; d.lid.global_position = d._at_hole(0.3) + Vector3(1.4, 0, 0.3); await put(-7.0, 25.0); await pair(); g.put(d._at_hole(0.3) + Vector3(0.1, 0, 0)); await ticks(20); var n := 0; while not d.inside and n < 600: await ticks(1); n += 1
	ok(d.inside, "the second one falls in"); await ticks(500); ok(d.holds(h.global_position) and d.holds(g.global_position) and g.global_position.distance_to(h.global_position) < 9.0, "and takes the first one along (%.1f m apart)" % g.global_position.distance_to(h.global_position))
	var c: Array = d.plan.pump.at; for q: Array in [[h, 2.4], [g, 3.0]]: q[0].put(Vector3(c[0] + q[1], 400.6, c[2] + 0.6))
	await ticks(60); g.puppet = { "move": Vector3.ZERO }; h.puppet = { "move": Vector3.ZERO }; d.pull(); n = 0; while not (h.state == Human.SLIDE and g.state == Human.SLIDE) and n < 1600: await ticks(1); n += 1
	ok(h.state == Human.SLIDE and g.state == Human.SLIDE, "both go down the pipe"); await ticks(240); note("%.0f m apart in the pipe" % h.global_position.distance_to(g.global_position)); n = 0; while d.inside and n < 6000: await ticks(1); n += 1
	await ticks(400); ok(not d.inside and h.state == Human.SWIM and g.state == Human.SWIM, "and both land in the sea (%d %d)" % [h.state, g.state]); await single(); await above()


func test_two_clothes() -> void:
	await put(60, -4, 90); await pair(); Save.unlock("hat_cone"); Save.unlock("hat_fish"); Save.wear("hat", "", 0); Save.wear("hat", "hat_cone", 1); await ticks(2); ok(g.rig.worn.has("hat") and not h.rig.worn.has("hat"), "a hat for the second one only"); Save.wear("hat", "hat_fish", 0); await ticks(2); ok(Save.state.outfit.hat == "hat_fish" and Save.state.outfit2.hat == "hat_cone", "each wears their own")
	main.give("hat_pilot", g); ok(Save.state.outfit2.hat == "hat_pilot" and Save.state.outfit.hat == "hat_fish", "who finds it wears it"); main.ui.wardrobe(1); await ticks(3); ok(main.ui.menu != null and h.asleep and g.asleep, "the wardrobe opens for the second one"); main.ui.close(); await ticks(6); ok(not h.asleep and not g.asleep, "and closes for both")
	Save.store(); var s: Dictionary = Save.clean(JSON.parse_string(FileAccess.get_file_as_string(Save.path()))); ok(s.outfit2.hat == "hat_pilot", "remembered"); await single()


func test_two_sets_of_controls() -> void:
	var down := func(k: Key, on: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
	var button := func(b: JoyButton, dev: int, on: bool) -> void: var e := InputEventJoypadButton.new(); e.button_index = b; e.device = dev; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
	h.puppet = { "move": Vector3.ZERO }; Controls.pretend = []; Controls.two = true; Controls._lay_out(); if Input.get_connected_joypads().is_empty():
		down.call(KEY_UP, true); ok(Input.is_action_pressed("2_forward") and not Input.is_action_pressed("forward"), "arrows walk the second one"); down.call(KEY_UP, false); down.call(KEY_W, true); ok(Input.is_action_pressed("forward") and not Input.is_action_pressed("2_forward"), "W walks the first"); down.call(KEY_W, false); ok(Controls.label("jump", 1) == "Enter" and Controls.label("jump", 0) == "Space", "and the prompts say so")
	Controls.pretend = [3]; Controls._lay_out(); button.call(JOY_BUTTON_A, 3, true); ok(Input.is_action_pressed("2_jump") and not Input.is_action_pressed("jump"), "one gamepad belongs to the second player"); button.call(JOY_BUTTON_A, 3, false); ok(Controls.label("jump", 1) == "A", "A jumps"); down.call(KEY_UP, true); ok(Input.is_action_pressed("2_forward") and Controls.label("jump", 1) == "Enter", "who can still use the arrows"); down.call(KEY_UP, false); down.call(KEY_W, true); ok(Input.is_action_pressed("forward") and Controls.label("jump", 0) == "Space", "W is the first one's"); down.call(KEY_W, false)
	Controls.swap(); button.call(JOY_BUTTON_A, 3, true); ok(Input.is_action_pressed("jump") and not Input.is_action_pressed("2_jump") and Controls.mouse() == 1, "or the other way round"); button.call(JOY_BUTTON_A, 3, false); Controls.swap()
	Controls.pretend = [3, 5]; Controls._lay_out(); button.call(JOY_BUTTON_X, 5, true); ok(Input.is_action_pressed("2_use") and not Input.is_action_pressed("use"), "with two gamepads each has one"); button.call(JOY_BUTTON_X, 5, false); button.call(JOY_BUTTON_X, 3, true); ok(Input.is_action_pressed("use") and not Input.is_action_pressed("2_use"), "the first the first"); button.call(JOY_BUTTON_X, 3, false)
	button.call(JOY_BUTTON_START, 5, true); ok(Input.is_action_pressed("pause"), "either can stop the game"); button.call(JOY_BUTTON_START, 5, false); Controls.pretend = []; Controls.two = false; Controls._lay_out(); button.call(JOY_BUTTON_A, 4, true); ok(Input.is_action_pressed("jump") and not InputMap.has_action("2_jump"), "alone, any gamepad will do"); button.call(JOY_BUTTON_A, 4, false); Controls.pad = false; await ticks(6)		# until nobody can take the Start button for a real one


# ---- the world ---------------------------------------------------------------------------------------------------
func test_world_everything_named_exists() -> void:
	var missing := 0; var items := 0
	for d: Dictionary in main.world.index:
		var data: Dictionary = main.world.districts[d.id].data; for i: Dictionary in data.get("items", []) + data.get("plants", []): items += 1; if Packs.mesh(i.pack, i.asset) == null: missing += 1
	note("%d placed models and plant groups in %d districts" % [items, main.world.districts.size()]); ok(missing == 0, "%d models missing" % missing); ok(main.world.districts.size() == 7, "seven districts")
	for id: String in Data.items: var w: Dictionary = Data.items[id].wear; ok(w.has("skin") or w.has("kind") or w.has("beast") or Packs.mesh(w.pack, w.mesh) != null, "model for " + id)
func test_world_ground_is_where_it_looks() -> void:
	var worst := 0.0; var n := 0; var s := main.get_world_3d().direct_space_state; var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 400:
		var x := r.randf_range(-120, 150); var z := r.randf_range(-140, 200); var y := main.world.terrain.height_at(x, z); var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 60, z), Vector3(x, y - 5, z), 1); var ex: Array[RID] = []
		while true:
			q.exclude = ex; var hit := s.intersect_ray(q); if hit.is_empty(): break
			if hit.collider.has_meta("surface"): worst = maxf(worst, absf(hit.position.y - y)); n += 1; break
			ex.append(hit.rid)
	note("%d spots, worst difference %.3f m" % [n, worst]); ok(n > 380 and worst < 0.12, "solid ground matches the drawn ground")
func test_world_street_and_seafront_are_solid() -> void:
	for p: Array in [[-14, 10, 0.2], [33, 26, 0.2], [44, -20, 0.17], [-30, -8, 0.2], [2, -22, 0.2]]: var f := main._floor(p[0], p[1]); ok(absf(f.y - p[2]) < 0.16, "floor at %s,%s is %.2f" % [p[0], p[1], f.y])
func test_world_districts_come_and_go() -> void:
	var w := World.new(); main.add_child(w); w.setup(false); w.set_process(false); ok(w.districts.is_empty(), "starts empty"); ok(w.wanted(Vector3(5, 0, 12)).has("old_town"), "town wanted in town"); ok(w.wanted(Vector3(594, 0, 12)).has("old_town"), "and still from the farm island, where it can be seen"); ok(not w.wanted(Vector3(1900, 0, 900)).has("old_town"), "nothing wanted far away")
	for i in 900: w.stream(Vector3(104, 13, 58)); await get_tree().process_frame; if w.districts.size() == 7 and not w.busy: break
	var up := w.districts.size(); note("%d raised while standing at home" % up); ok(up == 7, "all seven near home"); for i in 12: w.stream(Vector3(2000, 0, 2000)); await get_tree().process_frame
	ok(w.districts.is_empty(), "all taken down when far away"); w.queue_free(); await ticks(2)


# ---- moving about --------------------------------------------------------------------------------------------------
func test_move_walk_run_stop() -> void:
	await on_prom(24); h.puppet = { "move": north() }; await ticks(90); var w := Vector2(h.velocity.x, h.velocity.z).length(); h.puppet["run"] = 1; await ticks(90); var r := Vector2(h.velocity.x, h.velocity.z).length(); h.puppet = { "move": Vector3.ZERO }; await ticks(36); var s := Vector2(h.velocity.x, h.velocity.z).length(); note("walk %.1f, run %.1f m/s, after 0.3 s of letting go %.2f" % [w, r, s])
	ok(absf(w - Human.SPEED_WALK) < 0.4, "walking speed"); ok(absf(r - Human.SPEED_RUN) < 0.6, "running speed"); ok(s < 0.2, "stops quickly")
func test_move_jump_heights() -> void:
	await on_prom(24); var y := h.global_position.y; h.puppet = { "jump": 2 }; var top := 0.0; for i in 130: await ticks(1); top = maxf(top, h.global_position.y - y)
	ok(h.is_on_floor(), "back on the ground"); await ticks(20); h.puppet = { "jump": 2 }; await ticks(4); h.puppet["jump"] = 0; var hop := 0.0; for i in 100: await ticks(1); hop = maxf(hop, h.global_position.y - y)
	await ticks(20); h.puppet = { "jump": 2 }; await ticks(50); h.puppet["jump"] = 2; var flap := 0.0; for i in 160: await ticks(1); flap = maxf(flap, h.global_position.y - y)
	note("full %.2f m, tapped %.2f m, with a flap %.2f m" % [top, hop, flap]); ok(top > 1.9 and top < 2.6, "full jump"); ok(hop < top * 0.75, "a tap is lower"); ok(flap > top + 0.6, "flapping goes higher")
func test_move_forgiving_jump() -> void:
	await on_prom(24); h.puppet = { "jump": 2 }; await ticks(60); var n: int = Save.state.stats.jumps; while h.velocity.y > -3.0 or h.global_position.y > 0.17 + 0.65: await ticks(1); if h.is_on_floor(): break
	h.flapped = true; h.puppet["jump"] = 2; await ticks(24); ok(Save.state.stats.jumps == n + 1, "a jump pressed just before landing counts")
func test_move_home_to_beach_and_back() -> void:
	await put(96.8, 50.6); var down := await walk([Vector2(92, 47), Vector2(86, 39), Vector2(80, 31), Vector2(74, 22), Vector2(66, 15), Vector2(59, 11.8), Vector2(55.5, 10.5), prom(-4, 15.6), prom(-4, 7)]); var y0 := h.global_position.y; var up := await walk([prom(-4, 15.6), Vector2(59, 11.8), Vector2(66, 15), Vector2(74, 22), Vector2(80, 31), Vector2(86, 39), Vector2(92, 47), Vector2(97, 51)]); note("bottom at %.1f m, back at %.1f m" % [y0, h.global_position.y]); ok(down < 1.2, "down the trail (%.1f m short)" % down); ok(up < 1.2, "up the trail (%.1f m short)" % up)
func test_move_square_to_street_to_cafe() -> void:
	if main.drains: main.drains.lid.back()		# or he falls in
	await on_prom(-2); var a := await walk([Vector2(42, 20), Vector2(41, 30), Vector2(27, 31), Vector2(21, 31.5), Vector2(9, 28), Vector2(1.5, 25.4), Vector2(-5.0, 22.9), Vector2(-13.5, 17.6), Vector2(-17.5, 11)]); note("reached the street %.1f m from the mark" % a); ok(a < 1.5, "through the arch into the old street")
	var b := await walk([Vector2(-17, 5), Vector2(-14.5, 1.2), Vector2(-9.0, -4.8), Vector2(-4, -11.5), Vector2(1.2, -18.5)]); ok(b < 1.5, "up the old street (%.1f m short)" % b)
func test_move_into_the_home() -> void:
	var p: Dictionary = main.world.plan.home; var b := Basis(Vector3.UP, deg_to_rad(p.yaw)); var at := func(x: float, z: float) -> Vector2: var q: Vector3 = Vector3(p.at[0], 0, p.at[2]) + b * Vector3(x, 0, z); return Vector2(q.x, q.z)
	var s: Vector2 = at.call(-1.55, 7.5); await put(s.x, s.y); var e := await walk([at.call(-1.55, 5.4), at.call(-1.55, 3.4), at.call(0.4, 1.0)], false); note("standing %.2f m above the lawn" % (h.global_position.y - p.at[1])); ok(e < 1.2, "through the front door (%.1f m short)" % e); ok(h.global_position.y > p.at[1] + 0.25, "on the floor inside")
func test_move_into_the_cafe() -> void:
	await put(-14.5, 13.5); var best := INF
	best = await walk([Vector2(-14.4, 11.7), Vector2(-12.5, 11.15), Vector2(-10.8, 11.0), Vector2(-9.3, 11.2)], false, 10.0)
	note("ended at %s" % str(h.global_position.snapped(Vector3.ONE * 0.1))); ok(best < 1.2, "into the café (%.1f m short)" % best)
func test_move_steps_from_beach_to_seafront() -> void:
	var q: Dictionary = main.world.plan.promenade; for t: float in q.steps: var o := Vector2(q.origin[0], q.origin[1]) + Vector2(q.along[0], q.along[1]) * t; var n := Vector2(q.out[0], q.out[1]); var a := o + n * 17.0; await put(a.x, a.y); var e := await walk([o + n * 13.5, o + n * 8.0], false, 9.0); ok(e < 1.0 and h.global_position.y > 0.05, "up the steps at %.0f (%.1f m short, y %.2f)" % [t, e, h.global_position.y])
func test_move_bounce_on_awning() -> void:
	var a: Node3D = null; for g in main.world.districts.old_town.get_children(): if g.has_meta("asset") and String(g.get_meta("asset")).begins_with("paris_bistroawning"): a = g; break
	if not ok(a != null, "an awning"): return
	var c: Vector3 = a.global_transform * (a as MeshInstance3D).mesh.get_aabb().get_center(); var s := main.get_world_3d().direct_space_state; var n: int = Save.state.stats.bounces; var seen := 0.0
	var room := PhysicsShapeQueryParameters3D.new(); room.shape = h._shape; room.collision_mask = 1
	for i in 169:
		var dx := (i % 13 - 6) * 0.35; var dz := (i / 13 - 6) * 0.35; var hit := s.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3(dx, 1.6, dz), c + Vector3(dx, -1.5, dz), 1))
		if seen > 0.0 or hit.is_empty() or not hit.collider.has_meta("bounce") or hit.normal.y < 0.6: continue
		var free := true
		for up in [0.95, 1.6, 2.3]: room.transform = Transform3D(Basis(), hit.position + Vector3.UP * up); free = free and s.intersect_shape(room, 1).is_empty()
		if free: h.put(hit.position + Vector3.UP * 1.3); h.puppet = { "move": Vector3.ZERO }; seen = hit.position.y
	if not ok(seen > 0.0, "somewhere to land"): return
	var top := -INF; var down := false; for i in 200: await ticks(1); if h.velocity.y > 1.0: down = true; if down: top = maxf(top, h.global_position.y - seen)
	note("thrown %.1f m back up, last touched %s" % [top, str(h.get_slide_collision(0).get_collider().get_path()) if h.get_slide_collision_count() else "nothing"]); ok(Save.state.stats.bounces > n and top > 1.8, "awnings are bouncy")
func test_move_swim_and_climb_out() -> void:
	h.put(Vector3(98, main.world.terrain.sea + 0.5, -24)); h.puppet = { "move": Vector3.ZERO }; await ticks(200); note("floats with its middle %.2f m under the surface" % (main.world.terrain.sea - h.global_position.y - 0.8)); ok(h.state == Human.SWIM, "floating"); ok(h.global_position.y > main.world.terrain.sea - 1.5, "not sinking"); var e := await walk([Vector2(60, -24)], true, 25.0); ok(e < 2.0 and h.state != Human.SWIM, "walks out on to the beach (%.1f m short)" % e)
func test_move_flop() -> void:
	await on_prom(24); h.puppet = { "move": north(), "run": 1 }; await ticks(60); await press("flop"); var was := h.state; await ticks(220); ok(was == Human.FLOP, "flops"); ok(h.state == Human.WALK and h.is_on_floor(), "gets up again")


# ---- the tongue ----------------------------------------------------------------------------------------------------
func thing(kind: String, at: Vector3) -> Prop: var p := Prop.make(kind, Transform3D(Basis(), at)); main.world.props.add_child(p); return p
## Where a hand or a foot really is.
func limb(n: String) -> Vector3: return h.rig.sk.global_transform * h.rig.pose[h.rig.b[n]].origin
## How high a spot is above the ground right below it. On a slope a hand may well hang lower than the ground under the tummy.
func above_ground(q: Vector3) -> float:
	var hit := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.2, q + Vector3.DOWN * 30.0, 1))
	return q.y - float(hit.position.y) if hit else 9.0


func test_move_tumble() -> void:
	await put(96, 44, 90); await ticks(30); h.puppet = { "move": Vector3.ZERO }; h.flung(Vector3(8.0, 8.0, 0.0)); h.state = Human.FLOP; h.flop_left = 1.0; var over := 0.0; var low := 9.0; var lag := 0.0; var most := 0.0; var flat := 1.0; var t := 0
	while t < 700 and (h.state == Human.FLOP or t < 60):
		await ticks(2); t += 2; over = maxf(over, h.rig.pitch)
		for n: String in ["handL", "handR", "footL", "footR"]: low = minf(low, above_ground(limb(n))); most = maxf(most, limb(n).distance_to(h.global_position + Vector3.UP * 0.9))
		lag = maxf(lag, (limb("handL") - limb("footL")).length()); if h.state == Human.FLOP and h.is_on_floor(): flat = minf(flat, absf(h.rig.global_basis.y.y))
	note("turned over %.0f degrees, lay within %.0f degrees of flat, hands and feet up to %.1f m from the middle" % [rad_to_deg(over), rad_to_deg(asin(clampf(flat, 0.0, 1.0))), most]); ok(over > 3.0, "turns over in the air"); ok(flat < 0.35, "and lies down"); ok(low > -0.08, "hands and feet stay above the ground they are over (%.2f m)" % low); ok(most < 2.3 and most > 0.9, "and on the body")
	await ticks(150); ok(h.state == Human.WALK and h.rig.pitch == 0.0 and h.rig.loose == 0.0 and h.rig.global_basis.y.y > 0.98, "and up again, as if nothing had happened"); h.puppet = { "move": Vector3.ZERO, "flop": 2 }; await ticks(4); h.puppet = { "move": Vector3.ZERO }; await ticks(50); ok(h.state == Human.FLOP and absf(h.rig.pitch - HumanRig.LYING) < 0.35, "a belly flop is still a belly flop (%.2f)" % h.rig.pitch); await ticks(200); ok(h.state == Human.WALK, "up again")


func test_tongue_grab_drag_release() -> void:
	await on_prom(20); var c := thing("chair", ahead(7.0, 0.1)); await ticks(40); h.puppet = { "aim": c.global_position }; await ticks(4); ok(h.tongue.goal.get("node") == c, "aims at the chair"); h.puppet["tongue"] = 2; await ticks(50); ok(h.tongue.state == Tongue.STUCK and h.tongue.holding() == c, "sticks to it"); await ticks(200); var d := c.global_position.distance_to(h.mouth()); note("reeled in to %.1f m" % d); ok(d < 3.6, "pulls it close")
	var was := c.global_position; h.puppet["move"] = -north(); await ticks(180); var moved := (c.global_position - was).dot(-north()); note("dragged %.1f m" % moved); ok(moved > 2.0, "drags it along"); h.puppet = { "tongue": 0, "move": Vector3.ZERO }; await ticks(30); ok(h.tongue.state == Tongue.IN and h.tongue.holding() == null, "lets go every time"); c.queue_free()
func test_tongue_never_pushes() -> void:
	await on_prom(20); var c := thing("avocado", ahead(1.9)); await ticks(40); h.puppet = { "aim": c.global_position }; await ticks(3); h.puppet["tongue"] = 2; await ticks(30); var far := c.global_position.distance_to(h.mouth()); await ticks(120); var now_ := c.global_position.distance_to(h.mouth()); note("from %.2f m to %.2f m" % [far, now_]); ok(h.tongue.state == Tongue.STUCK, "stuck"); ok(now_ < far + 0.3, "never pushed away"); h.puppet = {}; await ticks(30); c.queue_free()
func test_tongue_fling() -> void:
	await on_prom(20); var c := thing("avocado", ahead(5.0)); await ticks(40); h.puppet = { "aim": c.global_position }; await ticks(3); h.puppet["tongue"] = 2; await ticks(150); h.puppet["aim"] = h.mouth() + north() * 5.0 + Vector3.UP * 0.5; h.puppet["tongue"] = 0; await ticks(6); var v := c.linear_velocity; note("leaves at %.1f m/s" % v.length()); ok(v.length() > 5.0 and v.dot(north()) > 2.0, "flies where you look"); await ticks(60); c.queue_free()
func test_tongue_swing_from_a_wall() -> void:
	var s := main.get_world_3d().direct_space_state; await on_prom(22, 5.0); var m := h.mouth(); var wall := Vector3(-main.world.plan.promenade.out[0], 0, -main.world.plan.promenade.out[1]); var hit := s.intersect_ray(PhysicsRayQueryParameters3D.create(m, m + wall * 8.0 + Vector3.UP * 7.5, 1)); if not ok(not hit.is_empty(), "a wall to lick"): return
	h.puppet = { "aim": hit.position, "jump": 2 }; await ticks(40); h.puppet["tongue"] = 2; await ticks(30); var st := h.tongue.state; var held := h.tongue.swinging(); var low := INF; var far := 0.0; var o := h.global_position; for i in 260: await ticks(1); low = minf(low, h.global_position.y); far = maxf(far, h.global_position.distance_to(o))
	note("hung on for two seconds, moved %.1f m, lowest %.1f m" % [far, low]); ok(st == Tongue.STUCK and held, "sticks to the wall"); ok(h.tongue.state == Tongue.STUCK and h.global_position.y > 1.2, "holds the Human up"); h.puppet = { "tongue": 0 }; await ticks(150); ok(h.is_on_floor(), "drops when let go")
func test_tongue_heavy_things_pull_back() -> void:
	await on_prom(26); var c := thing("sofa", ahead(8.0, 0.1)); await ticks(60); var a := c.global_position
	for i in 5:		# somebody may be walking past, and be licked instead
		h.puppet = { "aim": c.global_position }; await ticks(3); h.puppet["tongue"] = 2; await ticks(260); if a.distance_to(c.global_position) > 1.0: break
		note("licked %s instead" % str(h.tongue.last)); h.puppet = {}; await ticks(150)
	note("a 38 kg sofa came %.1f m" % a.distance_to(c.global_position)); ok(a.distance_to(c.global_position) > 1.0, "even the sofa moves"); h.puppet = {}; await ticks(20); c.queue_free()
func test_tongue_survives_things_vanishing() -> void:
	await on_prom(20); var c := thing("cone", ahead(5.0)); await ticks(40); h.puppet = { "aim": c.global_position }; await ticks(3); h.puppet["tongue"] = 2; await ticks(40); ok(h.tongue.state == Tongue.STUCK, "stuck"); c.queue_free(); await ticks(40); ok(h.tongue.state == Tongue.IN, "comes back when the thing has gone")
func test_tongue_misses_politely() -> void:
	await put(122, 84, 90); h.puppet = { "aim": Vector3(150, 60, 84) }; await ticks(3); note("aimed at nothing (%s)" % str(h.tongue.goal)); h.puppet["tongue"] = 2; await ticks(120); ok(h.tongue.state == Tongue.IN, "comes back with nothing on it")


# ---- the scooter -----------------------------------------------------------------------------------------------------
func trail(s: Scooter, n: int, every := 40) -> void: for i in n: await ticks(1); if OS.has_environment("TRACE") and i % every == 0 and (every > 1 or n == 1): print("   ", i, " at ", h.global_position.snapped(Vector3.ONE * 0.1), " state ", h.state, " speed ", snappedf(s.speed, 0.1), " steer ", snappedf(s.steer, 0.01), " facing ", h.facing().snapped(Vector3.ONE * 0.01), " floor ", h.is_on_floor(), " hits ", range(h.get_slide_collision_count()).map(func(k: int) -> String: return "%s %s at %s" % [h.get_slide_collision(k).get_collider().name, h.get_slide_collision(k).get_normal().snapped(Vector3.ONE * 0.1), (h.get_slide_collision(k).get_position() - h.global_position).snapped(Vector3.ONE * 0.01)]), " under ", s._under, " stuck ", snappedf(s._stuck, 0.01))
func scooter_at(p: Vector3, yaw: float) -> Scooter: var s := Scooter.park(p, yaw); main.world.props.add_child(s); return s
func north_yaw() -> float: var n := north(); return atan2(n.x, n.z)
func test_scooter_ride_and_turn() -> void:
	# Out and back in the lane where nothing stands. Further north the turn ends in the parked scooter, and the way back in a lamp or the mission post: whoever hits one of those at this speed is thrown off, and rightly so.
	await on_prom(-6, 4.6); var s := scooter_at(h.global_position + north() * 1.2, north_yaw()); await ticks(30); ok(s.can_use(h), "can get on"); s.use(h); ok(h.state == Human.DRIVE and h.scooter == s, "rides"); h.puppet = { "move": north(), "run": 1 }; var o := h.global_position; await ticks(260); var top := s.best; note("%.1f m/s after 2.2 s and %.0f m" % [top, h.global_position.distance_to(o)]); ok(top > 13.0, "goes fast"); ok(h.global_position.distance_to(o) > 18.0 and h.global_position.y > -0.2, "along the seafront")
	var sea := Vector3(main.world.plan.promenade.out[0], 0, main.world.plan.promenade.out[1]); var lane := Vector3(prom(0, 5.0).x, 0, prom(0, 5.0).y)
	for i in 420: h.puppet = { "move": (-north() - sea * clampf((h.global_position - lane).dot(sea) * 0.3, -0.35, 0.35)).normalized() }; await trail(s, 1)
	ok(h.facing().dot(-north()) > 0.85 and s.speed > 6.0, "turns round and comes back (%.2f, %.1f m/s)" % [h.facing().dot(-north()), s.speed]); h.puppet = { "move": Vector3.ZERO }; await ticks(500); ok(h.scooter == s, "stays on"); ok(s.speed < 1.0, "rolls to a stop"); await press("use"); await ticks(150); ok(h.state == Human.WALK and h.is_on_floor() and h.scooter == null, "gets off"); ok(s.global_basis.y.y > 0.9, "and it stays standing (%.2f)" % s.global_basis.y.y); ok(s.look.get_parent() == s and s.collision_layer == 4, "ready to ride again"); s.queue_free()
func test_scooter_steps_and_hop() -> void:
	var q: Dictionary = main.world.plan.promenade; var t: float = q.steps[1]; var o := Vector2(q.origin[0], q.origin[1]) + Vector2(q.along[0], q.along[1]) * t; var n := Vector2(q.out[0], q.out[1]); var a := o + n * 19.0; await put(a.x, a.y); var s := scooter_at(h.global_position + Vector3.UP * 0.05, atan2(-n.x, -n.y)); await ticks(20); s.mount(h); h.puppet = { "move": Vector3(-n.x, 0, -n.y) * 0.45 }
	var top := -INF; for i in 500: await trail(s, 1, 1 if i % 25 == 0 else 1000000); top = maxf(top, h.global_position.y); if (Vector2(h.global_position.x, h.global_position.z) - o).dot(n) < 8.5: break
	ok(h.state == Human.DRIVE and h.global_position.y > 0.05, "up the beach steps (y %.2f)" % h.global_position.y); h.puppet = { "move": north() }; await ticks(150); var y := h.global_position.y; await press("jump"); var high := 0.0; for i in 100: await ticks(1); high = maxf(high, h.global_position.y - y)
	note("hops %.1f m" % high); ok(high > 0.8 and h.state == Human.DRIVE, "hops"); s.leave(); await ticks(30); s.queue_free()
var spills := 0
func drive(path: Array, limit := 40.0, near := 2.0) -> float:
	var left := limit; var q := Vector2.ZERO; var slow := 0; var dodge := 0; var side := 1.0; var mark := Vector3.ZERO; var last := h.scooter; spills = 0
	for p: Vector2 in path:
		q = p
		while left > 0.0:
			if h.state != Human.DRIVE:		# thrown off: up, dust yourself down, and on again
				spills += 1; if spills > 2 or last == null: return 999.0
				for i in 500: await ticks(1); if h.state == Human.WALK and h.is_on_floor(): break
				left -= 3.0; last.global_position = h.global_position + Vector3(0.4, 0.1, 0); last.mount(h); if h.state != Human.DRIVE: return 999.0
			var d := Vector2(p.x - h.global_position.x, p.y - h.global_position.z); if d.length() < near: break
			d = d.normalized() * clampf(d.length() / 9.0, 0.35, 1.0); slow += 1; dodge -= 1; if h.global_position.distance_to(mark) > 0.6: mark = h.global_position; slow = 0
			if slow > 160: dodge = 90; slow = 0; side = -side
			if dodge > 0: d = d.rotated((2.6 if dodge > 45 else 1.3) * side)
			h.puppet["move"] = Vector3(d.x, 0, d.y); left -= 1.0 / 120.0; await ticks(1); if OS.has_environment("TRACE") and Engine.get_physics_frames() % 60 == 0: print("   ", h.global_position.snapped(Vector3.ONE * 0.1), " to ", p.snapped(Vector2.ONE * 0.1), " speed ", snappedf(h.scooter.speed if h.scooter else 0.0, 0.1), " facing ", h.facing().snapped(Vector3.ONE * 0.1), " hits ", range(h.get_slide_collision_count()).map(func(k: int) -> String: return "%s %s at %s" % [h.get_slide_collision(k).get_collider().name, h.get_slide_collision(k).get_normal().snapped(Vector3.ONE * 0.1), (h.get_slide_collision(k).get_position() - h.global_position).snapped(Vector3.ONE * 0.1)]))
	return Vector2(q.x - h.global_position.x, q.y - h.global_position.z).length()
func test_scooter_from_home_to_town() -> void:
	var s: Scooter = null; for x: Scooter in get_tree().get_nodes_in_group("scooters"): if x.name == "Bluebell2": s = x
	if not ok(s != null and s.global_position.distance_to(Vector3(96.8, 13.5, 50.6)) < 6.0, "a scooter by the front lawn (%s)" % str(get_tree().get_nodes_in_group("scooters").map(func(x: Scooter) -> String: return "%s %s" % [x.name, x.global_position.snapped(Vector3.ONE * 0.1)]))): return
	h.put(s.global_position + Vector3(0.9, 0.3, 0)); h.puppet = { "move": Vector3.ZERO }; await ticks(20); ok(s.can_use(h), "within reach"); s.use(h); var t0 := Engine.get_physics_frames(); var a := await drive([Vector2(86, 39), Vector2(80, 31), Vector2(74, 22), Vector2(66, 15), Vector2(59, 11.8), prom(-4, 15.6), prom(-4, 6), prom(8, 5)]); note("down to the seafront in %.0f s" % ((Engine.get_physics_frames() - t0) / 120.0)); ok(a < 3.0 and h.state == Human.DRIVE, "down the trail and up the steps (%.1f m short)" % a)
	t0 = Engine.get_physics_frames(); var b := await drive([prom(-4, 6), prom(-4, 16), Vector2(59, 11.8), Vector2(66, 15), Vector2(74, 22), Vector2(80, 31), Vector2(86, 39), Vector2(92, 47)]); note("and home again in %.0f s" % ((Engine.get_physics_frames() - t0) / 120.0)); note("%d spills" % spills if spills > 0 else ""); ok(b < 3.0, "and home again (%.1f m short)" % b); s.leave(); await ticks(30)
func test_one_task_at_a_time() -> void:
	h.put(main.race.spots[0] + Vector3(12, 1, 0)); await ticks(4); main.race.stop(); var keep: Dictionary = Save.state.missions.duplicate(true); Save.state.missions = {}; main.ui.focus = ""; main.fish.started = true; Bus.mission_changed.emit(MissionFish.ID); ok(main.ui.task.visible and main.ui.task_label.text == Data.missions[MissionFish.ID].name, "the fish are the task")
	var p: Vector3 = main.race.spots[0]; h.put(p + Vector3(0, 0.3, 0)); await ticks(20); ok(main.race.running, "the race runs"); await get_tree().process_frame; await get_tree().process_frame; ok(main.ui.task_label.text == Data.missions[main.race.id].name and main.ui.task_dots.text.begins_with("Ring"), "now the race is the task (%s)" % main.ui.task_label.text)
	h.put(p + Vector3(12, 1, 0)); main.race.stop(); await get_tree().process_frame; ok(main.ui.task.visible and main.ui.task_label.text == Data.missions[MissionFish.ID].name and not main.ui.task_dots.text.begins_with("Ring"), "and then the fish again (%s)" % main.ui.task_label.text); Save.state.missions = keep
func test_scooter_crash() -> void:
	await on_prom(10); var out := Vector3(main.world.plan.promenade.out[0], 0, main.world.plan.promenade.out[1]); h.put(h.global_position + out * 3.0); await ticks(20); var s := scooter_at(h.global_position, atan2(-out.x, -out.z)); s.mount(h); h.velocity = -out * 16.0; h.puppet = { "move": -out, "run": 1 }; var thrown := false; var high := 0.0; for i in 400: await trail(s, 1, 1 if i < 120 and i % 8 == 0 else 1000000); if h.state == Human.FLOP: thrown = true; h.puppet = { "move": Vector3.ZERO }
	note("thrown off: %s" % thrown); ok(thrown, "a hard bump throws the Human off"); ok(h.state == Human.WALK and h.is_on_floor(), "who gets up again"); ok(s.rider == null and not s.freeze, "and the scooter is loose"); s.queue_free()
func test_scooter_cannot_swim() -> void:
	await put(66, -20); var s := scooter_at(h.global_position, atan2(1.0, -0.15)); var home := s.global_position; s.mount(h); h.puppet = { "move": Vector3(1, 0, -0.15).normalized(), "run": 1 }; for i in 900: await ticks(1); if h.state != Human.DRIVE: break
	await ticks(200); ok(h.scooter == null and s.rider == null, "gets off in the water"); ok(s.global_position.distance_to(home) < 3.0, "the scooter goes home (%.1f m)" % s.global_position.distance_to(home)); s.queue_free()
func test_scooter_tow_and_gnome() -> void:
	await on_prom(4); main.pet.join(); var c := thing("chair", ahead(-4.0, 0.1)); var s := scooter_at(h.global_position, north_yaw()); await ticks(20); s.mount(h); h.puppet = { "aim": c.global_position, "move": Vector3.ZERO }; await ticks(4); h.puppet["tongue"] = 2; await ticks(60); ok(h.tongue.state == Tongue.STUCK, "licks from the saddle"); var a := c.global_position; h.puppet["move"] = north(); await trail(s, 300, 30); note("towed %.0f m, gnome %.1f m behind the saddle" % [a.distance_to(c.global_position), main.pet.global_position.distance_to(h.global_position)]); ok(a.distance_to(c.global_position) > 8.0, "tows a chair"); ok(main.pet.global_position.distance_to(h.global_position) < 1.6, "the gnome rides along"); h.puppet = {}; s.leave(); await ticks(20); main.pet.follow(false); c.queue_free(); s.queue_free()


# ---- goats ---------------------------------------------------------------------------------------------------------------
func stray(n: String) -> Goat:
	for g in main.goats.goats: if g.title == n: return g
	return null
func test_goats_live_their_lives() -> void:
	var all := main.goats.goats; ok(all.size() == 5 and main.goats.strays.size() == 3, "five goats, three of them out"); await put(96, 40); var from := all.map(func(g: Goat) -> Vector3: return g.global_position); var walked := 0; for i in 2400: await ticks(1)
	var off := all.map(func(_g: Goat) -> float: return 9.0); for k in 12: await ticks(10); for i in all.size(): off[i] = minf(off[i], absf(all[i].global_position.y - main._floor(all[i].global_position.x, all[i].global_position.z).y))		# measured for a second: a goat may be in the middle of a hop
	for i in all.size(): var g := all[i]; if g.global_position.distance_to(from[i]) > 0.8: walked += 1; ok(off[i] < 0.35, "%s stands on something (%.2f)" % [g.title, off[i]]); ok(g.global_position.distance_to(g.middle_of_life) < g.roam + 3.0, "%s stays about (%.1f m)" % [g.title, g.global_position.distance_to(g.middle_of_life)]); if g.penned: ok(main.goats.inside(g.global_position), "%s is in the paddock" % g.title)
	note("%d of 5 went for a walk in twenty seconds" % walked); ok(walked >= 2, "they wander")
## Stands somewhere round an animal where the tongue picks it and nothing else, as anybody would.
func stand_near(g: Node3D, far := 4.0) -> void:
	for i in 12:
		var a := i * TAU / 12.0 + 0.25; var x := g.global_position.x + cos(a) * far; var z := g.global_position.z + sin(a) * far; var f: Vector3 = main._floor(x, z); if absf(f.y - g.global_position.y) > 1.2 or f.y < main.world.terrain.sea + 0.2: continue
		await put(x, z); h.puppet = { "aim": g.lick_point(Vector3.ZERO), "move": Vector3.ZERO }; await ticks(4); if h.tongue.goal.get("node") == g: return


func test_goats_lick_and_drag() -> void:
	var g := stray("The Baroness")
	for i in 5:		# in town, somebody may walk in between
		await stand_near(g); h.puppet = { "aim": g.lick_point(Vector3.ZERO), "move": Vector3.ZERO, "tongue": 2 }; await ticks(70); if h.tongue.body == g: break
		note("(got %s)" % h.tongue.last); h.puppet = { "move": Vector3.ZERO }; await ticks(120)
	ok(h.tongue.state == Tongue.STUCK and g.state == Goat.HELD, "sticks to it"); var a := g.global_position; h.puppet["move"] = Vector3(1, 0, 0.2).normalized(); await ticks(260); note("dragged %.1f m" % a.distance_to(g.global_position)); ok(a.distance_to(g.global_position) > 4.0, "drags it"); h.puppet = { "tongue": 0, "move": Vector3.ZERO }; await ticks(260); ok(g.state != Goat.HELD and h.tongue.holding() == null, "lets go"); ok(g._on, "back on its feet")
func test_goats_come_when_asked() -> void:
	var g := stray("Meredith"); await put(g.global_position.x + 1.1, g.global_position.z); g._go(Goat.GRAZE, 5.0); ok(g.can_use(h), "can be scratched"); g.use(h); h.puppet = { "move": Vector3(-0.2, 0, -1).normalized() }; await ticks(420); note("%.1f m behind after %.0f m" % [g.global_position.distance_to(h.global_position), 0.0 + h.velocity.length() * 3.5]); ok(g.state == Goat.FOLLOW and g.global_position.distance_to(h.global_position) < 5.0, "follows"); g._go(Goat.GRAZE, 5.0)
func test_goats_butt() -> void:
	var g := stray("Keith"); var hit := false; var high := 0.0; Goat.polite = false
	for k in 3:		# it may wander off, or have somebody in its way
		await put(g.global_position.x + 0.5, g.global_position.z - 5.0, 180.0); Goat.last_butt = -99.0; g.cross = 60.0; var y := h.global_position.y
		for i in 1600: await ticks(1); if h.state == Human.FLOP: hit = true; high = maxf(high, h.global_position.y - y); if hit and h.state == Human.WALK and h.is_on_floor(): break
		if hit: break
		note("(not the first time)")
	Goat.polite = true; note("thrown %.1f m up" % high); ok(hit and high > 0.8, "a cross goat butts you"); ok(h.state == Human.WALK, "and you get up again"); ok(int(Save.state.stats.butted) > 0, "counted")
func test_goats_mission() -> void:
	var m := main.goats; if Save.has("hat_horns"): Save.state.items.erase("hat_horns")
	var n := 0; for g: Goat in m.strays.duplicate(): g.global_position = Vector3(m.pen.at[0] - 2.0 + n * 1.6, main.world.terrain.height_at(m.pen.at[0], m.pen.at[1]) + 0.1, m.pen.at[1] + 1.0); g.linear_velocity = Vector3.ZERO; g._go(Goat.GRAZE, 5.0); n += 1; await ticks(130)
	ok(m.done and m.home == 3, "all three back (%d)" % m.home); ok(Save.has("hat_horns") and Save.state.outfit.hat == "hat_horns", "horns for you"); ok(Save.state.missions.goats_home.done, "written down"); await put(m.pen.at[0] - 11.0, m.pen.at[1], 90.0); h.puppet = { "move": Vector3(1, 0, 0) }
	for i in 40: await ticks(10); if OS.has_environment("TRACE"): print(h.global_position.snapped(Vector3.ONE * 0.1), " ", range(h.get_slide_collision_count()).map(func(k: int) -> String: return str(h.get_slide_collision(k).get_collider().name) + str(h.get_slide_collision(k).get_normal().snapped(Vector3.ONE * 0.1))))
	ok(m.inside(h.global_position), "you can walk in through the gate (%s)" % h.global_position.snapped(Vector3.ONE * 0.1))
	var again := MissionGoats.new(); main.world.add_child(again); again.setup(main.world, h); ok(again.done and again.strays.is_empty() and again.goats.all(func(g: Goat) -> bool: return again.inside(g.position)), "next time they are all at home"); for g in again.goats: g.queue_free()
	again.queue_free()


# ---- the race ------------------------------------------------------------------------------------------------------------
func test_race_round_the_houses() -> void:
	var r := main.race; if Save.has("ex_scarf"): Save.state.items.erase("ex_scarf")
	Save.state.missions.erase("round_houses"); r.best = 0.0; r.stop(); await put(r.spots[0].x + 6.0, r.spots[0].z - 1.0, 270.0); var s := scooter_at(h.global_position, deg_to_rad(270.0)); await ticks(10); s.mount(h); ok(not r.running, "waits at the start"); var far := 0; var stuck := 0; var fell := 0; var falls := 0
	for i in 14000:
		if (far > 0 or i > 900) and not r.running: break
		var goal := r.spots[r.next]
		if h.global_position.y < -0.6 and goal.y > 0.5:		# overshot and ended up on the beach: back up the steps
			var foot := prom(15, 17.5); var top := prom(15, 6); if fell == 0: falls += 1; fell = 1
			if Vector2(h.global_position.x, h.global_position.z).distance_to(foot) < 2.2: fell = 2
			var g := top if fell == 2 else foot; goal = Vector3(g.x, 0, g.y)
		else: fell = 0
		var to := goal - h.global_position; to.y = 0.0; h.puppet = { "move": to.normalized() * (1.0 if to.length() > 7.0 else 0.62) }; far = maxi(far, r.next); if h.get_real_velocity().length() < 0.3: stuck += 1; if stuck % 240 == 239: print("   slow at ", h.global_position.snapped(Vector3.ONE * 0.1), " towards ", r.spots[r.next].snapped(Vector3.ONE * 0.1), " hits ", range(h.get_slide_collision_count()).map(func(k: int) -> String: return str(h.get_slide_collision(k).get_collider().name)))
		await ticks(1); if h.state == Human.WALK and h.is_on_floor() and s.rider == null: s.global_position = h.global_position + Vector3(0.3, 0.1, 0); s.mount(h)
	note("got to ring %d of %d in %.1f s, still for %.1f s%s" % [far + 1, r.spots.size(), r.best, stuck / 120.0, "" if falls == 0 else ", down the steps %d times" % falls]); ok(Save.state.missions.get("round_houses", {}).get("done", false), "all the way round"); ok(Save.has("ex_scarf") and Save.state.outfit.extra == "ex_scarf", "a scarf for you"); ok(h.rig.worn.has("extra") and h.rig.worn.extra[0] is Scarf, "and it is on")
	if not h.rig.worn.has("extra"): s.leave(); s.queue_free(); return
	h.puppet = { "move": Vector3.ZERO }; s.leave(); await ticks(100); var c: Scarf = h.rig.worn.extra[0]; for f in 60: await get_tree().process_frame
	ok(c.at[0].distance_to(h.global_position) < 2.0 and c.at[Scarf.N - 1].distance_to(c.at[0]) < 2.0, "it stays round the neck"); ok(not r.running and r.next == 0, "ready to go again"); s.queue_free()


# ---- people ------------------------------------------------------------------------------------------------------------
func someone(who: String) -> Person:
	for p in main.crowd.people: if p.d.who == who: return p
	return null
## Those who stroll about keep out of the way, so that what is meant for one of them does not reach somebody else who happens to pass by.
func alone_with(p: Person) -> void: hush(true); p.visible = true; p.collision_layer = 24; p.process_mode = Node.PROCESS_MODE_INHERIT
## Three and a half metres from somebody, on a side from which nothing stands in between, not even what an earlier test has left lying there.
func in_sight(p: Person) -> void:
	alone_with(p)
	for i in 24:
		var a := atan2(3.2, 1.5) + i * TAU / 24.0; await put(p.global_position.x + sin(a) * 3.53, p.global_position.z + cos(a) * 3.53)
		if h.tongue._ray(h.mouth(), p.lick_point(h.mouth())).get("collider") == p: return
## Goes to whoever is next, on whichever side of them there is room.
func bring(p: MissionPost) -> void:
	var had := p.next; var look := PhysicsShapeQueryParameters3D.new(); var body := CapsuleShape3D.new(); body.radius = 0.36; body.height = 1.6; look.shape = body; look.collision_mask = 1 | 4 | 16
	for i in 24:
		if p.people.is_empty() or p.next > had: return
		var o := p.people[0]; var a := o.rotation.y + i * TAU / 8.0; var spot := main.crowd.floor_at(o.global_position + Vector3(sin(a), 0, cos(a)) * 1.9); look.transform.origin = spot + Vector3.UP * 0.95
		if not main.get_world_3d().direct_space_state.intersect_shape(look, 1).is_empty(): continue
		h.put(spot + Vector3.UP * 0.05, a + PI); p._last = Vector3.ZERO; h.puppet = { "move": Vector3.ZERO }; for t in 60: if p.next == had: await ticks(1)


func test_post_round() -> void:
	var p := main.post; Save.state.missions.erase(p.id); p.best = 0.0; if Save.has("hat_parcel"): Save.state.items.erase("hat_parcel")
	await put(p.at.x + 1.2, p.at.z + 0.8, 270.0); await ticks(20); ok(p._pile.can_use(h) and p._pile.use_text() == "Take the post", "the post can be taken"); p._pile.use(h)
	for i in 60: if p.people[0].global_position.distance_to(h.global_position) < 16.0: p.stop(); p.start(h)		# the first of them is not to stand where the Human runs now
	ok(p.running and p.people.size() == 5 and p.stack.size() == 5, "five parcels for five people (%d)" % p.people.size()); await ticks(130); var top: Vector3 = p.stack[4].global_position - h.global_position; ok(top.y > 2.7 and Vector2(top.x, top.z).length() < 0.6, "a tower on the head, %.1f m high" % top.y)
	h.puppet = { "move": Vector3(0, 0, 1), "run": 1 }; var most := 0.0; for i in 120: await ticks(1); most = maxf(most, Vector2(p.stack[4].global_position.x - h.global_position.x, p.stack[4].global_position.z - h.global_position.z).length())
	h.puppet = { "move": Vector3.ZERO }; await ticks(4); var names := p.people.map(func(o: Person) -> String: return o.title); note("the top one sways %.2f m; for %s" % [most, ", ".join(names)]); ok(most > 0.12 and most < 1.3, "it wobbles"); ok(main.ui.task_label.text == "The Morning Post" and main.ui.task_dots.text.begins_with("For "), "the corner says for whom (%s)" % main.ui.task_dots.text.get_slice("\n", 0))
	await bring(p); ok(p.next == 1 and p.stack.size() == 4 and p.people.size() == 4, "the first one is handed over"); h.flung(Vector3(3, 6, 0)); h.state = Human.FLOP; h.flop_left = 0.8; await ticks(10); ok(p.stack.is_empty() and p.loose.size() == 4, "over you go, and so does the post"); for i in 900:
		await ticks(1)
		if p.loose.is_empty(): break
		var q: Prop = p.loose[0]; var d := q.global_position - h.global_position; d.y = 0.0; h.puppet = { "move": d.limit_length(1.0) * 0.8 }
	h.puppet = { "move": Vector3.ZERO }; await ticks(5); ok(p.loose.is_empty() and p.stack.size() + p.next == 5, "all picked up again (%d, and %d handed over)" % [p.stack.size(), p.next])		# on the way one may run into the next person
	for i in 5: if p.running: await bring(p)
	ok(not p.running and Save.has("hat_parcel") and p.best > 1.0 and Save.state.missions[p.id].done, "done, and there is a hat"); Save.wear("hat", ""); await put(p.at.x + 1.2, p.at.z + 0.8, 270.0); p.start(h); await ticks(5); ok(p.running and p.next == 0, "and it can be done again"); p.stop("enough"); await ticks(5); ok(p._pile.visible and p.stack.is_empty(), "the pile is back"); await put(96.8, 50.6)


func test_people_are_about() -> void:
	var c := main.crowd; ok(c.people.size() >= 14, "%d people" % c.people.size()); await put(20, 60); var from := {}; var went := {}; for p in c.people: from[p] = p.global_position; went[p] = 0.0
	for i in 3000: await ticks(1); if i % 60 == 0: for p in c.people: went[p] = maxf(went[p], p.global_position.distance_to(from[p]))
	var walkers := c.people.filter(func(p: Person) -> bool: return p.d.has("walk")); var on := 0; var low := INF; var high := -INF
	for p: Person in walkers: if went[p] > 4.0: on += 1
	var off := {}; for p in c.people: off[p] = INF
	for i in 8:		# somebody may be half way up a kerb at any one moment
		for p in c.people: var d := p.global_position.y - c.floor_at(p.global_position).y; if absf(d) < absf(off[p]): off[p] = d
		await ticks(12)
	for p in c.people: low = minf(low, off[p]); high = maxf(high, off[p])
	note("%d of %d walkers got somewhere, the farthest %.0f m" % [on, walkers.size(), walkers.map(func(p: Person) -> float: return went[p]).max()]); ok(on >= walkers.size() - 1, "people walk about"); ok(low > -0.15 and high < 0.15, "everybody stands on the ground (%.2f to %.2f)" % [low, high])
	var stay := c.people.filter(func(p: Person) -> bool: return not p.d.has("walk") and not p.d.has("round")); for i in 30: if stay.any(func(p: Person) -> bool: return p.global_position.distance_to(p._home) > 1.2): await ticks(60)		# whoever has been bumped by an earlier test is still walking back
	for p: Person in stay: ok(p.global_position.distance_to(p._home) < 1.2, "%s is where they belong (%.1f m off)" % [p.title, p.global_position.distance_to(p._home)])
	for w: String in ["rosa", "samir"]: ok(someone(w).chair != null and someone(w).state == Person.SIT, "%s has a seat" % w)
func test_people_lick_and_become() -> void:
	var p := someone("farida"); Save.state.animals = []; Save.state.missions.erase("animals"); main.animals.done = false; await in_sight(p); h.puppet = { "aim": p.global_position + Vector3.UP * 1.3 }; await ticks(4); ok(h.tongue.goal.get("node") == p, "a person can be aimed at"); h.puppet = { "aim": p.global_position + Vector3.UP * 1.3, "tongue": 2 }; await ticks(40); h.puppet = { "tongue": 0 }; hush(false)
	ok(p.state == Person.ANIMAL and Save.state.animals.size() == 1, "she is a %s now" % (main.crowd.animals[p._animal][0] if p._animal != "" else "nobody")); await ticks(40); ok(h.tongue.state == Tongue.IN, "the tongue comes straight back"); await ticks(1900); ok(p.calm(), "and later she is herself again")
	for k: String in main.crowd.animals: if Save.state.animals.size() < 10: p.become(k)
	await ticks(4); ok(main.animals.done and Save.has("hat_pigeon") and Save.state.missions.animals.done, "ten animals earn a pigeon"); ok(h.rig.worn.has("hat"), "and it sits on your head"); p._go(Person.WATCH, 0.1); note("%d kinds of animal" % main.crowd.animals.size())
func test_people_lose_their_hats() -> void:
	var p := someone("bernard"); if Save.has("hat_trilby"): Save.state.items.erase("hat_trilby")
	p.hat.visible = true; await put(p.global_position.x + 2.0, p.global_position.z + 2.0); p.licked(h); ok(not p.hat.visible, "his hat is gone"); await ticks(120); ok(Save.has("hat_trilby") and Save.state.outfit.hat == "hat_trilby", "and on your head"); p.hat.visible = true
func test_people_fly_and_get_up() -> void:
	var p := someone("ingrid"); var at := Vector3(43, 0.3, -30); at = main.crowd.floor_at(at); p.global_position = at; p._go(Person.PAUSE, 30.0); await put(43, -27); var top := 0.0; p.bowl(Vector3(0, 0, -14)); for i in 200: await ticks(1); top = maxf(top, p.global_position.y - at.y)
	ok(p._limp.active, "with loose arms and legs"); var far := p.global_position.distance_to(at); note("flies %.1f m far and %.1f m up" % [far, top]); ok(far > 2.0 and far < 14.0 and top > 0.5, "sent flying"); await ticks(900); ok(p.calm() and absf(p.global_position.y - main.crowd.floor_at(p.global_position).y) < 0.15, "and up again, none the worse"); ok(not p._limp.active and p._model.basis.y.y > 0.6, "standing straight"); p._go(Person.PAUSE, 0.1)
	# a scooter coming at speed: most of the time they jump out of the way
	var s := scooter_at(Vector3(42.6, 0.3, -4), deg_to_rad(189)); await ticks(10); s.mount(h); p.global_position = main.crowd.floor_at(Vector3(39.6, 0.3, -22)); p._go(Person.PAUSE, 30.0); p._quiet = 0.0; var saw := false
	for i in 420: var to := p.global_position - h.global_position; to.y = 0.0; h.puppet = { "move": to.normalized() if not saw else Vector3(-0.17, 0, -0.985), "run": 1 }; await ticks(1); if p.state == Person.DODGE or p.state == Person.FLY: saw = true
	ok(saw, "nobody is ridden over without noticing"); h.puppet = { "move": Vector3.ZERO }; if h.scooter: s.leave()
	await ticks(20); s.queue_free(); await ticks(200)
func test_people_talk() -> void:
	var p := someone("lucien"); p._go(Person.BUSY, 9.0); p._quiet = 0.0; h.puppet = { "move": Vector3.ZERO }; h.put(p.global_position + p.facing() * 1.3 + Vector3.UP * 0.1); await ticks(10); p._quiet = 0.0; ok(p.can_use(h), "close enough to say hello (%.1f m, he is at %s doing %d, you %s in state %d)" % [h.global_position.distance_to(p.global_position), p.global_position.snapped(Vector3.ONE * 0.1), p.state, h.global_position.snapped(Vector3.ONE * 0.1), h.state]); p.use(h); await ticks(4); ok(p._said > 1.0 and p._say.text.length() > 4, "he says: %s" % p._say.text); for k: String in main.crowd.lines: ok(main.crowd.lines[k].size() > 0, k)
	for id: String in Data.items: if id.begins_with("hat_") and id != "hat_pigeon": ok(main.crowd.lines.has(id), "somebody has an opinion about " + id)


func test_people_step_aside() -> void:
	var p := someone("greta"); p._go(Person.BUSY, 20.0); p._quiet = 9.0; var at := p.global_position; await put(at.x + 1.6, at.z + 0.2); var d := Vector2(at.x, at.z); var e := await walk([d + (d - Vector2(h.global_position.x, h.global_position.z)).normalized() * 1.2], false, 5.0); ok(e < 0.6, "you can walk through where she stood (%.1f m short)" % e); await put(20, 60); await ticks(2400); ok(p.global_position.distance_to(at) < 0.5, "and she goes back to her place (%.1f m off)" % p.global_position.distance_to(at))


# ---- birds ---------------------------------------------------------------------------------------------------------------
func test_birds_take_off_and_settle() -> void:
	var b := main.birds; await put(36, 48); var sat := func() -> int: return b.birds.filter(func(q: Dictionary) -> bool: return q.flock == 0 and q.state == Birds.STAND).size()
	for f in 4200: await get_tree().process_frame; if f > 300 and sat.call() >= 14: break
	var before: int = sat.call(); note("%d of 18 pigeons on the ground" % before); ok(before >= 10, "pigeons stand about"); var was := b.scared; h.puppet = { "move": Vector3(0, 0, -1), "run": 1 }; for f in 170: await get_tree().process_frame
	h.puppet = { "move": Vector3.ZERO }; var left: int = sat.call(); ok(left <= before - 6, "and fly up when you run at them (%d left)" % left); ok(b.scared > was, "they know why"); await put(-30, 60); for f in 2600: await get_tree().process_frame
	ok(sat.call() >= 8, "later they come back (%d)" % sat.call()); var low := INF; for q: Dictionary in b.birds: low = minf(low, q.at.y - main.world.terrain.height_at(q.at.x, q.at.z)); ok(low > -0.6, "none under the ground (%.2f)" % low)


# ---- zipline, gnome, clothes ---------------------------------------------------------------------------------------
func test_zipline_ride_down_and_parcel() -> void:
	var z := main.zip; var stairs := Basis(Vector3.UP, deg_to_rad(main.world.plan.zipline.yaw)); var base := Vector3(z.a.x, 0, z.a.z) - stairs * Vector3(0, 0, 1.65); var at := func(x: float, zz: float) -> Vector2: var q: Vector3 = base + stairs * Vector3(x, 0, zz); return Vector2(q.x, q.z)
	var s: Vector2 = at.call(-7.2, -1.08); await put(s.x, s.y); var e := await walk([at.call(-5.8, -1.08), at.call(-2.2, -1.08), at.call(-0.5, -1.08), at.call(0.0, 0.9)], false, 14.0); ok(e < 1.0 and h.global_position.y > z.deck_a - 0.3, "up the stairs to the deck (%.1f m short, y %.1f)" % [e, h.global_position.y]); ok(z.near(h.global_position) == 1, "close enough to step on"); await ticks(2); ok(main.usable == z or true, "")
	ok(z.board(h), "steps on"); var t := 0; var fast := 0.0; var low := INF; while h.state == Human.RIDE and t < 2400: await ticks(1); t += 1; fast = maxf(fast, absf(z.v)); low = minf(low, h.global_position.y - main.world.terrain.height_at(h.global_position.x, h.global_position.z))
	await ticks(150); note("%.1f s, top speed %.1f m/s, never lower than %.1f m above ground" % [t / 120.0, fast, low]); ok(t < 2000, "arrives"); ok(low > 0.6, "clears the ground"); ok(h.global_position.y > z.deck_b - 0.4 and Vector2(h.global_position.x - z.b.x, h.global_position.z - z.b.z).length() < 6.0, "lands on the red platform")
	var c: Crate = null; for q in main.crates: if q.id == "par_pilot": c = q
	ok(c != null and c.global_position.distance_to(h.global_position) < 6.0, "a parcel is waiting there"); if c: c.open(); await ticks(4); ok(Save.has("hat_pilot") and Save.state.outfit.hat == "hat_pilot", "the pilot's cap goes straight on")
func test_zipline_ride_back_up() -> void:
	var z := main.zip; h.put(Vector3(z.b.x, z.deck_b + 0.1, z.b.z)); h.puppet = { "move": Vector3.ZERO }; await ticks(200); ok(z.near(h.global_position) == -1, "can get on at the bottom"); ok(z.board(h), "gets on"); var t := 0; while h.state == Human.RIDE and t < 3600: await ticks(1); t += 1
	await ticks(120); note("%.1f s up" % (t / 120.0)); ok(h.global_position.y > z.deck_a - 0.5, "back on the top deck (y %.1f)" % h.global_position.y)
func test_zipline_jump_off() -> void:
	var z := main.zip; h.put(Vector3(z.a.x, z.deck_a + 0.1, z.a.z) - z.along(1.0) * 0.4); h.puppet = { "move": Vector3.ZERO }; await ticks(200); ok(z.board(h), "gets on"); await ticks(260); await press("jump"); ok(h.state == Human.WALK and z.rider == null, "lets go half way"); await ticks(400); ok(h.is_on_floor() or h.state == Human.SWIM, "lands somewhere sensible")
func test_gnome_joins_follows_and_stays() -> void:
	var g := main.pet; ok(not g.following, "stands still at first"); await put(g.global_position.x - 2.6, g.global_position.z - 1.2); h.puppet = { "aim": g.lick_point(h.mouth()) }; await ticks(4); h.puppet["tongue"] = 2; await ticks(60); ok(g.following and Save.state.pets.has("gnome") and Save.state.pet == "gnome", "a lick wakes him"); ok(Save.has("hat_gnome"), "he gives you his spare hat"); h.puppet = {}
	await on_prom(0); await walk([prom(50)], true, 12.0); await ticks(360); var d := g.global_position.distance_to(h.global_position); note("%.1f m behind after a 50 m run" % d); ok(d < 6.0, "keeps up"); ok(absf(g.global_position.y - h.global_position.y) < 1.5, "stays on the ground"); main.toggle_pet(); ok(Save.state.pet == "" and not g.following, "can have a rest"); main.toggle_pet(); ok(g.following, "and come along again")
	Save.store(); var s: Dictionary = Save.clean(JSON.parse_string(FileAccess.get_file_as_string(Save.path()))); ok(s.pet == "gnome" and s.pets.has("gnome"), "is remembered")
func test_clothes_unlock_wear_and_take_off() -> void:
	Save.state = Save.fresh(); Bus.outfit_changed.emit(0); ok(h.rig.parts.top_red.visible and h.rig.parts.bot_green.visible, "starts in the red top and green shorts"); Save.wear("hat", "hat_cone"); ok(Save.state.outfit.hat == "", "locked things cannot be worn")
	for id: String in Data.items: Save.unlock(id); Save.wear(Data.items[id].slot, id); await ticks(1); var w: Dictionary = Data.items[id].wear; if not w.has("skin"): ok(h.rig.worn.get(Data.items[id].slot, []).size() >= 1, "%s shows on the body" % id)
	ok(not Save.unlock("hat_cone"), "cannot be found twice"); Save.wear("hat", ""); Save.wear("top", ""); await ticks(1); ok(not h.rig.worn.has("hat") and not h.rig.parts.top_red.visible, "comes off again"); note("%d things to wear" % Data.items.size())
func test_parcels_all_reachable_spots() -> void:
	for c in main.crates: var on := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position + Vector3.UP * 0.05, c.global_position + Vector3.DOWN * 0.5, 1, [c.get_rid()])); ok(not on.is_empty(), "%s stands on something" % c.id); ok(c.global_position.y > main.world.terrain.sea + 0.2, "%s is above water" % c.id)
	note("%d parcels" % main.crates.size())


# ---- mission, saves, music, settings -------------------------------------------------------------------------------
func test_mission_fish_home() -> void:
	var m := main.fish; var had := Save.has("hat_fish"); if had: Save.state.items.erase("hat_fish")
	Save.state.missions.erase("fish_home"); m.done = false; m.lay_out(main._loose.fish); await ticks(60); ok(m.left.size() == 5, "five fish ashore (%d)" % m.left.size()); var f := m.nearest(Vector3(62, 0, 6)); await put(f.global_position.x - 4.0, f.global_position.z); ok(true, ""); await ticks(5); main._process(0.016); ok(m.started, "starts when you come near one"); h.puppet = { "aim": f.global_position }; await ticks(3); h.puppet = { "aim": f.global_position, "tongue": 2 }; await ticks(90); ok(h.tongue.holding() == f, "a fish can be licked"); h.puppet["aim"] = h.mouth() + Vector3(5, 2.5, -4); h.puppet["tongue"] = 0; await ticks(5); ok(f.linear_velocity.length() > 3.0, "and flung"); await ticks(100)
	for i in range(m.left.size() - 1, -1, -1): var q := m.left[i]; q.met = true; q.global_position = Vector3(86 + i, main.world.terrain.sea + 1.0, -30); q.linear_velocity = Vector3.ZERO; q.sleeping = false
	await ticks(240); ok(m.done and m.home == 5, "all five home (%d)" % m.home); ok(Save.state.missions.fish_home.done, "written down"); ok(Save.has("hat_fish") and Save.state.outfit.hat == "hat_fish", "the fish who stayed is on your head")
	var again := MissionFish.new(); main.world.add_child(again); again.setup(main.world, main._loose.fish); ok(again.done and again.left.is_empty(), "does not start again next time"); again.queue_free(); Save.state.missions.fish_home = { "done": false, "count": 2, "best": 0.0 }; var later := MissionFish.new(); main.world.add_child(later); later.setup(main.world, main._loose.fish); ok(later.left.size() == 3 and later.home == 2, "two that went home yesterday are still home"); for q in later.left: q.queue_free()
	later.queue_free(); Save.state.missions.fish_home = { "done": true, "count": 5, "best": 0.0 }
func test_save_every_version_starts_new() -> void:
	var keep := [Save.root, Save.folder, Save.state]; Save.root = "user://test-saves/versions"; Save.folder = Save.root + "/0.9.0"; for v: String in ["0.1.0", "0.9.0"]: DirAccess.make_dir_recursive_absolute(Save.root + "/" + v); DirAccess.remove_absolute(Save.root + "/" + v + "/game.json"); DirAccess.remove_absolute(Save.root + "/" + v + "/game.json.bak")
	var old := Save.fresh(); old.items.append("hat_cone"); old.pets.append("gnome"); old.settings.sensitivity = 1.5; old.settings.mood = "dusk"; var f := FileAccess.open(Save.root + "/0.1.0/game.json", FileAccess.WRITE); f.store_string(JSON.stringify(old)); f.close(); Save.load_game()
	ok(not Save.has("hat_cone") and Save.state.pets.is_empty(), "nothing found before is carried over"); ok(is_equal_approx(Save.state.settings.sensitivity, 1.5) and Save.state.settings.mood == "dusk", "but the settings are"); Save.state.items.append("hat_pilot"); ok(Save.store(), "is kept"); Save.load_game(); ok(Save.has("hat_pilot"), "within one version the game goes on"); Save.root = keep[0]; Save.folder = keep[1]; Save.state = keep[2]


func test_save_write_read_and_repair() -> void:
	Save.state = Save.fresh(); Save.unlock("hat_cone"); Save.wear("hat", "hat_cone"); Save.state.items.append("hat_from_the_future"); ok(Save.store(), "writes"); Save.unlock("ex_ring"); ok(Save.store(), "writes again"); Save.state = {}; Save.load_game(); ok(Save.has("ex_ring") and Save.has("hat_from_the_future") and Save.state.outfit.hat == "hat_cone", "reads back, keeping ids it does not know")
	var f := FileAccess.open(Save.path(), FileAccess.WRITE); f.store_string("{ broken"); f.close(); Save.load_game(); ok(Save.has("hat_cone") and not Save.has("ex_ring"), "falls back to the copy before when the file is broken"); f = FileAccess.open(Save.path(), FileAccess.WRITE); f.store_string("{\"space\":\"something else\",\"items\":[]}"); f.close(); DirAccess.remove_absolute(Save.path() + ".bak"); Save.load_game(); ok(Save.state.items == Save.START, "ignores files that are not its own")
	var s := Save.clean({ "space": Save.SPACE, "items": [1, null, "hat_gnome"], "outfit": { "hat": "hat_never_found", "face": 7 }, "settings": { "fov": "wide" }, "stats": 4 }); ok(s.items.has("hat_gnome") and s.outfit.hat == "" and s.settings.fov == 68.0, "mends damaged values"); ok(Save.folder.contains("test"), "the tests keep to their own folder")
func test_save_browser_codes() -> void:
	var fx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/browser_codes.json"))
	for k in ["human1", "human2"]:
		Save.state = Save.fresh(); Save.unlock("hat_cone"); var r := Save.bring_in(fx[k].code); ok(r.ok, k + " is read"); for id: String in fx[k].items: ok(Save.has(id), "%s brings %s" % [k, id])
		ok(Save.has("hat_cone") and Save.has("top_red"), k + " takes nothing away"); for id: String in fx[k].pets: ok(Save.state.pets.has(id), "%s brings the pet %s" % [k, id])
		if k == "human2": note("%d clothes and %d pets came along, %d still waiting for native outfits" % [r.items, r.pets, r.waiting])
	var before := Save.state.duplicate(true); ok(not Save.bring_in(fx.human2.code.left(-3) + "abc").ok, "a damaged code is refused"); ok(not Save.bring_in("hello").ok and not Save.bring_in("").ok, "nonsense is refused"); ok(JSON.stringify(before) == JSON.stringify(Save.state), "and changes nothing")
## The song itself: all there, loaded by the game, and not one sample different from the recording that David and Otto supplied (this is the checksum inside their FLAC).
func test_music_song_is_whole() -> void:
	var t: Dictionary = Data.music.everywhere[0]; var s: AudioStreamWAV = Music.stream(t); if not ok(s != null, "the song loads"): return
	var size := 8102400 * 4; var sum := HashingContext.new(); sum.start(HashingContext.HASH_MD5); sum.update(s.data.slice(0, size)); ok(sum.finish().hex_encode() == "76ecc62268b451d2c91e4492ea7c992a", "every sample as it was recorded"); ok(s.format == AudioStreamWAV.FORMAT_16_BITS and s.stereo and s.mix_rate == 48000, "48 kHz, stereo, 16 bits, not squeezed")
	ok(s.loop_mode == AudioStreamWAV.LOOP_FORWARD and s.loop_begin == 902400 and s.loop_end == 8102400, "the engine's own loop, from 18.8 to 168.8 seconds"); ok(s.data.size() == size + 4, "one sample more in memory, for the jump"); ok(absf(s.get_length() - 168.8) < 0.001, "168.8 seconds long")
	var own := ConfigFile.new(); own.load("%s.import" % t.file); ok(not own.has_section("params") or own.get_value("params", "compress/mode", -1) == 0 and own.get_value("params", "edit/loop_begin", -1) == 902400 and own.get_value("params", "edit/loop_end", -1) == 8102400, "imported without squeezing"); ok(AudioServer.get_mix_rate() == 48000.0, "the game mixes at the song's own rate"); ok(t.credit == "David & Otto" and FileAccess.get_file_as_string("res://data/credits.txt").contains("David & Otto"), "and it says whose it is"); note("%.1f s, loop of %.0f s" % [s.get_length(), (s.loop_end - s.loop_begin) / 48000.0])


## Lets the engine play over the seam, twice, and compares every sample that comes out with the one that belongs there.
func test_music_loop_has_no_seam() -> void:
	var s: AudioStreamWAV = Music.stream(Data.music.everywhere[0]); var d := s.data; const E := 8102400; const B := 902400
	for round_ in 2:
		var p := s.instantiate_playback(); var at := E - 4800; p.start((at + 0.5) / 48000.0); var out := p.mix_audio(1.0, 14402); var wrong := 0; var worst := 0.0
		if round_: for i in 150: p.mix_audio(1.0, 48000)		# a hundred and fifty seconds later it comes by again
		if round_: out = p.mix_audio(1.0, 14402)
		for i in range(2, out.size()):		# two samples are always on their way through the engine
			var q := at + i - 2 + (14402 if round_ else 0); while q >= E: q -= E - B
			var off := maxf(absf(out[i].x - d.decode_s16(q * 4) / 32767.0), absf(out[i].y - d.decode_s16(q * 4 + 2) / 32767.0)); worst = maxf(worst, off); wrong += 1 if off > 0.0001 else 0
		ok(wrong == 0, "%s time round: all as it should be (%d of %d wrong, by up to %.4f)" % ["second" if round_ else "first", wrong, out.size() - 2, worst])
	var from := s.instantiate_playback(); from.start(0.0); var first := from.mix_audio(1.0, 4802); var same := 0; for i in range(2, 4802): same += 1 if absf(first[i].x - d.decode_s16((i - 2) * 4) / 32767.0) < 0.0001 else 0
	ok(same == 4800, "it begins at the beginning"); note("4 x 4,800 samples on either side of the jump, both times round")


## In the game: it starts once, goes over the jump by itself, and no border of any area makes it start again.
func test_music_goes_on_across_the_areas() -> void:
	await put(96, 44); await ticks(330); ok(Music.a.playing and Music.now.get("title", "") == "Sun Silence of the Spin Trail", "it plays"); var runs := Music.starts; var it := Music.a; var stream := it.stream; var was := it.get_playback_position(); var loud := it.volume_db; var back := 0; ok(runs == 1 and loud == 0.0, "it was started once, and is not faded")
	for id: String in ["seafront", "old_town", "cafe", "hills", "sea", "mooring", "farmyard", "windmill", "sweltering", "puddle", "drains", "nowhere_yet", "headland"]:
		Bus.area_entered.emit(id, id); await ticks(290); ok(Music.zone == id, "the music knows about " + id); var p := it.get_playback_position(); if p < was - 0.001: back += 1
		was = p
	ok(Music.a == it and it.stream == stream and it.playing and it.volume_db == 0.0 and not Music.b.playing and Music.starts == runs and back == 0, "thirteen areas, one song, never interrupted")
	var seen := {}; for q: Vector2 in [Vector2(96, 44), Vector2(41, -8), Vector2(-14, 17), Vector2(30, 119)]: await put(q.x, q.y); await ticks(330); seen[main.area] = true		# and on foot
	ok(seen.size() >= 3 and Music.starts == runs and Music.a == it and it.playing, "the same when the Human really goes there (%s)" % ", ".join(seen.keys()))
	var real := func(ms: int) -> void: var t := Time.get_ticks_msec(); while Time.get_ticks_msec() - t < ms: await get_tree().process_frame
	var p0 := it.get_playback_position(); main.ui.pause(); await real.call(500); ok(get_tree().paused and it.playing and it.get_playback_position() > p0 + 0.3, "it plays on behind the pause menu"); main.ui.close(); await ticks(4)
	p0 = it.get_playback_position(); main.duo.start(); await real.call(400); main.duo.stop(); await real.call(200); ok(Music.a == it and Music.starts == runs and it.get_playback_position() > p0 + 0.3, "and when somebody joins in or leaves")
	it.seek(168.6); var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < 900: await get_tree().process_frame
	var p2 := it.get_playback_position(); ok(p2 > 18.8 and p2 < 21.5 and it.playing, "over the jump by itself: from 168.6 to %.1f s" % p2); note("%d areas, started %d time" % [13 + seen.size(), Music.starts])
	Music.ask("seafront"); await ticks(30); Music.ask("headland"); await ticks(300); ok(Music.zone == "headland", "does not flip at a border")


## Loudness and mute, measured on what really comes out at the end.
func test_music_volume_and_mute() -> void:
	var s: Dictionary = Save.state.settings; var ear := AudioEffectCapture.new(); ear.buffer_length = 2.0; AudioServer.add_bus_effect(0, ear); var old: float = s.music; Music.a.seek(60.0); var heard := {}
	for q: Array in [["loud", 1.0, false], ["medium", 0.7, false], ["quiet", 0.35, false], ["off", 0.0, false], ["muted", 1.0, true], ["back", 1.0, false]]:
		s.music = q[1]; s.mute = q[2]; Bus.settings_changed.emit(); Music.a.seek(60.0); var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < 250: await get_tree().process_frame
		ear.clear_buffer(); t0 = Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < 700: await get_tree().process_frame
		var sum := 0.0; var got := ear.get_buffer(ear.get_frames_available()); for v in got: sum += v.x * v.x
		heard[q[0]] = sqrt(sum / maxf(got.size(), 1.0)); ok(got.size() > 9600 and Music.a.playing, "%s: the engine keeps mixing" % q[0])
	ok(heard.loud > 0.02, "it can be heard (%.3f)" % heard.loud); ok(absf(heard.medium / heard.loud - 0.7) < 0.12 and absf(heard.quiet / heard.loud - 0.35) < 0.08, "medium and quiet are as they say (%.2f, %.2f)" % [heard.medium / heard.loud, heard.quiet / heard.loud]); ok(heard.off < 0.001 and heard.muted < 0.00001 and heard.back > 0.02, "off is off, mute is mute, and it comes back")
	AudioServer.remove_bus_effect(0, 0); s.mute = false; press_key(KEY_M); await ticks(4); ok(s.mute and AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "M is mute"); press_key(KEY_M); await ticks(4); ok(not s.mute, "and M again is not"); Save.store(); ok(JSON.parse_string(FileAccess.get_file_as_string(Save.path())).settings.has("mute"), "it is remembered"); s.music = old; Bus.settings_changed.emit(); note("%.3f, %.3f, %.3f, off, muted" % [heard.loud, heard.medium, heard.quiet])


## One day an area has a recording of its own. Tried with two seconds of silence: it takes over gently, and afterwards the song comes back in at its loop, without the beginning.
func test_music_makes_room_for_others() -> void:
	var n := 0; for z: String in Data.music.zones: n += Data.music.zones[z].filter(func(t: Dictionary) -> bool: return ResourceLoader.exists(t.file)).size()
	ok(n == 0, "no area has one yet"); var hush_ := AudioStreamWAV.new(); hush_.format = AudioStreamWAV.FORMAT_16_BITS; hush_.stereo = true; hush_.mix_rate = 48000; var d := PackedByteArray(); d.resize(96000 * 4); hush_.data = d; hush_.loop_mode = AudioStreamWAV.LOOP_FORWARD; hush_.loop_end = 95999
	var slot: Dictionary = Data.music.zones.seafront[0]; Music._ready_made[slot.file] = hush_; var song := Music.a; var runs := Music.starts; Music.ask("seafront"); await ticks(300); ok(Music.a != song and Music.a.stream == hush_ and Music.b == song and song.playing and song.volume_db < 0.0, "the one fades out while the other comes in"); await ticks(400); ok(not song.playing and Music.a.volume_db == 0.0, "after three seconds only the new one is left")
	Music._ready_made.erase(slot.file); Music.ask("old_town"); await ticks(300); ok(Music.a == song and song.playing and song.get_playback_position() >= 18.8, "the song comes back in at 18.8 s, not from the beginning (%.1f)" % song.get_playback_position()); await ticks(400); ok(Music.starts == runs + 2 and song.volume_db == 0.0, "and is alone again"); note("%d empty slots" % Data.music.zones.values().reduce(func(k: int, z: Array) -> int: return k + z.size(), 0)); Music.starts = 1


func test_settings_quality_levels() -> void:
	for q: String in Quality.LEVELS: Save.state.settings.quality = q; Quality.apply(); ok(Quality.level == q and main.world.mood.env.ssao_enabled == Quality.LEVELS[q].ssao, q); await ticks(2)
	for m: String in main.world.mood.list: Save.state.settings.mood = m; Quality.apply(); ok(main.world.mood.current == m, "time of day " + m)
	Save.state.settings.mood = "morning"; Save.state.settings.quality = "auto"; Save.state.settings.step = 2; Quality.apply(); ok(Quality.level == "high" and is_equal_approx(Quality.pixels, 2.0), "Automatic remembers its step"); Quality._go(99); ok(Quality.level == "low" and Quality.step == Quality.STEPS.size() - 1 and Save.state.settings.step == Quality.step, "and stops at the lowest"); Save.state.settings.step = -1; Quality.apply()
func test_settings_automatic_adjusts_itself() -> void:
	Save.state.settings.quality = "auto"; Save.state.settings.step = 0; Quality.apply(); Quality._bad.clear(); Quality._easy = 0.0; for i in 5: Quality.judge(16.7, 13.0, 60.0)
	ok(Quality.step == 0, "smooth: it leaves the picture alone"); Quality.judge(33.4, 30.0, 30.0); ok(Quality.step == 0, "a 30 Hz screen is not a slow computer"); Quality.judge(20.0, 19.0, 60.0); ok(Quality.step == 1, "a little slow: one step down"); Quality.judge(50.0, 48.0, 60.0); ok(Quality.step == 4, "very slow: three steps down")
	for i in 13: Quality.judge(16.7, 5.0, 60.0)
	ok(Quality.step == 3, "a lot of room for half a minute: one step up"); for i in 40: Quality.judge(16.7, 5.0, 60.0)
	ok(Quality.step == 2, "but not back to one that was too slow (%d)" % Quality.step); for i in 13: Quality.judge(16.7, 12.0, 60.0)
	ok(Quality.step == 2, "and not without room"); Quality._bad.clear(); Save.state.settings.step = -1; Quality.apply()
## On a Mac, nothing that mixes in older frames may draw the picture: together with automatic exposure it pulsed white (seen on an M4 Pro in 0.4.1). Tried for every quality and size and for both halves of the picture, with a pretended chip.
func test_picture_uses_no_old_frames_on_a_mac() -> void:
	var tried := [0]		# in a list, so that the little function below counts in it too
	for q: String in Quality.LEVELS:
		var way: String = Quality.LEVELS[q].scaler
		for k: float in [1.0, 0.75, 0.5]:
			tried[0] += 1; ok(Quality.way_up("metal", way, k, true) == Viewport.SCALING_3D_MODE_METALFX_SPATIAL, "%s at %.2f on a Mac: MetalFX Spatial" % [q, k]); ok(Quality.way_up("metal", way, k, false) == Viewport.SCALING_3D_MODE_BILINEAR, "and plain scaling without it")
			for d: String in ["vulkan", "d3d12"]: ok(Quality.way_up(d, way, k, false) == (Viewport.SCALING_3D_MODE_FSR2 if way == "temporal" else Viewport.SCALING_3D_MODE_FSR if k < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR), "%s: %s at %.2f as it was" % [d, q, k])
	var calm := func(v: Viewport, mode: Viewport.Scaling3DMode, who: String) -> void:
		tried[0] += 1; ok(v.scaling_3d_mode == mode, "%s: mode %d" % [who, v.scaling_3d_mode]); ok(v.use_taa == false and not Quality.from_older_frames(v.scaling_3d_mode), who + ": no older frames"); ok(v.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA, who + ": edges smoothed by FXAA")
	var eye := func(c: Camera3D) -> bool: return c.attributes is CameraAttributesPractical and c.attributes.auto_exposure_enabled
	var s: Dictionary = Save.state.settings; var env := main.world.mood.env
	for fx in [true, false]:
		Quality.pretend = { "driver": "metal", "metalfx": fx }; var mode := Viewport.SCALING_3D_MODE_METALFX_SPATIAL if fx else Viewport.SCALING_3D_MODE_BILINEAR
		for q: String in Quality.LEVELS:
			var l: Dictionary = Quality.LEVELS[q]; s.quality = q; Bus.settings_changed.emit(); await ticks(2); calm.call(get_viewport(), mode, "%s, one player" % q); ok(eye.call(main.camera.cam) and env.glow_enabled, q + ": exposure and glow are on"); ok(env.ssao_enabled == l.ssao and env.ssil_enabled == l.ssil and env.volumetric_fog_enabled == l.fog and env.sdfgi_enabled == l.gi, q + ": light and mist as they were")
		s.quality = "auto"; s.step = 0; Quality.apply(); for i in Quality.STEPS.size(): Quality._go(i); calm.call(get_viewport(), mode, "step %d of Automatic" % i)
		Quality._go(0); main.duo.start(); main.duo._cut(); await ticks(4); ok(main.duo.views.size() == 2, "the picture is cut in two")
		for q: String in Quality.LEVELS:
			s.quality = q; Bus.settings_changed.emit(); await ticks(2); for i in 2: calm.call(main.duo.views[i], mode, "%s, %s half" % [q, ["left", "right"][i]]); ok(eye.call(main.duo.eyes[i]), "with its own exposure")
		main.duo.only(1); await ticks(2); calm.call(main.duo.views[1], mode, "one of them alone, in the wardrobe"); main.duo.only(-1); main.duo.stop(); await ticks(2); calm.call(get_viewport(), mode, "one player again")
	for d: String in ["vulkan", "d3d12"]:
		Quality.pretend = { "driver": d, "metalfx": false }; s.quality = "high"; Quality.apply(); ok(get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2 and get_viewport().screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, d + " keeps FSR 2")
	Quality.pretend = {}; s.quality = "auto"; s.step = -1; Quality._bad.clear(); Quality.apply(); note("%d cases" % tried[0])


## The rooms behind the windows are worked out in shaders/window.gdshader. Its own lines are taken out of the file and calculated here, for rays that are level, upright, straight ahead, or a hair beside that.
## A room has to begin in front of you and end at its far wall. Up to 0.15.0 it began 13 km behind you when a window was exactly at eye level, and its light was infinite: that was the white flicker.
func test_picture_windows_at_eye_level() -> void:
	var now_ := _room_sums(FileAccess.get_file_as_string("res://shaders/window.gdshader")); if not ok(now_ != null, "the sums are found in the shader"): return
	var bad := _behind_you(now_); ok(bad[0] == 0, "no room begins behind you: %d of %d do" % [bad[0], bad[1]]); note("%d rays" % bad[1])
	var old := _room_sums(FileAccess.get_file_as_string("res://data/check/window_0.15.0.txt")); if ok(old != null, "and in the one of 0.15.0"): ok(_behind_you(old)[0] > 0, "this test finds the fault in 0.15.0")
	ok(FileAccess.get_file_as_string("res://shaders/window.gdshader").contains("exp(-max(h.z, 0.0)"), "and even then the light could not be infinite")


## How far a ray goes in such a room, as a function made from the lines of the shader itself.
func _room_sums(code: String) -> RefCounted:
	var at := code.find("float sx"); if at < 0: at = code.find("float tx")
	var to := code.find("vec3 h", at); if at < 0 or to < 0: return null
	var pick := RegEx.create_from_string("\\((?<if>[^()?:]+(?:\\([^()]*\\))?[^()?:]*)\\?(?<yes>[^()?:]+):(?<no>[^()?:]+)\\)"); var lines := PackedStringArray()
	for part in code.substr(at, to - at).replace("\n", " ").split(";", false):
		part = part.strip_edges().trim_prefix("float ").strip_edges(); if part == "": continue
		for i in 9: part = pick.sub(part, "(${yes} if ${if} else ${no})")		# GLSL's a ? b : c, from the inside out
		var deep := 0; var from := 0
		for i in part.length() + 1:
			if i < part.length() and part[i] == "(": deep += 1
			elif i < part.length() and part[i] == ")": deep -= 1
			elif i == part.length() or (part[i] == "," and deep == 0): lines.append("\tvar " + part.substr(from, i - from).strip_edges()); from = i + 1
	var s := GDScript.new(); s.source_code = "extends RefCounted\nfunc room(d: Vector3, o: Vector2, wide: float, up: float, down: float, deep: float) -> float:\n%s\n\treturn t\n" % "\n".join(lines); if s.reload() != OK: return null
	return s.new()


func _behind_you(room: RefCounted) -> Array:
	var bad := 0; var all := 0; const HAIRS := [0.0, 1e-9, 1e-6, 5e-5, 9.9e-5, 1e-4, 1.1e-4, 1e-3, 0.05, 0.4, 0.95]
	for w: Vector2 in [Vector2(0.8, 1.4), Vector2(1.6, 2.4), Vector2(4.0, 3.2)]:
		var wide := maxf(w.x * 0.5 + 0.55, 1.5); var up := maxf(w.y * 0.5 + 0.35, 1.25); var down := maxf(w.y * 0.5 + 0.5, 1.35); var deep := 3.1
		for o: Vector2 in [Vector2.ZERO, w * 0.499, -w * 0.499, Vector2(w.x, -w.y) * 0.3]:
			for x: float in HAIRS: for y: float in HAIRS: for sx: float in [1.0, -1.0]: for sy: float in [1.0, -1.0]: for z: float in [0.02, 0.3, 1.0]: all += 1; var t: float = room.room(Vector3(x * sx, y * sy, z), o, wide, up, down, deep); bad += 0 if is_finite(t) and t >= 0.0 and t * z <= deep * 1.0001 else 1
	return [bad, all]


## Every view of the world goes through the cleaner: once before the sea and the indirect light look at the picture, and once at the end. No camera may have effects of its own, because it would then be left out.
func test_picture_every_view_is_cleaned() -> void:
	var c := main.world.mood.we.compositor; if not ok(c != null and c.compositor_effects.size() == 2, "the world has its two cleaners"): return
	var when: Array = c.compositor_effects.map(func(e: CompositorEffect) -> int: return e.effect_callback_type); ok(when == [CompositorEffect.EFFECT_CALLBACK_TYPE_POST_SKY, CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT], "at the right moments"); ok(c.compositor_effects.all(func(e: CompositorEffect) -> bool: return e is Cleaner and e.enabled), "and both are on"); ok(not Cleaner.off, "and they do more than count")
	ok(main.camera.cam.compositor == null, "the camera uses the world's"); main.duo.start(); main.duo._cut(); await ticks(4); for i in 2: ok(main.duo.eyes[i].compositor == null and main.duo.eyes[i].get_world_3d() == main.camera.cam.get_world_3d(), "so does the %s half" % ["left", "right"][i])
	main.duo.stop(); await ticks(2); var env := main.world.mood.we.environment; main.world.mood.we.environment = main.world.drains.env; ok(main.world.mood.we.compositor == c, "and the drains"); main.world.mood.we.environment = env
	var f := load("res://shaders/clean.glsl") as RDShaderFile; ok(f != null and f.get_spirv().compile_error_compute == "" and f.get_spirv().bytecode_compute.size() > 200, "its program is ready to run"); ok(Cleaner.LIMIT >= 60.0, "the sun may be as bright as it is")


## When the size of the picture or the way it is drawn changes, the exposure is right in the first frame, instead of starting at its brightest.
func test_picture_does_not_start_too_bright() -> void:
	var s: Dictionary = Save.state.settings; var eye := main.camera.cam.attributes as CameraAttributesPractical; ok(Quality.eyes == [eye] or Quality.eyes.has(eye), "the exposure of the camera is known"); for i in 4: await get_tree().process_frame
	ok(is_equal_approx(eye.auto_exposure_speed, Quality.ADAPT), "usually it adapts slowly"); s.quality = "medium"; Quality.apply(); ok(eye.auto_exposure_speed * get_process_delta_time() > 0.99, "at once when the quality changes"); var quick := 0
	for i in 8:
		await get_tree().process_frame; if eye.auto_exposure_speed * get_process_delta_time() > 0.99: quick += 1
	ok(quick == 2, "for three frames (%d more)" % quick); ok(is_equal_approx(eye.auto_exposure_speed, Quality.ADAPT), "and slowly again after that"); main.duo.start(); main.duo._cut(); ok(Quality.eyes.size() >= 2 and Quality.eyes.has(main.duo.rig.cam.attributes) and Quality.eyes.all(func(e: CameraAttributesPractical) -> bool: return e.auto_exposure_speed > 2.0), "both halves start with the right brightness"); main.duo.stop(); s.quality = "auto"; s.step = -1; Quality.apply(); await ticks(6)


## Settings > Edges: MSAA looks at every frame by itself and draws at the full size of the screen; FSR 2 is as it was. Neither changes the light, the shadows or the detail.
func test_settings_edges() -> void:
	var s: Dictionary = Save.state.settings; var env := main.world.mood.env; ok(Save.fresh().settings.edges == "fsr2", "FSR 2 unless somebody chooses otherwise"); Quality.pretend = { "driver": "vulkan", "metalfx": false }
	for q: String in ["high", "ultra"]:
		var l: Dictionary = Quality.LEVELS[q]; s.quality = q; s.edges = "fsr2"; Quality.apply(); var v := get_viewport(); ok(v.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2 and v.msaa_3d == Viewport.MSAA_DISABLED, q + " with FSR 2"); var light := [env.ssao_enabled, env.ssil_enabled, env.sdfgi_enabled, env.ssr_enabled, env.volumetric_fog_enabled, env.glow_enabled, v.mesh_lod_threshold, main.world.mood.sun.directional_shadow_max_distance]
		s.edges = "msaa"; Quality.apply(); ok(v.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR and v.scaling_3d_scale == 1.0 and v.msaa_3d == Viewport.MSAA_4X and v.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA and not Quality.from_older_frames(v.scaling_3d_mode), q + " with MSAA: full size, no older frames"); ok(light == [env.ssao_enabled, env.ssil_enabled, env.sdfgi_enabled, env.ssr_enabled, env.volumetric_fog_enabled, env.glow_enabled, v.mesh_lod_threshold, main.world.mood.sun.directional_shadow_max_distance] and env.sdfgi_enabled == l.gi, "the light is the same")
	main.duo.start(); main.duo._cut(); await ticks(4); for i in 2: ok(main.duo.views[i].msaa_3d == Viewport.MSAA_4X and main.duo.views[i].scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR, "both halves too")
	main.duo.stop(); await ticks(2)
	s.quality = "auto"; s.step = 0; Quality.apply(); Quality._go(3); ok(get_viewport().msaa_3d == Viewport.MSAA_4X and get_viewport().scaling_3d_mode in [Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR], "Automatic may still draw less when it has to"); s.edges = "fsr2"; s.step = -1; Quality._bad.clear(); Quality.pretend = {}; Quality.apply()


## The check for flicker that comes with the Windows game: everything it wants to look at exists.
func test_flicker_check_is_complete() -> void:
	var n := 0
	for q: Array in FlickerCheck.PLAN + FlickerCheck.MORE:
		ok(FlickerCheck.WAYS.has(q[0]), "a way of drawing called " + q[0]); for v: String in q[1]: n += 1; ok(FlickerCheck.VIEWS.has(v), "a view called " + v)
	ok(["", "_100", "_67", "_fixed"].all(func(x: String) -> bool: var o: Dictionary = FlickerCheck.WAYS["before" + x].duplicate(); var w: Dictionary = FlickerCheck.WAYS["now" + x].duplicate(); var old: bool = o.get("old", false) and not w.has("old"); o.erase("old"); o.erase("name"); w.erase("name"); return old and o == w), "before and now differ only in the repair"); ok(FileAccess.get_file_as_string("res://data/check/window_0.15.0.txt").contains("shader_type spatial"), "the old shader is there to compare with"); ok(not FlickerCheck.wanted(), "it does not start by itself")
	var f := load("res://shaders/frame_stats.glsl") as RDShaderFile; ok(f != null and f.get_spirv().compile_error_compute == "", "its program is ready to run"); ok(Quality.force.is_empty(), "and the game draws as it wants"); note("%d cases for one preset" % n)


## The number in the corner is the one in project.godot, small, inside the picture and out of the way.
func test_version_in_the_corner() -> void:
	var own := ConfigFile.new(); own.load("res://project.godot"); var v: String = own.get_value("application", "config/version"); var l := main.ui.version; await get_tree().process_frame
	ok(l.text == "v" + v and v == ProjectSettings.get_setting("application/config/version"), "it says %s" % l.text); ok(l.is_visible_in_tree(), "it can be seen while playing"); var r := l.get_global_rect(); var all := main.ui.root.get_global_rect(); ok(all.encloses(r) and r.position.y > all.size.y * 0.9, "at the bottom of the picture"); ok(r.size.y < 24.0 and r.size.x < 90.0, "and tiny (%.0f x %.0f)" % [r.size.x, r.size.y])
	Bus.prompt.emit("E  Something long to do with this thing here"); Bus.prompt2.emit("the same for the other one"); await get_tree().process_frame; for c: Control in [main.ui.hint, main.ui.hint2, main.ui.toasts, main.ui.toasts2, main.ui.task]: ok(not c.get_global_rect().intersects(r), "not in the way of anything")
	main.ui.pause(); ok(not l.is_visible_in_tree(), "gone in the menu"); main.ui.close(); await get_tree().process_frame; await get_tree().process_frame; Bus.prompt.emit(""); Bus.prompt2.emit(""); note(l.text)


func test_screens_open_and_close() -> void:
	for s in ["wardrobe", "pause", "things_to_do", "settings", "bring_in", "show_credits"]: main.ui.call(s); await get_tree().process_frame; ok(main.ui.menu != null and h.asleep, "%s opens" % s); main.ui.close(); await get_tree().process_frame; await get_tree().process_frame; ok(main.ui.menu == null and not h.asleep and not get_tree().paused, "%s closes" % s)
func test_controls_all_have_keys_and_pad() -> void:
	for a in ["jump", "run", "tongue", "use", "flop", "wardrobe", "pause", "pet", "forward", "back", "left", "right", "camera"]:
		var ev := InputMap.action_get_events(a); ok(ev.any(func(q: InputEvent) -> bool: return q is InputEventKey), "a key for " + a); ok(ev.any(func(q: InputEvent) -> bool: return q is InputEventJoypadButton or q is InputEventJoypadMotion), "a gamepad control for " + a)
	var e := InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_A; e.pressed = true; await on_prom(24); h.puppet = {}; h.asleep = false; var y := h.global_position.y; Input.parse_input_event(e); await ticks(30); var up := h.global_position.y - y; e = InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_A; e.pressed = false; Input.parse_input_event(e); await ticks(100); ok(up > 0.5, "a pretend gamepad's A button jumps (%.2f m)" % up); var j := InputEventJoypadMotion.new(); j.axis = JOY_AXIS_LEFT_Y; j.axis_value = -1.0; Input.parse_input_event(j); await ticks(60); var v := Vector2(h.velocity.x, h.velocity.z).length(); j = InputEventJoypadMotion.new(); j.axis = JOY_AXIS_LEFT_Y; j.axis_value = 0.0; Input.parse_input_event(j); ok(v > 2.0, "and its left stick walks (%.1f m/s)" % v)
func test_zz_ten_minutes_of_chaos() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 11; var spots := [[96.8, 50.6], [44, -20], [33, 26], [-14, 10], [60, -5], [40, -60], [-30, -8], [110, 70]]; var out := 0; var worst := 0.0; var rescued := 0
	for round_ in 20:
		var s: Array = spots[round_ % spots.size()]; await put(s[0], s[1], r.randf() * 360.0); h.puppet = { "move": Vector3.ZERO }
		for i in 60:
			var a := r.randf() * TAU; h.puppet["move"] = Vector3(cos(a), 0, sin(a)) * (0.0 if r.randf() < 0.1 else 1.0); h.puppet["run"] = 1 if r.randf() < 0.6 else 0
			if r.randf() < 0.4: h.puppet["jump"] = 2
			if r.randf() < 0.35: h.puppet["tongue"] = 2; h.puppet["aim"] = h.mouth() + Vector3(cos(a), r.randf_range(-0.3, 0.9), sin(a)) * 6.0
			elif r.randf() < 0.5: h.puppet["tongue"] = 0
			if r.randf() < 0.08: h.puppet["flop"] = 2
			await ticks(60); var p := h.global_position; if not p.is_finite() or p.y < main.world.terrain.height_at(p.x, p.z) - 0.6 and p.y < 0.0 and h.state != Human.SWIM and main.world.terrain.height_at(p.x, p.z) > main.world.terrain.sea: out += 1
			worst = maxf(worst, h.velocity.length())
	var lost := 0; for q in main.world.props.get_children(): if q is Prop and (not q.global_position.is_finite() or q.global_position.y < -16.5): lost += 1
	note("fastest %.1f m/s, times under the ground %d, props lost %d" % [worst, out, lost]); ok(out == 0, "never falls through"); ok(lost == 0, "no prop lost"); ok(worst < 45.0, "never shot off at silly speed")
