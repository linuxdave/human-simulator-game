class_name Slide extends Node3D
## Down the long pipe on far too much water. Lean left and right to climb the walls.

signal out(v: Vector3)
signal took(n: int)
const FEET := 0.10
var line := PackedVector3Array()
var dir := PackedVector3Array()
var up := PackedVector3Array()
var side := PackedVector3Array()
var round_ := 2.0			# how wide the pipe is
var human: Human
var on := false
var s := 0.0				# metres from the start
var v := 0.0
var phi := 0.0				# how far up the wall; 0 is the bottom, positive is right
var spin := 0.0
var tilt := Basis()
var lift := 0.0
var bits: Array[Dictionary] = []		# what there is to collect: {s, phi, node, got}
var _spray := 0.0


func setup() -> void:
	var d := Data.read("slide"); round_ = d.radius
	for p: Array in d.line: line.append(Vector3(p[0], p[1], p[2]))
	var n := line.size()
	for i in n: var t := (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized(); var u := (Vector3.UP - t * t.y).normalized(); dir.append(t); up.append(u); side.append(t.cross(u))
	_gold()


## The same pipe for a second pair of trousers. The gold rings are shared.
func twin() -> Slide: var t := Slide.new(); t.line = line; t.dir = dir; t.up = up; t.side = side; t.round_ = round_; t.bits = bits; return t


func long() -> float: return line.size() - 1.0
func _mix(a: PackedVector3Array, q: float) -> Vector3: var i := clampi(int(q), 0, a.size() - 2); return a[i].lerp(a[i + 1], clampf(q - i, 0.0, 1.0))
func spot(q: float, angle: float, in_ := FEET) -> Vector3: return _mix(line, q) + (_mix(side, q).normalized() * sin(angle) - _mix(up, q).normalized() * cos(angle)) * (round_ - in_)


func start(h: Human, speed: float) -> void:
	human = h; on = true; s = 0.6; v = speed; phi = 0.0; spin = 0.0; h.tongue.let_go(); h.slide = self; h.state = Human.SLIDE; h.collision_mask = 0; if h.camera: h.camera.view({})
	for b in bits: b.node.visible = not b.got


func stop() -> void: on = false; if human: human.collision_mask = 1 | 4 | 16; human.slide = null


func _lean() -> float:
	if not human.puppet.is_empty(): return clampf((human.puppet.get("move", Vector3.ZERO) as Vector3).dot(_mix(side, s)), -1.0, 1.0)
	return Input.get_axis(human.act("left"), human.act("right")) if not human.asleep else 0.0


func carry(h: Human, dt: float) -> void:
	var d := _mix(dir, s).normalized(); var r := _mix(side, s).normalized(); var top := 21.0 if h.held("run") else 16.5; v += clampf((top + (-d.y) * 9.0 - v) * 0.9, -9.0, 9.0) * dt
	var bend := (_mix(dir, s + 1.0) - _mix(dir, s - 1.0)) * 0.5; spin += ((-15.0 * sin(phi) - bend.dot(r) * v * v * cos(phi) * 0.8) / round_ + _lean() * 8.5 - spin * 1.7) * dt; phi += spin * dt; if absf(phi) > 2.5: phi = signf(phi) * 2.5; spin *= -0.3
	s += v * dt; if s >= long() - 0.5: stop(); out.emit(d * v); return
	var p := spot(s, phi); h.global_position = p; h.velocity = d * v; h.heading = atan2(d.x, d.z); var n := (_mix(up, s) * cos(phi) - r * sin(phi)).normalized(); tilt = Basis(Vector3.UP, h.heading).inverse() * Basis(n.cross(d).normalized(), n, d); lift = 0.0
	_spray -= dt; if _spray <= 0.0: _spray = 0.07; Fx.burst(get_parent(), p + d * 0.9, 9, 0.5, Vector2(0.07, 0.07), 3.0, 50.0, [Color(0.75, 0.92, 0.92), Color(1, 1, 1)], -9.0, true)
	for b in bits: if not b.got and absf(float(b.s) - s) < 1.1 and absf(wrapf(float(b.phi) - phi, -PI, PI)) < 0.62: b.got = true; b.node.visible = false; Fx.burst(get_parent(), b.node.global_position, 14, 0.5, Vector2(0.06, 0.06), 3.5, 180.0, [Color(1.0, 0.85, 0.3), Color(1, 1, 0.8)], -4.0, true); took.emit(bits.filter(func(q: Dictionary) -> bool: return q.got).size())


## The camera flies down the middle of the pipe, a little behind.
func eye() -> Transform3D:
	var q := maxf(s - 4.4, 0.0); var n := (_mix(up, q) * cos(phi * 0.35) - _mix(side, q) * sin(phi * 0.35)).normalized(); var a := _mix(line, q) + n * 0.45; var b := _mix(line, s + 5.0) - _mix(up, s) * 0.55; return Transform3D(Basis(), a).looking_at(b, n)


# what the Human sits on: the water. The same words a cow uses.
func seat() -> Vector3: return Vector3(0, 0.16, -0.30)
func foot(i: int) -> Vector3: return Vector3((0.17 if i == 0 else -0.17) * (1.0 + 0.4 * sin(s * 0.5 + i)), 0.20 + 0.07 * sin(s * 0.9 + i * 2.0), 0.66)
func grip(i: int) -> Vector3: var x := 1.0 if i == 0 else -1.0; return Vector3(x * (0.52 + 0.08 * sin(s * 0.7)), 1.12 + 0.12 * sin(s * 0.8 + i * 1.7), -0.18)


func _gold() -> void:
	var m := TorusMesh.new(); m.inner_radius = 0.13; m.outer_radius = 0.27; m.rings = 20; m.ring_segments = 10; var g := StandardMaterial3D.new(); g.albedo_color = Color(1.0, 0.74, 0.20); g.metallic = 1.0; g.roughness = 0.22; g.emission_enabled = true; g.emission = Color(1.0, 0.55, 0.08); g.emission_energy_multiplier = 0.9; m.material = g; var r := RandomNumberGenerator.new(); r.seed = 12; var a := 0.0
	for i in 30: a = clampf(a + r.randf_range(-0.75, 0.75), -1.35, 1.35); var q := 16.0 + i * (long() - 34.0) / 29.0; var n := MeshInstance3D.new(); n.mesh = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.position = spot(q, a, 0.62); n.basis = Basis(_mix(side, q), _mix(dir, q), _mix(side, q).cross(_mix(dir, q))).orthonormalized(); bits.append({ "s": q, "phi": a, "node": n, "got": false })


func _process(dt: float) -> void: if is_visible_in_tree() and get_child_count(): for b in bits: if not b.got: b.node.rotate_object_local(Vector3.RIGHT, dt * 2.4)
