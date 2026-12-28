class_name NibbleRoll extends Node3D
## Cheese Hill: whoever pulls the lever sends five cheeses down the slope, one after the other. They hop. One catches them with the hands, with the tongue, or with the face.

const MANY := 5
const GAP := 1.25				# seconds between two of them
const FAST := 6.8
const R := 0.52
const STEP := 0.25

class Cheese:
	var node: DumpThing
	var s := 0.0					# metres along the way
	var v := 1.0
	var y := 0.0
	var vy := 0.0
	var turn := 0.0
	var off := 0.0					# how far to the side it drifts
	var hops: Array[float] = []
	var over := 0.0					# seconds since it fell over

var fun: NibbleFun
var way := PackedVector3Array()		# from the top of the ramp on, every STEP metres
var ramp := 0.0					# so much of it is on the ramp
var cheeses: Array[Cheese] = []
var _left := 0
var _next := 0.0


func setup(f: NibbleFun) -> void:
	fun = f; var hill: Dictionary = fun.plan.hill; var rack := NibbleFun.place(hill.rack); var raw := PackedVector3Array([rack * Vector3(0, 1.18, -0.72), rack * Vector3(0, 0.62, 1.16)]); ramp = raw[0].distance_to(raw[1]); for q: Array in hill.line: raw.append(Vector3(q[0], q[1], q[2]))
	for i in raw.size() - 1: var a := raw[i]; var b := raw[i + 1]; var n := maxi(roundi(a.distance_to(b) / STEP), 1); for k in n: way.append(a.lerp(b, float(k) / n))
	var at := rack * Vector3(1.15, 0, 0.78); at.y = DressPark.height(at.x, at.z); fun.talk_later.append(["lever", at, float(hill.rack[3]) + PI / 2.0])


func start(_h: Human) -> bool:
	if _left > 0 or cheeses.size() > 1: return false
	_left = MANY; _next = 0.5; Sfx.play("city_clonk", way[0], 0.0, 0.8); return true


func _physics_process(dt: float) -> void:
	if _left > 0:
		_next -= dt; if _next <= 0.0: _next = GAP; _left -= 1; _let_go()
	for c: Cheese in cheeses.duplicate(): _roll(c, dt)


func _let_go() -> void:
	var c := Cheese.new(); var shape := SphereShape3D.new(); shape.radius = R; c.node = DumpThing.make(self, "Cheese", way[0] + Vector3.UP * R, shape); c.node.add_child(fun.picture("roll_cheese", 120.0)); c.node.get_child(-1).position.y = -0.15; c.node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT; c.y = way[0].y + R
	c.off = randf_range(-1.0, 1.0); c.hops = [randf_range(5.0, 9.0), randf_range(11.0, 16.0), randf_range(18.0, 22.0)]; cheeses.append(c); Sfx.play("city_boing", way[0], -8.0, randf_range(0.7, 0.9))
	c.node.on_lick = func(h: Human) -> void: caught(c, h)


func _on(s: float) -> Vector3: var u := clampf(s / STEP, 0.0, way.size() - 1.001); var i := int(u); return way[i].lerp(way[i + 1], u - i)
## How high the ground is there: on the ramp the boards, further down the hill itself.
func _ground(s: float, p: Vector3) -> float: return _on(s).y if s < ramp else DressPark.height(p.x, p.z)
func _roll(c: Cheese, dt: float) -> void:
	var long := (way.size() - 1) * STEP; if c.over > 0.0: _fall_over(c, dt); return
	var a := _on(c.s); var b := _on(c.s + 0.4); var d := b - a; d.y = 0.0; d = d.normalized(); var r := d.cross(Vector3.UP); var side := c.off * smoothstep(ramp, ramp + 6.0, c.s) + 0.22 * sin(c.s * 0.9 + c.off * 9.0) * smoothstep(ramp, ramp + 4.0, c.s); var p := a + r * side; var g := _ground(c.s, p)
	var slope := (g - _ground(c.s + 0.5, _on(c.s + 0.5) + r * side)) / 0.5; c.v = clampf(c.v + (slope * 7.5 - c.v * 0.10) * dt, 2.0, FAST); c.s += c.v * dt; c.turn += c.v * dt / R
	c.vy -= 15.0 * dt; c.y += c.vy * dt
	if c.y < g + R:
		if c.vy < -2.2: Sfx.play("city_knock", p, -12.0, 0.6); Fx.dust(fun.main.world, Vector3(p.x, g, p.z), Color(0.62, 0.60, 0.46))
		c.y = g + R; c.vy = -c.vy * 0.36 if c.vy < -2.2 else 0.0
		if c.hops.size() and c.s > ramp + c.hops[0]: c.hops.pop_front(); c.vy = randf_range(4.2, 6.2); Sfx.play("city_boing", p, -9.0, randf_range(0.9, 1.3))
	var lean := 0.10 * sin(c.s * 1.3 + c.off * 5.0); c.node.global_transform = Transform3D(Basis(d, lean) * Basis(r, -c.turn) * Basis(d, r, d.cross(r)), Vector3(p.x, c.y, p.z))
	for h in Human.all: if is_instance_valid(h) and h.state in [Human.WALK, Human.FLOP] and (h.global_position + Vector3.UP * 0.8).distance_to(c.node.global_position) < 1.0: caught(c, h); return
	if c.s >= long - 0.5: c.over = dt


## At the bottom it lies down, thinks about it, and is gone.
func _fall_over(c: Cheese, dt: float) -> void:
	var was := c.over; c.over += dt; var t := smoothstep(0.0, 0.7, c.over); var o := c.node.global_position; var g := DressPark.height(o.x, o.z); if was == dt or not c.node.has_meta("from"): c.node.set_meta("from", c.node.global_basis.get_rotation_quaternion())
	var from: Quaternion = c.node.get_meta("from"); var y := from * Vector3.UP; var axis := y.cross(Vector3.UP).normalized() if absf(y.y) < 0.99 else Vector3.RIGHT; c.node.global_basis = Basis(Quaternion(axis, acos(clampf(y.y, -1.0, 1.0)) * t) * from) * (1.0 if c.over < 3.0 else maxf(1.0 - (c.over - 3.0) * 2.5, 0.02)); c.node.global_position.y = lerpf(g + R, g + 0.17, t)
	for h in Human.all: if is_instance_valid(h) and h.state == Human.WALK and c.over < 3.0 and h.global_position.distance_to(o) < 0.9: caught(c, h); return
	if was < 0.6 and c.over >= 0.6: Sfx.play("city_knock", o, -8.0, 0.55)
	if c.over > 3.4: Sfx.play("pop", o, -8.0, 0.8); cheeses.erase(c); c.node.queue_free()


func caught(c: Cheese, h: Human) -> void:
	if not cheeses.has(c): return
	cheeses.erase(c); var o := c.node.global_position; Fx.burst(fun.main.world, o, 26, 1.0, Vector2(0.10, 0.07), 4.2, 60.0, [Color(1.0, 0.80, 0.28), Color(1.0, 0.90, 0.5), Color(0.86, 0.18, 0.10)], -8.0); Sfx.play("chomp", o, -2.0, 1.1); c.node.queue_free(); fun.jobs.cheese(h)
