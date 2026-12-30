class_name Slumber extends Node
## Whoever is far away from everybody sleeps, and costs nothing at all meanwhile: no thoughts, no bones, no body in the physics. Nobody can see it, because they only go to sleep where they are not drawn any more, or are smaller than a dot.
## Each of them is asked about six times a second. Who has something on their hands (a rider, a flight, a tongue) is left alone until that is over. When somebody is suddenly somewhere else, all are asked before anything else happens.
const ROUND := 20				# ticks until everybody has been asked once
const LEAP := 18.0				# whoever is so far from where they were a tick ago has been carried there
static var now: Slumber
var _all: Array[Dictionary] = []
var _i := 0
var _at := PackedVector3Array()	# where the players are, and what the first of them looks out of


func _enter_tree() -> void: now = self; process_physics_priority = -900
func _exit_tree() -> void: if now == self: now = null


## Everybody in the game who may sleep.
func setup(m: Main) -> void:
	for p in m.crowd.people: rest(p, 165.0, func() -> bool: return p.calm() or p.state == Person.ASLEEP, m.crowd.away.bind(p))
	var beasts: Array[Beast] = []; if m.farm: beasts += m.farm.beasts
	if m.jungle: beasts += m.jungle.beasts
	if m.sea: beasts += m.sea.beasts
	for b in beasts: rest(b, 75.0 + 60.0 * float(b.k.tall), func() -> bool: return b.state <= Beast.WATCH and b.aboard == null and b.rider == null)
	for g: Goat in get_tree().get_nodes_in_group("goats"): rest(g, 125.0, func() -> bool: return g.state in [Goat.GRAZE, Goat.WALK, Goat.WATCH, Goat.PROUD])
	for t: Turtle in get_tree().get_nodes_in_group("turtles"): rest(t, 70.0, func() -> bool: return t.state != Turtle.SHELL)
	if m.farm: var f: Vector2 = m.farm.wheat.middle; still(m.farm, 70.0, AABB(Vector3(f.x - 40.0, -10.0, f.y - 40.0), Vector3(80, 60, 80)))
	for f: Node3D in m.world.props.get_children(): if f is Prop and (f as Prop).kind == "fish": rest(f, 120.0, func() -> bool: return not f._held)
	if m.landfill: m.landfill.slumber(self)
	if m.deep: for p: Prop in m.deep.letters.bottles.values(): rest(p, 150.0, func() -> bool: return not p._held)
	if m.muse_city:
		for e: MuseElevator in m.muse_city.gen.elevators: rest(e, 45.0, func() -> bool: return e.idle(), Callable(), e.sleepy())


## It sleeps with everything that hangs on it while nobody is within so many metres of it and it has nothing to do. `how` does it another way than with process_mode: it is given true when it may sleep.
func rest(n: Node3D, far: float, calm := Callable(), how := Callable(), box: Variant = null) -> void: _all.append({ "n": n, "far": far * far, "calm": calm, "how": how, "box": box, "still": false, "off": false })
## Only its own thoughts rest, and what hangs on it goes on. For whoever looks after a whole place: the box says where that is.
func still(n: Node, far: float, box: AABB, calm := Callable()) -> void: _all.append({ "n": n, "far": far * far, "calm": calm, "how": Callable(), "box": box, "still": true, "off": false })


func _physics_process(_dt: float) -> void:
	var was := _at; _at = PackedVector3Array(); for h in Human.all: _at.append(h.global_position)
	var eye := get_viewport().get_camera_3d(); if eye: _at.append(eye.global_position)
	var all := was.size() != _at.size(); if not all: for i in _at.size(): if was[i].distance_squared_to(_at[i]) > LEAP * LEAP: all = true
	for k in (_all.size() if all else ceili(_all.size() / float(ROUND))):
		if _all.is_empty(): return
		_i = (_i + 1) % _all.size(); var q := _all[_i]
		if is_instance_valid(q.n): _ask(q)
		else: _all.remove_at(_i); _i -= 1


func _ask(q: Dictionary) -> void:
	var n: Node = q.n; if not n.is_inside_tree(): return
	var alone := true; var far: float = q.far; var box: AABB = q.box if q.box != null else AABB((n as Node3D).global_position, Vector3.ZERO)
	for a in _at:
		if a.distance_squared_to(a.clamp(box.position, box.end)) < far: alone = false; break
	if alone == q.off or (alone and q.calm.is_valid() and not q.calm.call()): return
	q.off = alone
	if q.how.is_valid(): q.how.call(alone)
	elif q.still:
		if alone: q.p = n.is_processing(); q.t = n.is_physics_processing()
		n.set_process(not alone and q.p); n.set_physics_process(not alone and q.t)
	else: n.process_mode = Node.PROCESS_MODE_DISABLED if alone else Node.PROCESS_MODE_INHERIT


## For what moves far out, a ship or a whale: from there nobody can tell whether it moves thirty times a second or a hundred and twenty. True when it leaves out this tick; it keeps the time for the next one.
static func lazy(n: Node3D, far: float) -> bool:
	if now == null or now._at.is_empty() or Engine.get_physics_frames() % 4 == 0: return false
	var p := n.global_position; for a in now._at: if a.distance_squared_to(p) < far * far: return false
	return true


## How many of them sleep just now.
func asleep() -> int: return _all.reduce(func(n: int, q: Dictionary) -> int: return n + int(q.off), 0)
func sleeps(n: Node) -> bool: return _all.any(func(q: Dictionary) -> bool: return is_instance_valid(q.n) and q.n == n and q.off)
