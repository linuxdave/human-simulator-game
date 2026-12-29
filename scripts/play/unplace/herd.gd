class_name UnHerd extends Node3D
## Old Tuffet's herd: armchairs, a sofa, a barber's chair with a temper, and footstools, which are their calves. They walk as one walks a wardrobe across a room, from leg to leg. Three of the calves have gone astray.

const HOME := Vector3(-104, 0, 6)
const WIDE := 17.0				# how far from its middle the herd grazes
# kind, name, x, z, dye, how it is covered
const ALL := [["sofa", "Gerald", -112, -3, Color(0.86, 0.44, 0.52)], ["armchair", "Marjorie", -101, -6, Color(0.40, 0.66, 0.64)], ["armchair", "Winston", -96, 9, Color(0.92, 0.66, 0.30)], ["armchair", "Little Edna", -110, 13, Color(0.66, 0.52, 0.86)], ["greenchair", "Percival", -119, 7, Color(0.42, 0.62, 0.36)], ["barber", "Barnaby the bull", -122, -9, Color(0.78, 0.22, 0.20)],
	["rocking", "Nan", -93.5, 17, Color(0.62, 0.42, 0.28)], ["lounge", "Sven", -105, 20, Color(0.80, 0.70, 0.50)], ["footstool", "Dot", -99, -11, Color(0.90, 0.60, 0.56)], ["footstool", "Plum", -107, 4, Color(0.60, 0.44, 0.74)]]
const STRAY := [["pip", "Pip", -30.0, -66.0, Color(0.96, 0.72, 0.34)], ["button", "Button", 1.0, 34.0, Color(0.44, 0.70, 0.78)], ["toffee", "Toffee", -78.0, 94.0, Color(0.80, 0.52, 0.34)]]
var chairs: Array[UnChair] = []


func setup(l: UnLife) -> void:
	name = "Herd"; var i := 0
	for q: Array in ALL: _one(l, q[0], q[1], Vector2(q[2], q[3]), q[4])
	for q: Array in STRAY:
		var in_ := UnStory.has(UnStory.CALVES, q[0]); i += 1; var c := _one(l, "footstool", q[1], Vector2(HOME.x + 5.0 * i - 9.0, HOME.z + 6.0) if in_ else Vector2(q[2], q[3]), q[4]); c.stray = "" if in_ else String(q[0]); if not in_: c.roam = 2.2


func _one(l: UnLife, kind: String, name_: String, at: Vector2, tone: Color) -> UnChair:
	var c := UnChair.chair(kind, name_, l.scenery.land.at(at.x, at.y), tone, l); add_child(c); chairs.append(c); return c
