extends Node
## Shared helpers for the V20 city review probes. Real scenes/main.tscn, real Main.use / _find_use, real InputMap.
## Every probe refuses to run without --test-save, and run.sh gives each one its own HOME so user:// is private.
var main: Main
var facts: Array[String] = []
var tag := "PROBE"

func arg(n: String, d: String) -> String:
	var a := OS.get_cmdline_user_args(); var i := a.find(n)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else d
func flag(n: String) -> bool: return OS.get_cmdline_user_args().has(n)

func say(label: String, value: Variant = "") -> void: print("%s | %s | %s" % [tag, label, str(value)])
## ok = the behaviour a player would expect. A FAIL line is a reproduced defect, not a broken probe.
func expect(ok: bool, label: String, detail: Variant = "") -> void: print("%s | %s | %s | %s" % [tag, "PASS" if ok else "FAIL", label, str(detail)])

func boot(t: String, at := []) -> void:		# at: x, y, z and the turn, where the saved game was left
	tag = t
	if not OS.get_cmdline_user_args().has("--test-save"): print("refusing to run without --test-save"); get_tree().quit(2); return
	Save.state = Save.fresh(); var s: Dictionary = Save.state.settings; if at.size() == 4: Save.state.at = at
	s.mood = "morning"; s.snow = "off"; s.music = 0.0; s.sfx = 0.0; s.fullscreen = false; s.giant_ocean = "asleep"; s.giant_forest = "asleep"
	Save.state.stats.seconds = 100.0		# no tutorial toasts
	Quality.hold = true
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); add_child(main)
	while not main.ready_to_play: await get_tree().process_frame
	main.play(); await ticks(30)

func ticks(n: int) -> void: for i in n: await get_tree().physics_frame
func until(fn: Callable, n: int) -> bool:
	for i in n:
		if fn.call(): return true
		await get_tree().physics_frame
	return false
func still(h: Human) -> void: h.puppet = {"move": Vector3.ZERO}
func place(h: Human, p: Vector3, yaw := 0.0) -> void:
	h.put(p, yaw); still(h); await ticks(20); await until(func() -> bool: return h.is_on_floor(), 360); await ticks(10)
## Walks in a straight line with the ordinary movement code. Gives back how close it got.
func walk(h: Human, to: Vector3, n: int, run := false, near := 0.6) -> float:
	for i in n:
		var d := to - h.global_position; d.y = 0.0
		if d.length() < near: break
		h.puppet = {"move": d.normalized(), "run": 1 if run else 0}; await get_tree().physics_frame
	still(h); var e := to - h.global_position; e.y = 0.0; return e.length()
## What the player is offered right now, exactly as the HUD would show it.
func offer(h: Human) -> String: main._find_use(); return String(main._offer(h)[1])
func offered(h: Human) -> Node: main._find_use(); return main._usable.get(h.player)
func press_use(h: Human) -> void: main._find_use(); main.use(h)
func parked() -> Array: return main.muse_city.traffic.cars.filter(func(c: MuseRoadCar) -> bool: return c.route.is_empty())
func lanes() -> Array: return main.muse_city.traffic.cars.filter(func(c: MuseRoadCar) -> bool: return not c.route.is_empty())
func lifts() -> Array: return main.muse_city.gen.elevators
func to_car(h: Human, c: MuseRoadCar) -> void: await place(h, c._door_pos(h) + Vector3.UP * 0.35)
func board_car(h: Human, c: MuseRoadCar) -> bool:
	await to_car(h, c); press_use(h); await ticks(90); return h.city_car == c
func done() -> void: print("%s | DONE" % tag); get_tree().quit(0)
