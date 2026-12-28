class_name MuseStreet extends RefCounted
## Things that stand on pavements and are laid by MuseKit: benches, hydrants, letter boxes, news boxes, bicycles, boards that lean before the shops, pillars full of posters, dumpsters.
## Where they stand is worked out by tools/city_dress/furnish.py; DressCells puts them there.
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
const IRON := Color(0.055, 0.075, 0.070)


## An iron grate with earth in it, and a cage round the trunk of a young tree.
static func grate(k: MuseKit) -> void:
	const BAND := 0.0; const x := 0.0
	k.use(S.DIRT, S.OWN, Color(0.17, 0.13, 0.10)); k.lathe(PackedVector2Array([Vector2(0.34, 0.012), Vector2(0.0, 0.03)]), Vector3(x, 0, BAND), 12); k.use(S.MESH, S.OWN, Color(0.13, 0.13, 0.13)); var s := 0.62
	for q: Array in [[-s, -s, s, -0.3], [-s, 0.3, s, s], [-s, -0.3, -0.3, 0.3], [0.3, -0.3, s, 0.3]]: k.face(Vector3(x + q[0], 0.010, BAND + q[3]), Vector3(q[2] - q[0], 0, 0), Vector3(0, 0, q[1] - q[3]))
	k.use(S.METAL, S.OWN, Color(0.10, 0.10, 0.10)); for q: Array in [[Vector3(-s, 0.012, -s), Vector3(s, 0.012, -s)], [Vector3(-s, 0.012, s), Vector3(s, 0.012, s)], [Vector3(-s, 0.012, -s), Vector3(-s, 0.012, s)], [Vector3(s, 0.012, -s), Vector3(s, 0.012, s)]]: k.bar(Vector3(x, 0, BAND) + q[0], Vector3(x, 0, BAND) + q[1], 0.06, 0.024)
	k.use(S.METAL, S.OWN, IRON); var n := 8; for i in n: var a := TAU * i / n; var d := Vector3(sin(a), 0, cos(a)); k.bar(Vector3(x, 0.0, BAND) + d * 0.27, Vector3(x, 1.25, BAND) + d * 0.23, 0.018); k.bar(Vector3(x, 1.25, BAND) + d * 0.23, Vector3(x, 1.40, BAND) + d * 0.31, 0.018)
	for y: float in [0.22, 0.72, 1.22]: var r := lerpf(0.27, 0.23, y / 1.25); for i in n: var a := TAU * i / n; var b := TAU * (i + 1) / n; k.bar(Vector3(x + sin(a) * r, y, BAND + cos(a) * r), Vector3(x + sin(b) * r, y, BAND + cos(b) * r), 0.030, 0.012)


## With its back to the street.
static func bench(k: MuseKit) -> void:
	var xs := [-0.86, 0.0, 0.86]; k.use(S.METAL, S.OWN, IRON)
	for x: float in xs: k.wire([Vector3(x, 0.0, -0.30), Vector3(x, 0.20, -0.22), Vector3(x, 0.42, -0.26)], 0.045); k.wire([Vector3(x, 0.0, 0.26), Vector3(x, 0.22, 0.16), Vector3(x, 0.42, 0.14), Vector3(x, 0.66, 0.20), Vector3(x, 0.92, 0.27)], 0.045); k.bar(Vector3(x, 0.415, -0.28), Vector3(x, 0.415, 0.16), 0.045)
	for x: float in [-0.86, 0.86]: k.wire([Vector3(x, 0.42, -0.26), Vector3(x, 0.62, -0.27), Vector3(x, 0.66, -0.20), Vector3(x, 0.66, 0.19)], 0.036)
	k.use(S.GRAIN, S.OWN, Color(0.46, 0.27, 0.14)); for i in 5: var z := -0.235 + i * 0.090; k.block(Vector3(-0.98, 0.435, z - 0.036), Vector3(0.98, 0.468, z + 0.036))
	for i in 4: var y := 0.56 + i * 0.105; var z := 0.165 + (y - 0.42) * 0.235; k.bar(Vector3(-0.98, y, z - 0.02), Vector3(0.98, y, z - 0.02), 0.030, 0.078)
	k.hard(Vector3(-0.98, 0, -0.30), Vector3(0.98, 0.47, 0.20)); k.hard(Vector3(-0.98, 0.47, 0.14), Vector3(0.98, 0.94, 0.28))


static func hydrant(k: MuseKit) -> void:
	k.use(S.METAL, S.OWN, Color(0.66, 0.075, 0.055)); k.lathe(PackedVector2Array([Vector2(0.155, 0), Vector2(0.155, 0.045), Vector2(0.100, 0.06), Vector2(0.095, 0.44), Vector2(0.135, 0.47), Vector2(0.135, 0.51), Vector2(0.115, 0.52), Vector2(0.105, 0.60), Vector2(0.065, 0.67), Vector2(0.030, 0.69), Vector2(0.030, 0.74), Vector2(0, 0.74)]), Vector3.ZERO, 12)
	var was := k.xf
	for q: Array in [[PI * 0.5, 0.052, 0.17], [-PI * 0.5, 0.052, 0.17], [PI, 0.070, 0.19]]: k.xf = was * Transform3D(Basis(Vector3.UP, q[0]) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.36, 0)); k.use(S.METAL, S.OWN, Color(0.66, 0.075, 0.055)); k.lathe(PackedVector2Array([Vector2(q[1], 0.0), Vector2(q[1], q[2] - 0.05)]), Vector3.ZERO, 8); k.use(S.METAL, S.OWN, Color(0.75, 0.73, 0.68)); k.lathe(PackedVector2Array([Vector2(q[1] + 0.016, q[2] - 0.05), Vector2(q[1] + 0.016, q[2]), Vector2(0.018, q[2] + 0.006), Vector2(0.018, q[2] + 0.03), Vector2(0, q[2] + 0.03)]), Vector3.ZERO, 8)
	k.xf = was; k.hard(Vector3(-0.17, 0, -0.17), Vector3(0.17, 0.72, 0.17))


static func post_box(k: MuseKit) -> void:
	k.use(S.METAL, S.OWN, Color(0.030, 0.034, 0.036)); k.lathe(PackedVector2Array([Vector2(0.27, 0), Vector2(0.27, 0.14), Vector2(0.245, 0.16)]), Vector3.ZERO, 16); k.use(S.METAL, S.OWN, Color(0.62, 0.050, 0.045)); k.lathe(PackedVector2Array([Vector2(0.245, 0.16), Vector2(0.245, 1.32), Vector2(0.29, 1.35), Vector2(0.29, 1.41), Vector2(0.25, 1.46), Vector2(0.12, 1.53), Vector2(0, 1.55)]), Vector3.ZERO, 16)
	k.use(S.METAL, S.OWN, Color(0.86, 0.66, 0.22)); k.lathe(PackedVector2Array([Vector2(0.250, 1.02), Vector2(0.250, 1.045)]), Vector3.ZERO, 16); k.lathe(PackedVector2Array([Vector2(0.250, 1.27), Vector2(0.250, 1.30)]), Vector3.ZERO, 16)
	k.use(S.METAL, S.OWN, Color(0.012, 0.012, 0.012)); k.block(Vector3(-0.14, 1.12, -0.262), Vector3(0.14, 1.155, -0.225)); k.use(S.METAL, S.OWN, Color(0.62, 0.050, 0.045)); k.block(Vector3(-0.16, 1.16, -0.285), Vector3(0.16, 1.18, -0.22)); k.use(S.PALE, S.OWN, Color(0.90, 0.88, 0.80)); k.block(Vector3(-0.09, 0.78, -0.252), Vector3(0.09, 0.98, -0.235)); k.hard(Vector3(-0.25, 0, -0.25), Vector3(0.25, 1.5, 0.25))


static func news(k: MuseKit, dice: RandomNumberGenerator) -> void:
	var was := k.xf; var tones := [Color(0.62, 0.10, 0.07), Color(0.08, 0.22, 0.46), Color(0.82, 0.55, 0.08), Color(0.10, 0.34, 0.20), Color(0.86, 0.85, 0.80)]
	for i in 3:
		k.xf = was * Transform3D(Basis(Vector3.UP, PI + dice.randf_range(-0.05, 0.05)), Vector3((i - 1) * 0.52, 0, dice.randf_range(-0.03, 0.03))); k.use(S.METAL, S.OWN, tones[dice.randi_range(0, 4)]); k.block(Vector3(-0.23, 0.30, -0.20), Vector3(0.23, 1.02, 0.20)); k.quad(Vector3(-0.23, 1.02, 0.20), Vector3(0.23, 1.02, 0.20), Vector3(0.23, 1.10, -0.20), Vector3(-0.23, 1.10, -0.20)); k.quad(Vector3(0.23, 1.02, 0.20), Vector3(0.23, 1.02, -0.20), Vector3(0.23, 1.10, -0.20), Vector3(0.23, 1.10, -0.20)); k.quad(Vector3(-0.23, 1.02, -0.20), Vector3(-0.23, 1.02, 0.20), Vector3(-0.23, 1.10, -0.20), Vector3(-0.23, 1.10, -0.20)); k.face(Vector3(0.23, 1.02, -0.20), Vector3(-0.46, 0, 0), Vector3(0, 0.08, 0))
		k.use(S.METAL, S.OWN, Color(0.03, 0.03, 0.03)); for x: float in [-0.18, 0.18]: for z: float in [-0.15, 0.15]: k.bar(Vector3(x, 0, z), Vector3(x, 0.30, z), 0.035)
		k.shop = dice.randi_range(0, MuseTrades.ALL.size() - 1); k.board(Vector3(-0.17, 0.54, 0.204), Vector3(0.34, 0, 0), Vector3(0, 0.40, 0), MuseShops.BILL, 0.12); k.shop = -1; k.use(S.METAL, S.OWN, Color(0.7, 0.7, 0.7)); k.bar(Vector3(-0.10, 0.45, 0.23), Vector3(0.10, 0.45, 0.23), 0.022)
	k.xf = was; k.hard(Vector3(-0.77, 0, -0.22), Vector3(0.77, 1.05, 0.22))


static func rack(k: MuseKit, dice: RandomNumberGenerator) -> void:
	k.use(S.METAL, S.OWN, Color(0.40, 0.41, 0.42)); for x: float in [-0.8, 0.0, 0.8]: k.wire([Vector3(x, 0, -0.32), Vector3(x, 0.70, -0.32), Vector3(x, 0.82, -0.20), Vector3(x, 0.82, 0.20), Vector3(x, 0.70, 0.32), Vector3(x, 0, 0.32)], 0.045)
	var was := k.xf; for x: float in [-0.68, 0.12, 0.92]: if dice.randf() < 0.62: k.xf = was * Transform3D(Basis(Vector3.UP, PI * 0.5 + dice.randf_range(-0.10, 0.10)) * Basis(Vector3.RIGHT, 0.10), Vector3(x, 0, 0)); bicycle(k, Color.from_hsv(dice.randf(), 0.75, 0.55))
	k.xf = was; k.hard(Vector3(-0.95, 0, -0.5), Vector3(1.05, 0.95, 0.5))


## From left (its back wheel) to right.
static func bicycle(k: MuseKit, tone: Color) -> void:
	var a := Vector3(-0.50, 0.33, 0); var b := Vector3(0.52, 0.33, 0); var n := 14
	for c: Vector3 in [a, b]:
		k.use(S.METAL, S.OWN, Color(0.025, 0.025, 0.025)); for i in n: var u := TAU * i / n; var v := TAU * (i + 1) / n; k.bar(c + Vector3(cos(u), sin(u), 0) * 0.32, c + Vector3(cos(v), sin(v), 0) * 0.32, 0.034)
		k.use(S.METAL, S.OWN, Color(0.62, 0.62, 0.62)); for i in 5: var u := PI * i / 5.0; k.bar(c + Vector3(cos(u), sin(u), 0) * 0.30, c - Vector3(cos(u), sin(u), 0) * 0.30, 0.006)
	var seat := Vector3(-0.16, 0.82, 0); var head := Vector3(0.36, 0.80, 0); var foot := Vector3(-0.06, 0.30, 0); k.use(S.METAL, S.OWN, tone); for q: Array in [[a, foot], [a, seat + Vector3(0.02, -0.12, 0)], [foot, seat], [seat + Vector3(0.03, -0.14, 0), head], [foot, head + Vector3(0.02, -0.10, 0)], [head + Vector3(-0.02, 0.08, 0), b]]: k.bar(q[0], q[1], 0.030)
	k.use(S.METAL, S.OWN, Color(0.05, 0.04, 0.035)); k.block(seat + Vector3(-0.15, 0.04, -0.07), seat + Vector3(0.12, 0.10, 0.07)); k.bar(seat, seat + Vector3(0, 0.05, 0), 0.026); k.bar(head + Vector3(-0.02, 0.08, 0), head + Vector3(-0.03, 0.20, 0), 0.026); k.bar(head + Vector3(-0.05, 0.21, -0.26), head + Vector3(-0.05, 0.21, 0.26), 0.028); k.lathe(PackedVector2Array([Vector2(0.02, -0.01), Vector2(0.09, 0.0), Vector2(0.02, 0.01)]), foot, 8)


static func planter(k: MuseKit, dice: RandomNumberGenerator) -> void:
	k.use(S.SMOOTH, S.OWN, Color(0.60, 0.575, 0.535)); k.block(Vector3(-0.85, 0.05, -0.32), Vector3(0.85, 0.52, 0.32), MuseKit.U); k.block(Vector3(-0.90, 0.52, -0.37), Vector3(0.90, 0.60, 0.37)); k.use(S.SMOOTH, S.OWN, Color(0.30, 0.29, 0.28)); k.block(Vector3(-0.78, 0, -0.26), Vector3(0.78, 0.05, 0.26), MuseKit.U | MuseKit.T); k.use(S.DIRT, S.OWN, Color(0.17, 0.12, 0.09)); k.face(Vector3(-0.80, 0.605, 0.28), Vector3(1.60, 0, 0), Vector3(0, 0, -0.56)); MuseFronts._leaves(k, Vector3(-0.78, 0.60, -0.26), Vector3(0.78, 1.10, 0.26), dice, 70); k.hard(Vector3(-0.90, 0, -0.37), Vector3(0.90, 0.75, 0.37))


static func pot(k: MuseKit, dice: RandomNumberGenerator) -> void:
	k.use(S.SMOOTH, S.OWN, [Color(0.66, 0.35, 0.23), Color(0.16, 0.17, 0.18), Color(0.70, 0.67, 0.60)][dice.randi_range(0, 2)]); k.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.21, 0.36), Vector2(0.24, 0.37), Vector2(0.24, 0.43), Vector2(0.19, 0.43), Vector2(0.0, 0.40)]), Vector3.ZERO, 12); MuseFronts._leaves(k, Vector3(-0.17, 0.40, -0.17), Vector3(0.17, 0.95, 0.17), dice, 26); k.hard(Vector3(-0.2, 0, -0.2), Vector3(0.2, 0.6, 0.2))


static func a_board(k: MuseKit, trade: int) -> void:
	var was := k.xf; k.shop = trade
	for s: float in [0.0, PI]: k.xf = was * Transform3D(Basis(Vector3.UP, s), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 0, 0.23)); k.use(S.GRAIN, S.OWN, Color(0.34, 0.20, 0.11)); k.block(Vector3(-0.29, 0, -0.022), Vector3(0.29, 0.96, 0.0)); k.board(Vector3(-0.245, 0.10, 0.004), Vector3(0.49, 0, 0), Vector3(0, 0.80, 0), MuseShops.CARD, 0.10)
	k.shop = -1; k.xf = was; k.hard(Vector3(-0.28, 0, -0.20), Vector3(0.28, 0.93, 0.20))


## A round pillar for posters, as in the old cities of Europe.
static func column_(k: MuseKit, dice: RandomNumberGenerator) -> void:
	k.use(S.SMOOTH, S.OWN, Color(0.42, 0.41, 0.39)); k.lathe(PackedVector2Array([Vector2(0.66, 0), Vector2(0.66, 0.26), Vector2(0.60, 0.30)]), Vector3.ZERO, 16); k.use(S.PAINT, S.OWN, Color(0.10, 0.22, 0.19)); k.lathe(PackedVector2Array([Vector2(0.58, 0.30), Vector2(0.58, 2.62), Vector2(0.70, 2.68), Vector2(0.70, 2.80), Vector2(0.62, 2.88), Vector2(0.40, 3.12), Vector2(0.10, 3.28), Vector2(0.05, 3.42), Vector2(0, 3.55)]), Vector3.ZERO, 16)
	var was := k.xf; var n := 6
	for i in n: k.shop = dice.randi_range(0, MuseTrades.ALL.size() - 1); for m in 4: var a := TAU * (i + (m + 0.5) / 4.0 * 0.86) / n; var step_ := TAU / n * 0.86 / 4.0; var w := 2.0 * 0.592 * tan(step_ * 0.5); k.xf = was * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO); var r := MuseShops.BILL; k.board(Vector3(-w * 0.5, 0.55, 0.592), Vector3(w, 0, 0), Vector3(0, 1.85, 0), Rect2(r.position.x + r.size.x * m / 4.0, r.position.y, r.size.x / 4.0, r.size.y), 0.10)
	k.shop = -1; k.xf = was; k.hard(Vector3(-0.5, 0, -0.5), Vector3(0.5, 3.2, 0.5))


static func dumpster(k: MuseKit, dice: RandomNumberGenerator) -> void:
	var tone: Color = [Color(0.07, 0.24, 0.17), Color(0.10, 0.20, 0.34), Color(0.33, 0.12, 0.07)][dice.randi_range(0, 2)]; k.use(S.SHUTTER, S.OWN, tone); k.quad(Vector3(-0.85, 0.16, 0.42), Vector3(0.85, 0.16, 0.42), Vector3(0.92, 1.10, 0.60), Vector3(-0.92, 1.10, 0.60)); k.quad(Vector3(0.85, 0.16, -0.50), Vector3(-0.85, 0.16, -0.50), Vector3(-0.92, 1.32, -0.55), Vector3(0.92, 1.32, -0.55)); k.use(S.METAL, S.OWN, tone)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * 0.85, 0.16, 0.42); var b := Vector3(s * 0.85, 0.16, -0.50); var c := Vector3(s * 0.92, 1.32, -0.55); var e := Vector3(s * 0.92, 1.10, 0.60)
		if s > 0.0: k.quad(a, b, c, e)
		else: k.quad(b, a, e, c)
	k.use(S.METAL, S.OWN, tone.darkened(0.25)); for y: float in [0.5, 0.92]: k.bar(Vector3(-0.90, y, 0.50 + y * 0.08), Vector3(0.90, y, 0.50 + y * 0.08), 0.05)
	k.use(S.PAINT, S.OWN, Color(0.05, 0.05, 0.055)); for q: Array in [[-0.94, -0.01, 0.03], [0.01, 0.94, 0.16]]: k.bar(Vector3((q[0] + q[1]) * 0.5, 1.34 + q[2], -0.55), Vector3((q[0] + q[1]) * 0.5, 1.12 + q[2] * 0.3, 0.63), q[1] - q[0], 0.035)
	k.use(S.METAL, S.OWN, Color(0.03, 0.03, 0.03)); for x: float in [-0.7, 0.7]: for z: float in [-0.35, 0.32]: k.block(Vector3(x - 0.03, 0, z - 0.08), Vector3(x + 0.03, 0.16, z + 0.08))
	k.hard(Vector3(-0.92, 0, -0.55), Vector3(0.92, 1.25, 0.60))
