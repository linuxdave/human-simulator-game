extends Node
## Music (autoload). Every area that has no recording of its own gets the theme, and the theme goes on without a break from one area to the next.
## The game makes and fetches no music: data/music.json says which recordings there are, whose they are, and where they loop.

const FADE := 3.0
const NIGHT := -60.0			# decibels: as good as silent
var a: AudioStreamPlayer		# what is playing, or on its way in
var b: AudioStreamPlayer		# what is on its way out
var zone := ""
var now := {}					# the entry of data/music.json that is playing
var spot := 0
var starts := 0				# how often anything was started, for the tests
var _want := ""
var _hold := 0.0
var _heard := {}				# recordings whose beginning has been played: they come back in where the loop begins
var _ready_made := {}			# file -> the stream, with its loop set


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS		# it plays on behind the pause menu, so that one hears what the volume does
	for n in ["Music", "SFX"]: if AudioServer.get_bus_index(n) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	a = AudioStreamPlayer.new(); b = AudioStreamPlayer.new()
	for p: AudioStreamPlayer in [a, b]: p.bus = "Music"; p.volume_db = NIGHT; add_child(p)
	volumes(); Bus.settings_changed.connect(volumes); Bus.area_entered.connect(func(id: String, _n: String) -> void: ask(id))


func _exit_tree() -> void: for p: AudioStreamPlayer in [a, b]: p.stop(); p.stream = null


func volumes() -> void:
	var s: Dictionary = Save.state.settings
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(s.music, 0.0001))); AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(s.sfx, 0.0001))); AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), s.mute)


## M on the keyboard: quiet, or not.
func hush() -> bool: var s: Dictionary = Save.state.settings; s.mute = not s.mute; Bus.settings_changed.emit(); Save.touch(); return s.mute


## From the title picture on.
func begin() -> void: if now.is_empty(): _follow()


## Areas have to last for two seconds before the music thinks about following, so that walking along a border does not flip it back and forth.
func ask(id: String) -> void: _want = id; _hold = 2.0


func _process(dt: float) -> void:
	if _want != "" and _want != zone:
		_hold -= dt; if _hold <= 0.0: zone = _want; _follow()
	if a.playing and not now.is_empty() and a.get_playback_position() >= _end(now, a.stream) - FADE and tracks().size() > 1: _start(spot + 1)		# an area with several recordings plays one after the other
	a.volume_db = move_toward(a.volume_db, 0.0, dt * -NIGHT / FADE); b.volume_db = move_toward(b.volume_db, NIGHT, dt * -NIGHT / FADE)
	if b.playing and b.volume_db <= NIGHT + 1.0: b.stop()


## What can be played here: the area's own recordings, or else the theme.
func tracks() -> Array:
	var own := _there(Data.music.get("zones", {}).get(zone, [])); return own if own.size() else _there(Data.music.get("everywhere", []))
func _there(list: Array) -> Array: return list.filter(func(t: Dictionary) -> bool: return _ready_made.has(t.file) or ResourceLoader.exists(t.file))


## A new area. If what is playing belongs here as well, it is left alone.
func _follow() -> void:
	var list := tracks(); for i in list.size(): if not now.is_empty() and a.playing and list[i].file == now.file: spot = i; now = list[i]; return
	_start(0)


func _start(i: int) -> void:
	var list := tracks(); var t := a; a = b; b = t; now = {}
	if list.is_empty(): return
	spot = i % list.size(); now = list[spot]; a.stream = stream(now); a.volume_db = NIGHT if b.playing else 0.0; a.play(float(now.get("loop_begin", 0)) / float(now.get("rate", 48000)) if _heard.has(now.file) else 0.0); _heard[now.file] = true; starts += 1


static func _end(t: Dictionary, s: AudioStream) -> float: return float(t.loop_end) / float(t.rate) if t.get("loop_end", 0) > 0 else s.get_length()


## The recording, set to go round by itself. The engine jumps back on the exact sample; nobody has to watch the clock.
func stream(t: Dictionary) -> AudioStream:
	if _ready_made.has(t.file): return _ready_made[t.file]
	var s: AudioStream = load(t.file); var from := int(t.get("loop_begin", 0)); var to := int(t.get("loop_end", 0))
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD; var each := (2 if s.stereo else 1) * (2 if s.format == AudioStreamWAV.FORMAT_16_BITS else 1); var long: int = s.data.size() / each; s.loop_begin = from; s.loop_end = to if to > 0 else long
		# Before it jumps, Godot 4.8 plays the one sample at loop_end as well. When the file ends exactly there, that would be a sample out of nowhere: a tick. So the first sample of the loop stands there, in memory only.
		if s.loop_end >= long and s.format in [AudioStreamWAV.FORMAT_8_BITS, AudioStreamWAV.FORMAT_16_BITS]: var d: PackedByteArray = s.data; d.append_array(d.slice(s.loop_begin * each, (s.loop_begin + 1) * each)); s.data = d
	elif s is AudioStreamOggVorbis or s is AudioStreamMP3: s.loop = true; s.loop_offset = float(from) / float(t.get("rate", 48000))
	_ready_made[t.file] = s; return s
