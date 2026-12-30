extends "res://tests/v20_review/base.gd"
## Does the picture flash while something enormous has hold of somebody? It must never be necessary to look at it to find out:
## the window shows nothing but a grey cover from the first frame to the last, what the players would see is drawn out of sight, and every single frame of that is measured.
##   --what has to be given: woods (Briarstride) | mouth (the Enormouth) | run, run_woods, swim (ordinary play, for comparison) | city, city_night, drive, drive_night, stand, stand_night (the streets of the city; stand: the camera does not move, so whatever flashes there does it by itself) | bridge, bridge_night (over the bridge to New Nibbling, and over the gap in it) | burst, burst_night (a car goes up, seen from in it and from beside it) | stand_pool (the same at night beside the Pea Soup) | warp, unplace, opening (the door in the woods, a run about behind it, and the evening there) | toys (what one plays with in New Nibbling, each as wild as it gets; --toy round,geyser: only these) | indoors (in each of its twelve shops, looking at the counter and at the window) | proof (does the measuring itself work?)
##   --what tide --wake-tidecrown: Tidecrown, asleep in the game until this is calm on the computer it is played on. Without its name and that word it is not woken, and without any name, or with one that does not exist, nothing is started at all.
##   --turn 0..359: which way the camera looks, 0 is towards the giant   --two [--beside 60,0]: a second player, so many metres out towards the giant and to the side   --quality high|ultra   --snow: it lies and falls   --out <folder>: numbers of every frame and a sheet of small stills
##   for the Enormouth also: --player 2: it comes for the second one   --beside 0,6: how far to the east and to the south of there the other one swims   --see 180: which way they look, 0 is towards it and 180 away from it   --stare: and they keep the stick like that until it is over   --again: the short version, which comes from the second time on   --mood night
##   in the streets also: --late 0..89: the jumps come so many frames sooner. One rhythm is not enough: a way that is calm with one can jump with the next   --round harbour|market|university|umbrellas|arts: along the shops there   --way x,z,x,z,...: another way to run   --from x,z,degrees: another street to drive down   --spin 0.02: how far the camera turns in every frame (the stick can do 0.052 at most)   --look 84,146: a sheet of larger stills of those frames, with a blue dot on every spot of saturated red
## What counts is the general flash of WCAG 2.2: a quarter of any ninth of the picture gets brighter by a tenth of the full luminance, and darker again, or the other way round, while the darker of the two is below 0.80.
## Three of those in one second are the most that is allowed anywhere. Here it is two: as many as the waves make in front of a bright horizon when nobody comes at all (swim).
## A branch that passes by makes some spots brighter and others darker at the same time, and that is movement, not a flash.
## Flashes of saturated red count for themselves. Those need a quarter of a ninth that is as red as that, so where there never is so much, there can be none.
## Where there is, as in the streets, they are counted as WCAG 2.2 has it (after ISO 9241-391): there and back between a saturated red, R / (R + G + B) of at least 0.8, and something more than 0.2 away from it in the CIE 1976 diagram of colours.
## With --out there is also how bright every spot was in every frame, and by_the_standard.py counts that by the words of WCAG 2.2: at every place of the field, and with one to eight frames taken as the same moment.
## And in ordinary play it says of every change where it comes from: the camera moved past something, or something moved past the camera, or the thing itself has become brighter or darker. For that it asks what every spot of the picture shows, now and before.
const W := 32
const H := 18
const STEP := 0.10
const DARK := 0.80
const PART := Vector2i(11, 6)		# a ninth of the picture: ten degrees of what one sees, from the sofa
const MANY := 16				# spots of it: a quarter
const MOST := 2
const LEAP := 0.05				# half a tenth, but from one picture to the next,
const WIDE := 33				# and in half of any ninth
const SMALL := Vector2i(160, 90)
const F := Vector2i(64, 36)			# a finer grid, for red and for what a spot shows
const F_PART := Vector2i(22, 12)
const F_MANY := 64
const FAR := 3000.0
const WAKE := "--wake-tidecrown"
const Rounds := preload("res://tests/world_polish/rounds.gd")
const Town := preload("res://tests/city_v24/town.gd")
const NO_SCENE := ["ready", "process", "cover", "grey", "rooms", "frame", "table", "begin", "wanted", "four_seconds"]
enum { MOVED, NEW, OTHERS, OWN, ITSELF }
const WHY := ["the camera moved past it", "it has only just come into view", "a car or somebody moved past", "the player's own body", "the thing itself changed"]
var eyes: Array[Camera3D] = []
var rooms: Array[SubViewport] = []
var veils: Array[ColorRect] = []
var fades: Array[ColorRect] = []
var rows: Array = []				# one for every player: [stage, PackedFloat32Array] for every frame
var stills: Array = []
var stage := ""
var measuring := false
var closest := INF
var red := [0, 0]				# for every player: the most spots of saturated red within any ninth of the picture
var tell := false				# ordinary play: also say where the changes come from
var fine := [[], []]			# for every player and frame: how bright each spot of the finer grid is,
var spots := [[], []]			# the point in the world that it shows,
var kinds := [[], []]			# what sort of thing that is,
var cams := [[], []]			# and where the camera was: [Transform3D, tangent of half its angle, width by height]
var times := [PackedInt32Array(), PackedInt32Array()]		# when each picture was taken, in ms
var bigs := [[], []]			# larger stills, of every second frame
var red_turns := [[], []]		# for every player and spot of the finer grid: the frames in which it turned red or away from it,
var red_signs := [[], []]
var red_on := [PackedByteArray(), PackedByteArray()]
var red_ref := [PackedVector2Array(), PackedVector2Array()]
var resting := false			# the camera stands still for good
var _ray := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	process_priority = 300; _cover(); var what := _wanted(); if what == "": get_tree().quit(2); return
	if DisplayServer.get_name() == "headless": print("This needs a graphics chip, but no eyes: run it in a window, which stays grey."); get_tree().quit(2); return
	await boot("FLASH"); _cover(); if flag("--snow"): Save.state.settings.snow = "on"; Winter.now.look()
	Save.state.settings.quality = arg("--quality", "high"); Quality.apply(); if flag("--two"): main.duo.start(); await ticks(10)
	_rooms(); for i in 20: await get_tree().process_frame
	if not await _grey(): print("FLASH | FAIL | the window is not grey, so nothing is started | "); get_tree().quit(3); return
	tell = what.get_slice("_", 0) in ["run", "city", "drive", "bridge", "burst", "stand", "toys", "indoors", "proof", "warp", "unplace", "opening"]; await call("_" + what); measuring = false; expect(await _grey() and grey_, "the window itself was grey from beginning to end", "%d looks" % looks); _report(what); done()


## What is to be measured has to be said, and said right. Otherwise nothing is started: nobody may meet the whale because they left out a word.
func _wanted() -> String:
	var a := OS.get_cmdline_user_args(); var i := a.find("--what"); var what := a[i + 1] if i >= 0 and i + 1 < a.size() else ""; var all := []
	for m: Dictionary in (get_script() as Script).get_script_method_list(): var n := String(m.name).trim_prefix("_"); if n != m.name and m.args.is_empty() and not NO_SCENE.has(n) and not all.has(n): all.append(n)
	if not a.has("--test-save"): print("FLASH | FAIL | nothing is started without --test-save | "); return ""
	if a.count("--what") != 1 or not all.has(what): all.sort(); print("FLASH | FAIL | nothing is started: say what to measure, with --what and one of these names | %s" % ", ".join(all)); return ""
	if what == "tide" and not a.has(WAKE): print("FLASH | FAIL | nothing is started: Tidecrown sleeps, and is only woken for --what tide %s | " % WAKE); return ""
	return what


## Whoever started this wants to know at the end, without reading it all: 0 is a pass, and nothing else is.
var failed := 0
func expect(ok: bool, label: String, detail: Variant = "") -> void: failed += int(not ok); super(ok, label, detail)
func done() -> void: print("%s | DONE | %d failed" % [tag, failed]); get_tree().quit(1 if failed else 0)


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
		var f := ColorRect.new(); f.set_anchors_preset(Control.PRESET_FULL_RECT); f.color = Color(0, 0, 0, 0); l.add_child(f); fades.append(f)


func _process(_dt: float) -> void:
	if not measuring: return
	get_tree().root.disable_3d = true
	if eyes.size(): var c := main.camera.cam; var e := eyes[0]; e.global_transform = c.global_transform; e.near = c.near; e.far = c.far; e.attributes = c.attributes; e.environment = c.environment; e.cull_mask = c.cull_mask; e.h_offset = c.h_offset; e.v_offset = c.v_offset; e.fov = c.fov
	for who in veils.size(): var its: ColorRect = main.ui._curtains[who]; veils[who].visible = its.visible
	for who in fades.size():		# and so does the dark that somebody goes through from one place to another (GameUI.cut)
		var part: Vector2 = main.ui.part(who); var now := Color(0, 0, 0, 0)
		for c in main.ui.get_children(): if c is ColorRect and c.anchor_left <= part.x + 0.001 and c.anchor_right >= part.y - 0.001 and c.color.a > now.a: now = c.color
		fades[who].color = now


## As small as that, and every spot of it the average of what was there. Godot only takes the average if the picture has its smaller copies already: without them it looks at four single dots for each spot, whatever one asks for.
## Until 0.23.0 this test did that. A row of windows or the joints of a paving that glide past then seemed to go on and off with every picture.
static func _small(im: Image, w: int, h: int) -> void: im.generate_mipmaps(); im.resize(w, h, Image.INTERPOLATE_TRILINEAR); im.clear_mipmaps()


## One frame, measured.
func _frame() -> void:
	if Engine.get_process_frames() % 20 == 0:
		if not await _grey(): grey_ = false; print("FLASH | FAIL | the window is not grey any more: stopped | "); get_tree().quit(3); return
	else: await RenderingServer.frame_post_draw
	for who in rooms.size():
		var im := rooms[who].get_texture().get_image(); im.convert(Image.FORMAT_RGB8); if rows[who].size() % 6 == 0: var s := im.duplicate() as Image; s.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_BILINEAR); stills[who].append(s)
		if tell: _closer(who, im)
		_small(im, W, H); var d := im.get_data(); var l := PackedFloat32Array(); l.resize(W * H); var reds := PackedInt32Array()
		for i in W * H:
			var r := _lin[d[i * 3]]; var g := _lin[d[i * 3 + 1]]; var b := _lin[d[i * 3 + 2]]; l[i] = 0.2126 * r + 0.7152 * g + 0.0722 * b
			if r > 0.02 and r >= 0.8 * (r + g + b): reds.append(i)
		if reds.size() > red[who]:
			for y in range(0, H - PART.y + 1): for x in range(0, W - PART.x + 1): var n := 0; for i in reds: n += int(i % W >= x and i % W < x + PART.x and i / W >= y and i / W < y + PART.y); red[who] = maxi(red[who], n)
		rows[who].append([stage, l, reds])


## For the scenes of the landfill, which build on this one: how often saturated red comes and goes, where there is enough of it for that at all. Spots that turn red and spots that stop being red.
func _reds(all: Array) -> int:
	var turns := []; var signs := []; var on := PackedByteArray(); on.resize(W * H)
	for i in W * H: turns.append(PackedInt32Array()); signs.append(PackedInt32Array())
	for f in all.size():
		var now := PackedByteArray(); now.resize(W * H); for i: int in all[f][2]: now[i] = 1
		for i in W * H: if now[i] != on[i]: turns[i].append(f); signs[i].append(1 if now[i] else -1)
		on = now
	return _flashes(turns, signs, all.size(), Vector2i(W, H), PART, MANY)[0]


## The finer grid of one frame: how bright, what it shows, and where it turns red.
func _closer(who: int, im: Image) -> void:
	var f: int = fine[who].size(); var n := F.x * F.y; times[who].append(Time.get_ticks_msec())
	if f % 2 == 0: var big := im.duplicate() as Image; big.resize(320, 180, Image.INTERPOLATE_BILINEAR); bigs[who].append(big)
	var s := im.duplicate() as Image; _small(s, F.x, F.y); var d := s.get_data(); var l := PackedFloat32Array(); l.resize(n)
	if f == 0: red_on[who].resize(n); red_ref[who].resize(n); red_ref[who].fill(Vector2(9, 9)); for i in n: red_turns[who].append(PackedInt32Array()); red_signs[who].append(PackedInt32Array())
	for i in n:
		var r := _lin[d[i * 3]]; var g := _lin[d[i * 3 + 1]]; var b := _lin[d[i * 3 + 2]]; l[i] = 0.2126 * r + 0.7152 * g + 0.0722 * b
		var c := Vector2(0.1978, 0.4683)		# where it is nearly black, it has no colour
		if r + g + b > 0.02: var x := 0.4124 * r + 0.3576 * g + 0.1805 * b; var q := x + 15.0 * l[i] + 3.0 * (0.0193 * r + 0.1192 * g + 0.9505 * b); c = Vector2(4.0 * x, 9.0 * l[i]) / q
		var is_red := r > 0.02 and r >= 0.8 * (r + g + b); var ref: Vector2 = red_ref[who][i]
		if ref.x > 8.0: red_ref[who][i] = c; red_on[who][i] = int(is_red); continue
		var away := c.distance_to(ref) > 0.2
		if red_on[who][i] == 0:
			if is_red and away: red_on[who][i] = 1; red_ref[who][i] = c; red_turns[who][i].append(f); red_signs[who][i].append(1)
			elif c.x < ref.x: red_ref[who][i] = c			# the farthest from red that it has been since
		else:
			if away: red_on[who][i] = 0; red_ref[who][i] = c; red_turns[who][i].append(f); red_signs[who][i].append(-1)
			elif c.x > ref.x: red_ref[who][i] = c
	fine[who].append(l); if resting and rows[who].size() and rows[who][-1][0] == stage: spots[who].append(spots[who][-1]); kinds[who].append(kinds[who][-1]); cams[who].append(cams[who][-1]); return		# from the same place it shows the same
	var cam := rooms[who].get_camera_3d(); var size := Vector2(rooms[who].size); var space := cam.get_world_3d().direct_space_state; var at := PackedVector3Array(); at.resize(n); var kind := PackedByteArray(); kind.resize(n)
	for i in n:
		var px := (Vector2(i % F.x, i / F.x) + Vector2(0.5, 0.5)) * size / Vector2(F); _ray.from = cam.project_ray_origin(px); _ray.to = _ray.from + cam.project_ray_normal(px) * FAR; var hit := space.intersect_ray(_ray)
		if hit.is_empty(): at[i] = _ray.to; continue
		at[i] = hit.position; var c: Object = hit.collider; kind[i] = OWN if c is Human else OTHERS if c is RigidBody3D or c is CharacterBody3D or c is AnimatableBody3D else MOVED
	spots[who].append(at); kinds[who].append(kind); cams[who].append([cam.get_camera_transform(), tan(deg_to_rad(cam.fov) * 0.5), size.x / size.y])


## Where the change of one spot (of the coarse grid) between two frames comes from: how many of its four finer spots say so, for each of the reasons.
## The thing itself has changed if it could be seen before as well, and is now brighter than everything was that lay right around it then, by the same tenth, or darker.
func _why(who: int, i: int, f: int, g: int, way: int) -> PackedInt32Array:
	var out := PackedInt32Array([0, 0, 0, 0, 0]); var cam: Transform3D = cams[who][g][0]; var back := cam.affine_inverse(); var t: float = cams[who][g][1]; var wide: float = cams[who][g][2]
	for q in 4:
		@warning_ignore("integer_division")
		var c: int = (i / W * 2 + q / 2) * F.x + i % W * 2 + q % 2; var k: int = kinds[who][f][c]
		if k != MOVED: out[k] += 1; continue
		var p: Vector3 = spots[who][f][c]; var l := back * p
		if l.z > -0.1: out[NEW] += 1; continue
		var x := int(floorf((0.5 - 0.5 * l.x / (l.z * t * wide)) * F.x)); var y := int(floorf((0.5 + 0.5 * l.y / (l.z * t)) * F.y))
		if x < 0 or y < 0 or x >= F.x or y >= F.y: out[NEW] += 1; continue
		if cam.origin.distance_to(spots[who][g][y * F.x + x]) < cam.origin.distance_to(p) * 0.85 - 0.3: out[NEW] += 1; continue		# something else was in front of it
		var lo := 1.0; var hi := 0.0
		for yy in range(maxi(y - 1, 0), mini(y + 2, F.y)): for xx in range(maxi(x - 1, 0), mini(x + 2, F.x)): var v: float = fine[who][g][yy * F.x + xx]; lo = minf(lo, v); hi = maxf(hi, v)
		var now: float = fine[who][f][c]; out[ITSELF if (now - hi if way > 0 else lo - now) >= STEP else MOVED] += 1
	return out


## The strictest way to count: how often the spots of a quarter of any ninth went there and back within the same second, each counted by itself, no matter whether its neighbours went the same way at the same time.
func _strict(turns: Array, n: int, grid: Vector2i, part: Vector2i, many: int) -> Array:
	var best := 0; var at := 0; var from := PackedInt32Array(); from.resize(turns.size()); var to := from.duplicate(); var pairs := from.duplicate(); var row := grid.x + 1
	for f in n:
		var news := false
		for i in turns.size():
			var t: PackedInt32Array = turns[i]; if to[i] < t.size() and t[to[i]] == f: to[i] += 1; news = true
			while from[i] < to[i] and t[from[i]] <= f - 60: from[i] += 1
			@warning_ignore("integer_division")
			pairs[i] = (to[i] - from[i]) / 2
		while news:
			var a := PackedInt32Array(); a.resize(row * (grid.y + 1)); var top := 0
			for y in grid.y: for x in grid.x: var c := (y + 1) * row + x + 1; a[c] = int(pairs[y * grid.x + x] > best) + a[c - 1] + a[c - row] - a[c - row - 1]
			for y in grid.y - part.y + 1: for x in grid.x - part.x + 1: top = maxi(top, a[(y + part.y) * row + x + part.x] - a[y * row + x + part.x] - a[(y + part.y) * row + x] + a[y * row + x])
			if top < many: break
			best += 1; at = f
	return [best, at]


var _lin := _table()
func _table() -> PackedFloat32Array:
	var t := PackedFloat32Array(); for i in 256: t.append(Color(i / 255.0, 0, 0).srgb_to_linear().r)
	return t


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
	if not flag(WAKE): expect(false, "Tidecrown is only woken on purpose"); return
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
func _city() -> void:		# past the shops, over the stripes and round the fountain, or wherever --way says
	var way := [Vector3(-528.3, 0, -417.7), Vector3(-510, 0, -412.6), Vector3(-495.6, 0, -412.1), Vector3(-489.8, 0, -430.6), Vector3(-480, 0, -447), Vector3(-472, 0, -465), Vector3(-481, 0, -482), Vector3(-500, 0, -482)]; var o := arg("--way", "").split_floats(",")
	if arg("--round", "") != "": way = Rounds.way(arg("--round", ""))
	if o.size() >= 4: way = range(0, o.size() - 1, 2).map(func(i: int) -> Vector3: return Vector3(o[i], 0, o[i + 1]))
	await _about(way)
func _city_night() -> void: main.world.mood.apply("night"); await _city()
func _drive_night() -> void: main.world.mood.apply("night"); await _drive()
func _drive() -> void:		# down a street in a car, with the camera where it follows by itself
	var p := main.human; await place(p, Vector3(-600.0, 3.6, -640.0)); var car := Town.from_kerb(main.muse_city.traffic.kerb, p.global_position); if not await board_car(p, car): expect(false, "somebody drives"); return
	var o := arg("--from", "-609.9,-685.7,175.2").split_floats(","); var start := Vector3(o[0], 3.36, o[1]); car.global_position = start; car.rotation.y = deg_to_rad(o[2]); var ahead := -car.global_basis.z; car._parked = false; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2(0, -1)}; await ticks(60); measuring = true; stage = "driving"
	for i in 600: p.puppet = {"drive": Vector2(0, clampf((car.speed - 12.0) * 0.8, -1.0, 1.0))}; await _frame()
	expect((car.global_position - start).dot(ahead) > 70.0, "and gets on", car.global_position.snappedf(0.1))		# 70 m at least: it is no empty street, and now and then somebody turns in ahead of it
func _burst_night() -> void: main.world.mood.apply("night"); await _burst()
func _burst() -> void:		# a car that has had enough: it whistles, goes up in a cloud and burns out. First for whoever sits in it and is thrown clear, until they have got up again, then for whoever stands nine metres away and looks at it
	var p := main.human; var o := arg("--from", "-609.9,-685.7,175.2").split_floats(","); var start := Transform3D(Basis(Vector3.UP, deg_to_rad(o[2])), Vector3(o[0], 3.36, o[1]))
	for inside: bool in [true, false]:
		measuring = false; await place(p, Vector3(-600.0, 3.6, -640.0)); var car := Town.from_kerb(main.muse_city.traffic.kerb, p.global_position); car._parked = false; var at := start.translated_local(Vector3(0, 0, -30.0 if inside else -62.0))
		if inside and not await board_car(p, car): expect(false, "somebody drives"); return
		car.global_transform = at; car.speed = 0.0; car.velocity = Vector3.ZERO; car.reset_physics_interpolation(); if inside: p.puppet = {"drive": Vector2.ZERO}
		else: p.put(at * Vector3(1.5, 0.1, 9.0), at.basis.get_euler().y); still(p)
		for i in 150: _look(-at.basis.z); await ticks(1)
		measuring = true; stage = "in the car" if inside else "beside it"; car.hurt(1.0, at * Vector3(0, 0.6, -1.6), at.basis.z, p if inside else null); var flew := false; var went := false
		for i in 780:
			if not inside: _look(-at.basis.z)
			flew = flew or p.out(); went = went or (is_instance_valid(car) and car.wounds != null and car.wounds.stage == MuseCarHarm.WRECK); await _frame()
		expect(went, "%s: it has gone up" % stage, [is_instance_valid(car), car.harm, car.wounds.stage if car.wounds else -1, p.city_car == car, p.state, car.is_physics_processing(), car.global_position.distance_to(at.origin)] if is_instance_valid(car) else "it is not there any more"); if inside: expect(flew and not p.out() and p.city_car == null, "whoever sat in it was thrown out, and is up again", [flew, p.out()])
func _bridge_night() -> void: main.world.mood.apply("night"); await _bridge()
func _bridge() -> void:		# to New Nibbling: along the boards and signs, then at the gates while the leaves go up, where two lamps take turns and a bell swings, and at last over the gap
	var b := Drawbridge.now; main.muse_city.drive.boat._pause = 9999.0; var p := main.human; await place(p, b.transform * Vector3(-5.6, 0.2, 60.0)); var car := Town.from_kerb(main.muse_city.traffic.kerb, p.global_position); if not await board_car(p, car): expect(false, "somebody drives"); return
	car._parked = false; var over := []; b.jumped.connect(func(_h: Human, metres: float) -> void: over.append(metres)); var eyes_ := b.find_children("*", "MeshInstance3D", true, false).filter(func(e: MeshInstance3D) -> bool: return b._eyes.has(e.material_override) and (b.inv * e.global_position).z > 0.0); var seen := 0; var frames := 0; var steep := 0.0
	for q: Array in [["along the first boards", 42.0, 420], ["towards the creator", 180.0, 420], ["at the gates", 290.0, 1080], ["over the gap", 268.0, 480]]:
		var t := Wayside.beside(q[1], 1.0, 3.0); var turn := t.basis.get_euler().y; var stands: bool = q[0] == "at the gates"; measuring = false; car.global_transform = Transform3D(t.basis, t.origin + Vector3.UP * 0.05); car.speed = 0.0; car.velocity = Vector3.ZERO; car.reset_physics_interpolation(); p.puppet = {"drive": Vector2.ZERO}
		for i in 150: main.camera.yaw = turn; await ticks(1)		# until the camera has come up as well
		if stands: b._rest = 0.0; b.ask("lever")
		elif q[0] == "over the gap": await until(func() -> bool: main.camera.yaw = turn; return b.state == Drawbridge.HOLD, 6000)
		measuring = true; stage = q[0]; if not stands: car.speed = 12.0
		for i in int(q[2]):
			p.puppet = {"drive": Vector2.ZERO if stands else Vector2(_right(car), -1.0)}
			if stands: main.camera.yaw = turn; main.camera._idle = 0.0; frames += 1; seen += int(eyes_.size() == 2 and eyes_.all(func(e: Node3D) -> bool: return main.camera.cam.is_position_in_frustum(e.global_position))); steep = maxf(steep, rad_to_deg(b.tilt))
			await _frame()
	expect(seen == frames and steep > 19.9, "both lamps of the gate are in the picture while the leaves go up", "in %d of %d frames, up to %.0f degrees" % [seen, frames, steep]); expect(over.size() == 1, "and it has jumped over the gap", over)
## How to turn the wheel to stay in the right-hand lane of the bridge.
func _right(car: MuseRoadCar) -> float:
	var q := MuseBridge.PATH; var at := Vector2(car.global_position.x, car.global_position.z); var best := INF; var d := 0.0; var sum := 0.0
	for i in q.size() - 1:
		var a := Vector2(q[i].x, q[i].z); var e := Vector2(q[i + 1].x, q[i + 1].z); var n := Geometry2D.get_closest_point_to_segment(at, a, e); if n.distance_to(at) < best: best = n.distance_to(at); d = sum + a.distance_to(n)
		sum += a.distance_to(e)
	var to := Wayside.beside(d + 9.0, 1.0, 3.0).origin - car.global_position; return clampf(-wrapf(atan2(-to.x, -to.z) - car.rotation.y, -PI, PI) * 2.2, -1.0, 1.0)
func _stand_night() -> void: main.world.mood.apply("night"); await _stand()
func _stand() -> void:		# at the fountain, at a crossing with the cars going by, before a row of shops, over the pond of the park, and at the open door of the arcade
	for q: Array in [[Vector3(-503, 0, -453), -0.83], [Vector3(-487.5, 0, -431.5), 1.69], [Vector3(-346.1, 0, -365.8), -0.92], [Vector3(-484, 0, -514), -0.76], [Vector3(-659.8, 0, -655.2), -1.82]]:
		var p := main.human; measuring = false; p.put(main._floor(q[0].x, q[0].z) + Vector3.UP * 0.1, q[1]); still(p); main.camera.yaw = q[1]; await ticks(260); measuring = true; stage = "standing %.0f" % q[0].x
		for i in 210: main.camera.yaw = q[1]; main.camera._idle = 0.0; await _frame()
## At night beside the Pea Soup in the Number Two Works, and over it, with the camera standing still. The moon throws the shadow of the great arm on to it: a wedge with a hard edge. The arm goes round in two minutes, so in four seconds that edge has moved on by three metres at the rim. It may do so, but a little in every picture and never all at once, and neither may the froth.
func _stand_pool() -> void:
	main.world.mood.apply("night"); var p := main.human; var film := Camera3D.new(); film.fov = 62.0; film.far = 3000.0; add_child(film); var from := 0; resting = true
	for q: Array in [["from the sign", Vector3(-468.0, 0, -179.6), 0.05], ["from above", Vector3(-468.0, 0, -179.6), Vector3(-470, 17.5, -178.5)]]:
		measuring = false; p.put(main._floor(q[1].x, q[1].z) + Vector3.UP * 0.1, 0.05); still(p); main.camera.yaw = 0.05; var over: bool = q[2] is Vector3; if over: film.look_at_from_position(q[2], Vector3(-470, 4.0, -196.5)); main.camera.film = film
		await ticks(260); measuring = true; stage = q[0]
		for i in 1500: main.camera.yaw = 0.05; main.camera._idle = 0.0; await _frame()		# as long as the froth takes to come round to itself
		for who in fine.size(): if fine[who].size(): _moves(fine[who].slice(from), q[0], who, from)
		from = fine[0].size(); measuring = false; if over and arg("--out", "") != "": await _four_seconds()
		main.camera.film = null
## For the eye: the arm goes round, and then it is held, three pictures each, four seconds apart.
func _four_seconds() -> void:
	var kept: Array[Image] = []
	for held: bool in [false, true]:
		main.landfill.life.set_physics_process(not held)
		for i in 3:
			await get_tree().create_timer(4.0).timeout; await RenderingServer.frame_post_draw
			var im := rooms[0].get_texture().get_image(); im.convert(Image.FORMAT_RGB8); _small(im, 640, 360); kept.append(im)
	main.landfill.life.set_physics_process(true); DirAccess.make_dir_recursive_absolute(arg("--out", "")); _sheet(arg("--out", "") + "/pool_four_seconds.png", kept, Vector2i(640, 360), 3)
func _other(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var k := 0; for i in a.size(): k += int(absf(a[i] - b[i]) > maxf(0.003, maxf(a[i], b[i]) / 6.0))
	return float(k) / a.size()
## How much of the picture is another from one moment to the next, by at least a sixth of how bright it is: the most of all pictures, what is usual, and in four seconds.
func _moves(all: Array, where: String, who: int, from: int) -> void:
	var each := PackedFloat32Array(); var at := 0; var far := 0.0; var light := 0.0
	for f in range(2, all.size()): each.append(_other(all[f], all[f - 1])); if each[-1] > each[at]: at = each.size() - 1
	for f in range(240, all.size(), 60): far = maxf(far, _other(all[f], all[f - 240]))
	for v: float in all[0]: light = maxf(light, v)
	at += 1; var usual := each.duplicate(); usual.sort(); say(where, "from one picture to the next %.2f %% of it change at most (picture %d), %.2f %% usually; in four seconds up to %.1f %%; the brightest spot has %.3f" % [each[at - 1] * 100.0, at + 1, usual[usual.size() / 2] * 100.0, far * 100.0, light])
	say(where + ", the ten largest steps", Array(range(each.size())).filter(func(i: int) -> bool: return each[i] >= usual[-10]).map(func(i: int) -> String: return "%.2f s: %.2f %%" % [(times[who][from + i + 2] - times[who][from]) / 1000.0, each[i] * 100.0]))
	var dir := arg("--out", ""); if dir != "": var o := (from + at) / 2; _sheet("%s/pool_step_%s.png" % [dir, where.replace(" ", "_")], bigs[who].slice(maxi(o - 1, 0), o + 3), Vector2i(320, 180), 2)
	expect(each[at - 1] < 0.03, where + ": the shadow of the arm and the froth move on evenly, never all at once", "%.2f %% of the picture at most" % (each[at - 1] * 100.0))
## Does the measuring itself work? A quiet picture with a pale sheet over it four times a second, and then with a red one, out of sight like everything here. Both have to be found out, and the first has to be blamed on the thing itself.
## The first second of each is still, because the step from the scene before is a change of the picture as well, and not one that anybody will see.
## What one plays with in New Nibbling, each of them as wild as it gets: the roundabout pushed as often as it lets itself be pushed, by whoever stands on it and by whoever watches, the hydrant, the rocket with somebody on its nose, both chutes, the soap bubble, the bear of gum, the gong and the hats.
func _toys() -> void:
	var fun: NibbleFun = main.muse_city.fun; var h := main.human; var toys := fun.toys
	for toy: String in arg("--toy", "round,edge,watch,geyser,rocket,ship,slip,bubble,bear,gong").split(","):
		measuring = false; still(h)
		match toy:
			"round", "edge", "watch":
				var r := toys.round_; await place(h, r.position + (Vector3(0.25, 0.3, 0) if toy == "round" else Vector3(1.1, 0.3, 0) if toy == "edge" else Vector3(0, 0.3, 3.4)), 0.0 if toy != "watch" else PI); await ticks(200); for i in 6: toys.do_spin(h, null)
				await _for(toy, 560); measuring = false; r.spin = 0.0
			"geyser": var t: NibbleTalk.Thing = _things("hydrant")[5]; await place(h, t.at + t.out() * 0.7 + Vector3.UP * 0.12, t.yaw + PI); await ticks(120); await _for(toy, 70); toys.do_geyser(h, t); await _for(toy, 40); h.puppet = {"move": -t.out()}; await _for(toy, 45); still(h); await _for(toy, 500)
			"rocket":
				var t: NibbleTalk.Thing = _things("tale_rocket")[0]; await place(h, toys._pad.origin + Vector3.UP * 2.6); await ticks(200); toys.do_rocket(h, t); await until(func() -> bool: return toys._f > 1.0 or toys._fly == "up", 900); await _for(toy, 700)
			"ship", "slip":
				var s: StaticBody3D
				for q in toys.slips: if q.get_meta("first") and (q.global_position.distance_to(toys.helm.global_position) < 12.0) == (toy == "ship"): s = q
				var down := -s.global_basis.z; down.y = 0.0; down = down.normalized(); var top: Vector3 = s.global_transform * Vector3(0, 0.1, ((s.get_child(0) as CollisionShape3D).shape as BoxShape3D).size.z * 0.42)
				var from := top - down * (4.4 if toy == "slip" else 1.4); if toy == "slip": from = main._floor(from.x, from.z) + Vector3.UP * 0.1		# up the stairs behind the big head and out of its mouth, the way everybody goes; on the ship up the steps behind the wheel
				for run in 2:
					measuring = false; await place(h, from, s.global_rotation.y + PI); await _for(toy, 60); h.puppet = {"move": down, "run": run}
					for k in 230:
						if (h.global_position - top).dot(down) > 3.8: still(h)
						await _for(toy, 1)
					say(toy, "%s: from %s to %s" % ["running" if run else "walking", from.snapped(Vector3.ONE * 0.1), h.global_position.snapped(Vector3.ONE * 0.1)]); still(h)
			"bubble", "bear", "gong":
				var r := fun.shops.shop("music" if toy == "gong" else "sweets"); await place(h, r.global_transform * Vector3(0, 0.1, 2.4), r.global_rotation.y + PI); await until(func() -> bool: return r.look != null, 900)
				if toy == "bear":
					var bear: Vector3 = (r.toys.gummy[0] as Node3D).global_position; h.put(bear + r.global_basis.z * 2.6 + Vector3.UP * 0.1, r.global_rotation.y + PI); await ticks(60)
					for i in 3: h.puppet = {"move": -r.global_basis.z, "run": 1}; await _for(toy, 50); still(h); await _for(toy, 120)
				else:
					var t: NibbleTalk.Thing = _things("gum" if toy == "bubble" else "gong")[0]; await place(h, t.at + t.out() * 0.8 + Vector3.UP * 0.1, t.yaw + PI); await ticks(60)
					if toy == "bubble": fun.shops.do_gum(h, t)
					else: fun.shops.do_gong(h, t)
					await _for(toy, 420)
	measuring = false; expect(rows[0].size() > 200, "something was played with", "%d pictures" % rows[0].size())
func _indoors() -> void:		# the camera stands still, so whatever flashes there does it by itself
	var h := main.human
	for r: NibbleShops.Room in main.muse_city.fun.shops.rooms:
		for way: float in [PI, 0.0]:
			measuring = false; await place(h, r.global_transform * Vector3(0, 0.1, -r.deep * 0.35), r.global_rotation.y + way); await until(func() -> bool: return r.look != null, 900); still(h); await ticks(150); main.camera.yaw = r.global_rotation.y + way; await ticks(60); measuring = true; stage = r.trade
			for i in 130: main.camera._idle = 0.0; await _frame()
func _things(kind: String) -> Array:
	var out := []; for l: Array in main.muse_city.fun.talk._grid.values(): for t: NibbleTalk.Thing in l: if t.kind == kind: out.append(t)
	return out
func _for(what: String, frames: int) -> void:
	measuring = true; stage = what
	for i in frames: await _frame()
func _proof() -> void:
	var p := main.human; p.put(main._floor(-503, -453) + Vector3.UP * 0.1, 0.9); still(p); main.camera.yaw = 0.9; await ticks(260); measuring = true; for i in 60: await get_tree().process_frame
	var l := CanvasLayer.new(); rooms[0].add_child(l); var c := ColorRect.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); l.add_child(c)
	for q: Color in [Color(1, 1, 1, 0.6), Color(1, 0, 0)]:
		c.color = q; stage = "pale sheet" if q.g > 0.5 else "red sheet"
		for i in 180: c.visible = i >= 60 and i / 8 % 2 == 1; main.camera.yaw = 0.9; main.camera._idle = 0.0; await _frame()
func _about(way: Array) -> void:
	var late := int(arg("--late", "0"))
	for h: Human in Human.all: var at: Vector3 = way[0] - (way[1] - way[0]).normalized() * h.player * 2.0; h.put(main._floor(at.x, at.z) + Vector3.UP * 0.1); still(h)		# the second one two steps behind
	await ticks(200); measuring = true; for i in 60: await get_tree().process_frame
	var to := 1
	for i in 600:
		var d: Vector3 = way[to] - main.human.global_position; d.y = 0.0; if d.length() < 2.0: to = (to + 1) % way.size()
		for h: Human in Human.all: h.puppet = {"move": d.normalized(), "run": 1, "jump": 2 if (i + late) % 90 == 0 else 1 if (i + late) % 90 < 30 else 0}
		main.camera.yaw += float(arg("--spin", "0.02")); main.camera._idle = 0.0; stage = "running"; await _frame()



## Through the door in the woods, a look round, and back again, as anybody would do it.
func _warp() -> void:
	var u := main.unplace; var h := main.human
	for d: UnDoor in [u.woods.door, u.life.doors.foyer]:
		measuring = false; var z := d.global_basis.z; h.put(d.global_position + z * 3.2 + Vector3.UP * 0.15, atan2(-z.x, -z.z)); still(h); main.camera.yaw = atan2(z.x, z.z); await ticks(120); measuring = true; for i in 30: await get_tree().process_frame
		stage = "the door opens (%s)" % d.id; d.use(h); for i in 110: main.camera._idle = 0.0; await _frame()
		stage = "through it (%s)" % d.id; h.puppet = { "move": -z }; var was := u.inside(h); var left := 480
		while left > 0 and u.inside(h) == was: left -= 1; await _frame()
		expect(left > 0, "they are through it", d.id); still(h); for i in 150: main.camera.yaw += 0.01; main.camera._idle = 0.0; await _frame()
## A run along the carpet, past the queue and over the pasture, with the camera going round.
func _unplace() -> void:
	var u := main.unplace; var h := main.human; var way := [Vector2(0, 116), Vector2(5, 97), Vector2(-5, 70), Vector2(-40, 49), Vector2(-63, 28), Vector2(-98, 6), Vector2(-63, 28)]; var at := func(p: Vector2) -> Vector3: return Unplace.AT + u.scenery.land.at(p.x, p.y, 0.1)
	for q: Array in [["on the carpet", 0], ["on the pasture", 4]]:
		measuring = false; h.put(at.call(way[q[1]])); still(h); await ticks(120); measuring = true; for i in 30: await get_tree().process_frame
		stage = q[0]; var to: int = q[1] + 1
		for i in 540:
			var d: Vector3 = at.call(way[to]) - h.global_position; d.y = 0.0; if d.length() < 2.0: to = mini(to + 1, way.size() - 1)
			h.puppet = { "move": d.normalized(), "run": 1, "jump": 2 if i % 90 == 0 else 1 if i % 90 < 30 else 0 }; main.camera.yaw += float(arg("--spin", "0.02")); main.camera._idle = 0.0; await _frame()
## Three pulls at the rope: the moon gets up and it becomes evening.
func _opening() -> void:
	var u := main.unplace; var h := main.human; for q: Array in [["un_cue", ["doh", "ray", "me", "far", "gladys"]], ["un_calves", ["pip", "button", "toffee"]], ["un_tea", ["lump0", "lump1", "lump2"]]]: for w: String in q[1]: UnStory.add(q[0], w, h)
	h.put(Unplace.AT + u.scenery.land.at(-19.6, 27.0, 0.1), PI); still(h); await ticks(200); main.camera.yaw = 0.0; measuring = true; for i in 30: await get_tree().process_frame
	stage = "the opening"
	for i in 2100:
		if i in [10, 110, 210]: u.life.moon.pull(h)
		main.camera._idle = 0.0; main.camera.yaw = 0.35 * sin(i * 0.004); await _frame()
	expect(u.life.moon.high > 0.95, "the moon is up", u.life.moon.high)


## The Enormouth comes by the rules of the game, from the last of its signs until whoever it swallowed stands on dry land again. With --two the other one swims there as well and looks on.
func _mouth() -> void:
	Save.state.settings.deep = "awake"; if arg("--mood", "") != "": Save.state.settings.mood = arg("--mood", "morning"); main.world.mood.apply(arg("--mood", "morning"))
	var at := Vector3(210, main.world.terrain.sea - 0.5, 120); var o := arg("--at", "").split_floats(","); if o.size() == 2: at.x = o[0]; at.z = o[1]
	var b := arg("--beside", "4,5").split_floats(","); var taken: Human = Human.all[-1] if arg("--player", "1") == "2" else Human.all[0]
	for h: Human in Human.all: h.put(at + (Vector3.ZERO if h == taken else Vector3(b[0], 0, b[1]))); h.state = Human.SWIM; h.last_safe = Vector3(76, 2, 12); still(h)
	await ticks(30); var q: Hunt = main.deep.hunt(taken); if flag("--again"): q.apply_state({"version": 1, "swallowed": 1, "escaped": 0})
	measuring = true; for i in 60: _look(Vector3.FORWARD); _look_on(taken); await get_tree().process_frame
	q._begin_omen(); q._set_dread(0.70); var out := 0
	for i in 60 * 60:
		if flag("--stare") and out == 0: _look_on(taken)
		stage = str(q.get_phase()); await _frame(); if q.inside() and q.since > 3.0 and out == 0: out = 1; main.deep.belly.burp()
		if out > 0 and not q.away(): out += 1
		if out > 150 or i > 600 and out == 0 and not q.away(): break
	expect(out > 150, "it comes, by the rules of the game, and they are free again", [taken.global_position.snappedf(0.1), q.explain()])
func _look_on(taken: Human) -> void:
	if arg("--see", "") == "": return
	for h: Human in Human.all: if h != taken: var to := (taken.global_position - h.global_position).rotated(Vector3.UP, deg_to_rad(float(arg("--see", "0")))); h.camera.yaw = atan2(-to.x, -to.z); h.camera.pitch = -0.10; h.camera._idle = 0.0


# ---- the numbers ---------------------------------------------------------------------------------------------------------
func _report(what: String) -> void:
	if rows.is_empty() or rows.any(func(all: Array) -> bool: return all.is_empty()): expect(false, "something was measured", "not a single picture"); return
	var dir := arg("--out", ""); if dir != "": DirAccess.make_dir_recursive_absolute(dir)
	var name_ := "%s_%s%s" % [what, arg("--turn", "0"), "_two" if flag("--two") else ""]
	for who in rows.size():
		var all: Array = rows[who]; var n := all.size(); var top := PackedFloat32Array(); top.resize(W * H); top.fill(-1.0); var low := top.duplicate(); var dir_ := PackedInt32Array(); dir_.resize(W * H); var turns := []; var signs := []; var since := []; for i in W * H: turns.append(PackedInt32Array()); signs.append(PackedInt32Array()); since.append(PackedInt32Array())
		var top_at := PackedInt32Array(); top_at.resize(W * H); var low_at := top_at.duplicate()
		var csv := PackedStringArray(["frame,stage,mean luminance,change since the last frame,share of the picture that changed by a tenth at once"]); var cuts := []; var leaps := []; var was := PackedFloat32Array()
		for f in n:
			var l: PackedFloat32Array = all[f][1]; var mean := 0.0; var change := 0.0; var jumped := 0; var lean := 0
			for i in W * H:
				var v := l[i]; mean += v; if f > 0: var d := absf(v - was[i]); change += d; jumped += 1 if d >= STEP else 0; lean += signi(int((v - was[i]) / STEP))
				if top[i] < 0.0: top[i] = v; low[i] = v; continue
				if dir_[i] >= 0:
					if v > top[i]: top[i] = v; top_at[i] = f
					if top[i] - v >= STEP and v < DARK: dir_[i] = -1; low[i] = v; low_at[i] = f; turns[i].append(f); signs[i].append(-1); since[i].append(top_at[i]); continue
				if dir_[i] <= 0:
					if v < low[i]: low[i] = v; low_at[i] = f
					if v - low[i] >= STEP and low[i] < DARK: dir_[i] = 1; top[i] = v; top_at[i] = f; turns[i].append(f); signs[i].append(1); since[i].append(low_at[i])
			was = l; csv.append("%d,%s,%.4f,%.4f,%.3f" % [f, all[f][0], mean / (W * H), change / (W * H), jumped / float(W * H)]); if jumped > W * H / 4: cuts.append([f, all[f][0], "%.0f%%" % (100.0 * jumped / (W * H))])
			if absi(lean) > W * H / 4: leaps.append([f, all[f][0], "%+.0f%%" % (100.0 * lean / (W * H))])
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
		var worst := 0; var at := 0; var each := {}; var net_ := _sums(turns, signs, n, Vector2i(W, H)); var where := Rect2i(); var whens := PackedInt32Array()
		for y in range(0, H - PART.y + 1, 2):
			for x in range(0, W - PART.x + 1, 3):
				var way_ := 0; var when := PackedInt32Array()
				for f in n:
					var net := _in(net_[f], x, y); if absi(net) < MANY or signi(net) == way_: continue
					way_ = signi(net); when.append(f); var k := 0; for j in range(when.size() - 1, -1, -1): if when[j] > f - 60: k += 1
					@warning_ignore("integer_division")
					var flashes := k / 2; each[all[f][0]] = maxi(each.get(all[f][0], 0), flashes); if flashes > worst: worst = flashes; at = f; where = Rect2i(x, y, PART.x, PART.y); whens = when.slice(when.size() - k)
		var together := _within(cuts)
		var who_ := "player %d, %d frames" % [who + 1, n]; say(who_, "at most %d flashes in one second (frame %d, %s), by stage %s; single spots: up to %d over a tenth of the picture" % [worst, at, all[at][0], each, busy]); say("whole pictures that changed at once", "%d, at most %d within a second: %s" % [cuts.size(), together, cuts.slice(0, 24)])
		if dir != "": var o := FileAccess.open("%s/%s_p%d.csv" % [dir, name_, who + 1], FileAccess.WRITE); o.store_string("\n".join(csv)); o.close(); _sheet("%s/%s_p%d.png" % [dir, name_, who + 1], stills[who]); _raw("%s/%s_p%d.luma" % [dir, name_, who + 1], all)
		if not tell:		# the giants may not even show so much red; elsewhere it may be there, but not come and go
			expect(worst <= MOST and together <= 2, "%s: nothing flashes" % who_, "%d in a second" % worst); var often := -1 if red[who] < MANY or what in ["tide", "woods", "mouth", "swim"] else _reds(all)
			if often < 0: expect(red[who] < MANY, "%s: and nothing red can" % who_, "at most %d of the %d spots it would take" % [red[who], MANY])
			else: expect(often <= MOST, "%s: and nothing red does" % who_, "%d in a second; at most %d of the %d spots it would take" % [often, red[who], MANY])
			continue
		# ordinary play: when the camera turns, every frame differs from the last, some spots up and others down; a jump is when a quarter of the picture goes the same way at once
		var same := _within(leaps); say("of these, all in the same direction", "%d, at most %d within a second: %s" % [leaps.size(), same, leaps.slice(0, 24)])
		var all_ := PackedInt32Array([0, 0, 0, 0, 0]); var here := all_.duplicate(); var own := []; var own_signs := []
		for i in W * H:
			own.append(PackedInt32Array()); own_signs.append(PackedInt32Array()); var inside := where.has_point(Vector2i(i % W, i / W))
			for k in turns[i].size():
				var f: int = turns[i][k]; var why := _why(who, i, f, since[i][k], signs[i][k]); if why[ITSELF] >= 2: own[i].append(f); own_signs[i].append(signs[i][k])
				for q in 5: all_[q] += why[q]; here[q] += why[q] if inside and f > at - 60 and f <= at else 0
		say("where all changes come from", _tale(all_)); say("and those of the worst second", "frames %s, columns %d-%d, rows %d-%d: %s" % [whens, where.position.x, where.end.x - 1, where.position.y, where.end.y - 1, _tale(here)])
		var itself := _flashes(own, own_signs, n, Vector2i(W, H), PART, MANY); var itself_ := _strict(own, n, Vector2i(W, H), PART, MANY)
		var reds := _flashes(red_turns[who], red_signs[who], n, F, F_PART, F_MANY); var reds_ := _strict(red_turns[who], n, F, F_PART, F_MANY); var strict := _strict(turns, n, Vector2i(W, H), PART, MANY)
		say("spots counted by themselves, whichever way their neighbours go", "at most %d flashes in a second in a quarter of any ninth (frame %d)" % strict)
		var o := arg("--look", "").split_floats(","); if dir != "" and o.size() == 2: _sheet("%s/%s_p%d_look.png" % [dir, name_, who + 1], bigs[who].slice(int(o[0]) / 2, int(o[1]) / 2 + 1).map(_dotted), Vector2i(320, 180), 6)
		if dir != "": _sheet("%s/%s_p%d_worst.png" % [dir, name_, who + 1], Array(whens).map(func(f: int) -> Image: return _marked(bigs[who][mini(f / 2, bigs[who].size() - 1)], where)), Vector2i(320, 180), 4)
		if what == "proof": expect(worst >= 3 and mini(itself[0], itself_[0]) >= 3 and same >= 6, "a sheet that blinks is found out, and blamed on itself", [worst, itself, itself_, same]); expect(_leaps(all)[0] >= 3, "and as a light that jumps", _leaps(all)); expect(mini(reds[0], reds_[0]) >= 3, "and a red one as red", [reds, reds_]); continue
		expect(maxi(itself[0], itself_[0]) <= MOST, "%s: no thing in the picture flashes" % who_, "%d in a second (frame %d), every spot counted by itself %d (frame %d)" % (itself + itself_))
		expect(maxi(reds[0], reds_[0]) <= MOST, "%s: nothing flashes red" % who_, "%d in a second (frame %d), every spot counted by itself %d (frame %d); at most %d of %d spots are ever red" % [reds[0], reds[1], reds_[0], reds_[1], red[who], MANY])
		var light := _leaps(all); expect(light[0] <= MOST, "%s: the light does not jump" % who_, "%d in a second (frame %d)" % light)
		expect(same <= 2, "%s: the picture does not jump" % who_, "%d in a second" % same); expect(worst <= MOST, "%s: and what the camera moves past does not flicker" % who_, "%d in a second" % worst)
	if closest < INF: say("as long as they were free, it came no closer to the camera than", "%.1f m" % closest)


## How bright every spot was in every frame, two bytes each, for by_the_standard.py.
func _raw(path: String, all: Array) -> void:
	var d := PackedByteArray(); d.resize(all.size() * W * H * 2); var n := 0
	for f in all.size(): for v: float in all[f][1]: d.encode_u16(n, int(clampf(v, 0.0, 1.0) * 65535.0)); n += 2
	var o := FileAccess.open(path, FileAccess.WRITE); o.store_buffer(d); o.close()


func _tale(a: PackedInt32Array) -> String:
	var sum := 0; for v in a: sum += v
	return ", ".join(range(5).map(func(q: int) -> String: return "%s %.1f%%" % [WHY[q], 100.0 * a[q] / maxi(sum, 1)]))


## The most of them that lie within one second.
func _within(list: Array) -> int:
	var most := 0; for i in list.size(): most = maxi(most, list.filter(func(c: Array) -> bool: return c[0] >= list[i][0] and c[0] - list[i][0] < 60).size())
	return most


## How often a quarter of any ninth went there and back together within a second, and when.
func _flashes(turns: Array, signs: Array, n: int, grid: Vector2i, part: Vector2i, many: int) -> Array:
	var best := 0; var at := 0; var net_ := _sums(turns, signs, n, grid); var row := grid.x + 1
	for y in range(0, grid.y - part.y + 1, 2):
		for x in range(0, grid.x - part.x + 1, 3):
			var way := 0; var when := PackedInt32Array()
			for f in n:
				var a: PackedInt32Array = net_[f]; var net := a[(y + part.y) * row + x + part.x] - a[y * row + x + part.x] - a[(y + part.y) * row + x] + a[y * row + x]; if absi(net) < many or signi(net) == way: continue
				way = signi(net); when.append(f); var k := 0; for j in range(when.size() - 1, -1, -1): if when[j] > f - 60: k += 1
				@warning_ignore("integer_division")
				if k / 2 > best: best = k / 2; at = f
	return [best, at]


## How often half of any ninth got brighter by half a tenth from one picture to the next, and darker again, or the other way round, within a second, and when. What passes by takes longer than that, or makes some spots brighter and others darker.
## A shadow that comes and goes takes them all at once, but it may be so little that hardly a spot gets as far as a tenth. That is how it went unnoticed that everything in the shade of the towers was lit by none, a quarter, half or all of the sun, and changed up to nine times a second (see mood.gd).
func _leaps(all: Array) -> Array:
	var best := 0; var at := 0; var way := {}; var whens := {}; var row := W + 1
	for f in range(1, all.size()):
		var l: PackedFloat32Array = all[f][1]; var was: PackedFloat32Array = all[f - 1][1]; var a := PackedInt32Array(); a.resize(row * (H + 1))
		@warning_ignore("integer_division")
		for i in W * H: var c := (i / W + 1) * row + i % W + 1; var d := l[i] - was[i]; a[c] = int(d >= LEAP) - int(d <= -LEAP) + a[c - 1] + a[c - row] - a[c - row - 1]
		for y in range(0, H - PART.y + 1, 2):
			for x in range(0, W - PART.x + 1, 3):
				var net := _in(a, x, y); var o := Vector2i(x, y); if absi(net) < WIDE or signi(net) == way.get(o, 0): continue
				var when: PackedInt32Array = whens.get(o, PackedInt32Array()); when.append(f); whens[o] = when; way[o] = signi(net); var k := 0; for j in range(when.size() - 1, -1, -1): if when[j] > f - 60: k += 1
				@warning_ignore("integer_division")
				if k / 2 > best: best = k / 2; at = f
	return [best, at]


## A still with a dot on every spot that is as red as that.
func _dotted(im: Image) -> Image:
	var out := im.duplicate() as Image; var s := im.duplicate() as Image; _small(s, F.x, F.y); var d := s.get_data()
	for i in F.x * F.y: var r := _lin[d[i * 3]]; if r > 0.02 and r >= 0.8 * (r + _lin[d[i * 3 + 1]] + _lin[d[i * 3 + 2]]): out.fill_rect(Rect2i(i % F.x * 5 + 1, i / F.x * 5 + 1, 3, 3), Color(0, 1, 1))
	return out


## A still with a line round the part that is meant.
func _marked(im: Image, part: Rect2i) -> Image:
	var out := im.duplicate() as Image; var r := Rect2i(part.position * 10, part.size * 10); var c := Color(1, 0.9, 0)
	for q: Rect2i in [Rect2i(r.position, Vector2i(r.size.x, 2)), Rect2i(r.position, Vector2i(2, r.size.y)), Rect2i(r.position + Vector2i(0, r.size.y - 2), Vector2i(r.size.x, 2)), Rect2i(r.position + Vector2i(r.size.x - 2, 0), Vector2i(2, r.size.y))]: out.fill_rect(q, c)
	return out


## For every frame, how many spots have become brighter less how many darker within the last eighth of a second: added up from the top left corner, so that any part of the picture is four numbers.
func _sums(turns: Array, signs: Array, n: int, grid: Vector2i) -> Array:
	var out := []; var row := grid.x + 1
	for f in n: var a := PackedInt32Array(); a.resize(row * (grid.y + 1)); out.append(a)
	for i in grid.x * grid.y:
		var c := (i / grid.x + 1) * row + i % grid.x + 1
		for k in turns[i].size():
			for f in range(turns[i][k], mini(turns[i][k] + 8, n)): out[f][c] += signs[i][k]
	for f in n:
		var a: PackedInt32Array = out[f]
		for y in range(1, grid.y + 1):
			for x in range(1, grid.x + 1): var c := y * row + x; a[c] += a[c - 1] + a[c - row] - a[c - row - 1]
		out[f] = a
	return out
func _in(a: PackedInt32Array, x: int, y: int) -> int: return a[(y + PART.y) * (W + 1) + x + PART.x] - a[y * (W + 1) + x + PART.x] - a[(y + PART.y) * (W + 1) + x] + a[y * (W + 1) + x]


func _sheet(to: String, list: Array, one := SMALL, many := 12) -> void:
	if list.is_empty(): return
	var im := Image.create_empty(many * one.x, ceili(list.size() / float(many)) * one.y, false, Image.FORMAT_RGB8); for i in list.size(): im.blit_rect(list[i], Rect2i(Vector2i.ZERO, one), Vector2i(i % many * one.x, i / many * one.y))
	im.save_png(to)
