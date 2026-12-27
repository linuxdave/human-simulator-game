extends Node
## How long each script of the landfill takes for one tick and for one frame: they are switched off and called by hand, with a stop-watch. Works without a picture.
##   Godot --headless --fixed-fps 120 --path . res://tests/landfill/clock.tscn -- --test-save
const AT := {"plant": [Vector3(-431, 3.6, -183), Vector3(-428, 3.6, -165)], "face": [Vector3(-324, 13.4, -122), Vector3(-330, 13.4, -124)], "yard": [Vector3(-404, 3.6, -118), Vector3(-372, 3.6, -190)], "town": [Vector3(40, 3, 24), Vector3(41, 3, 24)]}


func _ready() -> void:
	Save.state = Save.fresh(); var main: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame; while not main.ready_to_play: await get_tree().process_frame
	main.play(); await wait(30); main.duo.start(); await wait(60); main.duo.stay = true
	var all: Array[Node] = []; _find(main.landfill, all); print("CLOCK | %d nodes of the landfill do something every tick or frame, of %d" % [all.size(), _count(main.landfill)])
	for k: String in AT:
		for i in 2: var h: Human = [main.human, main.duo.guest][i]; h.put(Vector3(AT[k][i].x, main._floor(AT[k][i].x, AT[k][i].z).y + 0.1, AT[k][i].z), 0.0)
		await wait(120); var ticks := {}; var frames := {}
		for n in all: if is_instance_valid(n): ticks[n] = []; frames[n] = []
		var had := {}; for n in ticks: had[n] = [n.is_physics_processing(), n.is_processing()]; n.set_physics_process(false); n.set_process(false)
		for i in 400:
			await get_tree().physics_frame; for n: Node in ticks:
				if not is_instance_valid(n): continue
				if had[n][0]: var t := Time.get_ticks_usec(); n._physics_process(1.0 / 120.0); ticks[n].append(Time.get_ticks_usec() - t)
				if had[n][1]: var t := Time.get_ticks_usec(); n._process(1.0 / 120.0); frames[n].append(Time.get_ticks_usec() - t)
		for n: Node in ticks: if is_instance_valid(n): n.set_physics_process(had[n][0]); n.set_process(had[n][1])
		var rows := {}; var sum := [0.0, 0.0]
		for d: Dictionary in [ticks, frames]:
			for n: Node in d:
				if not is_instance_valid(n) or d[n].is_empty(): continue
				var l: Array = d[n]; l.sort(); var mid: float = l[l.size() / 2]; var name_ := (n.get_script() as Script).resource_path.get_file() if n.get_script() else n.get_class(); var r: Array = rows.get_or_add(name_, [0.0, 0.0, 0.0, 0]); var w := 0 if d == ticks else 1; r[w] += mid; r[2] = maxf(r[2], l[-3]); r[3] += 1; sum[w] += mid
		var names := rows.keys(); names.sort_custom(func(a: String, b: String) -> bool: return rows[a][0] + rows[a][1] > rows[b][0] + rows[b][1]); print("CLOCK | %-6s | tick %.3f ms, frame %.3f ms | %s" % [k, sum[0] / 1000.0, sum[1] / 1000.0, ", ".join(names.slice(0, 9).map(func(a: String) -> String: return "%s %.0f+%.0f us (worst %.0f)" % [a, rows[a][0], rows[a][1], rows[a][2]]))])
	print("CLOCK | DONE"); get_tree().quit()


func wait(n: int) -> void: for i in n: await get_tree().physics_frame
func _count(n: Node) -> int:
	var c := 1; for k in n.get_children(): c += _count(k)
	return c
func _find(n: Node, all: Array[Node]) -> void:
	if (n.is_processing() or n.is_physics_processing()) and n.get_script(): all.append(n)
	for k in n.get_children(): _find(k, all)
