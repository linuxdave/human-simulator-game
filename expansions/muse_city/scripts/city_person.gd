class_name MuseCitizen extends Person
## Somebody who lives in the city: like the people of the town, but they know the pavements, the crossings, the benches and the café chairs (MuseCrowd).
const OFTEN := ["wait", "look", "phone"]
var city: MuseCrowd
var ring := 0						# the way they are on (MuseCrowd.ways)
var at_ := 0.0						# how far along it
var way_ := 1						# 1: with the houses on the left
var cross := {}						# which steps of the walk lead over stripes -> which crossing
var lost := true					# waits, unseen, to turn up somewhere
var place := {}						# the seat or the post they have taken
var with: MuseCitizen				# whom they are chatting with
var _out := -1.0					# from a seat: where along their ring one gets back on to it
var _end := ""						# what waits at the end of the walk: "window", "seat", "post", "chat", or nothing
var _met: MuseCitizen				# whom they met last
var _first := false
var _secs := 0.0
var _left := INF					# how long they stay at it
var _over := -1						# the crossing they are on
var _waited := 0.0
var _slide := 0.0					# into a seat, and out of it
var _from := Vector3.ZERO
var _aim := Vector3.ZERO
var _drift := Vector3.ZERO			# how they go on between two poses, and how far they have
var _ahead := Vector3.ZERO


## Gone from the streets until there is a new place for them.
func vanish() -> void: let_go(); _flee = Vector3.INF; lost = true; _out = -1.0; visible = false; collision_layer = 0; _slide = 0.0; if _say: _say.visible = false


func let_go() -> void:
	if not place.is_empty(): place.by = null; place = {}
	if with: var w := with; with = null; if w.with == self: w.with = null; w._left = minf(w._left, 1.5)
	d["do"] = OFTEN; d.erase("own"); _end = ""; if _gait != "": d.walk = _gait; _gait = ""


func turn_up(at: Vector3, to: float) -> void:
	lost = false; visible = true; collision_layer = 8 | 16; _then = STROLL; _over = -1; _waited = 0.0; _slide = 0.0; _skip = 0; _drift = Vector3.ZERO; _ahead = Vector3.ZERO; cross = {}; path = PackedVector3Array(); global_position = at; _floor = at.y; _home = at; yaw = to; rotation.y = to; _stand_straight(); _left = INF; _quiet = 0.0; seen_by_you = 0.0; reset_physics_interpolation(); _look.influence = 0.0; _go(PAUSE, _r.randf_range(0.0, 1.2))


# ---- what they do besides walking ----------------------------------------------------------------------------------------
func sit(s: Dictionary, at_once := false) -> void:
	place = s; s.by = self; yaw = s.yaw; _out = s.get("s", -1.0); d["do"] = ["sit", "sit_fidget", "sit_think"]; _turn = _r.randi() % 3; _left = INF if s.stay else _r.randf_range(30.0, 95.0); _go(SIT, 0.0)
	_ahead = Vector3.ZERO; if at_once: global_position = s.at; _floor = s.at.y; ap.advance(_r.randf() * 4.0)
	else: _from = global_position; _aim = s.at; _slide = 1.0


## A post on one of the squares: they do what is done there.
func take(s: Dictionary) -> void: place = s; s.by = self; yaw = s.yaw; d["do"] = s.do; _turn = _r.randi() % 3; _left = INF; if s.has("own"): d["own"] = s.own; _own = _r.randi() % 3


func chat(o: MuseCitizen, first: bool, secs: float) -> void:
	with = o; var to := o.global_position - global_position; yaw = atan2(to.x, to.z); if o.with == self and o.state == BUSY: o.yaw = atan2(-to.x, -to.z)
	d["do"] = ["talk", "listen", "laugh", "listen"] if first else ["listen", "talk", "listen", "laugh_big"]; _turn = 0; _left = secs; _go(BUSY, 0.0)


## Aside for a word with somebody: both walk to where they will stand.
func stop_for(o: MuseCitizen, at: Vector3, first: bool, secs: float) -> void: let_go(); with = o; cross = {}; path = PackedVector3Array([global_position, at]); _i = 1; _end = "chat"; _first = first; _secs = secs


## (crash) Out of a car that has begun to whistle, in one hop, and then at a run to the pavement (MuseCarHarm). From there one can shake one's head at it.
var _flee := Vector3.INF
var _gait := ""						# how they walk when they do not run
var _low := 0.0						# so far they still have to straighten up
func bail_out(seat: Vector3, out: Vector3, words: String) -> void:
	turn_up(seat, atan2(out.x, out.z)); _v = out * 8.6; _low = 1.0; collision_layer = 8; _go(DODGE, 0.42); play("scared", 0.0, 1.6); say(words, 2.6); _quiet = 4.0; var w := MuseCrowd.nearest(seat, 40.0); if w.is_empty(): return
	ring = w[0]; at_ = w[1]; var way := MuseCrowd.ways[ring]; var from := seat + out * 1.8 + Vector3.UP * 0.12
	for ds: float in [8.0, -8.0, 11.0, -11.0, 14.0, -14.0]: var q := way.at(w[1] + ds); if q.distance_to(seat) > 7.0 and city._open(from, q + Vector3.UP * 0.12): _flee = q; at_ = fposmod(w[1] + ds, way.long); return
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.4, -1.4]: var q := from + out.rotated(Vector3.UP, a) * 6.5; if city._open(from, q): _flee = q; return		# cars all along the kerb: along the road, then


## Bowled over on the run: from there on they walk again.
func bowl(v: Vector3) -> void:
	if _gait != "": d.walk = _gait; _gait = ""
	super(v)


func window() -> void: yaw = city.inwards(self); _go(PAUSE, _r.randf_range(5.0, 15.0))


# ---- the walk ------------------------------------------------------------------------------------------------------------
func _set_off() -> void:
	_waited = 0.0; _over = -1; _i = 1
	if place.has("do"): cross = {}; path = PackedVector3Array([global_position, place.at]); _end = "post"
	else: let_go(); city.stroll(self)
	state = STROLL; _stuck = 0.0


func _arrive() -> void:
	match _end:
		"post": global_position = Vector3(place.at.x, global_position.y, place.at.z); yaw = place.yaw; _go(BUSY, 0.0)
		"seat": _end = ""; sit(place)
		"window": _end = ""; window()
		"whew": let_go(); _go(WATCH, 4.5); play("argue", 0.3)
		"chat":
			_end = ""; if with and with.with == self: chat(with, _first, _secs)
			else: _go(PAUSE, 0.5)
		_: _go(PAUSE, _r.randf_range(0.3, 3.5))


func _home_again() -> void:
	if with and with.with == self and with.state == BUSY: var to := with.global_position - global_position; yaw = atan2(to.x, to.z); _go(BUSY, 0.0); return
	_go(PAUSE, 0.4)


## Disturbed on a bench: off it in one step.
func _leave_chair() -> void: if state == SIT and not place.is_empty(): global_position = place.off; _ahead = Vector3.ZERO; _slide = 0.0; let_go()


## At a lift, a helicopter or a board with a job the button is for that, whoever happens to walk by. Whoever keeps a shop stands right before what is in it, and gives way to what one looks at.
func can_use(h: Human) -> bool: return super(h) and not city.at_something(h) and not (place.has("keep") and city.looks_past(h, global_position))


## A new pose costs more than all the rest: near and in view they get one in every picture, further away in every second or third, behind the camera now and then. In between they glide on, so that nobody jerks along.
func _process(dt: float) -> void:
	if lost: return
	_wait += dt
	if _skip > 0:
		_skip -= 1; if _drift != Vector3.ZERO: var m := _drift * dt; global_position += m; _ahead += m
		return
	if _ahead != Vector3.ZERO: global_position -= _ahead; _ahead = Vector3.ZERO
	human = Human.near(global_position); var far := crowd.gap(global_position); var in_view := far < 4.0 or city.in_view(global_position)
	_skip = 4 if not in_view else 0 if far < 16.0 else 1 if far < 36.0 else 2 if far < 60.0 else 4
	dt = minf(_wait, 0.25); _wait = 0.0; var was := global_position; _live(dt, far); ap.advance(dt); _drift = (global_position - was) / dt if _skip > 0 and in_view and state == STROLL and dt > 0.0 else Vector3.ZERO


func _live(dt: float, far: float) -> void:
	if _low > 0.0: _low = maxf(_low - dt * 5.0, 0.0); _model.position.y = -0.45 * _low
	if _flee != Vector3.INF and state == WATCH: _gait = d.walk; d.walk = "run"; path = PackedVector3Array([global_position, _flee]); _flee = Vector3.INF; _i = 1; cross = {}; _end = "whew"; _stuck = 0.0; state = STROLL
	if state == SIT or state == BUSY:
		_left -= dt
		if _left <= 0.0:
			if state == SIT and not place.is_empty(): _from = global_position; _aim = place.off; _slide = 1.0
			let_go(); _left = INF; _go(PAUSE, 0.7)
	if _slide > 0.0: _slide = maxf(_slide - dt * 2.0, 0.0); global_position = _aim.lerp(_from, smoothstep(0.0, 1.0, _slide))
	super(dt, far)


func _walk(dt: float, to: Vector3, flat: float, up: bool) -> void:
	if cross.has(_i) and _i < path.size():
		var c: int = cross[_i]
		if _over != c:			# at the kerb: first look, then go
			var on := path[_i] - global_position; yaw = rotate_toward(yaw, atan2(on.x, on.z), dt * 3.0); _waited += dt; var may := _waited > 0.8 and city.traffic.ask(c); if may: city.traffic.hold(c, 0.6)
			if not may or not city.traffic.may_cross(c): play("look" if _waited < 4.0 else "wait", 0.4); return
			_over = c; _waited = 0.0
		city.traffic.hold(c, 0.6)
	elif _over >= 0: _over = -1
	# along the line of the walk: whoever has made way for somebody comes back to it, before something stands there
	var i := _i; var leg := path[i] - path[i - 1] if i > 0 and i < path.size() else Vector3.ZERO; leg.y = 0.0; var long := leg.length()
	if long < 0.5: super(dt, to, flat, up); return
	var along := leg / long; var off := global_position - path[i - 1]; var gone := off.dot(along); var right := along.cross(Vector3.UP); var beside := off.dot(right); var goal := path[i]; var next := goal
	if not (up and flat < 1.5): global_position += right * clampf(clampf(beside, -0.12, 0.62) - beside, -dt * 1.2, dt * 1.2)
	if long - gone > 2.4: next = path[i - 1] + along * (maxf(gone, 0.0) + 2.2); next.y = goal.y; path[i] = next
	super(dt, to, flat, up)
	if i < path.size() and path[i] == next: path[i] = goal


## A car with a player at the wheel comes this way: out of the way, towards whichever side is nearer. Now and then somebody is too slow; the car sees to that (MuseRoadCar._shove).
func _mind_you(to: Vector3, flat: float, rush: float) -> void:
	if human.state != Human.CITY_CAR or not is_instance_valid(human.city_car): super(to, flat, rush); return
	if FriendRoster.safe(self): return		# (crash) one of Otto's friends: the car stops, not they
	var v := human.city_car.velocity; v.y = 0.0; var fast := v.length(); if fast < 3.0 or state == DODGE or _quiet > 2.0: return
	var way := v / fast; var off := -Vector3(to.x, 0, to.z); var ahead := off.dot(way); var beside := off - way * ahead
	if ahead < 0.0 or ahead / fast > 0.75 or beside.length() > 1.7: return
	_quiet = 3.0; if _r.randf() < 0.15: return
	_leave_chair(); _slide = 0.0; _v = (beside.normalized() if beside.length() > 0.05 else way.cross(Vector3.UP)) * 7.5; yaw = atan2(-way.x, -way.z); collision_layer = 8; _go(DODGE, 0.75); play("scared", 0.08, 1.6); say(pick("dodge"), 2.0)
