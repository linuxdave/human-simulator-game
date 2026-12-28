class_name MuseCityPlan extends RefCounted
## What stands on every block, worked out before anything is built. A block is what the roads leave free: 46 by 38 m, kerb to kerb.
## In its middle stands one tall building, exactly where it has stood since the city was made: roofs, lifts, landing pads and stars depend on that.
## Round it runs a row of houses with shops, wall to wall: a pavement of 4 m, then the fronts. The gaps in that row are the court of a lift, the way in to a parking bay, and an alley.
const PAVE := 4.0				# from the kerb to the house fronts
const HALF := Vector2(23.0, 19.0)		# half a block: x, z
const LINE := Vector2(19.0, 15.0)		# where the fronts stand
const DOOR := 7.0				# how wide an ordinary house is, and the gap for a lift or a parking bay
const CORNER := Vector2(8.5, 8.0)		# the two fronts of a house on a corner: along x, along z
const PARKS := ["0,0", "-3,2", "2,-3"]		# the plaza and the two parks
const LOW := -4					# the streets make room for eight plots by eight: the first row lies along the north quay, the first column along the west quay
const OPEN := { "-4,-4": "pad", "-1,-4": "pad", "-4,3": "pad", "0,-4": "hall" }		# plots of those two that carry a landing pad, or the Skyglass hall
const SHORE := {		# and the others: the quarter, and the building in the middle, which hardly looks over the roofs
	"-4,-3": ["harbour", "podium_tower", 14.6], "-4,-2": ["harbour", "courtyard_low", 15.5], "-4,-1": ["market", "brick_midrise", 13.0], "-4,0": ["arts", "stepped_terrace", 19.0], "-4,1": ["university", "courtyard_low", 16.0], "-4,2": ["garden", "slim_point", 15.0],
	"-3,-4": ["harbour", "stepped_terrace", 18.0], "-2,-4": ["skyglass", "glass_wedge", 26.0], "1,-4": ["arts", "courtyard_low", 17.0], "2,-4": ["market", "slim_point", 14.0], "3,-4": ["garden", "stepped_terrace", 16.0],
}
const CUT := { "3,3": Vector2(1.1, 2.1) }		# where the bridge arrives its two roads take so much of the pavement: in the east, in the south


## The same dice in the same order as always, so that everything keeps its place and its height.
static func blocks(rng: RandomNumberGenerator, district_at: Callable) -> Array[Dictionary]:
	var c := MuseCityConfig.CENTER; var out: Array[Dictionary] = []; var idx := 0; var kinds := MuseBuildingFactory.ARCHETYPES
	for gx in range(-3, 4):
		for gz in range(-3, 4):
			var id := "%d,%d" % [gx, gz]
			if id in PARKS: continue
			var bx := c.x + gx * 60.0 + 30.0; var bz := c.z + gz * 50.0 + 25.0
			if not MuseCityConfig.in_bounds(Vector3(bx, 0.0, bz), 24.0): continue
			idx += 1; var district: String = district_at.call(bx, bz); var h := 14.0
			match district:
				"downtown": h = rng.randf_range(55.0, 150.0) if idx % 5 != 0 else rng.randf_range(165.0, 215.0)
				"skyglass": h = rng.randf_range(40.0, 110.0)
				"midtown": h = rng.randf_range(20.0, 55.0)
				"university": h = rng.randf_range(14.0, 30.0)
				"arts": h = rng.randf_range(10.0, 26.0)
				"market": h = rng.randf_range(8.0, 18.0)
				"garden": h = rng.randf_range(8.0, 20.0)
				_: h = rng.randf_range(10.0, 34.0)
			var kind: String = "landmark_crown" if district == "downtown" and idx % 7 == 0 else kinds[idx % kinds.size()]; var wide := rng.randf_range(17.0, 24.0); var deep := rng.randf_range(15.0, 22.0); var tree := rng.randf_range(0.85, 1.2)
			var b := { "id": id, "gx": gx, "gz": gz, "idx": idx, "at": Vector3(bx, 0.0, bz), "district": district, "kind": kind, "h": h, "wide": wide, "deep": deep, "tree": tree, "pad": district in ["downtown", "skyglass"] and h >= 45.0 and idx % 2 == 0, "lift": idx % 3 == 0, "star": idx % 4 == 0 }
			b.front = maxf(13.0, deep * (0.75 if kind == "podium_tower" else 0.5) + 1.95); b.bay = has_bay(gx, gz); b.cut = CUT.get(id, Vector2.ZERO); b.stands = {}; b.seats = []; out.append(b)
	for id: String in SHORE:		# with dice of their own: the others keep theirs
		var at := cell(id); var own := RandomNumberGenerator.new(); own.seed = hash("shore " + id); idx += 1
		out.append({ "id": id, "gx": at.x, "gz": at.y, "idx": idx, "at": Vector3(c.x + at.x * 60.0 + 30.0, 0.0, c.z + at.y * 50.0 + 25.0), "district": SHORE[id][0], "kind": SHORE[id][1], "h": SHORE[id][2], "wide": own.randf_range(18.0, 22.0), "deep": own.randf_range(16.0, 19.0), "tree": 1.0, "pad": false, "lift": false, "star": false, "front": 13.0, "bay": false, "cut": Vector2.ZERO, "stands": {}, "seats": [], "shore": true })
	return out


## The plots of the outer row and column that have no houses: only their pavement is that of a block. The rest is a matter of MuseSquare.field.
static func open_plots() -> Array[Dictionary]:
	var c := MuseCityConfig.CENTER; var out: Array[Dictionary] = []
	for id: String in OPEN: var at := cell(id); out.append({ "id": id, "gx": at.x, "gz": at.y, "idx": 70 + out.size(), "at": Vector3(c.x + at.x * 60.0 + 30.0, 0.0, c.z + at.y * 50.0 + 25.0), "district": "garden", "kind": "none", "h": 0.0, "bay": false, "lift": false, "cut": Vector2.ZERO, "stands": {}, "seats": [], "open": OPEN[id], "shore": true })
	return out


static func cell(id: String) -> Vector2i: var p := id.split(","); return Vector2i(int(p[0]), int(p[1]))
## Is that a plot without houses?
static func bare(at: Vector2i) -> bool: var id := "%d,%d" % [at.x, at.y]; return id in PARKS or OPEN.has(id)


## Ten blocks have a parking bay in the middle of their north side (MuseTraffic).
static func has_bay(gx: int, gz: int) -> bool: return (gx >= -3 and gx <= 0 and gz in [1, -1]) or (gx == 1 and gz in [2, -1])


const MADE := []				# the blocks that have their houses; none named: all of them
static func made(id: String) -> bool: return MADE.is_empty() or id in MADE


# ---- the houses round it -------------------------------------------------------------------------------------------------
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
const NAMED := { "-1,0": "cafe", "0,1": "bakery", "1,0": "mail", "-2,2": "market" }		# shops with a place of their own on the map, in the middle of their south side or beside the lift
enum { SOUTH, EAST, NORTH, WEST }


## How far the tower itself reaches from the middle, above the shops: the houses fill everything between it and the pavement, so there is no pit behind them.
static func core(b: Dictionary) -> Vector2:
	match b.kind:
		"slim_point": return Vector2(b.wide * 0.31, b.deep * 0.31)
		"curved_corner": return Vector2(b.wide * 0.41, b.deep * 0.5)
	return Vector2(b.wide * 0.5, b.deep * 0.5)


## The way from the street into the middle of the south side: a lift stands there, or it leads into a courtyard.
static func open_south(b: Dictionary) -> bool: return b.lift or b.kind == "courtyard_low"


## The houses of a block, each with its fronts, and the gaps between them. `turns` counts how often each quarter has chosen a shop, so that no shop has another of its kind next door.
static func houses(b: Dictionary, turns: Dictionary) -> Dictionary:
	if b.has("open"): return { "houses": [], "gaps": [] }
	var dice := RandomNumberGenerator.new(); dice.seed = hash("block " + String(b.id)); var style: Dictionary = STYLE[b.district]; var list: Array[Dictionary] = []; var gaps: Array[Dictionary] = []; var c := core(b); var roof: float = b.h - 1.2; var last := ""; var before := ""
	var alley := WEST if dice.randf() < 0.5 else EAST; var first := dice.randf() < 0.5; var used: Array[int] = []
	for side: int in [SOUTH, EAST, NORTH, WEST]:
		var long := side in [SOUTH, NORTH]; var parts: Array = []		# from left to right as seen from the street: width, and what is there
		if long:
			var mid := "lift" if side == SOUTH and b.lift else "court" if side == SOUTH and open_south(b) else "bay" if side == NORTH and b.bay else "house"; parts = [[CORNER.x, "corner"], [DOOR, "house"], [DOOR, mid], [DOOR, "house"], [CORNER.x, "corner"]]
		elif side == alley: parts = [[DOOR, "house"], [3.5, "alley"], [3.5, "house"]] if first else [[3.5, "house"], [3.5, "alley"], [DOOR, "house"]]
		else: parts = [[DOOR, "house"], [DOOR, "house"]]
		var x := -LINE.x if long else -7.0; var depth := (LINE.y - minf(c.y, 7.0) if long else LINE.x - minf(c.x, 8.2)) + 0.3
		for p: Array in parts:
			var w: float = p[0]; var mid_: float = x + w * 0.5; x += w
			if p[1] not in ["house", "corner"]: gaps.append({ "side": side, "x": mid_, "w": w, "kind": p[1], "depth": (LINE.y - c.y if long else LINE.x - c.x) }); continue
			var designs: Array = style.designs; var design: String = designs[dice.randi_range(0, designs.size() - 1)]
			while design == last: design = designs[dice.randi_range(0, designs.size() - 1)]
			if w < 5.0 and design in ["palais", "deco", "modern", "store"]: design = "gable" if last != "gable" else "walkup"
			last = design; var floors := dice.randi_range(style.floors.x, style.floors.y); while floors > 1 and MuseFronts.height(design, floors) + { "mansard": 2.5, "gable": 3.2, "eaves": 1.2 }.get(MuseFronts.DESIGNS[design].top, 0.4) > roof: floors -= 1
			var trade := _trade(b, side, w, p[1] == "corner", mid_, turns, used); var t: Array = MuseTrades.ALL[trade]; var grounds: Array = style.grounds; var ground: String = FITS.get(t[MuseTrades.ID], grounds[dice.randi_range(0, grounds.size() - 1)])
			if ground == "cinema" and (w != DOOR or p[1] == "corner"): ground = "deco"
			if (p[1] == "corner" or w < 5.0) and ground in ["market", "stoop", "loading", "cinema"]: ground = "timber"
			if w < 5.0 and ground in ["arcade", "deco"]: ground = "timber"
			if ground == "loading" and design not in ["store", "gable", "clinker", "walkup"]: ground = "timber"
			if ground == before and ground in ["timber", "modern", "deco", "arcade"]: ground = "modern" if ground == "timber" and (w < 5.0 or dice.randf() < 0.35) else "timber" if ground != "timber" else ["deco", "arcade"][dice.randi_range(0, 1)]		# not two of the same side by side
			before = ground
			var h := { "side": side, "x": mid_, "w": w, "depth": CORNER.y if p[1] == "corner" else depth, "design": design, "floors": floors, "ground": ground, "corner": p[1] == "corner", "trade": trade, "own": dice.randf(), "door": dice.randi_range(-1, 1), "awning": ["striped", "plain", "striped", "round", "", ""][dice.randi_range(0, 5)] }
			h.wall = Color(String(WALLS[design][dice.randi_range(0, WALLS[design].size() - 1)])); h.trim = Color(String(TRIMS[dice.randi_range(0, TRIMS.size() - 1)])); h.sash = Color(String(SASHES[dice.randi_range(0, SASHES.size() - 1)])); h.wood = Color(String(t[MuseTrades.WOOD])); h.cloth = Color(String(t[MuseTrades.CLOTH]))
			if design in ["loft", "deco", "college"]: h.trim = h.wall.lightened(0.06)
			if ground == "stoop": h.wood = h.sash
			if ground in ["arcade", "deco", "modern", "cinema", "stoop", "loading"]: h.awning = "" if ground != "arcade" or h.awning == "round" else h.awning
			h.top = MuseFronts.HALL + floors * float(MuseFronts.DESIGNS[design].fh); h.end = MuseFronts.height(design, floors); h.roof = h.end + { "mansard": 2.45, "eaves": 1.15, "gable": -0.1 }.get(MuseFronts.DESIGNS[design].top, h.top - h.end); list.append(h)
	return { "houses": list, "gaps": gaps }


## Whose shop it is: one of its quarter, none of them twice in a block, and each in its turn. Where the quarter has no more to offer, one from anywhere.
static func _trade(b: Dictionary, side: int, w: float, corner: bool, x: float, turns: Dictionary, used: Array[int]) -> int:
	if NAMED.has(b.id) and side == SOUTH and not corner and (absf(x) < 1.0 or open_south(b) and x > 1.0): used.append(MuseTrades.place(NAMED[b.id])); return used.back()
	for all: Array in [MuseTrades.QUARTERS[b.district], MuseTrades.ALL.map(func(q: Array) -> String: return q[MuseTrades.ID])]:
		var whose: String = b.district if all.size() < MuseTrades.ALL.size() else "all"
		for n in all.size():
			var i: int = turns.get(whose, 0); turns[whose] = i + 1; var step := 5 if all.size() % 5 != 0 else 7; var id: String = all[(i * step + i / all.size()) % all.size()]; var place := MuseTrades.place(id)
			if id in NAMED.values() or place in used: continue
			if FITS.get(id, "") in ["cinema", "market", "loading"] and (corner or w < 5.0): continue
			used.append(place); return place
	return MuseTrades.place("books")


## From the frame of a front (x to the right, z out to the street) to that of the block.
static func turned(side: int) -> Basis: return Basis(Vector3.UP, [0.0, PI * 0.5, PI, -PI * 0.5][side])
static func stand(side: int, x: float) -> Transform3D: var t := turned(side); return Transform3D(t, t * Vector3(x, 0.0, LINE.y if side in [SOUTH, NORTH] else LINE.x))
