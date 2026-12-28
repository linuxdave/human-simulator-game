class_name MuseFronts extends RefCounted
## The house fronts of the city above the shops (those are in MuseShops): ten ways to build one. Each comes in the few widths that a block needs, near and plain, and is laid once;
## the streets are made of copies in different colours.
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
const HALL := 4.35				# how high a shop floor is, up to the first row of windows
## wall: what it is made of. fh: how high a floor is. bay: how far apart the windows are. win: wide, high, above the floor. sash, head, sill, top: how these are made. deep: how far the panes sit in the wall.
const DESIGNS := {
	"walkup": { "wall": S.BRICK, "fh": 3.30, "bay": 1.95, "win": [1.05, 1.90, 0.72], "sash": "two", "head": "lintel", "top": "tin", "deep": 0.20, "cooler": 0.30, "escape": true },
	"clinker": { "wall": S.CLINKER, "fh": 3.35, "bay": 2.1, "win": [1.15, 1.95, 0.75], "sash": "six", "head": "round", "top": "step", "deep": 0.22, "band": true, "box": 0.35 },
	"palais": { "wall": S.BLOCKS, "fh": 3.65, "bay": 2.15, "win": [1.20, 2.55, 0.30], "sash": "french", "head": "crown", "top": "mansard", "deep": 0.28, "band": true, "quoins": true, "rail": true },
	"loft": { "wall": S.PAINT, "fh": 3.75, "bay": 2.05, "win": [1.72, 2.65, 0.62], "sash": "loft", "head": "none", "top": "iron", "deep": 0.30, "columns": true },
	"plaster": { "wall": S.STUCCO, "fh": 3.05, "bay": 2.15, "win": [1.05, 1.55, 0.92], "sash": "cross", "head": "frame", "top": "eaves", "deep": 0.18, "shutters": true, "box": 0.75 },
	"deco": { "wall": S.PALE, "fh": 3.40, "bay": 1.80, "win": [1.12, 2.05, 0.66], "sash": "strip", "head": "none", "top": "tiers", "deep": 0.26, "piers": true },
	"modern": { "wall": S.GRAIN, "fh": 3.40, "bay": 3.2, "win": [2.62, 2.62, 0.38], "sash": "wide", "head": "box", "top": "slab", "deep": 0.34, "glass_rail": true },
	"gable": { "wall": S.BRICK, "fh": 3.15, "bay": 1.85, "win": [1.02, 1.85, 0.68], "sash": "six", "head": "brick", "top": "gable", "deep": 0.18, "anchors": true, "box": 0.25 },
	"store": { "wall": S.CLINKER, "fh": 3.90, "bay": 2.35, "win": [1.55, 2.35, 0.85], "sash": "loft", "head": "round", "top": "store", "deep": 0.26, "hoist": true },
	"college": { "wall": S.ASHLAR, "fh": 3.70, "bay": 2.25, "win": [1.25, 2.55, 0.60], "sash": "lead", "head": "point", "top": "battle", "deep": 0.30, "band": true, "quoins": true },
}


## The floors above the shop: a front w wide with so many of them. ends: more than 0.5 where the house goes on round a corner, 1 for a right angle, less for a blunt one: so far the ledges reach on, for what they stand out.
static func lay(design: String, w: float, floors: int, ends: Vector2, far: bool) -> MuseKit:
	var k := MuseKit.new(); k.far = far; into(k, design, w, floors, ends); return k
static func into(k: MuseKit, design: String, w: float, floors: int, ends: Vector2) -> void: var dice := RandomNumberGenerator.new(); dice.seed = hash([design, w, floors, ends]); _above(k, -w * 0.5, w * 0.5, { "d": DESIGNS[design], "design": design, "dice": dice, "ends": ends, "w": w, "floors": floors })


static func height(design: String, floors: int) -> float: return HALL + floors * float(DESIGNS[design].fh) + { "tin": 1.05, "step": 1.05, "mansard": 0.75, "iron": 0.95, "eaves": 0.42, "tiers": 1.25, "slab": 0.75, "gable": 0.35, "store": 0.80, "battle": 1.10 }[DESIGNS[design].top]


# ---- the floors above ----------------------------------------------------------------------------------------------------
static func _above(k: MuseKit, x0: float, x1: float, q: Dictionary) -> void:
	var d: Dictionary = q.d; var floors: int = q.floors; var fh: float = d.fh; var top := HALL + floors * fh; var end := height(q.design, floors); var w := x1 - x0; var ends: Vector2 = q.ends; var dice: RandomNumberGenerator = q.dice; var mm := ends
	var n := maxi(roundi((w - 0.5) / float(d.bay)), 1); var step := w / n; var ww: float = minf(d.win[0], step - 0.42); var wh: float = d.win[1]; var up: float = d.win[2]; var xs := []; var ys := []; var mid := []
	for i in n: var cx := x0 + step * (i + 0.5); mid.append(cx); xs.append([cx - ww * 0.5, cx + ww * 0.5])
	for i in floors: ys.append([HALL + i * fh + up, HALL + i * fh + up + wh])
	k.use(d.wall, S.WALL); k.wall(x0, x1, HALL, end, xs, ys); k.hard(Vector3(x0, HALL, -1.5), Vector3(x1, top if String(d.top) not in ["mansard", "eaves", "gable"] else end, 0.0)); if String(d.top) not in ["mansard", "eaves", "gable"]: k.hard(Vector3(x0, top, -0.30), Vector3(x1, end, 0.0))
	if ends.x < 0.5: k.face(Vector3(x0, HALL, -0.6), Vector3(0, 0, 0.6), Vector3(0, end - HALL, 0))		# its cheeks, where the neighbour stands further back; on a corner the wall of the other front is there
	if ends.y < 0.5: k.face(Vector3(x1, HALL, 0.0), Vector3(0, 0, -0.6), Vector3(0, end - HALL, 0))
	for f in floors:
		for i in n: _window(k, mid[i], ys[f][0], ww, wh, q, i, f)
	if k.far: _far_top(k, x0, x1, top, end, q); return
	if d.get("band", false):
		for f in range(1, floors): k.use(S.SMOOTH, S.TRIM); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.02), Vector2(0.07, 0.10), Vector2(0.10, 0.12), Vector2(0.10, 0.17), Vector2(0, 0.20)]), x0, x1, HALL + f * fh - 0.02, 0.0, mm.x, mm.y)
	if d.get("quoins", false) or ends != Vector2.ZERO and d.wall in [S.BRICK, S.CLINKER, S.STUCCO]:
		k.use(S.SMOOTH, S.TRIM)
		for s: float in [0.0, 1.0]:
			if ends[int(s)] < 0.5 and not d.get("quoins", false): continue
			var y := HALL + 0.02; var odd := false; var x: float = x0 if s == 0.0 else x1; var side := 1.0 if s == 0.0 else -1.0
			while y < top - 0.3: var long := 0.42 if odd else 0.26; var a := x - (0.05 * side * ends[int(s)] if ends[int(s)] > 0.5 else 0.0); k.block(Vector3(minf(a, x + long * side), y, 0), Vector3(maxf(a, x + long * side), y + 0.33, 0.05), MuseKit.K); y += 0.36; odd = not odd
	if d.get("piers", false):		# upright ribs that run up between the windows, in three steps
		for i in n + 1:
			var cx := x0 + step * i; var a := maxf(cx - 0.19, x0); var b := minf(cx + 0.19, x1); k.use(S.PALE, S.WALL, Color(1.06, 1.06, 1.06)); k.block(Vector3(a, HALL - 0.02, 0), Vector3(b, top + 0.1, 0.16), MuseKit.K | MuseKit.U); k.block(Vector3(maxf(cx - 0.09, x0), HALL - 0.02, 0.16), Vector3(minf(cx + 0.09, x1), top + 0.55, 0.26), MuseKit.K | MuseKit.U); k.use(S.METAL, S.OWN, Color(0.86, 0.68, 0.34)); k.block(Vector3(maxf(cx - 0.05, x0), top + 0.10, 0.26), Vector3(minf(cx + 0.05, x1), top + 0.95, 0.31), MuseKit.K)
	if d.get("columns", false):		# slim iron columns, and a beam over every floor
		for f in floors:
			var y := HALL + f * fh
			for i in n + 1:
				var cx := clampf(x0 + step * i, x0 + 0.12, x1 - 0.12); k.use(S.PAINT, S.WALL, Color(1.05, 1.05, 1.05)); k.block(Vector3(cx - 0.12, y, 0), Vector3(cx + 0.12, y + 0.55, 0.13), MuseKit.K); k.lathe(PackedVector2Array([Vector2(0.095, 0.55), Vector2(0.105, 0.60), Vector2(0.078, 0.66), Vector2(0.070, 2.75), Vector2(0.10, 2.80), Vector2(0.085, 2.86), Vector2(0.13, 3.02), Vector2(0.13, 3.10)]), Vector3(cx, y, 0.06), 8, -PI * 0.5, PI * 0.5)
			k.use(S.PAINT, S.WALL, Color(1.0, 1.0, 1.0)); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0), Vector2(0.10, 0.16), Vector2(0.15, 0.19), Vector2(0.15, 0.33), Vector2(0.22, 0.40), Vector2(0.27, 0.48), Vector2(0.27, 0.55), Vector2(0, 0.60)]), x0, x1, y + 3.12, 0.0, mm.x, mm.y)
	if d.get("anchors", false):		# the iron ends of the beams
		k.use(S.METAL, S.OWN, Color(0.13, 0.13, 0.14))
		for f in floors: for i in n + 1: var cx := clampf(x0 + step * i, x0 + 0.16, x1 - 0.16); var y := HALL + f * fh + 0.14; k.bar(Vector3(cx - 0.10, y - 0.16, 0.02), Vector3(cx + 0.10, y + 0.16, 0.02), 0.035); k.bar(Vector3(cx + 0.10, y - 0.16, 0.02), Vector3(cx - 0.10, y + 0.16, 0.02), 0.035)
	if d.get("escape", false) and w > 6.0: _escape(k, mid[n / 2] if n % 2 == 1 else mid[n / 2] - step * 0.5, step, q)
	if d.get("hoist", false):		# a beam with a hook over the loading doors
		var y := top - 0.15; k.use(S.METAL, S.OWN, Color(0.16, 0.18, 0.20)); k.block(Vector3(-0.09, y, 0), Vector3(0.09, y + 0.20, 1.25), MuseKit.K); k.bar(Vector3(0, y - 0.55, 0.18), Vector3(0, y, 1.05), 0.07); k.lathe(PackedVector2Array([Vector2(0.0, -0.11), Vector2(0.11, -0.08), Vector2(0.11, 0.08), Vector2(0, 0.11)]), Vector3(0, y - 0.16, 1.12), 10); k.bar(Vector3(0, y - 1.25, 1.12), Vector3(0, y - 0.1, 1.12), 0.018); k.wire([Vector3(0, y - 1.25, 1.12), Vector3(0.07, y - 1.35, 1.12), Vector3(0.0, y - 1.44, 1.12), Vector3(-0.07, y - 1.36, 1.12)], 0.028)
	if ends.x < 0.5: _pipe(k, x0 + 0.13, HALL, top)
	_top(k, x0, x1, top, end, q)


static func _window(k: MuseKit, cx: float, y: float, w: float, h: float, q: Dictionary, i: int, f: int) -> void:
	var d: Dictionary = q.d; var dice: RandomNumberGenerator = q.dice; var x0 := cx - w * 0.5; var x1 := cx + w * 0.5; var a := dice.randi_range(1, 250); var b := (i * 37 + f * 91 + 11) % 251
	if k.far:
		k.pane(cx, y + h * 0.5, w, h, 0.02, a, b); k.use(S.SMOOTH, S.TRIM); k.face(Vector3(x0 - 0.12, y - 0.10, 0.06), Vector3(w + 0.24, 0, 0), Vector3(0, 0.10, 0)); k.face(Vector3(x0 - 0.12, y + h, 0.05), Vector3(w + 0.24, 0, 0), Vector3(0, 0.18, 0))
		k.use(S.PAINT, S.WOOD); k.face(Vector3(cx - 0.03, y, 0.03), Vector3(0.06, 0, 0), Vector3(0, h, 0)); k.face(Vector3(x0, y + h * 0.5 - 0.03, 0.03), Vector3(w, 0, 0), Vector3(0, 0.06, 0)); return
	var deep: float = d.deep; var head: String = d.head; var rise := w * 0.20 if head == "round" else 0.0; var z := -deep; k.use(d.wall if d.wall != S.GRAIN else S.METAL, S.WALL if d.wall != S.GRAIN else S.OWN, Color.WHITE if d.wall != S.GRAIN else Color(0.12, 0.13, 0.14)); k.reveal(x0, x1, y, y + h, 0.0, deep, rise > 0.0)
	if rise > 0.0: k.arch(cx, w * 0.5, rise, y + h - rise, y + h, 0.0, deep, 8)
	k.pane(cx, y + h * 0.5, w, h, z + 0.012, a, b); _sash(k, x0, x1, y, y + h, z, String(d.sash), q)
	match head:
		"lintel": k.use(S.SMOOTH, S.TRIM); k.block(Vector3(x0 - 0.16, y + h, 0), Vector3(x1 + 0.16, y + h + 0.24, 0.05), MuseKit.K); k.block(Vector3(x0 - 0.19, y + h + 0.24, 0), Vector3(x1 + 0.19, y + h + 0.30, 0.09), MuseKit.K)
		"brick", "round":
			k.use(d.wall, S.WALL, Color(0.86, 0.84, 0.82), 0.0, true)
			if rise > 0.0: k.ring(cx, w * 0.5, rise, y + h - rise, 0.24, 0.0, 0.03, 9); k.use(S.SMOOTH, S.TRIM); k.quad(Vector3(cx - 0.09, y + h - 0.03, 0.07), Vector3(cx + 0.09, y + h - 0.03, 0.07), Vector3(cx + 0.13, y + h + 0.32, 0.09), Vector3(cx - 0.13, y + h + 0.32, 0.09))
			else: k.block(Vector3(x0 - 0.12, y + h, 0), Vector3(x1 + 0.12, y + h + 0.23, 0.025), MuseKit.K)
		"frame": k.use(S.SMOOTH, S.TRIM); k.block(Vector3(x0 - 0.13, y - 0.02, 0), Vector3(x0, y + h, 0.045), MuseKit.K | MuseKit.R); k.block(Vector3(x1, y - 0.02, 0), Vector3(x1 + 0.13, y + h, 0.045), MuseKit.K | MuseKit.L); k.block(Vector3(x0 - 0.13, y + h, 0), Vector3(x1 + 0.13, y + h + 0.15, 0.045), MuseKit.K)
		"crown":		# a stone frame; above it a little roof, by turns pointed and flat, on two consoles
			k.use(S.SMOOTH, S.TRIM); k.block(Vector3(x0 - 0.17, y - 0.02, 0), Vector3(x0, y + h, 0.07), MuseKit.K | MuseKit.R); k.block(Vector3(x1, y - 0.02, 0), Vector3(x1 + 0.17, y + h, 0.07), MuseKit.K | MuseKit.L); k.block(Vector3(x0 - 0.17, y + h, 0), Vector3(x1 + 0.17, y + h + 0.20, 0.08), MuseKit.K)
			if f < int(q.floors) - 1:
				for s: float in [-1.0, 1.0]: k.block(Vector3(cx + s * (w * 0.5 + 0.09) - 0.07, y + h - 0.02, 0.07), Vector3(cx + s * (w * 0.5 + 0.09) + 0.07, y + h + 0.22, 0.18), MuseKit.K)
				k.mould(PackedVector2Array([Vector2(0.08, 0), Vector2(0.18, 0.02), Vector2(0.20, 0.08), Vector2(0.24, 0.10), Vector2(0.24, 0.15), Vector2(0.0, 0.17)]), x0 - 0.22, x1 + 0.22, y + h + 0.20, 0.0)
				if (i + f) % 2 == 0:
					var p0 := Vector3(x0 - 0.22, y + h + 0.37, 0.10); var p1 := Vector3(x1 + 0.22, y + h + 0.37, 0.10); var p2 := Vector3(cx, y + h + 0.72, 0.10); k.quad(p0, p1, p2, p2); k.bar(p0 + Vector3(0, 0, 0.05), p2 + Vector3(0, 0.03, 0.05), 0.20, 0.07); k.bar(p1 + Vector3(0, 0, 0.05), p2 + Vector3(0, 0.03, 0.05), 0.20, 0.07)
			else: k.block(Vector3(cx - 0.10, y + h, 0.08), Vector3(cx + 0.10, y + h + 0.30, 0.15), MuseKit.K)
		"box": k.use(S.METAL, S.OWN, Color(0.10, 0.11, 0.12)); k.block(Vector3(x0 - 0.09, y - 0.09, 0.0), Vector3(x0, y + h + 0.09, 0.22), MuseKit.K); k.block(Vector3(x1, y - 0.09, 0.0), Vector3(x1 + 0.09, y + h + 0.09, 0.22), MuseKit.K); k.block(Vector3(x0, y + h, 0.0), Vector3(x1, y + h + 0.09, 0.22), MuseKit.K | MuseKit.L | MuseKit.R); k.block(Vector3(x0, y - 0.09, 0.0), Vector3(x1, y, 0.22), MuseKit.K | MuseKit.L | MuseKit.R)
		"point":		# a pointed drip stone over a window with a stone cross
			k.use(S.SMOOTH, S.TRIM); k.block(Vector3(x0 - 0.13, y - 0.02, 0), Vector3(x0, y + h, 0.05), MuseKit.K | MuseKit.R); k.block(Vector3(x1, y - 0.02, 0), Vector3(x1 + 0.13, y + h, 0.05), MuseKit.K | MuseKit.L); k.wire([Vector3(x0 - 0.22, y + h - 0.35, 0.07), Vector3(x0 - 0.22, y + h + 0.02, 0.07), Vector3(cx, y + h + 0.42, 0.09), Vector3(x1 + 0.22, y + h + 0.02, 0.07), Vector3(x1 + 0.22, y + h - 0.35, 0.07)], 0.11); k.quad(Vector3(x0 - 0.13, y + h, 0.03), Vector3(x1 + 0.13, y + h, 0.03), Vector3(cx, y + h + 0.36, 0.03), Vector3(cx, y + h + 0.36, 0.03))
	if d.get("rail", false):		# a full window, with an iron rail before it
		_railing(k, Vector3(x0 - 0.05, y, 0.17), Vector3(x1 + 0.05, y, 0.17), 0.88, 0.11, true); k.use(S.SMOOTH, S.TRIM); k.block(Vector3(x0 - 0.24, y - 0.13, 0), Vector3(x1 + 0.24, y - 0.02, 0.24), MuseKit.K)
	elif d.get("glass_rail", false): k.use(S.METAL, S.OWN, Color(0.62, 0.64, 0.66)); k.bar(Vector3(x0, y + 0.98, 0.12), Vector3(x1, y + 0.98, 0.12), 0.05); k.glass(Vector3(x0, y + 0.02, 0.12), Vector3(w, 0, 0), Vector3(0, 0.93, 0))
	elif head != "box": k.use(S.SMOOTH, S.TRIM); k.block(Vector3(x0 - 0.13, y - 0.11, 0), Vector3(x1 + 0.13, y, 0.12), MuseKit.K); k.block(Vector3(x0 - 0.05, y - 0.17, 0), Vector3(x1 + 0.05, y - 0.11, 0.06), MuseKit.K | MuseKit.T)
	if d.get("shutters", false):
		for s: float in [-1.0, 1.0]:
			var sx := cx + s * (w * 0.5 + 0.13 + w * 0.25); var sw := w * 0.5 - 0.02; k.use(S.PAINT, S.WOOD); k.block(Vector3(sx - sw * 0.5, y, 0.03), Vector3(sx + sw * 0.5, y + h, 0.075), MuseKit.K); k.use(S.BOARDS, S.WOOD, Color(0.8, 0.8, 0.8))
			for m in 2: k.face(Vector3(sx - sw * 0.5 + 0.06, y + 0.07 + m * h * 0.5, 0.078), Vector3(sw - 0.12, 0, 0), Vector3(0, h * 0.5 - 0.12, 0))
	if d.get("piers", false) and f > 0:		# metal panels between the floors, with a zigzag
		var y0 := y - float(d.fh) + h + 0.02; k.use(S.METAL, S.OWN, Color(0.16, 0.30, 0.29)); k.block(Vector3(x0 - 0.02, y0, 0.0), Vector3(x1 + 0.02, y - 0.18, 0.03), MuseKit.K); k.use(S.METAL, S.OWN, Color(0.86, 0.68, 0.34)); var m := 4; var yy := (y0 + y - 0.18) * 0.5; var pts := []
		for j in m * 2 + 1: pts.append(Vector3(x0 + 0.06 + (w - 0.12) * j / (m * 2.0), yy + (0.18 if j % 2 == 0 else -0.18), 0.05))
		k.wire(pts, 0.045)
	var luck := dice.randf()
	if luck < float(d.get("cooler", 0.0)) and not d.get("escape_at", -1) == i: _cooler(k, cx, y, w)
	elif luck > 1.0 - float(d.get("box", 0.0)): _flower_box(k, x0 + 0.03, x1 - 0.03, y - 0.02, 0.06, dice)


## The woodwork of a window, a little in front of the pane.
static func _sash(k: MuseKit, x0: float, x1: float, y0: float, y1: float, z: float, kind: String, _q: Dictionary) -> void:
	var w := x1 - x0; var cx := (x0 + x1) * 0.5; var h := y1 - y0; var o := 0.055; var own := Color(0.10, 0.11, 0.12); var by := S.WOOD; var mat := S.PAINT
	if kind in ["loft", "wide", "strip"]: by = S.OWN; mat = S.METAL; o = 0.045
	var tone := own if by == S.OWN else Color.WHITE
	if kind == "strip": tone = Color(0.20, 0.26, 0.26)
	k.use(mat, by, tone); var f := z + 0.075
	k.block(Vector3(x0, y0, z), Vector3(x0 + o, y1, f), MuseKit.K | MuseKit.L); k.block(Vector3(x1 - o, y0, z), Vector3(x1, y1, f), MuseKit.K | MuseKit.R); k.block(Vector3(x0 + o, y1 - o, z), Vector3(x1 - o, y1, f), MuseKit.K | MuseKit.T | MuseKit.L | MuseKit.R); k.block(Vector3(x0 + o, y0, z), Vector3(x1 - o, y0 + o * 1.4, f), MuseKit.K | MuseKit.U | MuseKit.L | MuseKit.R)
	var up := []; var over := []; var thin := 0.022
	match kind:
		"two": over = [0.5]; up = [[0.5, 0.5, 1.0], [0.5, 0.0, 0.5]]
		"six": over = [0.5, 0.75]; up = [[0.333, 0.5, 1.0], [0.667, 0.5, 1.0], [0.5, 0.0, 0.5]]
		"french": over = [0.72]; up = [[0.5, 0.0, 1.0]]; thin = 0.035
		"cross": over = [0.68]; up = [[0.5, 0.0, 1.0]]; thin = 0.032
		"loft": over = [0.25, 0.5, 0.75]; up = [[0.25, 0, 1], [0.5, 0, 1], [0.75, 0, 1]]; thin = 0.018
		"wide": over = []; up = [[0.34, 0, 1]]; thin = 0.028
		"strip": over = [0.2, 0.8]; up = [[0.5, 0, 1]]; thin = 0.02
		"lead": over = [0.62]; up = [[0.5, 0, 1]]; thin = 0.05
	for r: float in over: var t := 0.034 if kind in ["two", "six"] and r == 0.5 else thin; var y := y0 + h * r; k.block(Vector3(x0 + o, y - t, z), Vector3(x1 - o, y + t, f - (0.0 if r == 0.5 else 0.02)), MuseKit.K | MuseKit.L | MuseKit.R)
	for r: Array in up: var x := x0 + w * float(r[0]); k.block(Vector3(x - thin, y0 + h * float(r[1]), z), Vector3(x + thin, y0 + h * float(r[2]), f - 0.015), MuseKit.K | MuseKit.U | MuseKit.T)
	if kind == "lead":		# little panes in lead
		k.use(S.METAL, S.OWN, Color(0.22, 0.22, 0.22))
		for i in range(1, 8): var x := x0 + w * i / 8.0; if i != 4: k.face(Vector3(x - 0.006, y0, z + 0.03), Vector3(0.012, 0, 0), Vector3(0, h, 0))
		for i in range(1, 14): var y := y0 + h * i / 14.0; k.face(Vector3(x0, y - 0.006, z + 0.03), Vector3(w, 0, 0), Vector3(0, 0.012, 0))


## Upright bars between two rails.
static func _railing(k: MuseKit, a: Vector3, b: Vector3, h: float, gap := 0.12, curls := false) -> void:
	var d := b - a; var n := maxi(roundi(d.length() / gap), 1); k.use(S.METAL, S.OWN, Color(0.055, 0.058, 0.062)); var up := Vector3.UP; k.bar(a + up * h, b + up * h, 0.042, 0.03); k.bar(a + up * 0.09, b + up * 0.09, 0.026); if curls: k.bar(a + up * (h - 0.14), b + up * (h - 0.14), 0.02)
	for i in n + 1: var p := a + d * i / n; k.bar(p + up * 0.02, p + up * h, 0.030 if i in [0, n] else 0.016)
	if curls:
		for i in n: var p := a + d * (i + 0.5) / n + up * (h - 0.07); var e := d.normalized() * 0.045; k.wire([p - e, p + up * 0.045, p + e, p - up * 0.045, p - e], 0.012)


static func _cooler(k: MuseKit, cx: float, y: float, w: float) -> void:
	k.use(S.METAL, S.OWN, Color(0.72, 0.72, 0.69)); k.block(Vector3(cx - 0.33, y + 0.02, -0.16), Vector3(cx + 0.33, y + 0.44, 0.36), MuseKit.K | MuseKit.F); k.use(S.MESH, S.OWN, Color(0.42, 0.43, 0.43)); k.face(Vector3(cx - 0.33, y + 0.02, 0.36), Vector3(0.66, 0, 0), Vector3(0, 0.42, 0)); k.use(S.METAL, S.OWN, Color(0.62, 0.62, 0.60)); k.block(Vector3(cx - 0.33, y + 0.02, 0.36), Vector3(cx + 0.33, y + 0.07, 0.38), MuseKit.K); k.block(Vector3(cx - 0.33, y + 0.38, 0.36), Vector3(cx + 0.33, y + 0.44, 0.38), MuseKit.K)
	k.use(S.PAINT, S.WOOD); k.block(Vector3(cx - w * 0.5, y + 0.44, -0.16), Vector3(cx + w * 0.5, y + 0.52, -0.08), MuseKit.K); k.use(S.METAL, S.OWN, Color(0.20, 0.20, 0.20)); for s: float in [-0.24, 0.24]: k.bar(Vector3(cx + s, y - 0.28, 0.02), Vector3(cx + s, y + 0.02, 0.30), 0.03)


## Leaves and blossoms, every one a little square of its own.
static func _leaves(k: MuseKit, a: Vector3, b: Vector3, dice: RandomNumberGenerator, many := 26, bloom := -1.0) -> void:
	var hue := dice.randf() if bloom < 0.0 else bloom
	for i in many:
		var p := Vector3(dice.randf_range(a.x, b.x), dice.randf_range(a.y, b.y), dice.randf_range(a.z, b.z)); var s := dice.randf_range(0.05, 0.10); var x := Vector3(1, dice.randf_range(-0.5, 0.5), dice.randf_range(-0.6, 0.6)).normalized() * s; var y := Vector3(dice.randf_range(-0.4, 0.4), 0.8, dice.randf_range(-0.2, 0.9)).normalized() * s
		if i % 3 == 0 and hue < 2.0: k.use(S.SMOOTH, S.OWN, Color.from_hsv(fposmod(hue + dice.randf_range(-0.04, 0.04), 1.0), dice.randf_range(0.55, 0.85), 0.95)); x *= 0.6; y *= 0.6; p.z = b.z + 0.02
		else: k.use(S.SMOOTH, S.OWN, Color(dice.randf_range(0.16, 0.34), dice.randf_range(0.36, 0.52), 0.14))
		k.quad(p - x, p + y * -0.6, p + x, p + y); k.quad(p + x, p + y * -0.6, p - x, p + y)


static func _flower_box(k: MuseKit, x0: float, x1: float, y: float, z: float, dice: RandomNumberGenerator) -> void:
	k.use(S.PAINT, S.WOOD, Color(0.9, 0.9, 0.9)); k.block(Vector3(x0, y, z), Vector3(x1, y + 0.20, z + 0.22), MuseKit.K | MuseKit.T); k.use(S.DIRT); k.face(Vector3(x0, y + 0.18, z + 0.22), Vector3(x1 - x0, 0, 0), Vector3(0, 0, -0.22)); _leaves(k, Vector3(x0, y + 0.16, z + 0.02), Vector3(x1, y + 0.40, z + 0.24), dice, 24)


static func _pipe(k: MuseKit, x: float, y0: float, y1: float) -> void:
	k.use(S.METAL, S.OWN, Color(0.24, 0.25, 0.25)); k.lathe(PackedVector2Array([Vector2(0.05, y0 + 0.18), Vector2(0.05, y1 - 0.2)]), Vector3(x, 0, 0.09), 7, -PI * 0.6, PI * 0.6); k.block(Vector3(x - 0.125, y1 - 0.22, 0.01), Vector3(x + 0.125, y1 + 0.02, 0.21), MuseKit.K)
	var y := y0 + 1.004
	while y < y1 - 0.5: k.block(Vector3(x - 0.075, y, 0.0), Vector3(x + 0.075, y + 0.05, 0.16), MuseKit.K); y += 1.9
	k.bar(Vector3(x, y0 + 0.2, 0.09), Vector3(x, y0 + 0.04, 0.24), 0.09)


## Iron landings outside the windows, with steep stairs between them and a ladder that stops above everybody's head.
static func _escape(k: MuseKit, cx: float, step: float, q: Dictionary) -> void:
	var d: Dictionary = q.d; var iron := Color(0.060, 0.062, 0.066); var half := minf(step + 0.45, 1.95); var x0 := cx - half; var x1 := cx + half; var out := 1.02
	for f in int(q.floors):
		var y := HALL + f * float(d.fh) + 0.30; k.use(S.METAL, S.OWN, iron)
		for i in 9: var z := 0.05 + (out - 0.05) * i / 8.0; k.bar(Vector3(x0, y, z), Vector3(x1, y, z), 0.05 if i in [0, 8] else 0.035, 0.05)
		for x: float in [x0, x1, cx]: k.bar(Vector3(x, y - 0.03, 0.02), Vector3(x, y - 0.03, out), 0.05); k.bar(Vector3(x, y - 0.75, 0.03), Vector3(x, y - 0.05, out - 0.1), 0.045)
		k.hard(Vector3(x0, y - 0.04, 0.0), Vector3(x1, y + 0.03, out)); _railing(k, Vector3(x0, y, out), Vector3(x1, y, out), 0.95, 0.17); _railing(k, Vector3(x0, y, 0.05), Vector3(x0, y, out), 0.95, 0.17); _railing(k, Vector3(x1, y, 0.05), Vector3(x1, y, out), 0.95, 0.17)
		if f < int(q.floors) - 1:
			var side := 1.0 if f % 2 == 0 else -1.0; var a := Vector3(cx - side * (half - 0.35), y + 0.02, out - 0.32); var b := Vector3(cx + side * (half - 0.75), y + float(d.fh) - 0.02, out - 0.32); k.use(S.METAL, S.OWN, iron); for z: float in [-0.27, 0.27]: k.bar(a + Vector3(0, 0, z), b + Vector3(0, 0, z), 0.035, 0.11)
			for i in range(1, 12): var p := a.lerp(b, i / 12.0); k.box(p, Vector3(0.20, 0.03, 0.54), MuseKit.K)
	k.use(S.METAL, S.OWN, iron); var yy := HALL + 0.30; for z: float in [out - 0.42, out - 0.06]: k.bar(Vector3(x1 - 0.12, yy - 1.05, z), Vector3(x1 - 0.12, yy + 0.9, z), 0.035)
	for i in 6: k.bar(Vector3(x1 - 0.12, yy - 0.95 + i * 0.30, out - 0.42), Vector3(x1 - 0.12, yy - 0.95 + i * 0.30, out - 0.06), 0.026)


# ---- how a house ends above ------------------------------------------------------------------------------------------------
static func _console(k: MuseKit, x: float, y: float, h: float, out: float, w := 0.15) -> void:
	k.block(Vector3(x - w * 0.5, y + h * 0.55, 0), Vector3(x + w * 0.5, y + h, out), MuseKit.K); k.block(Vector3(x - w * 0.5, y + h * 0.22, 0), Vector3(x + w * 0.5, y + h * 0.55, out * 0.62), MuseKit.K | MuseKit.T); k.block(Vector3(x - w * 0.42, y, 0), Vector3(x + w * 0.42, y + h * 0.22, out * 0.34), MuseKit.K | MuseKit.T)


static func _top(k: MuseKit, x0: float, x1: float, top: float, end: float, q: Dictionary) -> void:
	var d: Dictionary = q.d; var m: Vector2 = q.ends; var w := x1 - x0; var dice: RandomNumberGenerator = q.dice
	match String(d.top):
		"tin":		# a pressed metal cornice on brackets
			k.use(S.PAINT, S.TRIM); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.06, 0.09), Vector2(0.03, 0.12), Vector2(0.03, 0.52), Vector2(0.12, 0.56), Vector2(0.38, 0.62), Vector2(0.44, 0.70), Vector2(0.44, 0.78), Vector2(0.54, 0.88), Vector2(0.54, 0.97), Vector2(0, 1.05)]), x0, x1, top, 0.0, m.x, m.y); var n := maxi(roundi(w / 0.95), 2)
			for i in n + 1: _console(k, clampf(x0 + w * i / n, x0 + 0.10, x1 - 0.10), top + 0.10, 0.50, 0.36)
			for i in n: k.block(Vector3(x0 + w * (i + 0.5) / n - 0.26, top + 0.19, 0.03), Vector3(x0 + w * (i + 0.5) / n + 0.26, top + 0.45, 0.07), MuseKit.K)
		"iron":
			k.use(S.PAINT, S.WALL); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0.02), Vector2(0.10, 0.34), Vector2(0.18, 0.40), Vector2(0.40, 0.46), Vector2(0.48, 0.58), Vector2(0.48, 0.68), Vector2(0.56, 0.78), Vector2(0.56, 0.86), Vector2(0, 0.95)]), x0, x1, top, 0.0, m.x, m.y); var n := maxi(roundi(w / 0.52), 2)
			for i in n + 1: _console(k, clampf(x0 + w * i / n, x0 + 0.07, x1 - 0.07), top + 0.06, 0.38, 0.30, 0.10)
			var c := (x0 + x1) * 0.5; k.block(Vector3(c - 0.95, top + 0.93, -0.25), Vector3(c + 0.95, top + 1.38, 0.10), MuseKit.U); k.quad(Vector3(c - 1.1, top + 1.38, 0.16), Vector3(c + 1.1, top + 1.38, 0.16), Vector3(c, top + 1.80, 0.16), Vector3(c, top + 1.80, 0.16)); k.quad(Vector3(c + 1.1, top + 1.38, -0.25), Vector3(c - 1.1, top + 1.38, -0.25), Vector3(c, top + 1.80, -0.25), Vector3(c, top + 1.80, -0.25)); k.quad(Vector3(c - 1.1, top + 1.38, -0.25), Vector3(c - 1.1, top + 1.38, 0.16), Vector3(c, top + 1.80, 0.16), Vector3(c, top + 1.80, -0.25)); k.quad(Vector3(c, top + 1.80, -0.25), Vector3(c, top + 1.80, 0.16), Vector3(c + 1.1, top + 1.38, 0.16), Vector3(c + 1.1, top + 1.38, -0.25))
		"step":		# brick teeth, and a wall with a stone on it that rises in the middle
			k.use(d.wall, S.WALL, Color(0.9, 0.88, 0.86)); var n := roundi(w / 0.30)
			for i in n: k.block(Vector3(x0 + w * (i + 0.25) / n, top + 0.12, 0), Vector3(x0 + w * (i + 0.75) / n, top + 0.34, 0.10), MuseKit.K)
			k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.12, 0.13), Vector2(0, 0.13)]), x0, x1, top + 0.34, 0.0, m.x, m.y); k.use(S.SMOOTH, S.TRIM); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0), Vector2(0.10, 0.10), Vector2(-0.30, 0.13)]), x0, x1, end - 0.02, 0.0, m.x, m.y); var c := (x0 + x1) * 0.5; k.use(d.wall, S.WALL); k.block(Vector3(c - 1.15, end, -0.30), Vector3(c + 1.15, end + 0.62, 0.02), MuseKit.U); k.use(S.SMOOTH, S.TRIM); k.block(Vector3(c - 1.25, end + 0.62, -0.36), Vector3(c + 1.25, end + 0.74, 0.09)); k.block(Vector3(c - 0.52, end + 0.10, 0.02), Vector3(c + 0.52, end + 0.52, 0.06), MuseKit.K)
		"mansard": _mansard(k, x0, x1, top, end, q)
		"eaves":
			k.use(S.SMOOTH, S.TRIM); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.08, 0.03), Vector2(0.10, 0.12), Vector2(0.20, 0.20), Vector2(0.20, 0.28), Vector2(0.30, 0.36), Vector2(0.30, 0.42), Vector2(0, 0.44)]), x0, x1, top, 0.0, m.x, m.y); k.use(S.SLATE, S.OWN, Color(0.62, 0.32, 0.22)); var e := 0.36
			k.quad(Vector3(x0 - e * m.x, end + 0.02, e), Vector3(x1 + e * m.y, end + 0.02, e), Vector3(x1 - 1.6 * m.y, end + 1.15, -1.6), Vector3(x0 + 1.6 * m.x, end + 1.15, -1.6)); k.use(S.METAL, S.OWN, Color(0.28, 0.30, 0.30)); k.bar(Vector3(x0 - e * m.x, end + 0.03, e + 0.05), Vector3(x1 + e * m.y, end + 0.03, e + 0.05), 0.12, 0.10)
			if m.x == 0.0: k.use(d.wall, S.WALL); k.quad(Vector3(x0, end, -1.6), Vector3(x0, end, e), Vector3(x0, end + 0.02, e), Vector3(x0, end + 1.15, -1.6))
			if m.y == 0.0: k.use(d.wall, S.WALL); k.quad(Vector3(x1, end, e), Vector3(x1, end, -1.6), Vector3(x1, end + 1.15, -1.6), Vector3(x1, end + 0.02, e))
		"tiers":		# steps towards the middle, each with a golden edge
			var c := (x0 + x1) * 0.5
			for i in 3: var h := 0.55 + 0.55 * i; var hw: float = w * [0.5, 0.34, 0.18][i]; k.use(S.PALE, S.WALL, Color(1.04, 1.04, 1.04)); k.block(Vector3(c - hw, end - 0.05, -0.35), Vector3(c + hw, end + h - 0.40, 0.03 + i * 0.05), MuseKit.U); k.use(S.METAL, S.OWN, Color(0.86, 0.68, 0.34)); k.block(Vector3(c - hw, end + h - 0.40, -0.36), Vector3(c + hw, end + h - 0.33, 0.07 + i * 0.05))
			k.use(S.METAL, S.OWN, Color(0.86, 0.68, 0.34)); for i in 7: var a := PI * (0.12 + 0.76 * i / 6.0); k.bar(Vector3(c + cos(a) * 0.16, end - 0.55 + sin(a) * 0.16, 0.22), Vector3(c + cos(a) * 0.72, end - 0.55 + sin(a) * 0.72, 0.22), 0.05)
		"slab":
			k.use(S.METAL, S.OWN, Color(0.10, 0.11, 0.12)); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.34, 0), Vector2(0.34, 0.16), Vector2(0, 0.16)]), x0, x1, top + 0.20, 0.0, m.x, m.y); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.06), Vector2(-0.3, 0.06)]), x0, x1, end, 0.0, m.x, m.y); k.use(S.DIRT); k.block(Vector3(x0 + 0.15, end, -0.55), Vector3(x1 - 0.15, end + 0.22, -0.06), MuseKit.U); _leaves(k, Vector3(x0 + 0.2, end + 0.2, -0.5), Vector3(x1 - 0.2, end + 0.65, -0.08), dice, 70, 2.5)
		"gable": _gable(k, x0, x1, top, end, q)
		"store":
			k.use(d.wall, S.WALL, Color(0.88, 0.86, 0.84)); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.08, 0.12), Vector2(0.16, 0.14), Vector2(0.16, 0.30), Vector2(0, 0.32)]), x0, x1, top + 0.10, 0.0, m.x, m.y); k.use(S.SMOOTH, S.TRIM); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.09, 0.10), Vector2(-0.3, 0.12)]), x0, x1, end, 0.0, m.x, m.y)
		"battle":
			k.use(S.SMOOTH, S.TRIM); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0.03), Vector2(0.14, 0.14), Vector2(0.22, 0.18), Vector2(0.22, 0.28), Vector2(0, 0.32)]), x0, x1, top + 0.05, 0.0, m.x, m.y); var n := maxi(roundi(w / 1.25), 2)
			for i in n: var a := x0 + w * i / n; var b := a + w / n * 0.56; k.use(d.wall, S.WALL); k.block(Vector3(a, end, -0.30), Vector3(b, end + 0.55, 0.0), MuseKit.U); k.use(S.SMOOTH, S.TRIM); k.block(Vector3(a - 0.04, end + 0.55, -0.35), Vector3(b + 0.04, end + 0.65, 0.05))
			k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.08), Vector2(-0.3, 0.08)]), x0, x1, end - 0.04, 0.0, m.x, m.y)


## A steep slate roof with windows in it, above a stone cornice with teeth.
static func _mansard(k: MuseKit, x0: float, x1: float, top: float, end: float, q: Dictionary) -> void:
	var m: Vector2 = q.ends; var w := x1 - x0; k.use(S.SMOOTH, S.TRIM); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0.02), Vector2(0.06, 0.18), Vector2(0.12, 0.22), Vector2(0.12, 0.34), Vector2(0.42, 0.42), Vector2(0.46, 0.52), Vector2(0.54, 0.60), Vector2(0.54, 0.70), Vector2(0, 0.76)]), x0, x1, top, 0.0, m.x, m.y); var n := roundi(w / 0.24)
	for i in n: k.block(Vector3(x0 + w * (i + 0.22) / n, top + 0.23, 0.10), Vector3(x0 + w * (i + 0.78) / n, top + 0.36, 0.26), MuseKit.K)
	var hi := end + 2.45; var a := -0.10; var b := -0.85; k.use(S.SLATE, S.OWN, Color(0.30, 0.33, 0.37)); k.quad(Vector3(x0 - a * m.x, end, a), Vector3(x1 + a * m.y, end, a), Vector3(x1 + b * m.y, hi, b), Vector3(x0 - b * m.x, hi, b))
	if m.x == 0.0: k.use(q.d.wall, S.WALL); k.quad(Vector3(x0, end, -1.2), Vector3(x0, end, a), Vector3(x0, hi, b), Vector3(x0, hi, -1.2))
	if m.y == 0.0: k.use(q.d.wall, S.WALL); k.quad(Vector3(x1, end, a), Vector3(x1, end, -1.2), Vector3(x1, hi, -1.2), Vector3(x1, hi, b))
	k.use(S.TIN, S.OWN, Color(0.34, 0.37, 0.40)); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0), Vector2(0.12, 0.10), Vector2(0, 0.16)]), x0 - b * m.x, x1 + b * m.y, hi - 0.04, b, m.x, m.y); k.hard(Vector3(x0, end, -1.5), Vector3(x1, hi, -0.5)); var c := maxi(roundi(w / 2.4), 1)
	for i in c:
		var cx := x0 + w * (i + 0.5) / c; var y := end + 0.35; k.pane(cx, y + 0.72, 0.86, 1.30, 0.0, 40 + i * 31, 77 + i * 13); _sash(k, cx - 0.43, cx + 0.43, y + 0.07, y + 1.37, -0.01, "french", q); k.use(S.SMOOTH, S.TRIM)
		for s: float in [-1.0, 1.0]: k.block(Vector3(cx + s * 0.54 - 0.11, y - 0.05, -0.75), Vector3(cx + s * 0.54 + 0.11, y + 1.42, 0.08), MuseKit.K)
		k.block(Vector3(cx - 0.72, y - 0.12, -0.3), Vector3(cx + 0.72, y + 0.02, 0.14), MuseKit.K); k.ring(cx, 0.62, 0.42, y + 1.40, 0.13, -0.75, 0.88, 8); k.quad(Vector3(cx - 0.62, y + 1.40, 0.03), Vector3(cx + 0.62, y + 1.40, 0.03), Vector3(cx + 0.36, y + 1.74, 0.03), Vector3(cx - 0.36, y + 1.74, 0.03))


## A stepped gable, each step with its stone; a round window up in the point.
static func _gable(k: MuseKit, x0: float, x1: float, top: float, end: float, q: Dictionary) -> void:
	var w := x1 - x0; var c := (x0 + x1) * 0.5; var n := 4 if w > 5.0 else 3; var sh := 0.78 if w > 5.0 else 0.66; k.use(S.SMOOTH, S.TRIM); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0.02), Vector2(0.09, 0.12), Vector2(0.0, 0.15)]), x0, x1, top + 0.05, 0.0, q.ends.x, q.ends.y)
	for i in n:
		var hw := w * 0.5 * (1.0 - float(i) / n) ; var y := end + i * sh; k.use(q.d.wall, S.WALL)
		if i in [1, 2] and w > 5.0 and i == 1: k.wall(c - hw, c + hw, y, y + sh, [[c - 0.42, c + 0.42]], [[y + 0.02, y + sh]])
		elif i == 2 and w > 5.0: k.wall(c - hw, c + hw, y, y + sh, [[c - 0.42, c + 0.42]], [[y, y + 0.10]])
		else: k.face(Vector3(c - hw, y, 0), Vector3(hw * 2.0, 0, 0), Vector3(0, sh, 0))
		k.face(Vector3(c + hw, y, -0.32), Vector3(-hw * 2.0, 0, 0), Vector3(0, sh, 0)); k.face(Vector3(c - hw, y, -0.32), Vector3(0, 0, 0.32), Vector3(0, sh, 0)); k.face(Vector3(c + hw, y, 0), Vector3(0, 0, -0.32), Vector3(0, sh, 0)); k.use(S.SMOOTH, S.TRIM)
		var inner := w * 0.5 * (1.0 - float(i + 1) / n)
		for s: float in [-1.0, 1.0]: k.block(Vector3(minf(c + s * inner, c + s * (hw + 0.06)), y + sh - 0.02, -0.38), Vector3(maxf(c + s * inner, c + s * (hw + 0.06)), y + sh + 0.09, 0.07))
		k.hard(Vector3(c - hw, y, -0.32), Vector3(c + hw, y + sh, 0.0))
	if w > 5.0: var y := end + sh + 0.02; k.use(q.d.wall, S.WALL); k.reveal(c - 0.42, c + 0.42, y, y + sh + 0.08, 0.0, 0.18); k.pane(c, y + 0.43, 0.84, 0.86, -0.17, 91, 140); _sash(k, c - 0.42, c + 0.42, y, y + sh + 0.08, -0.18, "cross", q)
	k.use(S.SMOOTH, S.TRIM); k.lathe(PackedVector2Array([Vector2(0.10, 0), Vector2(0.10, 0.08), Vector2(0.05, 0.14), Vector2(0.13, 0.28), Vector2(0.13, 0.36), Vector2(0.0, 0.50)]), Vector3(c, end + n * sh + 0.08, -0.16), 10)
	k.use(S.SLATE, S.OWN, Color(0.62, 0.32, 0.22)); var hi := end + n * sh - 0.35		# the roof behind it
	k.quad(Vector3(x0, end - 0.1, -4.4), Vector3(x0, end - 0.1, -0.30), Vector3(c, hi, -0.30), Vector3(c, hi, -4.4)); k.quad(Vector3(x1, end - 0.1, -0.30), Vector3(x1, end - 0.1, -4.4), Vector3(c, hi, -4.4), Vector3(c, hi, -0.30)); k.use(q.d.wall, S.WALL); k.quad(Vector3(x1, end - 0.1, -4.4), Vector3(x0, end - 0.1, -4.4), Vector3(c, hi, -4.4), Vector3(c, hi, -4.4))


static func _far_top(k: MuseKit, x0: float, x1: float, top: float, end: float, q: Dictionary) -> void:
	var m: Vector2 = q.ends; var kind: String = q.d.top; k.use(S.SMOOTH, S.WALL if kind in ["iron", "tiers"] else S.TRIM); k.mould(PackedVector2Array([Vector2(0, 0), Vector2(0.45, end - top - 0.35), Vector2(0.45, end - top - 0.05), Vector2(0, end - top)]) if kind in ["tin", "iron", "mansard"] else PackedVector2Array([Vector2(0, 0), Vector2(0.14, 0.05), Vector2(0.14, 0.25), Vector2(0, 0.3)]), x0, x1, top, 0.0, m.x, m.y)
	match kind:
		"mansard":
			var hi := end + 2.45; k.use(S.SLATE, S.OWN, Color(0.30, 0.33, 0.37)); k.quad(Vector3(x0 + 0.1 * m.x, end, -0.10), Vector3(x1 - 0.1 * m.y, end, -0.10), Vector3(x1 - 0.85 * m.y, hi, -0.85), Vector3(x0 + 0.85 * m.x, hi, -0.85)); var c := maxi(roundi((x1 - x0) / 2.4), 1)
			for i in c: var cx := x0 + (x1 - x0) * (i + 0.5) / c; k.use(S.SMOOTH, S.TRIM); k.block(Vector3(cx - 0.65, end + 0.25, -0.75), Vector3(cx + 0.65, end + 2.05, 0.05), MuseKit.K); k.pane(cx, end + 1.07, 0.86, 1.30, 0.06, 40 + i * 31, 77 + i * 13)
		"eaves": k.use(S.SLATE, S.OWN, Color(0.62, 0.32, 0.22)); k.quad(Vector3(x0 - 0.36 * m.x, end, 0.36), Vector3(x1 + 0.36 * m.y, end, 0.36), Vector3(x1 - 1.6 * m.y, end + 1.15, -1.6), Vector3(x0 + 1.6 * m.x, end + 1.15, -1.6))
		"gable":
			var w := x1 - x0; var c := (x0 + x1) * 0.5; var n := 4 if w > 5.0 else 3; var sh := 0.78 if w > 5.0 else 0.66; k.use(q.d.wall, S.WALL)
			for i in n: var hw := w * 0.5 * (1.0 - float(i) / n); k.block(Vector3(c - hw, end + i * sh, -0.32), Vector3(c + hw, end + i * sh + sh, 0.0), MuseKit.U)
			var hi := end + n * sh - 0.35; k.use(S.SLATE, S.OWN, Color(0.62, 0.32, 0.22)); k.quad(Vector3(x0, end - 0.1, -4.4), Vector3(x0, end - 0.1, -0.30), Vector3(c, hi, -0.30), Vector3(c, hi, -4.4)); k.quad(Vector3(x1, end - 0.1, -0.30), Vector3(x1, end - 0.1, -4.4), Vector3(c, hi, -4.4), Vector3(c, hi, -0.30))
		"tiers": var c := (x0 + x1) * 0.5; var w := x1 - x0; k.use(S.PALE, S.WALL); for i in 3: var hw: float = w * [0.5, 0.34, 0.18][i]; k.block(Vector3(c - hw, end - 0.05, -0.35), Vector3(c + hw, end + 0.15 + 0.55 * i, 0.03 + i * 0.05), MuseKit.U)
