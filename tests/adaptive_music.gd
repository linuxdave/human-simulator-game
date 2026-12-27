extends Node
## The adaptive music, tested by playing. No picture and no loudspeaker is needed, and the real save is never touched.
##   Godot --headless --fixed-fps 60 --path . res://tests/adaptive_music.tscn -- --test-save --part sound                  the layers and the mixer, faster than they sound
##   Godot --headless --fixed-fps 60 --path . res://tests/adaptive_music.tscn -- --test-save --part play                   one player: title, areas, ship, helicopter
##   Godot --headless --fixed-fps 60 --path . res://tests/adaptive_music.tscn -- --test-save --part below                  one player: drains, whale, pause, settings, starting over
##   Godot --headless --fixed-fps 60 --path . res://tests/adaptive_music.tscn -- --test-save --part pair                   two players
##   Godot --headless --path . res://tests/adaptive_music.tscn -- --test-save --part hear --scene ship [--out folder]      what really comes out of the engine, in real time: ship, heli, drains, belly or pair. And tour, a minute to listen to
## Two of them at the same time need two different HOME folders, because they share one test save. The last part listens in real time, so nothing else should keep the computer busy meanwhile.

const RATE := 48000
const BEGIN := 902400			# where the song goes round, in samples
const END := 8102400
var main: Main
var h: Human
var failures: Array[String] = []
var checks := 0
# what somebody writes down who looks at the mixer in every picture
var looking := false
var steps := {}					# layer, "cut" or "dip" -> the largest change from one picture to the next
var back := 0					# how often the song went back other than round its loop
var ways: Array[String] = []		# what it was heard through, one after the other
var singer: Array[float] = []	# the singer, picture by picture
var _was := {}
var _at := -1.0
var longest := 0.0				# seconds: the longest time between two pictures while the tape was running


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if not a.has("--test-save"): print("Run with --test-save, so that the real save is left alone."); get_tree().quit(2); return
	var part: String = a[a.find("--part") + 1] if a.has("--part") else "sound"; process_mode = PROCESS_MODE_ALWAYS; Save.state = Save.fresh(); Save.state.settings.mood = "morning"; Save.state.settings.snow = "off"
	match part:
		"sound": await sound()
		"play": await play()
		"below": await below()
		"pair": await pair()
		"hear": await hear(a[a.find("--scene") + 1] if a.has("--scene") else "ship", a[a.find("--out") + 1] if a.has("--out") else "")
		_: check(false, "there is a part called " + part)
	print("ADAPTIVE_MUSIC %s %d/%d %s" % [part + (" " + a[a.find("--scene") + 1] if a.has("--scene") else ""), checks - failures.size(), checks, failures]); if main: main.queue_free(); await ticks(4)
	get_tree().quit(0 if failures.is_empty() else 1)


# ---- helpers ---------------------------------------------------------------------------------------------------------------
func check(v: bool, label: String) -> bool:
	checks += 1; print("PASS " if v else "FAIL ", label); if not v: failures.append(label)
	return v
func ticks(n: int) -> void: for i in n: await get_tree().physics_frame
func secs(s: float) -> void: await ticks(int(s * 120.0))
func real(s: float) -> void: var t := Time.get_ticks_msec(); while Time.get_ticks_msec() - t < s * 1000.0: await get_tree().process_frame
func until(what: Callable, s: float) -> bool:
	for i in int(s * 120.0):
		if what.call(): return true
		await get_tree().physics_frame
	return what.call()
func press_key(k: Key) -> void: for on in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
func theme() -> Dictionary: return Data.music.everywhere[0]
func at(id: String) -> float: return Music.layers[id].at if Music.layers.has(id) else -1.0
func hz() -> float: return exp(Music.cut.at)
func shut() -> bool:			# is the low-pass really in, on the bus itself?
	var m := AudioServer.get_bus_index("Music"); for i in AudioServer.get_bus_effect_count(m): if AudioServer.get_bus_effect(m, i) == Music._low: return AudioServer.is_bus_effect_enabled(m, i)
	return false
func still() -> bool: return Music.cut.way >= 1.0 and Music.dip.way >= 1.0 and Music.layers.values().all(func(s: Music.Fader) -> bool: return s.way >= 1.0)
func sounds(arrangement: float, opera: float, way := "") -> bool: return is_equal_approx(at("rhythm"), 1.0) and is_equal_approx(at("arrangement"), arrangement) and is_equal_approx(at("opera"), opera) and Music.through == way and shut() == (way != "")
func now() -> String: return "rhythm %.2f, arrangement %.2f, opera %.2f, %s" % [at("rhythm"), at("arrangement"), at("opera"), "through the " + Music.through if Music.through else "in the open"]
func seek(s: float) -> void: Music.a.seek(s); _at = -1.0


func world(start := true) -> void:
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); get_tree().root.add_child.call_deferred(main); await get_tree().process_frame
	while not main.ready_to_play: await get_tree().process_frame
	h = main.human; if start: main.play(); await ticks(30); h.puppet = { "move": Vector3.ZERO }; seek(60.0); await until(still, 8.0)


func look(on := true) -> void: looking = on; steps = {}; back = 0; ways = []; singer = []; _was = {}; _at = -1.0
func _process(dt: float) -> void:
	if tape: longest = maxf(longest, dt)
	if looking:
		var is_ := { "cut": Music.cut.at, "dip": Music.dip.at }; for id: String in Music.layers: is_[id] = Music.layers[id].at
		for k: String in is_: if _was.has(k): steps[k] = maxf(steps.get(k, 0.0), absf(is_[k] - _was[k]))
		_was = is_; if ways.is_empty() or ways[-1] != Music.through: ways.append(Music.through)
		singer.append(at("opera")); var p := Music.a.get_playback_position(); if p < _at - 0.001 and not (_at > 168.0 and p < 19.8): back += 1
		_at = p
	if tape: tape.take()


# ---- the layers, and the mixer ---------------------------------------------------------------------------------------------
## Plays a stream without a loudspeaker: from this sample on, so many samples. It takes the engine far less time than it would take to listen.
func played(s: AudioStream, from: int, n: int, rounds := 0) -> PackedVector2Array:
	var p := s.instantiate_playback(); p.start((from + 0.5) / RATE if from > 0 else 0.0); for i in rounds * 150: p.mix_audio(1.0, RATE)
	return p.mix_audio(1.0, n)
## The largest difference. Nothing at all, or silence, is like nothing: a comparison of two silences would always succeed.
func apart(x: PackedVector2Array, y: PackedVector2Array) -> float:
	if x.is_empty() or x.size() != y.size() or loud(y) < 1e-5: return INF
	var w := 0.0; for i in x.size(): w = maxf(w, maxf(absf(x[i].x - y[i].x), absf(x[i].y - y[i].y)))
	return w
func loud(x: PackedVector2Array) -> float:
	var sum := 0.0; for v in x: sum += v.length_squared()
	return sqrt(sum / maxf(x.size(), 1.0))
func db(x: float) -> float: return linear_to_db(maxf(x, 1e-9))
func layer(i: int) -> AudioStreamWAV: return Music.song.get_sync_stream(i)
func levels(r: float, a: float, o: float) -> void: for i in 3: Music.song.set_sync_stream_volume(i, linear_to_db([r, a, o][i]))


func sound() -> void:
	var t := theme(); var names := ["rhythm", "arrangement", "opera"]; var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/music/adaptive/STEM-REPORT.json"))
	check(FileAccess.get_sha256(t.file) == told.source_sha256, "the recording is the one that was supplied"); Music.begin(); check(Music.song != null and Music.a.stream == Music.song and Music.a.playing and Music.starts == 1 and not Music.b.playing, "one player, one start, one stream"); check(Music.song.stream_count == 3, "with three layers in it")
	var whole: AudioStreamWAV = Music.stream(t); var ints := []
	for i in 3:
		var f: String = t.layers[i].file; var s := layer(i); var d := s.data; ints.append(d); check(t.layers[i].id == names[i] and FileAccess.get_sha256(f) == told.stem_metrics[names[i]].sha256, "%s: the file that was supplied" % names[i])
		check(d.size() == END * 4 + 4 and d.slice(0, END * 4) == FileAccess.get_file_as_bytes(f).slice(44), "%s: every sample of it is in the game, as it is" % names[i])
		check(s.format == AudioStreamWAV.FORMAT_16_BITS and s.stereo and s.mix_rate == RATE and s.loop_mode == AudioStreamWAV.LOOP_FORWARD and s.loop_begin == BEGIN and s.loop_end == END, "%s: goes round from 18.8 to 168.8 s by itself" % names[i])
	var m := whole.data; var wrong := 0; for k in 40: for i in 1500: var q := (k * 202000 + i) * 4; for c in [0, 2]: if ints[0].decode_s16(q + c) + ints[1].decode_s16(q + c) + ints[2].decode_s16(q + c) != m.decode_s16(q + c): wrong += 1
	check(wrong == 0, "added up they are the recording, to the last bit (120,000 numbers from all over the song)")

	# through the engine: together they are the recording, alone they are themselves, and nothing runs away from anything in ten minutes
	levels(1.0, 1.0, 1.0); check(apart(played(Music.song, 0, 9600), played(whole, 0, 9600)) < 1e-6, "all three together: the recording, from the first sample on")
	var far := 0.0; for q: int in [860000, 1900000, 3100000, 4700000, 5555555, 6900000, 7700000]: far = maxf(far, apart(played(Music.song, q, 4800), played(whole, q, 4800)))
	check(far < 1e-6, "and in seven other places (off by at most %s)" % String.num_scientific(far))
	for r in 4: var x := played(Music.song, END - 7200, 14400, r); var y := played(whole, END - 7200, 14400, r); var w := apart(x, y); check(w < 1e-6, "round %d: over the jump back to 18.8 s, sample by sample (%.0f s after the start, off by at most %s)" % [r + 1, 150.0 * r, String.num_scientific(w)])
	for i in 3: levels(1.0 if i == 0 else 0.0, 1.0 if i == 1 else 0.0, 1.0 if i == 2 else 0.0); check(apart(played(Music.song, END - 2400, 9600, 3), played(layer(i), END - 2400, 9600, 3)) < 1e-6, "%s alone is only %s, with the others at nothing, 450 seconds on" % [names[i], names[i]])

	# the way from one mix to another, worked out with sixty pictures a second
	Music.play_as(Music.everyday("headland"), 0.0); Music.a.seek(60.0); Music._mix(INF); check(sounds(0.15, 0.0), "at home: " + now())
	var from := 5000000; var pb := Music.song.instantiate_playback(); pb.start((from + 0.5) / RATE); var parts := range(3).map(func(i: int) -> PackedVector2Array: return played(layer(i), from, RATE * 5)); var out := PackedVector2Array(); var curve: Array[float] = []
	Music.play_as(1.0, 1.0); for i in 300: Music._mix(1.0 / 60.0); curve.append(at("opera")); out.append_array(pb.mix_audio(1.0, 800))
	var n := curve.find(1.0) + 1; check(n >= 180 and n <= 300, "the singer comes in within %.1f s" % (n / 60.0)); var jump := 0.0; var falls := 0; for i in range(1, curve.size()): jump = maxf(jump, curve[i] - curve[i - 1]); falls += 1 if curve[i] < curve[i - 1] else 0
	check(falls == 0 and jump < 0.0066, "steadily, and never by more than %.2f %% from one picture to the next" % (jump * 100.0)); var e := 0.0; var sum := 0.0
	for i in out.size(): var k := smoothstep(0.0, 1.0, clampf((i / 800.0 + 0.5) / 240.0, 0.0, 1.0)); var ideal: Vector2 = parts[0][i] + parts[1][i] * lerpf(0.15, 1.0, k) + parts[2][i] * k; var o := (out[i] - ideal).length(); e = maxf(e, o); sum += o * o
	check(out.size() == 240000 and loud(out) > 0.05 and e > 0.0 and db(e) < -50.0 and db(sqrt(sum / out.size())) < -75.0, "against a fade without any steps, what comes out is off by %.0f dB, at worst %.0f dB" % [db(sqrt(sum / out.size())), db(e)])
	Music.play_as(Music.everyday("headland"), 0.0); for i in 90: Music._mix(1.0 / 60.0)
	var mid := at("opera"); Music.play_as(1.0, 1.0); Music._mix(1.0 / 60.0); check(mid > 0.05 and mid < 0.95 and absf(at("opera") - mid) < 0.007, "somebody who changes their mind halfway is taken from there (%.2f, then %.2f)" % [mid, at("opera")])
	for i in 300: Music._mix(1.0 / 60.0)
	Music.play_as(0.15, 0.0, "belly"); Music._mix(1.0 / 60.0); var wide := shut() and is_equal_approx(hz(), Music._open()); for i in 5: Music._mix(1.0 / 60.0)
	check(wide and is_equal_approx(hz(), Music._open()), "the low-pass is put in wide open, and stays so for a tenth of a second"); for i in 54: Music._mix(1.0 / 60.0)
	mid = at("opera"); var was := hz(); Music._process(3.0); check(mid - at("opera") < 0.02 and was / hz() < 1.06, "after three seconds without a picture there is no jump (%.3f, then %.3f; %.0f Hz, then %.0f Hz)" % [mid, at("opera"), was, hz()])
	for i in 300: Music._mix(1.0 / 60.0)
	check(sounds(0.15, 0.0, "belly") and absf(hz() - 450.0) < 0.5 and Music.dip.at == -5.0, "inside the whale: up to %.0f Hz, %.0f dB, %s" % [hz(), Music.dip.at, now()]); Music.play_as(0.15, 0.0, "drains"); var last := Music.cut.at; var most := 0.0
	for i in 300: Music._mix(1.0 / 60.0); most = maxf(most, absf(Music.cut.at - last)); last = Music.cut.at
	check(most < 0.02 and absf(hz() - 650.0) < 0.5, "from one kind of below to another without a jump"); Music.play_as(0.15, 0.0); for i in 300: Music._mix(1.0 / 60.0)
	check(not shut() and Music._soft.volume_db == 0.0 and absf(hz() / AudioServer.get_mix_rate() - Music.OPEN) < 0.001, "in the open again: the low-pass is taken out, and nothing is quieter")

	# where the guitar and the bass rest
	for q: Array in [[5.0, 1.0, 1.0, "the opening, once, is as it was recorded: the singer alone"], [17.5, 0.15, 0.0, "when the band comes in, she goes"], [100.0, 0.15, 0.0, "in the middle"], [146.0, 1.0, 0.0, "where guitar and bass rest, the others play on"], [160.0, 0.15, 0.0, "and leave off again"]]:
		Music.a.seek(q[0]); Music._mix(INF); check(is_equal_approx(at("arrangement"), q[1]) and is_equal_approx(at("opera"), q[2]) and at("rhythm") == 1.0, "at %.0f s: %s (%s)" % [q[0], q[3], now()])
	MuseCityAdapter.register_data(); var ids: Array = Data.areas.map(func(x: Dictionary) -> String: return x.id); var odd: Array = Data.music.mix.areas.keys().filter(func(id: String) -> bool: return not ids.has(id)); check(odd.is_empty(), "every area in the list exists %s" % str(odd))
	check(Data.music.mix.areas.values().all(func(x: float) -> bool: return x > 0.0 and x <= 0.6), "on foot the arrangement only ever helps out"); var sfx := AudioServer.get_bus_index("SFX"); check(AudioServer.get_bus_effect_count(sfx) == 0 and AudioServer.get_bus_effect_count(0) == 0 and AudioServer.get_bus_effect_count(AudioServer.get_bus_index("Music")) == 2, "only the music goes through the low-pass, not the sounds and not everything")

	# without the layers
	var layers: Array = t.layers.duplicate(true); var short := AudioStreamWAV.new(); short.format = AudioStreamWAV.FORMAT_16_BITS; short.stereo = true; short.mix_rate = RATE; var few := PackedByteArray(); few.resize(4 * RATE); short.data = few; Music._ready_made["res://short.wav"] = short
	for q: Array in [["one is missing", "res://assets/music/adaptive/nobody.wav"], ["one does not fit", "res://short.wav"], ["none are listed", ""]]:
		Music.a.stop(); Music._apart.clear(); Music.now = {}; Music._heard.clear(); t.layers = layers.duplicate(true)
		if q[1] == "": t.erase("layers")
		else: t.layers[2].file = q[1]
		Music.begin(); check(Music.song == null and Music.a.stream == whole and Music.a.playing and Music.a.volume_db == 0.0, "%s: the recording plays in one piece" % q[0])
	Music.play_as(1.0, 1.0, "drains"); for i in 300: Music._mix(1.0 / 60.0)
	check(shut() and absf(hz() - 650.0) < 0.5, "and even so it can be heard from below"); Music.play_as(0.15, 0.0); for i in 300: Music._mix(1.0 / 60.0)
	check(not shut(), "and from above"); t.layers = layers; Music._ready_made.erase("res://short.wav"); Music.a.stop(); Music._apart.clear(); Music.now = {}; Music.begin(); check(Music.song != null and Music.a.stream == Music.song, "with all of them there it comes in layers again")


# ---- one player ------------------------------------------------------------------------------------------------------------
var it: AudioStreamPlayer		# the one that plays, and what: neither ever changes
var tune: AudioStream
func same() -> bool: return Music.a == it and it.stream == tune and it.playing and it.volume_db == 0.0 and not Music.b.playing and Music.starts == 1
## Nothing began again, nothing went back, and nothing changed by more than a sixtieth of the way there.
func smooth(label: String) -> void: check(same() and back == 0 and steps.get("rhythm", 0.0) == 0.0 and steps.get("opera", 0.0) < 0.0066 and steps.get("arrangement", 0.0) < 0.0066 and steps.cut < 0.026 and steps.dip < 0.04, "%s: one song, never interrupted, without a jump (largest steps %s)" % [label, str(steps)])
func begin_look() -> void: seek(60.0); look()
func stand(who: Human, p: Vector3) -> void: who.put(p, 0.0); who.puppet = { "move": Vector3.ZERO }; await ticks(20)
## A place in the middle of an area.
func spot(id: String) -> Vector3:
	for a: Dictionary in Data.areas: if a.id == id:
		var q: Array = a.at; var c := Vector2.ZERO
		match a.shape:
			"circle": c = Vector2(q[0], q[1])
			"box": c = Vector2(q[0] + q[2], q[1] + q[3]) * 0.5
			"poly": for v: Array in q: c += Vector2(v[0], v[1]) / q.size()
		for i in 400: var o := c + Vector2.from_angle(i * 2.4) * sqrt(i) * 2.0; var p := Vector3(o.x, main._floor(o.x, o.y).y + 0.05, o.y); if main.area_at(p).get("id", "") == id: return p
	return Vector3.ZERO
## Seconds until something is so.
func until_so(what: Callable, most: float) -> float:
	var n := 0; while n < most * 120.0 and not what.call(): await get_tree().physics_frame; n += 1
	return n / 120.0
func full() -> bool: return sounds(1.0, 1.0)
func use(who: Human, what: Node) -> bool:
	main._find_use(); var ok: bool = main._usable.get(who.player) == what; if ok: main.use(who)
	return ok


func play() -> void:
	await world(false); it = Music.a; tune = it.stream; check(not main.playing and Music.starts == 1 and it.playing and tune == Music.song, "title: the song has begun, once, in its layers"); check(sounds(1.0, 1.0) and it.get_playback_position() < 17.0, "title: the opening is as it was recorded (%.1f s in)" % it.get_playback_position())
	look(); seek(17.2); await secs(2.0); check(at("opera") > 0.1 and at("opera") < 0.9, "title: then the singer withdraws (%.2f)" % at("opera")); await secs(2.4); check(sounds(0.15, 0.0), "title: guitar and bass, " + now())
	main.play(); await ticks(30); h.puppet = { "move": Vector3.ZERO }; await secs(5.0); check(main.area_at(h.global_position).get("id", "") == "headland" and sounds(0.15, 0.0), "at home: " + now()); smooth("from the title into the game")

	begin_look(); var heard := []
	for id: String in ["cafe", "old_town", "hills", "sweltering", "farmyard", "headland"]: await stand(h, spot(id)); await secs(7.2); heard.append("%s %.2f" % [id, at("arrangement")]); check(is_equal_approx(at("arrangement"), Music.everyday(id)) and at("opera") == 0.0 and not shut(), "%s: %s" % [id, now()])
	smooth("areas on foot (%s)" % ", ".join(heard)); begin_look(); var here := spot("headland"); var there := spot("cafe"); var before := Music._asked.duplicate()
	for i in 14: h.put([there, here][i % 2], 0.0); await secs(0.9)
	check(Music._asked == before and steps.arrangement == 0.0, "to and fro across a border for twelve seconds: nothing stirs"); await secs(3.0)

	await ship(); await deck(); await flight()


func below() -> void: await world(); it = Music.a; tune = it.stream; await drains(); await whale(); await rest_()


func ship() -> void:
	begin_look(); var s := main.ship; await stand(h, s.gangway(0)); await secs(7.0); check(at("opera") == 0.0 and not main.conductor.seen(h).ride, "on the pier beside the ship nobody sings yet"); check(use(h, s) and h.ship == s, "goes aboard the way players do"); var t := await until_so(full, 9.0)
	check(t > 3.0 and t < 5.6 and h.state == Human.HELM, "the band and the singer are all there %.1f s later: %s" % [t, now()]); check(singer.all(func(x: float) -> bool: return x >= 0.0) and singer.reduce(func(q: Array, x: float) -> Array: return [q[0] and x >= q[1], x], [true, 0.0])[0], "she only ever gets louder on the way")
	h.puppet = { "move": s.way(), "run": 1 }; await secs(6.0); check(s.state == Ship.SAIL and full(), "under way (%.0f m out)" % s.at.distance_to(s._spot(0))); h.puppet = { "move": Vector3.ZERO }; smooth("aboard")
	begin_look(); s.state = Ship.SAIL; s.at = Vector2(330, -60); s.speed = 0.0; await secs(0.5); h.puppet = { "move": Vector3.ZERO, "use": 2 }; await ticks(6); h.puppet = { "move": Vector3.ZERO }; check(h.ship == null and h.aboard == s, "lets go of the wheel at sea"); await secs(5.0); check(full(), "and still hears everything on deck")


func deck() -> void:
	var s := main.ship; h.puppet["jump"] = 2; await ticks(2); h.puppet["jump"] = 0; var up := false; for i in 90: await ticks(1); up = up or not h.is_on_floor()
	check(up and full(), "a jump on deck changes nothing"); h.put(s.global_position + Vector3(5, 1, 0).rotated(Vector3.UP, s.yaw), 0.0); h.puppet = { "move": Vector3.ZERO }; await secs(1.2); check(h.aboard == null and not main.conductor.seen(h).ride and full(), "overboard"); var back_in := s.can_use(h); if back_in: s.use(h)
	await secs(3.0); check(back_in and full() and steps.opera == 0.0, "back within two seconds: she has not even drawn breath"); s._leave_helm(false); await secs(0.3); smooth("on deck, in the water and back")
	var b: Beast; for q: Beast in main.farm.beasts: if q.title == "Hilda": b = q
	begin_look(); b.pen = []; b._go(Beast.GRAZE, 60.0); b.global_position = s.global_transform * Vector3(0.0, 2.2, 0.0); b.linear_velocity = Vector3.ZERO; await secs(1.5); h.put(b.global_position + Vector3.UP * 1.6, 0.0); b.use(h); await secs(4.0); check(h.mount == b and h.aboard == null and main.conductor.seen(h).ride and full(), "riding a cow on deck is being aboard as well"); b.throw_off()
	await secs(0.5); await stand(h, s.gangway(0)); await secs(1.0); check(full(), "one second ashore: not a farewell yet"); var t := await until_so(func() -> bool: return at("opera") == 0.0, 9.0); check(t > 3.0 and t < 6.0 and not shut(), "then the singer withdraws in %.1f s: %s" % [t, now()]); smooth("ashore")
	begin_look(); await stand(h, main.whale.berth_for(1)); h.aboard = main.whale; await secs(3.0); check(h.aboard == main.whale and at("opera") == 0.0, "Mildred is a deck, but not a ship"); s.at = s._spot(0); s.yaw = s._turn(0); s.speed = 0.0; s.berth = 0; s.state = Ship.MOORED


func flight() -> void:
	begin_look(); var c: MuseHelicopter = main.muse_city.helis[0]; await stand(h, c.global_position + Vector3(2.3, 0.5, 0)); await secs(0.5); check(use(h, c) and h.helicopter == c and h.state == Human.HELICOPTER, "climbs into a helicopter"); var t := await until_so(full, 9.0); check(t > 3.0 and t < 5.6, "everything is there after %.1f s, still on the ground" % t)
	var y := c.global_position.y; h.puppet = { "move": Vector3(0, 0, 1), "jump": 1 }; await secs(6.0); check(c.global_position.y > y + 8.0 and full(), "and in the air, %.0f m up" % (c.global_position.y - y)); h.puppet = { "move": Vector3.ZERO, "flop": 1 }; await until(func() -> bool: return c.phase == MuseHelicopter.Phase.PARKED, 20.0); h.puppet = { "move": Vector3.ZERO }
	if h.helicopter: c.release_actor(h)
	await secs(1.0); check(h.helicopter == null and full(), "out for a second"); await secs(6.0); check(at("opera") == 0.0 and not shut(), "and for good: " + now()); smooth("flying")


func drains() -> void:
	await stand(h, spot("old_town")); await secs(8.0); begin_look(); var was := at("arrangement"); await main.drains.enter(h); check(main.drains.holds(h.global_position), "down the manhole"); var t := await until_so(func() -> bool: return sounds(was, 0.0, "drains") and still(), 9.0)
	check(t > 3.0 and t < 5.6 and absf(hz() - 650.0) < 0.5 and Music.dip.at == -4.0 and Music._low.cutoff_hz < 651.0 and Music._soft.volume_db == -4.0, "as if from above after %.1f s: up to %.0f Hz, %.0f dB, %s" % [t, hz(), Music.dip.at, now()]); smooth("into the drains")
	begin_look(); main.drains.slide_too(h); await secs(1.0); check(h.state == Human.SLIDE and Music.through == "drains" and still(), "and in the pipe"); await until(func() -> bool: return h.state != Human.SLIDE and not main.drains.inside, 60.0); await secs(6.0); check(sounds(at("arrangement"), 0.0) and ways == ["drains", ""] and not shut(), "washed out: %s" % now()); smooth("out of the drains")


func whale() -> void:
	await stand(h, spot("headland")); await secs(8.0); begin_look(); var d := main.deep; var q: Hunt = d.hunt(h); q.drop_in(); await until(func() -> bool: return h.state == Human.SWIM, 6.0); check(d.inside(h) and not main.drains.holds(h.global_position), "inside the whale"); await secs(5.0); check(sounds(0.15, 0.0, "belly") and absf(hz() - 450.0) < 0.5 and Music.dip.at == -5.0, "from further away still: up to %.0f Hz, %.0f dB" % [hz(), Music.dip.at])
	h.put(d.belly.wreck.berth_for(1) + Vector3.UP * 0.3, 0.0); await secs(3.0); check(d.inside(h) and at("opera") == 0.0 and not main.conductor.seen(h).ride, "the wreck in there is no ship that sails (aboard: %s)" % str(h.aboard)); q.spit(); await until(func() -> bool: return not d.away(h) and h.state != Human.PREY, 20.0); await secs(5.0)
	check(sounds(at("arrangement"), 0.0) and ways == ["", "belly", ""], "spat out: " + now()); smooth("in the whale and out")
	begin_look(); var way := Vector2(0.985, -0.17); var o := Vector2(40, 10) + way * 184.0; h.put(Vector3(o.x, main.world.terrain.sea - 1.0, o.y), PI / 2.0); h.state = Human.SWIM; h.puppet = { "move": Vector3.ZERO }; q._cooldown = 0.0; q._swallowed = 0; q._needs_shore = false; Save.state.settings.deep = "awake"
	check(await until(func() -> bool: return q.inside(), 60.0), "swallowed for real, out where the bay gets deep"); check(Music.through == "", "until then it was in the open"); await secs(6.0); check(sounds(at("arrangement"), 0.0, "belly") and ways == ["", "belly"], "and then: " + now()); smooth("swallowed"); q.quit(); await secs(6.0); check(not shut() and Music.through == "", "called home")
	begin_look(); await stand(h, spot("headland")); await secs(8.0); before_giant()


## Something very large has picked the Human up and carries it across three areas.
func before_giant() -> void:
	var c := main.conductor; var was := Music._asked.duplicate(); h.state = Human.PREY; var from := h.global_position; for p: String in ["cafe", "old_town", "sweltering"]: h.global_position = spot(p); for i in 40: c.look(0.1)
	check(Music._asked == was and Music.through == "", "being carried about is not a journey"); h.state = Human.WALK; h.put(from, 0.0); c.look(0.1)


func rest_() -> void:
	# the pause menu, in the middle of a fade
	begin_look(); await stand(h, main.ship.gangway(0)); await secs(4.0); main.ship.use(h); await secs(2.5); var mid := at("opera"); main.ui.pause(); var p := it.get_playback_position(); await real(0.6); check(get_tree().paused and mid > 0.05 and mid < 0.95 and it.playing and it.get_playback_position() > p + 0.3, "it plays on behind the pause menu"); for i in 300: await get_tree().process_frame
	check(full(), "and what had begun comes to its end there (%.2f, then %.2f)" % [mid, at("opera")]); main.ui.close(); await secs(0.5); smooth("a rest")

	# loudness and M: these belong to the player, and the fades leave them alone
	var bus := AudioServer.get_bus_index("Music"); var s: Dictionary = Save.state.settings; var keys: Array = Save.fresh().settings.keys(); var old: float = s.music; begin_look(); await main.drains.enter(h); await secs(2.0); check(not still(), "in the middle of a change")
	for v: float in [0.0, 0.35, 1.0]: s.music = v; Bus.settings_changed.emit(); await secs(0.4); check(is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(maxf(v, 0.0001))), "the music is at %.0f %%" % (v * 100.0))
	press_key(KEY_M); await ticks(4); check(s.mute and AudioServer.is_bus_mute(bus) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "M: quiet"); await secs(5.0); check(s.mute and AudioServer.is_bus_mute(bus) and Music.through == "drains" and still() and it.playing, "it stays quiet, and is ready underneath"); press_key(KEY_M); await ticks(4); check(not s.mute and not AudioServer.is_bus_mute(bus) and is_equal_approx(AudioServer.get_bus_volume_db(bus), 0.0), "M again: there it is, as loud as before")
	s.music = 0.35; s.mute = true; Bus.settings_changed.emit(); Save.store(); var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Save.path())); check(is_equal_approx(kept.settings.music, 0.35) and kept.settings.mute == true and kept.settings.keys().all(func(k: String) -> bool: return keys.has(k)) and kept.settings.size() == keys.size(), "both are remembered, and nothing new is in the save"); s.music = old; s.mute = false; Bus.settings_changed.emit(); smooth("settings")

	# everything from the beginning, from down there
	begin_look(); check(Music.through == "drains" and shut(), "still below"); var gone := main.get_instance_id(); main.start_over(); await ticks(10); check(not is_instance_id_valid(gone), "that world is gone"); main = get_tree().root.get_node("Main"); check(Music.through == "", "on the way to the first day it is in the open")
	while not main.ready_to_play: await get_tree().process_frame
	await secs(5.0); check(not main.playing and sounds(0.15, 0.0) and main.conductor.minds.is_empty(), "title again: " + now()); h = main.human; main.play(); await secs(6.0); check(sounds(0.15, 0.0) and main.conductor.minds.size() == 1, "first day again: " + now()); smooth("starting all over")


# ---- two players: one song for both ----------------------------------------------------------------------------------------
var g: Human
func home_mix() -> bool: return at("opera") == 0.0 and Music.through == "" and not shut() and still()
func pair() -> void:
	await world(); it = Music.a; tune = it.stream; var s := main.ship; var d := main.deep; await stand(h, s.gangway(0) + Vector3(0, 0, 0)); await secs(7.0); begin_look(); main.duo.start(); g = main.duo.guest; g.puppet = { "move": Vector3.ZERO }; await secs(5.0); check(main.conductor.minds.size() == 2 and home_mix(), "somebody joins in: " + now())
	check(use(g, s) and g.ship == s and h.ship == null, "the second one goes aboard, the first one stays ashore"); var t := await until_so(full, 9.0); check(t > 3.0 and t < 5.6, "one of them is aboard, so the singer comes (%.1f s)" % t); await stand(h, h.global_position + Vector3(6, 0.3, 0)); await secs(4.0); check(full(), "whatever the other one does on foot"); smooth("one aboard")

	begin_look(); d.hunt(h).drop_in(); await until(func() -> bool: return h.state == Human.SWIM, 6.0); await secs(6.0); check(d.inside(h) and g.state == Human.HELM and full() and ways == [""], "the first one is in the whale, the second one at the wheel: everything, in the open"); s._leave_helm(true); await until(func() -> bool: return g.ship == null, 4.0); await secs(7.0)
	check(d.inside(h) and home_mix(), "the second one ashore: the song for the one up here, in the open (%s)" % now()); d.hunt(g).drop_in(); await until(func() -> bool: return g.state == Human.SWIM, 6.0); await secs(5.5); check(d.inside(g) and Music.through == "belly" and shut() and absf(hz() - 450.0) < 0.5, "both in the whale: now it comes from above (%s, %.0f Hz)" % [now(), hz()])
	d.hunt(h).quit(); await secs(6.0); check(not d.away(h) and d.inside(g) and home_mix(), "the first one is out: in the open"); smooth("one after the other in and out of the whale (%s)" % " > ".join(ways.map(func(w: String) -> String: return w if w else "open")))

	begin_look(); await stand(h, spot("old_town")); await main.drains.enter(h); await secs(6.0); check(main.drains.holds(h.global_position) and d.inside(g) and Music.through == "drains" and absf(hz() - 650.0) < 0.5, "one in the drains, one in the whale: as the one hears it who is nearer (%s, %.0f Hz)" % [now(), hz()]); main.duo.stop(); await secs(5.0); check(main.conductor.minds.size() == 1 and Music.through == "drains", "the second one leaves, and nothing changes for the first")
	main.duo.start(); g = main.duo.guest; g.puppet = { "move": Vector3.ZERO }; await secs(3.0); check(main.drains.holds(g.global_position) and Music.through == "drains" and still(), "and comes back beside the first one, down there"); check(ways == ["", "drains"], "without a flicker"); await main.drains.leave(main.drains._beside(), PI, Vector3.UP * 3.0); await secs(6.0); check(home_mix(), "both climb out: " + now()); smooth("both below and up again")

	begin_look(); d.hunt(h).drop_in(); d.hunt(g).drop_in(); await until(func() -> bool: return h.state == Human.SWIM and g.state == Human.SWIM, 6.0); await secs(5.0); check(Music.through == "belly", "both in the whale"); d.hunt(g).quit(); await stand(g, spot("old_town")); await secs(5.0); check(home_mix(), "one of them out"); g.puppet = {}; await main.drains.enter(g); await secs(5.0); check(Music.through == "drains" and still(), "that one goes down the drain: " + now()); main.duo.stop(); await secs(5.0); check(Music.through == "belly" and absf(hz() - 450.0) < 0.5, "and stops playing: now only the whale counts (%.0f Hz)" % hz()); d.hunt(h).quit(); await secs(5.0); check(home_mix(), "out"); smooth("from one kind of below to another")

	# in and out of two helicopters, one after the other
	begin_look(); var c: Array = main.muse_city.helis; await stand(h, c[0].global_position + Vector3(2.3, 0.5, 0)); await secs(0.5); main.duo.start(); g = main.duo.guest; g.puppet = { "move": Vector3.ZERO }; await stand(g, c[0].global_position + Vector3(-2.3, 0.5, 0)); await secs(4.0); check(use(h, c[0]) and h.helicopter == c[0], "the first one flies"); await secs(5.0); check(full(), "both hear it"); var low := 1.0
	check(use(g, c[0]) and g.helicopter == c[0], "the second one sits beside"); await secs(1.0); c[0].release_actor(h); for i in 600: await get_tree().physics_frame; low = minf(low, at("opera"))
	check(h.helicopter == null and g.helicopter == c[0] and low == 1.0 and full(), "the first one gets out, the second one is still in: not a breath in between"); c[0].release_actor(g); await secs(8.0); check(home_mix(), "both out: " + now()); smooth("two in one helicopter")
	main.duo.stop(); await secs(0.5); check(main.conductor.minds.size() == 1 and same(), "alone again")


# ---- what comes out ----------------------------------------------------------------------------------------------------------
## Listens on the music bus in two places: before the low-pass, and behind everything. Loudness and M come after that, and would only be in the way. The loudspeaker stays quiet.
class Tape:
	var ears: Array[AudioEffectCapture] = [AudioEffectCapture.new(), AudioEffectCapture.new()]
	var got: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
	var marks := []
	func _init() -> void: var m := AudioServer.get_bus_index("Music"); for i in 2: ears[i].buffer_length = 3.0; AudioServer.add_bus_effect(m, ears[i], 0 if i == 0 else -1)
	func begin() -> void: AudioServer.lock(); for e in ears: e.clear_buffer(); AudioServer.unlock(); got = [PackedVector2Array(), PackedVector2Array()]; marks = []
	func take() -> void: var n := mini(ears[0].get_frames_available(), ears[1].get_frames_available()); if n > 0: for i in 2: got[i].append_array(ears[i].get_buffer(n))
	func mark(what: String) -> void: take(); marks.append([got[0].size(), what])
	func when(what: String) -> int:
		for m: Array in marks: if m[1] == what: return m[0]
		return -1
	func end() -> void: take(); var m := AudioServer.get_bus_index("Music"); for e in ears: for i in range(AudioServer.get_bus_effect_count(m) - 1, -1, -1): if AudioServer.get_bus_effect(m, i) == e: AudioServer.remove_bus_effect(m, i)
var tape: Tape
const BIT := 512				# the engine works in portions of this many samples
var refs: Array[PackedVector2Array] = []		# the three layers, each alone, from the first sample on the tape
var whole: PackedVector2Array	# and the recording
var gains: Array[PackedFloat32Array] = []	# per portion, how much of each layer there is on the tape
var misfit := PackedFloat32Array()	# and what is left when they are taken away
var power: Array[PackedFloat32Array] = []	# how loud each layer is there by itself. Where it is silent, nobody can say how far it is turned up
const EXACT := 0.000002			# a portion that leaves no more than this was played at one loudness from beginning to end, and its numbers are exact. In the others a step falls into the middle: there only what is left counts


func hear(scene: String, out: String) -> void:
	Engine.max_fps = 60; AudioServer.set_bus_mute(0, true); await world(); it = Music.a; tune = it.stream; print("mixing at %d Hz, driver %s, in real time" % [AudioServer.get_mix_rate(), AudioServer.get_driver_name()])
	if not check(int(AudioServer.get_mix_rate()) == RATE, "the engine mixes at the rate of the song"): return
	match scene:
		"ship": await hear_ship()
		"heli": await hear_heli()
		"drains": await hear_below("drains")
		"belly": await hear_below("belly")
		"pair": await hear_pair()
		"tour": await hear_tour()
	if out != "" and tape_: var f := out.path_join("adaptive_%s.wav" % scene); keep(tape_.got[1], f); print("kept as ", f, ": ", ", ".join(tape_.marks.map(func(m: Array) -> String: return "%.1f s %s" % [m[0] / float(RATE), m[1]])))


func rolling(from: float) -> void: seek(from); tape = Tape.new(); await secs(0.3); tape.begin(); longest = 0.0; _at = -1.0; begin_at = it.get_playback_position()
var begin_at := 0.0
## Stops the tape, and finds out to the sample where in the song it began. From there on the layers are played once more, each alone, for comparison.
func cut_tape(a: float, o: float) -> bool:
	var t := tape; t.end(); tape = null; var x := t.got[0]; var lost := t.ears[0].get_discarded_frames() + t.ears[1].get_discarded_frames(); check(lost == 0 and x.size() == t.got[1].size() and x.size() > RATE * 8 and loud(x) > 0.02, "%.1f s on tape, nothing lost (longest time between two pictures: %.0f ms)" % [x.size() / float(RATE), longest * 1000.0])
	var from := maxi(int(begin_at * RATE) - 24000, BEGIN if begin_at > 18.8 else 0); var near := range(3).map(func(i: int) -> PackedVector2Array: return played(layer(i), from, 60000)); var found := -1
	for d in 48000:
		var fits := true
		for k: int in [0, 700, 1500, 2300, 3100, 4000, 5100, 6300, 7700, 9000]:
			if (x[k] - near[0][d + k] - near[1][d + k] * a - near[2][d + k] * o).length() > 0.00003: fits = false; break
		if fits: found = d; break
	tape_ = t; if not check(found >= 0, "and it is clear to the sample where in the song it began (%d)" % (from + found)): return false
	refs.clear(); for i in 3: refs.append(played(layer(i), from, found + x.size()).slice(found))
	whole = played(Music.stream(theme()), from, found + x.size()).slice(found); weigh(x); return true
var tape_: Tape


## How much of each layer there is in every portion: whatever fits best, and what is left over at worst.
func weigh(x: PackedVector2Array) -> void:
	gains = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]; power = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]; misfit = PackedFloat32Array(); var r := refs[0]; var a := refs[1]; var o := refs[2]
	for b in x.size() / BIT:
		var rr := 0.0; var ra := 0.0; var ro := 0.0; var aa := 0.0; var ao := 0.0; var oo := 0.0; var xr := 0.0; var xa := 0.0; var xo := 0.0
		for i in range(b * BIT, (b + 1) * BIT, 3): var p := r[i]; var q := a[i]; var u := o[i]; var v := x[i]; rr += p.dot(p); ra += p.dot(q); ro += p.dot(u); aa += q.dot(q); ao += q.dot(u); oo += u.dot(u); xr += v.dot(p); xa += v.dot(q); xo += v.dot(u)
		var g_ := solve(rr, ra, ro, aa, ao, oo, xr, xa, xo); var w := 0.0
		for i in range(b * BIT, (b + 1) * BIT, 7): w = maxf(w, (x[i] - r[i] * g_[0] - a[i] * g_[1] - o[i] * g_[2]).length())
		for i in 3: gains[i].append(g_[i]); power[i].append(sqrt([rr, aa, oo][i] / (BIT / 3.0)))
		misfit.append(w)
## Three equations, worked out in full precision.
func solve(rr: float, ra: float, ro: float, aa: float, ao: float, oo: float, xr: float, xa: float, xo: float) -> PackedFloat64Array:
	var e := aa * oo - ao * ao; var f := ao * ro - ra * oo; var k := ra * ao - aa * ro; var d := rr * e + ra * f + ro * k; if absf(d) < 1e-30: return PackedFloat64Array([1.0, 0.0, 0.0])
	return PackedFloat64Array([(xr * e + xa * f + xo * k) / d, (xr * f + xa * (rr * oo - ro * ro) + xo * (ra * ro - rr * ao)) / d, (xr * k + xa * (ra * ro - rr * ao) + xo * (rr * aa - ra * ra)) / d])
func plain(i: int, b: int) -> bool: return misfit[b] < EXACT and power[i][b] > 0.001
func among(i: int, from: int, to: int) -> Vector2:		# least and most of a layer between two places on the tape
	var v := Vector2(INF, -INF); for b in range(ceili(from / float(BIT)), to / BIT): if plain(i, b): v = Vector2(minf(v.x, gains[i][b]), maxf(v.y, gains[i][b]))
	return v
func as_is(i: int, from: int, to: int, x: float) -> bool: var v := among(i, from, to); return absf(v.x - x) < 0.004 and absf(v.y - x) < 0.004
func worst(from: int, to: int) -> float:
	var w := 0.0; for b in range(ceili(from / float(BIT)), to / BIT): w = maxf(w, misfit[b])
	return w
func most(x: PackedVector2Array) -> float:
	var w := 0.0; for v in x: w = maxf(w, maxf(absf(v.x), absf(v.y)))
	return w
## From where a layer begins to move until it has arrived, in seconds of tape; and whether it ever turned round on the way.
func way(i: int, from: int, to: int, a: float, z: float) -> Array:
	var b0 := -1; var b1 := -1; var last := a; var wrong := 0.0; var step := 0.0
	for b in range(from / BIT, to / BIT):
		if not plain(i, b): continue
		var k := inverse_lerp(a, z, gains[i][b]); if b0 < 0 and k > 0.005: b0 = b
		if b1 < 0 and k > 0.995: b1 = b
		var l := inverse_lerp(a, z, last); if b0 >= 0 and b1 < 0: wrong = maxf(wrong, l - k); step = maxf(step, k - l)
		last = gains[i][b]
	return [(b1 - b0) * BIT / float(RATE) if b0 >= 0 and b1 >= 0 else -1.0, wrong, step]
## The layers, with so much of the arrangement and so much of the singer.
func mixed(a: float, o: float, from: int, to: int) -> PackedVector2Array:
	var m := PackedVector2Array(); m.resize(to - from); for i in to - from: m[i] = refs[0][from + i] + refs[1][from + i] * a + refs[2][from + i] * o
	return m
func S(s: float) -> int: return int(s * RATE)


## The places on the tape where there is something else than the layers, and nothing is being turned up or down that could explain it.
func foreign() -> Array:
	var odd := []
	for b in misfit.size():
		if misfit[b] < EXACT: continue
		var moves := false
		for i: int in [1, 2]:
			var p := b - 1; while p >= 0 and not plain(i, p): p -= 1
			var n := b + 1; while n < misfit.size() and not plain(i, n): n += 1
			if p >= 0 and n < misfit.size() and absf(gains[i][n] - gains[i][p]) > 0.00001: moves = true
		if not moves: odd.append(snappedf(b * BIT / float(RATE), 0.01))
	return odd
## What is always so, whatever happens: guitar and bass as they are, no foreign sound, never louder than the recording may be, and nothing between the layers and the loudspeaker unless it is meant to be there.
func always(open: Array) -> void:
	var x := tape_.got[0]; var y := tape_.got[1]; var odd := foreign(); check(odd.is_empty(), "wherever nobody is being turned up or down, it is these three layers and nothing else, to the last bit (%d of %d portions, %s)" % [Array(misfit).filter(func(v: float) -> bool: return v < EXACT).size(), misfit.size(), "none other" if odd.is_empty() else "but not at %s s" % str(odd.slice(0, 5))])
	check(as_is(0, 0, x.size(), 1.0), "guitar and bass are at their own loudness all the time (%s)" % str(among(0, 0, x.size()))); check(worst(0, x.size()) < 0.006, "apart from the three layers there is nothing in it: no click, no gap, no drift (at worst %.0f dB)" % db(worst(0, x.size())))
	check(most(y) <= 0.6835, "never above the peak of the recording (%.2f dB)" % db(most(y))); for q: Array in open: check(x.slice(q[0], q[1]) == y.slice(q[0], q[1]), "in the open nothing is changed on the way out, not one bit (%.1f to %.1f s)" % [q[0] / float(RATE), q[1] / float(RATE)])


func hear_ship() -> void:
	var s := main.ship; await stand(h, s.gangway(0)); await secs(7.0); var e := Music.everyday("headland") if main.conductor.minds[h].area == "headland" else Music.everyday(main.conductor.minds[h].area); await rolling(158.4); await secs(2.0); tape.mark("goes aboard"); s.use(h); await secs(12.0); tape.mark("goes ashore"); s._leave_helm(true); await secs(9.0)
	var on := tape.when("goes aboard"); var off := tape.when("goes ashore"); if not cut_tape(e, 0.0): return
	var x_ := tape_.got[0]; var n := x_.size(); check(as_is(1, 0, on, e) and as_is(2, 0, on, 0.0), "on the pier: %.2f of the arrangement, and no singer" % e); var up := way(2, on, off, 0.0, 1.0); var with := way(1, on, off, e, 1.0); check(up[0] > 2.8 and up[0] < 5.0 and up[1] < 0.004, "the singer comes in over %.1f s, and only ever gets louder" % up[0]); check(with[0] > 2.8 and with[0] < 5.0, "and the arrangement with her, over %.1f s" % with[0])
	check(up[2] < 0.05, "in small steps (at most %.1f %%, in portions as large as this driver takes)" % (up[2] * 100.0)); var a := S(1.0) + off - S(5.0); check(apart(tape_.got[1].slice(a, off), whole.slice(a, off)) < 1e-6, "aboard, what comes out is the recording itself, sample by sample")
	var jump := int(round((168.8 - begin_at) * RATE)); check(jump > on + S(5.0) and jump < off - S(1.0) and apart(tape_.got[1].slice(jump - 9600, jump + 9600), whole.slice(jump - 9600, jump + 9600)) < 1e-6, "also where it goes round, %.1f s into the tape" % (jump / float(RATE))); var down := way(2, off, n, 1.0, 0.0); check(down[0] > 2.8 and down[0] < 5.0 and down[1] < 0.004, "ashore she goes over %.1f s" % down[0]); check(apart(x_.slice(n - S(0.5)), mixed(e, 0.0, n - S(0.5), n)) < 1e-6, "and is gone: what is left is the song for on foot, sample by sample"); always([[0, n]])
	check(Music.starts == 1, "one start, from the title on")


func hear_heli() -> void:
	var c: MuseHelicopter = main.muse_city.helis[0]; var beside := c.global_position + Vector3(2.3, 0.5, 0); await stand(h, beside); await secs(7.0); var e := Music.everyday(main.conductor.minds[h].area); await rolling(94.0); await secs(2.0); tape.mark("climbs in"); c.use(h); await secs(0.8); tape.mark("climbs out"); c.release_actor(h); h.put(beside, 0.0); await secs(3.4); tape.mark("climbs in again"); c.use(h); await secs(5.0); tape.mark("sits there"); var y := c.global_position.y; h.puppet = { "move": Vector3(0, 0, 1), "jump": 1 }; await secs(4.0); check(c.global_position.y > y + 8.0, "in the air, %.0f m up" % (c.global_position.y - y))
	var on := tape.when("climbs in"); var n0 := tape.when("sits there"); var turn := tape.when("climbs in again"); if not cut_tape(e, 0.0): return
	var n := tape_.got[0].size(); check(as_is(1, 0, on, e) and as_is(2, 0, on, 0.0), "beside it: %.2f of the arrangement, and no singer" % e); var top := among(2, on, turn).y; var low := among(2, turn, n0).x; check(top > 0.3 and top < 0.9 and low > 0.05 and low < top - 0.1 and as_is(2, n0, n, 1.0), "in, out and in again: she comes to %.2f, goes back to %.2f, and then is all there" % [top, low]); var step := 0.0; var last := 0.0
	for b in gains[2].size(): if plain(2, b): step = maxf(step, absf(gains[2][b] - last)); last = gains[2][b]
	check(step < 0.05, "and never jumps (at most %.1f %%)" % (step * 100.0)); check(apart(tape_.got[1].slice(n0, n), whole.slice(n0, n)) < 1e-6, "in the helicopter, what comes out is the recording itself, sample by sample"); always([[0, n]])


const FLOOR := -50.0				# decibels. The song has so little of the highest pitches that what is left of them cannot be told from rounding further down than this
## How much of a pitch there is on the way out compared with the way in, in every tenth of a second, in decibels. A pitch goes through a low-pass in one way only, whatever is being played.
func pitch(x: PackedVector2Array, y: PackedVector2Array, f: float) -> Array:
	const N := 4800; var waves: Array[PackedVector2Array] = []; var l := []
	for k in 5:
		var w := PackedVector2Array(); w.resize(N); for i in N: w[i] = Vector2.from_angle(TAU * (f + (k - 2) * 25.0) * i / RATE) * (0.42 - 0.5 * cos(TAU * i / N) + 0.08 * cos(2.0 * TAU * i / N))
		waves.append(w)
	for b in x.size() / N:
		var in_ := 0.0; var out := 0.0; var u := x.slice(b * N, (b + 1) * N); var v := y.slice(b * N, (b + 1) * N)
		for w in waves:
			var p := Vector2.ZERO; var q := Vector2.ZERO; for i in N: p += w[i] * u[i].x; q += w[i] * v[i].x
			in_ += p.length_squared(); out += q.length_squared()
		l.append(maxf(10.0 * log(maxf(out, 1e-20) / maxf(in_, 1e-20)) / log(10.0), FLOOR))
	return l
## What is left of a pitch behind a low-pass of two stages, in theory.
func behind(f: float, hz_: float, db_: float) -> float: return db_ - 20.0 * log(1.0 + pow(tan(PI * f / RATE) / tan(PI * hz_ / RATE), 4.0)) / log(10.0)
## The high notes in a tenth of a second.
func high_notes(x: PackedVector2Array, i0: int, n := 4800) -> float:
	var sum := 0.0; for i in range(maxi(i0, 4), i0 + n): var v := x[i].x - 2.0 * x[i - 1].x + 2.0 * x[i - 3].x - x[i - 4].x; sum += v * v
	return sqrt(sum / n)


func hear_below(what: String) -> void:
	await stand(h, spot("old_town" if what == "drains" else "headland")); await secs(7.5); var e := at("arrangement"); await rolling(94.0); await secs(2.0); tape.mark("goes below")
	if what == "drains": await main.drains.enter(h)
	else: main.deep.hunt(h).drop_in()
	await secs(6.0); tape.mark("is below")
	# a sound of the game meanwhile: it must come through as it is
	var hiss := AudioStreamWAV.new(); hiss.format = AudioStreamWAV.FORMAT_16_BITS; hiss.mix_rate = RATE; var d := PackedByteArray(); d.resize(RATE); var dice := RandomNumberGenerator.new(); dice.seed = 7; for i in RATE / 2: d.encode_s16(i * 2, dice.randi_range(-6000, 6000))
	hiss.data = d; var ear := AudioEffectCapture.new(); ear.buffer_length = 3.0; var bus := AudioServer.get_bus_index("SFX"); AudioServer.add_bus_effect(bus, ear); var p := AudioStreamPlayer.new(); p.stream = hiss; p.bus = "SFX"; add_child(p); p.play(); await secs(1.5); var heard := ear.get_buffer(ear.get_frames_available()); AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1); p.queue_free()
	tape.mark("comes up")
	if what == "drains": await main.drains.leave(main.drains._beside(), PI, Vector3.UP * 3.0)
	else: main.deep.hunt(h).quit()
	await secs(7.0); var down := tape.when("goes below"); var there := tape.when("is below"); var up := tape.when("comes up"); if not cut_tape(e, 0.0): return
	var x := tape_.got[0]; var y := tape_.got[1]; var n := x.size(); var m: Dictionary = Data.music.mix.through[what]
	for f: float in [100.0, 1200.0, 4000.0]:
		var l := pitch(x, y, f); var there_: Array = l.slice(ceili(there / 4800.0), up / 4800); var so := behind(f, m.hz, m.db); var least := maxf(so, FLOOR); check(there_.size() > 8 and there_.min() > least - 1.0 and there_.max() < least + 1.0, "below, %.0f Hz is at %s (in theory %.1f dB)" % [f, "%.1f to %.1f dB" % [there_.min(), there_.max()] if so > FLOOR else "%.0f dB or less" % there_.max(), so])
		var fall: Array = l.slice(down / 4800, there / 4800); var rise: Array = l.slice(up / 4800); var most_ := 0.0; var wrong := 0.0
		for i in range(1, fall.size()): most_ = maxf(most_, fall[i - 1] - fall[i]); wrong = maxf(wrong, fall[i] - fall[i - 1])
		for i in range(1, rise.size()): most_ = maxf(most_, rise[i] - rise[i - 1]); wrong = maxf(wrong, rise[i - 1] - rise[i])
		check(most_ < 10.0 and wrong < 2.0 and absf(l[0]) < 0.001 and absf(l[-1]) < 0.001, "it goes and comes back little by little: %s ... %s" % [" ".join(fall.map(func(v: float) -> String: return "%.0f" % v)), " ".join(rise.map(func(v: float) -> String: return "%.0f" % v))])
	var more := 0.0; for i in range(BIT, n - BIT, BIT): more = maxf(more, high_notes(y, i, BIT) - high_notes(x, i, BIT))
	check(more < 0.0004, "the low-pass adds nothing of its own: no click when it comes or goes (%.0f dB)" % db(more)); check(as_is(1, 0, n, e) and as_is(2, 0, n, 0.0), "and behind it the song went on as before"); always([[0, down], [n - S(1.0), n]])
	var src := played(hiss, 0, RATE / 2); var o := -1; for i in heard.size(): if heard[i].x != 0.0: o = i; break
	var off := INF
	for j in 64:
		var w := 0.0; for i in range(200, 12000, 37): w = maxf(w, absf(heard[o + i].x - src[clampi(j + i, 0, src.size() - 1)].x))
		off = minf(off, w)
	check(o >= 0 and off < 1e-5, "a sound of the game comes through untouched meanwhile (off by %s)" % String.num_scientific(off))


func hear_pair() -> void:
	var s := main.ship; await stand(h, s.gangway(0)); await secs(7.0); main.duo.start(); g = main.duo.guest; g.puppet = { "move": Vector3.ZERO }; await secs(5.0); var e := at("arrangement"); await rolling(94.0); await secs(1.5); tape.mark("the second one goes aboard"); s.use(g); await secs(5.5); tape.mark("the first one is swallowed"); main.deep.hunt(h).drop_in(); await secs(5.0); tape.mark("the second one goes ashore"); s._leave_helm(true); await secs(8.5); tape.mark("and is swallowed as well"); main.deep.hunt(g).drop_in(); await secs(6.0); tape.mark("both are in there"); await secs(1.5)
	var on := tape.when("the second one goes aboard"); var one := tape.when("the first one is swallowed"); var off := tape.when("the second one goes ashore"); var both := tape.when("and is swallowed as well"); var there := tape.when("both are in there"); if not cut_tape(e, 0.0): return
	var n := tape_.got[0].size(); check(as_is(2, 0, on, 0.0) and way(2, on, one, 0.0, 1.0)[0] > 2.8, "the second one goes aboard, and the singer comes for both"); check(apart(tape_.got[1].slice(one, off), whole.slice(one, off)) < 1e-6, "with the first one inside the whale it is still the recording itself, as it is"); check(as_is(2, both - S(0.5), both, 0.0) and as_is(1, both - S(0.5), both, e), "without the ship it is the song for on foot, in the open")
	var high := db(high_notes(tape_.got[1], there)) - db(high_notes(tape_.got[0], there)); check(high < -30.0, "and only when both are in there it comes from above (%.0f dB)" % high); always([[0, both]])


## Everything one after the other, for somebody who wants to hear it without playing.
func hear_tour() -> void:
	var s := main.ship; var c: MuseHelicopter = main.muse_city.helis[0]; await stand(h, s.gangway(0)); await secs(7.0); var e := at("arrangement"); await rolling(58.0); await secs(5.0)
	tape.mark("aboard the ship"); s.use(h); await secs(12.0); tape.mark("ashore"); s._leave_helm(true); await secs(9.0); tape.mark("down the drain"); await main.drains.enter(h); await secs(9.0); tape.mark("up again"); await main.drains.leave(main.drains._beside(), PI, Vector3.UP * 3.0); await secs(6.0)
	await stand(h, c.global_position + Vector3(2.3, 0.5, 0)); tape.mark("into a helicopter"); c.use(h); h.puppet = { "move": Vector3(0, 0, 1), "jump": 1 }; await secs(11.0); if not cut_tape(e, 0.0): return
	var on := tape_.when("aboard the ship"); var off := tape_.when("ashore"); var down := tape_.when("down the drain"); var up := tape_.when("up again"); var n := tape_.got[0].size(); check(as_is(2, 0, on, 0.0) and as_is(2, off - S(4.0), off, 1.0) and as_is(2, down - S(1.0), down, 0.0) and as_is(2, n - S(3.0), n, 1.0), "she sings aboard and in the air, and nowhere else"); always([[0, down], [up + S(6.0), n]])


func keep(x: PackedVector2Array, file: String) -> void:
	var d := PackedByteArray(); d.resize(x.size() * 4); for i in x.size(): d.encode_s16(i * 4, clampi(roundi(x[i].x * 32767.0), -32768, 32767)); d.encode_s16(i * 4 + 2, clampi(roundi(x[i].y * 32767.0), -32768, 32767))
	var s := AudioStreamWAV.new(); s.format = AudioStreamWAV.FORMAT_16_BITS; s.stereo = true; s.mix_rate = RATE; s.data = d; s.save_to_wav(file)
