extends "res://tests/v20_review/base.gd"
## Two of them run round the corners, posts and awnings where the camera used to be somewhere else from one picture to the next, up to two and a half metres away, while they ran on evenly.
## The walks are those of the flash test, where that was first seen, by the clock: so they are the same with 60 pictures in a second and with 33, which it is tried with as well.
##   Godot --headless --fixed-fps 60 --path . res://tests/world_polish/corners.tscn -- --test-save [--only market_slow]
signal seen
const Rounds := preload("res://tests/world_polish/rounds.gd")
const SECS := 10.0
const LEAP := 0.5				# metres: farther than that from one picture to the next is a leap, beyond what they run themselves,
const LEAPS := 6				# and that often at most, in all these walks together: a hundred seconds,
const CUT := 1.0				# and farther than that
const CUTS := 1				# only once. Who bumps into an awning or into somebody goes on in a way that no camera can know
const GONE := 0.35				# seconds: longer than that nobody is hidden by a post they run past
const WALKS := {"market": ["market", 0.02], "market_slow": ["market", 0.012], "umbrellas": ["umbrellas", 0.02], "harbour": ["harbour", 0.02], "arts": ["arts", 0.02]}
const HOPS := [[-550.7, -354.5, 6.49, -0.99, -0.11], [-433.67, -651.7, 3.125, 0.06, 1.0], [-602.3, -336.9, 9.52, 0.4, 0.92], [-439.33, -652.2, 9.301, 0.8, 0.6]]		# where they jump on the spot, under an awning beside a post and under three canopies: x, z, the turn of the view, and which way they press meanwhile. Another plan of the city needs other places
const NEARER := 1.2			# metres: and so much nearer the view may come with one of three jumps at most. The edge of a roof that it only misses by a hand it may take for an obstacle
const HILL := Vector2(58.0, 190.0)	# where they jump uphill,
const BEHIND := 3.5			# and so far behind them the view is to stay there, with all of four jumps but one
var _now := 0.0
var _leaps := 0
var _cuts := 0
var _told := []


func _process(dt: float) -> void: _now = dt; seen.emit()


func _ready() -> void:
	process_priority = 300; await boot("CORNERS"); main.duo.start(); await ticks(10); main.duo.stay = true
	for name_: String in WALKS: if arg("--only", name_) == name_: await _round(name_, Rounds.way(WALKS[name_][0]), float(WALKS[name_][1]) * 60.0)
	if arg("--only", "hops") == "hops": await _hops(); await _uphill()
	expect(_leaps <= LEAPS and _cuts <= CUTS, "both cameras come along evenly", "%d leaps over half a metre, %d of them over a metre: %s" % [_leaps, _cuts, ", ".join(_told)])
	done()


func _round(name_: String, way: Array, spin: float) -> void:
	for h: Human in Human.all: var at: Vector3 = way[0] - (way[1] - way[0]).normalized() * h.player * 2.0; h.puppet = {}; h.put(main._floor(at.x, at.z) + Vector3.UP * 0.1); still(h); h.camera.snap()
	await ticks(200); for i in 30: await seen
	var to := 1; var t := 0.0; var jumped := -1; var was := {}; var by := {}; var gone := [0.0, 0.0]; var long := [0.0, 0.0]; var stuck := [0, 0]; var ran := [0.0, 0.0]; var i := 0
	while t < SECS - 0.0001:
		var d: Vector3 = way[to] - main.human.global_position; d.y = 0.0; if d.length() < 2.0: to = (to + 1) % way.size()
		var beat := fmod(t, 1.5); var hop := int(t / 1.5); var first := hop != jumped and beat < 0.5; if first: jumped = hop
		for h: Human in Human.all: h.puppet = {"move": d.normalized(), "run": 1, "jump": 2 if first else 1 if beat < 0.5 else 0}
		main.camera.yaw += spin * _now; main.camera._idle = 0.0; t += _now; await seen
		for h: Human in Human.all:
			var w := h.player; var c := h.camera.cam.global_position; var move: Vector3 = c - was.get(w, c); var jerk: float = (move - by.get(w, move)).length(); was[w] = c; by[w] = move; ran[w] += Vector2(h.velocity.x, h.velocity.z).length() * _now
			if i > 2 and jerk > LEAP * 0.5 and move.length() > LEAP * maxf(_now * 45.0, 1.0): _leaps += 1; _cuts += int(move.length() > CUT); _told.append("%s player %d at %.2f s %.2f m" % [name_, w + 1, t, move.length()])
			gone[w] = gone[w] + _now if _hidden(h, c) > 0.7 else 0.0; long[w] = maxf(long[w], gone[w]); stuck[w] += int(_stuck(h, c))
		i += 1
	for w in 2:
		expect(ran[w] > (45.0 if w == 0 else 12.0), "%s: player %d ran" % [name_, w + 1], "%.0f m" % ran[w])		# the second runs beside the first, and into a corner now and then
		expect(long[w] <= GONE, "%s: player %d is not lost sight of" % [name_, w + 1], "%.2f s at most" % long[w])
		expect(stuck[w] == 0, "%s: and the lens of player %d is never within anything that is drawn" % [name_, w + 1], stuck[w])


## Who jumps on the spot under a roof comes down again as soon as the head touches it, and slides off the post they press against: there is no reason to come nearer. It did, by two metres and with every jump, as long as it took them to fly on upwards or to end up on the post.
func _hops() -> void:
	for n in HOPS.size():
		var a: Array = HOPS[n]; var h: Human = Human.all[n % 2]; var rig: CameraRig = h.camera; var go := Vector3(a[3], 0, a[4]).normalized(); h.puppet = {}; h.put(main._floor(a[0], a[1]) + Vector3.UP * 0.1); still(h); rig.snap(); rig.yaw = a[2]
		for i in 90: h.puppet = {"move": go if i > 30 else Vector3.ZERO, "run": 1}; rig._idle = 0.0; await seen
		var full := rig._arm; var least := [full, full, full]; var low := h.global_position.y; var high := low; var t := 0.0; var jumped := -1
		while t < 4.5 - 0.0001:
			var beat := fmod(t, 1.5); var hop := int(t / 1.5); var first := hop != jumped; jumped = hop; h.puppet = {"move": go, "run": 1, "jump": 2 if first else 1 if beat < 0.5 else 0}; rig._idle = 0.0; t += _now; await seen; least[mini(hop, 2)] = minf(least[mini(hop, 2)], rig._arm); high = maxf(high, h.global_position.y)
		expect(high > low + 1.0 and full > 3.0 and least.filter(func(a_: float) -> bool: return a_ < full - NEARER).size() <= 1, "player %d jumps on the spot under a roof, and the view stays where it is" % [n % 2 + 1], "%.1f m up, the arm %s of %.2f m" % [high - low, ", ".join(least.map(func(a_: float) -> String: return "%.2f" % a_)), full]); still(h)


## Nor is there one for whoever runs up a hillside and jumps. They seemed to come down two metres within it, for the look at the ground over there began below that.
func _uphill() -> void:
	var land: Node = main.world.terrain; var up := Vector3(land.height_at(HILL.x + 2.0, HILL.y) - land.height_at(HILL.x - 2.0, HILL.y), 0, land.height_at(HILL.x, HILL.y + 2.0) - land.height_at(HILL.x, HILL.y - 2.0)).normalized(); var least := [[9.0, 9.0, 9.0, 9.0], [9.0, 9.0, 9.0, 9.0]]; var low := [0.0, 0.0]
	for h: Human in Human.all: var at := Vector3(HILL.x, 0, HILL.y) + up.cross(Vector3.UP) * 3.0 * h.player; h.puppet = {}; h.put(main._floor(at.x, at.z) + Vector3.UP * 0.1); still(h); h.camera.snap(); h.camera.yaw = atan2(-up.x, -up.z)
	for i in 60: await seen
	for h: Human in Human.all: low[h.player] = h.global_position.y
	var t := 0.0; var jumped := -1
	while t < 4.0 - 0.0001:
		var beat := fmod(t, 1.0); var hop := int(t); var first := hop != jumped; jumped = hop; for h: Human in Human.all: h.puppet = {"move": up, "run": 1, "jump": 2 if first else 1 if beat < 0.4 else 0}; h.camera._idle = 0.0
		t += _now; await seen; for h: Human in Human.all: least[h.player][mini(hop, 3)] = minf(least[h.player][mini(hop, 3)], h.camera._arm)
	for h: Human in Human.all: var w := h.player; var rose: float = h.global_position.y - low[w]; still(h); expect(rose > 3.0 and least[w].filter(func(a: float) -> bool: return a < BEHIND).size() <= 1, "player %d jumps up a hillside, and the view stays behind them" % [w + 1], "%.1f m up, the arm %s m" % [rose, ", ".join(least[w].map(func(a: float) -> String: return "%.2f" % a))])


## How much of the body cannot be seen from there: 15 spots of it. What thins out right in front of the lens hides nothing.
func _hidden(h: Human, c: Vector3) -> float:
	var side := (h.global_position - c).cross(Vector3.UP).normalized(); var n := 0; var all := 0; var space := h.get_world_3d().direct_space_state
	for y: float in [0.25, 0.6, 0.95, 1.3, 1.55]: for x: float in [-0.17, 0.0, 0.17]:
		all += 1; var to := h.global_position + Vector3.UP * y + side * x; var from := c
		for again in 4:
			var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, [h.get_rid()])); if r.is_empty(): break
			if (r.collider as CollisionObject3D).collision_layer & CameraRig.THINS and r.position.distance_to(c) < 1.9: from = r.position + (to - c).normalized() * 0.05; continue
			n += 1; break
	return float(n) / all


## Within something, that is, and not within one of the slim things that are not drawn there.
func _stuck(h: Human, c: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var b := SphereShape3D.new(); b.radius = 0.06; q.shape = b; q.transform.origin = c; q.collision_mask = 1 | CameraRig.SCREENS; q.exclude = [h.get_rid()]
	return h.get_world_3d().direct_space_state.intersect_shape(q, 8).any(func(e: Dictionary) -> bool: return not (e.collider as CollisionObject3D).collision_layer & CameraRig.THINS)
