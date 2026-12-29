extends Node
## Music (autoload). Every area that has no recording of its own gets the theme, and the theme goes on without a break from one area to the next.
## The theme comes in layers: guitar and bass, the rest of the band, and the singer. That is the recording itself, taken apart, and all of it runs on one clock from beginning to end. play_as() only turns the layers up and down, and says whether the music is heard from below. Conductor decides when.
## Another world can have music of its own (visit()). While anybody is in there it plays for the whole screen, and ours stands still and goes on from that spot afterwards.
## The game makes and fetches no music: data/music.json says which recordings there are, whose they are, and where they loop.

const FADE := 3.0
const NIGHT := -60.0			# decibels: as good as silent
const OPEN := 0.4995			# of the mixing rate: as high as a low-pass can go and still be steady. The higher it is, the less one hears of its being put in
var a: AudioStreamPlayer		# what is playing, or on its way in
var b: AudioStreamPlayer		# what is on its way out
var c: AudioStreamPlayer		# what plays in another world
var zone := ""
var now := {}					# the entry of data/music.json that is playing
var spot := 0
var starts := 0				# how often anything was started, for the tests
var _want := ""
var _hold := 0.0
var _heard := {}				# recordings whose beginning has been played: they come back in where the loop begins
var _ready_made := {}			# file -> the stream, with its loop set
var song: AudioStreamSynchronized		# the theme in its layers, or nothing if it plays in one piece
var layers := {}				# layer -> how much of it is heard just now, 1 being as in the recording
var through := ""				# what the music is heard through: a name from data/music.json, or nothing
var cut := Fader.new()			# how high it still goes, as the logarithm of hertz, because that is how ears count
var dip := Fader.new()			# and how much quieter it is, in decibels
var _asked := {}				# layer -> how much of it there should be
var _apart := {}				# file -> the recording taken apart
var _low := AudioEffectLowPassFilter.new()
var _soft := AudioEffectAmplify.new()
var elsewhere := ""				# the other world whose music is wanted: a name from data/music.json, or nothing for our own
var gone := Fader.new()			# how far it is on its way there: at 0 there is only our own music, at 1 only the other world's
var _where := ""				# whose music c has
var _less := 0.0				# how much quieter ours is because of that, in decibels
var _shut := false				# the low-pass is in the way. Otherwise it is taken out, and the music comes through untouched


## Something that is turned up or down slowly. It always sets out from where it is, so that changing one's mind halfway is not a jump.
class Fader:
	var at := 0.0
	var from := 0.0
	var to := 0.0
	var way := 1.0				# how much of the way is done
	func aim(x: float) -> void: if x != to: from = at; to = x; way = 0.0
	func put(x: float) -> void: at = x; from = x; to = x; way = 1.0
	func move(part: float) -> void: if way < 1.0: way = minf(way + part, 1.0); at = lerpf(from, to, smoothstep(0.0, 1.0, way)) if way < 1.0 else to


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS		# it plays on behind the pause menu, so that one hears what the volume does
	for n in ["Music", "SFX", "Score"]: if AudioServer.get_bus_index(n) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	a = AudioStreamPlayer.new(); b = AudioStreamPlayer.new(); c = AudioStreamPlayer.new()
	for p: AudioStreamPlayer in [a, b, c]: p.bus = "Score" if p == c else "Music"; p.volume_db = NIGHT; add_child(p)		# what is heard through the street is only ours. So the other one goes another way, and never through the low-pass
	_low.db = AudioEffectFilter.FILTER_12DB; _low.resonance = 0.7071; for e: AudioEffect in [_low, _soft]: AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), e)		# on this bus only: a splash in the drains is as clear as ever
	for t: Variant in Data.music.get("worlds", {}).values(): if t is Dictionary and _there([t]).size(): stream(t)		# the music of the other worlds right at the beginning, while nothing is playing: 33 million bytes at once hold up everybody at the mixer, and on the doorstep one would have heard that. And one after the other, see MuseBlock.stock
	cut.put(log(_open())); _let(_shut); play_as(everyday("headland"), 0.0)
	volumes(); Bus.settings_changed.connect(volumes); Bus.area_entered.connect(func(id: String, _n: String) -> void: ask(id))


func _exit_tree() -> void:
	for p: AudioStreamPlayer in [a, b, c]: p.stop(); p.stream = null


func volumes() -> void:
	var s: Dictionary = Save.state.settings
	for n in ["Music", "Score"]: var m := AudioServer.get_bus_index(n); AudioServer.set_bus_volume_db(m, linear_to_db(maxf(s.music, 0.0001))); AudioServer.set_bus_mute(m, s.mute)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(s.sfx, 0.0001)))


## M on the keyboard: quiet, or not.
func hush() -> bool: var s: Dictionary = Save.state.settings; s.mute = not s.mute; Bus.settings_changed.emit(); Save.touch(); return s.mute


## From the title picture on.
func begin() -> void: if now.is_empty(): _follow()


## Areas have to last for two seconds before the music thinks about following, so that walking along a border does not flip it back and forth.
func ask(id: String) -> void: _want = id; _hold = 2.0


func _process(dt: float) -> void:
	if _want != "" and _want != zone and gone.at == 0.0:		# as long as ours is not all there is to hear, it stays the way it was
		_hold -= dt; if _hold <= 0.0: zone = _want; _follow()
	if a.playing and not now.is_empty() and a.get_playback_position() >= _end(now, a.stream) - FADE and tracks().size() > 1: _start(spot + 1)		# an area with several recordings plays one after the other
	var was := _less; _cross(minf(dt, 0.05)); a.volume_db = move_toward(a.volume_db - was, 0.0, dt * -NIGHT / FADE) + _less; b.volume_db = move_toward(b.volume_db - was, NIGHT, dt * -NIGHT / FADE) + _less
	if b.playing and b.volume_db <= NIGHT + 1.0: b.stop()
	_mix(minf(dt, 0.05))		# after a hitch it goes on from where it was


## What can be played here: the area's own recordings, or else the theme.
func tracks() -> Array:
	var own := _there(Data.music.get("zones", {}).get(zone, [])); return own if own.size() else _there(Data.music.get("everywhere", []))
func _there(list: Array) -> Array: return list.filter(func(t: Dictionary) -> bool: return _ready_made.has(t.file) or ResourceLoader.exists(t.file))


## A new area. If what is playing belongs here as well, it is left alone.
func _follow() -> void:
	var list := tracks(); for i in list.size(): if not now.is_empty() and a.playing and list[i].file == now.file: spot = i; now = list[i]; return
	_start(0)


func _start(i: int) -> void:
	var list := tracks(); var t := a; a = b; b = t; now = {}; song = null
	if list.is_empty(): return
	spot = i % list.size(); now = list[spot]; song = layered(now); a.stream = song if song else stream(now); a.volume_db = (NIGHT if b.playing else 0.0) + _less; a.play(float(now.get("loop_begin", 0)) / float(now.get("rate", 48000)) if _heard.has(now.file) else 0.0); _heard[now.file] = true; starts += 1
	_mix(0.0 if b.playing else INF)		# out of silence there is nothing to fade from


# ---- another world ---------------------------------------------------------------------------------------------------------
## Somebody at this screen is in another world (a name under 'worlds' in data/music.json), or nobody is any more. There is one music for everybody: the other world's comes in while ours goes out, never the one on top of the other. However often this is called, and however often somebody changes their mind in the doorway, it sets out from where it is.
func visit(name_: String) -> void: if name_ != elsewhere: elsewhere = name_ if _there([Data.music.get("worlds", {}).get(name_, { "file": "" })]).size() else ""


## One step on the way there, or back. The two of them together are always about as loud as one. Whatever nobody can hear stands still, and goes on from there the next time.
func _cross(dt: float) -> void:
	var all: Dictionary = Data.music.get("worlds", {}); if elsewhere != "" and _where != elsewhere and gone.at == 0.0 and _ready_made.get(all[elsewhere].file) != null: c.stream = _ready_made[all[elsewhere].file]; c.play(); _where = elsewhere
	gone.aim(1.0 if elsewhere != "" and _where == elsewhere else 0.0); gone.move(dt / float(all.get("seconds", 4.5))); _less = _db(cos(gone.at * PI * 0.5)); c.volume_db = _db(sin(gone.at * PI * 0.5)); _still(a, gone.at == 1.0); _still(c, gone.at == 0.0)
static func _db(x: float) -> float: return maxf(linear_to_db(maxf(x, 0.0)), NIGHT)
static func _still(p: AudioStreamPlayer, on: bool) -> void: if p.stream_paused != on and (p.playing or p.stream_paused): p.stream_paused = on


# ---- how it is played ----------------------------------------------------------------------------------------------------
## How the theme should sound from now on: how much of the arrangement, how much of the singer, and what it is heard through. It gets there in a few seconds, from wherever it is. Nothing starts again, however often this is called.
func play_as(arrangement: float, opera: float, through_ := "") -> void:
	_asked = { "arrangement": arrangement, "opera": opera }; if through_ == through: return
	through = through_; var m: Dictionary = Data.music.get("mix", {}).get("through", {}).get(through, {}); var new := not _shut; if new: cut.put(log(_open()))
	cut.aim(log(float(m.hz)) if m.has("hz") else log(_open())); dip.aim(float(m.get("db", 0.0))); if new: cut.way = -0.03		# the low-pass is put in wide open, and only begins to close a tenth of a second later. Otherwise one could hear it arrive where the sound is mixed in large portions


## How much of the arrangement there is in an area, on foot. And what there is aboard the ship and in the air. And what lets most of the music through.
func everyday(id: String) -> float: var m: Dictionary = Data.music.get("mix", {}); return m.get("areas", {}).get(id, m.get("elsewhere", 0.25))
func aboard() -> Dictionary: return Data.music.get("mix", {}).get("aboard", { "arrangement": 1.0, "opera": 1.0 })
func clearest(list: Array) -> String: var all: Dictionary = Data.music.get("mix", {}).get("through", {}); return list.reduce(func(x: String, y: String) -> String: return y if all.get(y, {}).get("hz", 0) > all.get(x, {}).get("hz", 0) else x)


## What is wanted of a layer at this spot of the recording. The guitar and the bass are always there; where they rest, somebody else has to play.
func _wanted(id: String, here: float) -> float:
	var x: float = _asked.get(id, 1.0); for r: Dictionary in now.get("rests", []): if here >= r.from and here < r.to: x = maxf(x, r.get(id, 0.0))
	return x


## One step on the way from how it sounds to how it should sound.
func _mix(dt: float) -> void:
	var part: float = dt / float(Data.music.get("mix", {}).get("seconds", 4.0)); var list: Array = now.layers if song else []; var here := a.get_playback_position() * float(now.get("rate", 48000))
	for i in list.size():
		var id: String = list[i].id; if not layers.has(id): layers[id] = Fader.new()
		var s: Fader = layers[id]; s.aim(_wanted(id, here)); s.move(part); song.set_sync_stream_volume(i, linear_to_db(s.at))
	cut.move(part); dip.move(part); _low.cutoff_hz = minf(exp(cut.at), _open()); _soft.volume_db = dip.at
	if (through != "" or cut.way < 1.0) != _shut: _let(not _shut)


func _open() -> float: return OPEN * AudioServer.get_mix_rate()
## Puts the low-pass in, or takes it out. Both only happen while it is wide open.
func _let(shut: bool) -> void:
	_shut = shut; var m := AudioServer.get_bus_index("Music"); for i in AudioServer.get_bus_effect_count(m): if AudioServer.get_bus_effect(m, i) == _low: AudioServer.set_bus_effect_enabled(m, i, shut)


static func _end(t: Dictionary, s: AudioStream) -> float: return float(t.loop_end) / float(t.rate) if t.get("loop_end", 0) > 0 else s.get_length()


## The recording, set to go round by itself. The engine jumps back on the exact sample; nobody has to watch the clock.
func stream(t: Dictionary) -> AudioStream:
	if not _ready_made.has(t.file): _ready_made[t.file] = _going_round(t)
	return _ready_made[t.file]
static func _going_round(t: Dictionary) -> AudioStream:
	var s: AudioStream = load(t.file); var from := int(t.get("loop_begin", 0)); var to := int(t.get("loop_end", 0))
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD; var each := (2 if s.stereo else 1) * (2 if s.format == AudioStreamWAV.FORMAT_16_BITS else 1); var long: int = s.data.size() / each; s.loop_begin = from; s.loop_end = to if to > 0 else long
		# Before it jumps, Godot 4.8 plays the one sample at loop_end as well. When the file ends exactly there, that would be a sample out of nowhere: a tick. So the first sample of the loop stands there, in memory only.
		if s.loop_end >= long and s.format in [AudioStreamWAV.FORMAT_8_BITS, AudioStreamWAV.FORMAT_16_BITS]: var d: PackedByteArray = s.data; d.append_array(d.slice(s.loop_begin * each, (s.loop_begin + 1) * each)); s.data = d
	elif s is AudioStreamOggVorbis or s is AudioStreamMP3: s.loop = true; s.loop_offset = float(from) / float(t.get("rate", 48000))
	return s


## The same recording in its layers, or nothing if it has none, or if one of them is missing or is not exactly as long and as it should be: then the recording plays in one piece, as it always did.
## The layers are started by the engine in the same moment, and go round by themselves on the same sample. There is no second clock that could run away from the first.
func layered(t: Dictionary) -> AudioStreamSynchronized:
	if _apart.has(t.file): return _apart[t.file]
	var list: Array = t.get("layers", []); var parts := []; var s: AudioStreamSynchronized = null
	for l: Dictionary in list: if ResourceLoader.exists(l.file): var p := stream(t.merged({ "file": l.file }, true)); if _fits(p, t): parts.append(p)
	if list.size() and parts.size() == list.size(): s = AudioStreamSynchronized.new(); s.stream_count = parts.size(); for i in parts.size(): s.set_sync_stream(i, parts[i])
	elif list.size(): push_warning("The layers of %s are not complete: it plays in one piece." % t.title)
	_apart[t.file] = s; return s
static func _fits(p: AudioStream, t: Dictionary) -> bool: return p is AudioStreamWAV and p.format == AudioStreamWAV.FORMAT_16_BITS and p.stereo and p.mix_rate == int(t.rate) and roundi(p.get_length() * p.mix_rate) == int(t.loop_end) + 1		# and the one sample for the jump
