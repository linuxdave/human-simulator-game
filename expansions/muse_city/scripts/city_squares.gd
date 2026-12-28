class_name MuseSquare extends Node3D
## The open places between the blocks: the plaza with its fountain, and two parks, one with a bandstand and one with a pond and a playground.
## What missions, cafés and boards need stands where it always stood; everything here keeps clear of it.
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
const TOP := MuseCityConfig.DECK_Y + 0.47		# what one walks on: the paving of the plaza, the lawn of a park
const PATH := MuseCityConfig.DECK_Y + 0.39		# the pavement round a park, as high as that of the blocks
const STONE := Color(0.72, 0.68, 0.60)
const IRON := Color(0.045, 0.048, 0.052)
static var _jet: ShaderMaterial
static var _lawn: ShaderMaterial
static var _tufts := {}
var k := MuseKit.new()
var sets := {}
var dice := RandomNumberGenerator.new()
var solid := StaticBody3D.new()
var trees := PackedVector3Array()		# for the map
var seats: Array = []			# where one can sit: the place, the way one looks, and where one stands before
var posts: Array = []			# where there is something to do or to see: the place, the way one looks, what they do, and what they say about it


static func forget() -> void: _jet = null; _lawn = null; _tufts.clear()


# ---- the plaza -----------------------------------------------------------------------------------------------------------
static func plaza(gen: Node3D, at: Vector3) -> MuseSquare:
	var m := MuseSquare.new(); m.name = "Plaza"; m.position = Vector3(at.x, TOP, at.z); m.dice.seed = 77; gen.add_child(m); m._floor(); m._fountain(); m._round_beds(); m._kiosk(Vector3(0, 0, -13.4))
	for a: float in [0.52, -0.52, 2.62, -2.62]: m._put(Vector3(sin(a) * 8.3, 0, cos(a) * 8.3), a); m._bench()
	for p: Vector3 in [Vector3(-12, 0, 18.1), Vector3(-12, 0, -18.1), Vector3(12, 0, -18.1), Vector3(22.1, 0, 0), Vector3(-22.1, 0, 0)]: m._lamp(p)
	m._put(Vector3(-22.15, 0, 8.4), PI * 0.5); MuseStreet.rack(m.k, m.dice); m._put(Vector3(22.15, 0, -8.0), PI * 0.5); MuseStreet.news(m.k, m.dice); m._put(Vector3(-4.5, 0, 18.0), 0.0); m._bench()
	m.posts = [[Vector3(7.4, 0, 0.0), Vector3(1, 0, 0), ["dance", "dance_b"], ["The water plays my song. Listen!", "One, two, splash. One, two, splash.", "I practise every day. The fountain never misses a beat."]], [Vector3(10.5, 0, -1.5), Vector3(-1, 0, 0.45), ["laugh", "listen", "happy"]], [Vector3(10.9, 0, 0.1), Vector3(-1, 0, 0), ["listen", "happy", "look"]], [Vector3(10.4, 0, 1.7), Vector3(-1, 0, -0.5), ["happy", "laugh_big", "listen"]]]
	m._finish(210.0); return m


func _put(p: Vector3, turn: float) -> void: k.xf = Transform3D(Basis(Vector3.UP, turn), p)
func _bench() -> void: MuseStreet.bench(k); for s: float in [-0.45, 0.45]: seats.append([k.xf * Vector3(s, 0, -0.10), k.xf.basis * Vector3(0, 0, -1), k.xf * Vector3(s, 0, -0.80)])


func _floor() -> void:
	k.xf = Transform3D(); var a := Vector2(23, 19); k.hard(Vector3(-a.x, -0.6, -a.y), Vector3(a.x, 0, a.y))
	for s in 4:
		var long := a.x if s % 2 == 0 else a.y; var out := a.y if s % 2 == 0 else a.x; k.xf = Transform3D(MuseCityPlan.turned(s), Vector3.ZERO); k.use(S.ASHLAR, S.OWN, Color(0.66, 0.655, 0.64)); k.face(Vector3(-long, -0.18, out), Vector3(long * 2.0, 0, 0), Vector3(0, 0.18, 0), 0.6, 1.0); k.quad(Vector3(-long, 0, out), Vector3(long, 0, out), Vector3(long - 0.34, 0, out - 0.34), Vector3(-long + 0.34, 0, out - 0.34))
		k.use(S.SETTS, S.OWN, Color(0.42, 0.41, 0.40)); k.quad(Vector3(-long + 0.34, 0, out - 0.34), Vector3(long - 0.34, 0, out - 0.34), Vector3(long - 1.5, 0, out - 1.5), Vector3(-long + 1.5, 0, out - 1.5))
	k.xf = Transform3D(); k.use(S.SETTS_ZIGZAG, S.OWN, Color(0.64, 0.57, 0.49)); k.face(Vector3(-a.x + 1.5, 0, a.y - 1.5), Vector3(a.x * 2.0 - 3.0, 0, 0), Vector3(0, 0, -a.y * 2.0 + 3.0))
	k.use(S.ASHLAR, S.OWN, Color(0.74, 0.72, 0.67))		# bands of pale stone from the fountain out to the edges
	for i in 8:
		var w := PI * 0.125 + PI * 0.25 * i; var d := Vector3(sin(w), 0, cos(w)); var side := Vector3(d.z, 0, -d.x) * 0.26; var far := minf((a.x - 1.5) / absf(d.x), (a.y - 1.5) / absf(d.z)) - 0.1; var up := Vector3(0, 0.004, 0); k.quad(d * 10.2 - side + up, d * far - side + up, d * far + side + up, d * 10.2 + side + up)
	for q: Array in [[S.SETTS, 6.1, 4.1, 0.004, Color(0.38, 0.37, 0.36)], [S.SETTS_BIG, 9.6, 6.1, 0.005, Color(0.70, 0.65, 0.57)], [S.ASHLAR, 10.3, 9.6, 0.006, Color(0.74, 0.72, 0.67)]]: k.use(q[0], S.OWN, q[4]); k.lathe(PackedVector2Array([Vector2(q[1], q[3]), Vector2(q[2], q[3])]), Vector3.ZERO, 48)
	k.use(S.SETTS, S.OWN, Color(0.36, 0.35, 0.34))		# and a star of dark stones, one ray for every band
	for i in 16:
		var w := TAU * i / 16.0; var d := Vector3(sin(w), 0, cos(w)); var side := Vector3(d.z, 0, -d.x); var up := Vector3(0, 0.009, 0); k.quad(d * 6.2 - side * 0.42 + up, d * (9.3 if i % 2 else 8.0) + up, d * (9.3 if i % 2 else 8.0) + up, d * 6.2 + side * 0.42 + up)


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
func _round_beds() -> void:
	var trees := ["trees/ash_b", "trees/oak_c"]; var i := 0
	for p: Vector3 in [Vector3(-8.0, 0, 12.8), Vector3(6.5, 0, 12.6), Vector3(-8.2, 0, -12.6), Vector3(8.2, 0, -12.6), Vector3(-18.5, 0, -11.6), Vector3(18.5, 0, -11.6), Vector3(-18.5, 0, 11.8), Vector3(18.5, 0, 11.8)]: _bed(p, 1.5, trees[i % 2]); i += 1


func _bed(p: Vector3, r: float, tree: String) -> void:
	k.xf = Transform3D(Basis(), p); k.use(S.SMOOTH, S.OWN, STONE.darkened(0.12)); k.lathe(PackedVector2Array([Vector2(r - 0.06, 0), Vector2(r - 0.06, 0.36), Vector2(r + 0.02, 0.40), Vector2(r + 0.02, 0.47), Vector2(r - 0.36, 0.47), Vector2(r - 0.36, 0.38)]), Vector3.ZERO, 24); k.use(S.DIRT, S.OWN, Color(0.20, 0.145, 0.10)); k.lathe(PackedVector2Array([Vector2(r - 0.36, 0.40), Vector2(0, 0.48)]), Vector3.ZERO, 16); _round_solid(r, 0.47, p)
	var s := dice.randf_range(0.78, 0.92); _stand(tree, Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * s), p + Vector3(0, 0.42, 0))); k.hard(Vector3(-0.17, 0.4, -0.17), Vector3(0.17, 4.6, 0.17)); var n := 9
	for j in n: var a := TAU * j / n + dice.randf() * 0.3; _stand(["farm/lavender_a", "farm/lavender_b", "nature/fern_a"][dice.randi_range(0, 2)], Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.38, 0.55)), p + Vector3(sin(a), 0, cos(a)) * (r - 0.66) + Vector3(0, 0.40, 0)))


## Papers and comics under a little dome.
func _kiosk(p: Vector3) -> void:
	var green := Color(0.075, 0.20, 0.17); var gold := Color(0.80, 0.60, 0.24); var n := 8; var r := 1.45; k.xf = Transform3D(Basis(), p); k.use(S.SMOOTH, S.OWN, STONE.darkened(0.2)); k.lathe(PackedVector2Array([Vector2(r + 0.12, 0), Vector2(r + 0.12, 0.10), Vector2(0, 0.10)]), Vector3.ZERO, n, PI / n, TAU + PI / n)
	for i in n:
		var a := TAU * i / n; var w := 2.0 * r * tan(PI / n); k.xf = Transform3D(Basis(), p) * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO); var open := i in [0, 1, 7]; k.use(S.PAINT, S.OWN, green); k.box(Vector3(-w * 0.5, 1.25, r), Vector3(0.10, 2.3, 0.10), MuseKit.U | MuseKit.T); k.block(Vector3(-w * 0.5, 0.10, r - 0.06), Vector3(w * 0.5, 0.95, r), MuseKit.U); k.use(S.PAINT, S.OWN, green.lightened(0.10)); k.block(Vector3(-w * 0.5 + 0.12, 0.24, r), Vector3(w * 0.5 - 0.12, 0.82, r + 0.025), MuseKit.K)
		if open:
			k.use(S.OAK, S.OWN, Color(0.34, 0.20, 0.11)); k.block(Vector3(-w * 0.5, 0.95, r - 0.45), Vector3(w * 0.5, 1.0, r + 0.10)); k.lit = 0.8; MuseGoods.fill(k, k.xf * Transform3D(Basis(), Vector3(0, 1.0, r - 0.20)), w * 0.94, 0.42, 0.55, ["comics", "comics", "books"][i % 3], dice); k.lit = 0.0
			k.xf = Transform3D(Basis(), p) * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO); k.use(S.CLOTH, S.OWN, Color(0.60, 0.11, 0.09)); k.quad(Vector3(-w * 0.62, 2.02, r + 0.72), Vector3(w * 0.62, 2.02, r + 0.72), Vector3(w * 0.5, 2.36, r + 0.02), Vector3(-w * 0.5, 2.36, r + 0.02)); k.quad(Vector3(w * 0.62, 2.0, r + 0.72), Vector3(-w * 0.62, 2.0, r + 0.72), Vector3(-w * 0.5, 2.34, r + 0.02), Vector3(w * 0.5, 2.34, r + 0.02), 0.6, 0.6); k.use(S.CLOTH, S.OWN, Color(0.88, 0.83, 0.72)); k.quad(Vector3(-w * 0.62, 1.86, r + 0.725), Vector3(w * 0.62, 1.86, r + 0.725), Vector3(w * 0.62, 2.02, r + 0.72), Vector3(-w * 0.62, 2.02, r + 0.72))
		else:
			k.use(S.PAINT, S.OWN, green); k.block(Vector3(-w * 0.5, 0.95, r - 0.05), Vector3(w * 0.5, 2.4, r - 0.01), MuseKit.U); k.shop = [9, 21, 33, 40, 52][i % 5]; k.board(Vector3(-w * 0.36, 1.10, r + 0.004), Vector3(w * 0.72, 0, 0), Vector3(0, 1.12, 0), MuseShops.BILL, 0.30); k.shop = -1
		k.use(S.PAINT, S.OWN, gold); k.block(Vector3(-w * 0.52, 2.40, r - 0.02), Vector3(w * 0.52, 2.50, r + 0.08), 0)
	k.xf = Transform3D(Basis(), p); k.use(S.TIN, S.OWN, Color(0.22, 0.42, 0.36)); k.lathe(PackedVector2Array([Vector2(r + 0.42, 2.46), Vector2(r + 0.40, 2.54), Vector2(r + 0.02, 2.72), Vector2(1.05, 3.05), Vector2(0.62, 3.42), Vector2(0.22, 3.62), Vector2(0.16, 3.78), Vector2(0.0, 3.80)]), Vector3.ZERO, n * 2); k.use(S.METAL, S.OWN, gold); k.ball(Vector3(0, 3.92, 0), 0.13, 10); k.use(S.LAMP, S.OWN, Color(1.0, 0.84, 0.58), 0.6); k.box(Vector3(0, 2.36, 0), Vector3(0.9, 0.05, 0.9)); _round_solid(r + 0.06, 2.5, p); _round_solid(r + 0.36, 0.3, p + Vector3(0, 2.46, 0)); _round_solid(0.9, 1.0, p + Vector3(0, 2.7, 0))


# ---- the parks -----------------------------------------------------------------------------------------------------------
static func park(gen: Node3D, at: Vector3, pond: bool) -> MuseSquare:
	var m := MuseSquare.new(); m.name = "ParkPond" if pond else "ParkBandstand"; m.position = Vector3(at.x, TOP, at.z); m.dice.seed = 11 if pond else 12; gen.add_child(m); m._green(Rect2(5.8, 5.4, 13.6, 9.0) if pond else Rect2())
	if pond: m._pond()
	else: m._bandstand()
	for p: Vector3 in [Vector3(-12, -0.08, 18.1), Vector3(12, -0.08, 18.1), Vector3(-12, -0.08, -18.1), Vector3(12, -0.08, -18.1), Vector3(22.1, -0.08, 0), Vector3(-22.1, -0.08, 0)]: m._lamp(p)
	var spots: Array = [["trees/oak_a", -17.0, -4.6, 0.72], ["trees/ash_b", -6.4, -12.6, 0.95], ["trees/oak_c", 6.8, -13.0, 1.0], ["trees/ash_b", 17.4, 3.9, 0.90], ["trees/oak_c", -6.6, 12.6, 1.0]]; if not pond: spots.append_array([["trees/oak_a", 17.6, -4.4, 0.70], ["trees/oak_b", 7.0, 12.4, 0.85]])
	for q: Array in spots: m._stand(q[0], Transform3D(Basis(Vector3.UP, m.dice.randf() * TAU).scaled(Vector3.ONE * float(q[3])), Vector3(q[1], -0.04, q[2]))); m.k.xf = Transform3D(); m._round_solid(0.30 * float(q[3]), 5.0, Vector3(q[1], 0, q[2]))
	for q: Array in [[-3.4, -8.5, PI * 0.5], [3.4, -8.5, -PI * 0.5], [-12.5, -2.0, PI], [12.5, -2.0, PI], [-12.5, 2.0, 0.0], [12.5, 2.0, 0.0]]: m._put(Vector3(q[0] if absf(q[0]) > 5.0 else signf(q[0]) * 1.75, 0, q[1]), float(q[2]) if absf(q[0]) > 5.0 else signf(q[0]) * PI * 0.5); m._bench()
	if pond: m.posts = [[Vector3(-3.6, 0, 3.7), Vector3(1, 0, -1), ["look", "wait", "look"], ["The ducks are on holiday. I am minding the pond.", "I threw in a coin and wished for ducks."]], [Vector3(-2.6, 0, 4.6), Vector3(0.6, 0, -1), ["talk", "phone", "look"]]]
	else: m.posts = [[Vector3(0, 0, 0.3), Vector3(0, 0, 1), ["violin"], ["The band is late. I practise without the violin.", "This is the quiet part. The rest is quiet as well."]], [Vector3(-1.2, 0, 6.4), Vector3(0.2, 0, -1), ["listen", "happy", "listen"]], [Vector3(1.1, 0, 6.7), Vector3(-0.2, 0, -1), ["listen", "wait", "laugh"]]]
	m._flowers(); m._finish(170.0); return m


## A strip of pavement with a kerb, a lawn a hand higher, and gravel ways from every side to the middle.
func _green(bare: Rect2) -> void:
	k.xf = Transform3D(); k.hard(Vector3(-23, -0.7, -19), Vector3(23, -0.08, 19)); k.hard(Vector3(-20.4, -0.3, -16.4), Vector3(20.4, 0, 16.4))
	for s in 4:
		var long := 23.0 if s % 2 == 0 else 19.0; var out := 19.0 if s % 2 == 0 else 23.0; k.xf = Transform3D(MuseCityPlan.turned(s), Vector3(0, -0.08, 0)); k.use(S.ASHLAR, S.OWN, Color(0.66, 0.655, 0.64)); k.face(Vector3(-long, -0.12, out), Vector3(long * 2.0, 0, 0), Vector3(0, 0.12, 0), 0.6, 1.0); k.quad(Vector3(-long, 0, out), Vector3(long, 0, out), Vector3(long - 0.30, 0, out - 0.30), Vector3(-long + 0.30, 0, out - 0.30))
		k.use(S.SETTS_ZIGZAG, S.OWN, Color(0.56, 0.54, 0.49)); k.quad(Vector3(-long + 0.30, 0, out - 0.30), Vector3(long - 0.30, 0, out - 0.30), Vector3(long - 2.6, 0, out - 2.6), Vector3(-long + 2.6, 0, out - 2.6)); k.use(S.SMOOTH, S.OWN, STONE.darkened(0.15)); k.face(Vector3(-long + 2.6, 0, out - 2.6), Vector3(long * 2.0 - 5.2, 0, 0), Vector3(0, 0.09, 0), 0.7, 1.0)
		k.xf = Transform3D(MuseCityPlan.turned(s), Vector3.ZERO); k.use(S.SMOOTH, S.OWN, STONE.darkened(0.10)); k.face(Vector3(-long + 2.6, 0.01, out - 2.6), Vector3(long * 2.0 - 5.2, 0, 0), Vector3(0, 0, -0.16)); k.use(S.METAL, S.OWN, IRON); var x := -long + 2.9
		while x < long - 3.2:		# a knee-high rail of hoops along the lawn, open where the ways come in
			if absf(x + 0.4) > 2.2 and not (s == 0 and absf(x + 0.4) < 4.6): k.wire(range(7).map(func(q: int) -> Vector3: return Vector3(x + 0.4 - cos(PI * q / 6.0) * 0.38, 0.02 + sin(PI * q / 6.0) * 0.40, out - 2.76)), 0.022)
			x += 0.62
	_meadow(Vector2(20.4, 16.4), 0.0, func(p: Vector2) -> float: return 1.0 if p.y > 12.0 and absf(p.x) < 4.2 else clampf(maxf((1.35 - minf(absf(p.x), absf(p.y))) * 1.6 + 0.5, (6.1 - p.length()) * 1.6 + 0.5), 0.0, 1.0), bare)


## Grass, and gravel where `gravel` says so, in one sheet. On the grass stand blades and daisies (city_blades.gdshader).
func _meadow(h: Vector2, y: float, gravel: Callable, bare := Rect2()) -> void:
	var nx := roundi(h.x * 5.0); var nz := roundi(h.y * 5.0); var a := []; a.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var q := PackedInt32Array(); var open := Image.create_empty(nx + 1, nz + 1, false, Image.FORMAT_R8)
	for iz in nz + 1:
		for ix in nx + 1:
			var p := Vector2(-h.x + h.x * 2.0 * ix / nx, -h.y + h.y * 2.0 * iz / nz); var g: float = gravel.call(p); v.append(Vector3(p.x, y, p.y)); n.append(Vector3.UP); c.append(Color(g, 0, 0)); open.set_pixel(ix, iz, Color(0.0 if g > 0.05 or bare.has_point(p) else 1.0, 0, 0))
			if ix < nx and iz < nz: var i := iz * (nx + 1) + ix; q.append_array([i, i + 1, i + nx + 2, i, i + nx + 2, i + nx + 1])
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = q; var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := MeshInstance3D.new(); m.name = "Lawn"; m.mesh = mesh; m.material_override = _turf(); m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(m); var mask := ImageTexture.create_from_image(open)
	for daisy: bool in [false, true]:
		var s := ShaderMaterial.new(); s.shader = preload("res://shaders/city_blades.gdshader"); var gap := 0.62 if daisy else 0.27; s.set_shader_parameter("open", mask); s.set_shader_parameter("corner", position + Vector3(-h.x, y - 0.01, -h.y)); s.set_shader_parameter("size", h * 2.0); s.set_shader_parameter("gap", gap); s.set_shader_parameter("share", 0.16 if daisy else 1.0)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _tuft(daisy); mm.instance_count = floori(h.x * 2.0 / gap) * floori(h.y * 2.0 / gap); var g := MultiMeshInstance3D.new(); g.name = "Daisies" if daisy else "Blades"; g.multimesh = mm; g.material_override = s
		g.custom_aabb = AABB(Vector3(-h.x, y - 0.1, -h.y), Vector3(h.x * 2.0, 0.6, h.y * 2.0)); g.visibility_range_end = 62.0; g.visibility_range_end_margin = 6.0; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(g)


## Seven blades of grass; or a daisy, as large as a coin.
static func _tuft(daisy: bool) -> ArrayMesh:
	if _tufts.has(daisy): return _tufts[daisy]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 1 if daisy else 7:
		var a := TAU * i / 7.0 + r.randf() * 0.7; var side := Vector3(cos(a), 0, -sin(a)); var out := Vector3(sin(a), 0, cos(a)); var o := Vector3.ZERO if daisy else out * r.randf_range(0.02, 0.15); var w := 0.004 if daisy else r.randf_range(0.007, 0.011); var h := 0.10 if daisy else r.randf_range(0.065, 0.125); var lean := out * (0.0 if daisy else h * r.randf_range(0.15, 0.55))
		var p := [o - side * w, o + side * w, o + side * w * 0.8 + lean * 0.35 + Vector3(0, h * 0.55, 0), o - side * w * 0.8 + lean * 0.35 + Vector3(0, h * 0.55, 0), o + lean + Vector3(0, h, 0)]; var t := [0.0, 0.0, 0.55, 0.55, 1.0]; st.set_color(Color(0, 0, 0, 0)); st.set_normal(out)
		for j: int in [0, 1, 2, 0, 2, 3, 3, 2, 4]: st.set_uv(Vector2(0, t[j])); st.add_vertex(p[j])
	if daisy:
		for i in 7:		# petals, and the yellow in the middle
			var a := TAU * i / 7.0; var b := a + TAU / 7.0; var m := Vector3(0, 0.103, 0); st.set_normal(Vector3.UP); st.set_uv(Vector2(0, 1)); st.set_color(Color(0.86, 0.85, 0.80, 1.0)); var u := Vector3(cos(a + 0.12), 0, sin(a + 0.12)); var w := Vector3(cos(b - 0.12), 0, sin(b - 0.12)); st.add_vertex(m); st.add_vertex(m + u * 0.026 + Vector3(0, 0.003, 0)); st.add_vertex(m + w * 0.026 + Vector3(0, 0.003, 0))
			st.set_color(Color(0.90, 0.58, 0.05, 1.0)); st.add_vertex(m + Vector3(0, 0.007, 0)); st.add_vertex(m + Vector3(cos(a) * 0.010, 0.004, sin(a) * 0.010)); st.add_vertex(m + Vector3(cos(b) * 0.010, 0.004, sin(b) * 0.010))
	_tufts[daisy] = st.commit(); return _tufts[daisy]


static func _turf() -> ShaderMaterial:
	if _lawn == null: _lawn = ShaderMaterial.new(); _lawn.shader = preload("res://shaders/city_lawn.gdshader"); _lawn.set_shader_parameter("ground_color", load("res://assets/terrain/ground_color.webp")); _lawn.set_shader_parameter("skin", MuseSkin.material().get_shader_parameter("skin"))
	return _lawn


## Beds full of flowers beside the ways, and low hedges in the corners.
func _flowers() -> void:
	for q: Array in [[-10.0, -13.6, 5.0, 1.5], [10.5, -14.0, 5.0, 1.4], [-18.6, 13.0, 1.6, 4.0], [18.6, -13.0, 1.6, 4.0]]:
		var c := Vector3(q[0], 0, q[1]); var w: float = q[2]; var d: float = q[3]; k.xf = Transform3D(Basis(), c); k.use(S.DIRT, S.OWN, Color(0.21, 0.15, 0.105)); k.face(Vector3(-w * 0.5, 0.035, d * 0.5), Vector3(w, 0, 0), Vector3(0, 0, -d)); k.use(S.SMOOTH, S.OWN, STONE.darkened(0.2))
		for s: float in [-1.0, 1.0]: k.box(Vector3(0, 0.05, s * d * 0.5), Vector3(w + 0.12, 0.12, 0.10), MuseKit.U); k.box(Vector3(s * w * 0.5, 0.05, 0), Vector3(0.10, 0.12, d), MuseKit.U)
		var what: String = ["farm/lavender_a", "town/paris_flowers_01c_1", "farm/lavender_b", "town/flowers_bistro_1"][absi(int(q[0] * 3.0)) % 4]; var n := roundi(w * d * 3.0)
		for i in n: var p := c + Vector3(dice.randf_range(-0.44, 0.44) * w, 0.03, dice.randf_range(-0.42, 0.42) * d); _stand(what if i % 3 else "farm/lavender_a", Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.5, 0.75) * (1.6 if what.begins_with("town/flowers") and i % 3 else 1.0)), p))
	for q: Array in [[-18.4, -15.2, 0.0], [18.4, 15.2, 0.0], [-19.4, -13.4, PI * 0.5], [19.4, 13.4, PI * 0.5]]:
		var t := Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0, q[1])); _stand("town/bux_hedge_box_long_low_1", t * Transform3D(Basis().scaled(Vector3(0.95, 0.72, 0.24)), Vector3.ZERO)); k.xf = t; k.hard(Vector3(-1.55, 0, -0.34), Vector3(1.55, 0.82, 0.34))


## Eight posts, a floor one step up, a pointed roof with a scalloped edge. One can walk in from the south and the north.
func _bandstand() -> void:
	var n := 8; var r := 3.5; var white := Color(0.86, 0.84, 0.77); var green := Color(0.10, 0.27, 0.23); k.xf = Transform3D(); k.use(S.COURSED, S.OWN, STONE); k.lathe(PackedVector2Array([Vector2(r + 0.55, 0), Vector2(r + 0.55, 0.16), Vector2(r + 0.2, 0.16), Vector2(r + 0.2, 0.34)]), Vector3.ZERO, 32); k.use(S.PLANKS, S.OWN, Color(0.52, 0.37, 0.24)); k.face(Vector3(-r * 0.93, 0.341, r * 0.38), Vector3(r * 1.86, 0, 0), Vector3(0, 0, -r * 0.76)); k.lathe(PackedVector2Array([Vector2(r + 0.2, 0.34), Vector2(0, 0.34)]), Vector3.ZERO, 32); _round_solid(r + 0.55, 0.16, Vector3.ZERO); _round_solid(r + 0.2, 0.34, Vector3.ZERO)
	for i in n:
		var a := PI / n + TAU * i / n; var b := PI / n + TAU * (i + 1) / n; var p := Vector3(sin(a), 0, cos(a)) * r; var q := Vector3(sin(b), 0, cos(b)) * r; k.xf = Transform3D(); k.use(S.PAINT, S.OWN, white); k.lathe(PackedVector2Array([Vector2(0.13, 0.34), Vector2(0.13, 0.50), Vector2(0.075, 0.56), Vector2(0.065, 2.75), Vector2(0.12, 2.82), Vector2(0.12, 2.92)]), p, 10); k.hard(p + Vector3(-0.09, 0.3, -0.09), p + Vector3(0.09, 2.95, 0.09)); k.bar(p + Vector3(0, 2.98, 0), q + Vector3(0, 2.98, 0), 0.12, 0.16)
		for e in 5: var u := (e + 0.5) / 5.0; var c := p.lerp(q, u) + Vector3(0, 2.82 - sin(PI * u) * 0.0, 0); k.bar(c + Vector3(0, 0.10, 0), c + Vector3(0, -0.10 - 0.05 * (e % 2), 0), 0.05)
		if i not in [n - 1, n / 2 - 1]:		# a balustrade, but not where one comes in
			k.use(S.PAINT, S.OWN, green); k.bar(p + Vector3(0, 1.22, 0), q + Vector3(0, 1.22, 0), 0.08, 0.06); k.bar(p + Vector3(0, 0.52, 0), q + Vector3(0, 0.52, 0), 0.05); var m := 11
			for e in range(1, m): var u := float(e) / m; k.bar(p.lerp(q, u) + Vector3(0, 0.52, 0), p.lerp(q, u) + Vector3(0, 1.22, 0), 0.028)
			var mid := (p + q) * 0.5; var t := Transform3D(Basis(Vector3.UP, (a + b) * 0.5), mid); k.hard_at(t * Transform3D(Basis(), Vector3(0, 0.80, 0)), Vector3(p.distance_to(q), 0.92, 0.10))
	k.xf = Transform3D(); k.use(S.TIN, S.OWN, Color(0.20, 0.42, 0.37)); k.lathe(PackedVector2Array([Vector2(r + 0.62, 2.96), Vector2(r + 0.60, 3.06), Vector2(2.3, 3.75), Vector2(1.0, 4.55), Vector2(0.35, 5.0), Vector2(0.28, 5.25), Vector2(0, 5.3)]), Vector3.ZERO, n, PI / n, TAU + PI / n); k.use(S.PLANKS, S.OWN, Color(0.75, 0.72, 0.64)); k.lathe(PackedVector2Array([Vector2(0.0, 3.5), Vector2(r + 0.6, 2.97)]), Vector3.ZERO, n, PI / n, TAU + PI / n); k.use(S.METAL, S.OWN, Color(0.80, 0.60, 0.24)); k.rod(Vector3(0, 5.25, 0), 0.05, 0.9, 8, 0.01); k.ball(Vector3(0, 5.42, 0), 0.14, 10); k.use(S.LAMP, S.OWN, Color(1.0, 0.82, 0.52), 0.4)
	for i in 16: var a := TAU * i / 16.0; k.ball(Vector3(sin(a) * (r + 0.45), 2.90, cos(a) * (r + 0.45)), 0.055, 6)
	k.ball(Vector3(0, 3.1, 0), 0.20, 12); k.use(S.METAL, S.OWN, IRON); k.bar(Vector3(0, 3.25, 0), Vector3(0, 3.5, 0), 0.03); _round_solid(r + 0.55, 0.5, Vector3(0, 2.96, 0)); _round_solid(2.3, 0.6, Vector3(0, 3.4, 0)); _round_solid(0.9, 0.9, Vector3(0, 4.0, 0))
	for i in 3: k.xf = Transform3D(Basis(Vector3.UP, 2.6 + i * 0.52), Vector3.ZERO); k.use(S.METAL, S.OWN, IRON); k.rod(Vector3(0, 0.34, 1.7), 0.02, 1.0, 6); k.quad(Vector3(-0.24, 1.28, 1.62), Vector3(0.24, 1.28, 1.62), Vector3(0.24, 1.58, 1.78), Vector3(-0.24, 1.58, 1.78)); k.quad(Vector3(0.24, 1.28, 1.63), Vector3(-0.24, 1.28, 1.63), Vector3(-0.24, 1.58, 1.79), Vector3(0.24, 1.58, 1.79)); k.hard(Vector3(-0.2, 0.34, 1.6), Vector3(0.2, 1.5, 1.8))


## A pond with a rim of stones, and beside it something to climb on.
func _pond() -> void:
	k.xf = Transform3D(); var r := 4.2; k.use(S.COURSED, S.OWN, STONE.darkened(0.05)); k.lathe(PackedVector2Array([Vector2(r + 0.02, 0), Vector2(r, 0.40)]), Vector3.ZERO, 40); k.use(S.SMOOTH, S.OWN, STONE); k.lathe(PackedVector2Array([Vector2(r + 0.08, 0.40), Vector2(r + 0.08, 0.50), Vector2(r - 0.44, 0.50), Vector2(r - 0.44, 0.06)]), Vector3.ZERO, 40); k.use(S.GLAZED, S.OWN, Color(0.24, 0.42, 0.38)); k.lathe(PackedVector2Array([Vector2(r - 0.44, 0.08), Vector2(0, 0.08)]), Vector3.ZERO, 32); _round_solid(r + 0.04, 0.50, Vector3.ZERO); _water(r - 0.44, 0.46, Vector2(0.03, 0.02)); _jets(6, 0.12, 0.46, 1.5, 0.46, 1.5)
	for q: Array in [[1.9, 1.7, 0.30], [2.4, 1.2, 0.24], [-2.2, 1.4, 0.28], [-1.6, -2.2, 0.32], [-2.5, -1.4, 0.22], [2.3, -1.9, 0.26]]: k.use(S.PAINT, S.OWN, Color(0.13, 0.30, 0.10)); k.lathe(PackedVector2Array([Vector2(q[2], 0.468), Vector2(0, 0.468)]), Vector3(q[0], 0, q[1]), 12, 0.3, TAU - 0.1); k.use(S.PAINT, S.OWN, Color(0.92, 0.70, 0.76)); k.lathe(PackedVector2Array([Vector2(0.02, 0.47), Vector2(0.09, 0.53), Vector2(0.03, 0.51)]), Vector3(q[0], 0, q[1]), 7)
	_playground(Vector3(12.6, 0, 9.6))


## A tower with a slide, a seesaw and two swings, on sand.
func _playground(p: Vector3) -> void:
	var red := Color(0.72, 0.13, 0.08); var blue := Color(0.10, 0.30, 0.58); var gold := Color(0.90, 0.62, 0.10); var wood := Color(0.55, 0.38, 0.23); k.xf = Transform3D(Basis(), p); k.use(S.PALE, S.OWN, Color(0.80, 0.69, 0.48)); k.face(Vector3(-6.6, 0.025, 4.6), Vector3(13.2, 0, 0), Vector3(0, 0, -8.6)); k.use(S.PLANKS, S.OWN, wood)
	for q: Array in [[-6.6, 4.6, 6.6, 4.6], [-6.6, -4.0, 6.6, -4.0], [-6.6, -4.0, -6.6, 4.6], [6.6, -4.0, 6.6, 4.6]]: k.bar(Vector3(q[0], 0.06, q[1]), Vector3(q[2], 0.06, q[3]), 0.16, 0.14)
	# the tower: four posts, a floor at 1.4 m, steps up at the back, a slide down in front, a roof
	var o := Vector3(-2.6, 0, -1.6); k.xf = Transform3D(Basis(), p + o); k.use(S.PLANKS, S.OWN, wood)
	for q: Vector2 in [Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(-0.8, 0.8), Vector2(0.8, 0.8)]: k.box(Vector3(q.x, 1.5, q.y), Vector3(0.13, 3.0, 0.13)); k.hard(Vector3(q.x - 0.07, 0, q.y - 0.07), Vector3(q.x + 0.07, 3.0, q.y + 0.07))
	k.block(Vector3(-0.86, 1.30, -0.86), Vector3(0.86, 1.40, 0.86)); k.hard(Vector3(-0.86, 1.25, -0.86), Vector3(0.86, 1.40, 0.86))
	for s: float in [-1.0, 1.0]: k.use(S.PAINT, S.OWN, blue); k.block(Vector3(s * 0.83 - 0.03, 1.40, -0.74), Vector3(s * 0.83 + 0.03, 2.15, 0.74)); k.hard(Vector3(s * 0.83 - 0.05, 1.40, -0.80), Vector3(s * 0.83 + 0.05, 2.15, 0.80))
	for i in 5: var y := 0.28 * (i + 1); var z := -0.86 - 0.30 * (5 - i); k.use(S.PLANKS, S.OWN, wood); k.block(Vector3(-0.6, y - 0.07, z), Vector3(0.6, y, z + 0.32)); k.hard(Vector3(-0.6, 0, z), Vector3(0.6, y, z + 0.32))
	k.use(S.PAINT, S.OWN, red); var top := Vector3(0, 1.42, 0.86); var end := Vector3(0, 0.22, 3.5); for s: float in [-1.0, 1.0]: k.bar(top + Vector3(s * 0.42, 0.14, 0), end + Vector3(s * 0.42, 0.14, 0), 0.06, 0.26); k.bar(end + Vector3(s * 0.42, 0.14, 0), end + Vector3(s * 0.42, 0.12, 0.6), 0.06, 0.24)
	k.use(S.METAL, S.OWN, Color(0.74, 0.75, 0.76)); k.quad(end + Vector3(-0.42, 0, 0), end + Vector3(0.42, 0, 0), top + Vector3(0.42, 0, 0), top + Vector3(-0.42, 0, 0)); k.quad(end + Vector3(0.42, -0.05, 0), end + Vector3(-0.42, -0.05, 0), top + Vector3(-0.42, -0.05, 0), top + Vector3(0.42, -0.05, 0), 0.6, 0.6); k.quad(end + Vector3(-0.42, 0, 0.6), end + Vector3(0.42, 0, 0.6), end + Vector3(0.42, 0, 0), end + Vector3(-0.42, 0, 0))
	var long := top.distance_to(end); k.hard_at(Transform3D(Basis(Vector3.RIGHT, atan2(top.y - end.y, end.z - top.z)), (top + end) * 0.5 - Vector3(0, 0.05, 0.02)), Vector3(0.9, 0.10, long)); k.hard(end + Vector3(-0.45, -0.22, -0.02), end + Vector3(0.45, 0, 0.6))
	k.use(S.PAINT, S.OWN, gold); k.quad(Vector3(-1.05, 2.95, 1.05), Vector3(1.05, 2.95, 1.05), Vector3(1.05, 3.75, 0), Vector3(-1.05, 3.75, 0)); k.quad(Vector3(1.05, 2.95, -1.05), Vector3(-1.05, 2.95, -1.05), Vector3(-1.05, 3.75, 0), Vector3(1.05, 3.75, 0)); k.quad(Vector3(1.05, 2.92, 1.05), Vector3(-1.05, 2.92, 1.05), Vector3(-1.05, 3.72, 0), Vector3(1.05, 3.72, 0), 0.6, 0.6); k.quad(Vector3(-1.05, 2.92, -1.05), Vector3(1.05, 2.92, -1.05), Vector3(1.05, 3.72, 0), Vector3(-1.05, 3.72, 0), 0.6, 0.6); k.hard(Vector3(-1.0, 2.9, -1.0), Vector3(1.0, 3.35, 1.0))
	# two swings
	k.xf = Transform3D(Basis(), p + Vector3(2.9, 0, -1.4)); k.use(S.PAINT, S.OWN, blue)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]: k.bar(Vector3(s * 1.9, 0, z * 0.95), Vector3(s * 1.75, 2.5, 0), 0.10); k.hard_at(Transform3D(Basis(Vector3.RIGHT, -z * 0.36), Vector3(s * 1.82, 1.25, z * 0.47)), Vector3(0.12, 2.6, 0.12))
	k.bar(Vector3(-1.85, 2.5, 0), Vector3(1.85, 2.5, 0), 0.11); k.hard(Vector3(-1.85, 2.44, -0.06), Vector3(1.85, 2.56, 0.06))
	for x: float in [-0.75, 0.75]: k.use(S.METAL, S.OWN, Color(0.5, 0.5, 0.5)); k.bar(Vector3(x - 0.24, 2.46, 0), Vector3(x - 0.24, 0.52, 0.10), 0.016); k.bar(Vector3(x + 0.24, 2.46, 0), Vector3(x + 0.24, 0.52, 0.10), 0.016); k.use(S.PAINT, S.OWN, red); k.block(Vector3(x - 0.28, 0.48, -0.02), Vector3(x + 0.28, 0.53, 0.22)); k.hard(Vector3(x - 0.28, 0.46, -0.02), Vector3(x + 0.28, 0.54, 0.22))
	# a seesaw
	k.xf = Transform3D(Basis(Vector3.UP, 0.2), p + Vector3(2.8, 0, 2.7)); k.use(S.METAL, S.OWN, blue); k.block(Vector3(-0.10, 0, -0.16), Vector3(0.10, 0.52, 0.16)); k.xf = k.xf * Transform3D(Basis(Vector3.BACK, 0.16), Vector3(0, 0.56, 0)); k.use(S.PAINT, S.OWN, gold); k.block(Vector3(-1.7, -0.03, -0.13), Vector3(1.7, 0.03, 0.13)); k.hard(Vector3(-1.7, -0.05, -0.14), Vector3(1.7, 0.04, 0.14)); k.use(S.METAL, S.OWN, IRON)
	for s: float in [-1.0, 1.0]: k.wire([Vector3(s * 1.2, 0.02, -0.11), Vector3(s * 1.2, 0.30, -0.11), Vector3(s * 1.2, 0.30, 0.11), Vector3(s * 1.2, 0.02, 0.11)], 0.03)
	k.xf = Transform3D()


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


# ---- along the quays -----------------------------------------------------------------------------------------------------
const FLOOR := MuseCityConfig.DECK_Y + 0.245		# the old paving of the deck


## Inside the pavement of a plot without houses: a lawn behind a hedge, with a landing pad in its middle and what goes with one, or with the Skyglass hall.
static func field(gen: Node3D, b: Dictionary, pad := Vector3.ZERO, plans := []) -> MuseSquare:
	var hall: bool = b.open == "hall"; var m := MuseSquare.new(); m.name = "FieldHall" if hall else "FieldPad%d_%d" % [b.gx + 4, b.gz + 4]; m.position = Vector3(b.at.x, FLOOR, b.at.z); m.dice.seed = hash("field " + String(b.id)); gen.add_child(m)
	if hall:
		m._gardens(); m._hall_inside(plans); m.posts = [[Vector3(-6.2, 0.155, 5.05), Vector3(0.25, 0, -1), ["look", "happy", "listen"], ["Look! That is the city, only much smaller.", "I found my house on it. It is as big as a crumb.", "Can you find the plaza?"]], [Vector3(-3.0, 0.155, -3.25), Vector3(0, 0, 1), ["listen", "happy", "look"], ["Welcome to Skyglass! The lift to the roof is outside, on the left.", "Mind the step. And do wave from the roof!"]]]
	else: m._airfield(Vector2(pad.x - b.at.x, pad.z - b.at.z), 1.0 if b.gz < 0 else -1.0)
	m._finish(170.0); return m


## A hedge all round, but not where one comes in: `open` says where, side by side: the middle of the way, and half its width.
func _hedge(open: Array) -> void:
	for s in 4:
		var across := s % 2 == 0; var long := (MuseCityPlan.LINE.x if across else MuseCityPlan.LINE.y) - 0.22; var from := -long; var ways: Array = (open[s] as Array).duplicate(); ways.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x); ways.append(Vector2(long, 0.0)); k.xf = Transform3D(MuseCityPlan.turned(s), Vector3(0, 0, 0)) * Transform3D(Basis(), Vector3(0, 0, (MuseCityPlan.LINE.y if across else MuseCityPlan.LINE.x) - 0.52)); var here := k.xf
		for w: Vector2 in ways:
			var to := w.x - w.y; var n := maxi(1, roundi((to - from) / 2.5))
			if to - from > 1.0:
				for i in n: var one := (to - from) / n; _stand("town/bux_hedge_box_long_low_1", here * Transform3D(Basis().scaled(Vector3(one / 2.5, 0.74, 0.26)), Vector3(from + one * (i + 0.5), 0.0, 0.0)))
				k.hard(Vector3(from, 0, -0.34), Vector3(to, 0.84, 0.34))
			from = w.x + w.y


## o: where the pad lies. way: on which side the street runs. The pad itself, and all that keeps clear of it, stay as they are.
func _airfield(o: Vector2, way: float) -> void:
	_meadow(MuseCityPlan.LINE, 0.02, func(p: Vector2) -> float: var q := p - o; var on := 1.55 - minf(absf(q.x) if q.y * way > 0.0 else 9.0, absf(q.y) if q.x > 0.0 else 9.0); return clampf(maxf(on * 1.6 + 0.5, (10.1 - q.length()) * 1.6 + 0.5), 0.0, 1.0))
	var turned_ := func(x: float, s: int) -> float: return (MuseCityPlan.turned(s).inverse() * Vector3(o.x, 0, o.y)).x if x == 0.0 else x
	var front := MuseCityPlan.SOUTH if way > 0.0 else MuseCityPlan.NORTH; var open := [[], [], [], []]; open[front] = [Vector2(turned_.call(0.0, front), 1.7)]; open[MuseCityPlan.EAST] = [Vector2(turned_.call(0.0, MuseCityPlan.EAST), 1.7)]; _hedge(open)
	var c := Vector3(o.x, 0, o.y); k.xf = Transform3D()
	for q: Array in [[S.SETTS_BIG, 9.5, 7.1, 0.034, Color(0.60, 0.57, 0.52)], [S.ASHLAR, 10.0, 9.5, 0.038, Color(0.74, 0.72, 0.67)]]: k.use(q[0], S.OWN, q[4]); k.lathe(PackedVector2Array([Vector2(q[1], q[3]), Vector2(q[2], q[3])]), c, 48)
	for i in 12: var a := TAU * (i + 0.5) / 12.0; _light(c + Vector3(sin(a) * 9.75, 0, cos(a) * 9.75))
	for a: float in [0.80, 2.34, 3.94, 5.48]: _put(c + Vector3(sin(a) * 11.6, 0.02, cos(a) * 11.6), a); _bench()
	# the wind sock, red and white
	var p := Vector3(-15.6, 0, -11.6 * way); k.xf = Transform3D(Basis(), p); k.use(S.METAL, S.OWN, Color(0.62, 0.63, 0.64)); k.lathe(PackedVector2Array([Vector2(0.16, 0), Vector2(0.16, 0.10), Vector2(0.055, 0.14), Vector2(0.035, 5.3), Vector2(0, 5.36)]), Vector3.ZERO, 10); k.hard(Vector3(-0.12, 0, -0.12), Vector3(0.12, 5.3, 0.12)); k.xf = Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, -PI * 0.5 - 0.22), p + Vector3(0, 5.0, 0)); k.use(S.CLOTH, S.OWN, Color(0.8, 0.8, 0.8))
	for i in 5: k.use(S.CLOTH, S.OWN, Color(0.86, 0.22, 0.05) if i % 2 == 0 else Color(0.92, 0.91, 0.87)); var r0 := 0.27 - i * 0.030; k.lathe(PackedVector2Array([Vector2(r0, 0.10 + i * 0.36), Vector2(r0 - 0.030, 0.46 + i * 0.36)]), Vector3.ZERO, 14, 0.0, TAU, true); k.lathe(PackedVector2Array([Vector2(r0 - 0.034, 0.46 + i * 0.36), Vector2(r0 - 0.004, 0.10 + i * 0.36)]), Vector3.ZERO, 14, 0.0, TAU, true)
	# what a helicopter drinks: a red tank on its feet, with a pump and a hose
	k.xf = Transform3D(Basis(), Vector3(13.6, 0, -11.8 * way)); k.use(S.METAL, S.OWN, IRON); for x: float in [-0.85, 0.85]: k.block(Vector3(x - 0.09, 0, -0.55), Vector3(x + 0.09, 0.34, 0.55)); k.block(Vector3(-1.5, 0, -0.62), Vector3(1.5, 0.05, 0.62))
	var lying := k.xf * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-1.45, 0.92, 0)); var here := k.xf; k.xf = lying; k.use(S.PAINT, S.OWN, Color(0.66, 0.07, 0.05)); k.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.40, 0.06), Vector2(0.60, 0.26), Vector2(0.62, 0.45), Vector2(0.62, 1.10)]), Vector3.ZERO, 24, 0.0, TAU, true); k.lathe(PackedVector2Array([Vector2(0.62, 1.42), Vector2(0.62, 2.40), Vector2(0.60, 2.62), Vector2(0.40, 2.84), Vector2(0, 2.90)]), Vector3.ZERO, 24, 0.0, TAU, true); k.use(S.PAINT, S.OWN, Color(0.90, 0.88, 0.82)); k.lathe(PackedVector2Array([Vector2(0.625, 1.10), Vector2(0.625, 1.42)]), Vector3.ZERO, 24, 0.0, TAU, true)
	k.xf = here; k.use(S.METAL, S.OWN, Color(0.55, 0.55, 0.54)); k.rod(Vector3(0, 1.52, 0), 0.16, 0.10, 14); k.use(S.PAINT, S.OWN, Color(0.93, 0.72, 0.10)); k.block(Vector3(1.75, 0, -0.26), Vector3(2.25, 1.15, 0.26)); k.use(S.GLAZED, S.OWN, Color(0.05, 0.06, 0.07)); k.block(Vector3(1.83, 0.72, 0.26), Vector3(2.17, 1.0, 0.275)); k.use(S.METAL, S.OWN, Color(0.03, 0.03, 0.03)); k.wire([Vector3(1.90, 0.62, 0.27), Vector3(1.86, 0.30, 0.42), Vector3(2.02, 0.10, 0.52), Vector3(2.20, 0.30, 0.42), Vector3(2.12, 0.64, 0.28)], 0.045); k.hard(Vector3(-1.5, 0, -0.62), Vector3(1.5, 1.55, 0.62)); k.hard(Vector3(1.75, 0, -0.26), Vector3(2.25, 1.15, 0.30))
	# and what its passengers left standing beside the way in
	k.xf = Transform3D(Basis(Vector3.UP, 0.5), c + Vector3(3.4, 0, 12.0 * way)); k.use(S.METAL, S.OWN, Color(0.50, 0.51, 0.52)); k.block(Vector3(-0.75, 0.20, -0.42), Vector3(0.75, 0.25, 0.42)); k.wire([Vector3(-0.75, 0.22, -0.38), Vector3(-0.98, 1.0, -0.38), Vector3(-0.98, 1.0, 0.38), Vector3(-0.75, 0.22, 0.38)], 0.035); k.use(S.METAL, S.OWN, Color(0.03, 0.03, 0.03))
	for q: Vector2 in [Vector2(-0.6, -0.36), Vector2(0.6, -0.36), Vector2(-0.6, 0.36), Vector2(0.6, 0.36)]: k.ball(Vector3(q.x, 0.10, q.y), 0.10, 10)
	for q: Array in [[-0.42, 0.25, 0.0, 0.52, 0.42, 0.70, Color(0.36, 0.17, 0.08)], [0.28, 0.25, 0.02, 0.60, 0.34, 0.66, Color(0.09, 0.24, 0.30)], [0.20, 0.59, 0.0, 0.50, 0.30, 0.56, Color(0.62, 0.40, 0.12)], [-0.42, 0.67, 0.03, 0.40, 0.26, 0.50, Color(0.50, 0.08, 0.10)]]: k.use(S.OAK, S.OWN, q[6]); k.block(Vector3(q[0] - q[3] * 0.5, q[1], q[2] - q[5] * 0.5), Vector3(q[0] + q[3] * 0.5, float(q[1]) + float(q[4]), q[2] + q[5] * 0.5)); k.use(S.METAL, S.OWN, Color(0.70, 0.55, 0.25)); k.block(Vector3(q[0] - 0.05, float(q[1]) + float(q[4]), q[2] - 0.10), Vector3(q[0] + 0.05, float(q[1]) + float(q[4]) + 0.03, q[2] + 0.10))
	k.hard(Vector3(-0.98, 0, -0.42), Vector3(0.75, 0.92, 0.42))
	for q: Array in [["trees/oak_b", -15.8, 11.4, 0.62], ["trees/ash_b", 16.0, 11.6, 0.72], ["trees/oak_c", -8.6, -12.9, 0.60]]: _tree(q[0], Vector3(q[1], 0, float(q[2]) * way), q[3])


## A paved court before the doors and the lift, grass on both sides, and behind the hall a terrace over the water.
func _gardens() -> void:
	_meadow(MuseCityPlan.LINE, 0.02, func(p: Vector2) -> float: return clampf(maxf(maxf((10.6 - absf(p.x)) if p.y > 6.0 else -1.0, 9.8 - absf(p.x) if absf(p.y - 1.0) < 7.2 else -1.0), maxf(-9.2 - p.y, 1.2 - absf(absf(p.x) - 11.6) if p.y < 8.0 else -1.0)) * 1.6 + 0.5, 0.0, 1.0))
	_hedge([[Vector2(0, 11.2)], [], [Vector2(-6.0, 1.6), Vector2(6.0, 1.6)], []]); k.xf = Transform3D(); k.use(S.SETTS_ZIGZAG, S.OWN, Color(0.62, 0.56, 0.48)); k.face(Vector3(-10.2, 0.034, 15.0), Vector3(20.4, 0, 0), Vector3(0, 0, -7.5)); k.use(S.ASHLAR, S.OWN, Color(0.74, 0.72, 0.67))
	for s: float in [-1.0, 1.0]: k.face(Vector3(s * 10.4 - 0.2, 0.038, 15.0), Vector3(0.4, 0, 0), Vector3(0, 0, -7.5))
	for s: float in [-1.0, 1.0]: _round_bed(Vector3(s * 15.2, 0, 9.6)); _round_bed(Vector3(s * 15.2, 0, -4.4))
	for x: float in [-13.0, -2.2, 2.2, 13.0]: _put(Vector3(x, 0.02, -12.4), PI if absf(x) > 5.0 else PI); _bench()
	for x: float in [-7.8, 7.8]: k.xf = Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, -13.2)); MuseSquare.telescope(k)
	for x: float in [-8.9, 9.6]: k.xf = Transform3D(Basis(), Vector3(x, 0.02, 13.6)); MuseStreet.planter(k, dice)
	_dress_hall()


func _round_bed(p: Vector3) -> void: _bed(p, 1.5, "trees/ash_b" if p.z > 0.0 else "trees/oak_c")
func _tree(what: String, p: Vector3, s: float) -> void: _stand(what, Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * s), p + Vector3(0, -0.03, 0))); k.xf = Transform3D(); _round_solid(0.30 * s, 5.0, p)


## The hall was a white box. Its walls, its roof, its doors and its lift stay as they are; before the walls it gets a plinth, pilasters, a cornice and pictures as large as windows.
func _dress_hall() -> void:
	var o := Vector3(0, -0.145, 1.0); var stone := Color(0.80, 0.755, 0.665); var dark := Color(0.105, 0.17, 0.165); var w := 9.2; var d := 6.7; var top := 5.80; k.xf = Transform3D()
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
func _hall_inside(plans: Array) -> void:
	var o := Vector3(0, -0.145, 1.0); k.xf = Transform3D(Basis(), o); var bronze := Color(0.17, 0.125, 0.08); var pale := Color(0.80, 0.77, 0.71); k.use(S.METAL, S.OWN, bronze)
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


## The city as it is, two hundred times smaller, on a table: every tower, every block, the plaza and the two parks.
func _miniature(plans: Array, at: Vector3) -> void:
	var f := 1.0 / 190.0; var c := MuseCityConfig.CENTER; var w := MuseCityConfig.SIZE.x * f * 0.5; var d := MuseCityConfig.SIZE.y * f * 0.5; k.xf = Transform3D(Basis(), at); k.use(S.OAK, S.OWN, Color(0.36, 0.20, 0.10)); for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: k.block(Vector3(x * (w - 0.02) - 0.07, 0, z * (d - 0.02) - 0.07), Vector3(x * (w - 0.02) + 0.07, 0.66, z * (d - 0.02) + 0.07), MuseKit.U)
	k.block(Vector3(-w - 0.10, 0.62, -d - 0.10), Vector3(w + 0.10, 0.74, d + 0.10)); k.use(S.GLAZED, S.OWN, Color(0.10, 0.27, 0.36)); k.face(Vector3(-w - 0.06, 0.742, d + 0.06), Vector3(w * 2.0 + 0.12, 0, 0), Vector3(0, 0, -d * 2.0 - 0.12)); k.use(S.SMOOTH, S.OWN, Color(0.22, 0.225, 0.235)); k.block(Vector3(-w, 0.742, -d), Vector3(w, 0.765, d), MuseKit.U)
	var tones: Dictionary = { "downtown": Color(0.80, 0.70, 0.52), "skyglass": Color(0.55, 0.66, 0.72), "midtown": Color(0.62, 0.40, 0.30), "university": Color(0.78, 0.66, 0.44), "arts": Color(0.56, 0.32, 0.26), "market": Color(0.80, 0.56, 0.30), "garden": Color(0.74, 0.62, 0.50), "harbour": Color(0.46, 0.42, 0.40) }; var h := MuseCityPlan.HALF * f; var l := MuseCityPlan.LINE * f
	for b: Dictionary in plans:
		var p := Vector3((b.at.x - c.x) * f, 0.765, (b.at.z - c.z) * f); k.use(S.SMOOTH, S.OWN, Color(0.66, 0.64, 0.60)); k.block(p + Vector3(-h.x, 0, -h.y), p + Vector3(h.x, 0.006, h.y), MuseKit.U)
		if b.has("open") or b.h <= 0.0: k.use(S.CLOTH, S.OWN, Color(0.28, 0.46, 0.18)); k.block(p + Vector3(-l.x, 0.006, -l.y), p + Vector3(l.x, 0.012, l.y), MuseKit.U); continue
		var tone: Color = tones[b.district]; k.use(S.SMOOTH, S.OWN, tone.darkened(0.12)); k.block(p + Vector3(-l.x, 0.006, -l.y), p + Vector3(l.x, 0.07 + 0.012 * (int(b.idx) % 3), l.y), MuseKit.U); k.use(S.SMOOTH, S.OWN, tone.lightened(0.10)); var x: float = b.wide * 0.5 * f; var z: float = b.deep * 0.5 * f; var top: float = maxf(b.h * f, 0.10); k.block(p + Vector3(-x, 0.05, -z), p + Vector3(x, top * 0.82, z), MuseKit.U); k.block(p + Vector3(-x * 0.7, top * 0.82, -z * 0.7), p + Vector3(x * 0.7, top, z * 0.7), MuseKit.U)
	k.use(S.METAL, S.OWN, Color(0.72, 0.56, 0.25)); for x: float in [-1.0, 1.0]: k.bar(Vector3(x * (w + 0.12), 0.95, -d - 0.12), Vector3(x * (w + 0.12), 0.95, d + 0.12), 0.03); k.bar(Vector3(-w - 0.12, 0.95, x * (d + 0.12)), Vector3(w + 0.12, 0.95, x * (d + 0.12)), 0.03); for z: float in [-1.0, 1.0]: k.rod(Vector3(x * (w + 0.12), 0.0, z * (d + 0.12)), 0.018, 0.96, 8)
	k.hard(Vector3(-w - 0.14, 0, -d - 0.14), Vector3(w + 0.14, 0.97, d + 0.14))


static func telescope(k: MuseKit) -> void:
	k.use(S.PAINT, S.OWN, Color(0.10, 0.24, 0.30)); k.lathe(PackedVector2Array([Vector2(0.24, 0), Vector2(0.24, 0.06), Vector2(0.09, 0.14), Vector2(0.075, 1.02), Vector2(0.13, 1.08), Vector2(0.0, 1.10)]), Vector3.ZERO, 14); k.block(Vector3(-0.22, 1.14, -0.26), Vector3(0.22, 1.40, 0.22)); k.use(S.METAL, S.OWN, Color(0.74, 0.60, 0.28))
	for x: float in [-0.10, 0.10]: k.bar(Vector3(x, 1.27, -0.44), Vector3(x, 1.27, -0.25), 0.15); k.bar(Vector3(x, 1.27, 0.21), Vector3(x, 1.27, 0.32), 0.09)
	k.block(Vector3(0.20, 1.16, -0.05), Vector3(0.27, 1.34, 0.10)); k.hard(Vector3(-0.22, 0, -0.30), Vector3(0.22, 1.42, 0.26))


## Knee-high, with a cap that shines at night.
func _light(p: Vector3) -> void:
	k.use(S.METAL, S.OWN, IRON); k.lathe(PackedVector2Array([Vector2(0.085, 0), Vector2(0.065, 0.05), Vector2(0.055, 0.46)]), p, 10); k.use(S.LAMP, S.OWN, Color(1.0, 0.82, 0.54), 0.05); k.lathe(PackedVector2Array([Vector2(0.055, 0.46), Vector2(0.055, 0.56)]), p, 10); k.use(S.METAL, S.OWN, IRON); k.lathe(PackedVector2Array([Vector2(0.09, 0.56), Vector2(0.075, 0.60), Vector2(0, 0.63)]), p, 10); k.hard(p + Vector3(-0.07, 0, -0.07), p + Vector3(0.07, 0.62, 0.07))


## The walk along the water, all round the city: a stone edge, small paving, benches that look out to sea, posts for ropes. Nothing stands before the steps, at the ends of the streets, and where bridges arrive.
static func shore(gen: Node3D) -> void:
	var c := MuseCityConfig.CENTER; var flights := preload("res://expansions/muse_city/scripts/quay.gd").flights()
	for i in flights.size():
		var side := i / 8; var n := i % 8; if n == 7 and side in [0, 2]: continue		# there run the two roads of the bridge
		var m := MuseSquare.new(); m.name = "Shore%d_%d" % [side, n]; m.transform = flights[i]; m.dice.seed = 900 + i; gen.add_child(m); m._strip(side, n, flights[i].origin.x - c.x); m._finish(150.0)


## side: south, north, east, west, as the steps are counted. z leads out over the water, x along the edge.
func _strip(side: int, n: int, at: float) -> void:
	var long := side < 2; var half := 30.0 if long else 25.0; var deep := 6.0 if long else 7.0; var mouth := 7.0 if long else 6.0; var dir := 1.0 if (transform.basis.x.x if long else transform.basis.x.z) > 0.0 else -1.0		# which way x runs in the world
	var x0 := -half; var x1 := half; if not long and n in [0, 7]: var end := half - 6.0; if (n == 7) == (dir > 0.0): x1 = end
	else: x0 = -end
	for q: Vector2 in _spans(x0, x1, at, dir, side):
		k.xf = Transform3D(); k.use(S.SETTS_ZIGZAG, S.OWN, Color(0.55, 0.52, 0.47)); k.face(Vector3(q.x, 0.02, -0.95), Vector3(q.y - q.x, 0, 0), Vector3(0, 0, 0.95 - deep)); k.use(S.SETTS, S.OWN, Color(0.36, 0.355, 0.35)); k.face(Vector3(q.x, 0.022, -0.45), Vector3(q.y - q.x, 0, 0), Vector3(0, 0, -0.50))
		k.use(S.ASHLAR, S.OWN, Color(0.70, 0.69, 0.665)); k.face(Vector3(q.x, 0.035, 0.03), Vector3(q.y - q.x, 0, 0), Vector3(0, 0, -0.48)); k.face(Vector3(q.x, -0.42, 0.03), Vector3(q.y - q.x, 0, 0), Vector3(0, 0.455, 0), 0.7, 1.0)
		for s: float in [-1.0, 1.0]:		# where a street ends, up to its asphalt
			if (s < 0.0 and q.x > -half + 0.1) or (s > 0.0 and q.y < half - 0.1): continue
			if (n == 0 and s * dir < 0.0) or (n == 7 and s * dir > 0.0): continue
			var a := minf(s * half, s * (half - mouth)); k.use(S.SETTS_ZIGZAG, S.OWN, Color(0.55, 0.52, 0.47)); k.face(Vector3(a, 0.02, -deep), Vector3(mouth, 0, 0), Vector3(0, 0, deep - 8.0))
	for s: float in [-1.0, 1.0]:
		var free := half - 11.5; if x0 > -half and s < 0.0 or x1 < half and s > 0.0: free -= 3.0
		k.xf = Transform3D(Basis(Vector3.UP, PI), Vector3(s * (free - 4.6), 0.02, -1.75)); MuseStreet.bench(k); _stand("town/paris_trashcan_01a_1", Transform3D(Basis(), Vector3(s * (free - 6.4), 0.02, -1.75))); k.xf = Transform3D(); k.hard(Vector3(s * (free - 6.4) - 0.34, 0, -2.09), Vector3(s * (free - 6.4) + 0.34, 1.2, -1.41))
		if dice.randf() < 0.55: k.xf = Transform3D(Basis(), Vector3(s * (free - 1.2), 0.02, -1.05)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO); MuseSquare.telescope(k)
		k.xf = Transform3D(Basis(), Vector3(s * (free - 4.6), 0.02, -4.1)); MuseStreet.planter(k, dice); k.xf = Transform3D()
		for x: float in [3.6, free * 0.5 + 1.4, free]: _light(Vector3(s * x, 0.02, -0.72))
		for x: float in [4.9, free + 0.9]:		# iron posts, as thick as a leg, for the ropes of the boats
			k.use(S.METAL, S.OWN, Color(0.05, 0.055, 0.06)); k.lathe(PackedVector2Array([Vector2(0.26, 0), Vector2(0.26, 0.05), Vector2(0.13, 0.09), Vector2(0.12, 0.34), Vector2(0.21, 0.42), Vector2(0.20, 0.50), Vector2(0.10, 0.56), Vector2(0, 0.57)]), Vector3(s * x, 0.02, -0.70), 16); k.hard(Vector3(s * x - 0.17, 0, -0.87), Vector3(s * x + 0.17, 0.57, -0.53))


## The paving stops short of the place where the lorry bridge of the landfill comes ashore: at the south end of the street 120 m east of the middle.
func _spans(x0: float, x1: float, at: float, dir: float, side: int) -> Array[Vector2]:
	if side != 0: return [Vector2(x0, x1)]
	var a := (120.0 - 9.5 - at) * dir; var b := (120.0 + 9.5 - at) * dir; var lo := minf(a, b); var hi := maxf(a, b)
	if hi <= x0 or lo >= x1: return [Vector2(x0, x1)]
	var out: Array[Vector2] = []; if lo > x0: out.append(Vector2(x0, lo))
	if hi < x1: out.append(Vector2(hi, x1))
	return out


# ---- all of them ---------------------------------------------------------------------------------------------------------
func _stand(what: String, t: Transform3D) -> void:
	if not sets.has(what): sets[what] = [] as Array[Transform3D]
	sets[what].append(t); if what.begins_with("trees/"): trees.append(t.origin)


func _lamp(p: Vector3) -> void:
	var out := Vector3(signf(p.x), 0, 0) if absf(p.x) > 20.0 else Vector3(0, 0, signf(p.z)); var t := Transform3D(Basis.looking_at(Vector3(out.z, 0, -out.x)), p); _stand("town/paris_streetlight_01b_1", t); _stand("town/streetlight_flowers_group_1", t); k.xf = Transform3D(); k.hard(p + Vector3(-0.12, 0, -0.12), p + Vector3(0.12, 4.5, 0.12))


func _finish(reach: float) -> void:
	k.xf = Transform3D(); var m := MeshInstance3D.new(); m.name = "Laid"; m.mesh = k.mesh(); m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(m); solid.name = "Solid"; solid.collision_layer = 1; solid.collision_mask = 0; MuseKit.boxes(solid, k.solid); add_child(solid)
	for what: String in sets:
		var q := what.split("/"); var mesh := Packs.mesh(q[0], q[1]); if mesh == null: push_error("not in the packs: " + what); continue
		var at: Array[Transform3D] = sets[what]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = at.size()
		for i in at.size(): mm.set_instance_transform(i, at[i])
		var g := MultiMeshInstance3D.new(); g.name = q[1]; g.multimesh = mm; g.gi_mode = GeometryInstance3D.GI_MODE_STATIC; g.visibility_range_end = 230.0 if q[0] == "trees" else 62.0 if q[0] == "nature" else 75.0 if q[0] == "farm" else MuseBlock.REACH.get(q[1], reach * 0.5); g.visibility_range_end_margin = 10.0; add_child(g)
		if q[0] == "nature": g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k = null; sets = {}
