class_name UnChair extends Beast
## A chair that has been told it is a cow, and has been very good about it. It does everything a beast does, on four carved legs that do not bend, and is ridden sitting down.

const LIKE := {
	"armchair": { "scan": "armchair", "k": 1.30, "mass": 60.0, "legs": [0.0], "r": 0.50, "tall": 1.36, "walk": 0.7, "run": 4.2, "gait": 2.4, "seat": [0.60, 0.06, 0.40], "arm": 0.30, "tail": [0.86, -0.46], "bell": [0.36, 0.50], "say": ["Creak.", "Moo?", "Sit.", "Hrrrmph.", "Upholster."], "ride": { "saddle": [0.60, 0.06, 0.40], "hold": [0.30, 0.20], "slow": 3.4, "fast": 7.6, "turn": 2.6, "grip": 7.0, "jump": 6.4 } },
	"greenchair": { "scan": "greenchair", "k": 1.25, "mass": 55.0, "legs": [0.0], "r": 0.48, "tall": 1.32, "walk": 0.6, "run": 4.4, "gait": 2.4, "arm": 0.30, "tail": [0.80, -0.42], "bell": [0.34, 0.46], "say": ["Moo, if you insist.", "Creak.", "I am an antique."], "ride": { "saddle": [0.58, 0.05, 0.38], "hold": [0.28, 0.20], "slow": 3.2, "fast": 8.4, "turn": 2.8, "grip": 7.0, "jump": 6.8 } },
	"sofa": { "scan": "sofa", "k": 1.45, "mass": 120.0, "legs": [0.0], "r": 0.58, "tall": 1.34, "walk": 0.5, "run": 3.2, "gait": 2.0, "wide": 0.62, "arm": 0.42, "tail": [0.92, -0.55], "bell": [0.34, 0.58], "say": ["Moooo.", "Room for two.", "There are coins in me.", "Hm? I was asleep."], "ride": { "saddle": [0.56, 0.06, 0.42], "hold": [0.30, 0.24], "slow": 2.8, "fast": 6.4, "turn": 1.8, "grip": 5.0, "jump": 5.6 } },
	"barber": { "scan": "barber", "k": 1.05, "mass": 110.0, "legs": [0.0], "r": 0.50, "tall": 1.55, "walk": 0.7, "run": 5.0, "gait": 2.6, "arm": 0.30, "tail": [0.70, -0.44], "bell": [0.30, 0.50], "say": ["Something for the weekend?", "SNORT.", "A little off the top."], "ride": { "saddle": [0.66, 0.06, 0.40], "hold": [0.30, 0.20], "slow": 3.6, "fast": 9.6, "turn": 2.4, "grip": 6.0, "jump": 7.0, "stubborn": true } },
	"rocking": { "scan": "rocking", "k": 1.20, "mass": 40.0, "legs": [0.0], "r": 0.46, "tall": 1.30, "walk": 0.35, "run": 2.0, "gait": 1.4, "rocks": true, "arm": 0.28, "tail": [0.74, -0.42], "bell": [0.26, 0.42], "say": ["In my day we were trees.", "Getting up... nearly...", "Creak. Creak."], "ride": { "saddle": [0.52, 0.04, 0.36], "hold": [0.26, 0.20], "slow": 2.0, "fast": 3.4, "turn": 2.0, "grip": 5.0, "jump": 5.0, "stubborn": true } },
	"lounge": { "scan": "lounge", "k": 1.15, "mass": 60.0, "legs": [0.0], "r": 0.52, "tall": 1.25, "walk": 0.6, "run": 4.6, "gait": 2.4, "arm": 0.30, "tail": [0.72, -0.46], "bell": [0.28, 0.48], "say": ["Moo, but relaxed.", "I am from the north."], "ride": { "saddle": [0.48, 0.02, 0.40], "hold": [0.28, 0.22], "slow": 3.2, "fast": 8.0, "turn": 2.6, "grip": 7.0, "jump": 6.4 } },
	"footstool": { "scan": "footstool", "k": 0.92, "mass": 9.0, "legs": [0.0], "r": 0.33, "tall": 0.60, "walk": 0.9, "run": 5.6, "gait": 2.2, "calf": true, "tail": [0.36, -0.30], "bell": [0.17, 0.31], "use": "Pat", "say": ["Mew.", "Moo!", "Pff!", "Eek."] } }
## The grown ones are half as large again as chairs usually are. It is the carpet, Old Tuffet says.
const GROWN := 1.36
static var _grown := {}
static func like(what: String) -> Dictionary:
	if _grown.has(what): return _grown[what]
	var d: Dictionary = LIKE[what].duplicate(true); _grown[what] = d; if d.has("calf"): return d
	for q: String in ["k", "r", "tall", "wide", "arm"]: if d.has(q): d[q] = float(d[q]) * GROWN
	for q: Array in [d.tail, d.bell, d.ride.saddle, d.ride.hold]: for i in q.size(): q[i] = float(q[i]) * GROWN
	return d
var land: UnLand
var life: UnLife
var stray := ""					# a calf that is not home yet, by the name the story knows it by
var _phase := 0.0
var _bend := 0.0
var _tail: Node3D
var _step := false


static func chair(kind_: String, name_: String, at: Vector3, tone: Color, l: UnLife) -> UnChair:
	var b := UnChair.new(); b.kind = kind_; b.k = like(kind_); b.title = name_; b.name = name_.to_pascal_case(); b.life = l; b.land = l.scenery.land; b.yaw = randf() * TAU; b.roam = 6.5; b._r.seed = hash(name_); if l.main: b.world = l.main.world; b.human = l.main.human
	b.mass = b.k.mass; b.lock_rotation = true; b.collision_layer = 4; b.collision_mask = 1 | 2 | 4; b.gravity_scale = 0.0; b.can_sleep = false; b.continuous_cd = b.mass < 12.0; var f := PhysicsMaterial.new(); f.friction = 0.0; f.bounce = 0.0; b.physics_material_override = f
	for x: float in ([-1.0, 1.0] if b.k.has("wide") else [0.0]): var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = b.k.r; s.height = maxf(b.k.tall, float(b.k.r) * 2.0); c.shape = s; c.position = Vector3(x * float(b.k.get("wide", 0.0)), s.height * 0.5, 0); b.add_child(c)
	b.position = at + Vector3.UP * 0.05; b.basis = Basis(Vector3.UP, b.yaw); b._home = b.position; b.middle = at; b._for = b._r.randf_range(0.5, 6.0); b._word = b._r.randf_range(4.0, 22.0); b._build(tone); b.add_to_group("usable"); return b


func _build(tone: Color) -> void:
	model = Node3D.new(); model.name = "Model"; add_child(model); var g := UnKit.scan(k.scan, Vector3.ZERO, k.k, 0.0, { "grey": 0.88, "bright": 0.30, "wash": tone, "tile": 0.5, "page": 1.0 }); model.add_child(g)
	var t: Array = k.tail; _tail = Node3D.new(); _tail.position = Vector3(0, t[0], t[1]); model.add_child(_tail); _tail.add_child(UnKit.cast("tassel", Vector3.ZERO, 0.30 if k.has("calf") else 0.60, { "tile": 0.5 })); var b: Array = k.bell; model.add_child(UnKit.cast("bell", Vector3(0, b[0], b[1]), 0.13 if k.has("calf") else 0.32, { "tile": 0.5 })); _say = Beast.label(); _say.layers = Unplace.OWN; add_child(_say)


func calf() -> bool: return k.has("calf")
func can_use(h: Human) -> bool: return rider == null and _cool <= 0.0 and state not in [HELD, DOWN] and h.state == Human.WALK and h.global_position.distance_to(global_position) < 1.9 and (state != FOLLOW or not calf())
func use_text() -> String: return ("Call " if stray != "" else "Pat " if calf() else "Sit on ") + title
func use(h: Human) -> void:
	if not calf(): mount(h); return
	Sfx.play("un_calf_%d" % randi_range(1, 2), global_position); Fx.hearts(get_parent(), global_position + Vector3.UP * 0.9); say(_words()); tame = stray != ""; _go(FOLLOW, 900.0 if stray != "" else 12.0)
	if stray != "": UnStory.tell(h, "", title + " is coming along. It thinks your feet need it.", 4.0)
func licked(h: Human) -> bool:
	say(_words()); _moo()
	if calf() and stray != "": use(h); return false
	return true
func say(t: String, secs := 1.6) -> void: super(t, secs)
func _moo() -> void: Sfx.play("un_calf_%d" % randi_range(1, 2) if calf() else "un_chair_moo_%d" % randi_range(1, 3), global_position, 0.0, randf_range(0.92, 1.08))


func mount(h: Human) -> void:
	if rider or h.mount or h.scooter: return
	h.tongue.let_go(); rider = h; h.mount = self; h.state = Human.MOUNT; h.collision_layer = 0; h.collision_mask = 0; h.velocity = Vector3.ZERO; h.aboard = null; remove_from_group("usable"); _go(RIDDEN, 1e9); _cool = 0.4; _mood = _r.randf_range(5.0, 9.0); _sulk = 0.0; _squash_v = -3.0; say(_words()); _moo()


# sitting, not straddling: feet in front, hands on the arms
func seat() -> Vector3: return Vector3(0, float(k.ride.saddle[0]), float(k.ride.saddle[1]) - 0.04)
func rack() -> Vector3: return Vector3(0, float(k.tall) - 0.12, -0.40)
func grip(i: int) -> Vector3: return Vector3((float(k.arm) + 0.12) * (1.0 if i == 0 else -1.0), float(k.ride.saddle[0]) + float(k.ride.hold[0]) - 0.06, float(k.ride.hold[1]) + 0.10)
func foot(i: int) -> Vector3: return Vector3(0.14 if i == 0 else -0.14, float(k.ride.saddle[0]) - 0.16, float(k.ride.saddle[1]) + 0.66)


## It wants to be somewhere else, though not far away: on the pasture, and not on the carpet's edge.
func _wander() -> void:
	for i in 8:
		var a := _r.randf() * TAU; var p := middle + Vector3(cos(a), 0, sin(a)) * sqrt(_r.randf()) * roam; var here := UnLife.origin(self); var d := Vector2(p.x - position.x, p.z - position.z).length(); if d < 1.0 or land.normal(p.x, p.z).y < 0.90: continue
		_goal = here + land.at(p.x, p.z); _go(WALK, 3.0 + d / float(k.walk)); return
	_go(GRAZE, _r.randf_range(2.0, 5.0))


func _physics_process(dt: float) -> void:
	if Human.all.is_empty() or world == null: return
	super(dt); if stray == "" or state != FOLLOW: return
	var o := UnLife.origin(self); var d := global_position - o - UnHerd.HOME; d.y = 0.0
	if d.length() < UnHerd.WIDE + 3.0: var was := stray; stray = ""; tame = false; middle = land.at(UnHerd.HOME.x + _r.randf_range(-6, 6), UnHerd.HOME.z + _r.randf_range(-6, 6)); roam = 6.5; _go(WATCH, 3.0); Fx.hearts(get_parent(), global_position + Vector3.UP); Sfx.play("un_chair_moo_2", global_position, 2.0); UnStory.add(UnStory.CALVES, was, human)


func _process(dt: float) -> void:
	var h := UnStory.nearest(global_position, 130.0); if h == null and life.main: return
	_said = maxf(_said - dt, 0.0); _say.modulate.a = minf(_said * 3.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _say.position = Vector3(0, float(k.tall) + 0.40, 0)
	var e := 1.0 - exp(-dt * 8.0); var v := linear_velocity; var near := h != null and h.global_position.distance_to(global_position) < 40.0; _phase += dt * (speed * (2.6 if not calf() else 5.0) + (0.0 if speed > 0.1 else 0.0)); var go := clampf(speed / 1.2, 0.0, 1.0); var s := sin(_phase); var up := absf(cos(_phase)) * go
	if near and go > 0.3 and (s > 0.0) != _step: _step = s > 0.0; Sfx.play("un_chair_step", global_position, -8.0 if calf() else -3.0, 1.5 if calf() else randf_range(0.9, 1.1))
	_bend = lerpf(_bend, 0.17 + 0.03 * sin(_phase * 0.2 + Time.get_ticks_msec() * 0.004) if state == GRAZE and speed < 0.1 else 0.0, 1.0 - exp(-dt * 3.0)); _fall = lerpf(_fall, 1.0 if state == DOWN else 0.0, 1.0 - exp(-dt * 6.0)); _held = lerpf(_held, 1.0 if state == HELD else 0.0, e); _tilt = lerpf(_tilt, _slope() if _on else clampf(-v.y * 0.05, -0.5, 0.5), e); _squash_v += (-_squash * 300.0 - _squash_v * 11.0) * dt; _squash = clampf(_squash + _squash_v * dt, -0.35, 0.2)
	var tick := Time.get_ticks_msec() * 0.001; var rock := 0.16 * sin(tick * 1.7) if k.has("rocks") else 0.0; var q := 1.0 + _squash
	# weight on the left legs, right ones forward; and the other way round
	var b := Basis(Vector3.RIGHT, _tilt + _bend + rock - _held * 0.2) * Basis(Vector3.UP, 0.20 * s * go) * Basis(Vector3.BACK, 0.105 * s * go + _fall * 1.45 + _held * sin(tick * 13.0) * 0.12); model.transform = Transform3D(b * Basis.from_scale(Vector3(1.0 / sqrt(q), q, 1.0 / sqrt(q))), Vector3(_fall * 0.4, 0.05 * up + _bend * 0.10 + _fall * float(k.r) * 0.6, 0))
	_tail.rotation = Vector3(0.22 + 0.10 * sin(tick * 1.3 + _home.x) + 0.25 * go, 0, 0.30 * sin(tick * 1.9 + _home.z) * (0.4 + go)); if rider: lift = 0.05 * up + _bend * 0.1 + float(k.ride.saddle[0]) * _squash; tilt = b
func _slope() -> float: var p := global_position - UnLife.origin(self); var f := facing() * 0.4; return clampf(-atan2(land.height(p.x + f.x, p.z + f.z) - land.height(p.x - f.x, p.z - f.z), 0.8), -0.5, 0.5) if absf(p.y - land.height(p.x, p.z)) < 0.3 else 0.0
