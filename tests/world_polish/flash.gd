extends "res://tests/v20_review/base.gd"
## Does the picture flash while something enormous has hold of somebody? It must never be necessary to look at it to find out:
## the window shows nothing but a grey cover from the first frame to the last, what the players would see is drawn out of sight, and every single frame of that is measured.
##   --what tide (Tidecrown, asleep in the game until this is calm) | woods (Briarstride) | mouth (the Enormouth) | run, run_woods, swim (ordinary play, for comparison)
##   --turn 0..359: which way the camera looks, 0 is towards the giant   --two [--beside 60,0]: a second player, so many metres out towards the giant and to the side   --quality high|ultra   --out <folder>: numbers of every frame and a sheet of small stills
## What counts is the general flash of WCAG 2.2: a quarter of any ninth of the picture gets brighter by a tenth of the full luminance, and darker again, or the other way round, while the darker of the two is below 0.80.
## Three of those in one second are the most that is allowed anywhere. Here it is two: as many as the waves make in front of a bright horizon when nobody comes at all (swim).
## A branch that passes by makes some spots brighter and others darker at the same time, and that is movement, not a flash.
## Flashes of saturated red count for themselves. Those need a quarter of a ninth that is as red as that, so it is enough to see how much ever is.
const W := 32
const H := 18
const STEP := 0.10
const DARK := 0.80
const PART := Vector2i(11, 6)		# a ninth of the picture: ten degrees of what one sees, from the sofa
const MANY := 16				# spots of it: a quarter
const MOST := 2
const SMALL := Vector2i(160, 90)
var eyes: Array[Camera3D] = []
var rooms: Array[SubViewport] = []
var veils: Array[ColorRect] = []
var rows: Array = []				# one for every player: [stage, PackedFloat32Array] for every frame
var stills: Array = []
var stage := ""
var measuring := false
var closest := INF
var red := [0, 0]				# for every player: the most spots of saturated red within any ninth of the picture


func _ready() -> void:
	process_priority = 300; _cover(); if DisplayServer.get_name() == "headless": print("This needs a graphics chip, but no eyes: run it in a window, which stays grey."); get_tree().quit(2); return
	await boot("FLASH"); _cover(); Save.state.settings.quality = arg("--quality", "high"); Quality.apply(); if flag("--two"): main.duo.start(); await ticks(10)
	_rooms(); for i in 20: await get_tree().process_frame
	if not await _grey(): print("FLASH | FAIL | the window is not grey, so nothing is started | "); get_tree().quit(3); return
	var what := arg("--what", "tide"); await call("_" + what); measuring = false; expect(await _grey() and grey_, "the window itself was grey from beginning to end", "%d looks" % looks); _report(what); done()


## Nothing of the game reaches the screen: no 3D picture in the window at all, and a grey sheet over everything else.
func _cover() -> void:
	get_tree().root.disable_3d = true
	if has_node("Cover"): return
	var l := CanvasLayer.new(); l.name = "Cover"; l.layer = 128; l.process_mode = PROCESS_MODE_ALWAYS; add_child(l); var c := ColorRect.new(); c.color = Color(0.35, 0.37, 0.40); c.set_anchors_preset(Control.PRESET_FULL_RECT); l.add_child(c)


## Whether that is so: every spot of the window has the colour of the sheet.
var grey_ := true
var looks := 0
func _grey() -> bool:
	await RenderingServer.frame_post_draw; looks += 1; var im := get_tree().root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(64, 36, Image.INTERPOLATE_NEAREST); var d := im.get_data(); var first := Vector3i(d[0], d[1], d[2])
	for i in range(0, d.size(), 3): if (Vector3i(d[i], d[i + 1], d[i + 2]) - first).length() > 3.0: return false
	return absi(first.x - 89) < 6 and absi(first.y - 94) < 6 and absi(first.z - 102) < 6


## Where the pictures are drawn instead: the two halves the game has anyway when two are playing, or one room of our own.
func _rooms() -> void:
	if main.duo.on():
		for v in main.duo.views: rooms.append(v)
	else:
		var v := SubViewport.new(); v.size = Vector2i(640, 360); v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.positional_shadow_atlas_size = get_tree().root.positional_shadow_atlas_size; add_child(v); var e := Camera3D.new(); e.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; v.add_child(e); e.current = true
		rooms.append(v); eyes.append(e); Quality.views.assign([v]); Quality.apply()
	for who in rooms.size():		# and the curtain belongs to the picture as well
		var l := CanvasLayer.new(); rooms[who].add_child(l); var c := ColorRect.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.material = main.ui.curtain(who); c.visible = false; l.add_child(c); veils.append(c); rows.append([]); stills.append([])


func _process(_dt: float) -> void:
	if not measuring: return
	get_tree().root.disable_3d = true
	if eyes.size(): var c := main.camera.cam; var e := eyes[0]; e.global_transform = c.global_transform; e.near = c.near; e.far = c.far; e.attributes = c.attributes; e.environment = c.environment; e.h_offset = c.h_offset; e.v_offset = c.v_offset; e.fov = c.fov
	for who in veils.size(): var its: ColorRect = main.ui._curtains[who]; veils[who].visible = its.visible


## One frame, measured.
func _frame() -> void:
	if Engine.get_process_frames() % 20 == 0:
		if not await _grey(): grey_ = false; print("FLASH | FAIL | the window is not grey any more: stopped | "); get_tree().quit(3); return
	else: await RenderingServer.frame_post_draw
	for who in rooms.size():
		var im := rooms[who].get_texture().get_image(); im.convert(Image.FORMAT_RGB8); if rows[who].size() % 6 == 0: var s := im.duplicate() as Image; s.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_BILINEAR); stills[who].append(s)
		im.resize(W, H, Image.INTERPOLATE_TRILINEAR); var d := im.get_data(); var l := PackedFloat32Array(); l.resize(W * H); var reds := PackedInt32Array()
		for i in W * H:
			var r := _lin[d[i * 3]]; var g := _lin[d[i * 3 + 1]]; var b := _lin[d[i * 3 + 2]]; l[i] = 0.2126 * r + 0.7152 * g + 0.0722 * b
			if r > 0.02 and r >= 0.8 * (r + g + b): reds.append(i)
		if reds.size() > red[who]:
			for y in range(0, H - PART.y + 1): for x in range(0, W - PART.x + 1): var n := 0; for i in reds: n += int(i % W >= x and i % W < x + PART.x and i / W >= y and i / W < y + PART.y); red[who] = maxi(red[who], n)
		rows[who].append([stage, l, reds])
var _lin := _table()
func _table() -> PackedFloat32Array:
	var t := PackedFloat32Array(); for i in 256: t.append(Color(i / 255.0, 0, 0).srgb_to_linear().r)
	return t


## The same count for saturated red, when there was enough of it for that at all: spots that turn red and spots that stop being red.
func _reds(all: Array) -> int:
	var turns := []; var signs := []; var on := PackedByteArray(); on.resize(W * H); var worst := 0
	for i in W * H: turns.append(PackedInt32Array()); signs.append(PackedInt32Array())
	for f in all.size():
		var now := PackedByteArray(); now.resize(W * H); for i: int in all[f][2]: now[i] = 1
		for i in W * H: if now[i] != on[i]: turns[i].append(f); signs[i].append(1 if now[i] else -1)
		on = now
	var net_ := _sums(turns, signs, all.size())
	for y in range(0, H - PART.y + 1, 2):
		for x in range(0, W - PART.x + 1, 3):
			var way_ := 0; var when := PackedInt32Array()
			for f in all.size():
				var net := _in(net_[f], x, y); if absi(net) < MANY or signi(net) == way_: continue
				way_ = signi(net); when.append(f); var k := 0; for j in range(when.size() - 1, -1, -1): if when[j] > f - 60: k += 1
				@warning_ignore("integer_division")
				worst = maxi(worst, k / 2)
	return worst


# ---- the scenes ----------------------------------------------------------------------------------------------------------
func _look(way: Vector3) -> void:
	for who in rooms.size(): var r: CameraRig = main.camera if who == 0 else main.duo.rig; var to := way.rotated(Vector3.UP, deg_to_rad(float(arg("--turn", "0")) + who * 70.0)); r.yaw = atan2(-to.x, -to.z); r.pitch = -0.10; r._idle = 0.0
func _giant(kind: String, way: Vector3, secs: float) -> void:
	var c = main.giants.get_controller(0); c.clear_cooldowns(); c.set_seed(int(arg("--seed", "7"))); measuring = true; for i in 60: _look(way); await get_tree().process_frame
	var may: Dictionary = c.check_ocean_eligibility() if kind == "ocean" else c.check_forest_eligibility(); c.trigger_encounter(kind); expect(c.get_active_encounter() == kind, "it comes", may); var after := 0
	for i in int(secs * 60.0):
		if not main.human.giant_locked and after == 0: _look(way)
		stage = str(c.get_symptoms().get("state", c.get_symptoms())); await _frame()
		var n := main.giants.director.find_child("PelagicLeviathanRig", true, false) as Node3D; if n and not main.human.giant_locked: closest = minf(closest, n.global_position.distance_to(main.camera.cam.global_position))
		if c.get_active_encounter() == "none": after += 1; if after > 150: break
	expect(after > 150 and not main.human.giant_locked, "it is over, and they are free again", [main.human.global_position.snappedf(0.1), main.human.state])


func _tide() -> void:
	(main.giants.get_script() as Script).set("woken_by_a_test", true); Save.state.settings.giant_ocean = "awake"; var out := GiantsHost.OUTWARD
	var b := arg("--beside", "3,5").split_floats(","); var other := out * b[0] + out.cross(Vector3.UP) * b[1]
	for h: Human in Human.all: h.put(Vector3(GiantsHost.BAY.x, main.world.terrain.sea - 0.5, GiantsHost.BAY.y) + out * 245.0 + other * h.player); h.state = Human.SWIM; h.last_safe = Vector3(76, 2, 12); h.velocity = Vector3.ZERO; still(h)
	await ticks(20); await _giant("ocean", out, 40.0); (main.giants.get_script() as Script).set("woken_by_a_test", false)


## The same place without anybody coming, for comparison: only the waves.
func _swim() -> void:
	var out := GiantsHost.OUTWARD; for h: Human in Human.all: h.put(Vector3(GiantsHost.BAY.x, main.world.terrain.sea - 0.5, GiantsHost.BAY.y) + out * 245.0 + Vector3(3, 0, 5) * h.player); h.state = Human.SWIM; still(h)
	await ticks(20); measuring = true; for i in 60: _look(out); await get_tree().process_frame
	stage = "swimming"; for i in 900: _look(out); await _frame()


func _woods() -> void:
	Save.state.settings.giant_forest = "awake"; main.world.mood.apply("night"); for h: Human in Human.all: h.put(main._floor(-90.0 + h.player * 3.0, 142.0) + Vector3.UP * 0.1); still(h)
	await ticks(200); await _giant("forest", Vector3.FORWARD, 40.0)


## What it is like when nobody comes: the same numbers for running about.
func _run() -> void: await _about([Vector3(41, 0, -8), Vector3(76, 0, 12), Vector3(41, 0, -8)])
func _run_woods() -> void: main.world.mood.apply("night"); await _about([Vector3(-90, 0, 142), Vector3(-84, 0, 128), Vector3(-90, 0, 142)])
func _about(way: Array) -> void:
	for h: Human in Human.all: h.put(main._floor(way[0].x + h.player * 2.0, way[0].z) + Vector3.UP * 0.1); still(h)
	await ticks(200); measuring = true; for i in 60: await get_tree().process_frame
	var to := 1
	for i in 600:
		var d: Vector3 = way[to] - main.human.global_position; d.y = 0.0; if d.length() < 2.0: to = (to + 1) % way.size()
		for h: Human in Human.all: h.puppet = {"move": d.normalized(), "run": 1, "jump": 2 if i % 90 == 0 else 1 if i % 90 < 30 else 0}
		main.camera.yaw += 0.02; main.camera._idle = 0.0; stage = "running"; await _frame()


func _mouth() -> void:
	Save.state.settings.deep = "awake"; var at := Vector3(150, main.world.terrain.sea - 0.5, 300); var o := arg("--at", "").split_floats(","); if o.size() == 2: at.x = o[0]; at.z = o[1]
	for h: Human in Human.all: h.put(at + Vector3(4, 0, 5) * h.player); h.state = Human.SWIM; h.last_safe = Vector3(76, 2, 12); still(h)
	await ticks(30); var q: Hunt = main.deep.hunt(main.human); measuring = true; for i in 60: _look(Vector3.FORWARD); await get_tree().process_frame
	expect(q.start_now(true), "it comes", q.explain()); var out := 0
	for i in 60 * 60:
		stage = str(q.get_phase()); await _frame(); if q.inside() and q.since > 3.0 and out == 0: out = 1; main.deep.belly.burp()
		if out > 0 and not q.away(): out += 1; if out > 150: break


# ---- the numbers ---------------------------------------------------------------------------------------------------------
func _report(what: String) -> void:
	var dir := arg("--out", ""); if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	var name_ := "%s_%s%s" % [what, arg("--turn", "0"), "_two" if flag("--two") else ""]
	for who in rows.size():
		var all: Array = rows[who]; var n := all.size(); var top := PackedFloat32Array(); top.resize(W * H); top.fill(-1.0); var low := top.duplicate(); var dir_ := PackedInt32Array(); dir_.resize(W * H); var turns := []; var signs := []; for i in W * H: turns.append(PackedInt32Array()); signs.append(PackedInt32Array())
		var csv := PackedStringArray(["frame,stage,mean luminance,change since the last frame,share of the picture that changed by a tenth at once"]); var cuts := []; var was := PackedFloat32Array()
		for f in n:
			var l: PackedFloat32Array = all[f][1]; var mean := 0.0; var change := 0.0; var jumped := 0
			for i in W * H:
				var v := l[i]; mean += v; if f > 0: var d := absf(v - was[i]); change += d; jumped += 1 if d >= STEP else 0
				if top[i] < 0.0: top[i] = v; low[i] = v; continue
				if dir_[i] >= 0:
					top[i] = maxf(top[i], v); if top[i] - v >= STEP and v < DARK: dir_[i] = -1; low[i] = v; turns[i].append(f); signs[i].append(-1); continue
				if dir_[i] <= 0:
					low[i] = minf(low[i], v); if v - low[i] >= STEP and low[i] < DARK: dir_[i] = 1; top[i] = v; turns[i].append(f); signs[i].append(1)
			was = l; csv.append("%d,%s,%.4f,%.4f,%.3f" % [f, all[f][0], mean / (W * H), change / (W * H), jumped / float(W * H)]); if jumped > W * H / 4: cuts.append([f, all[f][0], "%.0f%%" % (100.0 * jumped / (W * H))])
		# spots that went through flashes of their own, whichever way their neighbours went: the most in any second over a tenth of the picture
		var busy := 0; var from := PackedInt32Array(); from.resize(W * H); var to := from.duplicate()
		for f in n:
			var many := PackedInt32Array(); many.resize(16)
			for i in W * H:
				var t: PackedInt32Array = turns[i]; while to[i] < t.size() and t[to[i]] <= f: to[i] += 1
				while from[i] < to[i] and t[from[i]] <= f - 60: from[i] += 1
				var k := mini((to[i] - from[i]) / 2, 15); for q in range(1, k + 1): many[q] += 1
			for q in range(1, 16): if many[q] >= 0.1 * W * H: busy = maxi(busy, q)
		# and whole parts of the picture that became brighter and darker, as the standard counts it
		var worst := 0; var at := 0; var each := {}; var net_ := _sums(turns, signs, n)
		for y in range(0, H - PART.y + 1, 2):
			for x in range(0, W - PART.x + 1, 3):
				var way_ := 0; var when := PackedInt32Array()
				for f in n:
					var net := _in(net_[f], x, y); if absi(net) < MANY or signi(net) == way_: continue
					way_ = signi(net); when.append(f); var k := 0; for j in range(when.size() - 1, -1, -1): if when[j] > f - 60: k += 1
					@warning_ignore("integer_division")
					var flashes := k / 2; each[all[f][0]] = maxi(each.get(all[f][0], 0), flashes); if flashes > worst: worst = flashes; at = f
		var together := 0
		for i in cuts.size(): together = maxi(together, cuts.filter(func(c: Array) -> bool: return c[0] >= cuts[i][0] and c[0] - cuts[i][0] < 60).size())
		var who_ := "player %d, %d frames" % [who + 1, n]; say(who_, "at most %d flashes in one second (frame %d, %s), by stage %s; single spots: up to %d over a tenth of the picture" % [worst, at, all[at][0], each, busy]); say("whole pictures that changed at once", "%d, at most %d within a second: %s" % [cuts.size(), together, cuts.slice(0, 24)])
		if dir != "": var o := FileAccess.open("%s/%s_p%d.csv" % [dir, name_, who + 1], FileAccess.WRITE); o.store_string("\n".join(csv)); o.close(); _sheet("%s/%s_p%d.png" % [dir, name_, who + 1], stills[who])
		expect(worst <= MOST and together <= 2, "%s: nothing flashes" % who_, "%d in a second" % worst); var reds := _reds(all) if red[who] >= MANY else 0
		expect(reds <= MOST, "%s: and nothing red does" % who_, "at most %d of the %d spots it would take%s" % [red[who], MANY, ", and they flash %d times in a second" % reds if red[who] >= MANY else ""])
	if closest < INF: say("as long as they were free, it came no closer to the camera than", "%.1f m" % closest)


## For every frame, how many spots have become brighter less how many darker within the last eighth of a second: added up from the top left corner, so that any part of the picture is four numbers.
func _sums(turns: Array, signs: Array, n: int) -> Array:
	var out := []
	for f in n: var a := PackedInt32Array(); a.resize((W + 1) * (H + 1)); out.append(a)
	for i in W * H:
		var c := (i / W + 1) * (W + 1) + i % W + 1
		for k in turns[i].size():
			for f in range(turns[i][k], mini(turns[i][k] + 8, n)): out[f][c] += signs[i][k]
	for f in n:
		var a: PackedInt32Array = out[f]
		for y in range(1, H + 1):
			for x in range(1, W + 1): var c := y * (W + 1) + x; a[c] += a[c - 1] + a[c - W - 1] - a[c - W - 2]
		out[f] = a
	return out
func _in(a: PackedInt32Array, x: int, y: int) -> int: return a[(y + PART.y) * (W + 1) + x + PART.x] - a[y * (W + 1) + x + PART.x] - a[(y + PART.y) * (W + 1) + x] + a[y * (W + 1) + x]


func _sheet(to: String, list: Array) -> void:
	if list.is_empty(): return
	var many := 12; var im := Image.create_empty(many * SMALL.x, ceili(list.size() / float(many)) * SMALL.y, false, Image.FORMAT_RGB8); for i in list.size(): im.blit_rect(list[i], Rect2i(Vector2i.ZERO, SMALL), Vector2i(i % many * SMALL.x, i / many * SMALL.y))
	im.save_png(to)
