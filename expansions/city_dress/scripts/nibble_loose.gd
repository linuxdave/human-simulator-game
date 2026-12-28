class_name NibbleLoose extends Node
## Everything in New Nibbling that can be kicked, licked, thrown and taken home: what lies about, the rubber ducks that have walked off, the men on the chess ground, and whatever comes flying out of a door. There is a limit to all of it.

# mass, shape, grip, bounce; what they are called stands in data/furniture.json
const KINDS := {
	"ball": [1.2, "ball", 0.6, 0.72], "beach": [0.6, "ball", 0.5, 0.80], "duck": [1.0, "hull", 0.6, 0.45], "cone": [2.4, "hull", 0.7, 0.20], "cheese": [8.0, "cyl", 0.6, 0.25], "tin": [1.0, "cyl", 0.5, 0.35], "bag": [5.0, "cyl", 0.9, 0.05], "box": [3.0, "box", 0.7, 0.10], "boot": [1.6, "hull", 0.8, 0.20],
	"bread": [1.2, "long", 0.7, 0.20], "melon": [4.0, "ball", 0.6, 0.25], "gnome": [4.0, "cyl", 0.7, 0.15], "lid": [2.4, "cyl", 0.4, 0.30], "fish": [1.5, "box", 0.35, 0.25], "donut": [1.4, "cyl", 0.6, 0.45], "crate": [8.0, "box", 0.75, 0.10], "tyre": [7.0, "cyl", 0.9, 0.60], "bucket": [2.0, "cyl", 0.6, 0.20],
	"pumpkin": [7.0, "egg", 0.7, 0.15], "bear": [1.6, "hull", 0.9, 0.30], "bananas": [1.2, "box", 0.25, 0.10], "clock": [3.0, "box", 0.6, 0.20], "teapot": [1.6, "hull", 0.5, 0.15], "sausage": [2.2, "long", 0.5, 0.35], "globe": [3.0, "egg", 0.6, 0.30], "trumpet": [1.5, "box", 0.5, 0.25],
	"bone": [1.4, "box", 0.6, 0.25], "egg": [2.4, "egg", 0.5, 0.30], "pants": [0.9, "box", 0.95, 0.05], "can": [2.0, "box", 0.6, 0.20], "boombox": [4.0, "box", 0.7, 0.10] }
const MEN := { "pawn": 6.0, "rook": 9.0, "knight": 9.0, "bishop": 8.0, "queen": 11.0, "king": 12.0 }
const GUESTS := 14				# so many of the things that flew out of somewhere stay about; then the oldest goes
var fun: NibbleFun
var all: Array[Prop] = []		# what lies about
var men: Array[Prop] = []
var ducks: Array[Prop] = []
var guests: Array[Prop] = []
var safe: Array[int] = []		# the ducks that are back in the pond, in the order in which they came
var _path := PackedVector3Array()
var _step := 1.0
var _long := 0.0
var _far := {}					# duck -> how far round it is
var _tick := 0
var _alone := {}
var _had := {}					# player -> what was on the tongue a moment ago
var _past: Array[Array] = []	# [thing, player, until when the two of them do not touch]
var _new := 0						# ticks until the round ones may roll


static func register_data() -> void:
	if Prop.kinds.is_empty(): Prop.kinds = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json")).kinds
	Packs._loaded["nibbling"] = true
	for k: String in KINDS: _kind("nib_" + k, "loose_" + k, KINDS[k])
	for k: String in MEN: for c: String in ["w", "b"]: _kind("nib_%s_%s" % [k, c], "man_%s_%s" % [k, c], [MEN[k], "cyl", 0.7, 0.1])
static func _kind(k: String, piece: String, d: Array) -> void:
	Prop.kinds[k] = { "pack": "nibbling", "mesh": piece, "mass": d[0], "shape": d[1], "grip": d[2], "bounce": d[3] }; if not Packs._mesh.has("nibbling/" + piece): Packs._mesh["nibbling/" + piece] = NibbleFun.mesh(piece)


func setup(f: NibbleFun) -> void:
	fun = f; var n := {}
	_new = 200; for q: Array in fun.plan.loose: n[q[0]] = int(n.get(q[0], 0)) + 1; all.append(add("nib_" + String(q[0]), Vector3(q[1], q[2], q[3]), q[4], "nib:%s%d" % [q[0], n[q[0]]]))
	for q: Array in fun.plan.men: men.append(add("nib_" + String(q[0]), Vector3(q[1], q[2], q[3]), q[4]))
	for q: Array in fun.plan.ducks: ducks.append(add("nib_duck", Vector3(q[0], q[1], q[2]), q[3]))
	for q: Array in fun.plan.get("swim", []): _path.append(Vector3(q[0], float(DressPark.plan().water), q[1]))
	for p: Prop in all + ducks: p.angular_damp = 30.0; p.linear_damp = 6.0		# they are to lie down where they are, not to roll off before anybody has seen them
	if _path.size(): _step = _path[0].distance_to(_path[1]); _long = _step * _path.size()


## uid: under this name it can be taken home. Without one it cannot.
func add(kind: String, at: Vector3, turn: float, uid := "") -> Prop:
	var p := Prop.make(kind, Transform3D(Basis(Vector3.UP, turn), at + Vector3.UP * 0.012)); p.position.y -= p.sole; p.home = p.transform; p.uid = uid; p.name = "%s_%d" % [kind, fun.main.world.props.get_child_count()]; p.sleeping = false; fun.main.world.props.add_child(p)
	p.sleeping_state_changed.connect(func() -> void: p.set_physics_process(not p.sleeping)); return p


## Something comes flying: out of a door, a bin, a stall.
func pop(kind: String, at: Vector3, v: Vector3) -> Prop:
	var p := add("nib_" + kind, at, randf() * TAU); p.linear_velocity = v; p.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5)); guests.append(p); Sfx.play("pop", at, -6.0, randf_range(0.8, 1.15))
	guests.assign(guests.filter(func(g: Variant) -> bool: return is_instance_valid(g)))
	while guests.size() > GUESTS:
		var old: Prop = null
		for far: float in [6.0, 0.0]: for g in guests: if old == null and g != p and not g._held and not fun.near(g.global_position, far): old = g
		if old == null: break
		guests.erase(old); _go(old)
	return p
## What lies within reach of a place. Those that sleep do nothing there: they are only asked for if they are to be woken.
func near_by(at: Vector3, far: float, asleep := false) -> Array[Prop]:
	var out: Array[Prop] = []
	for list: Array[Prop] in [all, guests, ducks, men]: for p: Variant in list: if is_instance_valid(p) and (asleep or not p.sleeping) and not p.freeze and not p._held and p.global_position.distance_squared_to(at) < far * far: out.append(p)
	return out
## Where it touches the ground, roughly.
static func low(p: Prop) -> Vector3: return p.global_position - Vector3.UP * float({ "ball": 0.15, "beach": 0.30, "melon": 0.15, "egg": 0.2 }.get(p.kind.trim_prefix("nib_"), 0.12))
func _go(p: Prop) -> void: _free(p); p.set_meta("going", true); var g: Node3D = p.get_child(0); var t := p.create_tween(); t.tween_property(g, "scale", Vector3.ONE * 0.02, 0.4).set_ease(Tween.EASE_IN); t.tween_callback(p.queue_free)
func _free(b: Node3D) -> void: for h in Human.all: if held(h) == b: h.tongue.let_go()
static func held(h: Human) -> RigidBody3D: return h.tongue.holding() if is_instance_valid(h) and is_instance_valid(h.tongue.body) else null


## Whoever had it on the tongue last, or kicked it; if nobody ever had, whoever is nearest.
func who(p: Node3D) -> Human: return fun.human(int(p.get_meta("by"))) if p.has_meta("by") and fun.human(int(p.get_meta("by"))) else Human.near(p.global_position)


func _physics_process(dt: float) -> void:
	_tick += 1; _swim(dt)
	if _new > 0: _new -= 1; if _new == 0: for p: Prop in all + ducks: p.angular_damp = 0.35; p.linear_damp = 0.08; if p.linear_velocity.length() < 0.4 and not p._held: p.linear_velocity = Vector3.ZERO; p.angular_velocity = Vector3.ZERO; p.sleeping = true
	for h in Human.all: _let_past(h, held(h))
	while _past.size() and _tick > int(_past[0][2]):
		var q: Array = _past.pop_front(); if is_instance_valid(q[0]) and is_instance_valid(q[1]): (q[0] as Prop).remove_collision_exception_with(q[1])
	if _tick % 9 == 0: _ducks()
	if _tick % 300 == 0: _tidy()


## What was dragged along behind and is thrown ahead flies past the thrower, not into the thrower's back.
func _let_past(h: Human, b: RigidBody3D) -> void:
	if b is Prop: b.set_meta("by", h.player)
	var was: Variant = _had.get(h); if is_same(was, b): return
	if is_instance_valid(was) and was is Prop and (was as Prop).kind.begins_with("nib_") and not was.is_queued_for_deletion(): (was as Prop).add_collision_exception_with(h); _past.append([was, h, _tick + 70])
	_had[h] = b


# ---- ducks ---------------------------------------------------------------------------------------------------------------
func _ducks() -> void:
	for i in ducks.size():
		var p := ducks[i]; if safe.has(i) or p.sleeping or p.freeze: continue
		var at := p.global_position; if DressPark.water(at.x, at.z) > 0.05 and at.y < float(DressPark.plan().water) + 0.35: rescued(i, who(p))


## Back in the pond: it finds its place at the end of the row, and nobody licks it any more.
func rescued(i: int, h: Human, quiet := false) -> void:
	if safe.has(i): return
	var p := ducks[i]; _free(p); safe.append(i); p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; p.freeze = true; p.collision_layer = 0; p.collision_mask = 0; p.set_physics_process(false); p.set_meta("from", p.global_position); p.set_meta("t", 1.0 if quiet else 0.0); _far[i] = _nearest(p.global_position) if not quiet or safe.size() < 2 else float(_far[safe[0]]) - 0.85 * (safe.size() - 1)
	if not quiet: Fx.splash(fun.main.world, p.global_position); Sfx.play("plop", p.global_position, -2.0, 1.2); Sfx.play("dump_squeak", p.global_position, -2.0, 1.1); fun.jobs.duck(h)


## One behind the other, once round the pond and again. Whoever comes later swims along until it has caught up.
func _swim(dt: float) -> void:
	if safe.is_empty() or _path.is_empty() or not fun.near(_path[0], 160.0): return
	for n in safe.size():
		var i := safe[n]; var s: float = _far[i]; var gap := 0.0 if n == 0 else fposmod(float(_far[safe[0]]) - n * 0.85 - s, _long); s = fposmod(s + dt * (0.55 + minf(gap, 1.0) * 2.2 if gap < _long * 0.6 else 0.12), _long); _far[i] = s
		var p := ducks[i]; var a := _on(s); var b := _on(s + 0.3); var t := minf(float(p.get_meta("t")) + dt * 0.5, 1.0); p.set_meta("t", t); var bob := sin(_tick * 0.05 + n * 1.3) * 0.02; var to := a + Vector3(0, p.middle.y - 0.09 + bob, 0); var from: Vector3 = p.get_meta("from")
		p.global_transform = Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)) * Basis(Vector3.BACK, sin(_tick * 0.04 + n) * 0.06), from.lerp(to, smoothstep(0.0, 1.0, t)) if t < 1.0 else to)
func _on(s: float) -> Vector3: var u := fposmod(s, _long) / _step; var i := int(u); return _path[i % _path.size()].lerp(_path[(i + 1) % _path.size()], u - i)
func _nearest(at: Vector3) -> float:
	var best := 0; for i in _path.size(): if _path[i].distance_squared_to(at) < _path[best].distance_squared_to(at): best = i
	return best * _step


## They walk off again, all of them.
func ducks_off() -> void:
	for i in safe: var p := ducks[i]; p.freeze = false; p.collision_layer = 4; p.collision_mask = 1 | 2 | 4; if p.has_meta("by"): p.remove_meta("by")
	for i in safe: var p := ducks[i]; p.back(); p.sleeping = false; p.set_physics_process(true)
	safe.clear()
## The next one that is still out, for the map.
func next_duck(from: Vector3) -> Variant:
	var best: Variant = null; var far := INF
	for i in ducks.size(): var d := ducks[i].global_position.distance_to(from); if not safe.has(i) and d < far: far = d; best = ducks[i].global_position
	return best


# ---- and somebody tidies up ------------------------------------------------------------------------------------------------
## When nobody is looking, the men go back to where they stood in the game, and what has drifted out to sea is put back.
func _tidy() -> void:
	if men.size() and not fun.near(men[0].home.origin, 45.0): for p in men: if not p._held and (p.global_position.distance_to(p.home.origin) > 0.4 or p.global_basis.y.y < 0.8): p.back(); p.sleeping = false
	for p: Prop in all + ducks:
		if p.freeze or p._held or fun.near(p.global_position, 40.0) or fun.near(p.home.origin, 12.0): _alone.erase(p); continue
		if MuseCityConfig.shore(p.global_position) > -1.0 or MuseCityConfig.on_jetty(p.global_position.x, p.global_position.z) or p.global_position.y > 1.0: _alone.erase(p); continue
		_alone[p] = int(_alone.get(p, 0)) + 1; if _alone[p] > 12: _alone.erase(p); p.back(); p.sleeping = false
