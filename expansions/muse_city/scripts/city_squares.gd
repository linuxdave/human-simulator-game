class_name MuseSquare extends Node3D
## The open places of New Nibbling, and what was built there by hand: the plaza with its fountain, the Skyglass hall, the gate at the bridge.
## The ground under them belongs to DressGround, and what else stands about to DressCells; everything here keeps clear of the boards and the cafés.
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
const TOP := MuseCityConfig.WALK_Y		# what one walks on
const STONE := Color(0.72, 0.68, 0.60)
const IRON := Color(0.045, 0.048, 0.052)
static var _jet: ShaderMaterial
var k := MuseKit.new()
var sets := {}
var dice := RandomNumberGenerator.new()
var solid := StaticBody3D.new()
var trees := PackedVector3Array()		# for the map
var seats: Array = []			# where one can sit: the place, the way one looks, and where one stands before
var posts: Array = []			# where there is something to do or to see: the place, the way one looks, what they do, and what they say about it


static func forget() -> void: _jet = null


# ---- the plaza -----------------------------------------------------------------------------------------------------------
static func plaza(gen: Node3D, at: Vector3) -> MuseSquare:
	var m := MuseSquare.new(); m.name = "Plaza"; m.position = Vector3(at.x, TOP, at.z); m.dice.seed = 77; gen.add_child(m); m._fountain();
	for a: float in [0.52, -0.52, 2.62, -2.62]: m._put(Vector3(sin(a) * 8.3, 0, cos(a) * 8.3), a); m._bench()
	m._put(Vector3(-22.15, 0, 8.4), PI * 0.5); MuseStreet.rack(m.k, m.dice); m._put(Vector3(22.15, 0, -8.0), PI * 0.5); MuseStreet.news(m.k, m.dice); m._put(Vector3(-4.5, 0, 18.0), 0.0); m._bench()
	m.posts = [[Vector3(7.4, 0, 0.0), Vector3(1, 0, 0), ["dance", "dance_b"], ["The water plays my song. Listen!", "One, two, splash. One, two, splash.", "I practise every day. The fountain never misses a beat."]], [Vector3(10.5, 0, -1.5), Vector3(-1, 0, 0.45), ["laugh", "listen", "happy"]], [Vector3(10.9, 0, 0.1), Vector3(-1, 0, 0), ["listen", "happy", "look"]], [Vector3(10.4, 0, 1.7), Vector3(-1, 0, -0.5), ["happy", "laugh_big", "listen"]]]
	m._finish(210.0); return m


func _put(p: Vector3, turn: float) -> void: k.xf = Transform3D(Basis(Vector3.UP, turn), p)
func _bench() -> void: MuseStreet.bench(k); for s: float in [-0.45, 0.45]: seats.append([k.xf * Vector3(s, 0, -0.10), k.xf.basis * Vector3(0, 0, -1), k.xf * Vector3(s, 0, -0.80)])


## As wide and as high as what one bumps into there: 4.2 m round, 0.93 m high. The golden star of the hunt hangs over the bowl in its middle, and the water springs in arcs round it.
func _fountain() -> void:
	k.xf = Transform3D(); k.use(S.SMOOTH, S.OWN, STONE); k.lathe(PackedVector2Array([Vector2(4.20, 0), Vector2(4.20, 0.13), Vector2(4.06, 0.18), Vector2(4.06, 0.22)]), Vector3.ZERO, 48); k.lathe(PackedVector2Array([Vector2(4.06, 0.60), Vector2(4.12, 0.66), Vector2(4.24, 0.74), Vector2(4.26, 0.88), Vector2(4.20, 0.93), Vector2(3.74, 0.93), Vector2(3.70, 0.90), Vector2(3.70, 0.30)]), Vector3.ZERO, 48)
	k.use(S.GLAZED, S.OWN, Color(0.16, 0.46, 0.50)); k.lathe(PackedVector2Array([Vector2(4.05, 0.22), Vector2(4.05, 0.60)]), Vector3.ZERO, 48); k.use(S.GLAZED, S.OWN, Color(0.20, 0.52, 0.56)); k.lathe(PackedVector2Array([Vector2(3.72, 0.34), Vector2(0.9, 0.34)]), Vector3.ZERO, 40)
	for i in 16: k.xf = Transform3D(Basis(Vector3.UP, TAU * i / 16.0), Vector3.ZERO); k.use(S.SMOOTH, S.OWN, STONE.lightened(0.08)); k.block(Vector3(-0.13, 0.18, 4.0), Vector3(0.13, 0.62, 4.13), MuseKit.K)
	k.xf = Transform3D(); k.use(S.SMOOTH, S.OWN, STONE); k.lathe(PackedVector2Array([Vector2(0.95, 0.34), Vector2(0.95, 0.62), Vector2(0.62, 0.74), Vector2(0.48, 0.92), Vector2(0.60, 1.02), Vector2(1.12, 1.12), Vector2(1.18, 1.20), Vector2(1.12, 1.24), Vector2(1.02, 1.20), Vector2(0.86, 1.12)]), Vector3.ZERO, 32, 0.0, TAU, false)
	for i in 4:
		var w := PI * 0.25 + PI * 0.5 * i; var p := Vector3(sin(w) * 3.96, 0.93, cos(w) * 3.96); k.use(S.SMOOTH, S.OWN, STONE.lightened(0.06)); k.lathe(PackedVector2Array([Vector2(0.20, 0), Vector2(0.20, 0.06), Vector2(0.12, 0.10), Vector2(0.10, 0.34), Vector2(0.17, 0.40), Vector2(0.17, 0.44), Vector2(0, 0.44)]), p, 14); k.use(S.LAMP, S.OWN, Color(1.0, 0.82, 0.54), 0.05); k.ball(p + Vector3(0, 0.60, 0), 0.17, 14); k.hard(p + Vector3(-0.14, 0, -0.14), p + Vector3(0.14, 0.76, 0.14))
	_round_solid(4.2, 0.93, Vector3.ZERO); _round_solid(1.12, 0.32, Vector3(0, 0.92, 0)); _water(3.71, 0.86, Vector2(0.05, 0.03)); _water(1.04, 1.205, Vector2(0.04, 0.05)); _jets(14, 3.45, 0.90, 0.92, 1.22, 1.75)


func _round_solid(r: float, high: float, p: Vector3) -> void: var s := CylinderShape3D.new(); s.radius = r; s.height = high; var o := solid.create_shape_owner(solid); solid.shape_owner_set_transform(o, Transform3D(Basis(), p + Vector3(0, high * 0.5, 0))); solid.shape_owner_add_shape(o, s)


## Water that lies: the one of the pump under the old town.
func _water(r: float, y: float, flow: Vector2) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 40; st.set_normal(Vector3.UP)
	for i in n:
		var a := TAU * i / n; var b := TAU * (i + 1) / n
		for p: Vector3 in [Vector3.ZERO, Vector3(sin(b), 0, cos(b)) * r, Vector3(sin(a), 0, cos(a)) * r]: st.set_uv(Vector2(p.x, p.z)); st.add_vertex(p)
	var m := MeshInstance3D.new(); m.name = "Water"; m.mesh = st.commit(); m.material_override = Packs.drain_water(); m.position.y = y; m.set_instance_shader_parameter("flow", flow); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 160.0; add_child(m)


## Arcs of water from r0 on to r1, so much higher in between.
func _jets(n: int, r0: float, y0: float, r1: float, y1: float, high: float) -> void:
	if _jet == null: _jet = ShaderMaterial.new(); _jet.shader = preload("res://shaders/city_jet.gdshader")
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var seg := 12
	for i in n:
		var w := TAU * i / n; var d := Vector3(sin(w), 0, cos(w)); var side := Vector3(d.z, 0, -d.x)
		for cross in 2:
			var last := Vector3.ZERO; var wide := 0.0; var run := float(i) * 0.37
			for q in seg + 1:
				var u := float(q) / seg; var p := d * lerpf(r0, r1, u) + Vector3.UP * (lerpf(y0, y1, u) + 4.0 * high * u * (1.0 - u)); var half_ := lerpf(0.025, 0.085, u); var e := side if cross == 0 else (Vector3.UP + d * 0.5).normalized()
				if q > 0:
					var long := last.distance_to(p); var c := [[last - e * wide, 0.0, run, u - 1.0 / seg], [last + e * wide, 1.0, run, u - 1.0 / seg], [p + e * half_, 1.0, run + long, u], [p - e * half_, 0.0, run + long, u]]
					for j: int in [0, 1, 2, 0, 2, 3]: st.set_normal(d.cross(side).normalized()); st.set_color(Color(1, 1, 1, c[j][3])); st.set_uv(Vector2(c[j][1], c[j][2])); st.add_vertex(c[j][0])
					run += long
				last = p; wide = half_
	var m := MeshInstance3D.new(); m.name = "Jets"; m.mesh = st.commit(); m.material_override = _jet; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 120.0; add_child(m)


## Round beds with a tree in the middle and a rim to sit on.
func _bed(p: Vector3, r: float, tree: String) -> void:
	k.xf = Transform3D(Basis(), p); k.use(S.SMOOTH, S.OWN, STONE.darkened(0.12)); k.lathe(PackedVector2Array([Vector2(r - 0.06, 0), Vector2(r - 0.06, 0.36), Vector2(r + 0.02, 0.40), Vector2(r + 0.02, 0.47), Vector2(r - 0.36, 0.47), Vector2(r - 0.36, 0.38)]), Vector3.ZERO, 24); k.use(S.DIRT, S.OWN, Color(0.20, 0.145, 0.10)); k.lathe(PackedVector2Array([Vector2(r - 0.36, 0.40), Vector2(0, 0.48)]), Vector3.ZERO, 16); _round_solid(r, 0.47, p)
	var s := dice.randf_range(0.78, 0.92); _stand(tree, Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * s), p + Vector3(0, 0.42, 0))); k.hard(Vector3(-0.17, 0.4, -0.17), Vector3(0.17, 4.6, 0.17)); var n := 9
	for j in n: var a := TAU * j / n + dice.randf() * 0.3; _stand(["farm/lavender_a", "farm/lavender_b", "nature/fern_a"][dice.randi_range(0, 2)], Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.38, 0.55)), p + Vector3(sin(a), 0, cos(a)) * (r - 0.66) + Vector3(0, 0.40, 0)))


# ---- the parks -----------------------------------------------------------------------------------------------------------
## Where the band plays in the park, on the floor of the bandstand that furnish.py puts there: who practises on it, and who listens.
static func bandstand(gen: Node3D, t: Transform3D) -> MuseSquare:
	var m := MuseSquare.new(); m.name = "Bandstand"; m.transform = t; gen.add_child(m); m.solid.free()		# nothing is built here, so there is nothing to bump into either
	m.posts = [[Vector3(0, 0.63, 0.3), Vector3(0, 0, 1), ["violin"], ["The band is late. I practise without the violin.", "This is the quiet part. The rest is quiet as well."]], [Vector3(-1.2, 0, 6.6), Vector3(0.2, 0, -1), ["listen", "happy", "listen"]], [Vector3(1.1, 0, 6.9), Vector3(-0.2, 0, -1), ["listen", "wait", "laugh"]]]; return m


# ---- the gate ------------------------------------------------------------------------------------------------------------
## The name of the city over the end of the bridge: two posts of lattice work on brackets beside the deck, a beam from one to the other high above the road, and on it the painted board, to be read from both sides.
static func gate(gen: Node3D) -> MuseSquare:
	var i := MuseBridge.PATH.size() - 2; var u := 0.30; var a := MuseBridge.edge(i, -1.0, 6.85).lerp(MuseBridge.edge(i + 1, -1.0, 6.85), u); var b := MuseBridge.edge(i, 1.0, 6.85).lerp(MuseBridge.edge(i + 1, 1.0, 6.85), u); var x := (b - a) * Vector3(1, 0, 1); var w := x.length() * 0.5; x = x.normalized()
	var m := MuseSquare.new(); m.name = "Gate"; m.transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), (a + b) * 0.5); m.dice.seed = 5; gen.add_child(m); var k := m.k; var iron := Color(0.055, 0.105, 0.105); var gold := Color(0.80, 0.60, 0.24); const LOW := 5.55; const HIGH := 6.25; const TOP_ := 7.55; const R := 0.17
	for s: float in [-1.0, 1.0]:
		var o := Vector3(s * w, 0, 0); k.use(S.METAL, S.OWN, iron); k.block(o + Vector3(-0.34, -0.62, -0.34), o + Vector3(0.34, -0.50, 0.34)); k.block(Vector3(s * (w - 0.90) - 0.42, -0.56, -0.12), Vector3(s * (w - 0.90) + 0.42, -0.34, 0.12)); k.bar(o + Vector3(0, -0.6, 0), Vector3(s * (w - 0.95), -1.6, 0), 0.12)
		for c: Vector2 in [Vector2(-R, -R), Vector2(R, -R), Vector2(R, R), Vector2(-R, R)]: k.box(o + Vector3(c.x, (TOP_ - 0.5) * 0.5, c.y), Vector3(0.065, TOP_ + 0.5, 0.065))
		for n in 14:		# lattice on all four sides, every other one the other way round
			var y0 := -0.40 + n * 0.55; var y1 := y0 + 0.55; var f := 1.0 if n % 2 == 0 else -1.0
			for e: float in [-R, R]: k.bar(o + Vector3(-R * f, y0, e), o + Vector3(R * f, y1, e), 0.030); k.bar(o + Vector3(e, y0, -R * f), o + Vector3(e, y1, R * f), 0.030)
		k.block(o + Vector3(-0.27, TOP_, -0.27), o + Vector3(0.27, TOP_ + 0.10, 0.27)); k.use(S.METAL, S.OWN, gold); k.lathe(PackedVector2Array([Vector2(0.16, 0), Vector2(0.16, 0.05), Vector2(0.07, 0.10), Vector2(0.07, 0.22), Vector2(0.14, 0.28), Vector2(0.0, 0.28)]), o + Vector3(0, TOP_ + 0.10, 0), 14); k.use(S.LAMP, S.OWN, Color(1.0, 0.82, 0.54), 0.05); k.ball(o + Vector3(0, TOP_ + 0.60, 0), 0.24, 16); k.hard(o + Vector3(-0.24, -0.6, -0.24), o + Vector3(0.24, TOP_ + 0.8, 0.24))
		k.use(S.METAL, S.OWN, iron); var arc: Array = []; for n in 11: arc.append(Vector3(s * lerpf(w - 0.2, 2.98, n / 10.0), HIGH + 0.02 + 1.15 * pow(1.0 - n / 10.0, 2.4), 0)); k.wire(arc, 0.07)		# a scroll from the post down to the board
		var curl: Array = []; for n in 15: var q := TAU * n / 14.0 * 1.1; curl.append(Vector3(s * (w - 1.35 + cos(q) * (0.34 - n * 0.016)), HIGH + 0.40 + sin(q) * (0.30 - n * 0.014), 0)); k.wire(curl, 0.045)
	k.use(S.METAL, S.OWN, iron)
	for z: float in [-R, R]:
		k.box(Vector3(0, LOW, z), Vector3(w * 2.0, 0.09, 0.09)); k.box(Vector3(0, HIGH - 0.045, z), Vector3(w * 2.0, 0.09, 0.09)); var n := 18
		for q in n: var x0 := lerpf(-w + R, w - R, float(q) / n); var x1 := lerpf(-w + R, w - R, float(q + 1) / n); k.bar(Vector3(x0, LOW, z), Vector3(x1, HIGH - 0.05, z), 0.034) if q % 2 == 0 else k.bar(Vector3(x0, HIGH - 0.05, z), Vector3(x1, LOW, z), 0.034)
	for q in 10: var at := lerpf(-w + R, w - R, q / 9.0); k.bar(Vector3(at, LOW, -R), Vector3(at, LOW, R), 0.034); k.bar(Vector3(at, HIGH - 0.045, -R), Vector3(at, HIGH - 0.045, R), 0.034)
	k.box(Vector3(0, HIGH - 0.02, 0), Vector3(5.9, 0.04, 0.16)); for x_: float in [-2.2, 2.2]: k.bar(Vector3(x_, HIGH, -R), Vector3(x_, HIGH + 0.10, -0.06), 0.045); k.bar(Vector3(x_, HIGH, R), Vector3(x_, HIGH + 0.10, 0.06), 0.045)
	k.use(S.LAMP, S.OWN, Color(1.0, 0.80, 0.50), 0.3); for q in 25: k.ball(Vector3(lerpf(-w + 0.5, w - 0.5, q / 24.0), LOW - 0.10, 0), 0.055, 6)
	k.hard(Vector3(-w, LOW - 0.05, -0.22), Vector3(w, HIGH, 0.22)); var s_ := Signs.size("muse_city"); k.hard(Vector3(-s_.x * 0.5, HIGH, -0.05), Vector3(s_.x * 0.5, HIGH + s_.y, 0.05)); var board := Signs.board("muse_city", true, 0.08); board.position = Vector3(0, HIGH + s_.y * 0.5, 0); board.set_meta("held", "edge"); m.add_child(board); m._finish(260.0); return m


# ---- the hall of Skyglass ------------------------------------------------------------------------------------------------
## On the north promenade: its floor lies level with the pavement, before it is a court of small stones, and behind it a terrace over the water.
static func hall(gen: Node3D, at: Vector3, plans: Array[MuseBlock]) -> MuseSquare:
	var m := MuseSquare.new(); m.name = "Hall"; m.position = at; m.dice.seed = 9; gen.add_child(m); m._dress_hall(); m._hall_inside(plans)
	m.posts = [[Vector3(-6.2, 0.30, 4.05), Vector3(0.25, 0, -1), ["look", "happy", "listen"], ["Look! That is the city, only much smaller.", "I found my house on it. It is as big as a crumb.", "Can you find the plaza?"]], [Vector3(-3.0, 0.30, -4.25), Vector3(0, 0, 1), ["listen", "happy", "look"], ["Welcome to Skyglass! The lift to the roof is outside, on the left.", "Mind the step. There is no step. It is only something one says.", "We clean the glass every day. Please do not lick it."]]]
	for x: float in [-11.6, 11.6]: m._bed(Vector3(x, 0.29, 5.2), 1.5, "trees/oak_c"); m._bed(Vector3(x, 0.29, -4.4), 1.5, "trees/ash_b")
	m._finish(190.0); return m


## The hall was a white box. Its walls, its roof, its doors and its lift stay as they are; before the walls it gets a plinth, pilasters, a cornice and pictures as large as windows.
func _dress_hall() -> void:
	var o := Vector3.ZERO; var stone := Color(0.80, 0.755, 0.665); var dark := Color(0.105, 0.17, 0.165); var w := 9.2; var d := 6.7; var top := 5.80; k.xf = Transform3D()
	for s: int in [1, 2, 3]:		# east, north, west
		var long := w if s == 2 else d; var out := d if s == 2 else w; k.xf = Transform3D(MuseCityPlan.turned(s), o); var n := 5 if s == 2 else 4; k.use(S.COURSED, S.OWN, stone.darkened(0.10)); k.face(Vector3(-long, 0, out + 0.015), Vector3(long * 2.0, 0, 0), Vector3(0, top, 0), 0.75, 1.0); k.use(S.SMOOTH, S.OWN, stone.darkened(0.35)); k.block(Vector3(-long - 0.07, 0, out), Vector3(long + 0.07, 0.62, out + 0.09), MuseKit.K); k.use(S.SMOOTH, S.OWN, stone)
		for i in n: var x := lerpf(-long + 0.28, long - 0.28, float(i) / (n - 1)); k.block(Vector3(x - 0.30, 0.62, out), Vector3(x + 0.30, 5.05, out + 0.13), MuseKit.K); k.block(Vector3(x - 0.38, 5.05, out), Vector3(x + 0.38, 5.27, out + 0.20), MuseKit.K)
		for i in n - 1:
			var x0 := lerpf(-long + 0.28, long - 0.28, float(i) / (n - 1)) + 0.55; var x1 := lerpf(-long + 0.28, long - 0.28, float(i + 1) / (n - 1)) - 0.55; var side := minf(x1 - x0, 3.1); var mid := (x0 + x1) * 0.5; k.use(S.METAL, S.OWN, dark); k.block(Vector3(mid - side * 0.5 - 0.09, 1.22, out), Vector3(mid + side * 0.5 + 0.09, 1.22 + side + 0.18, out + 0.06), MuseKit.K)
			k.shop = [3, 12, 27, 35, 44, 51, 8, 19, 60, 30][(s * 3 + i) % 10]; k.board(Vector3(mid - side * 0.5, 1.31, out + 0.066), Vector3(side, 0, 0), Vector3(0, side, 0), MuseShops.BILL, 0.16); k.shop = -1
	for s in 4:
		var long := w if s % 2 == 0 else d; var out := d if s % 2 == 0 else w; k.xf = Transform3D(MuseCityPlan.turned(s), o); k.use(S.SMOOTH, S.OWN, stone); k.mould(PackedVector2Array([Vector2(0.0, -0.36), Vector2(0.10, -0.32), Vector2(0.12, -0.14), Vector2(0.34, 0.02), Vector2(0.38, 0.14), Vector2(0.38, 0.22), Vector2(0.0, 0.26)]), -long, long, top - 0.10, out, 1.0, 1.0, false)
		if s != 0: k.block(Vector3(-long, top, out - 0.16), Vector3(long, top + 0.34, out - 0.02)); k.hard(Vector3(-long, top, out - 0.18), Vector3(long, top + 0.34, out))
	k.xf = Transform3D()


## Its front, of clear glass in bronze frames where there was a painted pane; and behind it a floor of two stones, panels of wood, lamps, a desk, and the whole city in miniature.
func _hall_inside(plans: Array[MuseBlock]) -> void:
	var o := Vector3.ZERO; k.xf = Transform3D(Basis(), o); var bronze := Color(0.17, 0.125, 0.08); var pale := Color(0.80, 0.77, 0.71); k.use(S.METAL, S.OWN, bronze)
	for s: float in [-1.0, 1.0]:
		var x0 := minf(s * 2.4, s * 9.0); k.block(Vector3(x0, 0.0, 6.37), Vector3(x0 + 6.6, 0.44, 6.63)); k.block(Vector3(x0, 3.06, 6.40), Vector3(x0 + 6.6, 3.16, 6.60)); k.block(Vector3(x0, 5.36, 6.37), Vector3(x0 + 6.6, 5.50, 6.63)); k.glass(Vector3(x0, 0.44, 6.50), Vector3(6.6, 0, 0), Vector3(0, 4.92, 0))
		for i in 6: var x := x0 + 6.6 * i / 5.0; var w := 0.10 if (i == 0) == (s > 0.0) and i in [0, 5] else 0.045; k.block(Vector3(clampf(x - w, x0, x0 + 6.6), 0.44, 6.39), Vector3(clampf(x + w, x0, x0 + 6.6), 5.36, 6.61))
	k.block(Vector3(-2.4, 3.10, 6.38), Vector3(2.4, 4.50, 6.62)); k.block(Vector3(-2.4, 5.36, 6.37), Vector3(2.4, 5.50, 6.63)); k.glass(Vector3(-2.4, 4.50, 6.50), Vector3(4.8, 0, 0), Vector3(0, 0.86, 0)); for x: float in [-1.2, 0.0, 1.2]: k.block(Vector3(x - 0.045, 4.50, 6.39), Vector3(x + 0.045, 5.36, 6.61))
	k.use(S.METAL, S.OWN, Color(0.72, 0.56, 0.25)); for x: float in [-2.42, 2.34]: k.block(Vector3(x, 0.30, 6.34), Vector3(x + 0.08, 3.10, 6.66))
	k.block(Vector3(-2.42, 3.04, 6.34), Vector3(2.42, 3.11, 6.66)); k.lit = 0.42
	k.use(S.SMOOTH, S.OWN, pale); k.face(Vector3(-8.8, 0.304, 6.36), Vector3(17.6, 0, 0), Vector3(0, 0, -12.66)); k.use(S.SMOOTH, S.OWN, Color(0.30, 0.36, 0.35))		# the floor
	for q: Array in [[-8.8, 6.36, 17.6, 0.5], [-8.8, -5.8, 17.6, 0.5], [-8.8, 5.86, 0.5, 11.66], [8.3, 5.86, 0.5, 11.66]]: k.face(Vector3(q[0], 0.306, q[1]), Vector3(q[2], 0, 0), Vector3(0, 0, -float(q[3])))
	k.lathe(PackedVector2Array([Vector2(2.1, 0.307), Vector2(1.9, 0.307)]), Vector3(0, 0, 3.2), 40); for i in 8: var a := TAU * i / 8.0; var d := Vector3(sin(a), 0, cos(a)); var side := Vector3(d.z, 0, -d.x); var m := Vector3(0, 0.307, 3.2); var far := 1.8 if i % 2 == 0 else 1.1; k.quad(m, m + d * 0.42 - side * 0.17, m + d * far, m + d * 0.42 + side * 0.17)
	for s: int in [1, 2, 3]:		# the walls: wood between pilasters of stone, a rail, a cornice
		var long := 8.8 if s == 2 else 6.3; var out := 6.3 if s == 2 else 8.8; k.xf = Transform3D(MuseCityPlan.turned((s + 2) % 4), o); k.use(S.OAK, S.OWN, Color(0.40, 0.235, 0.125)); k.face(Vector3(-long, 0.30, -out + 0.02), Vector3(long * 2.0, 0, 0), Vector3(0, 5.2, 0), 0.8, 0.9); k.use(S.GRAIN, S.OWN, Color(0.27, 0.15, 0.08)); k.block(Vector3(-long, 0.30, -out), Vector3(long, 0.62, -out + 0.06), MuseKit.K); k.block(Vector3(-long, 1.42, -out), Vector3(long, 1.50, -out + 0.07), MuseKit.K); k.use(S.SMOOTH, S.OWN, pale); k.block(Vector3(-long, 5.12, -out), Vector3(long, 5.50, -out + 0.16), MuseKit.K)
		var n := 7 if s == 2 else 5; for i in n: var x := lerpf(-long + 0.2, long - 0.2, float(i) / (n - 1)); k.block(Vector3(x - 0.2, 0.30, -out), Vector3(x + 0.2, 5.12, -out + 0.11), MuseKit.K)
	k.xf = Transform3D(Basis(), o); k.use(S.SMOOTH, S.OWN, Color(0.86, 0.84, 0.79)); k.face(Vector3(-8.8, 5.488, -6.3), Vector3(17.6, 0, 0), Vector3(0, 0, 12.66)); for x: float in [-6.0, 0.0, 6.0]: for z: float in [-3.4, 2.6]: k.use(S.METAL, S.OWN, Color(0.72, 0.56, 0.25)); k.rod(Vector3(x, 4.62, z), 0.014, 0.88, 6); k.lathe(PackedVector2Array([Vector2(0.44, 4.40), Vector2(0.46, 4.46), Vector2(0.10, 4.66), Vector2(0, 4.68)]), Vector3(x, 0, z), 20); k.lathe(PackedVector2Array([Vector2(0.09, 4.63), Vector2(0.43, 4.41)]), Vector3(x, 0, z), 20); k.use(S.LAMP, S.OWN, Color(1.0, 0.84, 0.58), 0.05); k.ball(Vector3(x, 4.42, z), 0.21, 14)
	# the desk, round the box that has always been there
	k.use(S.OAK, S.OWN, Color(0.46, 0.27, 0.14)); k.block(Vector3(-5.52, 0.30, -3.62), Vector3(-0.48, 1.34, -2.38), MuseKit.U); k.use(S.GRAIN, S.OWN, Color(0.24, 0.135, 0.07)); for i in 9: var x := -5.40 + i * 0.60; k.block(Vector3(x - 0.05, 0.42, -2.38), Vector3(x + 0.05, 1.28, -2.345), MuseKit.K)
	k.use(S.SMOOTH, S.OWN, Color(0.20, 0.27, 0.26)); k.block(Vector3(-5.66, 1.34, -3.74), Vector3(-0.34, 1.42, -2.26)); k.use(S.METAL, S.OWN, Color(0.80, 0.62, 0.28)); k.lathe(PackedVector2Array([Vector2(0.10, 1.42), Vector2(0.10, 1.44), Vector2(0.075, 1.50), Vector2(0.03, 1.525), Vector2(0.015, 1.55), Vector2(0, 1.55)]), Vector3(-1.5, 0, -2.55), 16); k.rod(Vector3(-4.6, 1.42, -2.9), 0.018, 0.40, 8); k.use(S.CLOTH, S.OWN, Color(0.10, 0.36, 0.25)); k.lathe(PackedVector2Array([Vector2(0.21, 1.76), Vector2(0.12, 1.94)]), Vector3(-4.6, 0, -2.9), 16)
	for q: Array in [[-3.2, Color(0.62, 0.16, 0.12)], [-3.06, Color(0.16, 0.34, 0.48)], [-2.9, Color(0.80, 0.60, 0.20)]]: k.use(S.CLOTH, S.OWN, q[1]); k.block(Vector3(float(q[0]) - 0.06, 1.42, -3.3), Vector3(float(q[0]) + 0.05, 1.74, -3.06))
	_miniature(plans, Vector3(-5.5, 0.30, 2.3) + o); k.lit = 0.0; k.xf = Transform3D()


## The city as it is, two hundred times smaller, on a table: every tower, every house, the park with its trees, and the bridge.
func _miniature(plans: Array[MuseBlock], at: Vector3) -> void:
	var f := 1.0 / 205.0; var c := MuseCityConfig.CENTER; var w := MuseCityConfig.SIZE.x * f * 0.5; var d := MuseCityConfig.SIZE.y * f * 0.5; k.xf = Transform3D(Basis(), at); k.use(S.OAK, S.OWN, Color(0.36, 0.20, 0.10)); for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: k.block(Vector3(x * (w - 0.02) - 0.07, 0, z * (d - 0.02) - 0.07), Vector3(x * (w - 0.02) + 0.07, 0.66, z * (d - 0.02) + 0.07), MuseKit.U)
	k.block(Vector3(-w - 0.10, 0.62, -d - 0.10), Vector3(w + 0.10, 0.74, d + 0.10)); k.use(S.GLAZED, S.OWN, Color(0.10, 0.27, 0.36)); k.face(Vector3(-w - 0.06, 0.742, d + 0.06), Vector3(w * 2.0 + 0.12, 0, 0), Vector3(0, 0, -d * 2.0 - 0.12))
	var plan := MuseCityPlan.read(); var small := func(q: Vector3) -> Vector2: return Vector2(q.x - c.x, q.z - c.z) * f
	var outline := func(list: Array, tol: float) -> PackedVector2Array: return thin(PackedVector2Array(list.map(func(q: Array) -> Vector2: return Vector2(q[0] - c.x, q[1] - c.z) * f)), tol * f)
	k.use(S.SMOOTH, S.OWN, Color(0.56, 0.55, 0.53)); _slab(outline.call(plan.shore, 1.6), 0.742, 0.765); for q: Array in plan.isles: _slab(outline.call(q, 0.8), 0.742, 0.76)
	for b: Dictionary in plan.blocks: k.use(S.SMOOTH, S.OWN, Color(0.70, 0.68, 0.64)); _slab(outline.call(b.poly, 1.0), 0.765, 0.771)
	k.use(S.CLOTH, S.OWN, Color(0.25, 0.43, 0.16)); _slab(outline.call(plan.places.park, 1.0), 0.765, 0.775); k.use(S.GLAZED, S.OWN, Color(0.16, 0.40, 0.48))
	for i in 60: var q := MuseCityPlan.world(plan.places.park[(i * 37) % plan.places.park.size()]).lerp(MuseCityPlan.world(plan.places.park[(i * 71 + 30) % plan.places.park.size()]), fposmod(i * 0.618, 1.0)); var p: Vector2 = small.call(q); k.use(S.CLOTH, S.OWN, Color(0.16, 0.30, 0.09).lightened(0.12 * (i % 3))); k.ball(Vector3(p.x, 0.795, p.y), 0.022, 6)
	var tones: Dictionary = { "downtown": Color(0.80, 0.70, 0.52), "skyglass": Color(0.55, 0.66, 0.72), "midtown": Color(0.62, 0.40, 0.30), "university": Color(0.78, 0.66, 0.44), "arts": Color(0.56, 0.32, 0.26), "market": Color(0.80, 0.56, 0.30), "garden": Color(0.74, 0.62, 0.50), "harbour": Color(0.46, 0.42, 0.40) }
	for m in plans:
		var b := m.plan; var t := Transform3D(Basis(Vector3.UP, b.yaw), Vector3((b.at.x - c.x) * f, 0.771, (b.at.z - c.z) * f)); var tone: Color = tones[b.district]; var n := 0
		k.xf = Transform3D(Basis(), at) * t * Transform3D(Basis().scaled(Vector3.ONE * f), Vector3.ZERO)
		for h: Dictionary in m.ring.houses: n += 1; k.use(S.SMOOTH, S.OWN, tone.lerp(h.wall, 0.45).darkened(0.05 * (n % 3))); _prism(h.poly, 0.0, float(h.roof))
		if b.tower: k.use(S.SMOOTH, S.OWN, tone.lightened(0.12)); var x: float = b.wide * 0.5; var z: float = b.deep * 0.5; k.block(Vector3(-x, 0, -z), Vector3(x, b.h * 0.82, z), MuseKit.U); k.block(Vector3(-x * 0.7, b.h * 0.82, -z * 0.7), Vector3(x * 0.7, b.h, z * 0.7), MuseKit.U)
	k.xf = Transform3D(Basis(), at)
	k.use(S.METAL, S.OWN, Color(0.72, 0.56, 0.25)); for x: float in [-1.0, 1.0]: k.bar(Vector3(x * (w + 0.12), 0.95, -d - 0.12), Vector3(x * (w + 0.12), 0.95, d + 0.12), 0.03); k.bar(Vector3(-w - 0.12, 0.95, x * (d + 0.12)), Vector3(w + 0.12, 0.95, x * (d + 0.12)), 0.03); for z: float in [-1.0, 1.0]: k.rod(Vector3(x * (w + 0.12), 0.0, z * (d + 0.12)), 0.018, 0.96, 8)
	k.hard(Vector3(-w - 0.14, 0, -d - 0.14), Vector3(w + 0.14, 0.97, d + 0.14))


## An outline that bulges, from one height to another; and any outline, in triangles.
func _prism(p: PackedVector2Array, y0: float, y1: float) -> void:
	for i in p.size(): var a := p[i]; var b := p[(i + 1) % p.size()]; k.quad(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y))
	k.plate(p, y1)
func _slab(p: PackedVector2Array, y0: float, y1: float) -> void:
	var q := Geometry2D.triangulate_polygon(p); for i in p.size(): var a := p[i]; var b := p[(i + 1) % p.size()]; k.quad(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y))
	for i in range(0, q.size(), 3):
		var t := PackedVector2Array([p[q[i]], p[q[i + 1]], p[q[i + 2]]]); if (t[1] - t[0]).cross(t[2] - t[0]) > 0.0: t = PackedVector2Array([t[0], t[2], t[1]])
		k.plate(t, y1)


## Only the points an outline needs.
static func thin(p: PackedVector2Array, tol: float) -> PackedVector2Array:
	var out := PackedVector2Array(); var n := p.size(); if n < 4: return p
	out.append(p[0]); var from := 0
	for i in range(2, n + 1):
		var d := (p[i % n] - p[from]).normalized(); for j in range(from + 1, i): if absf((p[j] - p[from]).cross(d)) > tol: out.append(p[i - 1]); from = i - 1; break
	return out


static func telescope(k: MuseKit) -> void:
	k.use(S.PAINT, S.OWN, Color(0.10, 0.24, 0.30)); k.lathe(PackedVector2Array([Vector2(0.24, 0), Vector2(0.24, 0.06), Vector2(0.09, 0.14), Vector2(0.075, 1.02), Vector2(0.13, 1.08), Vector2(0.0, 1.10)]), Vector3.ZERO, 14); k.block(Vector3(-0.22, 1.14, -0.26), Vector3(0.22, 1.40, 0.22)); k.use(S.METAL, S.OWN, Color(0.74, 0.60, 0.28))
	for x: float in [-0.10, 0.10]: k.bar(Vector3(x, 1.27, -0.44), Vector3(x, 1.27, -0.25), 0.15); k.bar(Vector3(x, 1.27, 0.21), Vector3(x, 1.27, 0.32), 0.09)
	k.block(Vector3(0.20, 1.16, -0.05), Vector3(0.27, 1.34, 0.10)); k.hard(Vector3(-0.22, 0, -0.30), Vector3(0.22, 1.42, 0.26))


## Knee-high, with a cap that shines at night.
static func light(k: MuseKit, p: Vector3) -> void:
	k.use(S.METAL, S.OWN, IRON); k.lathe(PackedVector2Array([Vector2(0.085, 0), Vector2(0.065, 0.05), Vector2(0.055, 0.46)]), p, 10); k.use(S.LAMP, S.OWN, Color(1.0, 0.82, 0.54), 0.05); k.lathe(PackedVector2Array([Vector2(0.055, 0.46), Vector2(0.055, 0.56)]), p, 10); k.use(S.METAL, S.OWN, IRON); k.lathe(PackedVector2Array([Vector2(0.09, 0.56), Vector2(0.075, 0.60), Vector2(0, 0.63)]), p, 10); k.hard(p + Vector3(-0.07, 0, -0.07), p + Vector3(0.07, 0.62, 0.07))


## An iron post, as thick as a leg, for the ropes of the boats.
static func bollard(k: MuseKit, p: Vector3) -> void:
	k.use(S.METAL, S.OWN, Color(0.05, 0.055, 0.06)); k.lathe(PackedVector2Array([Vector2(0.26, 0), Vector2(0.26, 0.05), Vector2(0.13, 0.09), Vector2(0.12, 0.34), Vector2(0.21, 0.42), Vector2(0.20, 0.50), Vector2(0.10, 0.56), Vector2(0, 0.57)]), p, 16); k.hard(p + Vector3(-0.17, 0, -0.17), p + Vector3(0.17, 0.57, 0.17))


# ---- all of them ---------------------------------------------------------------------------------------------------------
func _stand(what: String, t: Transform3D) -> void:
	if not sets.has(what): sets[what] = [] as Array[Transform3D]
	sets[what].append(t); if what.begins_with("trees/"): trees.append(t.origin)


func _finish(reach: float) -> void:
	k.xf = Transform3D(); var m := MeshInstance3D.new(); m.name = "Laid"; m.mesh = k.mesh(); m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(m); solid.name = "Solid"; solid.collision_layer = 1; solid.collision_mask = 0; MuseKit.boxes(solid, k.solid); add_child(solid)
	for what: String in sets:
		var q := what.split("/"); var mesh := Packs.mesh(q[0], q[1]); if mesh == null: push_error("not in the packs: " + what); continue
		var at: Array[Transform3D] = sets[what]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = at.size()
		for i in at.size(): mm.set_instance_transform(i, at[i])
		var g := MultiMeshInstance3D.new(); g.name = q[1]; g.multimesh = mm; g.gi_mode = GeometryInstance3D.GI_MODE_STATIC; g.visibility_range_end = 230.0 if q[0] == "trees" else 62.0 if q[0] == "nature" else 75.0 if q[0] == "farm" else MuseBlock.REACH.get(q[1], reach * 0.5); g.visibility_range_end_margin = 10.0; add_child(g)
		if q[0] == "nature": g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k = null; sets = {}
