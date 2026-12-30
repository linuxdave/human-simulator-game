class_name Wayside extends Node3D
## What stands beside the way to New Nibbling: big boards on their legs, and signs on their poles. What they say is painted (Signs); the steel comes from tools/drive/boards.py, and so do the places of the big ones (data/drive/boards.json).

const OUT := 6.95				# metres from the middle of the road to a pole: outside the railing
const LEAN := -0.07				# each is turned a little towards whoever comes
## The small ones: so many metres from the old town, for whom (1: those who drive to the city, -1: those who come back; everybody has them on the right), on what, and what hangs there, each with its height over the road.
## The yellow ones, whose question has only one answer, stand where they hide none of the big boards from anybody who is near enough to read it.
const SIGNS := [
	[15.0, 1, "signpost", [["road_open", 2.99], ["road_300", 2.23]]],
	[27.0, 1, "signpost", [["road_50", 3.02]]],
	[38.0, 0, "gantry", [["road_city", 6.25]]],
	[46.0, 1, "signpost", [["yet_ask", 3.10]]],
	[61.0, 1, "signpost", [["yet_no", 3.10]]],
	[148.0, 1, "signpost", [["road_gull", 2.99], ["road_gulls", 2.15]]],
	[222.0, 1, "signpost", [["yet_now", 3.10]]],
	[257.0, 1, "signpost", [["yet_no", 3.10]]],
	[282.0, 1, "signpost", [["road_hop", 2.99], ["road_hops", 2.15]]],
	[462.0, 1, "signpost", [["yet_now", 3.10]]],
	[488.0, 1, "signpost", [["yet_yes", 3.10]]],
	[497.0, -1, "signframe", [["road_bye", 3.30]]],
	[478.0, -1, "signframe", [["road_town", 3.30]]],
	[464.0, -1, "signpost", [["road_50", 3.02]]],
	[434.0, -1, "signpost", [["yet_ask", 3.10]]],
	[412.0, -1, "signpost", [["yet_no", 3.10]]],
	[363.0, -1, "signpost", [["road_hop", 2.99], ["road_hops", 2.15]]],
	[272.0, -1, "signpost", [["yet_now", 3.10]]],
	[246.0, -1, "signpost", [["yet_no", 3.10]]],
	[172.0, -1, "signpost", [["road_gull", 2.99], ["road_gulls", 2.15]]],
	[104.0, -1, "signpost", [["road_heli", 2.99], ["road_dads", 2.15]]],
	[60.0, -1, "signpost", [["yet_now", 3.10]]],
	[34.0, -1, "signpost", [["yet_yes", 3.10]]],
	[21.0, -1, "signpost", [["road_turn", 2.95]]]]
var drive: NibbleDrive
var boards: Array[MeshInstance3D] = []
var feet: Array[Array] = []		# [where, across, along, half its width, half its depth]: what a ship has to keep clear of
var _floods: Array[OmniLight3D] = []


func setup(d: NibbleDrive) -> void:
	drive = d
	for q: Dictionary in Data.read("drive/boards").boards: _big(q)
	for q: Array in SIGNS: _small(q[0], q[1], q[2], q[3])
	_at_the_bridge()


## A place beside the road, so many metres from the old town: x to the right of whoever drives there (`way` 1 to the city, -1 back), y up from the road, z towards them.
static func beside(d: float, way: float, out := OUT) -> Transform3D:
	var i := 0; var p := MuseBridge.PATH; while i < p.size() - 2 and d > p[i].distance_to(p[i + 1]): d -= p[i].distance_to(p[i + 1]); i += 1
	var s := clampf(d / p[i].distance_to(p[i + 1]), 0.0, 1.0); var on := p[i].lerp(p[i + 1], s); var at := MuseBridge.edge(i, way, out).lerp(MuseBridge.edge(i + 1, way, out), s) if out != 0.0 else on; var go := (p[i + 1] - p[i]) * Vector3(1, 0, 1) * way
	return Transform3D(Basis.looking_at(go), Vector3(at.x, on.y, at.z))


## A board painted on both sides of nothing: `held` tells the tests that there is steel right behind it, `at` metres to the left and the right of its middle.
func _paper(n: Node3D, id: String, t: Transform3D, at: float, deep: float) -> MeshInstance3D:
	var b := Signs.board(id, false, deep); b.transform = t; b.set_meta("held", "battens"); b.set_meta("battens", at); n.add_child(b); boards.append(b); return b


func _big(q: Dictionary) -> void:
	var n := Node3D.new(); n.name = "Board_" + String(q.name); n.set_meta("holds", "battens"); n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(q.turn)), Vector3(q.at[0], q.at[1], q.at[2])); add_child(n); NibbleDrive.put(n, "board_" + String(q.name), Transform3D.IDENTITY)
	var faces := [[q.front, Transform3D.IDENTITY]]; if q.back: faces.append([q.back, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -1.24))])
	for f: Array in faces:
		var t: Transform3D = f[1]; _paper(n, f[0], t, 1.0, 0.05); var up: bool = q.lamps == "above"; if Signs.ALL[f[0]].has("ad"): var a := FriendAds.figures(f[0]); a.transform = t; n.add_child(a)
		var g := NibbleDrive.put(n, "board_glass" if up else "board_lens", t, "bridge", false); g.material_override = drive._bulbs; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 700.0
		for x: float in [-3.1, 3.1]: var l := OmniLight3D.new(); l.position = t * Vector3(x, 2.1 if up else -2.6, 1.9); l.omni_range = 6.5; l.light_color = Color(1.0, 0.86, 0.66); l.light_energy = 0.0; l.visible = false; l.light_specular = 0.2; l.distance_fade_enabled = true; l.distance_fade_begin = 90.0; l.distance_fade_length = 40.0; n.add_child(l); _floods.append(l)
	var a := n.global_basis if n.is_inside_tree() else n.basis; feet.append([Vector2(n.position.x, n.position.z), Vector2(a.x.x, a.x.z), Vector2(a.z.x, a.z.z), 7.2, 2.6 if q.back else 3.0, 0.0 if q.back else -1.7])


func _small(d: float, way: int, on: String, what: Array) -> void:
	var t := beside(d, 1.0, 0.0) if way == 0 else beside(d, way); var n := Node3D.new(); n.name = "Sign_%d" % roundi(d); n.set_meta("holds", "battens"); n.transform = t; add_child(n); NibbleDrive.put(n, on, Transform3D.IDENTITY)
	for q: Array in what:
		match on:
			"gantry": _plate(n, q[0], Transform3D(Basis(), Vector3(0, q[1], 0.222)), 1.5)
			"signframe": _plate(n, q[0], Transform3D(Basis(), Vector3(1.95, q[1], 0.084)), 1.05); for x: float in [0.9, 3.0]: for y: float in [-0.32, 0.32]: NibbleDrive.put(n, "clamp", Transform3D(Basis(), Vector3(x, float(q[1]) + y, 0.084)), "bridge", false)
			_: hang(n, q[0], q[1], LEAN)


## A plate on a pole that stands at 0 of `n`: two clamps round the pole, and something solid of its size.
func hang(n: Node3D, id: String, y: float, turn := 0.0) -> MeshInstance3D:
	var t := Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, y, 0.068)); var s := Signs.size(id); var up := s.y * (0.26 if s.y > 0.5 else 0.0)
	for k: float in ([-up, up] if up > 0.0 else [0.0]): NibbleDrive.put(n, "clamp", t * Transform3D(Basis(), Vector3(0, k - (s.y * 0.08 if Signs.ALL[id].get("plate", "") == "tri" else 0.0), 0)), "bridge", false)
	return _plate(n, id, t, 0.03)
func _plate(n: Node3D, id: String, t: Transform3D, at: float) -> MeshInstance3D:
	var b := _paper(n, id, t * Transform3D(Basis(), Vector3(0, 0, 0.015)), at, 0.03); var s := Signs.size(id); var c := CollisionShape3D.new(); var o := BoxShape3D.new(); o.size = Vector3(s.x * (0.7 if Signs.ALL[id].has("plate") else 1.0), s.y * (0.8 if Signs.ALL[id].has("plate") else 1.0), 0.06); c.shape = o; var solid := StaticBody3D.new(); solid.name = "Solid"; solid.collision_layer = 1; solid.collision_mask = 0; solid.transform = b.transform; solid.add_child(c); n.add_child(solid); return b


## What the drawbridge has to say for itself: beside each stop line, beside each lever, at the cabins, and to the ships how high they may be.
func _at_the_bridge() -> void:
	for k in 2:
		var at := drive.draw.transform * drive.draw._hinge(k); var spot := func(name_: String, p: Vector3, turn: float) -> Node3D: var n := Node3D.new(); n.name = "%s%d" % [name_, k]; n.set_meta("holds", "battens"); n.transform = at * Transform3D(Basis(Vector3.UP, turn), p); add_child(n); return n
		var red: Node3D = spot.call("WhenRed", Vector3(6.94, 0, 9.8), 0.0); _plate(red, "road_red", Transform3D(Basis(), Vector3(0, 2.32, 0.105)), 0.03); for y: float in [2.16, 2.48]: NibbleDrive.put(red, "clamp", Transform3D(Basis().scaled(Vector3(1.4, 1.0, 1.4)), Vector3(0, y, 0.105)), "bridge", false)
		var lever: Node3D = spot.call("ForShips", Vector3(OUT, 0, 12.6), 0.0); NibbleDrive.put(lever, "signpost_low", Transform3D.IDENTITY); hang(lever, "road_lever", 1.80, -PI * 0.5)
		var keeper: Node3D = spot.call("Keeper", Vector3(8.05, -0.58, 6.75), 0.0); NibbleDrive.put(keeper, "signpost_bare", Transform3D(Basis(), Vector3(0, 0.30, 0))); hang(keeper, "road_keeper", 2.35, -PI * 0.5)
		var low: Node3D = spot.call("HowHigh", Vector3(-11.4, -0.58, 3.25), -PI * 0.5); NibbleDrive.put(low, "signpost_bare", Transform3D(Basis(), Vector3(0, 0.30, 0))); hang(low, "road_low", 2.12)


func set_lamps(power: float) -> void: for l in _floods: l.visible = power > 0.01; l.light_energy = power * 0.14


## How a ship is held off the feet of the boards: which way, and how strongly. `w` is a place on the ship, seen from above.
func fend(w: Vector2, more := 2.0) -> Vector2:
	for f: Array in feet:
		var q := w - (f[0] as Vector2); var x := q.dot(f[1]); var z := q.dot(f[2]) - float(f[5]); var dx := float(f[3]) + more - absf(x); var dz := float(f[4]) + more - absf(z); if dx <= 0.0 or dz <= 0.0: continue
		return ((f[1] as Vector2) * signf(x) * (dx * 0.6 + 0.1) if dx < dz else (f[2] as Vector2) * signf(z) * (dz * 0.6 + 0.1)).limit_length(1.5)
	return Vector2.ZERO
