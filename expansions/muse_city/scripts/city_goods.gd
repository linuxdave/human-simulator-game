class_name MuseGoods extends RefCounted
## What lies in the shop windows. Every trade has its own: cakes on stands, a train for the toy shop, a rocket, doughnuts as large as a wheel. All of it is laid by MuseKit, one piece for a whole block, and only shown near by.
## The frame of a window: x to the right, z towards the pane, y up from its floor; it is w wide, d deep and h high.
const S := preload("res://expansions/muse_city/scripts/city_skin.gd")
const GOLD := Color(0.82, 0.62, 0.24)
const WOOD := Color(0.42, 0.27, 0.16)
const CREAM := Color(0.93, 0.89, 0.80)
const INK := Color(0.05, 0.05, 0.055)


static func fill(k: MuseKit, t: Transform3D, w: float, d: float, h: float, goods: String, dice: RandomNumberGenerator) -> void:
	if goods == "" or w < 0.5: return
	var q := { "k": k, "t": t, "w": w, "d": d, "h": h, "dice": dice }; k.xf = t; k.lit = 0.85
	match goods:
		"cakes": _along(q, 0.62, func(x: float, i: int) -> void: var tall := [0.42, 0.72, 0.30, 0.58][i % 4] as float; _stand(k, _p(x, 0, -0.05), 0.20, tall, CREAM); _cake(k, _p(x, tall, -0.05), 0.16, 1 + i % 3, _soft(dice)))
		"bread": _along(q, 0.75, func(x: float, i: int) -> void: _basket(k, _p(x, 0.32 * (i % 2), 0.05 - 0.12 * (i % 2)), 0.27, 0.20 if i % 3 else 0.55); _loaves(k, _p(x, 0.32 * (i % 2) + (0.20 if i % 3 else 0.55), 0.05 - 0.12 * (i % 2)), i % 3 == 0, dice); if i % 2: _step(k, x, 0.32, 0.6, -0.10))
		"parcels": _along(q, 0.66, func(x: float, i: int) -> void: var y := 0.0; for m in 1 + (i + 1) % 3: var s := dice.randf_range(0.22, 0.42); _parcel(k, _p(x + dice.randf_range(-0.06, 0.06), y, 0), Vector3(s * 1.25, s * 0.72, s), dice); y += s * 0.72)
		"fruit": _along(q, 0.72, func(x: float, i: int) -> void: _crate(k, x, 0.10 + 0.05 * (i % 2), [Color(0.72, 0.07, 0.05), Color(0.92, 0.42, 0.05), Color(0.45, 0.62, 0.12), Color(0.94, 0.76, 0.10), Color(0.32, 0.08, 0.24)][i % 5], dice))
		"toys": _along(q, 0.85, func(x: float, i: int) -> void:
			if i % 4 == 0: _bear(k, _p(x, 0, -0.05), 1.0 + 0.3 * float(i == 0), Color(0.50, 0.29, 0.14))
			elif i % 4 == 1: _train(k, _p(x, 0, 0.12)); _bear(k, _p(x + 0.15, 0.0, -0.28), 0.55, Color(0.75, 0.72, 0.66))
			elif i % 4 == 2: _blocks(k, _p(x, 0, 0), dice); _ball(k, _p(x + 0.32, 0.13, 0.12), 0.13, dice)
			else: _drum(k, _p(x, 0, 0), 0.19, 0.28, Color(0.70, 0.08, 0.06)); _robot(k, _p(x - 0.05, 0.30, 0), 0.5, Color(0.55, 0.62, 0.66)))
		"ice": _along(q, 0.80, func(x: float, i: int) -> void: _cone(k, _p(x, 0.10, -0.05), 1.0 + 0.25 * (i % 2), dice))
		"books": _along(q, 0.58, func(x: float, i: int) -> void:
			if i % 2 == 0: _pile(k, _p(x, 0, 0.05), 4 + dice.randi_range(0, 6), dice)
			else: _step(k, x, 0.38, 0.52, -0.05); _shelf_of_books(k, x, 0.38, 0.48, dice))
		"flowers": _along(q, 0.42, func(x: float, i: int) -> void:
			var y := 0.34 * (i % 2); if i % 2: _step(k, x, y, 0.40, -0.18)
			_bucket(k, _p(x, y, 0.12 - 0.30 * (i % 2)), 0.13, 0.26); MuseFronts._leaves(k, _p(x - 0.17, y + 0.26, -0.06 - 0.30 * (i % 2) + 0.05), _p(x + 0.17, y + 0.62, 0.26 - 0.30 * (i % 2)), dice, 34))
		"hats": _along(q, 0.50, func(x: float, i: int) -> void: var tall := [0.35, 0.78, 0.55][i % 3] as float; _stand(k, _p(x, 0, -0.05), 0.11, tall, WOOD); _hat(k, _p(x, tall, -0.05), i, dice))
		"pizza": _along(q, 0.78, func(x: float, i: int) -> void:
			if i % 2: _pizza_boxes(k, _p(x, 0, 0))
			else: _step(k, x, 0.34, 0.6, -0.05); _pizza(k, _p(x, 0.36, -0.05), 0.30, dice))
		"music": _along(q, 0.72, func(x: float, i: int) -> void:
			if i % 2 == 0: _guitar(k, _p(x, 0.0, -0.05), [Color(0.62, 0.28, 0.09), Color(0.65, 0.07, 0.05), Color(0.10, 0.20, 0.36)][i % 3])
			else: _drum(k, _p(x, 0.0, 0), 0.23, 0.36, Color(0.10, 0.18, 0.40)); _drum(k, _p(x + 0.05, 0.36, 0), 0.15, 0.16, Color(0.72, 0.10, 0.08)))
		"fish": _ice_bed(k, w); _along(q, 0.34, func(x: float, i: int) -> void: _fish(k, _p(x, 0.42, 0.05), 0.17 + 0.05 * (i % 3), [Color(0.55, 0.62, 0.68), Color(0.78, 0.36, 0.26), Color(0.30, 0.45, 0.55)][i % 3]))
		"cheese": _along(q, 0.58, func(x: float, i: int) -> void: var y := 0.0; for m in 1 + i % 3: _wheel_of_cheese(k, _p(x, y, 0), 0.23 - m * 0.02, 0.13, [Color(0.92, 0.70, 0.22), Color(0.66, 0.16, 0.07), Color(0.93, 0.87, 0.68)][(i + m) % 3], m == i % 3); y += 0.13)
		"bikes": _along(q, 1.9, func(x: float, i: int) -> void: k.xf = t * Transform3D(Basis(Vector3.UP, 0.12), Vector3(x, 0.0, -0.05)); MuseStreet.bicycle(k, Color.from_hsv(dice.randf(), 0.8, 0.6)); k.xf = t; _helmet(k, _p(x + 0.78, 0.55, 0.0), dice); _stand(k, _p(x + 0.78, 0, 0), 0.10, 0.52, WOOD))
		"pets": _along(q, 0.95, func(x: float, i: int) -> void:
			if i % 3 == 0: _tank(k, _p(x, 0, -0.10), dice)
			elif i % 3 == 1: _dog(k, _p(x, 0.0, 0.0), Color(0.62, 0.40, 0.20))
			else: _cushion(k, _p(x, 0, 0), 0.30, Color(0.16, 0.36, 0.42)); _cat(k, _p(x, 0.12, 0), Color(0.10, 0.10, 0.11)))
		"clocks": _along(q, 0.62, func(x: float, i: int) -> void:
			if i % 3 == 0: _long_clock(k, _p(x, 0, -0.18))
			else: _stand(k, _p(x, 0, 0), 0.12, 0.42 + 0.2 * (i % 2), WOOD); _clock(k, _p(x, 0.62 + 0.2 * (i % 2), 0.0), 0.17))
		"sweets": _along(q, 0.36, func(x: float, i: int) -> void:
			var y := 0.30 * (i % 2); if i % 2: _step(k, x, y, 0.36, -0.16)
			_sweet_jar(k, _p(x, y, 0.10 - 0.26 * (i % 2)), 0.12, 0.34, Color.from_hsv(dice.randf(), 0.65, 0.92), dice); if i % 3 == 0: _lolly(k, _p(x + 0.14, y, 0.24), 0.55, dice))
		"tea": _along(q, 0.46, func(x: float, i: int) -> void:
			if i % 2: _tins(k, _p(x, 0, 0), dice)
			else: _stand(k, _p(x, 0, 0), 0.17, 0.42, WOOD); _teapot(k, _p(x, 0.42, 0), 0.13, [Color(0.72, 0.38, 0.18), Color(0.88, 0.85, 0.78), Color(0.18, 0.32, 0.46)][(i / 2) % 3]))
		"shoes": _along(q, 0.44, func(x: float, i: int) -> void: var y := 0.26 * (i % 3); _step(k, x, maxf(y, 0.02), 0.42, -0.05); for s: float in [-0.07, 0.07]: _shoe(k, _p(x + s, maxf(y, 0.02), 0), Color.from_hsv(dice.randf() * 0.12, 0.6, dice.randf_range(0.15, 0.65)), i % 4 == 0))
		"kites": _along(q, 0.85, func(x: float, i: int) -> void:
			if i % 2 == 0: _kite(k, _p(x, h * 0.62, -0.15), 0.34, dice)
			else: for m in 4: var p := _p(x + dice.randf_range(-0.22, 0.22), h * dice.randf_range(0.42, 0.78), dice.randf_range(-0.2, 0.15)); _balloon(k, p, _p(x, 0.05, 0), dice))
		"records": _along(q, 0.60, func(x: float, i: int) -> void:
			if i % 3 == 1: _gramophone(k, _p(x, 0, 0))
			else: _step(k, x, 0.30 * (i % 2 + 1), 0.5, -0.05); _record(k, _p(x, 0.30 * (i % 2 + 1) + 0.21, 0.0), 0.20, dice))
		"bowls": _along(q, 0.62, func(x: float, i: int) -> void: _lantern(k, _p(x, h - 0.42, -0.05), Color(0.72, 0.07, 0.05)); _stand(k, _p(x, 0, 0), 0.20, 0.32 + 0.16 * (i % 2), WOOD); _bowl(k, _p(x, 0.32 + 0.16 * (i % 2), 0), 0.19, dice))
		"burgers": _along(q, 0.95, func(x: float, i: int) -> void:
			if i % 2 == 0: _stand(k, _p(x, 0, 0), 0.30, 0.22, Color(0.75, 0.75, 0.76)); _burger(k, _p(x, 0.22, 0), 0.30)
			else: _shake(k, _p(x - 0.16, 0, 0), Color(0.95, 0.62, 0.70)); _shake(k, _p(x + 0.16, 0, 0.06), Color(0.52, 0.30, 0.18)))
		"donuts": _along(q, 0.72, func(x: float, i: int) -> void:
			if i % 2 == 0: _donut(k, _p(x, 0.32, -0.02), 0.22, 0.10, dice, true)
			else: _stand(k, _p(x, 0, 0), 0.24, 0.34, CREAM); for m in 4: _donut(k, _p(x + (m % 2 - 0.5) * 0.22, 0.38 + (m / 2) * 0.07, 0), 0.065, 0.035, dice, false))
		"plants": _along(q, 0.46, func(x: float, i: int) -> void:
			var y := 0.30 * ((i + 1) % 3) * 0.7; _step(k, x, maxf(y, 0.02), 0.44, -0.05); if i % 3 == 0: _cactus(k, _p(x, maxf(y, 0.02), 0), dice)
			else: _bucket(k, _p(x, maxf(y, 0.02), 0), 0.12, 0.20); MuseFronts._leaves(k, _p(x - 0.20, y + 0.18, -0.18), _p(x + 0.20, y + 0.75, 0.18), dice, 40, 3.0))
		"cloth": _along(q, 0.80, func(x: float, i: int) -> void:
			if i % 3 != 2: _mannequin(k, _p(x, 0, -0.05), Color.from_hsv([0.60, 0.02, 0.10, 0.45][i % 4], 0.45, 0.30), i % 2 == 0)
			else: for m in 5: _roll(k, _p(x + (m - 2) * 0.13, 0, -0.1), 0.055, 0.85, Color.from_hsv(dice.randf(), 0.45, 0.55)))
		"machines": _along(q, 0.72, func(x: float, i: int) -> void: _washer(k, _p(x, 0, -0.08), dice); if i % 2: _basket(k, _p(x, 0.86, -0.05), 0.20, 0.22); for m in 4: k.use(S.CLOTH, S.OWN, _soft(dice)); k.ball(_p(x + dice.randf_range(-0.1, 0.1), 1.10, -0.05 + dice.randf_range(-0.1, 0.1)), 0.10, 6))
		"jars": _along(q, 0.30, func(x: float, i: int) -> void: var y := 0.32 * (i % 3) * 0.8; _step(k, x, maxf(y, 0.02), 0.30, -0.05); _jar(k, _p(x, maxf(y, 0.02), 0.02), 0.085, 0.24, [Color(0.90, 0.56, 0.08), Color(0.80, 0.38, 0.05), Color(0.22, 0.45, 0.30), Color(0.93, 0.76, 0.30)][i % 4]))
		"tools": k.use(S.PLANKS, S.OWN, Color(0.62, 0.50, 0.34)); k.face(_p(-w * 0.46, 0.55, -d * 0.42), Vector3(w * 0.92, 0, 0), Vector3(0, minf(h - 0.75, 1.2), 0)); _along(q, 0.34, func(x: float, i: int) -> void: _tool(k, _p(x, 1.15, -d * 0.38), i, dice); if i % 2 == 0: _tin(k, _p(x, 0, 0.05), dice); _tin(k, _p(x + 0.03, 0.22, 0.05), dice))
		"lobby": _along(q, 1.25, func(x: float, i: int) -> void:
			if i % 2 == 0: _bucket(k, _p(x, 0, -0.05), 0.20, 0.34); _palm(k, _p(x, 0.34, -0.05), dice)
			else: _case(k, _p(x, 0, 0), Vector3(0.72, 0.28, 0.42), Color(0.36, 0.17, 0.08)); _case(k, _p(x + 0.04, 0.28, 0), Vector3(0.58, 0.22, 0.36), Color(0.12, 0.25, 0.24)); _case(k, _p(x, 0.50, 0), Vector3(0.40, 0.18, 0.28), Color(0.55, 0.36, 0.16)))
		"pictures": _along(q, 1.15, func(x: float, i: int) -> void:
			if i % 2 == 0: _easel(k, _p(x, 0, -0.10), dice)
			else: _stand(k, _p(x, 0, 0), 0.22, 0.62, Color(0.86, 0.85, 0.83)); _sculpture(k, _p(x, 0.62, 0), dice))
		"comics": _along(q, 0.52, func(x: float, i: int) -> void:
			if i % 4 == 2: _hero(k, _p(x, 0, 0), dice)
			else: _step(k, x, 0.30 * (i % 2) + 0.02, 0.46, -0.05); _bill(k, _p(x, 0.30 * (i % 2) + 0.04, 0.02), 0.34, 0.48, dice))
		"robots": _along(q, 0.75, func(x: float, i: int) -> void: _robot(k, _p(x, 0.0, 0), [1.35, 0.8, 1.05][i % 3], [Color(0.55, 0.62, 0.66), Color(0.78, 0.38, 0.08), Color(0.16, 0.46, 0.45)][i % 3]))
		"space": _along(q, 0.95, func(x: float, i: int) -> void:
			if i % 3 == 0: _rocket(k, _p(x, 0, 0), minf(h * 0.72, 1.55))
			elif i % 3 == 1: _planet(k, _p(x, h * 0.66, -0.1), 0.20, i, dice); _helmet_space(k, _p(x, 0.40, 0)); _stand(k, _p(x, 0, 0), 0.18, 0.28, Color(0.8, 0.8, 0.82))
			else: _planet(k, _p(x, h * 0.50, 0), 0.13, i, dice); _planet(k, _p(x - 0.25, h * 0.78, -0.1), 0.10, i + 1, dice); _robot(k, _p(x, 0, 0.05), 0.7, Color(0.72, 0.73, 0.76)))
		"dinos": _along(q, 1.25, func(x: float, i: int) -> void: _dino(k, _p(x, 0, 0), 1.0 if i % 2 == 0 else 0.6, [Color(0.30, 0.46, 0.17), Color(0.68, 0.33, 0.12), Color(0.18, 0.38, 0.42)][i % 3]); k.use(S.SMOOTH, S.OWN, CREAM); k.ball(_p(x + 0.45, 0.13, 0.12), 0.10, 10, 1.3))
		"magic": _along(q, 0.72, func(x: float, i: int) -> void:
			if i % 2 == 0: _stand(k, _p(x, 0, 0), 0.20, 0.40, Color(0.23, 0.10, 0.36)); _top_hat(k, _p(x, 0.40, 0), dice)
			else: _stand(k, _p(x, 0, 0), 0.14, 0.50, GOLD); k.use(S.LAMP, S.OWN, Color(0.50, 0.28, 0.85), 0.9); k.ball(_p(x, 0.66, 0), 0.16, 14); _cards(k, _p(x + 0.25, 0.05, 0.12), dice))
		"masks": _along(q, 0.50, func(x: float, i: int) -> void: var y := 0.55 + 0.32 * (i % 2); _stand(k, _p(x, 0, 0), 0.10, y - 0.12, WOOD); _mask(k, _p(x, y, 0), i, dice))
		"cameras": _along(q, 0.66, func(x: float, i: int) -> void:
			if i % 2: _bill(k, _p(x, 0.06, -0.05), 0.36, 0.50, dice)
			else: _camera(k, _p(x, 0.95, 0)))
		"lamps": _along(q, 0.62, func(x: float, i: int) -> void:
			if i % 2: _hanging(k, _p(x, h, -0.05), 0.55 + 0.25 * (i % 3), dice)
			else: _table_lamp(k, _p(x, 0.0, 0), dice, 0.75 + 0.35 * (i % 4) / 2.0))
		"furniture": _along(q, 1.7, func(x: float, i: int) -> void: _sofa(k, _p(x, 0, -0.02), 1.25 if i % 2 == 0 else 0.72, [Color(0.28, 0.38, 0.32), Color(0.62, 0.30, 0.14), Color(0.22, 0.30, 0.42)][i % 3]); _table_lamp(k, _p(x + 0.78, 0, -0.1), dice, 1.35))
		"curios": _along(q, 0.62, func(x: float, i: int) -> void:
			if i % 4 == 0: _globe(k, _p(x, 0, 0), 0.22)
			elif i % 4 == 1: _stand(k, _p(x, 0, 0), 0.15, 0.40, WOOD); _vase(k, _p(x, 0.40, 0), 0.13, 0.42, _soft(dice))
			elif i % 4 == 2: _case(k, _p(x, 0, 0), Vector3(0.50, 0.32, 0.34), Color(0.33, 0.18, 0.09)); _clock(k, _p(x, 0.52, 0), 0.15)
			else: _gramophone(k, _p(x, 0, 0)))
		"juice": _along(q, 0.62, func(x: float, i: int) -> void:
			if i % 2: _shake(k, _p(x, 0, 0), Color.from_hsv(0.05 + 0.10 * (i % 3), 0.85, 0.95))
			else: _pyramid(k, _p(x, 0, 0), 0.065, [Color(0.94, 0.45, 0.05), Color(0.95, 0.80, 0.10), Color(0.42, 0.62, 0.12)][(i / 2) % 3]))
		"tacos": _along(q, 0.85, func(x: float, i: int) -> void:
			if i % 2: _cactus(k, _p(x - 0.15, 0, 0), dice); _hat(k, _p(x + 0.2, 0.05, 0.1), 7, dice)
			else: _stand(k, _p(x, 0, 0), 0.26, 0.24, Color(0.8, 0.8, 0.8)); _taco(k, _p(x, 0.26, 0), 0.30))
		"sushi": _along(q, 0.80, func(x: float, i: int) -> void:
			if i % 2: _lantern(k, _p(x, h - 0.42, -0.05), Color(0.90, 0.86, 0.76)); _lucky_cat(k, _p(x, 0, 0))
			else: _step(k, x, 0.26, 0.66, 0.0); for m in 4: _maki(k, _p(x + (m - 1.5) * 0.155, 0.26, 0.02), 0.07, [Color(0.92, 0.36, 0.18), Color(0.45, 0.62, 0.20), Color(0.93, 0.76, 0.20)][m % 3]))
		"travel": _along(q, 1.0, func(x: float, i: int) -> void:
			if i % 2 == 0: _globe(k, _p(x, 0, 0), 0.30); _plane(k, _p(x + 0.15, h * 0.72, 0), 0.62)
			else: _case(k, _p(x, 0, 0), Vector3(0.62, 0.42, 0.24), Color(0.68, 0.14, 0.08)); _bill(k, _p(x, 0.50, -0.12), 0.40, 0.56, dice))
		"ship": _along(q, 0.85, func(x: float, i: int) -> void:
			if i % 4 == 0: _anchor(k, _p(x, 0, 0), 0.95)
			elif i % 4 == 1: _life_ring(k, _p(x, 0.36, 0), 0.26); _coil(k, _p(x + 0.35, 0, 0.1), 0.17)
			elif i % 4 == 2: _boat(k, _p(x, 0.10, 0), 0.62)
			else: _coil(k, _p(x, 0, 0), 0.22); for m in 3: k.use(S.SMOOTH, S.OWN, [Color(0.85, 0.20, 0.06), CREAM, Color(0.92, 0.60, 0.06)][m]); k.ball(_p(x + (m - 1) * 0.24, 0.42 + (m % 2) * 0.24, -0.12), 0.12, 10, 1.15))
		"pencils": _along(q, 0.50, func(x: float, i: int) -> void:
			if i % 3 == 1: _globe(k, _p(x, 0, 0), 0.19)
			elif i % 3 == 2: _pile(k, _p(x, 0, 0), 6, dice)
			else: for m in 3: _pencil(k, _p(x + (m - 1) * 0.12, 0, -0.08 * (m % 2)), 0.95 + 0.15 * m, [Color(0.93, 0.66, 0.06), Color(0.70, 0.08, 0.06), Color(0.10, 0.30, 0.56)][m]))
		"glasses": _along(q, 0.46, func(x: float, i: int) -> void:
			if i % 4 == 0: _specs(k, _p(x, h * 0.62, 0), 0.19, INK)
			_stand(k, _p(x, 0, 0), 0.09, 0.40 + 0.18 * (i % 2), CREAM); _specs(k, _p(x, 0.48 + 0.18 * (i % 2), 0.02), 0.055, Color.from_hsv(dice.randf(), 0.7, 0.4)))
		"arcade": _along(q, 0.92, func(x: float, i: int) -> void: _cabinet(k, _p(x, 0, -0.02), [Color(0.35, 0.10, 0.50), Color(0.06, 0.28, 0.48), Color(0.62, 0.08, 0.20)][i % 3], dice))
		"boards": _along(q, 0.42, func(x: float, i: int) -> void:
			if i % 3 == 2: _stand(k, _p(x, 0, 0), 0.10, 0.36, WOOD); _helmet(k, _p(x, 0.40, 0), dice)
			else: _board(k, _p(x, 0.0, -0.08), dice))
		"barber": _along(q, 1.3, func(x: float, i: int) -> void:
			if i % 2 == 0: _barber_chair(k, _p(x, 0, 0)); _pole(k, _p(x + 0.62, 0.35, 0.05))
			else: for m in 5: _jar(k, _p(x + (m - 2) * 0.17, 0.0, 0.05), 0.05, 0.28, Color.from_hsv(0.5 + 0.1 * m, 0.6, 0.6)))
		"jewels": _along(q, 0.46, func(x: float, i: int) -> void:
			if i % 2: _cushion(k, _p(x, 0.18, 0), 0.16, Color(0.33, 0.05, 0.12)); _stand(k, _p(x, 0, 0), 0.17, 0.18, Color(0.12, 0.10, 0.12)); _gem(k, _p(x, 0.34, 0), 0.085, Color.from_hsv([0.0, 0.38, 0.58, 0.78][(i / 2) % 4], 0.75, 0.85))
			else: _bust(k, _p(x, 0, 0), dice))
		"wool": _along(q, 0.72, func(x: float, i: int) -> void:
			if i % 3 == 1: _sheep(k, _p(x, 0, 0))
			else: for m in 6: k.use(S.CLOTH, S.OWN, _soft(dice)); k.ball(_p(x + [-0.17, 0.0, 0.17, -0.085, 0.085, 0.0][m], [0.09, 0.09, 0.09, 0.24, 0.24, 0.38][m], [0.05, 0.02, 0.05, 0.03, 0.03, 0.03][m]), 0.095, 9))
	k.xf = t; k.lit = 0.0


# ---- helpers -------------------------------------------------------------------------------------------------------------
static func _p(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func _soft(dice: RandomNumberGenerator) -> Color: return Color.from_hsv(dice.randf(), dice.randf_range(0.28, 0.60), 0.90)


static func _along(q: Dictionary, pitch: float, f: Callable) -> void:
	var w: float = q.w - 0.16; var n := maxi(int(w / pitch), 1)
	for i in n: q.k.xf = q.t; f.call((i + 0.5) / n * w - w * 0.5, i)


## A part that is turned or stretched: `f` lays it round the origin.
static func _put(k: MuseKit, p: Vector3, b: Basis, f: Callable) -> void: var was := k.xf; k.xf = was * Transform3D(b, p); f.call(); k.xf = was
static func _egg(k: MuseKit, p: Vector3, r: Vector3, sides := 10) -> void: _put(k, p, Basis.from_scale(r), func() -> void: k.ball(Vector3.ZERO, 1.0, sides))
static func _disc(k: MuseKit, p: Vector3, r: float, thick: float, sides := 16) -> void: _put(k, p, Basis(Vector3.RIGHT, PI * 0.5), func() -> void: k.lathe(PackedVector2Array([Vector2(0, -thick * 0.5), Vector2(r, -thick * 0.5), Vector2(r, thick * 0.5), Vector2(0, thick * 0.5)]), Vector3.ZERO, sides))
static func _torus(k: MuseKit, p: Vector3, big: float, small: float, sides := 16, around := 7, from := 0.0, to := TAU) -> void:
	var c := PackedVector2Array()
	for i in around + 1: var a := from + (to - from) * i / around; c.append(Vector2(big + cos(a) * small, sin(a) * small))
	k.lathe(c, p, sides, 0.0, TAU, true)
static func _torus_up(k: MuseKit, p: Vector3, big: float, small: float, sides := 16, around := 7, from := 0.0, to := TAU) -> void: _put(k, p, Basis(Vector3.RIGHT, PI * 0.5), func() -> void: _torus(k, Vector3.ZERO, big, small, sides, around, from, to))


static func _step(k: MuseKit, x: float, y: float, w: float, z: float) -> void: if y > 0.05: k.use(S.PLANKS, S.OWN, WOOD); k.block(Vector3(x - w * 0.5, 0, z - 0.17), Vector3(x + w * 0.5, y, z + 0.17), MuseKit.U)
static func _stand(k: MuseKit, p: Vector3, r: float, tall: float, tone: Color) -> void: k.use(S.SMOOTH, S.OWN, tone); k.lathe(PackedVector2Array([Vector2(r * 0.75, 0), Vector2(r * 0.70, 0.025), Vector2(r * 0.22, 0.05), Vector2(r * 0.18, tall - 0.06), Vector2(r * 0.95, tall - 0.02), Vector2(r, tall), Vector2(0, tall)]), p, 12)
static func _basket(k: MuseKit, p: Vector3, r: float, tall: float) -> void: k.use(S.PLANKS, S.OWN, Color(0.60, 0.42, 0.22), 0.0, true); k.lathe(PackedVector2Array([Vector2(r * 0.80, 0), Vector2(r, tall), Vector2(r * 1.06, tall + 0.02), Vector2(r * 0.92, tall + 0.02), Vector2(0, tall - 0.04)]), p, 12)
static func _bucket(k: MuseKit, p: Vector3, r: float, tall: float) -> void: k.use(S.METAL, S.OWN, Color(0.58, 0.60, 0.61)); k.lathe(PackedVector2Array([Vector2(r * 0.72, 0), Vector2(r, tall), Vector2(r * 1.05, tall), Vector2(0, tall - 0.03)]), p, 12)
static func _cake(k: MuseKit, p: Vector3, r: float, tiers: int, tone: Color) -> void:
	var y := 0.0
	for i in tiers:
		var q := r * (1.0 - i * 0.27); k.use(S.SMOOTH, S.OWN, tone if i % 2 == 0 else CREAM); k.lathe(PackedVector2Array([Vector2(q, 0), Vector2(q, 0.10), Vector2(q * 0.92, 0.125), Vector2(0, 0.125)]), p + Vector3.UP * y, 16); k.use(S.SMOOTH, S.OWN, CREAM if i % 2 == 0 else tone)
		for m in 9: var a := TAU * m / 9.0; k.ball(p + Vector3(sin(a) * q * 0.86, y + 0.135, cos(a) * q * 0.86), 0.021, 5)
		y += 0.125
	k.use(S.SMOOTH, S.OWN, Color(0.75, 0.05, 0.07)); k.ball(p + Vector3.UP * (y + 0.03), 0.034, 8)
static func _loaves(k: MuseKit, p: Vector3, long: bool, dice: RandomNumberGenerator) -> void:
	for i in (7 if long else 5):
		k.use(S.STUCCO, S.OWN, Color(0.66, 0.38, 0.15).lightened(dice.randf() * 0.18))
		if long: var a := Vector3(dice.randf_range(-0.12, 0.12), 0.0, dice.randf_range(-0.10, 0.10)); _put(k, p + a + Vector3.UP * 0.14, Basis(Vector3.FORWARD, dice.randf_range(-0.2, 0.2)), func() -> void: _egg(k, Vector3.ZERO, Vector3(0.042, 0.40, 0.042), 7))
		else: _egg(k, p + Vector3(dice.randf_range(-0.14, 0.14), 0.05 + 0.03 * (i % 3), dice.randf_range(-0.12, 0.12)), Vector3(0.12, 0.065, 0.075), 8)
static func _parcel(k: MuseKit, p: Vector3, s: Vector3, dice: RandomNumberGenerator) -> void: k.use(S.STUCCO, S.OWN, [Color(0.62, 0.46, 0.29), Color(0.74, 0.60, 0.42), Color(0.20, 0.34, 0.58), Color(0.86, 0.84, 0.78)][dice.randi_range(0, 3)]); var c := p + Vector3.UP * s.y * 0.5; k.box(c, s, MuseKit.U); k.use(S.CLOTH, S.OWN, [Color(0.70, 0.08, 0.07), Color(0.85, 0.65, 0.20), Color(0.90, 0.88, 0.82)][dice.randi_range(0, 2)]); k.box(c, Vector3(0.03, s.y + 0.008, s.z + 0.008), MuseKit.U); k.box(c, Vector3(s.x + 0.008, s.y + 0.008, 0.03), MuseKit.U); k.ball(p + Vector3.UP * (s.y + 0.02), 0.035, 6)
static func _crate(k: MuseKit, x: float, y: float, tone: Color, dice: RandomNumberGenerator) -> void:
	_put(k, Vector3(x, y, 0), Basis(Vector3.RIGHT, 0.32), func() -> void:
		k.use(S.PLANKS, S.OWN, Color(0.62, 0.47, 0.30)); k.block(Vector3(-0.32, 0, -0.24), Vector3(0.32, 0.17, 0.24), MuseKit.T); k.use(S.DIRT, S.OWN, Color(0.10, 0.07, 0.05)); k.face(Vector3(-0.31, 0.10, 0.23), Vector3(0.62, 0, 0), Vector3(0, 0, -0.46))
		for i in 6: for m in 4: k.use(S.SMOOTH, S.OWN, tone.lightened(dice.randf() * 0.16)); k.ball(Vector3(-0.25 + i * 0.10 + 0.03 * (m % 2), 0.15 + dice.randf() * 0.02, -0.17 + m * 0.115), 0.052, 6))
	k.use(S.PLANKS, S.OWN, WOOD); k.block(Vector3(x - 0.30, 0, -0.22), Vector3(x + 0.30, y + 0.04, 0.12), MuseKit.U)
static func _bear(k: MuseKit, p: Vector3, s: float, tone: Color) -> void:
	k.use(S.STUCCO, S.OWN, tone); _egg(k, p + Vector3(0, 0.21, 0) * s, Vector3(0.17, 0.20, 0.15) * s, 12); k.ball(p + Vector3(0, 0.49, 0.01) * s, 0.145 * s, 12)
	for x: float in [-1.0, 1.0]: k.ball(p + Vector3(x * 0.11, 0.61, 0) * s, 0.052 * s, 7); _egg(k, p + Vector3(x * 0.19, 0.27, 0.05) * s, Vector3(0.06, 0.12, 0.06) * s, 7); _egg(k, p + Vector3(x * 0.12, 0.06, 0.14) * s, Vector3(0.065, 0.065, 0.12) * s, 7)
	k.use(S.STUCCO, S.OWN, tone.lightened(0.45)); _egg(k, p + Vector3(0, 0.45, 0.13) * s, Vector3(0.065, 0.05, 0.05) * s, 8); _egg(k, p + Vector3(0, 0.21, 0.09) * s, Vector3(0.10, 0.12, 0.08) * s, 8); k.use(S.SMOOTH, S.OWN, INK)
	for x: float in [-0.055, 0.055]: k.ball(p + Vector3(x, 0.525, 0.135) * s, 0.017 * s, 5)
	k.ball(p + Vector3(0, 0.475, 0.178) * s, 0.020 * s, 5)
	k.use(S.CLOTH, S.OWN, Color(0.66, 0.06, 0.06)); k.ball(p + Vector3(0, 0.365, 0.135) * s, 0.028 * s, 5)
	for x: float in [-1.0, 1.0]: _egg(k, p + Vector3(x * 0.055, 0.365, 0.13) * s, Vector3(0.045, 0.030, 0.018) * s, 5)
static func _train(k: MuseKit, p: Vector3) -> void:
	for i in 3:
		var x := p.x - 0.30 + i * 0.27; var tone := [Color(0.70, 0.07, 0.05), Color(0.10, 0.36, 0.20), Color(0.92, 0.62, 0.08)][i] as Color; k.use(S.PAINT, S.OWN, tone); k.block(Vector3(x - 0.11, 0.05, p.z - 0.07), Vector3(x + 0.11, 0.15 if i else 0.12, p.z + 0.07)); if i == 2: _put(k, Vector3(x + 0.03, 0.17, p.z), Basis(Vector3.FORWARD, PI * 0.5), func() -> void: k.lathe(PackedVector2Array([Vector2(0.05, -0.10), Vector2(0.05, 0.10), Vector2(0, 0.10)]), Vector3.ZERO, 9)); k.block(Vector3(x - 0.11, 0.12, p.z - 0.07), Vector3(x - 0.03, 0.27, p.z + 0.07)); k.use(S.PAINT, S.OWN, INK); k.lathe(PackedVector2Array([Vector2(0.016, 0.2), Vector2(0.032, 0.30), Vector2(0, 0.30)]), Vector3(x + 0.09, 0, p.z), 7)
		k.use(S.PAINT, S.OWN, INK)
		for w: float in [-0.07, 0.07]: for z: float in [-0.078, 0.078]: _disc(k, Vector3(x + w, 0.045, p.z + z), 0.042, 0.02, 9)
static func _blocks(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void: for q: Vector3 in [Vector3(-0.16, 0, 0), Vector3(0, 0, 0.03), Vector3(0.16, 0, -0.02), Vector3(-0.08, 0.14, 0), Vector3(0.09, 0.14, 0.01), Vector3(0, 0.28, 0)]: k.use(S.GRAIN, S.OWN, Color.from_hsv(dice.randf(), 0.75, 0.75)); k.box(p + q + Vector3.UP * 0.07, Vector3.ONE * 0.135); k.use(S.GRAIN, S.OWN, CREAM); k.box(p + q + Vector3.UP * 0.07, Vector3(0.09, 0.09, 0.139), MuseKit.L | MuseKit.R | MuseKit.U | MuseKit.T)
static func _ball(k: MuseKit, p: Vector3, r: float, dice: RandomNumberGenerator) -> void:
	var hue := dice.randf(); var c := PackedVector2Array()
	for m in 7: var a := -PI * 0.5 + PI * m / 6.0; c.append(Vector2(maxf(cos(a) * r, 0.0), sin(a) * r))
	for i in 6: k.use(S.SMOOTH, S.OWN, Color.from_hsv(hue, 0.8, 0.8) if i % 2 == 0 else CREAM); k.lathe(c, p, 2, TAU * i / 6.0, TAU * (i + 1) / 6.0, true)
static func _drum(k: MuseKit, p: Vector3, r: float, tall: float, tone: Color) -> void:
	k.use(S.PAINT, S.OWN, tone); k.lathe(PackedVector2Array([Vector2(r, 0.03), Vector2(r, tall - 0.03)]), p, 16); k.use(S.METAL, S.OWN, GOLD)
	for y: float in [0.0, tall - 0.035]: k.lathe(PackedVector2Array([Vector2(r + 0.012, y), Vector2(r + 0.012, y + 0.035), Vector2(r - 0.01, y + 0.035)]), p, 16)
	k.use(S.PALE, S.OWN, CREAM); k.lathe(PackedVector2Array([Vector2(r, tall - 0.012), Vector2(0, tall - 0.012)]), p, 16)
static func _robot(k: MuseKit, p: Vector3, s: float, tone: Color) -> void:
	k.use(S.METAL, S.OWN, tone); k.box(p + Vector3(0, 0.36, 0) * s, Vector3(0.30, 0.30, 0.20) * s); k.box(p + Vector3(0, 0.64, 0) * s, Vector3(0.24, 0.19, 0.18) * s); k.use(S.METAL, S.OWN, tone.darkened(0.45))
	for x: float in [-1.0, 1.0]: k.box(p + Vector3(x * 0.08, 0.11, 0) * s, Vector3(0.075, 0.20, 0.09) * s); k.box(p + Vector3(x * 0.08, 0.02, 0.03) * s, Vector3(0.10, 0.04, 0.16) * s); k.box(p + Vector3(x * 0.195, 0.36, 0.0) * s, Vector3(0.06, 0.24, 0.08) * s); k.ball(p + Vector3(x * 0.195, 0.21, 0) * s, 0.045 * s, 6)
	k.bar(p + Vector3(0, 0.50, 0) * s, p + Vector3(0, 0.56, 0) * s, 0.08 * s); k.bar(p + Vector3(0, 0.73, 0) * s, p + Vector3(0, 0.84, 0) * s, 0.014 * s); k.use(S.LAMP, S.OWN, Color(0.95, 0.25, 0.12), 0.8); k.ball(p + Vector3(0, 0.86, 0) * s, 0.026 * s, 6); k.use(S.LAMP, S.OWN, Color(0.40, 0.95, 0.92), 0.9)
	for x: float in [-0.055, 0.055]: _disc(k, p + Vector3(x, 0.66, 0.092) * s, 0.030 * s, 0.012 * s, 9)
	k.use(S.METAL, S.OWN, GOLD); _disc(k, p + Vector3(0, 0.39, 0.102) * s, 0.055 * s, 0.012 * s, 10); k.use(S.METAL, S.OWN, INK); k.box(p + Vector3(0, 0.585, 0.092) * s, Vector3(0.11, 0.018, 0.008) * s)
static func _cone(k: MuseKit, p: Vector3, s: float, dice: RandomNumberGenerator) -> void:
	k.use(S.GRAIN, S.OWN, Color(0.80, 0.55, 0.28)); k.lathe(PackedVector2Array([Vector2(0.015, 0), Vector2(0.17, 0.62), Vector2(0.19, 0.62), Vector2(0.19, 0.70), Vector2(0, 0.70)]), p, 12); var y := 0.76
	for i in 3: k.use(S.SMOOTH, S.OWN, _soft(dice)); k.ball(p + Vector3(0, y, 0), (0.185 - i * 0.025), 12, 0.9); y += 0.20 - i * 0.02
	k.use(S.SMOOTH, S.OWN, Color(0.75, 0.04, 0.06)); k.ball(p + Vector3(0, y + 0.0, 0), 0.045, 8); k.use(S.METAL, S.OWN, Color(0.7, 0.7, 0.7)); k.lathe(PackedVector2Array([Vector2(0.16, -0.10), Vector2(0.15, -0.08), Vector2(0.02, -0.06), Vector2(0.02, 0.06)]), p, 10)
static func _pile(k: MuseKit, p: Vector3, n: int, dice: RandomNumberGenerator) -> void: for i in n: _put(k, p + Vector3.UP * (i * 0.045), Basis(Vector3.UP, dice.randf_range(-0.35, 0.35)), func() -> void: _book(k, dice))
static func _book(k: MuseKit, dice: RandomNumberGenerator) -> void: k.use(S.CLOTH, S.OWN, Color.from_hsv(dice.randf(), 0.55, dice.randf_range(0.3, 0.7))); k.block(Vector3(-0.15, 0, -0.11), Vector3(0.15, 0.008, 0.11)); k.block(Vector3(-0.15, 0.034, -0.11), Vector3(0.15, 0.042, 0.11)); k.block(Vector3(-0.15, 0, 0.102), Vector3(0.15, 0.042, 0.11)); k.use(S.PALE, S.OWN, CREAM); k.block(Vector3(-0.142, 0.008, -0.10), Vector3(0.142, 0.034, 0.10), MuseKit.T | MuseKit.U)
static func _shelf_of_books(k: MuseKit, x: float, y: float, w: float, dice: RandomNumberGenerator) -> void: var o := x - w * 0.5; while o < x + w * 0.5 - 0.05: var t := dice.randf_range(0.022, 0.05); var tall := dice.randf_range(0.20, 0.31); k.use(S.CLOTH, S.OWN, Color.from_hsv(dice.randf(), 0.6, dice.randf_range(0.25, 0.7))); k.block(Vector3(o, y, -0.12), Vector3(o + t, y + tall, 0.06), MuseKit.U); k.use(S.METAL, S.OWN, GOLD); k.block(Vector3(o, y + tall * 0.74, 0.0601), Vector3(o + t, y + tall * 0.80, 0.061), MuseKit.U | MuseKit.T | MuseKit.L | MuseKit.R | MuseKit.K); o += t + 0.002
static func _hat(k: MuseKit, p: Vector3, i: int, dice: RandomNumberGenerator) -> void:
	var tone := Color.from_hsv(dice.randf(), 0.4, dice.randf_range(0.15, 0.6)); var c: PackedVector2Array
	match i % 4:
		0: c = PackedVector2Array([Vector2(0.20, 0.0), Vector2(0.20, 0.012), Vector2(0.115, 0.02), Vector2(0.105, 0.20), Vector2(0.125, 0.25), Vector2(0, 0.25)])
		1: c = PackedVector2Array([Vector2(0.18, 0.015), Vector2(0.175, 0.0), Vector2(0.12, 0.015), Vector2(0.118, 0.07), Vector2(0.09, 0.13), Vector2(0.04, 0.155), Vector2(0, 0.16)])
		2: c = PackedVector2Array([Vector2(0.27, -0.02), Vector2(0.20, 0.0), Vector2(0.12, 0.015), Vector2(0.11, 0.08), Vector2(0.07, 0.115), Vector2(0, 0.12)])
		_: c = PackedVector2Array([Vector2(0.33, 0.03), Vector2(0.30, 0.0), Vector2(0.13, 0.01), Vector2(0.10, 0.16), Vector2(0.05, 0.23), Vector2(0, 0.24)]); tone = Color(0.84, 0.66, 0.34)
	k.use(S.CLOTH, S.OWN, tone); k.lathe(c, p, 18); k.use(S.CLOTH, S.OWN, Color.from_hsv(dice.randf(), 0.75, 0.7)); k.lathe(PackedVector2Array([Vector2(0.123, 0.02), Vector2(0.121, 0.055)]), p, 18)
static func _pizza(k: MuseKit, p: Vector3, r: float, dice: RandomNumberGenerator) -> void:
	_put(k, p + Vector3(0, r * 0.75, 0), Basis(Vector3.RIGHT, 0.95), func() -> void:
		k.use(S.STUCCO, S.OWN, Color(0.74, 0.46, 0.20)); k.lathe(PackedVector2Array([Vector2(r * 0.95, 0), Vector2(r, 0.025), Vector2(r * 0.93, 0.05), Vector2(r * 0.88, 0.03)]), Vector3.ZERO, 20); k.use(S.STUCCO, S.OWN, Color(0.90, 0.62, 0.20)); k.lathe(PackedVector2Array([Vector2(r * 0.89, 0.03), Vector2(0, 0.036)]), Vector3.ZERO, 20)
		for i in 11: var a := i * 2.4; var q := r * 0.75 * sqrt((i + 0.5) / 11.0); k.use(S.SMOOTH, S.OWN, Color(0.66, 0.09, 0.05) if i % 3 else Color(0.18, 0.36, 0.10)); k.lathe(PackedVector2Array([Vector2(0.036, 0.034), Vector2(0.034, 0.046), Vector2(0, 0.046)]), Vector3(sin(a) * q, 0, cos(a) * q), 8))
static func _pizza_boxes(k: MuseKit, p: Vector3) -> void: for i in 7: k.use(S.PALE, S.OWN, CREAM if i % 2 else Color(0.70, 0.12, 0.08)); k.box(p + Vector3(0.01 * (i % 3), 0.025 + i * 0.05, 0), Vector3(0.46, 0.046, 0.46))
static func _guitar(k: MuseKit, p: Vector3, tone: Color) -> void:
	_put(k, p + Vector3(0, 0.02, 0), Basis(Vector3.RIGHT, -0.16), func() -> void:
		k.use(S.OAK, S.OWN, tone); _disc(k, Vector3(0, 0.22, 0), 0.185, 0.085, 18); _disc(k, Vector3(0, 0.48, 0), 0.140, 0.085, 16); k.block(Vector3(-0.105, 0.26, -0.0425), Vector3(0.105, 0.46, 0.0425)); k.use(S.SMOOTH, S.OWN, INK); _disc(k, Vector3(0, 0.40, 0.043), 0.050, 0.006, 12); k.block(Vector3(-0.055, 0.17, 0.042), Vector3(0.055, 0.195, 0.056)); k.use(S.OAK, S.OWN, Color(0.25, 0.14, 0.08)); k.block(Vector3(-0.026, 0.46, 0.01), Vector3(0.026, 1.05, 0.055)); k.block(Vector3(-0.045, 1.05, 0.0), Vector3(0.045, 1.20, 0.035)); k.use(S.METAL, S.OWN, Color(0.8, 0.8, 0.8))
		for x: float in [-0.012, 0.0, 0.012]: k.bar(Vector3(x, 0.19, 0.060), Vector3(x, 1.06, 0.060), 0.003))
static func _ice_bed(k: MuseKit, w: float) -> void: k.use(S.METAL, S.OWN, Color(0.70, 0.72, 0.73)); k.block(Vector3(-w * 0.47, 0, -0.32), Vector3(w * 0.47, 0.32, 0.34), MuseKit.U); k.use(S.STUCCO, S.OWN, Color(0.88, 0.94, 0.98)); k.quad(Vector3(-w * 0.46, 0.33, 0.33), Vector3(w * 0.46, 0.33, 0.33), Vector3(w * 0.46, 0.50, -0.31), Vector3(-w * 0.46, 0.50, -0.31))
static func _fish(k: MuseKit, p: Vector3, l: float, tone: Color) -> void:
	_put(k, p, Basis(Vector3.RIGHT, 0.25) * Basis(Vector3.UP, 1.25), func() -> void:
		k.use(S.METAL, S.OWN, tone); _egg(k, Vector3.ZERO, Vector3(l, l * 0.22, l * 0.36), 9); k.quad(Vector3(-l * 0.9, 0.0, -0.01), Vector3(-l * 1.35, 0.0, -l * 0.34), Vector3(-l * 1.22, 0.01, 0.0), Vector3(-l * 1.35, 0.0, l * 0.34)); k.quad(Vector3(-l * 1.35, 0.004, l * 0.34), Vector3(-l * 1.22, 0.014, 0.0), Vector3(-l * 1.35, 0.004, -l * 0.34), Vector3(-l * 0.9, 0.004, -0.01)); k.use(S.SMOOTH, S.OWN, INK); k.ball(Vector3(l * 0.70, l * 0.17, l * 0.02), 0.012, 5))
static func _wheel_of_cheese(k: MuseKit, p: Vector3, r: float, tall: float, rind: Color, cut: bool) -> void:
	var to := TAU if not cut else TAU * 0.80; k.use(S.STUCCO, S.OWN, rind); k.lathe(PackedVector2Array([Vector2(r * 0.96, 0), Vector2(r, 0.02), Vector2(r, tall - 0.02), Vector2(r * 0.96, tall)]), p, 18, 0.55, 0.55 + to); k.use(S.STUCCO, S.OWN, Color(0.95, 0.82, 0.42) if cut else rind.lightened(0.1)); k.lathe(PackedVector2Array([Vector2(r * 0.96, tall), Vector2(0, tall)]), p, 18, 0.55, 0.55 + to)
	if cut: for a: float in [0.55, 0.55 + to]: var d := Vector3(sin(a), 0, cos(a)) * r; k.quad(p, p + d, p + d + Vector3.UP * tall, p + Vector3.UP * tall); k.quad(p + d, p, p + Vector3.UP * tall, p + d + Vector3.UP * tall)
static func _helmet(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void: k.use(S.SMOOTH, S.OWN, Color.from_hsv(dice.randf(), 0.8, 0.75)); k.lathe(PackedVector2Array([Vector2(0.135, 0), Vector2(0.14, 0.05), Vector2(0.10, 0.13), Vector2(0.04, 0.16), Vector2(0, 0.165)]), p, 12, 0.0, TAU, true)
static func _tank(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void:
	k.use(S.PLANKS, S.OWN, WOOD); k.block(p + Vector3(-0.36, 0, -0.18), p + Vector3(0.36, 0.40, 0.18)); k.use(S.LAMP, S.OWN, Color(0.10, 0.42, 0.55), 0.55); k.face(p + Vector3(-0.34, 0.42, -0.16), Vector3(0.68, 0, 0), Vector3(0, 0.44, 0)); k.use(S.DIRT, S.OWN, Color(0.55, 0.45, 0.30)); k.block(p + Vector3(-0.34, 0.40, -0.16), p + Vector3(0.34, 0.46, 0.16))
	for i in 5: _egg(k.use(S.SMOOTH, S.OWN, [Color(0.95, 0.42, 0.06), Color(0.95, 0.80, 0.15), Color(0.85, 0.12, 0.10)][i % 3]), p + Vector3(dice.randf_range(-0.27, 0.27), dice.randf_range(0.54, 0.80), 0.02), Vector3(0.050, 0.028, 0.014), 6)
	k.use(S.METAL, S.OWN, INK)
	for y: float in [0.41, 0.87]: k.block(p + Vector3(-0.36, y, -0.18), p + Vector3(0.36, y + 0.025, 0.18))
	k.glass(p + Vector3(-0.35, 0.43, 0.17), Vector3(0.70, 0, 0), Vector3(0, 0.44, 0)); MuseFronts._leaves(k, p + Vector3(-0.30, 0.46, -0.10), p + Vector3(-0.12, 0.72, 0.0), dice, 8, 3.0)
static func _dog(k: MuseKit, p: Vector3, tone: Color) -> void:
	k.use(S.STUCCO, S.OWN, tone); _egg(k, p + Vector3(0, 0.27, -0.03), Vector3(0.13, 0.22, 0.14), 10); k.ball(p + Vector3(0, 0.56, 0.05), 0.115, 10); _egg(k, p + Vector3(0, 0.53, 0.16), Vector3(0.050, 0.042, 0.075), 7)
	for x: float in [-1.0, 1.0]: _egg(k, p + Vector3(x * 0.11, 0.53, 0.03), Vector3(0.028, 0.10, 0.05), 6); _egg(k, p + Vector3(x * 0.07, 0.12, 0.11), Vector3(0.035, 0.13, 0.040), 6); _egg(k, p + Vector3(x * 0.12, 0.06, 0.02), Vector3(0.06, 0.06, 0.13), 6)
	k.use(S.SMOOTH, S.OWN, INK); k.ball(p + Vector3(0, 0.55, 0.235), 0.022, 5)
	for x: float in [-0.045, 0.045]: k.ball(p + Vector3(x, 0.595, 0.145), 0.014, 5)
	k.use(S.CLOTH, S.OWN, Color(0.70, 0.08, 0.06)); k.lathe(PackedVector2Array([Vector2(0.105, 0.0), Vector2(0.095, 0.035)]), p + Vector3(0, 0.44, 0.02), 10)
static func _cat(k: MuseKit, p: Vector3, tone: Color) -> void:
	k.use(S.STUCCO, S.OWN, tone); _egg(k, p + Vector3(0, 0.08, 0), Vector3(0.20, 0.085, 0.13), 10); k.ball(p + Vector3(0.15, 0.14, 0.06), 0.075, 9)
	for x: float in [-0.04, 0.04]: k.lathe(PackedVector2Array([Vector2(0.026, 0), Vector2(0, 0.055)]), p + Vector3(0.15 + x, 0.195, 0.05), 4)
	k.wire([p + Vector3(-0.18, 0.06, 0.02), p + Vector3(-0.22, 0.05, 0.10), p + Vector3(-0.12, 0.04, 0.15), p + Vector3(0.0, 0.04, 0.16)], 0.032)
static func _cushion(k: MuseKit, p: Vector3, r: float, tone: Color) -> void: k.use(S.CLOTH, S.OWN, tone); k.lathe(PackedVector2Array([Vector2(r * 0.8, 0), Vector2(r, 0.05), Vector2(r * 0.92, 0.11), Vector2(r * 0.5, 0.12), Vector2(0, 0.11)]), p, 14, 0.0, TAU, true)
static func _clock(k: MuseKit, p: Vector3, r: float) -> void:
	k.use(S.OAK, S.OWN, WOOD); _disc(k, p, r, 0.06, 20); k.use(S.METAL, S.OWN, GOLD); _torus_up(k, p + Vector3(0, 0, 0.03), r * 0.94, 0.014, 20, 5); k.use(S.PALE, S.OWN, CREAM); _disc(k, p + Vector3(0, 0, 0.032), r * 0.88, 0.006, 20); k.use(S.SMOOTH, S.OWN, INK)
	for i in 12: var a := TAU * i / 12.0; k.bar(p + Vector3(sin(a) * r * 0.70, cos(a) * r * 0.70, 0.038), p + Vector3(sin(a) * r * 0.80, cos(a) * r * 0.80, 0.038), 0.012, 0.006)
	k.bar(p + Vector3(0, 0, 0.042), p + Vector3(-0.42, 0.30, 0.042 / r) * r, 0.016, 0.006); k.bar(p + Vector3(0, 0, 0.044), p + Vector3(0.44, 0.52, 0.044 / r) * r, 0.011, 0.006)
static func _long_clock(k: MuseKit, p: Vector3) -> void: k.use(S.OAK, S.OWN, Color(0.40, 0.20, 0.10)); k.block(p + Vector3(-0.19, 0, -0.10), p + Vector3(0.19, 0.30, 0.12)); k.block(p + Vector3(-0.14, 0.30, -0.08), p + Vector3(0.14, 1.15, 0.09)); k.block(p + Vector3(-0.19, 1.15, -0.10), p + Vector3(0.19, 1.60, 0.12)); k.quad(p + Vector3(-0.21, 1.60, 0.12), p + Vector3(0.21, 1.60, 0.12), p + Vector3(0.0, 1.76, 0.12), p + Vector3(0.0, 1.76, 0.12)); _clock(k, p + Vector3(0, 1.38, 0.11), 0.145); k.use(S.SMOOTH, S.OWN, Color(0.10, 0.06, 0.04)); k.face(p + Vector3(-0.09, 0.38, 0.092), Vector3(0.18, 0, 0), Vector3(0, 0.68, 0)); k.use(S.METAL, S.OWN, GOLD); k.bar(p + Vector3(0, 0.98, 0.096), p + Vector3(0.03, 0.52, 0.096), 0.010, 0.006); _disc(k, p + Vector3(0.03, 0.50, 0.10), 0.055, 0.010, 12)
static func _sweet_jar(k: MuseKit, p: Vector3, r: float, tall: float, tone: Color, dice: RandomNumberGenerator) -> void:
	for y in 4: for i in 6: var a := TAU * (i + 0.5 * (y % 2)) / 6.0; k.use(S.SMOOTH, S.OWN, tone if (i + y) % 2 else Color.from_hsv(fposmod(tone.h + 0.45, 1.0), 0.6, 0.95)); k.ball(p + Vector3(sin(a) * r * 0.66, 0.05 + y * 0.062, cos(a) * r * 0.66), 0.038, 5)
	k.use(S.METAL, S.OWN, GOLD); k.lathe(PackedVector2Array([Vector2(r * 0.70, tall - 0.05), Vector2(r * 0.74, tall - 0.01), Vector2(r * 0.4, tall + 0.03), Vector2(0.02, tall + 0.04), Vector2(0.025, tall + 0.07), Vector2(0, tall + 0.08)]), p, 12); k.glass(p + Vector3(-r, 0, r * 0.95), Vector3(r * 2.0, 0, 0), Vector3(0, tall - 0.04, 0))
static func _lolly(k: MuseKit, p: Vector3, tall: float, dice: RandomNumberGenerator) -> void:
	k.use(S.PALE, S.OWN, CREAM); k.bar(p, p + Vector3.UP * tall, 0.014); var hue := dice.randf()
	for i in 4: k.use(S.SMOOTH, S.OWN, Color.from_hsv(hue, 0.8, 0.9) if i % 2 == 0 else CREAM); _disc(k, p + Vector3(0, tall + 0.06, 0), 0.095 - i * 0.022, 0.024 + i * 0.004, 14)
static func _tins(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void: for q: Vector2 in [Vector2(-0.14, 0), Vector2(0, 0), Vector2(0.14, 0), Vector2(-0.07, 0.19), Vector2(0.07, 0.19), Vector2(0, 0.38)]: var o := p + Vector3(q.x, q.y, 0); k.use(S.METAL, S.OWN, Color.from_hsv(dice.randf(), 0.55, 0.45)); k.lathe(PackedVector2Array([Vector2(0.062, 0), Vector2(0.062, 0.15)]), o, 10); k.use(S.PALE, S.OWN, CREAM); k.lathe(PackedVector2Array([Vector2(0.0635, 0.05), Vector2(0.0635, 0.11)]), o, 10); k.use(S.METAL, S.OWN, GOLD); k.lathe(PackedVector2Array([Vector2(0.066, 0.15), Vector2(0.066, 0.18), Vector2(0, 0.18)]), o, 10)
static func _teapot(k: MuseKit, p: Vector3, r: float, tone: Color) -> void: k.use(S.GLAZED if tone.v < 0.6 else S.SMOOTH, S.OWN, tone); k.lathe(PackedVector2Array([Vector2(r * 0.55, 0), Vector2(r * 0.95, 0.05), Vector2(r, 0.11), Vector2(r * 0.72, 0.18), Vector2(r * 0.42, 0.20), Vector2(r * 0.40, 0.215), Vector2(r * 0.14, 0.235), Vector2(r * 0.16, 0.265), Vector2(0, 0.275)]), p, 14, 0.0, TAU, true); k.wire([p + Vector3(r * 0.9, 0.09, 0), p + Vector3(r * 1.35, 0.13, 0), p + Vector3(r * 1.6, 0.20, 0)], 0.032); k.wire([p + Vector3(-r * 0.75, 0.17, 0), p + Vector3(-r * 1.35, 0.19, 0), p + Vector3(-r * 1.45, 0.11, 0), p + Vector3(-r * 0.92, 0.05, 0)], 0.022)
static func _shoe(k: MuseKit, p: Vector3, tone: Color, boot: bool) -> void:
	k.use(S.CLOTH, S.OWN, tone); _egg(k, p + Vector3(0, 0.045, 0.06), Vector3(0.043, 0.042, 0.085), 8); _egg(k, p + Vector3(0, 0.06, -0.055), Vector3(0.040, 0.060, 0.060), 8); if boot: k.lathe(PackedVector2Array([Vector2(0.040, 0.05), Vector2(0.046, 0.24), Vector2(0.050, 0.25), Vector2(0, 0.24)]), p + Vector3(0, 0, -0.055), 9)
	k.use(S.SMOOTH, S.OWN, Color(0.08, 0.06, 0.05)); k.block(p + Vector3(-0.040, 0, -0.11), p + Vector3(0.040, 0.018, 0.135))
static func _kite(k: MuseKit, p: Vector3, r: float, dice: RandomNumberGenerator) -> void:
	var hue := dice.randf(); var c := [p + Vector3(0, r * 1.1, 0), p + Vector3(r * 0.8, 0.12 * r, 0), p + Vector3(0, -r * 1.25, 0), p + Vector3(-r * 0.8, 0.12 * r, 0)]; var m := p + Vector3(0, 0.12 * r, 0.06)
	for i in 4: k.use(S.CLOTH, S.OWN, Color.from_hsv(fposmod(hue + 0.13 * i, 1.0), 0.75, 0.9)); var a: Vector3 = c[i]; var b: Vector3 = c[(i + 1) % 4]; k.quad(m, b, a, a); k.quad(b, m, a, a)
	var last := c[2] as Vector3
	for i in 7: var q := (c[2] as Vector3) + Vector3(sin(i * 1.2) * 0.06, -(i + 1) * 0.10, 0.02); k.use(S.CLOTH, S.OWN, CREAM); k.bar(last, q, 0.006); k.use(S.CLOTH, S.OWN, Color.from_hsv(fposmod(hue + 0.2 * i, 1.0), 0.7, 0.9)); _egg(k, q, Vector3(0.045, 0.018, 0.010), 5); last = q
static func _balloon(k: MuseKit, p: Vector3, hand: Vector3, dice: RandomNumberGenerator) -> void: k.use(S.SMOOTH, S.OWN, Color.from_hsv(dice.randf(), 0.75, 0.9)); _egg(k, p, Vector3(0.12, 0.145, 0.12), 12); k.use(S.PALE, S.OWN, CREAM); k.bar(p + Vector3.DOWN * 0.14, hand, 0.004)
static func _record(k: MuseKit, p: Vector3, r: float, dice: RandomNumberGenerator) -> void: _put(k, p, Basis(Vector3.RIGHT, -0.18), func() -> void: k.use(S.PAINT, S.OWN, Color(0.022, 0.022, 0.024)); _disc(k, Vector3.ZERO, r, 0.012, 22); k.use(S.PALE, S.OWN, Color.from_hsv(dice.randf(), 0.75, 0.85)); _disc(k, Vector3(0, 0, 0.007), r * 0.36, 0.004, 14); k.use(S.PAINT, S.OWN, INK); _disc(k, Vector3(0, 0, 0.010), 0.010, 0.003, 6))
static func _gramophone(k: MuseKit, p: Vector3) -> void: k.use(S.OAK, S.OWN, WOOD); k.block(p + Vector3(-0.19, 0, -0.17), p + Vector3(0.19, 0.17, 0.17)); k.use(S.PAINT, S.OWN, INK); k.lathe(PackedVector2Array([Vector2(0.15, 0.17), Vector2(0.15, 0.185), Vector2(0, 0.185)]), p, 16); k.use(S.METAL, S.OWN, GOLD); k.wire([p + Vector3(0.13, 0.17, -0.12), p + Vector3(0.13, 0.36, -0.12), p + Vector3(0.05, 0.40, -0.05)], 0.028); _put(k, p + Vector3(0.05, 0.40, -0.05), Basis(Vector3.RIGHT, 1.05) * Basis(Vector3.BACK, 0.25), func() -> void: k.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.05, 0.12), Vector2(0.11, 0.24), Vector2(0.24, 0.34), Vector2(0.10, 0.235), Vector2(0.0, 0.10)]), Vector3.ZERO, 14))
static func _lantern(k: MuseKit, p: Vector3, tone: Color) -> void:
	k.use(S.LAMP, S.OWN, tone, 0.45); _egg(k, p, Vector3(0.15, 0.17, 0.15), 14); k.use(S.METAL, S.OWN, GOLD)
	for y: float in [-0.175, 0.15]: k.lathe(PackedVector2Array([Vector2(0.07, y), Vector2(0.07, y + 0.03), Vector2(0, y + 0.03)]), p, 10)
	k.bar(p + Vector3.UP * 0.18, p + Vector3.UP * 0.42, 0.008); k.use(S.CLOTH, S.OWN, tone); k.bar(p + Vector3.DOWN * 0.175, p + Vector3.DOWN * 0.30, 0.024)
static func _bowl(k: MuseKit, p: Vector3, r: float, dice: RandomNumberGenerator) -> void:
	k.use(S.SMOOTH, S.OWN, [Color(0.16, 0.30, 0.50), Color(0.62, 0.10, 0.07), CREAM][dice.randi_range(0, 2)]); k.lathe(PackedVector2Array([Vector2(r * 0.42, 0), Vector2(r * 0.80, 0.06), Vector2(r, 0.13), Vector2(r * 0.94, 0.13), Vector2(r * 0.9, 0.105)]), p, 16); k.use(S.STUCCO, S.OWN, Color(0.92, 0.74, 0.38)); k.lathe(PackedVector2Array([Vector2(r * 0.92, 0.105), Vector2(0, 0.125)]), p, 16)
	for i in 5: k.use(S.SMOOTH, S.OWN, [Color(0.30, 0.50, 0.14), Color(0.90, 0.42, 0.22), CREAM][i % 3]); _egg(k, p + Vector3(sin(i * 1.3) * r * 0.5, 0.13, cos(i * 1.3) * r * 0.5), Vector3(0.035, 0.018, 0.026), 6)
	k.use(S.GRAIN, S.OWN, Color(0.55, 0.30, 0.14))
	for x: float in [0.0, 0.025]: k.bar(p + Vector3(x - 0.02, 0.12, 0), p + Vector3(x + r * 1.2, 0.33, -0.05), 0.010)
static func _burger(k: MuseKit, p: Vector3, r: float) -> void:
	for q: Array in [[Color(0.74, 0.44, 0.18), 0.94, 0.0, 0.08], [Color(0.25, 0.13, 0.07), 1.0, 0.08, 0.16], [Color(0.95, 0.66, 0.10), 1.04, 0.16, 0.185], [Color(0.70, 0.09, 0.05), 0.96, 0.185, 0.225], [Color(0.36, 0.58, 0.14), 1.09, 0.225, 0.255]]: k.use(S.STUCCO, S.OWN, q[0]); k.lathe(PackedVector2Array([Vector2(r * q[1] * 0.95, q[2]), Vector2(r * q[1], lerpf(q[2], q[3], 0.5)), Vector2(r * q[1] * 0.95, q[3]), Vector2(0, q[3])]), p, 20)
	k.use(S.STUCCO, S.OWN, Color(0.76, 0.46, 0.18)); k.lathe(PackedVector2Array([Vector2(r * 0.95, 0.255), Vector2(r * 0.98, 0.30), Vector2(r * 0.80, 0.39), Vector2(r * 0.45, 0.445), Vector2(0, 0.46)]), p, 20, 0.0, TAU, true); k.use(S.SMOOTH, S.OWN, CREAM)
	for i in 16: var a := i * 2.4; var m := r * 0.78 * sqrt((i + 0.5) / 16.0); _egg(k, p + Vector3(sin(a) * m, 0.462 - pow(m / r, 2.4) * 0.12, cos(a) * m), Vector3(0.012, 0.007, 0.008), 4)
static func _shake(k: MuseKit, p: Vector3, tone: Color) -> void: k.use(S.SMOOTH, S.OWN, tone); k.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.085, 0.03), Vector2(0.035, 0.07), Vector2(0.075, 0.14), Vector2(0.115, 0.50), Vector2(0.12, 0.52), Vector2(0, 0.52)]), p, 14); k.use(S.SMOOTH, S.OWN, CREAM); k.ball(p + Vector3(0, 0.55, 0), 0.10, 10, 0.75); k.ball(p + Vector3(0.01, 0.62, 0), 0.06, 8); k.use(S.SMOOTH, S.OWN, Color(0.75, 0.04, 0.06)); k.ball(p + Vector3(0.0, 0.69, 0), 0.030, 7); k.use(S.PALE, S.OWN, Color(0.80, 0.12, 0.10)); k.bar(p + Vector3(-0.04, 0.50, 0.03), p + Vector3(-0.12, 0.84, 0.05), 0.018)
static func _donut(k: MuseKit, p: Vector3, big: float, small: float, dice: RandomNumberGenerator, up: bool) -> void:
	var ice: Color = [Color(0.95, 0.45, 0.62), Color(0.28, 0.14, 0.08), Color(0.95, 0.90, 0.80), Color(0.45, 0.75, 0.85)][dice.randi_range(0, 3)]; var was := k.xf; k.xf = was * Transform3D(Basis(Vector3.RIGHT, 1.28) if up else Basis(), p)
	k.use(S.STUCCO, S.OWN, Color(0.74, 0.47, 0.20)); _torus(k, Vector3.ZERO, big, small, 20, 9); k.use(S.SMOOTH, S.OWN, ice); _torus(k, Vector3(0, small * 0.07, 0), big, small * 1.03, 20, 6, 0.10, PI - 0.10)
	if up:
		for i in 34: var a := i * 2.4; var m := dice.randf_range(0.5, 2.6); k.use(S.SMOOTH, S.OWN, Color.from_hsv(dice.randf(), 0.75, 0.95)); k.box(Vector3(sin(a) * (big + cos(m) * small * 1.08), sin(m) * small * 1.10 + 0.007, cos(a) * (big + cos(m) * small * 1.08)), Vector3(0.034, 0.010, 0.010))
	k.xf = was
static func _cactus(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void:
	_bucket(k, p, 0.11, 0.17); var g := Color(0.16, 0.38, 0.16); k.use(S.BOARDS, S.OWN, g, 0.0, true); k.lathe(PackedVector2Array([Vector2(0.075, 0.15), Vector2(0.085, 0.45), Vector2(0.06, 0.60), Vector2(0, 0.64)]), p, 9, 0.0, TAU, true)
	for s: float in [-1.0, 1.0]: var y := dice.randf_range(0.28, 0.42); k.bar(p + Vector3(s * 0.06, y, 0), p + Vector3(s * 0.17, y, 0), 0.055); k.lathe(PackedVector2Array([Vector2(0.034, y - 0.02), Vector2(0.034, y + 0.13), Vector2(0, y + 0.16)]), p + Vector3(s * 0.17, 0, 0), 7, 0.0, TAU, true)
	k.use(S.SMOOTH, S.OWN, Color(0.92, 0.32, 0.50)); k.ball(p + Vector3(0, 0.655, 0.01), 0.030, 6)
static func _mannequin(k: MuseKit, p: Vector3, tone: Color, coat: bool) -> void:
	k.use(S.OAK, S.OWN, WOOD); k.lathe(PackedVector2Array([Vector2(0.16, 0), Vector2(0.15, 0.02), Vector2(0.02, 0.04), Vector2(0.02, 0.62)]), p, 12); k.use(S.CLOTH, S.OWN, tone); _put(k, p, Basis.from_scale(Vector3(1.0, 1.0, 0.62)), func() -> void: k.lathe(PackedVector2Array([Vector2(0.23 if coat else 0.17, 0.52 if coat else 0.66), Vector2(0.185, 0.80), Vector2(0.155, 0.96), Vector2(0.20, 1.18), Vector2(0.215, 1.30), Vector2(0.17, 1.385), Vector2(0.065, 1.42)]), Vector3.ZERO, 16, 0.0, TAU, true)); k.use(S.PALE, S.OWN, CREAM); k.lathe(PackedVector2Array([Vector2(0.062, 1.40), Vector2(0.058, 1.50), Vector2(0, 1.52)]), p, 10); k.quad(p + Vector3(-0.045, 1.385, 0.105), p + Vector3(0.0, 1.12, 0.138), p + Vector3(0.045, 1.385, 0.105), p + Vector3(0, 1.40, 0.09))
	k.use(S.SMOOTH, S.OWN, GOLD)
	for i in 3: k.ball(p + Vector3(0.012, 1.08 - i * 0.11, 0.128), 0.011, 5)
	k.use(S.CLOTH, S.OWN, Color(0.62, 0.08, 0.08)); k.quad(p + Vector3(-0.02, 1.35, 0.125), p + Vector3(0.0, 1.13, 0.143), p + Vector3(0.02, 1.35, 0.125), p + Vector3(0.0, 1.375, 0.115))
	for s: float in [-1.0, 1.0]: k.use(S.CLOTH, S.OWN, tone.darkened(0.12)); k.bar(p + Vector3(s * 0.205, 1.30, 0), p + Vector3(s * 0.245, 0.86, 0.02), 0.085)
static func _roll(k: MuseKit, p: Vector3, r: float, tall: float, tone: Color) -> void: k.use(S.CLOTH, S.OWN, tone); k.lathe(PackedVector2Array([Vector2(r, 0), Vector2(r, tall), Vector2(0, tall)]), p, 9)
static func _washer(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void:
	k.use(S.PAINT, S.OWN, Color(0.90, 0.91, 0.91)); k.block(p + Vector3(-0.31, 0, -0.26), p + Vector3(0.31, 0.85, 0.26), MuseKit.U); k.use(S.METAL, S.OWN, Color(0.62, 0.64, 0.66)); _torus_up(k, p + Vector3(0, 0.40, 0.265), 0.20, 0.028, 20, 6); k.use(S.LAMP, S.OWN, Color(0.16, 0.36, 0.46), 0.30); _disc(k, p + Vector3(0, 0.40, 0.262), 0.19, 0.01, 18)
	for i in 4: k.use(S.CLOTH, S.OWN, _soft(dice)); _egg(k, p + Vector3(dice.randf_range(-0.10, 0.10), 0.33 + dice.randf_range(-0.05, 0.08), 0.266), Vector3(0.06, 0.045, 0.010), 6)
	k.use(S.METAL, S.OWN, INK); k.block(p + Vector3(-0.26, 0.71, 0.26), p + Vector3(0.26, 0.80, 0.266)); k.use(S.LAMP, S.OWN, Color(0.25, 0.9, 0.5), 0.7); k.block(p + Vector3(0.12, 0.74, 0.266), p + Vector3(0.20, 0.77, 0.269)); k.use(S.METAL, S.OWN, Color(0.75, 0.75, 0.75)); _disc(k, p + Vector3(-0.17, 0.755, 0.272), 0.030, 0.02, 10)
static func _jar(k: MuseKit, p: Vector3, r: float, tall: float, tone: Color) -> void: k.use(S.GLAZED if tone.v < 0.5 else S.SMOOTH, S.OWN, tone); k.lathe(PackedVector2Array([Vector2(r * 0.9, 0), Vector2(r, 0.02), Vector2(r, tall * 0.72), Vector2(r * 0.72, tall * 0.84)]), p, 12); k.use(S.PALE, S.OWN, CREAM); k.lathe(PackedVector2Array([Vector2(r * 1.01, tall * 0.22), Vector2(r * 1.01, tall * 0.55)]), p, 6, -0.9, 0.9); k.use(S.METAL, S.OWN, GOLD); k.lathe(PackedVector2Array([Vector2(r * 0.78, tall * 0.84), Vector2(r * 0.78, tall * 0.98), Vector2(0, tall)]), p, 12)
static func _tin(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void: k.use(S.METAL, S.OWN, Color(0.62, 0.63, 0.64)); k.lathe(PackedVector2Array([Vector2(0.10, 0), Vector2(0.10, 0.20), Vector2(0.092, 0.205), Vector2(0, 0.20)]), p, 12); k.use(S.PALE, S.OWN, Color.from_hsv(dice.randf(), 0.7, 0.75)); k.lathe(PackedVector2Array([Vector2(0.1035, 0.03), Vector2(0.1035, 0.17)]), p, 12)
static func _tool(k: MuseKit, p: Vector3, i: int, dice: RandomNumberGenerator) -> void:
	match i % 4:
		0: k.use(S.GRAIN, S.OWN, Color(0.62, 0.36, 0.16)); k.bar(p + Vector3(0, -0.24, 0), p + Vector3(0, 0.12, 0), 0.030); k.use(S.METAL, S.OWN, Color(0.32, 0.33, 0.35)); k.block(p + Vector3(-0.085, 0.11, -0.022), p + Vector3(0.075, 0.165, 0.022))
		1: k.use(S.METAL, S.OWN, Color(0.62, 0.64, 0.66)); k.bar(p + Vector3(0, -0.18, 0), p + Vector3(0, 0.12, 0), 0.032, 0.014); _torus_up(k, p + Vector3(0, 0.155, 0), 0.036, 0.013, 10, 5); _torus_up(k, p + Vector3(0, -0.20, 0), 0.028, 0.012, 10, 5)
		2: k.use(S.METAL, S.OWN, Color(0.70, 0.71, 0.72)); k.quad(p + Vector3(-0.055, -0.24, 0), p + Vector3(-0.025, -0.24, 0), p + Vector3(0.055, 0.10, 0), p + Vector3(-0.055, 0.10, 0)); k.use(S.GRAIN, S.OWN, Color(0.66, 0.16, 0.08)); k.block(p + Vector3(-0.065, 0.10, -0.016), p + Vector3(0.060, 0.20, 0.016))
		3: k.use(S.METAL, S.OWN, Color(0.62, 0.64, 0.66)); k.bar(p + Vector3(0, -0.22, 0), p + Vector3(0, 0.04, 0), 0.013); k.use(S.PAINT, S.OWN, Color.from_hsv(dice.randf(), 0.8, 0.7)); k.bar(p + Vector3(0, 0.03, 0), p + Vector3(0, 0.17, 0), 0.036)
static func _palm(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void:
	k.use(S.GRAIN, S.OWN, Color(0.36, 0.26, 0.15)); k.bar(p, p + Vector3(0.03, 0.55, 0), 0.05)
	for i in 11: var a := TAU * i / 11.0 + dice.randf() * 0.3; var d := Vector3(sin(a), 0, cos(a)); var o := p + Vector3(0.03, 0.55, 0); var s := d.cross(Vector3.UP) * 0.05; k.use(S.SMOOTH, S.OWN, Color(0.16, 0.36 + dice.randf() * 0.12, 0.12)); var m := o + d * 0.26 + Vector3.UP * 0.24; var e := o + d * 0.50 + Vector3.UP * 0.02; k.quad(o - s * 0.3, o + s * 0.3, m + s, m - s); k.quad(m - s, m + s, e, e); k.quad(o + s * 0.3, o - s * 0.3, m - s, m + s); k.quad(m + s, m - s, e, e)
static func _case(k: MuseKit, p: Vector3, s: Vector3, tone: Color) -> void:
	var c := p + Vector3.UP * s.y * 0.5; k.use(S.CLOTH, S.OWN, tone); k.box(c, s); k.use(S.CLOTH, S.OWN, tone.darkened(0.45))
	for x: float in [-0.28, 0.28]: k.box(c + Vector3(x * s.x, 0, 0), Vector3(0.035, s.y + 0.008, s.z + 0.008))
	k.use(S.METAL, S.OWN, GOLD); k.box(c + Vector3(0, 0, s.z * 0.5), Vector3(0.05, 0.03, 0.012)); k.use(S.CLOTH, S.OWN, tone.darkened(0.45)); k.wire([c + Vector3(-0.08, 0.0, s.z * 0.5 + 0.005), c + Vector3(-0.07, 0.03, s.z * 0.5 + 0.04), c + Vector3(0.07, 0.03, s.z * 0.5 + 0.04), c + Vector3(0.08, 0.0, s.z * 0.5 + 0.005)], 0.016)
static func _bill(k: MuseKit, p: Vector3, w: float, tall: float, dice: RandomNumberGenerator) -> void: var was := k.xf; k.xf = was * Transform3D(Basis(Vector3.RIGHT, -0.16), p); k.use(S.PAINT, S.OWN, INK); k.block(Vector3(-w * 0.5 - 0.018, -0.018, -0.02), Vector3(w * 0.5 + 0.018, tall + 0.018, -0.002)); k.shop = dice.randi_range(0, MuseTrades.ALL.size() - 1); k.board(Vector3(-w * 0.5, 0, 0.002), Vector3(w, 0, 0), Vector3(0, tall, 0), MuseShops.BILL, 0.2); k.shop = -1; k.xf = was
static func _easel(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void:
	k.use(S.GRAIN, S.OWN, Color(0.52, 0.34, 0.19))
	for x: float in [-1.0, 1.0]: k.bar(p + Vector3(x * 0.30, 0, 0.10), p + Vector3(x * 0.03, 1.52, -0.08), 0.035)
	k.bar(p + Vector3(0, 0, -0.30), p + Vector3(0, 1.45, -0.09), 0.035); k.bar(p + Vector3(-0.34, 0.46, 0.09), p + Vector3(0.34, 0.46, 0.09), 0.05, 0.03); _bill(k, p + Vector3(0, 0.49, 0.17), 0.60, 0.84, dice)
static func _sculpture(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void:
	match dice.randi_range(0, 2):
		0: k.use(S.SMOOTH, S.OWN, Color(0.86, 0.16, 0.10)); _torus_up(k, p + Vector3(0, 0.24, 0), 0.17, 0.055, 18, 8)
		1: for i in 4: k.use(S.SMOOTH, S.OWN, [Color(0.20, 0.22, 0.24), Color(0.80, 0.78, 0.74)][i % 2]); _egg(k, p + Vector3(0.03 * (i % 2), 0.07 + i * 0.125, 0), Vector3(0.14 - i * 0.022, 0.066, 0.11 - i * 0.018), 10)
		_: k.use(S.METAL, S.OWN, GOLD); for i in 9: var a := i * 0.42; k.box(p + Vector3(sin(a) * 0.05, 0.04 + i * 0.062, 0), Vector3(0.22 - i * 0.014, 0.055, 0.10))
static func _hero(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void:
	var hue := dice.randf(); k.use(S.CLOTH, S.OWN, Color.from_hsv(hue, 0.85, 0.55))
	for x: float in [-0.07, 0.07]: k.bar(p + Vector3(x * 1.4, 0, 0), p + Vector3(x, 0.55, 0), 0.09)
	_egg(k, p + Vector3(0, 0.76, 0), Vector3(0.15, 0.25, 0.10), 10)
	for s: float in [-1.0, 1.0]: k.wire([p + Vector3(s * 0.13, 0.94, 0), p + Vector3(s * 0.30, 0.74, 0.02), p + Vector3(s * 0.13, 0.60, 0.09)], 0.065)
	k.use(S.CLOTH, S.OWN, Color.from_hsv(fposmod(hue + 0.45, 1.0), 0.85, 0.75)); k.quad(p + Vector3(0.13, 0.98, -0.07), p + Vector3(-0.13, 0.98, -0.07), p + Vector3(-0.30, 0.10, -0.24), p + Vector3(0.30, 0.10, -0.24)); k.quad(p + Vector3(-0.30, 0.10, -0.23), p + Vector3(0.30, 0.10, -0.23), p + Vector3(0.13, 0.98, -0.06), p + Vector3(-0.13, 0.98, -0.06)); _disc(k, p + Vector3(0, 0.84, 0.095), 0.06, 0.02, 12); k.use(S.SMOOTH, S.OWN, Color(0.80, 0.58, 0.44)); k.ball(p + Vector3(0, 1.10, 0), 0.10, 10); k.use(S.SMOOTH, S.OWN, INK); k.lathe(PackedVector2Array([Vector2(0.104, 1.11), Vector2(0.104, 1.16)]), p, 12); k.lathe(PackedVector2Array([Vector2(0.103, 1.17), Vector2(0.06, 1.20), Vector2(0, 1.215)]), p, 10)
static func _rocket(k: MuseKit, p: Vector3, tall: float) -> void:
	var r := tall * 0.135; k.use(S.PAINT, S.OWN, CREAM); k.lathe(PackedVector2Array([Vector2(r * 0.55, tall * 0.13), Vector2(r * 0.95, tall * 0.28), Vector2(r, tall * 0.48), Vector2(r * 0.82, tall * 0.72)]), p, 16, 0.0, TAU, true); k.use(S.PAINT, S.OWN, Color(0.74, 0.09, 0.05)); k.lathe(PackedVector2Array([Vector2(r * 0.82, tall * 0.72), Vector2(r * 0.45, tall * 0.88), Vector2(0, tall)]), p, 16, 0.0, TAU, true); k.lathe(PackedVector2Array([Vector2(r * 0.995, tall * 0.36), Vector2(r * 1.02, tall * 0.42)]), p, 16); k.use(S.METAL, S.OWN, Color(0.30, 0.31, 0.33)); k.lathe(PackedVector2Array([Vector2(r * 0.62, tall * 0.06), Vector2(r * 0.42, tall * 0.13)]), p, 14)
	for i in 3: var a := TAU * i / 3.0 + 0.5; var d := Vector3(sin(a), 0, cos(a)); k.use(S.PAINT, S.OWN, Color(0.74, 0.09, 0.05)); var q := [p + d * r * 0.75 + Vector3.UP * tall * 0.17, p + d * r * 2.0 + Vector3.UP * 0.0, p + d * r * 2.0 + Vector3.UP * tall * 0.10, p + d * r * 0.93 + Vector3.UP * tall * 0.36]; k.quad(q[0], q[1], q[2], q[3]); k.quad(q[1], q[0], q[3], q[2])
	k.use(S.METAL, S.OWN, GOLD); _torus_up(k, p + Vector3(0, tall * 0.58, r * 0.90), r * 0.36, 0.014, 14, 5); k.use(S.LAMP, S.OWN, Color(0.40, 0.75, 0.90), 0.4); _disc(k, p + Vector3(0, tall * 0.58, r * 0.90), r * 0.34, 0.02, 12)
static func _planet(k: MuseKit, p: Vector3, r: float, i: int, dice: RandomNumberGenerator) -> void: k.use(S.STUCCO, S.OWN, [Color(0.82, 0.56, 0.30), Color(0.25, 0.45, 0.68), Color(0.72, 0.30, 0.18), Color(0.70, 0.66, 0.52)][i % 4]); k.ball(p, r, 14); k.use(S.PALE, S.OWN, CREAM); k.bar(p + Vector3.UP * r, p + Vector3.UP * (r + 0.6), 0.003); if i % 2: _put(k, p, Basis(Vector3.BACK, 0.35), func() -> void: k.use(S.STUCCO, S.OWN, Color(0.86, 0.74, 0.52)); k.lathe(PackedVector2Array([Vector2(r * 1.25, -0.004), Vector2(r * 1.75, -0.004), Vector2(r * 1.75, 0.004), Vector2(r * 1.25, 0.004)]), Vector3.ZERO, 22))
static func _helmet_space(k: MuseKit, p: Vector3) -> void: k.use(S.PAINT, S.OWN, CREAM); k.ball(p, 0.17, 14); k.use(S.METAL, S.OWN, Color(0.55, 0.38, 0.10)); _egg(k, p + Vector3(0, 0.01, 0.06), Vector3(0.125, 0.095, 0.125), 12); k.use(S.METAL, S.OWN, Color(0.6, 0.6, 0.62)); _torus(k, p + Vector3(0, -0.13, 0), 0.13, 0.025, 14, 6)
static func _dino(k: MuseKit, p: Vector3, s: float, tone: Color) -> void:
	k.use(S.STUCCO, S.OWN, tone)
	for q: Array in [[Vector3(-0.02, 0.36, 0), Vector3(0.27, 0.18, 0.15)], [Vector3(0.26, 0.48, 0), Vector3(0.11, 0.11, 0.08)], [Vector3(0.34, 0.64, 0), Vector3(0.075, 0.12, 0.06)], [Vector3(0.40, 0.80, 0), Vector3(0.065, 0.10, 0.05)], [Vector3(0.47, 0.90, 0), Vector3(0.105, 0.06, 0.062)], [Vector3(-0.30, 0.34, 0), Vector3(0.14, 0.09, 0.075)], [Vector3(-0.46, 0.28, 0), Vector3(0.12, 0.055, 0.045)], [Vector3(-0.60, 0.22, 0), Vector3(0.10, 0.032, 0.028)]]: _egg(k, p + (q[0] as Vector3) * s, (q[1] as Vector3) * s, 10)
	for x: float in [-0.16, 0.14]: for z: float in [-0.09, 0.09]: k.lathe(PackedVector2Array([Vector2(0.060, 0), Vector2(0.050, 0.05), Vector2(0.055, 0.30)]), p + Vector3(x, 0, z) * s, 8) if s > 0.9 else k.bar(p + Vector3(x, 0, z) * s, p + Vector3(x, 0.3, z) * s, 0.09 * s)
	k.use(S.STUCCO, S.OWN, tone.lightened(0.25))
	for i in 6: var x := -0.34 + i * 0.105; k.lathe(PackedVector2Array([Vector2(0.032 * s, 0), Vector2(0, 0.085 * s)]), p + Vector3(x, 0.42 + sin((i + 1) * 0.45) * 0.115, 0) * s, 4)
	k.use(S.SMOOTH, S.OWN, INK)
	for z: float in [-0.05, 0.05]: k.ball(p + Vector3(0.50, 0.93, z) * s, 0.014 * s, 5)
static func _top_hat(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void:
	k.use(S.CLOTH, S.OWN, Color(0.045, 0.045, 0.05)); k.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.115, 0), Vector2(0.105, 0.22), Vector2(0.19, 0.235), Vector2(0.19, 0.25), Vector2(0.10, 0.245), Vector2(0.0, 0.18)]), p, 18); k.use(S.CLOTH, S.OWN, Color(0.62, 0.06, 0.10)); k.lathe(PackedVector2Array([Vector2(0.112, 0.17), Vector2(0.110, 0.21)]), p, 18); k.use(S.STUCCO, S.OWN, Color(0.90, 0.88, 0.86)); k.ball(p + Vector3(0, 0.28, 0), 0.075, 9)
	for x: float in [-0.03, 0.03]: _egg(k, p + Vector3(x, 0.41, 0), Vector3(0.018, 0.085, 0.012), 6)
	k.use(S.SMOOTH, S.OWN, Color(0.85, 0.40, 0.45)); k.ball(p + Vector3(0, 0.275, 0.075), 0.011, 5); k.use(S.SMOOTH, S.OWN, INK)
	for x: float in [-0.028, 0.028]: k.ball(p + Vector3(x, 0.30, 0.066), 0.010, 5)
static func _cards(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void: for i in 5: _put(k, p, Basis(Vector3.BACK, (2 - i) * 0.24), func() -> void: k.use(S.PALE, S.OWN, CREAM); k.block(Vector3(-0.045, 0.04, i * 0.004), Vector3(0.045, 0.18, i * 0.004 + 0.002)); k.use(S.SMOOTH, S.OWN, Color(0.75, 0.05, 0.06) if i % 2 else INK); _disc(k, Vector3(0, 0.11, i * 0.004 + 0.003), 0.020, 0.002, 4))
static func _mask(k: MuseKit, p: Vector3, i: int, dice: RandomNumberGenerator) -> void:
	var tone := Color.from_hsv(dice.randf(), 0.7, 0.75); k.use(S.SMOOTH, S.OWN, tone if i % 2 else CREAM); _egg(k, p, Vector3(0.115, 0.15, 0.055), 12); k.use(S.SMOOTH, S.OWN, INK)
	for x: float in [-0.045, 0.045]: _egg(k, p + Vector3(x, 0.03, 0.045), Vector3(0.026, 0.014, 0.012), 7)
	_egg(k, p + Vector3(0, -0.062, 0.044), Vector3(0.036, 0.010, 0.010), 7); k.use(S.CLOTH, S.OWN, Color.from_hsv(dice.randf(), 0.8, 0.8))
	for m in 7: var a := (m - 3) * 0.26; var e := p + Vector3(sin(a) * 0.27, 0.10 + cos(a) * 0.23, -0.02); k.bar(p + Vector3(sin(a) * 0.09, 0.12, -0.01), e, 0.034, 0.006)
	k.use(S.METAL, S.OWN, GOLD); k.lathe(PackedVector2Array([Vector2(0.030, 0), Vector2(0, 0.03)]), p + Vector3(0, 0.115, 0.03), 6)
static func _camera(k: MuseKit, p: Vector3) -> void:
	k.use(S.GRAIN, S.OWN, Color(0.42, 0.26, 0.14))
	for i in 3: var a := TAU * i / 3.0; k.bar(p + Vector3(0, -0.02, 0), Vector3(p.x + sin(a) * 0.30, 0, p.z + cos(a) * 0.26), 0.032)
	k.use(S.CLOTH, S.OWN, Color(0.05, 0.05, 0.055)); k.box(p + Vector3(0, 0.12, 0), Vector3(0.27, 0.24, 0.17)); k.box(p + Vector3(0, 0.27, 0), Vector3(0.12, 0.07, 0.10)); k.use(S.METAL, S.OWN, GOLD)
	_put(k, p + Vector3(0, 0.12, 0.085), Basis(Vector3.RIGHT, PI * 0.5), func() -> void: k.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.075, 0.06), Vector2(0.088, 0.09), Vector2(0.070, 0.09), Vector2(0.05, 0.05)]), Vector3.ZERO, 16))
	k.use(S.GLAZED, S.OWN, Color(0.08, 0.14, 0.26)); _disc(k, p + Vector3(0, 0.12, 0.13), 0.062, 0.012, 14)
static func _table_lamp(k: MuseKit, p: Vector3, dice: RandomNumberGenerator, tall: float) -> void: k.use(S.SMOOTH if tall < 1.2 else S.METAL, S.OWN, _soft(dice) if tall < 1.2 else GOLD); k.lathe(PackedVector2Array([Vector2(0.10, 0), Vector2(0.10, 0.02), Vector2(0.03, 0.05), Vector2(0.075, tall * 0.22), Vector2(0.03, tall * 0.42), Vector2(0.018, tall * 0.72)]) if tall < 1.2 else PackedVector2Array([Vector2(0.14, 0), Vector2(0.14, 0.02), Vector2(0.014, 0.04), Vector2(0.014, tall * 0.86)]), p, 12, 0.0, TAU, tall < 1.2); k.use(S.LAMP, S.OWN, Color(1.0, 0.84, 0.58), 0.75); k.lathe(PackedVector2Array([Vector2(0.20, tall * 0.66), Vector2(0.12, tall * 0.98)]), p, 16); k.lathe(PackedVector2Array([Vector2(0.115, tall * 0.98), Vector2(0.195, tall * 0.66)]), p, 16)
static func _hanging(k: MuseKit, p: Vector3, down: float, dice: RandomNumberGenerator) -> void: var o := p + Vector3.DOWN * down; k.use(S.METAL, S.OWN, INK); k.bar(p, o, 0.010); k.use(S.METAL, S.OWN, Color.from_hsv(dice.randf(), 0.6, 0.55)); k.lathe(PackedVector2Array([Vector2(0.17, -0.16), Vector2(0.10, -0.05), Vector2(0.03, 0.0), Vector2(0, 0.0)]), o, 14); k.use(S.LAMP, S.OWN, Color(1.0, 0.82, 0.52), 1.1); k.ball(o + Vector3.DOWN * 0.13, 0.055, 9)
static func _sofa(k: MuseKit, p: Vector3, w: float, tone: Color) -> void:
	var h := w * 0.5; var n := 2 if w > 1.0 else 1; k.use(S.CLOTH, S.OWN, tone); k.block(p + Vector3(-h, 0.12, -0.26), p + Vector3(h, 0.40, 0.24)); k.block(p + Vector3(-h, 0.40, -0.30), p + Vector3(h, 0.80, -0.12))
	for s: float in [-1.0, 1.0]: k.block(p + Vector3(minf(s * h, s * (h - 0.13)), 0.12, -0.26), p + Vector3(maxf(s * h, s * (h - 0.13)), 0.58, 0.27))
	for i in n:
		var c := p.x + (i - (n - 1) * 0.5) * (w - 0.28) / n; k.use(S.CLOTH, S.OWN, tone.lightened(0.10)); k.box(Vector3(c, 0.45, p.z + 0.07), Vector3((w - 0.30) / n, 0.12, 0.36)); k.use(S.CLOTH, S.OWN, Color(0.90, 0.66, 0.20) if i == 0 else CREAM)
		_put(k, Vector3(c, 0.62, p.z - 0.02), Basis(Vector3.RIGHT, -0.35), func() -> void: _egg(k, Vector3.ZERO, Vector3(0.15, 0.14, 0.06), 8))
	k.use(S.GRAIN, S.OWN, WOOD)
	for x: float in [-h + 0.08, h - 0.08]: for z: float in [-0.2, 0.2]: k.bar(p + Vector3(x, 0, z), p + Vector3(x, 0.13, z), 0.05)
static func _globe(k: MuseKit, p: Vector3, r: float) -> void:
	k.use(S.OAK, S.OWN, WOOD); k.lathe(PackedVector2Array([Vector2(r * 0.7, 0), Vector2(r * 0.65, 0.03), Vector2(0.03, 0.06), Vector2(0.03, r * 0.6)]), p, 12); var c := p + Vector3(0, r * 1.75, 0); k.use(S.SMOOTH, S.OWN, Color(0.16, 0.38, 0.55)); k.ball(c, r, 16); k.use(S.STUCCO, S.OWN, Color(0.48, 0.56, 0.24)); for q: Array in [[0.3, 0.4, 0.42], [1.0, 0.1, 0.30], [-0.7, 0.3, 0.36], [-0.3, -0.5, 0.28], [2.4, 0.3, 0.5]]: var d := Vector3(sin(q[0]) * cos(q[1]), sin(q[1]), cos(q[0]) * cos(q[1])); _put(k, c + d * r * 0.93, Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT), func() -> void: _egg(k, Vector3.ZERO, Vector3(r * q[2], r * q[2] * 0.75, r * 0.09), 7))
	k.use(S.METAL, S.OWN, GOLD); var last := c + Vector3(0, -r * 1.12, 0)
	for i in 9: var a := -PI * 0.5 + PI * (i + 1) / 9.0; var q := c + Vector3(-cos(a), sin(a), 0) * r * 1.12; k.bar(last, q, 0.022); last = q
static func _vase(k: MuseKit, p: Vector3, r: float, tall: float, tone: Color) -> void: k.use(S.SMOOTH, S.OWN, tone); k.lathe(PackedVector2Array([Vector2(r * 0.55, 0), Vector2(r, tall * 0.35), Vector2(r * 0.85, tall * 0.62), Vector2(r * 0.40, tall * 0.84), Vector2(r * 0.55, tall), Vector2(0, tall * 0.96)]), p, 16, 0.0, TAU, true); k.use(S.SMOOTH, S.OWN, tone.darkened(0.55)); k.lathe(PackedVector2Array([Vector2(r * 1.012, tall * 0.33), Vector2(r * 1.012, tall * 0.40)]), p, 16)
static func _pyramid(k: MuseKit, p: Vector3, r: float, tone: Color) -> void: for y in 4: var n := 4 - y; for i in n: for m in n: k.use(S.SMOOTH, S.OWN, tone); k.ball(p + Vector3((i - (n - 1) * 0.5) * r * 1.9, r + y * r * 1.5, (m - (n - 1) * 0.5) * r * 1.9), r, 7)
static func _taco(k: MuseKit, p: Vector3, r: float) -> void:
	for s: float in [-1.0, 1.0]:
		var last := p + Vector3(-r, 0, 0)
		for i in 10: var a := PI - PI * (i + 1) / 10.0; var q := p + Vector3(cos(a) * r, sin(a) * r * 0.92, s * 0.085 * sin(a)); k.use(S.STUCCO, S.OWN, Color(0.90, 0.66, 0.24)); k.quad(p, q, last, last); k.quad(q, p, last, last); last = q
	for i in 13: var a := PI * (i + 1) / 14.0; k.use(S.SMOOTH, S.OWN, [Color(0.36, 0.60, 0.14), Color(0.76, 0.10, 0.06), Color(0.95, 0.72, 0.16), Color(0.30, 0.16, 0.08)][i % 4]); k.ball(p + Vector3(cos(a) * r * 0.90, sin(a) * r * 0.90, 0), 0.042, 6)
static func _maki(k: MuseKit, p: Vector3, r: float, tone: Color) -> void: k.use(S.CLOTH, S.OWN, Color(0.035, 0.06, 0.045)); k.lathe(PackedVector2Array([Vector2(r, 0), Vector2(r, 0.10)]), p, 14); k.use(S.STUCCO, S.OWN, Color(0.94, 0.93, 0.90)); k.lathe(PackedVector2Array([Vector2(r, 0.10), Vector2(0, 0.105)]), p, 14); k.use(S.SMOOTH, S.OWN, tone); k.lathe(PackedVector2Array([Vector2(r * 0.45, 0.106), Vector2(0, 0.112)]), p, 10)
static func _lucky_cat(k: MuseKit, p: Vector3) -> void:
	k.use(S.SMOOTH, S.OWN, Color(0.95, 0.93, 0.89)); _egg(k, p + Vector3(0, 0.19, 0), Vector3(0.15, 0.20, 0.13), 12); k.ball(p + Vector3(0, 0.46, 0.01), 0.135, 12)
	for x: float in [-0.08, 0.08]: k.lathe(PackedVector2Array([Vector2(0.042, 0), Vector2(0, 0.075)]), p + Vector3(x, 0.555, 0), 5)
	k.bar(p + Vector3(0.13, 0.26, 0.05), p + Vector3(0.20, 0.52, 0.07), 0.065); k.ball(p + Vector3(0.20, 0.55, 0.07), 0.045, 7); k.use(S.SMOOTH, S.OWN, Color(0.75, 0.07, 0.06)); k.lathe(PackedVector2Array([Vector2(0.115, 0.335), Vector2(0.110, 0.365)]), p, 14); k.use(S.METAL, S.OWN, GOLD); _egg(k, p + Vector3(0, 0.18, 0.125), Vector3(0.05, 0.07, 0.015), 9); k.ball(p + Vector3(0, 0.325, 0.12), 0.022, 6); k.use(S.SMOOTH, S.OWN, INK)
	for x: float in [-0.05, 0.05]: k.ball(p + Vector3(x, 0.475, 0.128), 0.014, 5)
static func _plane(k: MuseKit, p: Vector3, l: float) -> void:
	_put(k, p, Basis(Vector3.BACK, 0.18) * Basis(Vector3.UP, 0.5), func() -> void:
		k.use(S.PAINT, S.OWN, CREAM); _egg(k, Vector3.ZERO, Vector3(l * 0.5, l * 0.085, l * 0.085), 10); k.use(S.PAINT, S.OWN, Color(0.74, 0.09, 0.05)); k.box(Vector3(l * 0.06, 0, 0), Vector3(l * 0.16, 0.016, l * 0.95)); k.box(Vector3(-l * 0.42, l * 0.03, 0), Vector3(l * 0.10, 0.012, l * 0.34)); k.box(Vector3(-l * 0.42, l * 0.11, 0), Vector3(l * 0.10, l * 0.17, 0.012)); k.use(S.GLAZED, S.OWN, Color(0.08, 0.14, 0.26)); _egg(k, Vector3(l * 0.30, l * 0.045, 0), Vector3(l * 0.07, l * 0.055, l * 0.055), 7); k.use(S.METAL, S.OWN, Color(0.6, 0.6, 0.6)); k.box(Vector3(l * 0.51, 0, 0), Vector3(0.012, l * 0.30, 0.03)))
	k.use(S.PALE, S.OWN, CREAM); k.bar(p + Vector3.UP * 0.05, p + Vector3.UP * 0.6, 0.003)
static func _anchor(k: MuseKit, p: Vector3, tall: float) -> void:
	k.use(S.METAL, S.OWN, Color(0.13, 0.15, 0.17)); k.bar(p + Vector3(0, 0.05, 0), p + Vector3(0, tall * 0.86, 0), 0.075); k.bar(p + Vector3(-0.23, tall * 0.70, 0), p + Vector3(0.23, tall * 0.70, 0), 0.06); _torus_up(k, p + Vector3(0, tall * 0.94, 0), 0.065, 0.020, 12, 6); var last := p + Vector3(-0.34, 0.36, 0)
	for i in 8: var a := PI + PI * (i + 1) / 8.0; var q := p + Vector3(cos(a) * 0.34, 0.36 + sin(a) * 0.33, 0); k.bar(last, q, 0.065); last = q
	for s: float in [-1.0, 1.0]: k.quad(p + Vector3(s * 0.34 - 0.10, 0.33, 0.034), p + Vector3(s * 0.34 + 0.10, 0.33, 0.034), p + Vector3(s * 0.36, 0.52, 0.034), p + Vector3(s * 0.36, 0.52, 0.034)); k.quad(p + Vector3(s * 0.34 + 0.10, 0.33, -0.034), p + Vector3(s * 0.34 - 0.10, 0.33, -0.034), p + Vector3(s * 0.36, 0.52, -0.034), p + Vector3(s * 0.36, 0.52, -0.034))
static func _life_ring(k: MuseKit, p: Vector3, r: float) -> void:
	var was := k.xf; k.xf = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p); var c := PackedVector2Array()
	for m in 9: var a := TAU * m / 8.0; c.append(Vector2(r + cos(a) * r * 0.27, sin(a) * r * 0.27))
	for i in 8: k.use(S.CLOTH, S.OWN, Color(0.80, 0.12, 0.07) if i % 2 == 0 else CREAM); k.lathe(c, Vector3.ZERO, 3, TAU * i / 8.0, TAU * (i + 1) / 8.0, true)
	k.xf = was
static func _coil(k: MuseKit, p: Vector3, r: float) -> void:
	k.use(S.CLOTH, S.OWN, Color(0.70, 0.55, 0.34))
	for i in 4: _torus(k, p + Vector3(0, 0.03 + i * 0.052, 0), r - 0.01 * (i % 2), 0.030, 16, 6)
static func _boat(k: MuseKit, p: Vector3, l: float) -> void:
	var n := 8; k.use(S.PAINT, S.OWN, Color(0.62, 0.10, 0.07))
	for s: float in [-1.0, 1.0]: for i in n: var a := -0.5 + float(i) / n; var b := -0.5 + float(i + 1) / n; var wa := sqrt(maxf(1.0 - pow(absf(a) * 2.0, 2.6), 0.0)) * l * 0.16 * s; var wb := sqrt(maxf(1.0 - pow(absf(b) * 2.0, 2.6), 0.0)) * l * 0.16 * s; var q := [p + Vector3(a * l * 0.8, 0, 0), p + Vector3(b * l * 0.8, 0, 0), p + Vector3(b * l, l * 0.20 + b * b * 0.10, wb), p + Vector3(a * l, l * 0.20 + a * a * 0.10, wa)]; k.quad(q[0], q[1], q[2], q[3]); k.quad(q[1], q[0], q[3], q[2])
	k.use(S.PLANKS, S.OWN, WOOD); k.box(p + Vector3(0, l * 0.17, 0), Vector3(l * 0.7, 0.012, l * 0.22)); k.bar(p + Vector3(0.02, 0.1, 0), p + Vector3(0.02, l * 1.15, 0), 0.016); k.use(S.CLOTH, S.OWN, CREAM)
	for z: float in [0.001, -0.001]: k.quad(p + Vector3(0.05, l * 0.32, z), p + Vector3(l * 0.46, l * 0.32, z), p + Vector3(0.05, l * 1.08, z), p + Vector3(0.05, l * 1.08, z)) if z > 0.0 else k.quad(p + Vector3(l * 0.46, l * 0.32, z), p + Vector3(0.05, l * 0.32, z), p + Vector3(0.05, l * 1.08, z), p + Vector3(0.05, l * 1.08, z))
	k.use(S.PLANKS, S.OWN, WOOD); k.block(p + Vector3(-0.12, -0.10, -0.06), p + Vector3(0.12, 0.02, 0.06))
static func _pencil(k: MuseKit, p: Vector3, tall: float, tone: Color) -> void: k.use(S.PAINT, S.OWN, tone); k.lathe(PackedVector2Array([Vector2(0.050, 0.10), Vector2(0.050, tall * 0.82)]), p, 6); k.use(S.GRAIN, S.OWN, Color(0.84, 0.66, 0.44)); k.lathe(PackedVector2Array([Vector2(0.050, tall * 0.82), Vector2(0.014, tall * 0.96)]), p, 6); k.use(S.SMOOTH, S.OWN, tone.darkened(0.5)); k.lathe(PackedVector2Array([Vector2(0.014, tall * 0.96), Vector2(0, tall)]), p, 6); k.use(S.METAL, S.OWN, GOLD); k.lathe(PackedVector2Array([Vector2(0.052, 0.05), Vector2(0.052, 0.10)]), p, 10); k.use(S.SMOOTH, S.OWN, Color(0.85, 0.42, 0.45)); k.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.048, 0.05)]), p, 10)
static func _specs(k: MuseKit, p: Vector3, r: float, tone: Color) -> void:
	k.use(S.SMOOTH, S.OWN, tone)
	for s: float in [-1.0, 1.0]: _torus_up(k, p + Vector3(s * r * 1.22, 0, 0), r, r * 0.13, 18, 5); k.bar(p + Vector3(s * r * 2.2, r * 0.2, 0), p + Vector3(s * r * 2.25, r * 0.15, -r * 2.2), r * 0.16)
	k.bar(p + Vector3(-r * 0.28, r * 0.15, 0), p + Vector3(r * 0.28, r * 0.15, 0), r * 0.18)
static func _cabinet(k: MuseKit, p: Vector3, tone: Color, dice: RandomNumberGenerator) -> void:
	k.use(S.PAINT, S.OWN, tone); k.block(p + Vector3(-0.33, 0, -0.30), p + Vector3(0.33, 0.86, 0.22)); k.block(p + Vector3(-0.33, 0.86, -0.30), p + Vector3(0.33, 1.62, -0.10))
	for s: float in [-1.0, 1.0]: k.block(p + Vector3(minf(s * 0.33, s * 0.30), 0.86, -0.30), p + Vector3(maxf(s * 0.33, s * 0.30), 1.62, 0.10))
	k.block(p + Vector3(-0.33, 1.42, -0.30), p + Vector3(0.33, 1.66, 0.14)); k.use(S.LAMP, S.OWN, Color(1.0, 0.80, 0.30), 0.8); k.block(p + Vector3(-0.29, 1.46, 0.14), p + Vector3(0.29, 1.62, 0.146)); k.shop = dice.randi_range(0, 63); k.board(p + Vector3(-0.27, 0.95, -0.02), Vector3(0.54, 0, 0), Vector3(0, 0.44, -0.075), MuseShops.ICON, 0.9); k.shop = -1
	k.use(S.PAINT, S.OWN, INK); k.quad(p + Vector3(-0.33, 0.86, 0.26), p + Vector3(0.33, 0.86, 0.26), p + Vector3(0.33, 0.94, 0.0), p + Vector3(-0.33, 0.94, 0.0)); k.use(S.SMOOTH, S.OWN, Color(0.85, 0.08, 0.08)); k.bar(p + Vector3(-0.16, 0.89, 0.14), p + Vector3(-0.16, 0.99, 0.15), 0.014); k.ball(p + Vector3(-0.16, 1.0, 0.15), 0.028, 7)
	for i in 3: k.use(S.LAMP, S.OWN, Color.from_hsv(i * 0.3, 0.8, 0.9), 0.5); k.lathe(PackedVector2Array([Vector2(0.024, 0.0), Vector2(0.022, 0.02), Vector2(0, 0.02)]), p + Vector3(0.04 + i * 0.085, 0.895, 0.14), 8)
static func _board(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void:
	var hue := dice.randf(); var was := k.xf; k.xf = was * Transform3D(Basis(Vector3.RIGHT, -0.14), p)
	for i in 4: k.use(S.PAINT, S.OWN, Color.from_hsv(fposmod(hue + i * 0.09, 1.0), 0.8, 0.8)); k.block(Vector3(-0.105, 0.14 + i * 0.155, -0.012), Vector3(0.105, 0.295 + i * 0.155, 0.012))
	k.use(S.PAINT, S.OWN, Color.from_hsv(hue, 0.8, 0.8)); _disc(k, Vector3(0, 0.14, 0), 0.105, 0.024, 14); _disc(k, Vector3(0, 0.76, 0), 0.105, 0.024, 14)
	for y: float in [0.20, 0.70]:
		k.use(S.METAL, S.OWN, Color(0.62, 0.63, 0.65)); k.bar(Vector3(-0.08, y, 0.045), Vector3(0.08, y, 0.045), 0.026); k.use(S.SMOOTH, S.OWN, CREAM)
		for x: float in [-0.095, 0.095]: k.ball(Vector3(x, y, 0.055), 0.030, 7)
	k.xf = was
static func _barber_chair(k: MuseKit, p: Vector3) -> void:
	k.use(S.METAL, S.OWN, Color(0.72, 0.73, 0.74)); k.lathe(PackedVector2Array([Vector2(0.24, 0), Vector2(0.23, 0.03), Vector2(0.06, 0.06), Vector2(0.06, 0.38)]), p, 16); var red := Color(0.55, 0.07, 0.06); k.use(S.CLOTH, S.OWN, red); k.block(p + Vector3(-0.25, 0.38, -0.22), p + Vector3(0.25, 0.52, 0.25)); k.block(p + Vector3(-0.23, 0.52, -0.28), p + Vector3(0.23, 1.06, -0.18)); k.block(p + Vector3(-0.12, 1.08, -0.27), p + Vector3(0.12, 1.22, -0.19)); k.use(S.METAL, S.OWN, Color(0.72, 0.73, 0.74))
	for s: float in [-1.0, 1.0]: k.wire([p + Vector3(s * 0.27, 0.48, -0.20), p + Vector3(s * 0.27, 0.70, -0.20), p + Vector3(s * 0.27, 0.70, 0.18), p + Vector3(s * 0.27, 0.48, 0.18)], 0.032)
static func _pole(k: MuseKit, p: Vector3) -> void:
	for i in 12: k.use(S.LAMP, S.OWN, [Color(0.80, 0.07, 0.07), Color(0.95, 0.95, 0.95), Color(0.08, 0.20, 0.62), Color(0.95, 0.95, 0.95)][i % 4], 0.35); var y := 0.10 + i * 0.05; k.lathe(PackedVector2Array([Vector2(0.075, y), Vector2(0.075, y + 0.05)]), p, 14)
	k.use(S.METAL, S.OWN, GOLD); k.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.095, 0.04), Vector2(0.095, 0.10)]), p, 14); k.lathe(PackedVector2Array([Vector2(0.095, 0.70), Vector2(0.095, 0.76), Vector2(0.05, 0.82), Vector2(0, 0.86)]), p, 14)
static func _bust(k: MuseKit, p: Vector3, dice: RandomNumberGenerator) -> void:
	k.use(S.CLOTH, S.OWN, Color(0.08, 0.07, 0.10)); var was := k.xf; k.xf = was * Transform3D(Basis.from_scale(Vector3(1, 1, 0.6)), p)
	k.lathe(PackedVector2Array([Vector2(0.13, 0), Vector2(0.15, 0.10), Vector2(0.165, 0.24), Vector2(0.10, 0.33), Vector2(0.050, 0.37), Vector2(0.048, 0.50), Vector2(0, 0.51)]), Vector3.ZERO, 14, 0.0, TAU, true); k.xf = was
	var hue := dice.randf()
	for i in 11:
		var a := (i - 5) * 0.24
		if i % 2 == 0: k.use(S.SMOOTH, S.OWN, Color.from_hsv(hue, 0.7, 0.85))
		else: k.use(S.METAL, S.OWN, GOLD)
		k.ball(p + Vector3(sin(a) * 0.105, 0.34 - cos(a) * 0.085, 0.095 + cos(a) * 0.012), 0.016 + (0.010 if i == 5 else 0.0), 6)
static func _gem(k: MuseKit, p: Vector3, r: float, tone: Color) -> void: k.use(S.LAMP, S.OWN, tone, 0.35); k.lathe(PackedVector2Array([Vector2(0, -r), Vector2(r, r * 0.15), Vector2(r * 0.62, r * 0.50), Vector2(0, r * 0.50)]), p, 8); k.use(S.METAL, S.OWN, GOLD); k.lathe(PackedVector2Array([Vector2(r * 0.5, -r * 0.95), Vector2(r * 0.35, -r * 0.6)]), p, 8)
static func _sheep(k: MuseKit, p: Vector3) -> void:
	k.use(S.STUCCO, S.OWN, Color(0.92, 0.90, 0.85))
	for i in 16: var a := i * 2.4; var y := 1.0 - 2.0 * (i + 0.5) / 16.0; var q := sqrt(1.0 - y * y); k.ball(p + Vector3(cos(a) * q * 0.19, 0.36 + y * 0.12, sin(a) * q * 0.11), 0.095, 7)
	k.use(S.STUCCO, S.OWN, Color(0.09, 0.08, 0.08)); _egg(k, p + Vector3(0.27, 0.46, 0.03), Vector3(0.085, 0.070, 0.060), 9)
	for z: float in [-1.0, 1.0]: _egg(k, p + Vector3(0.23, 0.50, 0.03 + z * 0.075), Vector3(0.020, 0.018, 0.045), 5); for x: float in [-0.12, 0.12]: k.bar(p + Vector3(x, 0, z * 0.07), p + Vector3(x, 0.28, z * 0.07), 0.042)
	k.use(S.SMOOTH, S.OWN, CREAM)
	for z: float in [-0.03, 0.05]: k.ball(p + Vector3(0.335, 0.485, 0.03 + z), 0.012, 5)
