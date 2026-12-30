class_name MuseShops extends RefCounted
## The ground floors: eight kinds of shop front, from a panelled one of timber to the steps of a town house. x to the right, y up from the pavement, z out to the street.
## Whose shop it is comes from outside (MuseSkin: `shop`), so that one front serves a baker as well as a hatter. What lies in the windows is put there by MuseGoods, in `slots`.
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
const H := MuseFronts.HALL
const SIGN := Rect2(0.0, 0.0, 1.0, 0.33203)			# the pieces of a shop's picture (tools/paint_shops.gd): its name, its picture, its price list, a bill
const ICON := Rect2(0.0, 0.33594, 0.33203, 0.66406)
const CARD := Rect2(0.33594, 0.33594, 0.33203, 0.66406)
const BILL := Rect2(0.67188, 0.33594, 0.32812, 0.66406)
const LONG := 6.0235					# how much wider than high the name is
const INK := Color(0.055, 0.058, 0.062)
const BRASS := Color(0.80, 0.60, 0.26)
const STEEL := Color(0.62, 0.64, 0.66)
const KINDS := ["timber", "arcade", "modern", "deco", "cinema", "market", "stoop", "loading", "open", "friend"]		# friend: as open, but what hangs over its door and beside it comes from FriendFronts


## door: -1, 0 or 1, on the left, in the middle, on the right; 2 where there is none, round the corner from it. awning: "", "plain", "striped", "round".
static func lay(kind: String, w: float, ends: Vector2, door: int, awning: String, far: bool) -> MuseKit:
	var k := MuseKit.new(); k.far = far; into(k, kind, w, ends, door, awning); return k


static func into(k: MuseKit, kind: String, w: float, ends: Vector2, door: int, awning: String) -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = hash([kind, w, ends, door, awning]); var q := { "ends": ends, "w": w, "door": door, "awning": awning, "dice": dice }; var x0 := -w * 0.5; var x1 := w * 0.5
	match kind:
		"timber": _timber(k, x0, x1, q)
		"arcade": _arcade(k, x0, x1, q)
		"modern": _modern(k, x0, x1, q)
		"deco": _deco(k, x0, x1, q)
		"cinema": _cinema(k, x0, x1, q)
		"market": _market(k, x0, x1, q)
		"stoop": _stoop(k, x0, x1, q)
		"loading": _loading(k, x0, x1, q)
		"open", "friend": q.friend = kind == "friend"; _open(k, x0, x1, q)


# ---- pieces --------------------------------------------------------------------------------------------------------------
## An upright of the front; where the house goes round a corner it goes round with it.
static func _post(k: MuseKit, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, q: Dictionary, side: int) -> void:
	var m: float = q.ends.x if side < 0 else q.ends.y; var e := z1 * m if m > 0.5 else 0.0
	if side < 0: k.block(Vector3(x0 - e, y0, z0), Vector3(x1, y1, z1), MuseKit.K | (MuseKit.L if m > 0.5 else 0))
	else: k.block(Vector3(x0, y0, z0), Vector3(x1 + e, y1, z1), MuseKit.K | (MuseKit.R if m > 0.5 else 0))


## A sunk panel in a frame.
static func _panel(k: MuseKit, x0: float, x1: float, y0: float, y1: float, z: float, layer: int, whose: int, tone := Color.WHITE, o := 0.07) -> void:
	if x1 - x0 < 0.12: return
	k.use(layer, whose, tone); k.block(Vector3(x0, y0, z - 0.05), Vector3(x0 + o, y1, z), MuseKit.K); k.block(Vector3(x1 - o, y0, z - 0.05), Vector3(x1, y1, z), MuseKit.K); k.block(Vector3(x0 + o, y1 - o, z - 0.05), Vector3(x1 - o, y1, z), MuseKit.K | MuseKit.L | MuseKit.R); k.block(Vector3(x0 + o, y0, z - 0.05), Vector3(x1 - o, y0 + o, z), MuseKit.K | MuseKit.L | MuseKit.R)
	k.use(layer, whose, Color(tone.r * 0.86, tone.g * 0.86, tone.b * 0.86)); k.face(Vector3(x0 + o, y0 + o, z - 0.029), Vector3(x1 - x0 - o * 2.0, 0, 0), Vector3(0, y1 - y0 - o * 2.0, 0), 0.8, 0.8)


## Bars round and across a shop window, and the glass in it. n: how many panes side by side; over: the height of a bar across, 0 for none.
static func _glazing(k: MuseKit, a: Vector3, r: Vector3, high: float, n: int, over: float, o: float, layer: int, whose: int, tone := Color.WHITE) -> void:
	var d := r.normalized(); var out := d.cross(Vector3.UP); var w := r.length(); k.use(layer, whose, tone); var up := Vector3.UP; var mid := out * 0.02
	k.bar(a + up * o * 0.5 + mid, a + r + up * o * 0.5 + mid, 0.10, o); k.bar(a + up * (high - o * 0.5) + mid, a + r + up * (high - o * 0.5) + mid, 0.10, o)
	for i in n + 1: var x := clampf(w * i / n, o * 0.5, w - o * 0.5); var t := o if i in [0, n] else o * 0.72; k.bar(a + d * x + mid, a + d * x + up * high + mid, 0.10 if i in [0, n] else 0.075, t)
	if over > 0.0: k.bar(a + up * over + mid, a + r + up * over + mid, 0.09, o)
	if over > 0.0:
		for i in n * 2: if i % 2 == 1: var x := w * i / (n * 2.0); k.bar(a + d * x + up * over + mid, a + d * x + up * high + mid, 0.05, o * 0.4)
	k.glass(a, r, up * high)


## The shallow room behind a shop window: a floor for the goods, two sides, a ceiling, and at its back the shop itself.
static func _display(k: MuseKit, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, q: Dictionary) -> void:
	var e := 0.016 if q.door == 2 else 0.012; k.use(S.PLANKS, S.OWN, Color(0.46, 0.33, 0.22)); k.face(Vector3(x0, y0 + (0.0055 if q.door == 2 else 0.003), z0), Vector3(x1 - x0, 0, 0), Vector3(0, 0, z1 - z0), 1.0, 0.7)		# e: so far inside whatever frames it, for two surfaces in one place shimmer
	k.use(S.PAINT, S.WOOD, Color(0.8, 0.8, 0.8)); k.face(Vector3(x0 + e, y0, z0), Vector3(0, 0, z1 - z0), Vector3(0, y1 - y0, 0), 0.8, 0.6); k.face(Vector3(x1 - e, y0, z1), Vector3(0, 0, z0 - z1), Vector3(0, y1 - y0, 0), 0.8, 0.6); k.face(Vector3(x0, y1 - e, z1), Vector3(x1 - x0, 0, 0), Vector3(0, 0, z0 - z1), 0.6, 0.6)
	var low := y0 + 0.02; k.hall(x0, x1, low, y1, z1, 0.0, q.w * 0.5); k.slots.append({ "at": Vector3((x0 + x1) * 0.5, y0, (z0 + z1) * 0.5), "w": x1 - x0, "d": z0 - z1, "h": y1 - y0 })


## The shop seen through a pane that does not look straight at the street.
static func _behind(k: MuseKit, a: Vector3, r: Vector3, high: float, q: Dictionary) -> void:
	var was := k.xf; var d := r.normalized(); var out := d.cross(Vector3.UP); k.xf = was * Transform3D(Basis(d, Vector3.UP, out), a - out * 0.09); k.hall(0.0, r.length(), 0.0, high, 0.0, r.length() * 0.5, minf(q.w * 0.5, 2.4), -a.y); k.xf = was


## A door with a pane in it, and the shop behind the pane.
static func _leaf(k: MuseKit, c: Vector3, w: float, h: float, q: Dictionary, layer := S.PAINT, whose := S.WOOD, tone := Color.WHITE, low := 0.75, handle := 1.0) -> void:
	var x0 := c.x - w * 0.5; var x1 := c.x + w * 0.5; var o := 0.11; k.use(layer, whose, tone); k.block(Vector3(x0, c.y, c.z - 0.05), Vector3(x0 + o, c.y + h, c.z), MuseKit.K); k.block(Vector3(x1 - o, c.y, c.z - 0.05), Vector3(x1, c.y + h, c.z), MuseKit.K); k.block(Vector3(x0 + o, c.y + h - o, c.z - 0.05), Vector3(x1 - o, c.y + h, c.z), MuseKit.K); k.block(Vector3(x0 + o, c.y, c.z - 0.05), Vector3(x1 - o, c.y + 0.16, c.z), MuseKit.K)
	if low > 0.2: k.block(Vector3(x0 + o, c.y + low - 0.06, c.z - 0.05), Vector3(x1 - o, c.y + low + 0.04, c.z), MuseKit.K); _panel(k, x0 + o, x1 - o, c.y + 0.16, c.y + low - 0.06, c.z - 0.012, layer, whose, tone, 0.05)
	k.hall(x0 + o, x1 - o, c.y + maxf(low, 0.16), c.y + h - o, c.z - 0.045, 0.0, q.w * 0.5); k.glass(Vector3(x0 + o, c.y + maxf(low, 0.16), c.z - 0.02), Vector3(w - o * 2.0, 0, 0), Vector3(0, h - o - maxf(low, 0.16), 0))
	k.use(S.METAL, S.OWN, BRASS); var hx := c.x + handle * (w * 0.5 - 0.055); k.bar(Vector3(hx, c.y + 0.92, c.z + 0.05), Vector3(hx, c.y + 1.28, c.z + 0.05), 0.026); for y: float in [0.94, 1.26]: k.bar(Vector3(hx, c.y + y, c.z), Vector3(hx, c.y + y, c.z + 0.05), 0.02)
	k.block(Vector3(x0 + 0.05, c.y + 0.02, c.z), Vector3(x1 - 0.05, c.y + 0.14, c.z + 0.006), MuseKit.K)


## Cloth over the pavement: stripes, a hem with waves, and the rods that hold it out. y: where it is fixed to the wall.
static func _awning(k: MuseKit, x0: float, x1: float, y: float, q: Dictionary, out := 1.35, drop := 0.62, z := 0.10) -> void:
	var kind: String = q.awning; if kind == "": return
	if not k.far: var long := Vector2(out, drop).length(); k.springy(Transform3D(Basis(Vector3.RIGHT, atan2(drop, out)), Vector3((x0 + x1) * 0.5, y - drop * 0.5 - 0.05, z + out * 0.5)), Vector3(x1 - x0, 0.10, long))
	var w := x1 - x0; var n := maxi(roundi(w / 0.34), 2); if n % 2 == 0: n += 1
	var hem := 0.24; var cream := Color(0.93, 0.89, 0.80); var ya := y; var yb := y - drop; var zb := z + out
	if kind == "round":		# a hood like a quarter of a barrel over the door or the window
		var m := 7; var pts: Array[Vector2] = []; for i in m + 1: var a := PI * 0.5 * i / m; pts.append(Vector2(z + sin(a) * out * 0.8, ya - (1.0 - cos(a)) * out * 0.8 * 0.95))
		for i in m:
			k.use(S.CLOTH, S.AWNING); k.quad(Vector3(x0, pts[i + 1].y, pts[i + 1].x), Vector3(x1, pts[i + 1].y, pts[i + 1].x), Vector3(x1, pts[i].y, pts[i].x), Vector3(x0, pts[i].y, pts[i].x)); k.use(S.CLOTH, S.AWNING, Color(0.5, 0.5, 0.5)); k.quad(Vector3(x1, pts[i + 1].y - 0.01, pts[i + 1].x), Vector3(x0, pts[i + 1].y - 0.01, pts[i + 1].x), Vector3(x0, pts[i].y - 0.01, pts[i].x), Vector3(x1, pts[i].y - 0.01, pts[i].x), 0.6, 0.5)
			k.use(S.CLOTH, S.AWNING, Color(0.85, 0.85, 0.85)); var c := Vector2(z, pts[m].y); k.quad(Vector3(x0, c.y, c.x), Vector3(x0, pts[i + 1].y, pts[i + 1].x), Vector3(x0, pts[i].y, pts[i].x), Vector3(x0, pts[i].y, pts[i].x)); k.quad(Vector3(x1, pts[i + 1].y, pts[i + 1].x), Vector3(x1, c.y, c.x), Vector3(x1, pts[i].y, pts[i].x), Vector3(x1, pts[i].y, pts[i].x))
			if not k.far: k.use(S.CLOTH, S.AWNING, Color(0.5, 0.5, 0.5)); k.quad(Vector3(x0, pts[i + 1].y, pts[i + 1].x), Vector3(x0, c.y, c.x), Vector3(x0, pts[i].y, pts[i].x), Vector3(x0, pts[i].y, pts[i].x)); k.quad(Vector3(x1, c.y, c.x), Vector3(x1, pts[i + 1].y, pts[i + 1].x), Vector3(x1, pts[i].y, pts[i].x), Vector3(x1, pts[i].y, pts[i].x))
		var low := pts[m].y; var half := (ya - low) * 0.5; var deep := pts[m].x - z
		if not k.far:
			k.hoods.append([k.xf * Transform3D(Basis(), Vector3((x0 + x1) * 0.5, low + (half - 0.16) * 0.5, pts[m].x)), Vector3(w, half + 0.16, 0.04)])
			for x: float in [x0, x1]: k.hoods.append([k.xf * Transform3D(Basis(), Vector3(x, low + half * 0.5, z + deep * 0.5)), Vector3(0.04, half, deep)])
		k.use(S.CLOTH, S.OWN, cream); k.face(Vector3(x0, low - 0.16, pts[m].x + 0.004), Vector3(w, 0, 0), Vector3(0, 0.16, 0)); k.use(S.CLOTH, S.AWNING, Color(0.6, 0.6, 0.6)); k.face(Vector3(x1, low - 0.16, pts[m].x), Vector3(-w, 0, 0), Vector3(0, 0.16, 0)); return
	for i in n:
		var a := x0 + w * i / n; var b := x0 + w * (i + 1) / n; var light := kind == "striped" and i % 2 == 1
		for under in 2:
			var dim := 0.52 if under == 1 else 1.0
			if light: k.use(S.CLOTH, S.OWN, Color(cream.r * dim, cream.g * dim, cream.b * dim))
			else: k.use(S.CLOTH, S.AWNING, Color(dim, dim, dim))
			if under == 0: k.quad(Vector3(a, yb, zb), Vector3(b, yb, zb), Vector3(b, ya, z), Vector3(a, ya, z))
			else: k.quad(Vector3(b, yb - 0.012, zb), Vector3(a, yb - 0.012, zb), Vector3(a, ya - 0.012, z), Vector3(b, ya - 0.012, z), 0.75, 0.5)
			if k.far:
				if under == 0: k.face(Vector3(a, yb - hem, zb), Vector3(b - a, 0, 0), Vector3(0, hem, 0))
				continue
			var steps := 4		# the wave of the hem
			for j in steps:
				var u0 := float(j) / steps; var u1 := float(j + 1) / steps; var h0 := hem * (0.62 + 0.38 * sin(u0 * PI)); var h1 := hem * (0.62 + 0.38 * sin(u1 * PI)); var p := Vector3(lerpf(a, b, u0), 0, zb); var r := Vector3(lerpf(a, b, u1), 0, zb)
				if under == 0: k.quad(p + Vector3(0, yb - h0, 0), r + Vector3(0, yb - h1, 0), r + Vector3(0, yb, 0), p + Vector3(0, yb, 0))
				else: k.quad(r + Vector3(0, yb - h1, -0.006), p + Vector3(0, yb - h0, -0.006), p + Vector3(0, yb, -0.006), r + Vector3(0, yb, -0.006), 0.7, 0.7)
	for s: int in [0, 1]:		# its two sides
		var x := x0 if s == 0 else x1; k.use(S.CLOTH, S.AWNING, Color(0.88, 0.88, 0.88)); var a := Vector3(x, yb, z); var b := Vector3(x, yb, zb); var c := Vector3(x, ya, z)
		k.quad(a, b, c, c); k.quad(b, a, c, c)
	k.use(S.METAL, S.OWN, Color(0.55, 0.56, 0.57)); k.bar(Vector3(x0, yb, zb - 0.02), Vector3(x1, yb, zb - 0.02), 0.035)
	if not k.far: k.use(S.METAL, S.OWN, INK); k.block(Vector3(x0 - 0.02, ya - 0.05, z - 0.08), Vector3(x1 + 0.02, ya + 0.10, z + 0.07), MuseKit.K); for x: float in [x0 + 0.06, x1 - 0.06]: k.bar(Vector3(x, yb - 0.32, z - 0.05), Vector3(x, yb - 0.02, zb - 0.06), 0.028)


## The picture of the shop on an iron arm over the pavement, seen from both sides.
static func _blade(k: MuseKit, x: float, y: float, q: Dictionary, r := 0.36, out := 0.30) -> void:
	if k.far: return
	var z := out + r; k.use(S.METAL, S.OWN, INK); k.bar(Vector3(x, y + r + 0.14, 0.0), Vector3(x, y + r + 0.14, z + r + 0.05), 0.032); k.block(Vector3(x - 0.05, y + r - 0.10, 0.0), Vector3(x + 0.05, y + r + 0.26, 0.03), MuseKit.K)
	var p := []; for i in 13: var a := PI * 0.5 * i / 12.0; p.append(Vector3(x, y + r + 0.14 - sin(a) * 0.30, 0.03 + (1.0 - cos(a)) * 0.0 + cos(a) * 0.30))
	k.wire(p, 0.018); for s: float in [-0.7, 0.7]: k.bar(Vector3(x, y + r * 0.72, z + s * r), Vector3(x, y + r + 0.13, z + s * r), 0.014)
	var n := 20; var t := 0.030		# a round board with a rim
	for side: float in [-1.0, 1.0]:
		var i0 := k.v.size(); var nn := k.xf.basis * Vector3(side, 0, 0); var g := k.xf.basis * Vector3(0, 0, -side); k.v.append(k.xf * Vector3(x + side * t, y, z)); k.n.append(nn); k.t.append_array([g.x, g.y, g.z, 1.0]); k.uv.append(ICON.get_center()); k.uv2.append(Vector2(S.SIGN, 0.35)); k.col.append(Color.WHITE)
		for i in n + 1:
			var a := TAU * i / n; k.v.append(k.xf * Vector3(x + side * t, y + sin(a) * r, z - side * cos(a) * r)); k.n.append(nn); k.t.append_array([g.x, g.y, g.z, 1.0]); k.uv.append(ICON.get_center() + Vector2(cos(a), -sin(a)) * ICON.size * 0.485); k.uv2.append(Vector2(S.SIGN, 0.35)); k.col.append(Color.WHITE)
			if i < n: k.idx.append(i0); k.idx.append(i0 + i + 2); k.idx.append(i0 + i + 1)
	k.use(S.METAL, S.OWN, BRASS)
	for i in n: var a := TAU * i / n; var b := TAU * (i + 1) / n; var pa := Vector3(x, y + sin(a) * r, z + cos(a) * r); var pb := Vector3(x, y + sin(b) * r, z + cos(b) * r); k.bar(pa, pb, 0.085, 0.030)


## A lamp on a bent arm that shines down on the name.
static func _swan(k: MuseKit, x: float, y: float) -> void:
	if k.far: return
	k.use(S.METAL, S.OWN, INK); var p := []; for i in 8: var a := PI * i / 7.0; p.append(Vector3(x, y + sin(a) * 0.20, 0.08 + (1.0 - cos(a)) * 0.24))
	k.wire(p, 0.020); k.lathe(PackedVector2Array([Vector2(0.10, -0.13), Vector2(0.055, -0.02), Vector2(0.02, 0.03), Vector2(0.0, 0.03)]), Vector3(x, y - 0.01, 0.56), 9); k.use(S.LAMP, S.OWN, Color(1.0, 0.80, 0.50), 0.25); k.lathe(PackedVector2Array([Vector2(0.0, -0.10), Vector2(0.085, -0.10)]), Vector3(x, y - 0.015, 0.56), 9)


## A lantern on the wall.
static func _lantern(k: MuseKit, x: float, y: float, z := 0.0) -> void:
	k.use(S.METAL, S.OWN, INK); k.bar(Vector3(x, y + 0.30, z), Vector3(x, y + 0.30, z + 0.24), 0.026); k.block(Vector3(x - 0.05, y + 0.12, z), Vector3(x + 0.05, y + 0.40, z + 0.02), MuseKit.K); var c := Vector3(x, y - 0.10, z + 0.24); k.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.065, 0.0), Vector2(0.07, 0.03)]), c, 6); k.lathe(PackedVector2Array([Vector2(0.125, 0.29), Vector2(0.05, 0.38), Vector2(0.02, 0.41), Vector2(0.0, 0.42)]), c, 6)
	for i in 6: var a := TAU * i / 6.0; var d := Vector3(sin(a), 0, cos(a)); k.bar(c + d * 0.07 + Vector3.UP * 0.03, c + d * 0.11 + Vector3.UP * 0.29, 0.014)
	k.use(S.LAMP, S.OWN, Color(1.0, 0.76, 0.42), 0.20); k.lathe(PackedVector2Array([Vector2(0.045, 0.04), Vector2(0.075, 0.27), Vector2(0.0, 0.28)]), c, 6)


## The name of the shop on a board of its own. c: its middle.
static func _name(k: MuseKit, c: Vector3, high: float, rim := BRASS, lamp := 0.28) -> void:
	var w := high * LONG; k.board(c + Vector3(-w * 0.5, -high * 0.5, 0.012), Vector3(w, 0, 0), Vector3(0, high, 0), SIGN, lamp)
	if k.far: return
	k.use(S.METAL, S.OWN, rim); var o := 0.022; for s: float in [-1.0, 1.0]: k.block(Vector3(c.x - w * 0.5 - o, c.y + s * (high * 0.5 + o * 0.5) - o * 0.5, c.z - 0.02), Vector3(c.x + w * 0.5 + o, c.y + s * (high * 0.5 + o * 0.5) + o * 0.5, c.z + 0.028), MuseKit.K); k.block(Vector3(c.x + s * (w * 0.5 + o * 0.5) - o * 0.5, c.y - high * 0.5, c.z - 0.02), Vector3(c.x + s * (w * 0.5 + o * 0.5) + o * 0.5, c.y + high * 0.5, c.z + 0.028), MuseKit.K)


static func _card(k: MuseKit, c: Vector3, w: float, piece := CARD) -> void:
	k.use(S.PAINT, S.OWN, Color(0.12, 0.09, 0.07)); k.block(c + Vector3(-w * 0.5 - 0.035, -w * 0.5 - 0.035, -0.02), c + Vector3(w * 0.5 + 0.035, w * 0.5 + 0.035, 0.012), MuseKit.K); k.board(c + Vector3(-w * 0.5, -w * 0.5, 0.016), Vector3(w, 0, 0), Vector3(0, w, 0), piece, 0.12)


## The plain copy of any shop, for the distance: a wall, the windows, the name, the cloth.
static func _plain(k: MuseKit, x0: float, x1: float, q: Dictionary, layer: int, whose: int, glass_top := 3.1, tone := Color.WHITE) -> void:
	var p := 0.42; k.use(layer, whose, tone); k.wall(x0, x1, 0.0, H, [[x0 + p, x1 - p]], [[0.55, glass_top]], 0.06); k.hall(x0 + p - 0.24, x1 - p + 0.24, 0.48, glass_top + 0.07, -0.10, 0.0, q.w * 0.5); _name(k, Vector3((x0 + x1) * 0.5, 3.72, 0.09), minf(0.56, (x1 - x0 - 0.6) / LONG)); _awning(k, x0 + 0.35, x1 - 0.35, 3.28, q)


# ---- a front of timber: panels, pillars, a deep doorway ------------------------------------------------------------------
static func _timber(k: MuseKit, x0: float, x1: float, q: Dictionary) -> void:
	if k.far: _plain(k, x0, x1, q, S.PAINT, S.WOOD); return
	var w := x1 - x0; var slim := w < 5.0; var pil := 0.24 if slim else 0.40; var out := 0.13; var dw := 1.30 if slim else 1.95; var door: int = q.door; var a := x0 + pil; var b := x1 - pil; if door == 2: dw = 0.0
	var c := b if door == 2 else a + dw * 0.5 if door < 0 else b - dw * 0.5 if door > 0 else 0.0; var top := 3.36; var riser := 0.56; var deep := 1.10
	k.use(S.PAINT, S.WOOD, Color(0.9, 0.9, 0.9)); k.block(Vector3(x0 + 0.002, top, -0.12), Vector3(x1 - 0.002, H, 0.03), MuseKit.K)
	for s: int in [-1, 1]:		# pillars: foot, panel, head, and a scroll beside the name
		var p0 := x0 if s < 0 else x1 - pil; var p1 := p0 + pil; k.use(S.PAINT, S.WOOD); _post(k, p0, p1, 0.0, 3.42, -0.30, out, q, s); _post(k, p0 - (0.03 if s > 0 else 0.0), p1 + (0.03 if s < 0 else 0.0), 0.0, 0.40, -0.2, out + 0.05, q, s); _post(k, p0 - (0.03 if s > 0 else 0.0), p1 + (0.03 if s < 0 else 0.0), 3.22, 3.42, -0.2, out + 0.05, q, s)
		if not slim: _panel(k, p0 + 0.05, p1 - 0.05, 0.52, 3.10, out + 0.022, S.PAINT, S.WOOD, Color(1.12, 1.12, 1.12), 0.045)
		k.use(S.PAINT, S.WOOD); _post(k, p0 + 0.03, p1 - 0.03, 3.42, 4.02, 0.0, out + 0.06, q, s)
		k.use(S.METAL, S.OWN, BRASS); k.block(Vector3((p0 + p1) * 0.5 - 0.05, 3.62, out + 0.06), Vector3((p0 + p1) * 0.5 + 0.05, 3.72, out + 0.085), MuseKit.K)
	_name(k, Vector3((a + b) * 0.5, 3.72, 0.04), minf(0.52, (b - a - 0.16) / LONG)); k.use(S.PAINT, S.WOOD); var e: Vector2 = q.ends
	k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0.02), Vector2(0.13, 0.08), Vector2(0.26, 0.13), Vector2(0.30, 0.19), Vector2(0.36, 0.22), Vector2(0.36, 0.28), Vector2(0.0, 0.34)]), x0, x1, 4.02, 0.0, e.x, e.y); var n := roundi(w / 0.17)
	for i in n: k.block(Vector3(x0 + w * (i + 0.25) / n, 4.045, 0.10), Vector3(x0 + w * (i + 0.75) / n, 4.115, 0.20), MuseKit.K)
	k.use(S.TIN, S.OWN, Color(0.36, 0.38, 0.40)); k.quad(Vector3(x0 - 0.37 * e.x, 4.335, 0.37), Vector3(x1 + 0.37 * e.y, 4.335, 0.37), Vector3(x1, 4.40, 0.0), Vector3(x0, 4.40, 0.0))
	for part: Array in [[a, c - dw * 0.5, -1], [c + dw * 0.5, b, 1]]:		# the windows on both sides of the door
		var u: float = part[0]; var v: float = part[1]; if v - u < 0.35: continue
		var m := maxi(roundi((v - u) / 1.15), 1); k.use(S.PAINT, S.WOOD); k.block(Vector3(u, 0, -0.10), Vector3(v, riser, 0.0), MuseKit.K | MuseKit.L | MuseKit.R); k.block(Vector3(u, riser, -0.10), Vector3(v, riser + 0.06, 0.07), MuseKit.K); k.use(S.CLINKER, S.OWN, Color(0.20, 0.19, 0.18)); k.block(Vector3(u, 0, 0), Vector3(v, 0.10, 0.035), MuseKit.K)
		for i in m: _panel(k, u + 0.05 + (v - u - 0.05) * i / m, u + (v - u - 0.05) * (i + 1) / m, 0.15, riser - 0.05, 0.035, S.PAINT, S.WOOD, Color(1.06, 1.06, 1.06), 0.055)
		_glazing(k, Vector3(u, riser + 0.06, -0.03), Vector3(v - u, 0, 0), top - riser - 0.06, m, 2.62 - riser, 0.055, S.PAINT, S.WOOD); _display(k, u, v, riser + 0.03, top, -0.09, -0.98, q); k.hard(Vector3(u - (pil if part[2] < 0 else 0.0), 0, -1.5), Vector3(v + (pil if part[2] > 0 else 0.0), H, 0.03))
	if door < 0: k.hard(Vector3(x0, 0, -1.5), Vector3(a, H, 0.03))
	elif door > 0: k.hard(Vector3(b, 0, -1.5), Vector3(x1, H, 0.03))
	if door == 2: _dressed(k, a, b, pil, x0, x1, out, q); return
	# The doorway: a tiled floor, two slanting windows, the door at the back, a lamp above.
	var f0 := c - dw * 0.5; var f1 := c + dw * 0.5; var d0 := c - 0.52; var d1 := c + 0.52; if slim: d0 = f0 + 0.14; d1 = d0 + 1.0
	k.use(S.TILES, S.OWN, Color(0.86, 0.84, 0.78)); k.quad(Vector3(f0, 0.012, 0.02), Vector3(f1, 0.012, 0.02), Vector3(d1, 0.012, -deep), Vector3(d0, 0.012, -deep), 1.0, 0.7); k.use(S.METAL, S.OWN, BRASS); k.block(Vector3(f0, 0, 0.0), Vector3(f1, 0.02, 0.05), MuseKit.K | MuseKit.U)
	for s: int in [0, 1]:
		var p := Vector3(f0 if s == 0 else d1, 0, -0.03 if s == 0 else -deep); var r := (Vector3(d0, 0, -deep) - Vector3(f0, 0, -0.03)) if s == 0 else (Vector3(f1, 0, -0.03) - Vector3(d1, 0, -deep)); k.use(S.PAINT, S.WOOD); k.face(p, r, Vector3(0, riser, 0), 0.8, 0.8); k.bar(p + Vector3(0, riser + 0.03, 0), p + r + Vector3(0, riser + 0.03, 0), 0.12, 0.06); _glazing(k, p + Vector3(0, riser + 0.06, 0), r, top - riser - 0.06, 1, 2.62 - riser, 0.05, S.PAINT, S.WOOD); _behind(k, p + Vector3(0, riser + 0.03, 0), r, top - riser - 0.03, q)
	k.use(S.PAINT, S.OWN, Color(0.86, 0.82, 0.72)); k.quad(Vector3(d0, top - 0.006, -deep), Vector3(d1, top - 0.006, -deep), Vector3(f1, top - 0.006, 0.0), Vector3(f0, top - 0.006, 0.0), 0.6, 0.7); _leaf(k, Vector3((d0 + d1) * 0.5, 0.012, -deep), d1 - d0 - 0.10, 2.22, q); k.use(S.PAINT, S.WOOD); for x: float in [d0, d1 - 0.05]: k.block(Vector3(x, 0, -deep - 0.05), Vector3(x + 0.05, top, -deep + 0.03), MuseKit.K)
	k.block(Vector3(d0, 2.23, -deep - 0.05), Vector3(d1, 2.33, -deep + 0.03), MuseKit.K); k.hall(d0 + 0.05, d1 - 0.05, 2.33, top, -deep - 0.03, 0.0, w * 0.5); k.glass(Vector3(d0 + 0.05, 2.33, -deep), Vector3(d1 - d0 - 0.1, 0, 0), Vector3(0, top - 2.33, 0)); k.hard(Vector3(f0, 0, -1.5), Vector3(f1, top, -deep)); k.hard(Vector3(f0, top, -1.5), Vector3(f1, H, 0.03))
	k.use(S.LAMP, S.OWN, Color(1.0, 0.80, 0.52), 0.5); k.ball(Vector3(c, top - 0.20, -0.48), 0.10, 10); k.use(S.METAL, S.OWN, BRASS); k.rod(Vector3(c, top - 0.12, -0.48), 0.018, 0.12, 6)
	if not slim: _card(k, Vector3(x1 - pil * 0.5 if door > 0 else x0 + pil * 0.5, 1.62, out + 0.04), 0.26)
	_dressed(k, a, b, pil, x0, x1, out, q)


## What hangs before a front of timber: cloth, or lamps over the name, and the round picture.
static func _dressed(k: MuseKit, a: float, b: float, pil: float, x0: float, x1: float, _out: float, q: Dictionary) -> void:
	if q.awning != "": _awning(k, a - 0.08, b + 0.08, 3.28, q)
	else: for i in 3: _swan(k, lerpf(a, b, [0.18, 0.5, 0.82][i]), 4.06)
	if q.door != 2: _blade(k, x1 - pil * 0.5 if q.door <= 0 else x0 + pil * 0.5, 4.86, q)


# ---- stone arches --------------------------------------------------------------------------------------------------------
static func _arcade(k: MuseKit, x0: float, x1: float, q: Dictionary) -> void:
	var w := x1 - x0; var n := maxi(roundi(w / 2.35), 1); var step := w / n; var hw := step * 0.5 - 0.36; var spring := 2.62; var rise := minf(hw, 0.92); var e: Vector2 = q.ends; var door: int = q.door; var at := -1 if door == 2 else 0 if door < 0 else n - 1 if door > 0 else n / 2; var deep := 0.42
	if k.far: _plain(k, x0, x1, { "ends": e, "w": w, "awning": "" }, S.BLOCKS, S.TRIM, 3.3); return
	k.use(S.BLOCKS, S.TRIM); var y1 := 3.70
	for i in n:
		var c := x0 + step * (i + 0.5); var l := x0 + step * i; var r := l + step; k.face(Vector3(l, 0, 0), Vector3(c - hw - l, 0, 0), Vector3(0, y1, 0)); k.face(Vector3(c + hw, 0, 0), Vector3(r - c - hw, 0, 0), Vector3(0, y1, 0)); k.arch(c, hw, rise, spring, y1, 0.0, deep, 12); k.face(Vector3(c - hw, 0, 0), Vector3(0, 0, -deep), Vector3(0, spring, 0), 0.8, 0.7); k.face(Vector3(c + hw, 0, -deep), Vector3(0, 0, deep), Vector3(0, spring, 0), 0.8, 0.7)
	for i in n + 1:		# the piers, stone on stone with a groove between
		var c := x0 + step * i; var a := maxf(c - 0.36, x0); var b := minf(c + 0.36, x1); var y := 0.0; var odd := false; var ea := 0.055 * e.x if i == 0 else 0.0; var eb := 0.055 * e.y if i == n else 0.0; k.use(S.BLOCKS, S.TRIM, Color(1.03, 1.02, 1.0))
		k.block(Vector3(a - ea * 1.6, 0, 0), Vector3(b + eb * 1.6, 0.30, 0.09), MuseKit.K); y = 0.33
		while y < spring - 0.05: var t := minf(0.38, spring - y); k.block(Vector3(a - ea, y, 0), Vector3(b + eb, y + t - 0.03, 0.055), MuseKit.K); y += t; odd = not odd
		k.use(S.SMOOTH, S.TRIM); k.block(Vector3(a - ea * 1.8, spring - 0.02, 0), Vector3(b + eb * 1.8, spring + 0.14, 0.10), MuseKit.K)
	for i in n:
		var c := x0 + step * (i + 0.5); k.use(S.BLOCKS, S.TRIM, Color(1.06, 1.05, 1.03)); k.ring(c, hw, rise, spring + 0.06, 0.24, 0.0, 0.06, 11, 0.14); var z := -deep; var own := Color(0.16, 0.12, 0.09); var o := 0.06
		if i == at:		# two doors under a fan of glass
			k.use(S.TILES, S.OWN, Color(0.80, 0.78, 0.72)); k.face(Vector3(c - hw, 0.012, 0.02), Vector3(hw * 2.0, 0, 0), Vector3(0, 0, -deep - 0.02)); for s: float in [-1.0, 1.0]: _leaf(k, Vector3(c + s * (hw * 0.5 - 0.01), 0.012, z), hw - 0.03, 2.36, q, S.PAINT, S.WOOD, Color.WHITE, 0.80, -s)
			k.use(S.PAINT, S.WOOD); k.block(Vector3(c - hw, 2.38, z - 0.05), Vector3(c + hw, 2.56, z + 0.05), MuseKit.K); k.hall(c - hw, c + hw, 2.56, spring + rise, z - 0.05, 0.0, w * 0.5)
		else:
			k.use(S.BLOCKS, S.TRIM, Color(0.95, 0.95, 0.95)); k.block(Vector3(c - hw, 0, z - 0.1), Vector3(c + hw, 0.62, -0.14), MuseKit.K); k.use(S.SMOOTH, S.TRIM); k.block(Vector3(c - hw - 0.02, 0.62, z - 0.1), Vector3(c + hw + 0.02, 0.70, 0.03), MuseKit.K); _glazing(k, Vector3(c - hw, 0.70, z), Vector3(hw * 2.0, 0, 0), spring - 0.70, 2, 0.0, o, S.PAINT, S.WOOD); _display(k, c - hw, c + hw, 0.70, spring + rise, z - 0.06, z - 0.80, q); k.glass(Vector3(c - hw, spring, z), Vector3(hw * 2.0, 0, 0), Vector3(0, rise, 0))
		k.use(S.PAINT, S.WOOD); k.block(Vector3(c - hw, spring - 0.04, z - 0.04), Vector3(c + hw, spring + 0.05, z + 0.05), MuseKit.K)
		for j in 5: var a := PI * (j + 0.5) / 5.0; k.bar(Vector3(c + cos(a) * 0.20, spring + sin(a) * 0.16, z + 0.02), Vector3(c + cos(a) * hw, spring + sin(a) * rise, z + 0.02), 0.030)
		k.ring(c, 0.17, 0.14, spring, 0.05, z, 0.05, 7); k.ring(c, hw - 0.07, rise - 0.06, spring, 0.07, z, 0.05, 11)
	k.use(S.SMOOTH, S.TRIM); k.face(Vector3(x0, y1, 0), Vector3(w, 0, 0), Vector3(0, H - y1, 0)); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.02), Vector2(0.05, 0.07), Vector2(0, 0.09)]), x0, x1, y1, 0.0, e.x, e.y); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0.02), Vector2(0.14, 0.08), Vector2(0.30, 0.11), Vector2(0.30, 0.17), Vector2(0, 0.20)]), x0, x1, 4.17, 0.0, e.x, e.y)
	_name(k, Vector3((x0 + x1) * 0.5, 3.975, 0.03), minf(0.34, (w - 0.8) / LONG)); for i in n + 1: if i > 0 and i < n: _lantern(k, x0 + step * i, 2.95, 0.10)
	for i in n: var c := x0 + step * (i + 0.5); var far_back := -deep - 0.02; k.hard(Vector3(c - step * 0.5, 0, -1.5), Vector3(c - hw, H, 0.05)); k.hard(Vector3(c + hw, 0, -1.5), Vector3(c + step * 0.5, H, 0.05)); k.hard(Vector3(c - hw, 0, -1.5), Vector3(c + hw, H, far_back)); if i != at: k.hard(Vector3(c - hw, 0, -0.6), Vector3(c + hw, 0.70, -0.14))
	if q.awning != "" and n > 1: for i in n: if i != at: var c := x0 + step * (i + 0.5); _awning(k, c - hw - 0.05, c + hw + 0.05, spring + 0.02, { "awning": "round" if q.awning == "round" else q.awning }, 1.0, 0.46, 0.06)


# ---- glass from floor to ceiling under a steel canopy --------------------------------------------------------------------
static func _modern(k: MuseKit, x0: float, x1: float, q: Dictionary) -> void:
	var w := x1 - x0; var e: Vector2 = q.ends; var top := 3.35; if k.far: _plain(k, x0, x1, { "ends": e, "w": w, "awning": "" }, S.METAL, S.OWN, 3.3, Color(0.14, 0.15, 0.16)); k.use(S.METAL, S.OWN, Color(0.14, 0.15, 0.16)); k.block(Vector3(x0, 3.36, 0), Vector3(x1, 3.46, 1.0)); return
	var slim := w < 5.0; var fin := 0.30; var a := x0 + fin; var b := x1 - fin; var door: int = q.door; var dw := 1.55 if door != 2 else 0.0; var c := a + dw * 0.5 if door < 0 else b - dw * 0.5 if door > 0 else 0.0; var steel := Color(0.11, 0.12, 0.13); var back := -0.55
	for s: int in [-1, 1]:		# a fin of oak slats on both sides
		var p0 := x0 if s < 0 else x1 - fin; k.use(S.METAL, S.OWN, steel); _post(k, p0, p0 + fin, 0, H, -0.6, 0.06, q, s); k.use(S.GRAIN, S.OWN, Color(0.55, 0.36, 0.20), 0.0, true); for i in 4: k.block(Vector3(p0 + 0.025 + i * 0.068, 0.12, 0.06), Vector3(p0 + 0.066 + i * 0.068, 3.30, 0.13), MuseKit.K)
	k.use(S.METAL, S.OWN, steel); k.block(Vector3(a, top, -0.6), Vector3(b, H, 0.05), MuseKit.K); k.use(S.METAL, S.OWN, Color(0.20, 0.21, 0.22)); k.block(Vector3(x0 + 0.002 - 0.022 * e.x, 3.38, 0.0), Vector3(x1 - 0.002 + 0.022 * e.y, 3.47, 1.25), MuseKit.K); k.use(S.LAMP, S.OWN, Color(1.0, 0.92, 0.78), 0.30); k.block(Vector3(a, 3.365, 1.12), Vector3(b, 3.38, 1.17), MuseKit.K | MuseKit.T); k.use(S.GRAIN, S.OWN, Color(0.55, 0.36, 0.20)); k.face(Vector3(a, 3.374, 0.0), Vector3(w - fin * 2.0, 0, 0), Vector3(0, 0, 1.10), 0.8, 0.9)
	for x: float in [a + 0.15, b - 0.15]: k.use(S.METAL, S.OWN, steel); k.bar(Vector3(x, 4.30, 0.05), Vector3(x, 3.47, 1.05), 0.03)
	_name(k, Vector3((a + b) * 0.5, 3.92, 0.10), minf(0.60, (b - a - 0.5) / LONG), steel, 0.95); k.use(S.METAL, S.OWN, steel)
	for part: Array in [[a, c - dw * 0.5], [c + dw * 0.5, b]]:
		var u: float = part[0]; var v: float = part[1]; if v - u < 0.3: continue
		var m := maxi(roundi((v - u) / 1.7), 1); k.use(S.SMOOTH, S.OWN, Color(0.42, 0.42, 0.42)); k.block(Vector3(u, 0, -0.10), Vector3(v, 0.16, 0.0), MuseKit.K); _glazing(k, Vector3(u, 0.16, -0.05), Vector3(v - u, 0, 0), top - 0.16, m, 0.0, 0.045, S.METAL, S.OWN, steel); _display(k, u, v, 0.17, top, -0.10, -1.0, q); k.hard(Vector3(u, 0, -1.5), Vector3(v, H, 0.0))
		if door != 2: k.use(S.SMOOTH, S.OWN, Color(0.42, 0.42, 0.42)); k.face(Vector3(v, 0, 0) if v < c else Vector3(u, 0, back), Vector3(0, 0, back if v < c else -back), Vector3(0, 0.17, 0), 0.8, 0.8)		# the foot of the window goes on beside the door
	k.hard(Vector3(x0, 0, -1.5), Vector3(a, H, 0.06)); k.hard(Vector3(b, 0, -1.5), Vector3(x1, H, 0.06)); k.hard(Vector3(x0, 3.38, 0.0), Vector3(x1, 3.47, 1.25)); if door == 2: return
	k.use(S.TILES, S.OWN, Color(0.40, 0.41, 0.42)); k.face(Vector3(c - dw * 0.5, 0.012, 0.02), Vector3(dw, 0, 0), Vector3(0, 0, back - 0.02)); k.use(S.METAL, S.OWN, steel); for s: float in [-1.0, 1.0]: _leaf(k, Vector3(c + s * dw * 0.25, 0.012, back), dw * 0.5 - 0.02, 2.45, q, S.METAL, S.OWN, steel, 0.0, -s)
	k.use(S.METAL, S.OWN, steel); k.block(Vector3(c - dw * 0.5, 2.46, back - 0.1), Vector3(c + dw * 0.5, 2.60, back + 0.08), MuseKit.K); k.hall(c - dw * 0.5, c + dw * 0.5, 2.60, top, back - 0.04, 0.0, w * 0.5); k.glass(Vector3(c - dw * 0.5, 2.60, back), Vector3(dw, 0, 0), Vector3(0, top - 2.60, 0)); for s: float in [-1.0, 1.0]: k.glass(Vector3(c - dw * 0.5, 0.0, -0.05) if s < 0.0 else Vector3(c + dw * 0.5, 0.0, back), Vector3(0, 0, back + 0.05) if s < 0.0 else Vector3(0, 0, -back - 0.05), Vector3(0, top, 0))
	k.hard(Vector3(c - dw * 0.5, 0, -1.5), Vector3(c + dw * 0.5, top, back)); k.hard(Vector3(c - dw * 0.5, top, -1.5), Vector3(c + dw * 0.5, H, 0.0))
	if not slim: _card(k, Vector3(a + 0.36 if door >= 0 else b - 0.36, 1.45, 0.0), 0.34, BILL)


# ---- black glass, chrome and neon ----------------------------------------------------------------------------------------
static func _deco(k: MuseKit, x0: float, x1: float, q: Dictionary) -> void:
	var w := x1 - x0; var e: Vector2 = q.ends; if k.far: _plain(k, x0, x1, { "ends": e, "w": w, "awning": "" }, S.GLAZED, S.WOOD); return
	var a := x0 + 0.40; var b := x1 - 0.40; var door: int = q.door; var dw := 1.5 if door != 2 else 0.0; var c := b if door == 2 else a + dw * 0.5 if door < 0 else b - dw * 0.5 if door > 0 else 0.0; var top := 3.05; var riser := 0.70; var deep := 1.0; var neon := Color(1.0, 0.32, 0.30); var chrome := Color(0.86, 0.88, 0.90)
	k.use(S.GLAZED, S.WOOD); for s: int in [-1, 1]: var p0 := x0 if s < 0 else x1 - 0.40; _post(k, p0, p0 + 0.40, 0, H, -0.3, 0.06, q, s)
	k.block(Vector3(a, top, -0.2), Vector3(b, H, 0.06), MuseKit.K); k.use(S.METAL, S.OWN, chrome)
	for y: float in [top + 0.06, top + 0.13, top + 0.20, 4.18, 4.26]: k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.035, 0.008), Vector2(0.035, 0.028), Vector2(0, 0.036)]), x0, x1, y, 0.06, e.x, e.y)
	_name(k, Vector3((a + b) * 0.5, 3.74, 0.09), minf(0.62, (b - a - 0.5) / LONG), chrome, 0.9); var hw := minf(0.62, (b - a - 0.5) / LONG) * LONG * 0.5 + 0.12; var m := (a + b) * 0.5; k.use(S.LAMP, S.OWN, neon, 0.55)
	for o: float in [0.0, 0.07]: var y0 := 3.74 - 0.40 - o; var y1 := 3.74 + 0.40 + o; k.wire([Vector3(m - hw - o, y0, 0.13), Vector3(m + hw + o, y0, 0.13), Vector3(m + hw + o + 0.12, 3.74, 0.13), Vector3(m + hw + o, y1, 0.13), Vector3(m - hw - o, y1, 0.13), Vector3(m - hw - o - 0.12, 3.74, 0.13), Vector3(m - hw - o, y0, 0.13)], 0.022)
	var bend := 0.42; var left := bend if door != 2 and c - dw * 0.5 - a > 1.2 else 0.0; var right := bend if door != 2 and b - c - dw * 0.5 > 1.2 else 0.0
	for part: Array in [[a, c - dw * 0.5 - left, -1], [c + dw * 0.5 + right, b, 1]]:
		var u: float = part[0]; var v: float = part[1]; if v - u < 0.35: continue
		k.use(S.GLAZED, S.WOOD); k.block(Vector3(u, 0, -0.10), Vector3(v, riser, 0.06), MuseKit.K | MuseKit.L | MuseKit.R); k.use(S.METAL, S.OWN, chrome); for y: float in [0.06, 0.34, 0.48, 0.62]: k.block(Vector3(u, y, 0.06), Vector3(v, y + 0.03, 0.09), MuseKit.K)
		_glazing(k, Vector3(u, riser, -0.02), Vector3(v - u, 0, 0), top - riser, maxi(roundi((v - u) / 2.0), 1), 0.0, 0.05, S.METAL, S.OWN, chrome); _display(k, u, v, riser, top, -0.08, -0.95, q); k.hard(Vector3(u, 0, -1.5), Vector3(v, H, 0.06))
	k.hard(Vector3(x0, 0, -1.5), Vector3(a, H, 0.06)); k.hard(Vector3(b, 0, -1.5), Vector3(x1, H, 0.06)); if door == 2: return
	k.use(S.TILES, S.OWN, Color(0.80, 0.78, 0.74)); k.face(Vector3(c - dw * 0.5, 0.012, 0.06), Vector3(dw, 0, 0), Vector3(0, 0, -deep - 0.06)); k.use(S.TILES, S.OWN, Color(0.55, 0.10, 0.10)); k.face(Vector3(c - dw * 0.5 + 0.14, 0.016, -0.1), Vector3(dw - 0.28, 0, 0), Vector3(0, 0, -deep + 0.24))
	for s: float in [-1.0, 1.0]:		# the walls bend round into the doorway
		var r := left if s < 0.0 else right; k.use(S.GLAZED, S.WOOD)
		if r > 0.0: k.lathe(PackedVector2Array([Vector2(r, 0), Vector2(r, top)]), Vector3(c + s * (dw * 0.5 + r), 0, 0.06 - r), 6, PI * (-0.5 if s > 0.0 else 0.0), PI * (0.0 if s > 0.0 else 0.5)); k.hard(Vector3(minf(c + s * dw * 0.5, c + s * (dw * 0.5 + r)), 0, -1.5), Vector3(maxf(c + s * dw * 0.5, c + s * (dw * 0.5 + r)), H, 0.0))
		var till := deep + (0.06 - r if r > 0.0 else 0.0); k.face(Vector3(c + s * dw * 0.5, 0, till - deep if s < 0.0 else -deep), Vector3(0, 0, -till if s < 0.0 else till), Vector3(0, top, 0), 0.8, 0.7); if r <= 0.0: k.use(S.METAL, S.OWN, chrome); k.block(Vector3(c + s * dw * 0.5 - 0.02, 0, 0.02), Vector3(c + s * dw * 0.5 + 0.02, top, 0.08), MuseKit.K)
	k.use(S.PAINT, S.OWN, Color(0.90, 0.86, 0.76)); k.face(Vector3(c - dw * 0.5 - left, top - 0.006, -deep), Vector3(dw + left + right, 0, 0), Vector3(0, 0, deep + 0.06), 0.6, 0.7); k.use(S.LAMP, S.OWN, Color(1.0, 0.84, 0.60), 0.5); k.lathe(PackedVector2Array([Vector2(0.0, -0.09), Vector2(0.16, -0.05), Vector2(0.20, 0.0)]), Vector3(c, top, -0.5), 12)
	k.use(S.GLAZED, S.WOOD); k.face(Vector3(c - dw * 0.5, 2.30, -deep + 0.0), Vector3(dw, 0, 0), Vector3(0, top - 2.30, 0), 0.6, 0.6); k.use(S.PAINT, S.OWN, Color(0.62, 0.10, 0.09)); k.block(Vector3(c - dw * 0.5, 0, -deep - 0.05), Vector3(c + dw * 0.5, 2.30, -deep), MuseKit.K); k.use(S.METAL, S.OWN, chrome); k.block(Vector3(c - 0.012, 0, -deep), Vector3(c + 0.012, 2.30, -deep + 0.03), MuseKit.K)
	for s: float in [-1.0, 1.0]:		# two swing doors with portholes
		var x := c + s * dw * 0.25; var n := 16; k.use(S.METAL, S.OWN, chrome); k.block(Vector3(x - dw * 0.22, 0.03, -deep), Vector3(x + dw * 0.22, 0.32, -deep + 0.008), MuseKit.K); k.bar(Vector3(c + s * 0.10, 0.85, -deep + 0.06), Vector3(c + s * 0.10, 1.35, -deep + 0.06), 0.03); k.pane(x, 1.60, 0.40, 0.40, -deep + 0.012, 40, 90); for i in n: var p := TAU * i / n; var o := TAU * (i + 1) / n; k.bar(Vector3(x + cos(p) * 0.24, 1.60 + sin(p) * 0.24, -deep + 0.02), Vector3(x + cos(o) * 0.24, 1.60 + sin(o) * 0.24, -deep + 0.02), 0.07, 0.10)
	k.hard(Vector3(c - dw * 0.5, 0, -1.5), Vector3(c + dw * 0.5, top, -deep)); k.hard(Vector3(c - dw * 0.5, top, -1.5), Vector3(c + dw * 0.5, H, 0.06)); _card(k, Vector3(x0 + 0.20, 1.55, 0.07), 0.24)


# ---- a picture house -----------------------------------------------------------------------------------------------------
static func _cinema(k: MuseKit, x0: float, x1: float, q: Dictionary) -> void:
	var w := x1 - x0; var e: Vector2 = q.ends; var m := (x0 + x1) * 0.5; var gold := Color(0.86, 0.66, 0.30); var deep := 1.15; var top := 3.0; var out := 2.05
	k.use(S.PALE, S.WALL); k.block(Vector3(x0, top, -0.3), Vector3(x1, H, 0.0), MuseKit.K); for s: int in [-1, 1]: var p0 := x0 if s < 0 else x1 - 0.95; k.use(S.GLAZED, S.WOOD); _post(k, p0, p0 + 0.95, 0, top, -0.3, 0.05, q, s); _card(k, Vector3(p0 + 0.475, 1.62, 0.055), 0.72, BILL if s < 0 else CARD); k.use(S.METAL, S.OWN, gold); k.block(Vector3(p0 + 0.05, 0.10, 0.05), Vector3(p0 + 0.90, 0.16, 0.08), MuseKit.K)
	# the roof over the entrance, with the name on three sides and bulbs underneath
	var hw := w * 0.5 - 0.35; var hx := hw * 0.62; var y0 := 3.02; var y1 := 3.98; var p := [Vector3(m - hw, 0, 0), Vector3(m - hx, 0, out), Vector3(m + hx, 0, out), Vector3(m + hw, 0, 0)]; k.use(S.PAINT, S.OWN, Color(0.93, 0.90, 0.82)); k.quad(p[0] + Vector3.UP * y0, p[3] + Vector3.UP * y0, p[2] + Vector3.UP * y0, p[1] + Vector3.UP * y0, 0.75, 0.9); k.use(S.TIN, S.OWN, Color(0.5, 0.5, 0.5)); k.quad(p[1] + Vector3.UP * y1, p[2] + Vector3.UP * y1, p[3] + Vector3.UP * y1, p[0] + Vector3.UP * y1)
	for i in 3:
		var a: Vector3 = p[i]; var b: Vector3 = p[i + 1]; var d := b - a; var long := d.length(); var n := d.normalized().cross(Vector3.UP); k.use(S.PAINT, S.WOOD); k.face(a + Vector3.UP * y0, d, Vector3.UP * (y1 - y0)); k.use(S.METAL, S.OWN, gold); for y: float in [y0, y1]: k.bar(a + Vector3.UP * y + n * 0.02, b + Vector3.UP * y + n * 0.02, 0.09, 0.07)
		var high := minf(0.60, (long - 0.3) / LONG); var u := d.normalized() * high * LONG; k.board((a + b) * 0.5 - u * 0.5 + Vector3.UP * ((y0 + y1) * 0.5 - high * 0.5) + n * 0.02, u, Vector3.UP * high, SIGN, 1.0)
		if not k.far:
			k.use(S.LAMP, S.OWN, Color(1.0, 0.78, 0.42), 0.7); var c := roundi(long / 0.24); for j in c: for y: float in [y0 + 0.09, y1 - 0.09]: k.box(a + d * (j + 0.5) / c + Vector3.UP * y + n * 0.035, Vector3(0.05, 0.05, 0.05))
	if k.far: k.hall(x0 + 0.95, x1 - 0.95, 0.0, top, -0.2, 0.0, w * 0.5); return
	k.use(S.LAMP, S.OWN, Color(1.0, 0.82, 0.50), 0.6); for i in 5: for j in 3: k.lathe(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.05, -0.03), Vector2(0.06, 0.0)]), Vector3(m + (i - 2) * 0.85 * (1.0 - j * 0.12), y0, 0.35 + j * 0.62), 7)
	var a := x0 + 0.95; var b := x1 - 0.95; k.use(S.TILES, S.OWN, Color(0.62, 0.14, 0.13)); k.face(Vector3(a, 0.012, 0.05), Vector3(b - a, 0, 0), Vector3(0, 0, -deep - 0.05)); k.use(S.PAINT, S.WOOD); k.face(Vector3(a + 0.006, 0, 0.0), Vector3(0, 0, -deep), Vector3(0, top, 0), 0.8, 0.6); k.face(Vector3(b - 0.006, 0, -deep), Vector3(0, 0, deep), Vector3(0, top, 0), 0.8, 0.6); k.use(S.PAINT, S.OWN, Color(0.90, 0.86, 0.76)); k.face(Vector3(a, top - 0.006, -deep), Vector3(b - a, 0, 0), Vector3(0, 0, deep), 0.6, 0.7)
	var n := maxi(roundi((b - a) / 0.95), 2); var dw := (b - a) / n; for i in n: _leaf(k, Vector3(a + dw * (i + 0.5), 0.012, -deep), dw - 0.04, 2.35, q, S.METAL, S.OWN, gold, 0.0, 1.0 if i % 2 == 0 else -1.0)
	k.use(S.PAINT, S.WOOD); k.block(Vector3(a, 2.36, -deep - 0.05), Vector3(b, top, -deep + 0.03), MuseKit.K); var r := 0.62; k.use(S.GLAZED, S.WOOD); k.lathe(PackedVector2Array([Vector2(r, 0), Vector2(r, 0.95)]), Vector3(m, 0, -0.30), 8); k.use(S.METAL, S.OWN, gold); k.lathe(PackedVector2Array([Vector2(r, 0.95), Vector2(r + 0.07, 0.96), Vector2(r + 0.07, 1.02), Vector2(0, 1.03)]), Vector3(m, 0, -0.30), 8); k.lathe(PackedVector2Array([Vector2(r + 0.05, 2.20), Vector2(r + 0.09, 2.24), Vector2(r + 0.02, 2.44), Vector2(0.0, 2.62)]), Vector3(m, 0, -0.30), 8)
	for i in 8: var g := TAU * (i + 0.5) / 8.0 - PI / 8.0; var d := Vector3(sin(g), 0, cos(g)); k.bar(Vector3(m, 1.02, -0.30) + d * r, Vector3(m, 2.22, -0.30) + d * r, 0.045)
	k.use(S.LAMP, S.OWN, Color(1.0, 0.80, 0.52), 0.4); k.ball(Vector3(m, 2.05, -0.30), 0.10, 8); k.hard(Vector3(m - r, 0, -0.30 - r), Vector3(m + r, 2.5, -0.30 + r)); k.hard(Vector3(x0, 0, -1.5), Vector3(a, H, 0.05)); k.hard(Vector3(b, 0, -1.5), Vector3(x1, H, 0.05)); k.hard(Vector3(a, 0, -1.5), Vector3(b, top, -deep)); k.hard(Vector3(a, top, -1.5), Vector3(b, H, 0.0)); k.hard(Vector3(m - hx - 0.4, y0, 0.0), Vector3(m + hx + 0.4, y1, out))


# ---- an open stall -------------------------------------------------------------------------------------------------------
static func _market(k: MuseKit, x0: float, x1: float, q: Dictionary) -> void:
	var w := x1 - x0; var e: Vector2 = q.ends; if k.far: _plain(k, x0, x1, { "ends": e, "w": w, "awning": "striped" }, S.STUCCO, S.TRIM); return
	var a := x0 + 0.34; var b := x1 - 0.34; var top := 3.05; var deep := 1.35; for s: int in [-1, 1]: var p0 := x0 if s < 0 else x1 - 0.34; k.use(S.STUCCO, S.TRIM); _post(k, p0, p0 + 0.34, 0, H, -0.4, 0.05, q, s); k.use(S.GLAZED, S.WOOD); _post(k, p0 - 0.008, p0 + 0.348, -0.01, 1.10, -0.3, 0.07, q, s)
	k.use(S.STUCCO, S.TRIM); k.block(Vector3(a, top + 0.32, -0.4), Vector3(b, H, 0.05), MuseKit.K)
	k.use(S.SHUTTER, S.OWN, Color(0.62, 0.64, 0.65)); for i in 6: var p := PI * 0.5 * i / 5.0 - 0.2; var o := PI * 0.5 * (i + 1) / 5.0 - 0.2; k.quad(Vector3(a, top + 0.16 - cos(p) * 0.17, -0.17 + sin(p) * 0.17), Vector3(b, top + 0.16 - cos(p) * 0.17, -0.17 + sin(p) * 0.17), Vector3(b, top + 0.16 - cos(o) * 0.17, -0.17 + sin(o) * 0.17), Vector3(a, top + 0.16 - cos(o) * 0.17, -0.17 + sin(o) * 0.17))
	k.use(S.TILES, S.OWN, Color(0.66, 0.64, 0.60)); k.face(Vector3(a, 0.012, 0.05), Vector3(b - a, 0, 0), Vector3(0, 0, -deep - 0.05), 0.9, 0.6); k.use(S.GLAZED, S.OWN, Color(0.90, 0.92, 0.90)); k.face(Vector3(a + 0.004, 0, 0), Vector3(0, 0, -deep), Vector3(0, top + 0.3, 0), 0.8, 0.6); k.face(Vector3(b - 0.004, 0, -deep), Vector3(0, 0, deep), Vector3(0, top + 0.3, 0), 0.8, 0.6); k.use(S.PALE); k.face(Vector3(a, top + 0.3, -deep), Vector3(b - a, 0, 0), Vector3(0, 0, deep), 0.5, 0.6); k.hall(a, b, 0.0, top + 0.3, -deep, 0.0, w * 0.5)
	# a counter with sloping boxes of fruit, wares hanging from a rail, bulbs on a wire
	var way := 1.15; var door: int = q.door; var u := a + (way if door < 0 else 0.0); var v := b - (way if door > 0 else 0.0); var parts := [[u, v]]; if door == 0: parts = [[a, -way * 0.5], [way * 0.5, b]]
	for r: Array in parts:
		_stall(k, r[0], r[1], 0.62, -0.62); k.slots.append({ "at": Vector3((r[0] + r[1]) * 0.5, 1.0, -0.95), "w": r[1] - r[0], "d": 0.5, "h": 1.6 }); k.hard(Vector3(r[0], 0, -0.75), Vector3(r[1], 0.95, 0.62))
	k.use(S.METAL, S.OWN, STEEL); k.bar(Vector3(a, 2.55, -0.30), Vector3(b, 2.55, -0.30), 0.03); k.use(S.METAL, S.OWN, INK); k.wire([Vector3(a, 2.92, -0.05), Vector3((a + b) * 0.5, 2.78, -0.05), Vector3(b, 2.92, -0.05)], 0.012); k.use(S.LAMP, S.OWN, Color(1.0, 0.80, 0.46), 0.7); for i in 7: var x := lerpf(a, b, (i + 0.5) / 7.0); k.ball(Vector3(x, 2.92 - 0.14 * (1.0 - absf(x - (a + b) * 0.5) / ((b - a) * 0.5)) - 0.07, -0.05), 0.045, 7)
	k.use(S.PAINT, S.WOOD); k.block(Vector3(a - 0.1, 3.42, 0.05), Vector3(b + 0.1, 4.08, 0.09), MuseKit.K); _name(k, Vector3((a + b) * 0.5, 3.75, 0.10), minf(0.56, (b - a - 0.1) / LONG)); _awning(k, a - 0.12, b + 0.12, 3.34, { "awning": q.awning if q.awning != "" else "striped" }, 1.75, 0.72); k.use(S.SMOOTH, S.TRIM); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.12, 0.03), Vector2(0.12, 0.14), Vector2(0, 0.18)]), x0, x1, 4.16, 0.0, e.x, e.y)
	k.hard(Vector3(x0, 0, -1.5), Vector3(a, H, 0.05)); k.hard(Vector3(b, 0, -1.5), Vector3(x1, H, 0.05)); k.hard(Vector3(a, 0, -1.5), Vector3(b, top + 0.3, -deep)); k.hard(Vector3(a, top + 0.3, -1.5), Vector3(b, H, 0.05)); _blade(k, x1 - 0.17, 4.90, q)


## A slope of boards; what is sold on it comes from DressCells (bank_…, tools/city_dress/dress_town.py).
static func _stall(k: MuseKit, x0: float, x1: float, z0: float, z1: float) -> void:
	if x1 - x0 < 0.5: return
	k.use(S.PLANKS, S.OWN, Color(0.50, 0.36, 0.22)); k.block(Vector3(x0, 0, z1), Vector3(x1, 0.86, z1 + 0.10)); k.block(Vector3(x0, 0, z0 - 0.30), Vector3(x1, 0.46, z0 - 0.22)); for x: float in [x0, x1 - 0.06]: k.quad(Vector3(x, 0, z1), Vector3(x, 0, z0 - 0.22), Vector3(x, 0.46, z0 - 0.22), Vector3(x, 0.90, z1)); k.quad(Vector3(x + 0.06, 0, z0 - 0.22), Vector3(x + 0.06, 0, z1), Vector3(x + 0.06, 0.90, z1), Vector3(x + 0.06, 0.46, z0 - 0.22))
	k.quad(Vector3(x0, 0.47, z0 - 0.22), Vector3(x1, 0.47, z0 - 0.22), Vector3(x1, 0.90, z1 + 0.02), Vector3(x0, 0.90, z1 + 0.02))


# ---- wide open: the doors are folded away, and one walks straight in ------------------------------------------------------
## What is inside comes from DressCells (in_…, tools/city_dress/pieces_inside.py), and MuseBlock leaves room for it.
static func _open(k: MuseKit, x0: float, x1: float, q: Dictionary) -> void:
	var w := x1 - x0; var pil := 0.40; var a := x0 + pil; var b := x1 - pil; var top := 3.10; var out := 0.13; var e: Vector2 = q.ends
	if k.far:
		k.use(S.PAINT, S.WOOD); k.wall(x0, x1, 0.0, H, [[a, b]], [[0.0, top]], 0.06); k.hall(a - 0.36, b + 0.36, 0.0, top + 0.05, -0.28, 0.0, w * 0.5); _name(k, Vector3(0.0, 3.72, 0.09), minf(0.56, (w - 0.6) / LONG)); _awning(k, a, b, 3.28, q); return
	for s: int in [-1, 1]:		# the pillars, as in a front of timber
		var p0 := x0 if s < 0 else x1 - pil; var p1 := p0 + pil; k.use(S.PAINT, S.WOOD); _post(k, p0, p1, 0.0, 3.42, -0.30, out, q, s); _post(k, p0 - (0.03 if s > 0 else 0.0), p1 + (0.03 if s < 0 else 0.0), 0.0, 0.40, -0.2, out + 0.05, q, s); _post(k, p0 - (0.03 if s > 0 else 0.0), p1 + (0.03 if s < 0 else 0.0), 3.22, 3.42, -0.2, out + 0.05, q, s); _panel(k, p0 + 0.05, p1 - 0.05, 0.52, 3.10, out + 0.022, S.PAINT, S.WOOD, Color(1.12, 1.12, 1.12), 0.045)
		k.use(S.PAINT, S.WOOD); _post(k, p0 + 0.03, p1 - 0.03, 3.42, 4.02, 0.0, out + 0.06, q, s); k.use(S.METAL, S.OWN, BRASS); k.block(Vector3((p0 + p1) * 0.5 - 0.05, 3.62, out + 0.06), Vector3((p0 + p1) * 0.5 + 0.05, 3.72, out + 0.085), MuseKit.K); k.hard(Vector3(p0, 0, -0.32), Vector3(p1, H, out))
	k.use(S.PAINT, S.WOOD, Color(0.9, 0.9, 0.9)); k.block(Vector3(x0 + 0.002, top, -0.30), Vector3(x1 - 0.002, H, 0.03), MuseKit.K); k.hard(Vector3(a, top, -0.30), Vector3(b, H, 0.03)); _name(k, Vector3(0.0, 3.72, 0.04), minf(0.52, (b - a - 0.16) / LONG)); k.use(S.PAINT, S.WOOD)
	k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0.02), Vector2(0.13, 0.08), Vector2(0.26, 0.13), Vector2(0.30, 0.19), Vector2(0.36, 0.22), Vector2(0.36, 0.28), Vector2(0.0, 0.34)]), x0, x1, 4.02, 0.0, e.x, e.y); var n := roundi(w / 0.17)
	for i in n: k.block(Vector3(x0 + w * (i + 0.25) / n, 4.045, 0.10), Vector3(x0 + w * (i + 0.75) / n, 4.115, 0.20), MuseKit.K)
	k.use(S.TIN, S.OWN, Color(0.36, 0.38, 0.40)); k.quad(Vector3(x0 - 0.37 * e.x, 4.335, 0.37), Vector3(x1 + 0.37 * e.y, 4.335, 0.37), Vector3(x1, 4.40, 0.0), Vector3(x0, 4.40, 0.0)); k.use(S.METAL, S.OWN, BRASS); k.block(Vector3(a, -0.01, -0.30), Vector3(b, 0.014, 0.02), MuseKit.K | MuseKit.U)
	_awning(k, a - 0.08, b + 0.08, 3.28, q); if not q.friend: _blade(k, x1 - pil * 0.5, 4.86, q)


# ---- the steps of a town house -------------------------------------------------------------------------------------------
static func _stoop(k: MuseKit, x0: float, x1: float, q: Dictionary) -> void:
	var w := x1 - x0; var e: Vector2 = q.ends; var door: int = q.door if q.door != 0 else 1; var slim := w < 5.0; var c := x0 + 1.15 if door < 0 else x1 - 1.15; var up := 0.80; var top := 3.75; var xs := []; var u := x0 + 0.5 if door > 0 else c + 1.15; var v := c - 1.15 if door > 0 else x1 - 0.5; var n := 1 if slim else maxi(roundi((v - u) / 1.95), 1); var ww := minf(1.15, (v - u) / n - 0.4)
	for i in n: var x := u + (v - u) * (i + 0.5) / n; xs.append([x - ww * 0.5, x + ww * 0.5])
	var opening := [c - 0.62, c + 0.62]; var all := xs.duplicate(); if door < 0: all.push_front(opening)
	else: all.append(opening)
	k.use(S.ASHLAR, S.TRIM); k.wall(x0, x1, 0.0, up + 0.12, [], []); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0.0), Vector2(0.09, 0.05), Vector2(0, 0.10)]), x0, x1, up + 0.10, 0.0, e.x, e.y); k.use(S.BRICK, S.WALL)
	var x := x0; for r: Array in all + [[x1, x1]]:
		if r[0] - x > 0.01: k.face(Vector3(x, up + 0.12, 0), Vector3(r[0] - x, 0, 0), Vector3(0, H - up - 0.12, 0))
		if r[1] > r[0]: var is_door := r == opening; k.face(Vector3(r[0], 3.45, 0), Vector3(r[1] - r[0], 0, 0), Vector3(0, H - 3.45, 0)); if not is_door: k.face(Vector3(r[0], up + 0.12, 0), Vector3(r[1] - r[0], 0, 0), Vector3(0, 0.45, 0))
		x = r[1]
	for i in xs.size():
		var r: Array = xs[i]; var y0 := up + 0.57; var h := 3.45 - y0; var m: float = (r[0] + r[1]) * 0.5
		if k.far: k.pane(m, y0 + h * 0.5, ww, h, 0.02, 60 + i * 40, 33 + i * 19); continue
		k.use(S.BRICK, S.WALL); k.reveal(r[0], r[1], y0, 3.45, 0.0, 0.2); k.pane(m, y0 + h * 0.5, ww, h, -0.19, 60 + i * 40, 33 + i * 19); MuseFronts._sash(k, r[0], r[1], y0, 3.45, -0.2, "two", q); k.use(S.SMOOTH, S.TRIM); k.block(Vector3(r[0] - 0.13, y0 - 0.11, 0), Vector3(r[1] + 0.13, y0, 0.12), MuseKit.K); k.block(Vector3(r[0] - 0.16, 3.45, 0), Vector3(r[1] + 0.16, 3.72, 0.06), MuseKit.K); k.block(Vector3(r[0] - 0.20, 3.72, 0), Vector3(r[1] + 0.20, 3.79, 0.11), MuseKit.K); MuseFronts._flower_box(k, r[0] + 0.03, r[1] - 0.03, y0 - 0.02, 0.06, q.dice)
		k.use(S.METAL, S.OWN, INK); k.block(Vector3(m - 0.42, 0.18, -0.02), Vector3(m + 0.42, 0.62, 0.012), MuseKit.K); for j in 5: k.bar(Vector3(m - 0.32 + j * 0.16, 0.18, 0.02), Vector3(m - 0.32 + j * 0.16, 0.62, 0.02), 0.02)
	# steps, a pair of rails, a door between two pillars under a little roof
	var steps := 5; var run := 0.28; var hw := 0.78; k.use(S.SMOOTH, S.TRIM)
	for i in steps: var h := up * (i + 1) / steps; var z1 := (steps - i) * run + 0.10; k.block(Vector3(c - hw, 0 if i == 0 else up * i / steps, -0.1), Vector3(c + hw, h, z1), MuseKit.K | MuseKit.U); k.hard(Vector3(c - hw, 0, -0.62), Vector3(c + hw, h, z1))
	if k.far: k.use(S.PAINT, S.WOOD); k.face(Vector3(c - 0.62, up, 0.03), Vector3(1.24, 0, 0), Vector3(0, 2.65, 0)); return
	k.use(S.SMOOTH, S.TRIM); k.face(Vector3(c - 0.62, up + 0.002, 0.0), Vector3(1.24, 0, 0), Vector3(0, 0, -0.55)); k.face(Vector3(c - 0.62, up, 0), Vector3(0, 0, -0.55), Vector3(0, 2.65, 0), 0.8, 0.7); k.face(Vector3(c + 0.62, up, -0.55), Vector3(0, 0, 0.55), Vector3(0, 2.65, 0), 0.8, 0.7); k.face(Vector3(c - 0.62, 3.45, -0.55), Vector3(1.24, 0, 0), Vector3(0, 0, 0.55), 0.6, 0.6)
	k.use(S.PAINT, S.WOOD); k.block(Vector3(c - 0.52, up, -0.60), Vector3(c + 0.52, up + 2.12, -0.55), MuseKit.K); for s: float in [-1.0, 1.0]: for y: Array in [[0.12, 0.72], [0.80, 1.50], [1.58, 2.02]]: _panel(k, c + s * 0.25 - 0.20, c + s * 0.25 + 0.20, up + y[0], up + y[1], -0.52, S.PAINT, S.WOOD, Color(1.1, 1.1, 1.1), 0.05)
	k.use(S.PAINT, S.OWN, Color(0.90, 0.88, 0.82)); for s: float in [-1.0, 1.0]: k.block(Vector3(minf(c + s * 0.52, c + s * 0.62), up, -0.60), Vector3(maxf(c + s * 0.52, c + s * 0.62), 3.45, -0.48), MuseKit.K)
	k.block(Vector3(c - 0.62, up + 2.12, -0.60), Vector3(c + 0.62, up + 2.22, -0.48), MuseKit.K); k.pane(c, (up + 2.22 + 3.45) * 0.5, 1.04, 3.45 - up - 2.22, -0.555, 130, 77); for i in 5: var a := PI * (i + 0.5) / 5.0; k.bar(Vector3(c, up + 2.22, -0.54), Vector3(c + cos(a) * 0.52, up + 2.22 + sin(a) * 0.42, -0.54), 0.025)
	k.use(S.METAL, S.OWN, BRASS); k.ball(Vector3(c + 0.40, up + 1.02, -0.49), 0.035, 8); k.block(Vector3(c - 0.13, up + 0.95, -0.52), Vector3(c + 0.13, up + 1.0, -0.505), MuseKit.K); k.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.045, 0.02), Vector2(0.0, 0.03)]), Vector3(c, up + 1.48, -0.52), 10)
	for s: float in [-1.0, 1.0]:
		var px := c + s * 0.80; k.use(S.SMOOTH, S.TRIM); k.lathe(PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.15, 0.10), Vector2(0.115, 0.15), Vector2(0.115, 0.22), Vector2(0.105, 1.2), Vector2(0.092, 2.36), Vector2(0.12, 2.42), Vector2(0.15, 2.52), Vector2(0.15, 2.62)]), Vector3(px, up, 0.14), 14); _lantern(k, c + s * 1.05, up + 1.75, 0.0)
		var a := Vector3(c + s * (hw - 0.05), 0.0, steps * run + 0.02); var b := Vector3(c + s * (hw - 0.05), up, 0.32); k.use(S.METAL, S.OWN, INK); k.bar(a + Vector3(0, 0.92, 0), b + Vector3(0, 0.92, 0), 0.045, 0.035); for i in 9: var p := a.lerp(b, i / 8.0); k.bar(Vector3(p.x, floorf(p.y / 0.16) * 0.16, p.z), p + Vector3(0, 0.92, 0), 0.05 if i == 0 else 0.018); k.ball(a + Vector3(0, 0.98, 0), 0.05, 8); k.hard(Vector3(a.x - 0.03, 0, 0.3), Vector3(a.x + 0.03, up + 0.9, a.z))
	k.use(S.SMOOTH, S.TRIM); k.block(Vector3(c - 1.02, up + 2.62, -0.02), Vector3(c + 1.02, up + 2.86, 0.34), MuseKit.K); k.mould(PackedVector2Array([Vector2(0.0, 0), Vector2(0.08, 0.02), Vector2(0.10, 0.08), Vector2(0.0, 0.10)]), c - 1.02, c + 1.02, up + 2.86, 0.34, 1.0, 1.0); k.quad(Vector3(c - 1.10, up + 2.96, 0.42), Vector3(c + 1.10, up + 2.96, 0.42), Vector3(c, up + 3.32, 0.42), Vector3(c, up + 3.32, 0.42)); k.use(S.TIN, S.OWN, Color(0.36, 0.38, 0.40)); k.quad(Vector3(c - 1.10, up + 2.96, -0.02), Vector3(c - 1.10, up + 2.96, 0.44), Vector3(c, up + 3.34, 0.44), Vector3(c, up + 3.34, -0.02)); k.quad(Vector3(c + 1.10, up + 2.96, 0.44), Vector3(c + 1.10, up + 2.96, -0.02), Vector3(c, up + 3.34, -0.02), Vector3(c, up + 3.34, 0.44))
	k.hard(Vector3(x0, 0, -1.5), Vector3(c - 0.62, H, 0.0)); k.hard(Vector3(c + 0.62, 0, -1.5), Vector3(x1, H, 0.0)); k.hard(Vector3(c - 0.62, 0, -1.5), Vector3(c + 0.62, H, -0.55)); k.hard(Vector3(c - 0.62, 3.45, -0.55), Vector3(c + 0.62, H, 0.0))
	if not slim: for r: Array in xs: _hedge(k, r[0] - 0.25, r[1] + 0.25, 0.12, 0.62, q.dice)


## A low hedge behind a rail.
static func _hedge(k: MuseKit, x0: float, x1: float, z0: float, z1: float, dice: RandomNumberGenerator) -> void:
	k.use(S.SMOOTH, S.OWN, Color(0.12, 0.24, 0.09)); k.block(Vector3(x0 + 0.05, 0.0, z0), Vector3(x1 - 0.05, 0.55, z1 - 0.08), MuseKit.K | MuseKit.U); MuseFronts._leaves(k, Vector3(x0, 0.10, z1 - 0.12), Vector3(x1, 0.66, z1), dice, int((x1 - x0) * 46.0), 2.5); MuseFronts._leaves(k, Vector3(x0, 0.52, z0), Vector3(x1, 0.68, z1), dice, int((x1 - x0) * 26.0)); k.use(S.SMOOTH, S.TRIM); k.block(Vector3(x0, 0, z0), Vector3(x1, 0.14, z1 + 0.04), MuseKit.K); k.hard(Vector3(x0, 0, z0), Vector3(x1, 0.62, z1))


# ---- a warehouse ---------------------------------------------------------------------------------------------------------
static func _loading(k: MuseKit, x0: float, x1: float, q: Dictionary) -> void:
	var w := x1 - x0; var e: Vector2 = q.ends; if k.far: _plain(k, x0, x1, { "ends": e, "w": w, "awning": "" }, S.CLINKER, S.WALL); return
	var slim := w < 5.0; var door: int = q.door; var gw := minf(2.7, w - 1.1); var c := x0 + 0.55 + gw * 0.5 if door < 0 else x1 - 0.55 - gw * 0.5 if door > 0 else 0.0; var spring := 2.55; var rise := 0.45; var xs := []; var deep := 0.36
	for part: Array in [[x0, c - gw * 0.5], [c + gw * 0.5, x1]]: if part[1] - part[0] > 1.7: var m: float = (part[0] + part[1]) * 0.5; xs.append([m - 0.62, m + 0.62])
	k.use(S.CLINKER, S.WALL); var x := x0; var holes := []; for r: Array in xs: holes.append([r[0], r[1], 1.05, 2.75])
	holes.append([c - gw * 0.5, c + gw * 0.5, 0.0, spring + rise]); holes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for r: Array in holes + [[x1, x1, 0, 0]]:
		if r[0] - x > 0.01: k.face(Vector3(x, 0, 0), Vector3(r[0] - x, 0, 0), Vector3(0, H, 0))
		if r[1] > r[0]: k.face(Vector3(r[0], r[3], 0), Vector3(r[1] - r[0], 0, 0), Vector3(0, H - r[3], 0)); if r[2] > 0.0: k.face(Vector3(r[0], 0, 0), Vector3(r[1] - r[0], 0, 0), Vector3(0, r[2], 0))
		x = r[1]
	k.arch(c, gw * 0.5, rise, spring, spring + rise, 0.0, deep, 12); k.face(Vector3(c - gw * 0.5, 0, 0), Vector3(0, 0, -deep), Vector3(0, spring, 0), 0.8, 0.7); k.face(Vector3(c + gw * 0.5, 0, -deep), Vector3(0, 0, deep), Vector3(0, spring, 0), 0.8, 0.7); k.use(S.CLINKER, S.WALL, Color(0.84, 0.82, 0.80), 0.0, true); k.ring(c, gw * 0.5, rise, spring, 0.34, 0.0, 0.05, 15, 0.08)
	for s: float in [-1.0, 1.0]:		# two leaves of planks with iron straps; one stands a little open
		var hx := c + s * gw * 0.5; var lw := gw * 0.5 - 0.02; k.use(S.PLANKS, S.WOOD, Color(1.1, 1.1, 1.1), 0.0, true); k.block(Vector3(minf(hx, hx - s * lw), 0.03, -deep - 0.04), Vector3(maxf(hx, hx - s * lw), spring + rise, -deep), MuseKit.K); k.use(S.METAL, S.OWN, INK); for y: float in [0.45, 1.45, 2.35]: k.block(Vector3(minf(hx, hx - s * lw * 0.86), y, -deep), Vector3(maxf(hx, hx - s * lw * 0.86), y + 0.09, -deep + 0.018), MuseKit.K)
		k.use(S.PLANKS, S.WOOD, Color(0.9, 0.9, 0.9)); k.bar(Vector3(hx - s * 0.06, 0.55, -deep + 0.02), Vector3(hx - s * (lw - 0.06), 1.45, -deep + 0.02), 0.03, 0.12); k.use(S.METAL, S.OWN, INK); k.lathe(PackedVector2Array([Vector2(0.18, 0), Vector2(0.18, 0.42), Vector2(0.10, 0.52), Vector2(0, 0.54)]), Vector3(hx + s * 0.10, 0, 0.18), 8); k.hard(Vector3(hx + s * 0.10 - 0.16, 0, 0.02), Vector3(hx + s * 0.10 + 0.16, 0.5, 0.34))
	k.use(S.METAL, S.OWN, INK); k.bar(Vector3(c - 0.02, 0.9, -deep + 0.02), Vector3(c - 0.02, 1.7, -deep + 0.02), 0.04); k.use(S.SETTS_BIG); k.face(Vector3(c - gw * 0.5, 0.012, 0.02), Vector3(gw, 0, 0), Vector3(0, 0, -deep))
	for r: Array in xs:
		var m: float = (r[0] + r[1]) * 0.5; k.use(S.CLINKER, S.WALL); k.reveal(r[0], r[1], 1.05, 2.75, 0.0, 0.26); k.pane(m, 1.90, 1.24, 1.70, -0.24, 70, 40); MuseFronts._sash(k, r[0], r[1], 1.05, 2.75, -0.26, "loft", q); k.use(S.SMOOTH, S.TRIM); k.block(Vector3(r[0] - 0.12, 0.94, 0), Vector3(r[1] + 0.12, 1.05, 0.11), MuseKit.K); k.use(S.CLINKER, S.WALL, Color(0.84, 0.82, 0.80), 0.0, true); k.block(Vector3(r[0] - 0.14, 2.75, 0), Vector3(r[1] + 0.14, 3.0, 0.03), MuseKit.K); k.use(S.METAL, S.OWN, INK); for j in 6: k.bar(Vector3(r[0] + 0.12 + j * 0.2, 1.05, -0.05), Vector3(r[0] + 0.12 + j * 0.2, 2.75, -0.05), 0.024)
	k.use(S.PLANKS, S.WOOD); var high := minf(0.62, (w - 0.5) / LONG); k.block(Vector3((x0 + x1) * 0.5 - high * LONG * 0.5 - 0.10, 3.84 - high * 0.5 - 0.08, 0), Vector3((x0 + x1) * 0.5 + high * LONG * 0.5 + 0.10, 3.84 + high * 0.5 + 0.08, 0.05), MuseKit.K); _name(k, Vector3((x0 + x1) * 0.5, 3.84, 0.055), high, INK); for s: float in [-0.3, 0.3]: _swan(k, (x0 + x1) * 0.5 + s * high * LONG, 4.34 - 0.02)
	k.use(S.SMOOTH, S.TRIM)
	if c - gw * 0.5 - x0 > 0.1: k.block(Vector3(x0 - 0.05 * e.x, 0, 0), Vector3(minf(c - gw * 0.5, x1), 0.30, 0.05), MuseKit.K)
	if x1 - c - gw * 0.5 > 0.1: k.block(Vector3(c + gw * 0.5, 0, 0), Vector3(x1 + 0.05 * e.y, 0.30, 0.05), MuseKit.K)
	_lantern(k, c - gw * 0.5 - 0.30 if c - gw * 0.5 - 0.30 > x0 + 0.1 else c + gw * 0.5 + 0.30, 2.45, 0.0); k.hard(Vector3(x0, 0, -1.5), Vector3(c - gw * 0.5, H, 0.0)); k.hard(Vector3(c + gw * 0.5, 0, -1.5), Vector3(x1, H, 0.0)); k.hard(Vector3(c - gw * 0.5, 0, -1.5), Vector3(c + gw * 0.5, H, -deep))
