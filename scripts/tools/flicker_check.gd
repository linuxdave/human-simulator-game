class_name FlickerCheck extends Node
## Looks for flicker in the finished game, on the computer it runs on, and compares how 0.15.0 drew with how it is drawn now.
##   "Human Simulator.exe" -- --flicker-check --test-save [--frames 240] [--settle 60] [--presets high,ultra] [--only "title+FSR|seafront"] [--size 2560x1440] [--quick] [--stay-quiet]
## Every finished frame is measured on the graphics chip (see FrameWatcher), so the game runs at its real speed. It writes a report, a table with every frame, a picture of every case, and pictures of the biggest flashes. Esc stops it.

const VIEWS := {
	"title": { "name": "title screen", "shot": { "from": Vector3(121, 19.6, 55), "to": Vector3(78, 8.5, 8), "fov": 58.0 } },
	"street": { "name": "standing in the old street", "at": [-14.5, 17.5, 130.0, 0.02] },
	"lawn": { "name": "standing on the lawn", "at": [96.8, 50.6, 222.0, -0.12] },
	"run": { "name": "running along the seafront", "at": [41.0, -8.0, 189.0, -0.05], "move": true },
	"two": { "name": "two players, standing", "at": [41.0, -8.0, 189.0, -0.05], "two": true },
	"two_run": { "name": "two players, running", "at": [96.8, 50.6, 222.0, -0.12], "two": true, "move": true },
	"belly": { "name": "inside the monster", "at": [-20.0, 7.5, 95.0, 0.0], "belly": true },
	"belly_run": { "name": "running inside the monster", "at": [-20.0, 7.5, 95.0, 0.0], "belly": true, "move": true },
	"belly_two": { "name": "two players, one inside", "at": [96.8, 50.6, 222.0, -0.12], "belly": true, "two": true } }
const OLD := "0.15.0"
## How to draw. Without "mode" it is what the game itself does at this quality on this screen. old: with the faulty windows and without the cleaner, as 0.15.0 did. fixed: the exposure does not adapt (as bright as it is by day).
const WAYS := {
	"before": { "name": "0.15.0, as it plays", "old": true },
	"now": { "name": "now, as it plays" },
	"before_100": { "name": "0.15.0, FSR 2", "mode": Viewport.SCALING_3D_MODE_FSR2, "k": 1.0, "old": true },
	"now_100": { "name": "now, FSR 2", "mode": Viewport.SCALING_3D_MODE_FSR2, "k": 1.0 },
	"before_67": { "name": "0.15.0, FSR 2", "mode": Viewport.SCALING_3D_MODE_FSR2, "k": 0.67, "old": true },
	"now_67": { "name": "now, FSR 2", "mode": Viewport.SCALING_3D_MODE_FSR2, "k": 0.67 },
	"before_fixed": { "name": "0.15.0, FSR 2, fixed exposure", "mode": Viewport.SCALING_3D_MODE_FSR2, "k": 1.0, "old": true, "fixed": true },
	"now_fixed": { "name": "now, FSR 2, fixed exposure", "mode": Viewport.SCALING_3D_MODE_FSR2, "k": 1.0, "fixed": true },
	"before_fxaa": { "name": "0.15.0, FXAA", "mode": Viewport.SCALING_3D_MODE_BILINEAR, "k": 1.0, "aa": Viewport.SCREEN_SPACE_AA_FXAA, "old": true },
	"fxaa": { "name": "now, FXAA", "mode": Viewport.SCALING_3D_MODE_BILINEAR, "k": 1.0, "aa": Viewport.SCREEN_SPACE_AA_FXAA },
	"msaa": { "name": "now, MSAA 4x + FXAA", "mode": Viewport.SCALING_3D_MODE_BILINEAR, "k": 1.0, "msaa": Viewport.MSAA_4X, "aa": Viewport.SCREEN_SPACE_AA_FXAA },
	"fsr1_75": { "name": "now, FSR 1 + FXAA", "mode": Viewport.SCALING_3D_MODE_FSR, "k": 0.75, "aa": Viewport.SCREEN_SPACE_AA_FXAA } }
## What is looked at: each way in each of these views. PLAN for every preset, MORE for the first one.
const PLAN := [["before", ["title", "street", "lawn", "run", "two", "two_run"]], ["now", ["title", "street", "lawn", "run", "two", "two_run", "belly", "belly_run", "belly_two"]]]
const MORE := [["before_100", ["title", "street"]], ["now_100", ["title", "street", "run", "two"]], ["before_67", ["title", "street"]], ["now_67", ["title", "street", "run", "two"]], ["before_fixed", ["title", "street"]], ["now_fixed", ["title", "street"]], ["before_fxaa", ["title", "run"]], ["fxaa", ["title", "run"]], ["msaa", ["title", "street", "run", "two"]], ["fsr1_75", ["title", "street", "run", "two"]]]
const JUMP := 2.0				# standing: how much the average red, green or blue may jump between two frames, out of 255
const JUMP_RUN := 6.0
const ENOUGH := 5				# flashes of the whole picture; then the old way is not shown any longer
const LUMINANCE := Vector3(0.2126, 0.7152, 0.0722)
const FLASH := 0.10				# a frame counts as a flash when this much of the picture, in %, was clearly brighter than in the frame before and in the one after, and at least this many spots: a snowflake is one
const SPOTS := 8
var main: Main
var dir := ""
var _text: PackedStringArray = []
var _csv: FileAccess
var _label: Label
var _old_glass: Shader
var _glass: Shader
var _bright: Array = []
var _stop := false


static func wanted() -> bool: return OS.get_cmdline_user_args().has("--flicker-check")
func arg(n: String, d: String) -> String: var a := OS.get_cmdline_user_args(); return a[a.find(n) + 1] if a.has(n) and a.find(n) + 1 < a.size() else d
func say(t: String) -> void: print(t); _text.append(t)


func start(m: Main) -> void:
	main = m; process_mode = PROCESS_MODE_ALWAYS; Quality.hold = true; var a := OS.get_cmdline_user_args()
	if RenderingServer.get_rendering_device() == null: print("This check needs the Forward+ renderer."); get_tree().quit(2); return
	var size := arg("--size", "").split("x"); if size.size() == 2: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(int(size[0]), int(size[1]))
	while not main.ready_to_play: await get_tree().process_frame
	var version: String = ProjectSettings.get_setting("application/config/version"); var t := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_"); dir = "user://flicker check/%s %s" % [version, t]; DirAccess.make_dir_recursive_absolute(dir + "/every case")
	Save.state.settings.merge({ "goats": "polite", "mood": "morning", "mute": true }, true); Goat.polite = true; main.play(); main.camera._blend = 1.0; Input.mouse_mode = Input.MOUSE_MODE_HIDDEN; main.ui.visible = false; _corner()
	for n: Node3D in [main.birds, main.world.flutter]: n.visible = false; n.process_mode = PROCESS_MODE_DISABLED		# a pigeon that takes off in front of the camera is a flash as well
	_glass = Packs.window_mat.shader; _old_glass = Shader.new(); _old_glass.code = FileAccess.get_file_as_string("res://data/check/window_0.15.0.txt")
	_head(version); _csv = FileAccess.open(dir + "/every frame.csv", FileAccess.WRITE); _csv.store_line("preset,view,drawn,size %,half,frame,milliseconds,red,green,blue,luminance,jump,% of the picture that flashed white,by how much,% that went dark,by how much,broken pixels")
	var presets := arg("--presets", "high,ultra").split(","); var only := arg("--only", ""); var cases: Array = []
	for p in presets:
		for q: Array in PLAN + (MORE if p == presets[0] and not a.has("--quick") else []): for v: String in q[1]: cases.append([p, v, q[0]])
	cases = cases.filter(func(c: Array) -> bool: var what := _file(c[0], VIEWS[c[1]], WAYS[c[2]]); return only == "" or Array(only.split("|")).any(func(one: String) -> bool: return Array(one.split("+")).all(func(w: String) -> bool: return what.contains(w))))
	cases.sort_custom(func(x: Array, y: Array) -> bool: return _order(x, presets) < _order(y, presets))		# one view after the other, so that before and now are next to each other
	say("%-7s %-26s %-30s %5s %7s %8s %9s %8s %8s %6s   %s" % ["preset", "view", "drawn", "size", "jump", "flashes", "largest", "broken", "frames", "fps", ""]); say("%-7s %-26s %-30s %5s %7s %8s %9s %8s %8s" % ["", "", "", "%", "of 255", "frames", "% of pic.", "pixels", "with it"])
	var all: Array[Dictionary] = []; var n := 0
	for c: Array in cases:
		if _stop: break
		n += 1; _label.text = "Checking for flicker   %d of %d   (Esc stops it)   %s   %s   %s" % [n, cases.size(), c[0], VIEWS[c[1]].name, WAYS[c[2]].name]; all.append(await _case(c[0], c[1], c[2]))
	if _stop: say("Stopped with Esc after %d of %d." % [n, cases.size()])
	_end(all); Packs.window_mat.shader = _glass; var f := FileAccess.open(dir + "/report.txt", FileAccess.WRITE); f.store_string("\r\n".join(_text) + "\r\n"); f.close(); _csv.close(); print("Report: ", ProjectSettings.globalize_path(dir))
	if not a.has("--stay-quiet") and OS.get_name() in ["Windows", "macOS"]: OS.shell_open(ProjectSettings.globalize_path(dir))
	get_tree().quit(0 if not _stop and all.all(func(r: Dictionary) -> bool: return r.calm or r.old) else 1)


func _order(c: Array, presets: PackedStringArray) -> int: return presets.find(c[0]) * 10000 + VIEWS.keys().find(c[1]) * 100 + WAYS.keys().find(c[2])


## Whatever is pressed or moved meanwhile must not turn the camera.
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: _stop = true
	get_viewport().set_input_as_handled()


## What this computer is.
func _head(version: String) -> void:
	var r := RenderingServer; var screen := get_window().current_screen; var drivers := OS.get_video_adapter_driver_info(); var kinds := ["other", "integrated", "dedicated", "virtual", "processor"]
	say("THE HUMAN SIMULATOR %s: CHECK FOR FLICKER" % version); say("%s   %s %s   %s" % [Time.get_datetime_string_from_system(false, true), OS.get_name(), OS.get_version(), OS.get_processor_name()])
	say("Graphics: %s (%s), driver %s" % [r.get_video_adapter_name(), kinds[clampi(r.get_video_adapter_type(), 0, 4)], " ".join(drivers) if "".join(drivers) != "" else "unknown"])
	say("Drawn by: %s, %s %s, Godot %s" % [r.get_current_rendering_method(), r.get_current_rendering_driver_name(), r.get_video_adapter_api_version(), Engine.get_version_info().string])
	var rate := DisplayServer.screen_get_refresh_rate(screen); var hz := "%.0f Hz" % rate if rate > 1.0 else "an unknown rate"
	say("Screen: %dx%d at %s   window %dx%d, %s, vsync %s   snow %s" % [DisplayServer.screen_get_size(screen).x, DisplayServer.screen_get_size(screen).y, hz, get_window().size.x, get_window().size.y, "full screen" if get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN] else "in a window", "off" if DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED else "on", "lies" if Winter.now and Winter.now.on else "none"]); say("")


## A small line at the bottom, the same during a whole case.
func _corner() -> void:
	var l := CanvasLayer.new(); l.layer = 50; add_child(l); _label = Label.new(); _label.position = Vector2(12, 8); _label.add_theme_font_size_override("font_size", 15); _label.add_theme_color_override("font_outline_color", Color.BLACK); _label.add_theme_constant_override("outline_size", 5); l.add_child(_label)


func _views() -> Array[Viewport]: return Quality._drawn(get_viewport())


## The windows as they were, and nothing that takes broken pixels out; or as it is now.
func _as_before(old: bool) -> void:
	Cleaner.off = old; if Packs.window_mat: Packs.window_mat.shader = _old_glass if old else _glass


## Sets up how it is drawn.
func _way(w: Dictionary) -> void:
	_as_before(false)
	for q: Array in _bright: q[0].tonemap_exposure = q[1]
	_bright.clear(); var eyes: Array = [main.camera] + ([main.duo.rig] if main.duo.on() else [])
	for e: CameraRig in eyes: var at: CameraAttributesPractical = e.cam.attributes; at.auto_exposure_enabled = not w.get("fixed", false)
	if w.get("fixed", false): var env := main.world.mood.we.environment; _bright.append([env, env.tonemap_exposure]); env.tonemap_exposure *= 0.33 / 0.2125		# by day the automatic exposure is at this end of its range
	Quality.force = w if w.has("mode") else {}; Quality._scale()


func _place(v: Dictionary) -> void:
	for q: Hunt in main.deep.hunts.values(): q.quit()
	if v.get("two", false) and not main.duo.on(): main.duo.start()
	elif not v.get("two", false) and main.duo.on(): main.duo.stop()
	if v.has("shot"): main.camera.view(v.shot); main.camera._blend = 1.0; main.camera.cam.fov = v.shot.fov; main.human.put(main._on_ground(Main.START_AT.x, Main.START_AT.z), deg_to_rad(222.0)); main.human.puppet = { "move": Vector3.ZERO }; return
	var a: Array = v.at; main.camera.view({}); main.camera._blend = 1.0; main.human.put(Vector3(a[0], main._floor(a[0], a[1]).y + 0.05, a[1]), deg_to_rad(a[2])); main.human.puppet = { "move": Vector3.ZERO }; main.camera.yaw = deg_to_rad(a[2]) + PI; main.camera.pitch = a[3]; main.camera._arm = CameraRig.FAR
	if main.duo.on(): main.duo.beside(); main.duo.guest.puppet = { "move": Vector3.ZERO }; main.duo.rig.yaw = main.camera.yaw + 0.6; main.duo.rig.pitch = a[3]
	if v.has("belly"): var b := main.deep.belly; main.deep.hunt(main.human).drop_in(); var at := Belly.AT + Vector3(-20.0, 2.5, 7.5); at.y = b.bed(at) + 0.1; main.human.put(at, deg_to_rad(95.0)); main.camera._blend = 1.0; main.camera.yaw = deg_to_rad(95.0) + PI; main.camera.pitch = 0.0; b.captain.greet(1); main.ui.no_curtain(0)


func _step(v: Dictionary, i: int) -> void:
	main.camera._idle = 0.0; if main.duo.on(): main.duo.rig._idle = 0.0
	if not v.get("move", false): return
	var way := Basis(Vector3.UP, deg_to_rad(v.at[2])) * Vector3(0, 0, 1); for h: Human in Human.all: h.puppet = { "move": way.rotated(Vector3.UP, sin(i * 0.03) * 0.8), "run": 1 }
	main.camera.yaw += 0.012; if main.duo.on(): main.duo.rig.yaw -= 0.012


func _case(preset: String, view: String, way: String) -> Dictionary:
	var v: Dictionary = VIEWS[view]; var w: Dictionary = WAYS[way]; var frames := int(arg("--frames", "240")); var settle := int(arg("--settle", "60"))
	if Save.state.settings.quality != preset: Save.state.settings.quality = preset; Quality.apply()
	_place(v); _way(w); var k := roundf(_views()[0].scaling_3d_scale * 100.0) / 100.0; for i in settle: _step(v, 0); await RenderingServer.frame_post_draw
	if w.get("old", false): _as_before(true)		# not before it is needed, because this is what flashes
	var watch: Array[FrameWatcher] = []; for q in _views(): watch.append(FrameWatcher.new(q))
	var start_ := {}; for c in Cleaner.all.size(): Cleaner.all[c].tell(func(n: int) -> void: start_[c] = n)
	for i in 30: await RenderingServer.frame_post_draw; if start_.size() == Cleaner.all.size() and i > 2: break
	for q in watch: q.begin()
	var broken := {}; var ms := PackedFloat32Array(); var last := Time.get_ticks_usec()
	for i in frames:
		if w.get("old", false) and watch.any(func(q: FrameWatcher) -> bool: return q.big >= ENOUGH): frames = i; break		# seen enough of it; nobody has to look at that for longer
		_step(v, i); await RenderingServer.frame_post_draw; var now := Time.get_ticks_usec(); ms.append((now - last) / 1000.0); last = now
		for q in watch: q.look()
		for c in Cleaner.all.size(): Cleaner.all[c].tell(func(n: int) -> void: broken[i * 2 + c] = n)
	_as_before(false); for h: Human in Human.all: h.puppet = { "move": Vector3.ZERO }
	var wait := 0; while (watch.any(func(q: FrameWatcher) -> bool: return not q.done()) or broken.size() < frames * Cleaner.all.size()) and wait < 40: wait += 1; await RenderingServer.frame_post_draw
	# put together what came back
	var bad := PackedInt32Array(); bad.resize(frames)
	for c in Cleaner.all.size():
		var had: int = start_.get(c, 0)
		for i in frames:
			var n: int = broken.get(i * 2 + c, had); bad[i] += maxi(n - had, 0); had = n
	var jump := 0.0; var flashes := 0; var largest := 0.0; var worst: FrameWatcher = null; var standing: bool = not v.get("move", false)
	for h in watch.size():
		var q := watch[h]; var px := float(maxi(q.size.x * q.size.y, 1)); var was := Vector3.ZERO
		for i in q.rows.size():
			var r := q.rows[i]; if r.size() < 8: continue
			var m := Vector3(r[0], r[1], r[2]) / px; var d := (m - was).abs() if i > 0 else Vector3.ZERO; var j := maxf(d.x, maxf(d.y, d.z)); jump = maxf(jump, j); was = m
			var next: PackedInt64Array = q.rows[i + 1] if i + 1 < q.rows.size() and q.rows[i + 1].size() == 8 else PackedInt64Array([0, 0, 0, 0, 0, 0, 0, 0]); var share := 100.0 * next[3] / px; largest = maxf(largest, share); flashes += 1 if next[3] > px_floor(q) else 0
			_csv.store_line("%s,%s,%s,%d,%d,%d,%.2f,%.3f,%.3f,%.3f,%.3f,%.3f,%.4f,%.1f,%.4f,%.1f,%d" % [preset, v.name.replace(",", ""), w.name.replace(",", ""), k * 100, h, i, ms[i] if i < ms.size() else 0.0, m.x, m.y, m.z, m.dot(LUMINANCE), j, share, next[5] / 16.0, 100.0 * next[4] / px, next[6] / 16.0, bad[i] if h == 0 else 0])
		if worst == null or q.worst > worst.worst: worst = q
	var broke := 0; var broke_in := 0; for n in bad: broke += n; broke_in += 1 if n > 0 else 0
	if worst and worst.worst > px_floor(worst): var im := worst.picture(); if im: im.convert(Image.FORMAT_RGB8); im.save_jpg("%s/biggest flash, %s.jpg" % [dir, _file(preset, v, w)], 0.92)
	for q in watch: q.close()
	var mean := 0.0; for x in ms: mean += x
	mean /= maxf(ms.size(), 1); var old: bool = w.get("old", false)
	# In the way it was drawn before, broken pixels go into the picture; now they are taken out before anything sees them, so that only what is on the screen counts.
	var calm := jump < (JUMP if standing else JUMP_RUN) and (flashes == 0 or not standing) and (broke == 0 or not old); if not old: main.get_viewport().get_texture().get_image().save_jpg("%s/every case/%s.jpg" % [dir, _file(preset, v, w)], 0.9)
	say("%-7s %-26s %-30s %5d %7.3f %8d %9.3f %8d %8d %6.0f   %s" % [preset, v.name, w.name, k * 100, jump, flashes, largest, broke, broke_in, 1000.0 / maxf(mean, 0.01), ("calm" if calm else "FLICKERS") + (", broken pixels taken out" if broke and not old else "")])
	return { "preset": preset, "view": view, "way": way, "size": k, "old": old, "calm": calm, "jump": jump, "flashes": flashes, "largest": largest, "broken": broke, "fps": 1000.0 / maxf(mean, 0.01) }


static func _file(preset: String, v: Dictionary, w: Dictionary) -> String: return "%s, %s, %s%s" % [preset, v.name, w.name, " %d percent" % (w.k * 100) if w.has("k") else ""]
static func px_floor(q: FrameWatcher) -> int: return maxi(int(q.size.x * q.size.y * FLASH / 100.0), SPOTS * 256 - 1)


func _end(all: Array[Dictionary]) -> void:
	var old := all.filter(func(r: Dictionary) -> bool: return r.old); var new := all.filter(func(r: Dictionary) -> bool: return not r.old); var bad_old := old.filter(func(r: Dictionary) -> bool: return not r.calm).size(); var bad_new := new.filter(func(r: Dictionary) -> bool: return not r.calm).size(); say("")
	if old.size(): say("As %s drew it: %d of %d flicker." % [OLD, bad_old, old.size()])
	if new.size(): say("As this version draws it: %s" % ("calm in all %d." % new.size() if bad_new == 0 else "%d of %d STILL FLICKER." % [bad_new, new.size()]))
	var taken: int = new.reduce(func(sum: int, r: Dictionary) -> int: return sum + r.broken, 0); if new.size(): say("Broken pixels that had to be taken out in this version: %s" % ("none." if taken == 0 else "%d. They did not reach the screen, but they should not be there: please send this report." % taken))
	say(""); say("jump: the biggest change of the average red, green or blue of the whole picture from one frame to the next. flashes: frames in which more than %.1f %% of the picture was clearly brighter than in the frame before and in the one after." % FLASH); say("While running, things that rush by count as flashes too; what matters there is the difference between before and now, and the broken pixels."); say("broken pixels: infinitely bright, or no number at all, in the picture that the scaler, the glow and the automatic exposure are given. One is enough to make them flash. 0.15.0 let them through; this version has none, and would take them out.")
	say("FSR 2 mixes every picture out of several older ones and moves the camera by a part of a pixel for each. FXAA, MSAA and FSR 1 look at one frame by itself."); say("Only the way of drawing differs between the lines of one view. Shadows, light, mist, glow, detail and the exposure are those of the preset."); say("\"every frame.csv\" has the numbers of every single frame. The folder \"every case\" has a picture of each way it is drawn now, to compare how sharp they are.")
