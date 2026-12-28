class_name NibbleNoise extends Node
## What New Nibbling sounds like: the fountain, the traffic by the kerb, birds in the park by day and crickets by night, water at the quay, many voices on the market, and now and then a horn far away. As loud as it is near to whoever is nearest.

const BEDS := { "city_fountain": [-10.0, 6.0, 55.0], "city_traffic": [-19.0, 7.0, 90.0], "city_birds": [-15.0, 4.0, 45.0], "city_crickets": [-19.0, 4.0, 45.0], "city_quay": [-13.0, 7.0, 70.0], "city_crowd": [-19.0, 12.0, 60.0], "city_vent": [-19.0, 2.0, 16.0] }		# decibels close by, how close that is, and where it has died away
var fun: NibbleFun
var beds := {}					# name -> [player or null, decibels now]
var own: Array[Dictionary] = []	# what belongs to one thing, as long as it is there
var _market := PackedVector3Array()
var _vents := PackedVector3Array()
var _well := Vector3.ZERO
var _next := 5.0
var _tick := 0
var _far := {}


func setup(f: NibbleFun) -> void:
	fun = f; _well = MuseCityPlan.world(MuseCityPlan.read().fountain, MuseCityConfig.WALK_Y + 1.0); for k: String in fun.plan.spots: if k.begins_with("stall_"): for q: Array in fun.plan.spots[k]: _market.append(Vector3(q[0], q[1], q[2]))
	for q: Array in fun.plan.steam: _vents.append(Vector3(q[0], q[1], q[2]))
	for k: String in BEDS: beds[k] = [_player(k), -80.0]; _far[k] = INF
func _player(id: String) -> AudioStreamPlayer:
	if DisplayServer.get_name() == "headless": return null
	var s := (load("res://assets/sounds/%s.ogg" % id) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis; s.loop = true; var p := AudioStreamPlayer.new(); p.stream = s; p.bus = "SFX"; p.volume_db = -80.0; add_child(p); return p
## A sound that stays with one thing until that is gone, or until it says that it wants to be quiet (meta "quiet").
func bed(thing: Node3D, id: String, db: float, near: float, far: float) -> void: own.append({ "at": thing, "p": _player(id), "db": db, "near": near, "far": far, "now": -80.0 })


static func fall(db: float, near: float, far: float, d: float) -> float: return -80.0 if d > far else db - 20.0 * log(maxf(d, near) / near) / log(10.0) - 30.0 * smoothstep(far * 0.6, far, d)
static func _least(p: Vector3, list: PackedVector3Array) -> float:
	var d := INF; for q in list: d = minf(d, p.distance_squared_to(q))
	return sqrt(d)
func _ears() -> Array[Vector3]:
	var out: Array[Vector3] = []; for h in Human.all: if is_instance_valid(h): out.append(h.camera.cam.global_position if h.camera and h.camera.cam else h.global_position)
	return out


func _process(dt: float) -> void:
	_tick += 1; var ears := _ears(); if _tick % 6 == 0: _measure(ears)
	for k: String in beds:
		var b: Array = BEDS[k]; var now: Array = beds[k]; now[1] = move_toward(now[1], fall(b[0], b[1], b[2], _far[k]) if fun.main.playing else -80.0, 45.0 * dt); _turn(now[0], now[1])
	for o: Dictionary in own.duplicate():
		if not is_instance_valid(o.at):
			if o.p: o.p.queue_free()
			own.erase(o); continue
		var d := INF; for e in ears: d = minf(d, e.distance_to(o.at.global_position))
		o.now = move_toward(o.now, -80.0 if o.at.has_meta("quiet") or not fun.main.playing else fall(o.db, o.near, o.far, d), 70.0 * dt); _turn(o.p, o.now)
	_next -= dt; if _next < 0.0 and fun.main.playing: _next = randf_range(6.0, 17.0); _once(ears)
func _turn(p: AudioStreamPlayer, db: float) -> void:
	if p == null: return
	p.volume_db = db; var on := db > -62.0; if on != p.playing: p.playing = on


func _measure(ears: Array[Vector3]) -> void:
	for k: String in _far: _far[k] = INF
	var hour: float = fun.main.world.mood.hour; var day := hour > 5.2 and hour < 20.6; var cold := Winter.season() if String(Save.state.settings.get("snow", "auto")) == "auto" else String(Save.state.settings.get("snow", "auto")) == "on"
	for e in ears:
		var edge := MuseCityConfig.shore(e); if edge < -90.0: continue
		var high := maxf(e.y - MuseCityConfig.WALK_Y - 2.0, 0.0); var park := DressPark.inside(e.x, e.z); var into := lerpf(46.0, 0.0, clampf(park / 9.0, 0.0, 1.0)); _far.city_fountain = minf(_far.city_fountain, e.distance_to(_well)); _far.city_crowd = minf(_far.city_crowd, _least(e, _market)); _far.city_vent = minf(_far.city_vent, _least(e, _vents))
		_far.city_quay = minf(_far.city_quay, Vector2(maxf(absf(edge) - 1.0, 0.0), high).length()); if day or park <= 0.0: _far.city_traffic = minf(_far.city_traffic, Vector2(maxf(MuseCityConfig.kerb(e), 0.0) * 1.4 + (0.0 if day else 14.0), high * 0.8).length())
		if not cold: var k := "city_birds" if day else "city_crickets"; _far[k] = minf(_far[k], Vector2(into, high * 0.7).length())


## Now and then something further away.
func _once(ears: Array[Vector3]) -> void:
	if ears.is_empty(): return
	var e: Vector3 = ears[randi() % ears.size()]; var edge := MuseCityConfig.shore(e); if edge < -60.0: return
	var a := randf() * TAU; var at := e + Vector3(sin(a), 0, cos(a)) * randf_range(28.0, 70.0); var hour: float = fun.main.world.mood.hour
	if edge < 45.0 and randf() < 0.55: Sfx.play("dump_gull", at + Vector3.UP * 14.0, -6.0, randf_range(0.9, 1.2)); return
	if hour < 6.0 or hour > 22.0: Sfx.play(["city_meow", "city_woof", "city_horn"][randi() % 3], at, -12.0, randf_range(0.85, 1.1)); return
	Sfx.play(["city_horn", "city_ring", "city_woof", "city_coo", "city_horn"][randi() % 5], at, -9.0, randf_range(0.85, 1.15))
