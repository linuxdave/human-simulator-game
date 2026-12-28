extends "res://tests/v20_review/base.gd"
## Script+physics cost of the V20 systems on this Mac's CPU: same world, same place, one system switched off at a time, interleaved. Relative numbers only. Options: --test-save --at city|town [--two]; give it a HOME of its own.
func cost(n: int) -> float: var t := Time.get_ticks_usec(); await ticks(n); return (Time.get_ticks_usec() - t) / 1000.0 / n
func _ready() -> void:
	await boot("CPU"); var p := main.human; var c := MuseCityConfig.CENTER; if arg("--at", "city") == "city": await place(p, Vector3(c.x + 34, 4.5, c.z + 43))
	if flag("--two"): main.duo.start(); still(main.duo.guest)
	var cars: Array = main.muse_city.traffic.cars; var ls := lifts(); var maps: Array = main.ui.minimaps
	var folk: Array = [main.muse_city.people] if main.muse_city.get("people") else []; var town: Array = []; town.append_array(main.crowd.people); town.append(main.crowd)
	var sets := {"all on": [], "city people off": folk, "town people off": town, "cars off": cars, "parked cars off": parked(), "lifts off": ls, "minimap off": maps, "cars+lifts off": cars + ls}; var sum := {}; for k in sets: sum[k] = []
	await cost(240)
	for r in int(arg("--rounds", "5")):
		for k: String in sets:
			for q: Node in sets[k]: q.process_mode = Node.PROCESS_MODE_DISABLED
			await ticks(6); sum[k].append(await cost(240))
			for q: Node in sets[k]: q.process_mode = Node.PROCESS_MODE_INHERIT
	var med := func(a: Array) -> float: var b := a.duplicate(); b.sort(); return b[b.size() / 2]
	var base: float = med.call(sum["all on"]); say("place", "%s, %s player(s), %s" % [arg("--at", "city"), 2 if main.duo.on() else 1, OS.get_processor_name()])
	for k: String in sets: say(k, "%.3f ms per tick (min %.3f max %.3f); saves %.3f ms" % [med.call(sum[k]), sum[k].min(), sum[k].max(), base - med.call(sum[k])])
	done()
