class_name MuseCityPlan extends RefCounted
## What stands where in New Nibbling, worked out before anything is built. The streets, the blocks, the lots and the towers were drawn and surveyed (tools/city_dress/plan_city.py, survey.py) and stand in data/city_dress/plan.json;
## what kind of house is built on a lot, how high, in which colours and whose shop is in it is decided here, with dice that always fall the same way.
## A plot is a tower with the houses round it, or a handful of houses. In its frame x runs along its front and z out to the street. Outlines run against the clock on the map, the side to the street first.
static var _plan := {}
static var _named := {}			# lot -> id of the shop


static func forget() -> void: _plan = {}; _named = {}
static func read() -> Dictionary:
	if _plan.is_empty(): _plan = Data.read("city_dress/plan")
	return _plan
static func world(q: Array, y := 0.0) -> Vector3: return Vector3(q[0], y, q[1])
static func line(q: Array, y := 0.0) -> PackedVector3Array:
	var out := PackedVector3Array(); out.resize(q.size()); for i in q.size(): out[i] = Vector3(q[i][0], y, q[i][1])
	return out


static func plots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []; var i := 0
	for q: Dictionary in read().plots:
		var t: Dictionary = q.get("tower", {}); var b := { "id": str(i), "n": i, "idx": int(t.get("idx", 60 + i)), "at": world(q.at), "yaw": float(q.yaw), "district": String(q.quarter), "block": int(q.block), "tower": not t.is_empty(), "kind": String(t.get("kind", "none")), "h": float(t.get("h", 0.0)), "wide": float(t.get("wide", 0.0)), "deep": float(t.get("deep", 0.0)) }
		b.pad = t.get("pad", false); b.lift = t.get("lift", false); b.star = t.get("star", false); b.was = String(t.get("was", "")); b.back = float(t.get("back", 15.0)); b.front = 13.0; b.raw = q; out.append(b); i += 1
	return out


# ---- the houses ----------------------------------------------------------------------------------------------------------
const STYLE := {		# what a quarter is built of, how many floors stand above the shops, and what the shops look like
	"downtown": { "designs": ["palais", "deco", "loft", "palais", "clinker"], "floors": Vector2i(3, 5), "grounds": ["timber", "arcade", "deco", "modern", "timber"] },
	"skyglass": { "designs": ["modern", "deco", "walkup", "loft", "clinker"], "floors": Vector2i(2, 5), "grounds": ["modern", "timber", "deco", "modern"] },
	"midtown": { "designs": ["walkup", "loft", "clinker", "walkup", "store"], "floors": Vector2i(3, 5), "grounds": ["timber", "deco", "timber", "timber"] },
	"university": { "designs": ["college", "clinker", "gable", "college"], "floors": Vector2i(2, 3), "grounds": ["arcade", "timber", "timber"] },
	"arts": { "designs": ["plaster", "loft", "gable", "plaster", "clinker"], "floors": Vector2i(2, 3), "grounds": ["timber", "modern", "timber", "arcade"] },
	"market": { "designs": ["plaster", "gable", "walkup", "plaster"], "floors": Vector2i(1, 2), "grounds": ["market", "timber", "timber", "market"] },
	"garden": { "designs": ["clinker", "gable", "plaster", "clinker"], "floors": Vector2i(1, 2), "grounds": ["stoop", "stoop", "timber"] },
	"harbour": { "designs": ["store", "gable", "store", "clinker"], "floors": Vector2i(2, 3), "grounds": ["loading", "timber", "loading"] },
}
const WALLS := {
	"walkup": ["8a4a38", "9b6349", "74392e", "b59272", "a35a42"], "clinker": ["6d3f33", "5a352d", "84513f", "4f403a"], "palais": ["d9cdb6", "e2dac9", "cfc2aa", "dcd3c6"], "loft": ["e2e0d4", "c3ccc8", "3f5c57", "8a3a30", "33475a", "d8c9a8"],
	"plaster": ["dba24a", "d08a5e", "e3c8a0", "9db59c", "cf9c98", "8cabb8", "e8dcc0", "c0705a"], "deco": ["d8cfc0", "e6ddcc", "ccd5d0", "dfc8b2", "b4c6ca"], "modern": ["a87c50", "7f5a3c", "9a948a", "5f5148"], "gable": ["8a4a38", "a56e50", "78403a", "d9cfbe"], "store": ["6e4034", "5c4c44", "7e5e4a"], "college": ["c6bca6", "b5ab96", "d2c7ae"],
}
const TRIMS := ["e4dccb", "d6cdb9", "ece6d8", "c9c0ae"]
const SASHES := ["f0ece0", "1f3d36", "23303c", "5c2a28", "e8e2d2", "2b2b2c", "3f5a4a"]
const FITS := { "cinema": "cinema", "theatre": "cinema", "hotel": "arcade", "bank": "arcade", "museum": "arcade", "market": "market", "fish": "market", "depot": "loading", "ropes": "loading", "boats": "loading", "games": "deco", "burgers": "deco", "records": "deco", "donuts": "deco", "tacos": "deco", "rocket": "modern", "robots": "modern", "gallery": "modern", "sushi": "modern", "skate": "modern", "camera": "modern" }
## Shops with a place of their own on the map: the house on that street that is nearest to a spot (from the middle of the island: east, south).
const NAMED := { "cafe": ["Fountain Square", -1.0, 25.0], "bakery": ["Umbrella Lane", 98.0, 50.0], "mail": ["Nibble Way", -12.0, 50.0], "market": ["Pickle Square", 172.0, 92.0] }
const STANDS := ["cinema", "market", "stoop", "loading"]		# ground floors that keep no two streets company
enum { SOUTH, EAST, NORTH, WEST }


## Who has the four shops that are on the map.
static func _name_them() -> void:
	for id: String in NAMED:
		var want: Array = NAMED[id]; var spot := Vector2(MuseCityConfig.CENTER.x + want[1], MuseCityConfig.CENTER.z + want[2]); var best := 1e9; var who := -1
		for q: Dictionary in read().plots:
			for h: Dictionary in q.houses:
				if h.street != want[0] or h.kind != "house" or float(h.fronts[0][3]) < 5.0 or _named.has(int(h.id)): continue
				var f: Array = h.fronts[0]; var p := world(q.at) + Basis(Vector3.UP, float(q.yaw)) * Vector3(f[0], 0, f[1]); var d := spot.distance_to(Vector2(p.x, p.z)); if d < best: best = d; who = int(h.id)
		if who >= 0: _named[who] = id


## The houses of a plot, each with its fronts, and the gaps between them. `turns` counts how often each quarter has chosen a shop, so that no shop has another of its kind next door.
static func houses(b: Dictionary, turns: Dictionary) -> Dictionary:
	if _named.is_empty(): _name_them()
	var dice := RandomNumberGenerator.new(); dice.seed = hash("plot " + String(b.id)); var style: Dictionary = STYLE[b.district]; var list: Array[Dictionary] = []; var gaps: Array[Dictionary] = []; var roof: float = b.h - 1.2 if b.tower else 99.0; var last := ""; var before := ""; var used: Array[int] = []
	for g: Dictionary in b.raw.gaps: gaps.append({ "kind": g.kind, "at": Transform3D(Basis(Vector3.UP, float(g.yaw)), world(g.at)), "w": float(g.w), "street": g.street })
	for q: Dictionary in b.raw.houses:
		var many: int = q.fronts.size(); var w := 99.0; for f: Array in q.fronts: w = minf(w, f[3])
		var slim := w < 5.0 and many == 1; var designs: Array = style.designs; var design: String = designs[dice.randi_range(0, designs.size() - 1)]; var depth: float = q.depth if many < 3 else 8.0
		while design == last: design = designs[dice.randi_range(0, designs.size() - 1)]
		if w < 5.0 and design in ["palais", "deco", "modern", "store"]: design = "gable" if last != "gable" else "walkup"
		if (many > 2 or depth < 4.8) and MuseFronts.DESIGNS[design].top == "gable": design = "walkup"		# its roof goes far back
		if depth < 3.4 and MuseFronts.DESIGNS[design].top in ["eaves", "mansard"]: design = "clinker"
		last = design; var floors := dice.randi_range(style.floors.x, style.floors.y); while floors > 1 and MuseFronts.height(design, floors) + { "mansard": 2.5, "gable": 3.2, "eaves": 1.2 }.get(MuseFronts.DESIGNS[design].top, 0.4) > roof: floors -= 1
		var trade := _trade(b, int(q.id), w, many > 1, turns, used); var again := "=%d" % trade; var sign_ := MuseNames.in_turn(trade, 0 if _named.has(int(q.id)) else int(turns.get(again, 0))); turns[again] = int(turns.get(again, 0)) + 1; var t: Array = MuseTrades.ALL[trade]; var grounds: Array = style.grounds; var ground: String = FITS.get(t[MuseTrades.ID], grounds[dice.randi_range(0, grounds.size() - 1)])
		if ground == "cinema" and (w < 6.9 or many > 1): ground = "deco"
		if (many > 1 or slim) and ground in STANDS: ground = "timber"
		if w < 5.0 and ground in ["arcade", "deco"]: ground = "timber"
		if ground == "loading" and design not in ["store", "gable", "clinker", "walkup"]: ground = "timber"
		if ground == before and ground in ["timber", "modern", "deco", "arcade"]: ground = "modern" if ground == "timber" and (w < 5.0 or dice.randf() < 0.35) else "timber" if ground != "timber" else ["deco", "arcade"][dice.randi_range(0, 1)]		# not two of the same side by side
		before = ground
		var h := { "id": int(q.id), "kind": q.kind, "corner": many > 1, "street": q.street, "left": int(q.left), "right": int(q.right), "w": float(q.fronts[0][3]), "depth": depth, "design": design, "floors": floors, "ground": ground, "trade": trade, "sign": sign_, "own": dice.randf(), "door": dice.randi_range(-1, 1), "awning": ["striped", "plain", "striped", "round", "", ""][dice.randi_range(0, 5)] }
		h.poly = PackedVector2Array(); for p: Array in q.poly: h.poly.append(Vector2(p[0], p[1]))
		h.wall = Color(String(WALLS[design][dice.randi_range(0, WALLS[design].size() - 1)])); h.trim = Color(String(TRIMS[dice.randi_range(0, TRIMS.size() - 1)])); h.sash = Color(String(SASHES[dice.randi_range(0, SASHES.size() - 1)])); h.wood = MuseNames.wood(sign_); h.cloth = MuseNames.cloth(sign_)
		if design in ["loft", "deco", "college"]: h.trim = h.wall.lightened(0.06)
		if ground == "stoop": h.wood = h.sash
		if ground in ["arcade", "deco", "modern", "cinema", "stoop", "loading"]: h.awning = "" if ground != "arcade" or h.awning == "round" else h.awning
		h.top = MuseFronts.HALL + floors * float(MuseFronts.DESIGNS[design].fh); h.end = MuseFronts.height(design, floors); h.roof = h.end + { "mansard": 2.45, "eaves": 1.15, "gable": -0.1 }.get(MuseFronts.DESIGNS[design].top, h.top - h.end)
		# its fronts: where they stand, how wide by the book and here, and how sharply the house turns at their ends (1: a right angle)
		h.fronts = []; var turn := PackedFloat32Array([0.0]); for i in range(1, many): turn.append(maxf(snappedf(tan(fposmod(float(q.fronts[i][2]) - float(q.fronts[i - 1][2]), TAU) * 0.5), 0.05), 0.55))
		turn.append(0.0)
		for i in many:
			var f: Array = q.fronts[i]; var door: int = h.door if many == 1 else ((-1 if i == 0 else 2) if many == 2 else (0 if i == 1 else 2))
			h.fronts.append({ "at": Transform3D(Basis(Vector3.UP, float(f[2])), world(f)), "w": float(f[3]), "real": float(f[4]), "ends": Vector2(turn[i], turn[i + 1]), "door": door })
		var room: Array = inside().get(str(h.id), []); if room.size(): _open_up(h, room)
		list.append(h)
	return { "houses": list, "gaps": gaps }


## Shops one can walk into (data/city_dress/inside.json). The dice have been thrown before, so nothing changes for the neighbours.
const ROOM := 3.50				# how high these rooms are
const CHEEK := 0.25				# and how thick the walls to their left and right
static var _inside := {}
static func inside() -> Dictionary:
	if _inside.is_empty(): _inside = Data.read("city_dress/inside").rooms
	return _inside
static func _open_up(h: Dictionary, q: Array) -> void:
	var trade := -1; for i in MuseTrades.ALL.size(): if MuseTrades.ALL[i][MuseTrades.ID] == q[1]: trade = i
	h.trade = trade; h.sign = MuseNames.number(trade, int(q[2])); h.ground = "open"; h.inside = "in_" + String(q[0]); h.deep = float(q[3]); h.wood = MuseNames.wood(h.sign); h.cloth = MuseNames.cloth(h.sign); h.awning = "striped"; (h.fronts[0] as Dictionary).door = 0
	var own: Array = FriendFronts.colours(h.id); if own.size(): h.ground = "friend"; h.wood = own[0]; h.cloth = own[1]		# (boards) Otto's friends paint their shops themselves


## Whose shop it is: one of its quarter, none of them twice in a plot, and each in its turn. Where the quarter has no more to offer, one from anywhere.
static func _trade(b: Dictionary, lot: int, w: float, corner: bool, turns: Dictionary, used: Array[int]) -> int:
	if _named.has(lot): used.append(MuseTrades.place(_named[lot])); return used.back()
	for all: Array in [MuseTrades.QUARTERS[b.district], MuseTrades.ALL.map(func(q: Array) -> String: return q[MuseTrades.ID])]:
		var whose: String = b.district if all.size() < MuseTrades.ALL.size() else "all"
		for n in all.size():
			var i: int = turns.get(whose, 0); turns[whose] = i + 1; var step := 5 if all.size() % 5 != 0 else 7; var id: String = all[(i * step + i / all.size()) % all.size()]; var place := MuseTrades.place(id)
			if NAMED.has(id) or place in used: continue
			if FITS.get(id, "") in ["cinema", "market", "loading"] and (corner or w < 5.0): continue
			used.append(place); return place
	return MuseTrades.place("books")


## A quarter turn after another: the four sides of anything square.
static func turned(side: int) -> Basis: return Basis(Vector3.UP, [0.0, PI * 0.5, PI, -PI * 0.5][side])


## What of an outline lies at least d behind the line through o whose outside is n.
static func behind(p: PackedVector2Array, o: Vector2, n: Vector2, d: float) -> PackedVector2Array:
	var out := PackedVector2Array(); var c := p.size()
	for i in c:
		var a := p[i]; var b := p[(i + 1) % c]; var u := (a - o).dot(n) + d; var w := (b - o).dot(n) + d
		if u <= 0.0: out.append(a)
		if (u < 0.0) != (w < 0.0) and absf(u - w) > 1e-9: out.append(a.lerp(b, u / (u - w)))
	return out
