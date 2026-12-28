class_name MuseKit extends RefCounted
## Lays faces side by side until they are a house front, a kerb or a fire hydrant. Metres; x to the right, y up, z towards whoever is looking.
## What is laid is one surface of MuseSkin's material, and beside it the panes of the shop windows. `solid` is what one bumps into: [where, size].
const L := 1						# faces of a box that nobody will ever see: left, right, underside, top, back, front
const R := 2
const U := 4
const T := 8
const K := 16
const F := 32
var v := PackedVector3Array()
var n := PackedVector3Array()
var t := PackedFloat32Array()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var col := PackedColorArray()
var idx := PackedInt32Array()
var gv := PackedVector3Array()
var gn := PackedVector3Array()
var gi := PackedInt32Array()
var solid: Array[Array] = []
var slots: Array[Dictionary] = []	# where goods can be laid out: the middle of the floor of a shop window, how wide, deep and high it is
var xf := Transform3D()			# where what comes next is put
var far := false					# the plain copy for the distance: flat windows, no bars, no brackets
var hulls: Array[PackedVector3Array] = []	# and what is solid without being a box: the corners of it
var soft: Array[Array] = []		# cloth over the pavement throws one back up, as in the old town
var hoods: Array[Array] = []		# the front and the two sides of a round hood hang lower than that. They are only drawn and one walks through, but a camera that did saw nothing but cloth for a moment: it alone stops there
var own_paint: PackedColorArray = []	# for a whole block in one piece: the four colours of the house that is being laid, instead of those its copy is given
var shop := -1						# and whose shop is in it
var number := 0
var ao := 1.0
var lit := 0.0						# for what stands in the light of a shop: how bright that makes it at night
var _two := Vector2()
var _tone := Color.WHITE
var _k := 1.0
var _turn := false


## What the next faces are made of, and in which colour: that of the stuff itself, one of its own, or one of the four that a house is given (then `tone` only shades it). `turn` lays the grain the other way.
func use(layer: int, whose := MuseSkin.OWN, tone := Color.WHITE, glow := 0.0, turn := false) -> MuseKit:
	_two = Vector2(layer + 64 * whose, maxf(glow, lit) if layer < MuseSkin.ROOM else glow); _tone = tone; _k = 1.0 / float(MuseSkin.LAYERS[layer][2]) if layer < MuseSkin.LAYERS.size() else 1.0; _turn = turn
	if whose == MuseSkin.OWN and tone == Color.WHITE and layer < MuseSkin.LAYERS.size(): _tone = MuseSkin.plain(layer)
	elif whose != MuseSkin.OWN and own_paint.size() == 4: _tone = own_paint[whose - 1] * tone; _two.x = layer
	return self


func at(p: Vector3, turn := 0.0) -> MuseKit: xf = Transform3D(Basis(Vector3.UP, turn), p); return self


## One face: its lower left corner, and how it goes on to the right and up. lo, hi: how much of the sky reaches its lower and its upper edge.
func face(o: Vector3, r: Vector3, u: Vector3, lo := 1.0, hi := 1.0) -> void:
	var rl := r.length(); var ul := u.length()
	if rl < 0.0005 or ul < 0.0005: return
	var rd := r / rl; var ud := u / ul; var x0 := o.dot(rd) * _k; var y0 := -o.dot(ud) * _k; var x1 := x0 + rl * _k; var y1 := y0 - ul * _k
	_put(xf * o, xf * (o + r), xf * (o + r + u), xf * (o + u), xf.basis * rd, xf.basis * ud, x0, y0, x1, y1, lo, hi)


func _put(a: Vector3, b: Vector3, c: Vector3, d: Vector3, rd: Vector3, ud: Vector3, x0: float, y0: float, x1: float, y1: float, lo: float, hi: float) -> void:
	var i := v.size(); var nn := rd.cross(ud).normalized(); v.append(a); v.append(b); v.append(c); v.append(d); n.append(nn); n.append(nn); n.append(nn); n.append(nn); var g := rd
	if _turn: g = ud; uv.append(Vector2(-y0, x0)); uv.append(Vector2(-y0, x1)); uv.append(Vector2(-y1, x1)); uv.append(Vector2(-y1, x0))
	else: uv.append(Vector2(x0, y0)); uv.append(Vector2(x1, y0)); uv.append(Vector2(x1, y1)); uv.append(Vector2(x0, y1))
	for q in 4: t.append(g.x); t.append(g.y); t.append(g.z); t.append(1.0); uv2.append(_two)
	var c0 := _tone; c0.a = lo * ao; var c1 := _tone; c1.a = hi * ao; col.append(c0); col.append(c0); col.append(c1); col.append(c1)
	idx.append(i); idx.append(i + 3); idx.append(i + 2); idx.append(i); idx.append(i + 2); idx.append(i + 1)


## Any four corners in a plane, from the lower left on against the clock.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, lo := 1.0, hi := 1.0) -> void:
	var r := b - a; var nn := r.cross(d - a)
	if nn.length_squared() < 1e-9: r = c - d; nn = r.cross(d - a)
	if nn.length_squared() < 1e-9: return
	nn = nn.normalized(); r = r.normalized(); var u := nn.cross(r); var i := v.size(); var bn := (xf.basis * nn).normalized(); var g := (xf.basis * (u if _turn else r)).normalized()
	for p: Vector3 in [a, b, c, d]: v.append(xf * p); n.append(bn); uv.append(Vector2(p.dot(u), p.dot(r)) * _k if _turn else Vector2(p.dot(r), -p.dot(u)) * _k); t.append(g.x); t.append(g.y); t.append(g.z); t.append(1.0); uv2.append(_two)
	var c0 := _tone; c0.a = lo * ao; var c1 := _tone; c1.a = hi * ao; col.append(c0); col.append(c0); col.append(c1); col.append(c1); idx.append(i); idx.append(i + 3); idx.append(i + 2); idx.append(i); idx.append(i + 2); idx.append(i + 1)


func box(c: Vector3, s: Vector3, skip := 0, lo := 1.0, hi := 1.0) -> void:
	var h := s * 0.5; var x := Vector3(s.x, 0, 0); var y := Vector3(0, s.y, 0); var z := Vector3(0, 0, s.z)
	if not skip & L: face(c + Vector3(-h.x, -h.y, -h.z), z, y, lo, hi)
	if not skip & R: face(c + Vector3(h.x, -h.y, h.z), -z, y, lo, hi)
	if not skip & U: face(c + Vector3(-h.x, -h.y, -h.z), x, z, lo * 0.6, lo * 0.6)
	if not skip & T: face(c + Vector3(-h.x, h.y, h.z), x, -z, hi, hi)
	if not skip & K: face(c + Vector3(h.x, -h.y, -h.z), -x, y, lo, hi)
	if not skip & F: face(c + Vector3(-h.x, -h.y, h.z), x, y, lo, hi)


## A box by two corners.
func block(a: Vector3, b: Vector3, skip := 0, lo := 1.0, hi := 1.0) -> void: box((a + b) * 0.5, b - a, skip, lo, hi)


func hard(a: Vector3, b: Vector3) -> void: solid.append([xf * Transform3D(Basis(), (a + b) * 0.5), (b - a).abs()])
func hard_at(tf: Transform3D, s: Vector3) -> void: solid.append([xf * tf, s])
func springy(tf: Transform3D, s: Vector3) -> void: soft.append([xf * tf, s])
## An outline from one height to another, solid. It has to bulge everywhere.
func hull(p: PackedVector2Array, y0: float, y1: float) -> void:
	if p.size() < 3 or y1 - y0 < 0.02: return
	var out := PackedVector3Array(); for q in p: out.append(xf * Vector3(q.x, y0, q.y)); out.append(xf * Vector3(q.x, y1, q.y))
	hulls.append(out)


## A level face of any such outline (x, z), against the clock on the map: a roof, or a ceiling.
func plate(p: PackedVector2Array, y: float, up := true, shade := 1.0) -> void:
	if p.size() < 3: return
	var i := v.size(); var nn := xf.basis.y.normalized() * (1.0 if up else -1.0); var g := xf.basis.x.normalized(); var c := _tone; c.a = shade * ao
	for q in p: v.append(xf * Vector3(q.x, y, q.y)); n.append(nn); uv.append((Vector2(q.y, q.x) if _turn else q) * _k); t.append(g.x); t.append(g.y); t.append(g.z); t.append(1.0); uv2.append(_two); col.append(c)
	for j in range(1, p.size() - 1): idx.append(i); idx.append(i + j + 1 if up else i + j); idx.append(i + j if up else i + j + 1)


## A moulding along a front. p: how far it stands out and how high, from below to above. m0, m1: 1 where it goes on round a corner, 0 where it ends.
func mould(p: PackedVector2Array, x0: float, x1: float, y: float, z: float, m0 := 0.0, m1 := 0.0, caps := true) -> void:
	for i in p.size() - 1:
		var a := p[i]; var b := p[i + 1]; var under := 0.55 if b.x - a.x > absf(b.y - a.y) else 1.0
		quad(Vector3(x0 - a.x * m0, y + a.y, z + a.x), Vector3(x1 + a.x * m1, y + a.y, z + a.x), Vector3(x1 + b.x * m1, y + b.y, z + b.x), Vector3(x0 - b.x * m0, y + b.y, z + b.x), under, under)
		if not caps or far: continue
		if m0 == 0.0: quad(Vector3(x0, y + a.y, z), Vector3(x0, y + a.y, z + a.x), Vector3(x0, y + b.y, z + b.x), Vector3(x0, y + b.y, z))
		if m1 == 0.0: quad(Vector3(x1, y + a.y, z + a.x), Vector3(x1, y + a.y, z), Vector3(x1, y + b.y, z), Vector3(x1, y + b.y, z + b.x))


## Turned on a lathe: p is how thick and how high, from below to above.
func lathe(p: PackedVector2Array, c: Vector3, sides := 12, from := 0.0, to := TAU, soft := false) -> void:
	var g := xf.basis; var nor: Array[Vector2] = []
	for i in p.size() - 1: var e := p[i + 1] - p[i]; nor.append(Vector2(e.y, -e.x).normalized())
	var run := 0.0
	for i in p.size() - 1:
		var a := p[i]; var b := p[i + 1]; var long := a.distance_to(b); if long < 0.0002: continue
		var na: Vector2 = (nor[i] + nor[i - 1]).normalized() if soft and i > 0 else nor[i]; var nb: Vector2 = (nor[i] + nor[i + 1]).normalized() if soft and i < p.size() - 2 else nor[i]; var r := maxf(a.x, b.x); var base := v.size(); var shade := 0.6 if nor[i].y < -0.7 else 1.0
		for s in sides + 1:
			var w := from + (to - from) * s / sides; var d := Vector3(sin(w), 0, cos(w)); var tg := g * Vector3(cos(w), 0, -sin(w)); var u := (w * r) * _k
			v.append(xf * (c + d * a.x + Vector3.UP * a.y)); v.append(xf * (c + d * b.x + Vector3.UP * b.y)); n.append((g * (d * na.x + Vector3.UP * na.y)).normalized()); n.append((g * (d * nb.x + Vector3.UP * nb.y)).normalized())
			uv.append(Vector2(u, -run * _k)); uv.append(Vector2(u, -(run + long) * _k)); var q := _tone; q.a = shade * ao
			for z in 2: t.append(tg.x); t.append(tg.y); t.append(tg.z); t.append(1.0); uv2.append(_two); col.append(q)
			if s < sides: var k := base + s * 2; idx.append(k); idx.append(k + 1); idx.append(k + 3); idx.append(k); idx.append(k + 3); idx.append(k + 2)
		run += long


func ball(c: Vector3, r: float, sides := 12, squash := 1.0) -> void:
	var p := PackedVector2Array(); var m := maxi(sides / 2, 4)
	for i in m + 1: var a := -PI * 0.5 + PI * i / m; p.append(Vector2(maxf(cos(a) * r, 0.0), sin(a) * r * squash))
	lathe(p, c, sides, 0.0, TAU, true)
func rod(c: Vector3, r: float, tall: float, sides := 10, r2 := -1.0) -> void: lathe(PackedVector2Array([Vector2(r, 0), Vector2(r if r2 < 0.0 else r2, tall), Vector2(0, tall)]), c, sides)


## A square bar from one point to another: railings, brackets, wires.
func bar(a: Vector3, b: Vector3, w: float, h := -1.0) -> void:
	var d := b - a; if d.length_squared() < 1e-8: return
	h = w if h < 0.0 else h; var e := d.normalized(); var s := e.cross(Vector3.UP); if s.length_squared() < 0.001: s = Vector3.RIGHT
	s = s.normalized(); var u := s.cross(e).normalized(); var x := s * w * 0.5; var y := u * h * 0.5
	quad(a - x + y, a + x + y, b + x + y, b - x + y); quad(a + x - y, a - x - y, b - x - y, b + x - y, 0.7, 0.7); quad(a - x - y, a - x + y, b - x + y, b - x - y); quad(a + x + y, a + x - y, b + x - y, b + x + y)


## Along a list of points.
func wire(p: Array, w: float) -> void: for i in p.size() - 1: bar(p[i], p[i + 1], w)


# ---- walls with holes ----------------------------------------------------------------------------------------------------
## A wall from x0 to x1 and y0 to y1 with openings: xs are the columns [from, to], ys the rows [from, to].
func wall(x0: float, x1: float, y0: float, y1: float, xs: Array, ys: Array, z := 0.0, shade := 0.72) -> void:
	var x := x0; var y := Vector3(0, y1 - y0, 0); var edge := minf(0.55, (y1 - y0) * 0.3)
	for q: Array in xs + [[x1, x1]]:
		if q[0] - x > 0.001: face(Vector3(x, y0, z), Vector3(q[0] - x, 0, 0), y - Vector3(0, edge, 0)); face(Vector3(x, y1 - edge, z), Vector3(q[0] - x, 0, 0), Vector3(0, edge, 0), 1.0, shade)
		x = q[1]
	for q: Array in xs:
		var low := y0
		for r: Array in ys + [[y1, y1]]:
			if r[0] - low > 0.001: face(Vector3(q[0], low, z), Vector3(q[1] - q[0], 0, 0), Vector3(0, r[0] - low, 0), 1.0, shade if r[0] == y1 else 1.0)
			low = r[1]


## The four sides of a hole, as deep as the wall is thick.
func reveal(x0: float, x1: float, y0: float, y1: float, z: float, deep: float, arch := false) -> void:
	face(Vector3(x0, y0, z), Vector3(0, 0, -deep), Vector3(0, y1 - y0, 0), 0.75, 0.6); face(Vector3(x1, y0, z - deep), Vector3(0, 0, deep), Vector3(0, y1 - y0, 0), 0.75, 0.6); face(Vector3(x0, y0, z), Vector3(x1 - x0, 0, 0), Vector3(0, 0, -deep), 1.0, 0.75)
	if not arch: face(Vector3(x0, y1, z - deep), Vector3(x1 - x0, 0, 0), Vector3(0, 0, deep), 0.5, 0.65)


## The round head of an opening: half as wide as hw, as high as rise. Fills the wall above it up to y1, and lines it.
func arch(cx: float, hw: float, rise: float, y: float, y1: float, z: float, deep: float, sides := 10) -> void:
	for i in sides:
		var a := PI - PI * i / sides; var b := PI - PI * (i + 1) / sides; var p := Vector3(cx + cos(a) * hw, y + sin(a) * rise, z); var q := Vector3(cx + cos(b) * hw, y + sin(b) * rise, z)
		quad(p, q, Vector3(q.x, y1, z), Vector3(p.x, y1, z)); if deep > 0.0: quad(p, Vector3(p.x, p.y, z - deep), Vector3(q.x, q.y, z - deep), q, 0.6, 0.6)


## A ring of stones round such a head.
func ring(cx: float, hw: float, rise: float, y: float, thick: float, z: float, proud: float, sides := 9, key := 0.0) -> void:
	for i in sides:
		var a := PI - PI * i / sides; var b := PI - PI * (i + 1) / sides; var e := key if i == sides / 2 else 0.0; var o := z + proud + e * 0.4
		var p := Vector3(cx + cos(a) * hw, y + sin(a) * rise, o); var q := Vector3(cx + cos(b) * hw, y + sin(b) * rise, o); var p2 := Vector3(cx + cos(a) * (hw + thick + e), y + sin(a) * (rise + thick + e), o); var q2 := Vector3(cx + cos(b) * (hw + thick + e), y + sin(b) * (rise + thick + e), o); var back := Vector3(0, 0, -(proud + e * 0.4))
		quad(p, q, q2, p2); quad(p2, q2, q2 + back, p2 + back); quad(p + back, q + back, q, p, 0.6, 0.6)


## A pane with a room behind it. a, b: numbers of its own, 0 to 255.
func pane(cx: float, cy: float, w: float, h: float, z: float, a: int, b: int) -> void:
	if number > 0: a = (a + number * 7) % 251; b = (b + number * 5) % 251
	var i := v.size(); var c := Color8(a, b, clampi(roundi(w * 51.0), 1, 255), clampi(roundi(h * 51.0), 1, 255)); var nn := xf.basis.z.normalized(); var g := xf.basis.x.normalized()
	for q: Vector2 in [Vector2(-w, -h) * 0.5, Vector2(w, -h) * 0.5, Vector2(w, h) * 0.5, Vector2(-w, h) * 0.5]: v.append(xf * Vector3(cx + q.x, cy + q.y, z)); n.append(nn); uv.append(q); uv2.append(Vector2(MuseSkin.ROOM, 0)); t.append(g.x); t.append(g.y); t.append(g.z); t.append(1.0); col.append(c)
	idx.append(i); idx.append(i + 3); idx.append(i + 2); idx.append(i); idx.append(i + 2); idx.append(i + 1)


## The inside of the shop, seen from here: its middle is at mid, its floor at floor_y, and it is twice half wide.
func hall(x0: float, x1: float, y0: float, y1: float, z: float, mid: float, half: float, floor_y := 0.0) -> void:
	var i := v.size(); var nn := xf.basis.z.normalized(); var g := xf.basis.x.normalized()
	for q: Vector2 in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]: v.append(xf * Vector3(q.x, q.y, z)); n.append(nn); uv.append(Vector2(q.x - mid, q.y - floor_y)); uv2.append(Vector2(MuseSkin.SHOP, half)); t.append(g.x); t.append(g.y); t.append(g.z); t.append(1.0); col.append(_whose())
	idx.append(i); idx.append(i + 3); idx.append(i + 2); idx.append(i); idx.append(i + 2); idx.append(i + 1)


## Something painted: r is the piece of the shop's picture it shows, 0 to 1 from the top left.
func board(a: Vector3, r: Vector3, u: Vector3, piece: Rect2, lamp := 0.22) -> void:
	var i := v.size(); var rd := (xf.basis * r).normalized(); var nn := rd.cross((xf.basis * u).normalized()).normalized(); var o := piece.position; var e := piece.end
	for q: Array in [[a, Vector2(o.x, e.y)], [a + r, e], [a + r + u, Vector2(e.x, o.y)], [a + u, o]]: v.append(xf * (q[0] as Vector3)); n.append(nn); uv.append(q[1]); uv2.append(Vector2(MuseSkin.SIGN, lamp)); t.append(rd.x); t.append(rd.y); t.append(rd.z); t.append(1.0); col.append(_whose())
	idx.append(i); idx.append(i + 3); idx.append(i + 2); idx.append(i); idx.append(i + 2); idx.append(i + 1)


## White: the shop is the one that the copy is given. Otherwise its number is in the red.
func _whose() -> Color: return Color.WHITE if shop < 0 else Color8(shop, 0, 0)


## A sheet of clear glass.
func glass(a: Vector3, r: Vector3, u: Vector3) -> void:
	if far: return
	var i := gv.size(); var nn := xf.basis * r.cross(u).normalized()
	for p: Vector3 in [a, a + r, a + r + u, a + u]: gv.append(xf * p); gn.append(nn)
	gi.append(i); gi.append(i + 3); gi.append(i + 2); gi.append(i); gi.append(i + 2); gi.append(i + 1)


func mesh() -> ArrayMesh:
	var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX)
	if idx.size(): a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TANGENT] = t; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_INDEX] = idx; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(m.get_surface_count() - 1, MuseSkin.material())
	if gi.size(): var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = gv; b[Mesh.ARRAY_NORMAL] = gn; b[Mesh.ARRAY_INDEX] = gi; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); m.surface_set_material(m.get_surface_count() - 1, MuseSkin.glass())
	return m


## What one bumps into, without a node for every box.
static func boxes(b: CollisionObject3D, list: Array[Array], at := Transform3D()) -> void:
	for q: Array in list:
		var t := at * (q[0] as Transform3D); var k := t.basis.get_scale(); var s := BoxShape3D.new(); s.size = (q[1] as Vector3) * k; t.basis = t.basis.orthonormalized(); var o := b.create_shape_owner(b); b.shape_owner_set_transform(o, t); b.shape_owner_add_shape(o, s)		# a front may be a little wider than the one in the store: then so are its boxes
static func prisms(b: CollisionObject3D, list: Array[PackedVector3Array]) -> void:
	for p in list: var s := ConvexPolygonShape3D.new(); s.margin = 0.01; s.points = p; var o := b.create_shape_owner(b); b.shape_owner_add_shape(o, s)
