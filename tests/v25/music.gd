extends "res://tests/run_tests.gd"
## The music of The Unplace: which of the two is heard when, and how the one makes room for the other. No picture and no loudspeaker is needed.
##   Godot --headless --fixed-fps 60 --path . res://tests/v25/music.tscn -- --test-save --only unplace_music

const IN := Unplace.AT + Vector3.UP
# what somebody writes down who watches both volumes in every picture
var looking := false
var jump := 0.0					# the most that either of them changed from one picture to the next (1: from silent to as loud as it is)
var least := 9.0				# how loud the two of them were together, at the least and at the most (1: as loud as one of them alone)
var most := 0.0
var _was := Vector2.ZERO


func ours() -> float: return db_to_linear(Music.a.volume_db) if Music.a.playing else 0.0
func theirs() -> float: return db_to_linear(Music.c.volume_db) if Music.c.playing else 0.0
func look() -> void: looking = true; jump = 0.0; least = 9.0; most = 0.0; _was = Vector2(ours(), theirs())
func _process(_dt: float) -> void: if looking: var v := Vector2(ours(), theirs()); jump = maxf(jump, maxf(absf(v.x - _was.x), absf(v.y - _was.y))); least = minf(least, v.length()); most = maxf(most, v.length()); _was = v
func gentle() -> bool: looking = false; return jump < 0.012 and least > 0.99 and most < 1.01
func how() -> String: return "at most %.4f a picture, together %.3f to %.3f" % [jump, least, most]

func until(what: Callable, s: float) -> bool:
	for i in int(s * 60.0):
		if what.call(): return true
		await get_tree().process_frame
	return what.call()
func real(ms: int) -> void: var t := Time.get_ticks_msec(); while Time.get_ticks_msec() - t < ms: await get_tree().process_frame
func there() -> bool: return Music.gone.at == 1.0 and Music.c.playing and Music.c.volume_db == 0.0 and not Music.a.playing and Music.a.stream_paused and not Music.b.playing
func back() -> bool: return Music.gone.at == 0.0 and Music.a.playing and Music.a.volume_db == 0.0 and not Music.c.playing and not Music.b.playing
func layers() -> Array: return Music.layers.values().map(func(f: Music.Fader) -> float: return snappedf(f.at, 0.001)) + [Music.through]
func home() -> void:			# on the lawn, a minute into the song: the opening is behind it, and nothing is on its way any more
	await put(96, 50); await until(back, 20.0); Music.a.seek(60.0); await ticks(20); await until(func() -> bool: return Music.zone == "headland" and Music.layers.values().all(func(f: Music.Fader) -> bool: return f.way >= 1.0), 20.0)
## Does the song stand still? The engine needs one more portion of sound to stop, and that is all it gets.
func waits(at: float) -> bool: return absf(Music.a.get_playback_position() - at) < 0.05
func bus(n: String) -> int: return AudioServer.get_bus_index(n)
## What really comes out on the way to the loudspeaker, for a third of a second.
func loud(n: String) -> float:
	var ear := AudioEffectCapture.new(); ear.buffer_length = 1.0; AudioServer.add_bus_effect(bus(n), ear); await real(120); ear.clear_buffer(); await real(330); var got := ear.get_buffer(ear.get_frames_available()); var sum := 0.0; for v in got: sum += v.length_squared()
	for i in range(AudioServer.get_bus_effect_count(bus(n)) - 1, -1, -1): if AudioServer.get_bus_effect(bus(n), i) == ear: AudioServer.remove_bus_effect(bus(n), i)
	return sqrt(sum / got.size()) if got.size() > 4800 else -1.0


## Made to go round, and the paper about it speaks of this very file. The engine plays over the seam, and every sample is the one that belongs there.
func test_unplace_music_score_is_whole() -> void:
	var t: Dictionary = Data.music.worlds.unplace; var s: AudioStreamWAV = Music._going_round(t); var n: int = t.loop_end; ok(s.format == AudioStreamWAV.FORMAT_16_BITS and s.stereo and s.mix_rate == 48000 and s.loop_mode == AudioStreamWAV.LOOP_FORWARD and s.loop_begin == 0 and s.loop_end == n and s.data.size() == n * 4 + 4, "48 kHz, stereo, 16 bits, and goes round from end to beginning")
	var paper := "res://licenses/unplace-score.md"; if FileAccess.file_exists(paper): ok(FileAccess.get_file_as_string(paper).contains(FileAccess.get_sha256(t.file)), "it is the one that the paper speaks of")		# an exported game has its papers beside it, and the recording only as Godot keeps it
	var d := s.data; var p := s.instantiate_playback(); p.start((n - 4800 + 0.5) / 48000.0); var out := p.mix_audio(1.0, 9602); var wrong := 0
	for i in range(2, out.size()): var q := (n - 4800 + i - 2) % n; if maxf(absf(out[i].x - d.decode_s16(q * 4) / 32767.0), absf(out[i].y - d.decode_s16(q * 4 + 2) / 32767.0)) > 0.0001: wrong += 1
	ok(wrong == 0, "no seam (%d samples wrong)" % wrong); note("%.1f s" % (n / 48000.0))


func test_unplace_music_in_and_out() -> void:
	await home(); var song := Music.a; var tune := song.stream; var runs := Music.starts; var was := layers(); look(); h.put(IN); ok(await until(func() -> bool: return Music.gone.at > 0.0, 60.0), "somebody comes in, and it begins"); var f := Engine.get_process_frames(); ok(await until(there, 8.0), "the score is alone, and as loud as it is"); var s := (Engine.get_process_frames() - f) / 60.0; ok(s > 4.0 and s < 5.0, "after %.1f s" % s)
	ok(gentle(), "nothing jumps, and there is no hole: " + how()); var at := song.get_playback_position(); ok(at >= 60.0 and at < 90.0, "the song has stopped at %.2f s" % at); ok(Music.c.bus == &"Score" and AudioServer.get_bus_effect_count(bus("Score")) == 0, "no low-pass is in the way of the score")
	Music.c.seek(20.0); var x: float = await loud("Score"); var y: float = await loud("Music"); ok(x > 0.01 and y >= 0.0 and y < 0.00001, "and that is what comes out (score %.3f, song %.6f)" % [x, y]); ok(waits(at), "the song waits where it is")
	look(); await put(96, 50); ok(await until(back, 9.0), "out again: the song is alone"); ok(gentle(), "just as gently: " + how()); var now_ := song.get_playback_position(); ok(Music.a == song and song.stream == tune and Music.starts == runs and now_ >= at - 0.05 and now_ < at + 12.0, "it goes on from its place (%.2f, then %.2f) and was never started again" % [at, now_])
	await ticks(60); ok(layers() == was and Music._less == 0.0, "with its layers as before %s" % str(was)); at = Music.c.get_playback_position(); h.put(IN); ok(await until(there, 9.0) and Music.c.get_playback_position() >= at - 0.05, "and the score goes on from its place as well"); note("%.1f s; %s" % [s, how()])


## Somebody cannot decide.
func test_unplace_music_in_the_doorway() -> void:
	await home(); var song := Music.a; var runs := Music.starts; look(); h.put(IN); await ticks(12); await put(96, 50); await ticks(120); ok(Music.gone.at == 0.0 and jump == 0.0, "a glance behind the door changes nothing"); var ins := true; var turned := []
	for s: float in [1.4, 1.2, 0.9, 2.6, 3.1, 0.8, 1.7]: h.put(IN if ins else main._on_ground(96, 50)); ins = not ins; await ticks(int(s * 120.0)); turned.append(snappedf(Music.gone.at, 0.01))
	ok(turned.any(func(v: float) -> bool: return v > 0.1 and v < 0.9), "it turned round halfway: %s" % str(turned)); ok(await until(there, 9.0), "inside at last"); await home(); ok(back() and gentle(), "and outside. All that time nothing jumped: " + how()); ok(Music.a == song and Music.starts == runs, "and the song was never started again"); note(str(turned))


func test_unplace_music_for_two() -> void:
	await home(); var song := Music.a; var runs := Music.starts; look(); main.duo.start(); await ticks(20); var g := main.duo.guest; g.puppet = { "move": Vector3.ZERO }; ok(back(), "two of them outside: the song"); g.put(IN); ok(await until(there, 9.0), "one of them is in there: the score, for the whole screen"); var at := song.get_playback_position()
	Bus.area_entered.emit("old_town", "old_town"); await ticks(400); ok(there() and waits(at) and Music.starts == runs, "the other one walks into town, and the song still waits"); h.put(IN); await ticks(90); g.put(main._on_ground(96, 50)); await ticks(240); ok(there(), "one comes in and the other one goes out: the same score")
	await put(96, 50); ok(await until(back, 9.0), "nobody is in there any more: the song"); h.put(IN); await until(there, 9.0); main.duo.stop(); await ticks(120); ok(there(), "somebody leaves who was outside: nothing changes"); main.duo.start(); g = main.duo.guest; g.puppet = { "move": Vector3.ZERO }; await ticks(120); ok(there(), "somebody joins in")
	await put(96, 50); g.put(IN); await ticks(60); ok(await until(there, 9.0), "one follows the other"); main.duo.stop(); ok(await until(back, 9.0), "whoever was still in there has stopped playing: the song"); ok(gentle() and Music.a == song and Music.starts == runs, "one song and one score, never the one on top of the other: " + how()); Music.ask("headland")


func test_unplace_music_loudness_and_pause() -> void:
	var s: Dictionary = Save.state.settings; var old: float = s.music; await home(); h.put(IN); await until(there, 60.0); var heard := []
	for q: Array in [[1.0, false], [0.5, false], [0.0, false], [1.0, true]]: s.music = q[0]; s.mute = q[1]; Bus.settings_changed.emit(); Music.c.seek(100.0); heard.append(await loud("Master")); ok(Music.c.playing and AudioServer.is_bus_mute(bus("Score")) == q[1] and AudioServer.get_bus_volume_db(bus("Score")) == AudioServer.get_bus_volume_db(bus("Music")), "the score goes by the same setting as the song: %s" % str(q))
	ok(heard[0] > 0.03 and absf(heard[1] / heard[0] - 0.5) < 0.1 and heard[2] >= 0.0 and heard[2] < 0.0005 and heard[3] >= 0.0 and heard[3] < 0.00001, "half is half, off is off, mute is mute %s" % str(heard.map(func(v: float) -> float: return snappedf(v, 0.0001)))); press_key(KEY_M); await ticks(4); ok(not s.mute and not AudioServer.is_bus_mute(bus("Score")), "M brings it back"); s.music = old; Bus.settings_changed.emit()
	var at := Music.c.get_playback_position(); main.ui.pause(); await real(400); ok(get_tree().paused and there() and Music.c.get_playback_position() > at + 0.3, "it plays on behind the pause menu"); main.ui.close(); await put(96, 50); await until(func() -> bool: return Music.gone.at < 0.8, 5.0); main.ui.pause(); ok(await until(back, 9.0) and get_tree().paused, "and a change that was under way is finished there"); main.ui.close(); await ticks(4); ok(back(), "the song"); note(str(heard.map(func(v: float) -> float: return snappedf(v, 0.0001))))
