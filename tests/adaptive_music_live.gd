extends "res://tests/adaptive_music.gd"
## The adaptive music the way players get it: in real time, and in the exported game too. Every part and scene of adaptive_music.gd can be run from here as well, and five more scenes:
##   Godot --headless --path . res://tests/adaptive_music_live.tscn -- --test-save --part hear --scene long [--out folder] [--aloud]
##     long       five and a half minutes from the title on, and the song is never set to another place. It goes round twice: once while the singer is coming, once while she is going
##     seam       the same jump, 168.8 s back to 18.8 s, while somebody gets into a helicopter, and while they get out of it
##     split      two players: nobody below, one, both, the other one, nobody, and both again, with a sound of the game meanwhile
##     rest       the pause menu, M and the loudness in the middle of a change, listened to where everything comes together
##     fallback   one layer is missing: the recording in one piece, over the jump as well, and from below
## In a build made by tests/qa_export.sh:   "Human Simulator QA.exe" -- --test-save --qa adaptive_music_live --part hear --scene long --out C:\somewhere
## These five do not mind at which rate the engine mixes; the scenes of adaptive_music.gd need 48,000. --out: a folder for a report, and for the places worth listening to. --aloud: not muted. Nothing else should keep the computer busy meanwhile, and nobody should touch the keyboard.

const REAL := "HumanSimulatorNative"		# the folder with the saves of real players
const SEAM := 168.8				# seconds: here the song goes back to 18.8
const SAMPLES := {				# SHA-256 of the samples that were supplied, without the 44 bytes in front of them in the file. An exported game has the samples, but not the files
	"recording": "129704b0adf7b8e506059b985c640b0f047bbcd052bf8da1f639fdf8e0a245e8", "rhythm": "d0217257aced016d09ad7dacc3f75f64f4a9ab02be5e790b8e7ab202737ee3dc",
	"arrangement": "95647b32943ea0f3d99cf4108376727edab9bffb8f01dc2be5247d1a59a4c41a", "opera": "dca84257542cda65c77c25f6498a72e73e0a6d9606cb13bcc44e4ecd6f28525b" }
const FILES := ["the recording is the one that was supplied", ": the file that was supplied", ": every sample of it is in the game, as it is"]		# what adaptive_music.gd can only find out where the files are
var packed := OS.has_feature("template")
var window := DisplayServer.get_name() != "headless"		# there is a window
var rate := AudioServer.get_mix_rate()
var fine := 0.000001 if rate == RATE else 0.0001		# at another rate the engine rounds every layer by itself, and the sum of them is off by one or two of 32,768
var args := OS.get_cmdline_user_args()
var folder := args[args.find("--out") + 1] if args.has("--out") else ""
var rounds := 0					# how often the song has gone round by itself
var reel: Reel
var said: Array[String] = []
var facts := {}


func _ready() -> void:
	if packed and OS.get_user_data_dir().get_file() == REAL: print("This build keeps its saves where the real game does. The tests need one from tests/qa_export.sh."); get_tree().quit(2); return
	if args.has("--test-save"): Save.state = Save.fresh(); Music.volumes()		# the loudness of an earlier run no longer counts
	await super()
	if folder == "" or said.is_empty(): return
	DirAccess.make_dir_recursive_absolute(folder); var name_ := "_".join(["--part", "--scene"].map(func(a: String) -> String: return args[args.find(a) + 1] if args.has(a) else "").filter(func(a: String) -> bool: return a != ""))
	var f := FileAccess.open(folder.path_join("adaptive_%s.json" % name_), FileAccess.WRITE); if f == null: print("The report could not be written into ", folder); return
	f.store_string(JSON.stringify({ "what": name_, "passed": checks - failures.size(), "of": checks, "failed": failures, "facts": facts, "said": said,
		"where": { "exported": packed, "system": "%s %s" % [OS.get_name(), OS.get_version()], "engine": Engine.get_version_info().string, "game": ProjectSettings.get_setting("application/config/version"), "saves": OS.get_user_data_dir().get_file(), "window": DisplayServer.get_name(), "graphics": RenderingServer.get_video_adapter_name(), "sound": AudioServer.get_driver_name(), "loudspeaker": AudioServer.output_device, "rate": rate, "latency_ms": snappedf(AudioServer.get_output_latency() * 1000.0, 0.1) } }, "  ")); f.close()


func check(v: bool, label: String) -> bool:
	if packed and FILES.any(func(s: String) -> bool: return label.ends_with(s)): print("n/a  ", label, " (an exported game has no source files: see the checksums)"); return v
	said.append(("PASS " if v else "FAIL ") + label); return super(v, label)


func _process(dt: float) -> void:
	var round_ := looking and _at > 160.0 and Music.a.get_playback_position() < 30.0; var was := back; super(dt); if round_: rounds += 1; back = was
	if reel: reel.picture()


func sound() -> void: super(); unchanged()
func hear(scene: String, out: String) -> void:
	Save.state.settings.goats = "polite"; if not scene in ["long", "seam", "split", "rest", "fallback"]: await super(scene, out); return
	if not window and Engine.max_fps == 0: Engine.max_fps = 60		# or as many as --max-fps says
	AudioServer.set_bus_mute(0, not args.has("--aloud")); print("mixing at %.0f Hz, driver %s, %s, in real time" % [rate, AudioServer.get_driver_name(), "in a window" if window else "no window"]); await call("hear_" + scene); unchanged()


## What was played is what was supplied, to the last bit: asked of the streams themselves, afterwards.
func unchanged() -> void:
	var t := theme(); var all := { "recording": Music.stream(t) }; if Music.song: for i in 3: all[t.layers[i].id] = layer(i)
	for k: String in all: var c := HashingContext.new(); c.start(HashingContext.HASH_SHA256); c.update((all[k] as AudioStreamWAV).data.slice(0, END * 4)); check(c.finish().hex_encode() == SAMPLES[k], "%s: the samples that were supplied, all 8,102,400 of them" % k)


# ---- a tape for minutes ------------------------------------------------------------------------------------------------------
## Listens in several places at once, with room for ten seconds without a picture, and for forty while the game is loading. It is kept in pieces, so that nothing has to be copied while it is running, and it looks at the clock every time: a loudspeaker that was not served in time shows nowhere else.
class Reel:
	const AHEAD := 64			# the engine always mixes so many samples ahead. So this is where one of its portions begins, and within a portion no layer changes its loudness, however many pictures there are in a second
	var ears: Array[AudioEffectCapture] = []
	var places: Array
	var got := []				# for every place the pieces, and when it is over the whole tape
	var n := 0
	var marks := {}
	var pictures := 0
	var before := 0				# when the last picture was, by the clock: the engine makes its own time go slower when it cannot keep up
	var longest := 0.0
	var stalls := []			# where on the tape the game stood still, and for how long. Up to 0.05 s is a slow picture, and the music takes that as it is
	var times := PackedInt64Array()
	var counts := PackedInt64Array()
	var lost := 0
	var early: bool				# it is running already, but the song has not begun: what is on it is wiped off again and again, up to the first note
	func _init(where: Array, early_ := false) -> void:
		places = where; early = early_
		for p: Array in where: var e := AudioEffectCapture.new(); e.buffer_length = 40.0 if early else 10.0; AudioServer.add_bus_effect(AudioServer.get_bus_index(p[0]), e, p[1]); ears.append(e); got.append([])
		wipe()
	func missed() -> int: return ears.reduce(func(s: int, e: AudioEffectCapture) -> int: return s + e.get_discarded_frames(), 0)
	func wipe() -> void:
		AudioServer.lock(); for e in ears: e.clear_buffer()
		AudioServer.unlock(); lost = missed()
	func take() -> void:
		if early and Music.starts == 0: wipe(); return
		early = false; var k := ears[0].get_frames_available(); for e in ears: k = mini(k, e.get_frames_available())
		if k == 0: return
		for i in ears.size(): got[i].append(ears[i].get_buffer(k))
		n += k; times.append(Time.get_ticks_usec()); counts.append(n)
	func picture() -> void:
		take(); if early: return
		var t := Time.get_ticks_usec(); var s := (t - before) / 1000000.0 if before > 0 else 0.0; before = t; pictures += 1; longest = maxf(longest, s); if s > 0.05: stalls.append([n, s - 0.05])
	func mark(what: String) -> void: take(); marks[what] = n
	func end() -> void:
		take(); lost = missed() - lost
		for i in ears.size():
			var m := AudioServer.get_bus_index(places[i][0]); for k in range(AudioServer.get_bus_effect_count(m) - 1, -1, -1): if AudioServer.get_bus_effect(m, k) == ears[i]: AudioServer.remove_bus_effect(m, k)
			var all := PackedVector2Array(); for p: PackedVector2Array in got[i]: all.append_array(p)
			got[i] = all.slice(AHEAD)
		n -= AHEAD; for k: String in marks: marks[k] = maxi(marks[k] - AHEAD, 0)
		for q: Array in stalls: q[0] -= AHEAD


## Was the driver served in time, always? It is ahead of the clock by the same amount all the time. If it ever ran dry, it is ahead by less from then on. So: the furthest it was ahead in every second, without what the two clocks run apart by, and the largest shift between one five seconds and the next. In milliseconds.
func dry() -> float:
	var far := []; var t0 := reel.times[0]
	for i in reel.times.size():
		var t := (reel.times[i] - t0) / 1000000.0; while far.size() <= int(t): far.append(-INF)
		far[int(t)] = maxf(far[int(t)], (reel.counts[i] - reel.counts[0]) / rate - t)
	far.pop_back(); var n := far.size(); if n < 10: return INF
	for i in range(1, n): if far[i] == -INF: far[i] = far[i - 1]
	var mid := func(from: int) -> float: var l := far.slice(from, from + 5); l.sort(); return l[2]
	var apart_ := clampf((mid.call(n - 5) - mid.call(0)) / (n - 5.0), -0.0005, 0.0005); for i in n: far[i] -= apart_ * i		# two clocks do not run apart by more than that. Whatever is more is something missing
	var w := 0.0; for i in range(5, n - 4): w = maxf(w, absf(mid.call(i) - mid.call(i - 5)))
	facts.clocks_apart_ppm = snappedf(apart_ * 1e6, 1.0); facts.driver_shift_ms = maxf(facts.get("driver_shift_ms", 0.0), snappedf(w * 1000.0, 0.01)); return w * 1000.0


## The tape is over. Nothing may be missing on it, and nothing on the way to the loudspeaker.
var stalls := []				# of the last tape
func cut(label: String, least: float) -> void:
	reel.end(); var s := reel.n / rate; var w := dry(); stalls = reel.stalls; longest = reel.longest
	facts.seconds = snappedf(maxf(s, facts.get("seconds", 0.0)), 0.01); facts.longest_picture_ms = maxf(facts.get("longest_picture_ms", 0.0), snappedf(longest * 1000.0, 0.1)); facts.pictures_per_second = snappedf(reel.pictures / s, 0.1)
	check(reel.lost == 0 and s > least and loud(reel.got[0]) > 0.01, "%s: %.1f s on tape, nothing lost (longest time between two pictures: %.0f ms)" % [label, s, longest * 1000.0])
	if AudioServer.get_driver_name() == "Dummy": print("     (there is no loudspeaker here, so nobody can say whether it would have been served in time)")
	else: check(w < DRY, "the driver was always served in time (largest shift against the clock %.1f ms, the two clocks run apart by %d ppm)" % [w, facts.clocks_apart_ppm])
## For how long the game stood still between two places on the tape.
func stood(from: int, to: int) -> float: return stalls.reduce(func(s: float, q: Array) -> float: return s + (q[1] if q[0] >= from and q[0] < to else 0.0), 0.0)
## So many seconds after something has happened, the change is over. Later by as long as the game stood still meanwhile: on a PC that is seeing something for the first time it may do that for a second.
func calm(from: int, s: float) -> int: return from + S(s + stood(from, from + S(s + 5.0)))
const DRY := 5.0				# milliseconds. The engine works in portions of 10.7, and without anything missing this is below 1


# ---- comparing ---------------------------------------------------------------------------------------------------------------
## Everything is compared with the same streams, played once more, each by itself, from the moment the song was started (or set to a place) on. Whatever the engine does to them on the way, it does here as well.
var heads: Array[AudioStreamPlayback] = []
func rewind(start: float, skip: int) -> void:
	heads.clear(); for s: AudioStream in ([layer(0), layer(1), layer(2)] if Music.song else []) + [Music.stream(theme())]: var p := s.instantiate_playback(); p.start(start); heads.append(p)
	while skip > 0:
		for p in heads: p.mix_audio(1.0, mini(skip, 48000))
		skip -= 48000
func ahead(n: int) -> void: var l := heads.map(func(p: AudioStreamPlayback) -> PackedVector2Array: return p.mix_audio(1.0, n)); whole = l.pop_back(); refs.assign(l)


const NOWHERE := -(1 << 40)
## How much of the song had been played when the tape began, to the sample. Less than nothing, if the tape was there first. a and o: how much of the arrangement and of the singer there was.
func place(x: PackedVector2Array, start: float, guess: int, a: float, o: float) -> int:
	var w := int(rate); while w + 9600 < x.size() and loud(x.slice(w, w + 9600)) < 0.02: w += 4800
	var room := int(3.2 * rate); var from := maxi(w + guess - room, 0); rewind(start, from); ahead(2 * room + 9600); var m := mixed(a, o, 0, whole.size()) if Music.song else whole
	for d in 2 * room:
		var fits := true
		for k: int in [0, 700, 1500, 2300, 3100, 4000, 5100, 6300, 7700, 9000]: if (x[w + k] - m[d + k]).length() > 0.00003: fits = false; break
		if fits: return from + d - w
	return NOWHERE


## Once through the whole tape, beside the layers. After that, gains, power and misfit say of every portion what it is made of, as in adaptive_music.gd. alike: from where to where it should be a certain mix, and which; the answer says how far it is from that.
func study(x: PackedVector2Array, start: float, skip: int, alike: Array) -> Array:
	var all: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]; var off := alike.map(func(_q: Array) -> float: return 0.0); _last = [1.0, 1.0, 1.0]; rewind(start, skip)
	for q in range(0, x.size() / BIT * BIT, 200 * BIT):
		var n := mini(200 * BIT, x.size() / BIT * BIT - q); var y := x.slice(q, q + n); ahead(n); weigh(y)
		for i in 3: all[i].append_array(gains[i]); all[i + 3].append_array(power[i])
		all[6].append_array(misfit)
		for i in alike.size():
			var l: Array = alike[i]; var from := maxi(l[0] - q, 0); var to := mini(l[1] - q, n); if from < to: off[i] = maxf(off[i], apart(y.slice(from, to), whole.slice(from, to) if l[2] == 1.0 and l[3] == 1.0 else mixed(l[2], l[3], from, to)))
	gains.assign(all.slice(0, 3)); power.assign(all.slice(3, 6)); misfit = all[6]; return off
## As in adaptive_music.gd, but where a layer is silent altogether (the band in the opening, the singer now and then), it is taken to be as loud as it was before, instead of nothing being known about any of them.
var _last := [1.0, 1.0, 1.0]
func solve(rr: float, ra: float, ro: float, aa: float, ao: float, oo: float, xr: float, xa: float, xo: float) -> PackedFloat64Array:
	const BIAS := 1e-9; var v := super(rr + BIAS, ra, ro, aa + BIAS, ao, oo + BIAS, xr + BIAS * _last[0], xa + BIAS * _last[1], xo + BIAS * _last[2]); _last = [v[0], v[1], v[2]]; return v
## And what is left over is looked for in every single sample, not in every seventh: a click can be one sample long.
func weigh(x: PackedVector2Array) -> void:
	super(x); var r := refs[0]; var a := refs[1]; var o := refs[2]
	for b in misfit.size():
		var k := gains[0][b]; var l := gains[1][b]; var m := gains[2][b]; var w := 0.0
		for i in range(b * BIT, (b + 1) * BIT): w = maxf(w, (x[i] - r[i] * k - a[i] * l - o[i] * m).length_squared())
		misfit[b] = sqrt(w)
func S(s: float) -> int: return int(s * rate)


## A change of a layer that goes on over the jump: which even curve of four seconds it follows, how far it ever is from that, and how loud the layer was before and after the jump. Where it is silent nobody can tell, so there are gaps.
func curve(i: int, from: int, to: int, jump: int, a: float, z: float) -> Dictionary:
	var b_ := range(ceili(from / float(BIT)), to / BIT).filter(func(b: int) -> bool: return plain(i, b)); var k_ := b_.map(func(b: int) -> float: return inverse_lerp(a, z, gains[i][b])); var best := INF; var begin := 0
	for s in range(0, S(6.0), BIT / 2):
		var w := 0.0; for n in b_.size():
			w = maxf(w, absf(k_[n] - smoothstep(0.0, 1.0, (b_[n] * BIT - from - s) / (4.0 * rate)))); if w >= best: break
		if w < best: best = w; begin = s
	var before := 0.0; var after := 1.0; var step := 0.0; for n in b_.size(): if (b_[n] + 1) * BIT <= jump: before = k_[n]
	for n in range(1, b_.size()): step = maxf(step, absf(k_[n] - k_[n - 1]) - (b_[n] - b_[n - 1] - 1) * BIT / rate * 0.375)		# the curve is never steeper than that, so whatever is more is a leap, even where nobody can tell for a while
	for n in range(b_.size() - 1, -1, -1): if b_[n] * BIT >= jump: after = k_[n]
	return { "begins": begin / rate, "off": best, "step": step, "before": before, "after": after, "known": b_.size() }
## Somebody comes or goes while the song goes round: the change is halfway there, and nothing shows that there was a jump. If the game stands still for a moment, the change does as well, and goes on from where it was: it may be late by that much, but never leap.
func over(what: String, from: int, jump: int, foot: float, comes: bool) -> void:
	var to := mini(from + S(10.0), misfit.size() * BIT); var o := curve(2, from, to, jump, 0.0 if comes else 1.0, 1.0 if comes else 0.0); var a := curve(1, from, to, jump, foot if comes else 1.0, 1.0 if comes else foot); var w := worst(jump - S(0.5), jump + S(0.5)); facts[what] = { "singer": o, "arrangement": a, "left_over_db": snappedf(db(w), 0.1) }
	var held := stood(from, to)
	var room := 0.08 + 0.375 * held; facts[what].stood_still_s = snappedf(held, 0.01)
	check(o.before > 0.05 and o.before < 0.75 and o.after > o.before and o.after < 0.97 and o.off < room and o.known > 40, "%s: the change begins %.1f s later and is on its way when the song jumps (the singer: %.0f %% of the way before it, %.0f %% when she sings again), on one even curve of four seconds (off by at most %.1f %%%s)" % [what, o.begins, o.before * 100.0, o.after * 100.0, o.off * 100.0, ", the game stood still for %.2f s" % held if held > 0.0 else ""])
	check(maxf(o.step, a.step) < 0.06, "without a leap: at most %.1f %% at once (6 %% would be half a decibel, which nobody hears)" % (maxf(o.step, a.step) * 100.0))
	check(a.off < room and absf(a.begins - o.begins) < 0.05 + held, "the arrangement along with her (off by at most %.1f %%)" % (a.off * 100.0)); check(w < 0.006, "and round the jump there is nothing but the three layers: no click, no gap (%.0f dB)" % db(w))
## As always() in adaptive_music.gd: guitar and bass as they are, no foreign sound, never louder than the recording may be.
func clean(x: PackedVector2Array, y: PackedVector2Array, label: String) -> void:
	var odd := foreign(); check(odd.is_empty(), "%s: wherever nothing is being turned up or down it is these three layers to the last bit (%d of %d portions, %s)" % [label, Array(misfit).filter(func(v: float) -> bool: return v < EXACT).size(), misfit.size(), "none other" if odd.is_empty() else "but not at %s s" % str(odd.slice(0, 5))])
	check(as_is(0, 0, x.size(), 1.0) and worst(0, x.size()) < 0.006, "guitar and bass at their own loudness all the time, and everywhere nothing but the layers: no click, no gap, no drift (at worst %.0f dB)" % db(worst(0, x.size()))); check(most(y) <= 0.6835, "never above the peak of the recording (%.2f dB)" % db(most(y)))


# ---- by hand -----------------------------------------------------------------------------------------------------------------
## A key goes down and up again. The engine hands it out itself, before the next picture, as it does with a real one.
func tap(k: Key) -> void: for on in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e); await secs(0.08)
## The players get their hands on the keyboard for a moment, and somebody presses something: E gets on, in and out, as for everybody.
func by_hand(k: Key) -> void:
	for q: Human in Human.all: q.puppet = {}
	await ticks(4); await tap(k); for q: Human in Human.all: q.puppet = { "move": Vector3.ZERO }
func when_at(s: float) -> void: await until(func() -> bool: var p := it.get_playback_position(); return p >= s and p < s + 4.0, 200.0)
func afoot() -> float: return Music.everyday(main.conductor.minds[h].area)
## An excerpt to listen to.
func kept(x: PackedVector2Array, from: int, to: int, label: String) -> void: if folder != "" and rate == RATE: DirAccess.make_dir_recursive_absolute(folder); keep(x.slice(from, to), folder.path_join("adaptive_%s.wav" % label))


# ---- from the title on, twice round ------------------------------------------------------------------------------------------
func hear_long() -> void:
	reel = Reel.new([["Music", 0], ["Music", -1]], true); await world(false); it = Music.a; tune = it.stream; look(); await secs(4.0); await tap(KEY_ENTER); await secs(0.5); check(main.playing and not main.duo.on(), "any key at the title begins the game"); h.puppet = { "move": Vector3.ZERO }
	var s := main.ship; await stand(h, s.gangway(0)); await when_at(150.0); await stand(h, s.gangway(0)); var e := afoot(); await when_at(SEAM - 2.5); reel.mark("on"); await by_hand(KEY_E); check(h.ship == s, "E on the pier: aboard, 2.5 s before the song goes round for the first time")
	await until(func() -> bool: return rounds == 1, 10.0); await when_at(SEAM - 5.25); check(h.ship == s and full(), "at the wheel for a whole round: " + now()); reel.mark("off"); await by_hand(KEY_E); await until(func() -> bool: return rounds == 2, 10.0); check(h.ship == null and h.aboard == null, "E at the wheel: ashore, 5.3 s before it goes round again"); await secs(10.5)
	check(rounds == 2 and back == 0 and same(), "it has gone round %d times by itself, it was never set back, and it was started once" % rounds); cut("from the first note on", 325.0); var r := reel; reel = null; judge(r, e)
func judge(r: Reel, e: float) -> void:
	var x: PackedVector2Array = r.got[0]; var y: PackedVector2Array = r.got[1]; var first := 0; while first < x.size() - 1 and x[first] == Vector2.ZERO: first += 1
	var d := place(x, 0.0, -first, 1.0, 1.0); if not check(d > NOWHERE and d <= 0, "the tape was running before the first note (%.0f ms), and from there on nobody touched the song" % (-d * 1000.0 / rate)): return
	check(most(x.slice(0, -d)) == 0.0, "before it there is silence"); x = x.slice(-d); y = y.slice(-d); for q: Array in stalls: q[0] += d
	var on: int = r.marks.on + d; var off: int = r.marks.off + d; var one := roundi(SEAM * rate); var two := one + S(150.0); var n := x.size(); facts.jumps_at_s = [one / rate, two / rate]; facts.keys_at_s = [on / rate, off / rate]
	check(x == y, "nothing between the layers and the loudspeaker changes a single bit of it")
	var l := study(x, 0.0, 0, [[0, S(17.0), 1.0, 1.0], [calm(S(17.0), 8.0), S(138.4), e, 0.0], [calm(S(138.4), 4.6), S(154.1), 1.0, 0.0], [calm(S(154.1), 4.9), on, e, 0.0], [calm(on, 5.5), off, 1.0, 1.0], [n - S(2.5), n, e, 0.0]]); facts.off_by = l
	check(l[0] < fine, "the opening, sung, is the recording, sample by sample"); check(l[1] < fine and l[2] < fine and l[3] < fine, "then guitar and bass with %.2f of the arrangement, and all of it where they rest, sample by sample" % e); check(l[4] < fine, "aboard it is the recording itself, sample by sample, for %.1f s without a break (off by at most %s)" % [(off - calm(on, 5.5)) / rate, String.num_scientific(l[4])]); check(l[5] < fine, "and at the end the mix for on foot again, sample by sample: after five and a half minutes nothing has run away from anything")
	over("aboard", on, one, e, true); over("ashore", off, two, e, false); check(two - one == S(150.0) and one > on and two > off and two < n - S(6.0), "one whole round of 150 s lies between the two jumps"); clean(x, y, "all of it"); kept(y, one - S(8.0), one + S(8.0), "long_aboard"); kept(y, two - S(8.0), two + S(8.0), "long_ashore")


# ---- the jump, and a helicopter ----------------------------------------------------------------------------------------------
func hear_seam() -> void:
	await world(); it = Music.a; tune = it.stream; var c: MuseHelicopter = main.muse_city.helis[0]; await stand(h, c.global_position + Vector3(2.3, 0.5, 0)); await secs(7.0); var e := afoot()
	await cross("into a helicopter", 2.5, e, true, func() -> bool: return h.helicopter == c); await secs(1.0); check(full(), "in it: " + now()); await cross("out of the helicopter", 4.0, e, false, func() -> bool: return h.helicopter == null)
	check(same() and back == 0 and rounds == 2, "one start, and round twice by itself")
## So many seconds before the jump somebody presses E.
func cross(what: String, lead: float, e: float, comes: bool, done: Callable) -> void:
	var start := SEAM - lead - 4.0; var all := looking; seek(start); if not all: look()
	await secs(0.3); reel = Reel.new([["Music", 0], ["Music", -1]]); var guess := S(it.get_playback_position() - start); await when_at(SEAM - lead); reel.mark("key"); await by_hand(KEY_E); check(done.call(), "E: " + what); await until(func() -> bool: return it.get_playback_position() < 100.0, 10.0); await secs(5.5); cut(what, 11.0); var r := reel; reel = null; var x: PackedVector2Array = r.got[0]; var y: PackedVector2Array = r.got[1]
	var d := place(x, start, guess, e if comes else 1.0, 0.0 if comes else 1.0); if not check(d > NOWHERE, "and it is clear to the sample where in the song that was"): return
	var key: int = r.marks.key; var n := x.size(); var jump := roundi((SEAM - start) * rate) - d; var l := study(x, start, d, [[0, key, e if comes else 1.0, 0.0 if comes else 1.0], [n - S(1.0), n, 1.0 if comes else e, 1.0 if comes else 0.0]]); check(l[0] < fine and l[1] < fine and x == y, "before and afterwards it is the right mix, sample by sample")
	over(what, key, jump, e, comes); clean(x, y, what); kept(y, 0, n, "seam_" + ("in" if comes else "out"))


# ---- two players, above and below --------------------------------------------------------------------------------------------
func hear_split() -> void:
	await world(false); await secs(1.0); await tap(KEY_2); await secs(0.5); g = main.duo.guest; it = Music.a; tune = it.stream; if not check(main.playing and g != null and main.duo.views.size() == (2 if window else 0), "2 at the title: two players%s" % (", each with a picture of their own" if window else " (no window, so no pictures)")): return
	var p := spot("old_town"); await stand(h, p); await stand(g, p + Vector3(1.4, 0.1, 0)); await secs(3.0); seek(60.0); await secs(5.0); var e := at("arrangement"); var guess := S(it.get_playback_position() - 60.0)
	AudioServer.add_bus(); var q := AudioServer.bus_count - 1; AudioServer.set_bus_name(q, "QA"); AudioServer.set_bus_send(q, "SFX"); var hiss := AudioStreamPlayer.new(); hiss.stream = noise(); hiss.bus = "QA"; add_child(hiss)		# on a bus of its own first, so that one knows what went in
	look(); reel = Reel.new([["Music", 0], ["Music", -1], ["QA", -1], ["SFX", -1], ["Master", -1]]); await secs(1.0); reel.mark("noise above"); hiss.play(); await secs(1.5)
	reel.mark("one"); main.deep.hunt(h).drop_in(); await until(func() -> bool: return h.state == Human.SWIM, 6.0); await secs(5.5); var a := main.deep.inside(h) and not main.deep.inside(g); reel.mark("both"); main.deep.hunt(g).drop_in(); await until(func() -> bool: return g.state == Human.SWIM, 6.0); await secs(5.0); a = a and main.deep.inside(h) and main.deep.inside(g); reel.mark("noise below"); hiss.play(); await secs(1.0)
	reel.mark("other"); main.deep.hunt(h).quit(); await secs(5.5); a = a and not main.deep.away(h) and main.deep.inside(g); check(a, "nobody in the whale, one, both, and then only the other one"); reel.mark("nobody"); main.deep.hunt(g).quit(); await secs(3.0)
	await stand(h, main.drains._beside()); await stand(g, main.drains._beside() + Vector3(-1.4, 0.1, 0)); reel.mark("drains"); await main.drains.enter(h); await secs(5.5); check(main.drains.holds(h.global_position) and main.drains.holds(g.global_position), "down the manhole, and the other one comes along"); var up: Array = main.drains.plan.ladder; await stand(h, Vector3(up[0] + 0.5, main.drains.plan.floor + 0.1, up[2])); reel.mark("up"); await by_hand(KEY_E); await secs(6.0); check(not main.drains.holds(h.global_position) and not main.drains.holds(g.global_position), "E at the ladder: both are up again")
	check(same() and back == 0, "one song for both, never interrupted"); cut("two players", 30.0); var r := reel; reel = null; AudioServer.remove_bus(AudioServer.get_bus_index("QA")); var x: PackedVector2Array = r.got[0]; var y: PackedVector2Array = r.got[1]; var m: Dictionary = r.marks; var n := x.size()
	var d := place(x, 60.0, guess, e, 0.0); if not check(d > NOWHERE, "it is clear to the sample where in the song that was"): return
	study(x, 60.0, d, []); clean(x, y, "before the low-pass"); check(x.slice(0, m.both) == y.slice(0, m.both), "nobody below, and one of them below: in the open, not one bit is changed"); muffled("both in the whale", x, y, m.other); check(x.slice(calm(m.other, 5.0), m.drains) == y.slice(calm(m.other, 5.0), m.drains), "only the other one, and nobody: in the open again, to the last bit"); muffled("both in the drains", x, y, m.up); check(x.slice(n - S(1.0)) == y.slice(n - S(1.0)), "both up again: in the open, to the last bit")
	for w: String in ["noise above", "noise below"]:
		var sfx := through_(r.got[2], r.got[3], m[w], S(0.8)); var out := through_(r.got[2], r.got[4], m[w], S(0.8)); var v: float = Save.state.settings.sfx; facts[w] = [sfx, out]
		check(absf(sfx[0] - 1.0) < 0.02 and absf(sfx[1] - 1.0) < 0.02 and absf(out[0] - v) < 0.02 and absf(out[1] - v) < 0.02 and (window or r.got[2].slice(m[w], m[w] + S(0.8)) == r.got[3].slice(m[w], m[w] + S(0.8))), "a sound of the game, %s: %.3f of it, and %.3f of its high notes; on the way to the loudspeaker %.3f and %.3f, which is what the settings say (%.1f)" % ["while the music is in the open" if w.ends_with("above") else "while the music comes from above", sfx[0], sfx[1], out[0], out[1], v])
	kept(y, 0, n, "split")
## In the last half second before this it was dull, and still to be heard.
func muffled(label: String, x: PackedVector2Array, y: PackedVector2Array, to: int) -> void:
	var from := to - S(0.5); var high := db(high_notes(y, from, S(0.45))) - db(high_notes(x, from, S(0.45))); var all := db(loud(y.slice(from, to))) - db(loud(x.slice(from, to))); facts[label] = [snappedf(high, 0.1), snappedf(all, 0.1)]; check(high < -30.0 and all > -16.0 and all < -3.5, "%s: from above (the high notes %.0f dB, all together %.0f dB)" % [label, high, all])
func noise() -> AudioStreamWAV:
	var s := AudioStreamWAV.new(); s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = RATE; var d := PackedByteArray(); d.resize(RATE); var dice := RandomNumberGenerator.new(); dice.seed = 7
	for i in RATE / 2: d.encode_s16(i * 2, dice.randi_range(-6000, 6000))
	s.data = d; return s
## How much of a sound there is in what comes out, and how much of its high notes. Whatever else is to be heard has nothing to do with it, and does not count.
func through_(a: PackedVector2Array, b: PackedVector2Array, from: int, n: int) -> Array:
	var ab := 0.0; var aa := 0.0; var uv := 0.0; var uu := 0.0
	for i in range(from + 1, from + n): var p := a[i]; var q := b[i]; var u := p - a[i - 1]; ab += p.dot(q); aa += p.dot(p); uv += u.dot(q - b[i - 1]); uu += u.dot(u)
	return [ab / maxf(aa, 1e-9), uv / maxf(uu, 1e-9)]


# ---- pause, M and loudness ---------------------------------------------------------------------------------------------------
func hear_rest() -> void:
	await world(); it = Music.a; tune = it.stream; var s := main.ship; var set_: Dictionary = Save.state.settings; await stand(h, s.gangway(0)); await secs(7.0); var e := afoot(); AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"), true); seek(60.0); await secs(0.5); var guess := S(it.get_playback_position() - 60.0); look(); reel = Reel.new([["Music", -1], ["Master", -1]])
	await secs(1.5); reel.mark("on"); await by_hand(KEY_E); await secs(2.4); var mid := at("opera"); reel.mark("pause"); await by_hand(KEY_ESCAPE); check(h.ship == s and get_tree().paused and main.ui.menu != null and mid > 0.1 and mid < 0.9, "Esc: the pause menu, while the singer is coming (%.2f)" % mid); await real(4.0); await until(full, 4.0); await real(0.6); check(get_tree().paused and full(), "behind it the change comes to its end"); reel.mark("back"); await by_hand(KEY_ENTER); await secs(0.6); check(not get_tree().paused and main.ui.menu == null, "Enter on \"Carry on\"")
	reel.mark("M"); await by_hand(KEY_M); await secs(1.5); check(set_.mute and it.playing, "M: quiet"); reel.mark("M again"); await by_hand(KEY_M); await secs(1.5); set_.music = 0.35; Bus.settings_changed.emit(); await secs(1.0); await by_hand(KEY_E); await secs(4.6); mid = at("opera"); await by_hand(KEY_M); await secs(1.0); await by_hand(KEY_M); check(mid > 0.1 and mid < 0.95, "M twice while she is going (%.2f)" % mid); await secs(4.0); check(same() and back == 0, "it never stopped meanwhile"); cut("pause and M", 20.0); AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"), false)
	var r := reel; reel = null; var y: PackedVector2Array = r.got[0]; var z: PackedVector2Array = r.got[1]; var n := y.size(); var d := place(y, 60.0, guess, e, 0.0); if not check(d > NOWHERE, "it is clear to the sample where in the song that was"): return
	var l := study(y, 60.0, d, [[0, r.marks.on, e, 0.0], [r.marks.back - S(0.5), r.marks["M again"], 1.0, 1.0], [n - S(1.0), n, e, 0.0]]); check(l.all(func(v: float) -> bool: return v < fine), "before, behind the menu, while it is quiet, and afterwards: the right mix, sample by sample"); clean(y, y, "all the time"); var way_ := way(2, r.marks.on, r.marks.back, 0.0, 1.0); var took: float = way_[0] * RATE / rate; check(took > 2.8 and took < 5.0 + stood(r.marks.on, r.marks.back) and way_[1] < 0.004, "the pause menu does not hold her up: %.1f s from nothing to everything" % took)
	# where everything comes together it is the same, at the loudness in the settings, or nothing. That changes where a portion ends, not where it was mixed ahead
	var steps_ := []; var w := 0.0
	for from in range(BIT - Reel.AHEAD, n - BIT, BIT):
		var zy := 0.0; var yy := 0.0; for i in range(from, from + BIT, 3): zy += z[i].dot(y[i]); yy += y[i].dot(y[i])
		var k := zy / maxf(yy, 1e-12); for i in range(from, from + BIT, 7): w = maxf(w, (z[i] - y[i] * k).length())
		k = snappedf(k, 0.001); if steps_.is_empty() or steps_[-1] != k: steps_.append(k)
	facts.loudness = steps_; check(str(steps_) == "[0.7, 0.0, 0.7, 0.35, 0.0, 0.35]" and w < 0.000001, "where everything comes together it is just that, at the loudness in the settings or not at all, and after M it goes on where it would have been: %s (off by %s)" % [str(steps_), String.num_scientific(w)])


# ---- without the layers ------------------------------------------------------------------------------------------------------
func hear_fallback() -> void:
	var t := theme(); t.layers = t.layers.duplicate(true); t.layers[2].file = "res://assets/music/adaptive/nobody.wav"; await world(); it = Music.a; tune = it.stream; check(Music.song == null and tune == Music.stream(t) and Music.starts == 1, "one layer is missing: the recording in one piece"); var s := main.ship; await stand(h, s.gangway(0)); await secs(1.0); var start := SEAM - 5.5; seek(start); look(); await secs(0.3); var guess := S(it.get_playback_position() - start)
	reel = Reel.new([["Music", 0], ["Music", -1]]); await when_at(SEAM - 2.5); await by_hand(KEY_E); check(h.ship == s, "E: aboard"); await until(func() -> bool: return rounds == 1, 10.0); await secs(3.0); await by_hand(KEY_E); await secs(2.0); check(h.ship == null, "E: ashore"); reel.mark("below"); main.deep.hunt(h).drop_in(); await until(func() -> bool: return h.state == Human.SWIM, 6.0); await secs(5.0); reel.mark("up"); main.deep.hunt(h).quit(); await secs(6.0); check(same() and back == 0 and rounds == 1, "one start, and round once by itself"); cut("in one piece", 20.0)
	var r := reel; reel = null; var x: PackedVector2Array = r.got[0]; var y: PackedVector2Array = r.got[1]; var n := x.size(); var d := place(x, start, guess, 1.0, 1.0); if not check(d > NOWHERE, "it is clear to the sample where in the song that was"): return
	rewind(start, d); ahead(n); check(apart(x, whole) < fine, "it is the recording from beginning to end, over the jump, aboard and ashore, sample by sample"); check(x.slice(0, r.marks.below) == y.slice(0, r.marks.below), "in the open not one bit is changed"); muffled("in the whale", x, y, r.marks.up); check(x.slice(n - S(1.0)) == y.slice(n - S(1.0)), "and out again")
