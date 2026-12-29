class_name UnFace extends Node3D
## A face in The Unplace: a latex skin that can open its mouth, glass eyes that follow whoever is nearest, and heavy lids. Made in lengths of its own head and then as large as one likes.

var id := ""
var k := 1.0					# metres for one length of its head
var info: Dictionary
var mouth := 0.0				# how far open it ought to be
var lid := 0.30					# how sleepy: 0 wide awake, 1 fast asleep
var gaze := Vector3.INF			# what it looks at, a place in the world. INF: nothing in particular
var talking := 0.0				# seconds it still has something to say
var lively := 1.0				# less for those who are very large: they do everything slowly
var _parts: Array[MeshInstance3D] = []
var _eyes: Array[MeshInstance3D] = []
var _lids: Array[MeshInstance3D] = []
var _open := 0.0
var _shut := 0.0
var _blink := 2.0
var _t := 0.0
var _way := Vector3(0, 0, 1)


static func make(who: String, size := 1.0, dye := Color.WHITE, page := 0.0) -> UnFace:
	var f := UnFace.new(); f.id = who; f.name = who.to_pascal_case(); f.k = size; f.info = UnKit.faces()[who]; f.scale = Vector3.ONE * size; f.lively = clampf(1.0 / sqrt(maxf(size, 0.3) * 2.5), 0.22, 1.0); f._t = randf() * 60.0; f._blink = randf_range(0.5, 5.0)
	var i := f.info; var tile := (0.30 if size < 1.0 else 0.30 + 0.16 * (size - 1.0)) / size if page <= 0.0 else page / size; var o := { "tile": tile, "deep": 0.55, "latex": 1.0, "hinge": Vector3(i.hinge[0], i.hinge[1], i.hinge[2]), "swell": 0.012, "clear_of": 0.35 }
	for q: String in ["skin", "teeth", "tongue"]: var g := UnKit.cast(who + "_" + q, Vector3.ZERO, 1.0, o, dye if q == "skin" else Color.WHITE); f.add_child(g); f._parts.append(g)
	var ball := SphereMesh.new(); ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 64; ball.rings = 32; var glass := UnKit.cloth("un_eye", { "iris": Color(i.iris[0], i.iris[1], i.iris[2]).linear_to_srgb() })
	for side: float in [1.0, -1.0]:
		var at := Vector3(i.eye[0] * side, i.eye[1], i.eye[2]); var e := MeshInstance3D.new(); e.name = "Eye"; e.mesh = ball; e.material_override = glass; e.layers = Unplace.OWN; e.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; e.position = at; e.scale = Vector3.ONE * float(i.r) * 0.965; f.add_child(e); f._eyes.append(e)
		var l := UnKit.cast(who + "_lid", at, 1.0, o, dye); l.scale.x = side; f.add_child(l); f._lids.append(l)
	f._pose(); return f


func _process(dt: float) -> void:
	_t += dt * lively; talking = maxf(talking - dt, 0.0); var want := mouth; if talking > 0.0: want = clampf(0.42 + 0.40 * sin(_t * 11.0) + 0.30 * sin(_t * 17.3 + 1.0), 0.05, 1.0) * minf(talking * 4.0, 1.0)
	_open = move_toward(_open, want, dt * 9.0 * lively); _blink -= dt; if _blink < 0.0: _blink = randf_range(2.6, 7.0) / maxf(lively, 0.45)
	var b := 1.0 - absf(clampf(_blink / (0.16 / lively), 0.0, 2.0) - 1.0); _shut = maxf(lid, b if lid < 0.95 else 0.0); var way := Vector3(0.12 * sin(_t * 0.31), 0.06 * sin(_t * 0.23 + 2.0), 1.0)
	if gaze.is_finite(): var g := global_transform.affine_inverse() * gaze - Vector3(0, float(info.eye[1]), float(info.eye[2])); way = Vector3(clampf(g.x / maxf(absf(g.z), 0.4), -0.62, 0.62), clampf(g.y / maxf(absf(g.z), 0.4), -0.45, 0.40), 1.0) if g.z > -0.6 else way
	_way = _way.lerp(way, 1.0 - exp(-dt * 7.0 * lively)); _pose()


func _pose() -> void:
	for g in _parts: g.set_instance_shader_parameter("open", _open); g.set_instance_shader_parameter("breath", sin(_t * 1.6) * 0.5 + 0.5)
	var d := _way.normalized(); for e in _eyes: var s := e.scale; e.basis = Basis.looking_at(d, Vector3.UP, true).scaled(s)
	for l in _lids: var side := l.scale.x; l.basis = Basis(Vector3.RIGHT, lerpf(-0.62, 0.42, _shut) - d.y * 0.35).scaled_local(Vector3(side, 1, 1))
func say(seconds: float) -> void: talking = maxf(talking, seconds)
