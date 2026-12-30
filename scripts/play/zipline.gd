class_name Zipline extends Node3D
## A cable between two decks. Step on at the top for the fast way down; at the bottom, the winch carries you slowly home.

const BOARD := 1.9
const TOP_SPEED := 17.0
var a := Vector3.ZERO
var b := Vector3.ZERO
var sag := 1.5
var deck_a := 0.0
var deck_b := 0.0
var length := 0.0
var s := 0.0				# metres along the cable
var v := 0.0
var way := 1.0				# 1 going down, -1 being winched back
var rider: Human
var trolley: Node3D
var swing := Vector2.ZERO
var swing_v := Vector2.ZERO
var _cool := 0.0


## The second one runs on the same cable, for the second player. It is only seen while somebody hangs from it.
var spare := false
func setup(z: Dictionary) -> void:
	a = Vector3(z.a[0], z.a[1], z.a[2]); b = Vector3(z.b[0], z.b[1], z.b[2]); sag = z.sag; deck_a = a.y - 3.2; deck_b = b.y - 3.35; length = a.distance_to(b)
	var path := PackedVector3Array(); for i in 49: path.append(point(length * i / 48.0))
	var g := MeshInstance3D.new(); g.visible = not spare; g.mesh = _rope(path, 0.022) if not spare else null; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.10, 0.10, 0.11); m.metallic = 0.8; m.roughness = 0.4; g.material_override = m; add_child(g)
	trolley = Node3D.new(); add_child(trolley); var red := StandardMaterial3D.new(); red.albedo_color = Color(0.75, 0.05, 0.04); red.roughness = 0.35; red.clearcoat_enabled = true; var blue := StandardMaterial3D.new(); blue.albedo_color = Color(0.05, 0.2, 0.8); blue.roughness = 0.35
	for q: Array in [[Vector3(0, -0.03, 0), Vector3(0.07, 0.16, 0.34), red], [Vector3(0, -0.30, 0), Vector3(0.035, 0.46, 0.035), blue], [Vector3(0, -0.52, 0), Vector3(0.62, 0.045, 0.045), blue]]: var t := MeshInstance3D.new(); var c := BoxMesh.new(); c.size = q[1]; t.mesh = c; t.position = q[0]; t.material_override = q[2]; t.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; trolley.add_child(t)
	for z_ in [-0.10, 0.10]: var w := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.06; c.bottom_radius = 0.06; c.height = 0.03; w.mesh = c; w.rotation.z = PI / 2.0; w.position = Vector3(0, 0.045, z_); w.material_override = blue; w.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; trolley.add_child(w)
	_place()


func point(d: float) -> Vector3: var t := clampf(d / length, 0.0, 1.0); return a.lerp(b, t) - Vector3.UP * 4.0 * sag * t * (1.0 - t)
func along(d: float) -> Vector3: return (point(minf(d + 0.3, length)) - point(maxf(d - 0.3, 0.0))).normalized()
func grip(i: int) -> Vector3: return trolley.global_transform * Vector3(0.24 if i == 0 else -0.24, -0.52, 0.0)


## Which end, if either, someone at p could step on from: 1 top, -1 bottom, 0 neither.
func near(p: Vector3) -> int:
	if _cool > 0.0 or rider: return 0
	if Vector2(p.x - a.x, p.z - a.z).length() < BOARD and absf(p.y - deck_a) < 1.4: return 1
	if Vector2(p.x - b.x, p.z - b.z).length() < BOARD and absf(p.y - deck_b) < 1.4: return -1
	return 0


func board(h: Human) -> bool:
	var end := near(h.global_position); if end == 0: return false
	rider = h; way = end; s = 0.35 if way > 0 else length - 0.35; v = 3.0 if way > 0 else 0.0; swing = Vector2.ZERO; swing_v = Vector2(1.6, 0); h.ride = self; h.state = Human.RIDE; h.velocity = Vector3.ZERO; h.tongue.let_go(); Save.state.stats.zips += 1; Save.touch(); return true


func carry(h: Human, dt: float) -> void:
	var d := along(s); var push := h.wish.dot(d)
	if way > 0.0:
		v += (18.0 * -d.y - 0.030 * v * v + push * 2.6) * dt; v = clampf(v, 1.2, TOP_SPEED)
		if s > length - 9.0: v = minf(v, maxf((length - s) * 1.9, 2.0))
	else: v = move_toward(v, -7.5, 7.0 * dt); if s < 5.0: v = maxf(v, -maxf(s * 1.6, 1.6))
	s = clampf(s + v * dt, 0.0, length); var side := d.cross(Vector3.UP).normalized(); var acc := Vector2(-h.wish.dot(d) * 2.0 - v * 0.06, h.wish.dot(side) * 5.0)
	swing_v += (acc - swing * 9.5 - swing_v * 0.9) * dt; swing = (swing + swing_v * dt).limit_length(0.95); _place()
	var hold := trolley.global_position + Vector3.DOWN * 0.52; var body := Basis(side, swing.x * way) * Basis(d, swing.y) * Vector3.DOWN * 1.74; h.heading = atan2(d.x * way, d.z * way); h.rig.hang = Vector2(swing.x, -swing.y * way); var to := hold + body; h.velocity = (to - h.global_position) / dt if h.global_position.distance_to(to) < 3.0 else d * v; h.global_position = to
	h.velocity = d * v + side * swing_v.y * 1.6
	if h.pressed("jump") or h.pressed("use"): _off(h, d * v * 0.95 + Vector3.UP * 5.2); return
	if way > 0.0 and s >= length - 0.5: _off(h, d * 3.0 + Vector3.UP * 3.0)
	elif way < 0.0 and s <= 0.5: _off(h, -d * 4.2 + Vector3.UP * 2.6)


func drop(h: Human) -> void: if rider == h: rider = null; h.ride = null; _cool = 1.2; v = 0.0
func _off(h: Human, out: Vector3) -> void: rider = null; h.ride = null; h.flung(out); _cool = 1.2; v = 0.0; arrived.emit(way > 0.0 and s > length - 4.0)
signal arrived(bottom: bool)
var _rests := false


func _physics_process(dt: float) -> void:
	_cool = maxf(_cool - dt, 0.0); if spare: trolley.visible = rider != null
	if rider: _rests = false; return
	if _rests: return		# it hangs still at one end
	var to := 0.35 if s < length * 0.5 else length - 0.35; s = move_toward(s, to, 9.0 * dt); swing = swing.lerp(Vector2.ZERO, 2.0 * dt); if swing.length_squared() < 1e-7: swing = Vector2.ZERO
	_place(); _rests = s == to and swing == Vector2.ZERO


func _place() -> void: var d := along(s); trolley.global_transform = Transform3D(Basis(d.cross(Vector3.UP).normalized(), swing.x * 0.7 * way) * Basis.looking_at(d, Vector3.UP), point(s))


static func _rope(p: PackedVector3Array, r: float) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var idx := PackedInt32Array(); const K := 7
	for i in p.size():
		var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized(); var x := d.cross(Vector3.UP).normalized(); var y := x.cross(d)
		for j in K + 1: var q := x * cos(TAU * j / K) + y * sin(TAU * j / K); v.append(p[i] + q * r); n.append(q)
		if i: for j in K: var k := (i - 1) * (K + 1) + j; idx.append_array([k, k + 1, k + K + 1, k + 1, k + K + 2, k + K + 1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m
