class_name MuseCars extends RefCounted
## The bodies of the cars: seven makes, drawn once and lent to every car of that make in a colour of its own (shaders/city_car.gdshader). All of them fit the box that MuseRoadCar bumps with. Front is -Z, the ground is at 0.
enum { PAINT, ROOF, GLASS, CHROME, BLACK, HEAD, TAIL, DARK, TONE, AMBER }
enum { MINI, SALOON, ESTATE, TAXI, OPEN, PICKUP, VAN }
const NAMES := ["mini", "saloon", "estate", "taxi", "open", "pickup", "van"]
const HIGH := [1.42, 1.42, 1.44, 1.42, 1.30, 1.50, 2.02]		# how high each is
## stations from front to back: where, how high, half as wide, how far it is from the ground
const BODY := [
	[[-1.86, 0.58, 0.60, 0.36], [-1.82, 0.68, 0.70, 0.27], [-1.66, 0.77, 0.77, 0.22], [-1.30, 0.82, 0.81, 0.20], [-0.72, 0.88, 0.825, 0.20], [0.0, 0.895, 0.83, 0.20], [1.0, 0.89, 0.83, 0.20], [1.50, 0.87, 0.81, 0.21], [1.74, 0.80, 0.76, 0.26], [1.84, 0.68, 0.68, 0.34]],
	[[-2.13, 0.60, 0.70, 0.36], [-2.09, 0.70, 0.79, 0.27], [-1.90, 0.78, 0.84, 0.23], [-1.40, 0.83, 0.865, 0.20], [-0.80, 0.875, 0.88, 0.20], [0.0, 0.895, 0.885, 0.20], [0.90, 0.90, 0.88, 0.20], [1.40, 0.885, 0.87, 0.21], [1.86, 0.85, 0.83, 0.24], [2.07, 0.77, 0.77, 0.29], [2.13, 0.64, 0.70, 0.37]],
	[[-2.13, 0.60, 0.70, 0.36], [-2.09, 0.70, 0.79, 0.27], [-1.90, 0.78, 0.84, 0.23], [-1.40, 0.83, 0.865, 0.20], [-0.80, 0.875, 0.88, 0.20], [0.0, 0.895, 0.885, 0.20], [1.20, 0.90, 0.88, 0.20], [1.80, 0.89, 0.86, 0.22], [2.06, 0.85, 0.81, 0.28], [2.13, 0.72, 0.76, 0.36]],
	[],
	[[-2.02, 0.54, 0.62, 0.36], [-1.96, 0.64, 0.74, 0.27], [-1.70, 0.73, 0.81, 0.22], [-1.10, 0.79, 0.84, 0.19], [-0.50, 0.82, 0.845, 0.19], [0.30, 0.80, 0.845, 0.19], [0.95, 0.83, 0.85, 0.19], [1.40, 0.835, 0.84, 0.20], [1.82, 0.76, 0.78, 0.25], [1.98, 0.66, 0.70, 0.32]],
	[[-2.12, 0.66, 0.72, 0.38], [-2.07, 0.80, 0.80, 0.29], [-1.84, 0.88, 0.85, 0.24], [-1.30, 0.92, 0.87, 0.22], [-0.92, 0.94, 0.875, 0.22], [0.30, 0.94, 0.88, 0.22], [0.34, 0.62, 0.88, 0.22], [1.90, 0.62, 0.88, 0.23], [2.10, 0.61, 0.86, 0.30]],
	[[-2.10, 0.74, 0.66, 0.36], [-2.05, 0.90, 0.78, 0.27], [-1.86, 0.97, 0.85, 0.23], [-1.50, 1.00, 0.88, 0.21], [0.0, 1.00, 0.885, 0.21], [1.90, 1.00, 0.885, 0.22], [2.08, 0.98, 0.87, 0.28], [2.11, 0.80, 0.86, 0.34]],
]
## the glass house on it: where the windscreen and the back begin below and above, how high below and above, half as wide below and above, its side windows from 0 (front) to 1 (back)
const CAB := [
	[-0.74, 1.66, -0.30, 1.28, 0.875, 1.345, 0.735, 0.585, [[0.09, 0.50], [0.54, 0.90]]],
	[-0.84, 1.26, -0.30, 0.80, 0.885, 1.350, 0.775, 0.600, [[0.10, 0.49], [0.53, 0.86]]],
	[-0.84, 2.04, -0.30, 1.78, 0.885, 1.360, 0.775, 0.620, [[0.08, 0.35], [0.375, 0.63], [0.655, 0.93]]],
	[],
	[-0.62, 0.0, -0.26, 0.0, 0.805, 1.20, 0.70, 0.60, []],
	[-1.00, 0.32, -0.56, 0.24, 0.93, 1.435, 0.775, 0.645, [[0.14, 0.88]]],
	[-1.72, 2.08, -1.38, 2.04, 0.985, 1.900, 0.835, 0.770, [[0.045, 0.215]]],
]
const AXLES := [[-1.22, 1.22, 0.30], [-1.36, 1.30, 0.325], [-1.36, 1.34, 0.325], [-1.36, 1.30, 0.325], [-1.28, 1.24, 0.315], [-1.34, 1.32, 0.34], [-1.34, 1.36, 0.33]]		# front and rear axle, radius of the wheels
const PAINTS := ["b3261e", "2f5d8a", "e2d9c3", "3c6e55", "e0a526", "7fb0b8", "5b2333", "d9d9d4", "26292c", "c9653a", "88a37a", "3a4a6b", "e8b9a8", "6d7a80"]
const W := Color(0.9999, 1.0, 1.0)		# plain white: MuseKit gives Color.WHITE the usual tone of a wall
const OFF := ["", "front bumper", "rear bumper", "hub cap"]		# what can come off it: MuseKit.use() is told its number, and the shader takes that away again (MuseCarSkin, MuseCarHarm)
static var _made := {}
static var _mat: ShaderMaterial


static func forget() -> void: _made.clear(); _mat = null; MuseCarSkin.forget(); MuseCarHarm.forget(); MuseBurst.forget(); MuseHubCap.forget()
static func material() -> ShaderMaterial:
	if _mat == null: _mat = ShaderMaterial.new(); _mat.resource_name = "city car"; _mat.shader = preload("res://shaders/city_car.gdshader"); _mat.set_shader_parameter("boards", load("res://assets/signs/shops.webp"))
	return _mat


## Of this make: { body, still, door, wheel }. still is the whole car with its wheels on, for one that nobody drives. trade: whose van it is.
static func made(make: int, trade := -1) -> Dictionary:
	if make != VAN: trade = -1
	var key := make * 100 + trade + 1
	if not _made.has(key):
		var k := MuseKit.new(); _shell(k, make); _trim(k, make, trade); _seams(k, make); var out := { "body": _done(k) }
		for q: Array in _wheels(make): _wheel(k, make, Transform3D(Basis() if q[0].x > 0.0 else Basis(Vector3.UP, PI), q[0]))
		out.still = _done(k)
		if trade >= 0 and _made.has(make * 100): out.door = _made[make * 100].door; out.wheel = _made[make * 100].wheel
		else: k = MuseKit.new(); _door(k, make); out.door = _done(k); k = MuseKit.new(); _wheel(k, make); out.wheel = _done(k)
		_made[key] = out
	return _made[key]


## With simpler copies of itself for the distance, which the engine picks by the size on the screen.
static func _done(k: MuseKit) -> ArrayMesh:
	var m := ImporterMesh.new(); m.add_surface(Mesh.PRIMITIVE_TRIANGLES, k.mesh().surface_get_arrays(0), [], {}, material()); m.generate_lods(30.0, 60.0, []); return m.get_mesh()


## What one can bump into and stand on: the body, and the glass house on it. [middle, size]
static func boxes(make: int) -> Array:
	var b: Array = BODY[like(make)]; var c: Array = CAB[like(make)]; var top: float = float(_at(make, -0.8)[0]) if make != PICKUP else 0.95; var z0: float = b[0][0] - 0.09; var z1: float = b[-1][0] + 0.09; var roof: float = 1.10 if make == OPEN else float(c[5]) + 0.045
	var from: float = lerpf(c[0], c[2], 0.55) if make != OPEN else -0.52; var to: float = lerpf(c[1], c[3], 0.55) if make != OPEN else 0.66; var w: float = lerpf(c[6], c[7], 0.4) * 2.0
	return [[Vector3(0, (0.03 + top) * 0.5, (z0 + z1) * 0.5), Vector3(1.85 if make != MINI else 1.78, top - 0.03, z1 - z0)], [Vector3(0, (top + roof) * 0.5 - 0.02, (from + to) * 0.5), Vector3(w, roof - top + 0.04, to - from)]]


## What a car of this number looks like: [make, paint, roof, trade]. The same number is always the same car.
const TRADES := [8, 12, 1, 20, 5, 15, 3, 10]		# whose vans one meets
static func pick(n: int, open := true) -> Array:
	var dice := RandomNumberGenerator.new(); dice.seed = n * 7919 + 13; var make: int = [MINI, MINI, MINI, SALOON, SALOON, SALOON, ESTATE, ESTATE, TAXI, TAXI, PICKUP, VAN, VAN, OPEN if open else MINI][dice.randi_range(0, 13)]
	var paint := Color(PAINTS[dice.randi_range(0, PAINTS.size() - 1)]); var roof := Color("e8e0cc") if dice.randf() < 0.6 else paint; var trade := -1
	if make == TAXI: paint = Color("e9a51c")
	if make == VAN: trade = TRADES[dice.randi_range(0, TRADES.size() - 1)]; paint = [Color("e6dfcd"), Color("d9d9d4"), Color("88a37a"), Color("7fb0b8"), Color("c9653a")][dice.randi_range(0, 4)]; roof = Color("ece6d6")
	return [make, paint, roof, trade]


## A car to look at: its body, four wheels that turn and steer, and two doors that are only there while they are open.
class Look extends Node3D:
	var make := 0
	var trade := -1
	var body: MeshInstance3D
	var wheels: Array[MeshInstance3D] = []		# front right, front left, rear right, rear left
	var doors := {}								# -1 the driver's, 1 the other one
	var radius := 0.33
	var bent := {}								# after a blow: wheel -> how crooked it stands
	var worn: Mesh								# another skin than the one it came with (MuseCarHarm)
	var _roll := 0.0
	static func build(of: int, paint: Color, roof: Color, trade := -1) -> Look:
		var o := Look.new(); o.name = "Look"; o.make = of; o.trade = trade; var q := MuseCars.made(of, trade); o.body = o._one(q.body, o, 260.0); o.body.name = "Body"; o.radius = MuseCars.AXLES[of][2]
		for w: Array in MuseCars._wheels(of): var g := o._one(q.wheel, o, 90.0); g.position = w[0]; o.wheels.append(g)
		for side: int in [-1, 1]:
			var hinge := Node3D.new(); hinge.name = "Door%d" % maxi(side, 0); hinge.position = MuseCars.HINGE * Vector3(-side, 1, 1); o.add_child(hinge); var g := o._one(q.door, hinge, 90.0); g.transform = Transform3D(Basis.from_scale(Vector3(-side, 1, 1)), -hinge.position); g.set_instance_shader_parameter("paint", paint); hinge.visible = false; o.doors[side] = hinge
		o.body.set_instance_shader_parameter("paint", paint); o.body.set_instance_shader_parameter("roof", roof); o.roll(0.0); return o
	func _one(m: Mesh, to: Node3D, far: float) -> MeshInstance3D: var g := MeshInstance3D.new(); g.mesh = m; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.visibility_range_end = far; g.visibility_range_end_margin = 10.0; to.add_child(g); return g
	## Far away it is one piece, wheels and all, and nothing on it moves by itself: four wheels and two doors less for every car. It comes apart again before anybody is near.
	var _whole := false
	func plain(on: bool) -> void:
		if on == _whole or (on and body.mesh != MuseCars.made(make, trade).body): return
		_whole = on; body.mesh = MuseCars.made(make, trade).still if on else MuseCars.made(make, trade).body
		for n: Node3D in wheels + doors.values():
			if on: remove_child(n)
			else: add_child(n); n.reset_physics_interpolation()
	func _notification(what: int) -> void: if what == NOTIFICATION_PREDELETE and _whole: for n: Node3D in wheels + doors.values(): n.free()
	## Another skin for the body, one that can have dents; null: its own again. Whoever shows something simpler from far away puts this one back afterwards.
	func skin(m: Mesh, own: Mesh = null) -> void: plain(false); worn = m; body.mesh = m if m else own
	func swing(side: int, angle: float) -> void: doors[side].rotation.y = angle; doors[side].visible = absf(angle) > 0.01
	func roll(way: float, steer := 0.0) -> void:
		_roll = fposmod(_roll + way / radius, TAU); var turn := Basis(Vector3.RIGHT, -_roll)
		for i in 4: wheels[i].basis = (Basis(Vector3.UP, steer) if i < 2 else Basis()) * turn * (Basis() if i % 2 == 0 else Basis(Vector3.UP, PI))
		if bent.size(): for i: int in bent: wheels[i].basis = (bent[i] as Basis) * wheels[i].basis


# ---- shapes --------------------------------------------------------------------------------------------------------------
static func like(make: int) -> int: return SALOON if make == TAXI else make
static func _at(make: int, z: float) -> Array:		# the body at this place: how high, half as wide, how far from the ground
	var s: Array = BODY[like(make)]
	for i in s.size() - 1:
		if z <= s[i + 1][0]: var u := clampf((z - s[i][0]) / (s[i + 1][0] - s[i][0]), 0.0, 1.0); return [lerpf(s[i][1], s[i + 1][1], u), lerpf(s[i][2], s[i + 1][2], u), lerpf(s[i][3], s[i + 1][3], u)]
	return [s[-1][1], s[-1][2], s[-1][3]]


## Half a cut through the body, from its lower edge up to the middle of its top.
static func _cut(s: Array) -> PackedVector2Array:
	var t: float = s[0]; var w: float = s[1]; var b: float = s[2]; var h := t - b; return PackedVector2Array([Vector2(w * 0.90, b), Vector2(w * 0.975, b + h * 0.14), Vector2(w, b + h * 0.42), Vector2(w * 0.992, b + h * 0.70), Vector2(w * 0.965, t - 0.055), Vector2(w * 0.915, t - 0.014), Vector2(w * 0.70, t + 0.012), Vector2(w * 0.35, t + 0.026), Vector2(0, t + 0.030)])


## A net of points as one smooth skin. rows run from front to back, the points in a row from the right side over the top to the left.
static func _net(k: MuseKit, rows: Array[PackedVector3Array], code: int, tone := W) -> void:
	k.use(code, 0, tone); var i0 := k.v.size(); var m := rows[0].size(); var n := rows.size()
	for i in n:
		for j in m:
			var du := rows[mini(i + 1, n - 1)][j] - rows[maxi(i - 1, 0)][j]; var dv := rows[i][mini(j + 1, m - 1)] - rows[i][maxi(j - 1, 0)]; var nn := dv.cross(du); nn = nn.normalized() if nn.length_squared() > 1e-12 else Vector3.UP
			k.v.append(k.xf * rows[i][j]); k.n.append(k.xf.basis * nn); k.uv.append(Vector2(rows[i][j].z, rows[i][j].y)); k.uv2.append(Vector2(code, 0)); var c := tone; c.a = clampf(0.45 + rows[i][j].y * 1.1, 0.0, 1.0); k.col.append(c)
			for q: float in [0.0, 0.0, 1.0, 1.0]: k.t.append(q)
	for i in n - 1:
		for j in m - 1: var a := i0 + i * m + j; k.idx.append_array([a, a + m, a + m + 1, a, a + m + 1, a + 1])


static func _shell(k: MuseKit, make: int) -> void:
	var rows: Array[PackedVector3Array] = []; var list: Array = BODY[like(make)]
	for i in list.size():
		var s: Array = list[i]
		for part in (1 if i == list.size() - 1 else 2):
			var z: float = s[0]; var cut := _cut([s[1], s[2], s[3]]); if part == 1: z = (s[0] + list[i + 1][0]) * 0.5; cut = _cut(_at(make, z))
			var row := PackedVector3Array(); for p in cut: row.append(Vector3(p.x, p.y, z))
			for j in range(cut.size() - 2, -1, -1): row.append(Vector3(-cut[j].x, cut[j].y, z))
			rows.append(row)
	_net(k, rows, PAINT)
	for end in 2:		# closed in front and behind
		var row := rows[0] if end == 0 else rows[-1]; var mid := Vector3(0, (row[0].y + row[8].y) * 0.5, row[0].z + (-0.03 if end == 0 else 0.03)); k.use(PAINT, 0, W)
		for j in row.size() - 1:
			if end == 0: k.quad(mid, row[j + 1], row[j], row[j], 0.8, 0.8)
			else: k.quad(mid, row[j], row[j + 1], row[j + 1], 0.8, 0.8)
		if end == 0: k.quad(mid, row[0], row[-1], row[-1], 0.6, 0.6)
		else: k.quad(mid, row[-1], row[0], row[0], 0.6, 0.6)
	k.use(DARK, 0, Color(0.03, 0.03, 0.03)); var first: Array = list[0]; var last: Array = list[-1]; k.quad(Vector3(-0.74, 0.24, first[0] + 0.14), Vector3(0.74, 0.24, first[0] + 0.14), Vector3(0.74, 0.24, last[0] - 0.14), Vector3(-0.74, 0.24, last[0] - 0.14), 0.4, 0.4)
	for q: Array in _wheels(make): _arch(k, q[0], q[1])
	match make:
		OPEN: _open(k, make)
		_: _cab(k, make)
	if make == PICKUP: _bed(k)


static func _wheels(make: int) -> Array:		# where they are, and how large
	var a: Array = AXLES[make]; var out: Array = []; for z: float in [a[0], a[1]]: for s: float in [1.0, -1.0]: out.append([Vector3(s * (float(_at(make, z)[1]) - 0.085), a[2], z), a[2]])
	return out


## The dark round over a wheel, with a lip of sheet metal.
static func _arch(k: MuseKit, p: Vector3, r: float) -> void:
	var s := signf(p.x); var x := absf(p.x) + 0.094; var n := 14; var big := r + 0.075; var low := -0.16; var from := PI + 0.42; var to := -0.42; k.use(DARK, 0, Color(0.012, 0.012, 0.013))
	if fine: _well(k, p, s, x, big, from, to, low)
	else: for i in n:
		var a := lerpf(from, to, float(i) / n); var b := lerpf(from, to, float(i + 1) / n); var u := Vector3(s * x, p.y + sin(a) * big, p.z - s * cos(a) * big); var v := Vector3(s * x, p.y + sin(b) * big, p.z - s * cos(b) * big); var c := Vector3(s * x, p.y + low, p.z); k.quad(c, v, u, u)
	k.use(PAINT, 0, W, 0.5 if fine else 0.0)		# (0.5: this is the rim round the wheel, for city_car.gdshaderinc)
	for i in n:
		var a := lerpf(from, to, float(i) / n); var b := lerpf(from, to, float(i + 1) / n); k.bar(Vector3(s * (x + 0.004), p.y + sin(a) * (big + 0.012), p.z - s * cos(a) * (big + 0.012)), Vector3(s * (x + 0.004), p.y + sin(b) * (big + 0.012), p.z - s * cos(b) * (big + 0.012)), 0.034, 0.030)


## The same for a car that has dents: there the side is cut open round the wheel (city_car.gdshaderinc), because it may stand crooked, and this is what one looks into.
static func _well(k: MuseKit, p: Vector3, s: float, x: float, big: float, from: float, to: float, low: float) -> void:
	const N := 26; var at := func(a: float, deep: float) -> Vector3: return Vector3(s * (x - deep), p.y + sin(a) * big, p.z - s * cos(a) * big)
	for i in N:
		var a := lerpf(from, to, float(i) / N); var b := lerpf(from, to, float(i + 1) / N); k.quad(Vector3(s * (x - 0.27), p.y + low, p.z), at.call(b, 0.27), at.call(a, 0.27), at.call(a, 0.27))
		k.quad(at.call(a, 0.004), at.call(a, 0.27), at.call(b, 0.27), at.call(b, 0.004))


## The glass house: a curved windscreen, side windows between posts, a back window, a roof.
const LOW := -0.16
static func _cab(k: MuseKit, make: int) -> void:
	var c: Array = CAB[like(make)]; var zb0: float = c[0]; var zb1: float = c[1]; var zt0: float = c[2]; var zt1: float = c[3]; var yb: float = c[4]; var yt: float = c[5]; var xb: float = c[6]; var xt: float = c[7]; var top := ROOF if make in [MINI, VAN] else PAINT
	var side := func(s: float, h: float, g: float) -> Vector3: var bow := sin(PI * s) * 0.030; return Vector3(lerpf(xb, xt, h) + bow - 0.05 * pow(h, 5.0) + g, lerpf(yb, yt, h), lerpf(lerpf(zb0, zb1, s), lerpf(zt0, zt1, s), h))
	var front := func(u: float, h: float, g: float) -> Vector3: var x := (lerpf(xb, xt, h) - 0.05 * pow(h, 5.0)) * u; return Vector3(x, lerpf(yb, yt, h), lerpf(zb0, zt0, h) - (1.0 - u * u) * 0.085 - g)
	var back := func(u: float, h: float, g: float) -> Vector3: var x := (lerpf(xb, xt, h) - 0.05 * pow(h, 5.0)) * u; return Vector3(x, lerpf(yb, yt, h), lerpf(zb1, zt1, h) + (1.0 - u * u) * 0.055 + g)
	for s: float in [1.0, -1.0]:		# posts and frames first, then the glass a little proud of them
		var cols: Array = [0.0]; for q: Array in c[8]: cols.append(q[0]); cols.append(q[1])
		cols.append(1.0); var m := 6
		for part in [[0.0, 1.0, LOW, 1.0, 0.0, PAINT]] + (c[8] as Array).map(func(q: Array) -> Array: return [q[0], q[1], 0.09, 0.89, 0.006, GLASS]):
			var rows: Array[PackedVector3Array] = []
			for i in m + 1:
				var row := PackedVector3Array(); for j in 5: var p: Vector3 = side.call(lerpf(part[0], part[1], float(i) / m), lerpf(part[2], part[3], j / 4.0), part[4]); row.append(Vector3(p.x * s, p.y, p.z))
				if s < 0.0: row.reverse()
				rows.append(row)
			_net(k, rows, part[5])
	for which in 2:
		var f: Callable = front if which == 0 else back
		for part: Array in [[1.0, LOW, 1.0, 0.0, PAINT], [0.90, 0.10, 0.90, 0.007, GLASS]]:
			if which == 1 and make == VAN and part[4] == GLASS: part = [0.80, 0.52, 0.88, 0.007, GLASS]
			var rows: Array[PackedVector3Array] = []; var m := 5
			for i in m + 1:
				var row := PackedVector3Array(); var h := lerpf(part[1], part[2], float(i) / m); for j in 9: row.append(f.call(lerpf(part[0], -part[0], j / 8.0), h, part[3]))
				if which == 1: row.reverse()
				rows.append(row)
			_net(k, rows, part[4])
	var rows: Array[PackedVector3Array] = []; var n := 7
	for i in n + 1:
		var u := float(i) / n; var z := lerpf(zt0, zt1, u); var row := PackedVector3Array(); var bow := sin(PI * u) * 0.030
		for j in 11: var x := lerpf(1.0, -1.0, j / 10.0); var bend := (1.0 - x * x); var end := (-0.085 * bend * (1.0 - u) if i == 0 else 0.055 * bend if i == n else 0.0); row.append(Vector3(x * (xt - 0.05 + bow), yt - 0.004 + 0.050 * (1.0 - pow(absf(x), 2.6)) * (0.55 + 0.45 * sin(PI * clampf(u, 0.06, 0.94))), z + end))
		rows.append(row)
	_net(k, rows, top)


## No roof: a low windscreen, two seats, a wheel to steer with, and a folded hood.
static func _open(k: MuseKit, _make: int) -> void:
	k.use(DARK, 0, Color(0.030, 0.024, 0.020)); k.quad(Vector3(-0.66, 0.842, 0.86), Vector3(0.66, 0.842, 0.86), Vector3(0.66, 0.848, -0.52), Vector3(-0.66, 0.848, -0.52)); k.use(TONE, 0, Color(0.40, 0.16, 0.09))
	for x: float in [-0.34, 0.34]: k.box(Vector3(x, 0.98, 0.52), Vector3(0.50, 0.30, 0.15)); k.box(Vector3(x, 1.10, 0.545), Vector3(0.40, 0.12, 0.11)); k.box(Vector3(x, 0.86, 0.24), Vector3(0.50, 0.06, 0.50))
	k.use(TONE, 0, Color(0.55, 0.52, 0.44)); k.box(Vector3(0, 0.90, 0.86), Vector3(1.26, 0.13, 0.24)); k.use(BLACK, 0, W); k.box(Vector3(0, 0.885, -0.42), Vector3(1.28, 0.10, 0.22))
	var was := k.xf; k.xf = was * Transform3D(Basis(Vector3.RIGHT, -1.05), Vector3(-0.34, 0.98, -0.20)); k.lathe(PackedVector2Array([Vector2(0.165, -0.012), Vector2(0.190, 0.0), Vector2(0.165, 0.012), Vector2(0.150, 0.0), Vector2(0.165, -0.012)]), Vector3.ZERO, 16); k.bar(Vector3(-0.16, 0, 0), Vector3(0.16, 0, 0), 0.022); k.bar(Vector3(0, 0, 0), Vector3(0, -0.22, 0.0), 0.03); k.xf = was
	var lo: Array[Vector3] = []; var hi: Array[Vector3] = []; for j in 9: var u := lerpf(-1.0, 1.0, j / 8.0); lo.append(Vector3(0.68 * u, 0.835, -0.60 - (1.0 - u * u) * 0.09)); hi.append(Vector3(0.60 * u, 1.20, -0.36 - (1.0 - u * u) * 0.09))
	for j in 8: k.use(GLASS, 0, W); k.quad(lo[j + 1], lo[j], hi[j], hi[j + 1]); k.quad(lo[j], lo[j + 1], hi[j + 1], hi[j]); k.use(CHROME, 0, W); k.bar(hi[j], hi[j + 1], 0.030)
	k.bar(lo[0], hi[0], 0.032); k.bar(lo[8], hi[8], 0.032)


## The bed of the pickup: boards on the floor, sides, a tailgate.
static func _bed(k: MuseKit) -> void:
	k.use(PAINT, 0, W)
	for s: float in [-1.0, 1.0]: k.block(Vector3(s * 0.845 - 0.035, 0.58, 0.34), Vector3(s * 0.845 + 0.035, 0.93, 2.09)); k.block(Vector3(s * 0.83 - 0.06, 0.925, 0.34), Vector3(s * 0.83 + 0.06, 0.955, 2.10))
	k.block(Vector3(-0.82, 0.58, 2.03), Vector3(0.82, 0.91, 2.09)); k.block(Vector3(-0.81, 0.58, 0.33), Vector3(0.81, 0.95, 0.39)); k.use(TONE, 0, Color(0.42, 0.30, 0.20)); for i in 8: k.block(Vector3(-0.80 + i * 0.20, 0.655, 0.39), Vector3(-0.80 + i * 0.20 + 0.185, 0.672, 2.03))


# ---- what is on it -------------------------------------------------------------------------------------------------------
## A strip of something along the side of the body, at a height given as a part of it.
static func _along(k: MuseKit, make: int, z0: float, z1: float, y: float, w: float, thick: float) -> void:
	var n := 8
	for s: float in [1.0, -1.0]:
		for i in n:
			var a := lerpf(z0, z1, float(i) / n); var b := lerpf(z0, z1, float(i + 1) / n); k.bar(Vector3(s * (_side_x(make, a, y) + thick * 0.4), y, a), Vector3(s * (_side_x(make, b, y) + thick * 0.4), y, b), thick, w)
static func _side_x(make: int, z: float, y: float) -> float:
	var c := _cut(_at(make, z)); for j in c.size() - 1: if y <= c[j + 1].y: return lerpf(c[j].x, c[j + 1].x, clampf((y - c[j].y) / maxf(c[j + 1].y - c[j].y, 0.001), 0.0, 1.0))
	return c[4].x


static func _trim(k: MuseKit, make: int, trade: int) -> void:
	var s: Array = BODY[like(make)]; var nose: float = s[0][0]; var tail: float = s[-1][0]; var f := _at(make, nose + 0.05); var r := _at(make, tail - 0.05); var chrome := make in [MINI, SALOON, TAXI, OPEN, ESTATE]; var metal := CHROME if chrome else BLACK
	# bumpers, bent round the corners
	for e in 2:
		var z := nose - 0.055 if e == 0 else tail + 0.055; var w: float = (f if e == 0 else r)[1]; var y := 0.40; var d := 1.0 if e == 0 else -1.0; k.use(metal, 1 + e, W)
		if fine: _bumper(k, w, y, z, d)
		else: k.wire([Vector3(-w - 0.045, y, z + d * 0.42), Vector3(-w - 0.035, y, z + d * 0.12), Vector3(-w * 0.86, y, z), Vector3(w * 0.86, y, z), Vector3(w + 0.035, y, z + d * 0.12), Vector3(w + 0.045, y, z + d * 0.42)], 0.095)
		k.use(BLACK, 1 + e, W); if not fine: for x: float in [-0.42, 0.42]: k.box(Vector3(x, y, z - d * 0.045), Vector3(0.07, 0.15, 0.05))
		var p0 := Vector3(0, 0.315, z) if e == 0 else Vector3(0, 0.55, tail + 0.034); k.use(TONE, 1 - e, Color(0.88, 0.87, 0.80)); k.box(p0, Vector3(0.48, 0.10, 0.032)); k.use(TONE, 1 - e, Color(0.05, 0.06, 0.09))		# its number
		for i in 6: k.box(p0 + Vector3(-0.19 + i * 0.076, 0, -d * 0.0175), Vector3(0.036, 0.052, 0.004))
	# the face: a grille, round lamps with rims, amber lamps below them
	var fw: float = _at(make, nose + 0.02)[1]; var gy0 := 0.47; var gy1: float = float(s[1][1]) - 0.115; k.use(BLACK, 0, W); k.block(Vector3(-fw * 0.44, gy0, nose - 0.045), Vector3(fw * 0.44, gy1, nose + 0.05)); k.use(metal if metal == CHROME else PAINT, 0, W); for i in 5: var y := lerpf(gy0 + 0.02, gy1 - 0.02, i / 4.0); k.block(Vector3(-fw * 0.43, y - 0.008, nose - 0.056), Vector3(fw * 0.43, y + 0.008, nose - 0.04))
	k.bar(Vector3(-fw * 0.46, gy1 + 0.012, nose - 0.04), Vector3(fw * 0.46, gy1 + 0.012, nose - 0.04), 0.03); var was := k.xf; var ly := lerpf(gy0, gy1, 0.62)
	for x: float in [-1.0, 1.0]:
		k.xf = was * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x * fw * 0.76, ly, nose + 0.05)); k.use(CHROME, 0, W); k.lathe(PackedVector2Array([Vector2(0.125, 0.0), Vector2(0.125, 0.10), Vector2(0.108, 0.115), Vector2(0.100, 0.10)]), Vector3.ZERO, 16); k.use(HEAD, 0, W); k.lathe(PackedVector2Array([Vector2(0.100, 0.10), Vector2(0.070, 0.122), Vector2(0.0, 0.132)]), Vector3.ZERO, 16, 0.0, TAU, true); k.xf = was; k.use(AMBER, 0, W); k.block(Vector3(x * fw * 0.76 - 0.06, 0.475, nose - 0.02), Vector3(x * fw * 0.76 + 0.06, 0.515, nose + 0.06))
		var tw: float = r[1]; var ty := 0.60 if make != PICKUP else 0.66; k.use(CHROME if chrome else BLACK, 0, W); k.block(Vector3(x * tw * 0.80 - 0.075, ty - 0.095, tail - 0.06), Vector3(x * tw * 0.80 + 0.075, ty + 0.105, tail + 0.030)); k.use(TAIL, 0, W); k.block(Vector3(x * tw * 0.80 - 0.060, ty - 0.02, tail - 0.02), Vector3(x * tw * 0.80 + 0.060, ty + 0.09, tail + 0.042)); k.use(AMBER, 0, W); k.block(Vector3(x * tw * 0.80 - 0.060, ty - 0.08, tail - 0.02), Vector3(x * tw * 0.80 + 0.060, ty - 0.03, tail + 0.040))
		var c: Array = CAB[like(make)]; var mz: float = c[0] + 0.30; var mx := x * (float(c[6]) + 0.06); k.use(metal, 0, W); k.bar(Vector3(mx - x * 0.06, float(c[4]) + 0.02, mz), Vector3(mx + x * 0.07, float(c[4]) + 0.13, mz - 0.02), 0.022); k.box(Vector3(mx + x * 0.10, float(c[4]) + 0.17, mz - 0.02), Vector3(0.17, 0.11, 0.045)); k.use(GLASS, 0, W); k.face(Vector3(mx + x * 0.10 - 0.075, float(c[4]) + 0.125, mz + 0.004), Vector3(0.15, 0, 0), Vector3(0, 0.09, 0))
	# lines: the sill, a moulding along the side, wipers, the seam of the bonnet, an exhaust
	k.use(BLACK, 0, W); _along(k, make, AXLES[make][0] + 0.44, AXLES[make][1] - 0.44, float(s[4][3]) + 0.05, 0.07, 0.02); k.use(metal if chrome else BLACK, 0, W); _along(k, make, nose + 0.24, tail - 0.24, float(_at(make, 0.0)[0]) - 0.155, 0.020, 0.012); var c2: Array = CAB[like(make)]
	k.use(BLACK, 0, W); for x: float in [-0.44, 0.10]: k.bar(Vector3(x, float(c2[4]) + 0.030, float(c2[0]) - 0.075), Vector3(x + 0.42, float(c2[4]) + 0.115, float(c2[0]) - 0.030), 0.014)
	var hood0: float = nose + 0.24; var hood1: float = float(c2[0]) - 0.10
	for x: float in [-0.60, 0.60]:
		var last := Vector3.INF
		for i in 7:
			var z := lerpf(hood0, hood1, i / 6.0); var p := Vector3(x * float(_at(make, z)[1]) / 0.88, float(_at(make, z)[0]) + 0.017, z)
			if last != Vector3.INF: k.bar(last, p, 0.010, 0.006)
			last = p
	k.use(CHROME, 0, W); k.bar(Vector3(0.46, 0.27, tail - 0.30), Vector3(0.46, 0.27, tail + 0.09), 0.05)
	match make:
		SALOON: _bootlid(k, make, tail)
		TAXI: _bootlid(k, make, tail); _taxi(k, make)
		ESTATE: _luggage(k, make)
		MINI: _stripes(k, make)
		OPEN: k.use(TONE, 0, Color(0.36, 0.22, 0.12)); k.box(Vector3(0, 0.96, 1.48), Vector3(0.78, 0.20, 0.42)); k.use(TONE, 0, Color(0.62, 0.48, 0.28)); for x: float in [-0.24, 0.24]: k.box(Vector3(x, 0.962, 1.48), Vector3(0.045, 0.212, 0.432))
		PICKUP: _load(k, trade)
		VAN: _livery(k, make, trade)


## The same bumper for whoever sees it from close by, hanging by one end or lying in the road: pressed sheet metal, round where it goes round the corner, hollow behind, with two rounded buffers of rubber on it.
static var fine := false
static func _bumper(k: MuseKit, w: float, y: float, z: float, d: float) -> void:
	var line := PackedVector3Array(); const R := 0.17; line.append(Vector3(-w - 0.045, y, z + d * 0.42)); for i in 11: var a := PI * 0.5 * i / 10.0; line.append(Vector3(-w - 0.040 + R * (1.0 - cos(a)), y, z + d * (R - R * sin(a))))
	for i in 25: var u := (i + 1.0) / 26.0; line.append(Vector3(lerpf(-w - 0.040 + R, w + 0.040 - R, u), y, z - d * 0.022 * sin(PI * u)))
	for i in range(10, -1, -1): var a := PI * 0.5 * i / 10.0; line.append(Vector3(w + 0.040 - R * (1.0 - cos(a)), y, z + d * (R - R * sin(a))))
	line.append(Vector3(w + 0.045, y, z + d * 0.42)); var prof: Array[Vector2] = []		# up, and out
	for i in 13: var a := PI * i / 12.0; prof.append(Vector2(0.062 * -cos(a), 0.030 * pow(sin(a), 0.55) + 0.006 * exp(-pow((i - 6.0) / 1.2, 2.0))))
	for i in range(11, 0, -1): var a := PI * i / 12.0; prof.append(Vector2(0.054 * -cos(a), 0.030 * pow(sin(a), 0.55) - 0.010))
	var rows: Array[PackedVector3Array] = []
	for i in line.size():
		var go := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized(); var out := go.cross(Vector3.UP) * d; var row := PackedVector3Array()
		for q in prof: row.append(line[i] + Vector3.UP * q.x + out * q.y)
		row.append(row[0]); if d > 0.0: row.reverse()
		rows.append(row)
	_net(k, rows, int(k._two.x)); k.use(BLACK, 1 if d > 0.0 else 2, W)
	for x: float in [-0.42, 0.42]:
		var pad: Array[PackedVector3Array] = []
		for i in 9:
			var v := lerpf(-1.0, 1.0, i / 8.0); var r := sqrt(maxf(1.0 - pow(absf(v), 3.4), 0.0)); var row := PackedVector3Array(); for j in 11: var u := lerpf(-1.0, 1.0, j / 10.0); row.append(Vector3(x + 0.036 * u * lerpf(0.55, 1.0, r), y + 0.083 * v, z - d * (0.020 + 0.048 * r * sqrt(maxf(1.0 - pow(absf(u), 3.0), 0.0)))))
			if d < 0.0: row.reverse()
			pad.append(row)
		_net(k, pad, int(k._two.x))


## Where the headlamp on the right is.
static func lamp(make: int) -> Vector3: var s: Array = BODY[like(make)]; var nose: float = s[0][0]; return Vector3(float(_at(make, nose + 0.02)[1]) * 0.76, lerpf(0.47, float(s[1][1]) - 0.115, 0.62), nose + 0.05)


static func _bootlid(k: MuseKit, make: int, tail: float) -> void:
	k.use(CHROME, 0, W); k.box(Vector3(0, 0.70, tail + 0.012), Vector3(0.30, 0.025, 0.03)); k.use(BLACK, 0, W); var z := float(CAB[like(make)][1]) + 0.10; k.bar(Vector3(-0.66, _at(make, z)[0] + 0.022, z), Vector3(0.66, _at(make, z)[0] + 0.022, z), 0.010, 0.006)


static func _taxi(k: MuseKit, make: int) -> void:
	for s: float in [1.0, -1.0]:
		for i in 26:
			for j in 2:
				var z := -0.98 + i * 0.076; var y := 0.60 + j * 0.055; var x := s * (_side_x(make, z, y) + 0.006); k.use(TONE, 0, Color(0.03, 0.03, 0.03) if (i + j) % 2 else Color(0.92, 0.90, 0.84)); var a := Vector3(x, y, z)
				if s > 0.0: k.quad(a + Vector3(0, 0, 0.076), a, a + Vector3(0, 0.055, 0), a + Vector3(0, 0.055, 0.076))
				else: k.quad(a, a + Vector3(0, 0, 0.076), a + Vector3(0, 0.055, 0.076), a + Vector3(0, 0.055, 0))
	k.use(BLACK, 0, W); k.box(Vector3(0, 1.405, 0.14), Vector3(0.52, 0.035, 0.20)); k.use(TONE, 0, Color(0.98, 0.74, 0.16), 1.6); k.box(Vector3(0, 1.475, 0.14), Vector3(0.46, 0.11, 0.14))


static func _stripes(k: MuseKit, make: int) -> void:
	k.use(ROOF, 0, W)
	for x: float in [-0.20, 0.20]:
		var last := Vector3.INF
		for i in 9:
			var z := lerpf(-1.60, -0.84, i / 8.0); var p := Vector3(x, float(_at(make, z)[0]) + 0.034, z); var e := Vector3(0.09, 0, 0)
			if last != Vector3.INF: k.quad(last - e, p - e, p + e, last + e)
			last = p


## A rack on the roof, and what one takes along.
static func _luggage(k: MuseKit, _make: int) -> void:
	k.use(CHROME, 0, W); for z: float in [0.0, 0.7, 1.4]: k.bar(Vector3(-0.56, 1.47, z), Vector3(0.56, 1.47, z), 0.028); for x: float in [-0.52, 0.52]: k.bar(Vector3(x, 1.37, z), Vector3(x, 1.47, z), 0.026)
	for x: float in [-0.52, -0.17, 0.17, 0.52]: k.bar(Vector3(x, 1.475, -0.05), Vector3(x, 1.475, 1.45), 0.022)
	for q: Array in [[-0.22, 0.32, 0.62, 0.17, 0.44, Color(0.45, 0.24, 0.12)], [0.26, 0.36, 0.38, 0.22, 0.56, Color(0.16, 0.28, 0.24)], [0.0, 1.04, 0.86, 0.15, 0.50, Color(0.62, 0.46, 0.22)]]:
		k.use(TONE, 0, q[5]); var c := Vector3(q[0], 1.49 + float(q[3]) * 0.5, q[1]); k.box(c, Vector3(q[2], q[3], q[4])); k.use(TONE, 0, (q[5] as Color).darkened(0.5)); for e: float in [-0.28, 0.28]: k.box(c + Vector3(e * float(q[2]), 0, 0), Vector3(0.04, float(q[3]) + 0.012, float(q[4]) + 0.012))


## Crates of fruit or sacks and a ladder in the bed.
static func _load(k: MuseKit, trade: int) -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = trade + 5
	for i in 5:
		var p := Vector3(-0.46 + (i % 2) * 0.84, 0.675, 0.72 + (i / 2) * 0.52) if i < 4 else Vector3(-0.40, 0.965, 0.94); k.use(TONE, 0, Color(0.58, 0.41, 0.24)); k.box(p + Vector3(0, 0.13, 0), Vector3(0.70, 0.26, 0.44)); var tone: Color = [Color(0.86, 0.30, 0.10), Color(0.35, 0.55, 0.16), Color(0.90, 0.68, 0.12), Color(0.62, 0.10, 0.10)][dice.randi_range(0, 3)]; k.use(TONE, 0, tone); for n in 10: k.ball(p + Vector3(dice.randf_range(-0.28, 0.28), 0.27, dice.randf_range(-0.16, 0.16)), 0.062, 6)
	k.use(TONE, 0, Color(0.70, 0.66, 0.56)); k.box(Vector3(0.05, 0.80, 1.80), Vector3(1.2, 0.24, 0.30))


## Ribs in the sheet metal, and on both sides the name of the shop it drives for.
static func _livery(k: MuseKit, make: int, trade: int) -> void:
	var c: Array = CAB[make]
	for s: float in [1.0, -1.0]:
		k.use(PAINT, 0, W); var x0 := s * (float(c[6]) + 0.032); var x1 := s * (float(c[7]) + 0.010)
		for i in 9: var z := -0.62 + i * 0.32; k.bar(Vector3(x0, float(c[4]) + 0.02, z), Vector3(x1, float(c[5]) - 0.10, z), 0.030, 0.050)
		if trade >= 0:
			var a := Vector3(x0 + s * 0.045, 1.12, 1.90 if s > 0.0 else -0.66); var along := Vector3(0, 0, -2.56 * s); var up := Vector3((x1 - x0) * 0.62, 0.425, 0); k.use(TONE, 0, Color(0.10, 0.10, 0.10)); k.quad(a - along * 0.012 - up * 0.05, a + along * 1.012 - up * 0.05, a + along * 1.012 + up * 1.05, a - along * 0.012 + up * 1.05); _picture(k, a + Vector3(s * 0.006, 0, 0), along, up, MuseShops.SIGN, trade)
	if trade >= 0: _picture(k, Vector3(-0.30, 1.03, 2.150), Vector3(0.60, 0, 0), Vector3(0, 0.36, -0.008), MuseShops.ICON, trade)
	k.use(BLACK, 0, W); k.bar(Vector3(0, 1.0, 2.146), Vector3(0, 1.88, 2.11), 0.012); k.use(CHROME, 0, W); k.box(Vector3(0.10, 0.92, 2.13), Vector3(0.14, 0.035, 0.05))


static func _picture(k: MuseKit, a: Vector3, r: Vector3, u: Vector3, piece: Rect2, trade: int) -> void: k.board(a, r, u, piece, float(trade))


## The left front door as it swings open, where it is when it is shut: its node hangs at HINGE. For the right side it is mirrored.
static func _door(k: MuseKit, make: int) -> void:
	var z0 := HINGE.z; var long := 1.16; var rows: Array[PackedVector3Array] = []; var n := 6
	for i in n + 1:
		var z := z0 + long * i / n; var s := _at(make, z); var row := PackedVector3Array(); var lo: float = float(s[2]) + 0.07; var hi: float = float(s[0]) - 0.050
		for j in 6: var y := lerpf(hi, lo, j / 5.0); row.append(Vector3(-_side_x(make, z, y) - 0.007, y, z))
		rows.append(row)
	_net(k, rows, PAINT); k.use(DARK, 0, Color(0.05, 0.045, 0.04))
	for i in n: k.quad(rows[i + 1][5] + Vector3(0.004, 0, 0), rows[i][5] + Vector3(0.004, 0, 0), rows[i][0] + Vector3(0.004, 0, 0), rows[i + 1][0] + Vector3(0.004, 0, 0), 0.6, 0.6)
	k.use(CHROME if make != PICKUP and make != VAN else BLACK, 0, W); var h := rows[n - 1][1]; k.bar(h + Vector3(-0.022, 0, -0.10), h + Vector3(-0.022, 0, 0.08), 0.022)


## The lines round the front doors, and round the rear ones where there are any, with a handle on each.
static func _seams(k: MuseKit, make: int) -> void:
	var cuts: Array = [[HINGE.z, HINGE.z + 1.16]]
	if make in [SALOON, ESTATE, TAXI]: cuts.append([HINGE.z + 1.19, HINGE.z + 1.98])
	for s: float in [1.0, -1.0]:
		for q: Array in cuts:
			k.use(BLACK, 0, W); var low := 0.0
			for z: float in q:
				var b := _at(make, z); var y0: float = float(b[2]) + 0.07; var y1: float = float(b[0]) - 0.050; low = y0
				for j in 5: var ya := lerpf(y0, y1, j / 5.0); var yb := lerpf(y0, y1, (j + 1) / 5.0); k.bar(Vector3(s * (_side_x(make, z, ya) + 0.001), ya, z), Vector3(s * (_side_x(make, z, yb) + 0.001), yb, z), 0.009, 0.009)
			k.bar(Vector3(s * (_side_x(make, q[0], low) + 0.001), low, q[0]), Vector3(s * (_side_x(make, q[1], low) + 0.001), low, q[1]), 0.009, 0.009); k.use(CHROME if make != PICKUP and make != VAN else BLACK, 0, W); var z: float = q[1] - 0.20; var y: float = float(_at(make, z)[0]) - 0.13; k.bar(Vector3(s * (_side_x(make, z, y) + 0.022), y, z - 0.09), Vector3(s * (_side_x(make, z, y) + 0.022), y, z + 0.09), 0.022)
const HINGE := Vector3(-0.86, 0.62, -0.66)


## A tyre for whoever looks at it from close by, because there is no wing in front of it any more: round shoulders, four grooves, and blocks between them.
static func _tyre(k: MuseKit, r: float) -> void:
	const N := 54; var prof: Array[Vector2] = [Vector2(0.60, -0.086), Vector2(0.72, -0.101), Vector2(0.84, -0.104), Vector2(0.92, -0.100), Vector2(0.965, -0.090), Vector2(0.989, -0.076)]
	for y: float in [-0.054, -0.018, 0.018, 0.054]: prof.append_array([Vector2(1.0 - absf(y) * 0.10, y - 0.0065), Vector2(0.972, y - 0.004), Vector2(0.972, y + 0.004), Vector2(1.0 - absf(y) * 0.10, y + 0.0065)])
	prof.append_array([Vector2(0.989, 0.076), Vector2(0.965, 0.090), Vector2(0.92, 0.100), Vector2(0.84, 0.104), Vector2(0.72, 0.101), Vector2(0.64, 0.098)]); var line := PackedVector2Array(); for q in prof: line.append(Vector2(q.x * r, q.y))
	k.lathe(line, Vector3.ZERO, N, 0.0, TAU, true)
	for i in N:		# the notches at its shoulders
		var a := TAU * i / N; for s: float in [-1.0, 1.0]: var was := k.xf; k.xf = was * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO); k.box(Vector3(0, s * 0.079, r * 0.972), Vector3(r * TAU / N * 0.62, 0.022, r * 0.040)); k.xf = was


## A wheel round the X axis, its good side to the right.
static func _wheel(k: MuseKit, make: int, at := Transform3D()) -> void:
	var r: float = AXLES[make][2]; k.xf = at * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3.ZERO); k.use(BLACK, 0, W)
	if fine: _tyre(k, r)
	else: k.lathe(PackedVector2Array([Vector2(r * 0.60, -0.095), Vector2(r * 0.93, -0.10), Vector2(r, -0.075), Vector2(r, 0.075), Vector2(r * 0.93, 0.10), Vector2(r * 0.66, 0.098)]), Vector3.ZERO, 22, 0.0, TAU, true)
	k.use(TONE, 0, Color(0.86, 0.84, 0.78)); if make in [MINI, SALOON, TAXI, OPEN]: k.lathe(PackedVector2Array([Vector2(r * 0.80, 0.1015), Vector2(r * 0.67, 0.1015)]), Vector3.ZERO, 22)
	k.use(DARK, 0, Color(0.02, 0.02, 0.02)); k.lathe(PackedVector2Array([Vector2(r * 0.66, 0.06), Vector2(0, 0.06)]), Vector3.ZERO, 16); k.lathe(PackedVector2Array([Vector2(0, -0.08), Vector2(r * 0.62, -0.08)]), Vector3.ZERO, 12)
	if make in [MINI, VAN, PICKUP]:		# steel, with holes and a cap
		k.use(TONE, 0, Color(0.80, 0.78, 0.71)); k.lathe(PackedVector2Array([Vector2(r * 0.67, 0.098), Vector2(r * 0.60, 0.070), Vector2(r * 0.50, 0.066), Vector2(r * 0.40, 0.086), Vector2(r * 0.30, 0.088)]), Vector3.ZERO, 20); k.use(DARK, 0, Color(0.02, 0.02, 0.02)); for i in 8: var a := TAU * i / 8.0; k.box(Vector3(sin(a) * r * 0.55, 0.071, cos(a) * r * 0.55), Vector3(0.030, 0.006, 0.030))
		k.use(CHROME, 3, W); k.lathe(PackedVector2Array([Vector2(r * 0.31, 0.086), Vector2(r * 0.29, 0.106), Vector2(r * 0.16, 0.122), Vector2(0, 0.126)]), Vector3.ZERO, 16, 0.0, TAU, true)
	else:		# spokes
		k.use(CHROME, 0, W); k.lathe(PackedVector2Array([Vector2(r * 0.68, 0.100), Vector2(r * 0.62, 0.090), Vector2(r * 0.60, 0.060)]), Vector3.ZERO, 20); k.use(CHROME, 3, W); k.lathe(PackedVector2Array([Vector2(r * 0.19, 0.06), Vector2(r * 0.17, 0.110), Vector2(0, 0.122)]), Vector3.ZERO, 12, 0.0, TAU, true); k.use(CHROME, 0, W)
		for i in 10: var a := TAU * i / 10.0; k.bar(Vector3(sin(a) * r * 0.16, 0.094, cos(a) * r * 0.16), Vector3(sin(a) * r * 0.62, 0.084, cos(a) * r * 0.62), 0.030, 0.022)
	k.xf = Transform3D()
