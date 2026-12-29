class_name UnWoods extends Node3D
## What can be found of The Unplace out in the bay: a door that stands by itself, deep in the woods where no path goes, and on the way to it a few things that nobody has lost.
## Nothing on the map says so. There is a scrap of stair carpet under the leaves, farther up there is another one; there is a seat, and a lamp that is on.

const DOOR := Vector2(-136.0, 12.0)
const TURN := 90.0				# it looks east, at whoever comes up from Old Nibbling
var main: Main
var door: UnDoor


func setup(m: Main) -> void:
	main = m; name = "UnplaceWoods"; door = UnDoor.make("foyer", _at(DOOR.x, DOOR.y, _low()), TURN, m, true); add_child(door)
	var red := { "grey": 0.9, "bright": 0.20, "wash": Color(0.86, 0.16, 0.20), "moss": 0.55, "moss_tone": Color(0.36, 0.42, 0.20), "tile": 0.5, "page": 1.0 }; var run := UnKit.cast("scraps"); run.material_override = UnKit.cloth("un_sheet", { "carpet": 1.0, "tile": 1.15 }); run.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(run)
	_put(UnKit.cast("mat", _at(DOOR.x + 0.92, DOOR.y, 0.012), 1.0, { "tile": 0.5 }), 90.0, true)
	# the front row; one of the seats has given up
	_put(UnKit.scan("armchair", _at(-126.6, 15.2, -0.10), 1.22, 0.0, red), -112.0, false, true).rotate_object_local(Vector3.BACK, 0.07); _put(UnKit.scan("armchair", _at(-110.4, 3.6, 0.32), 1.18, 0.0, red), 30.0, false, true).rotate_object_local(Vector3.BACK, 1.38)
	_put(UnKit.cast("stanchion", _at(-85.4, 8.4, -0.12), 1.0, { "tile": 0.5 }), 20.0, false).rotate_object_local(Vector3.BACK, 0.16)
	var lamp := _put(UnKit.scan("oil_lamp", _at(-117.8, 13.4, -0.02), 1.15, 0.0), 40.0, true, true); var l := OmniLight3D.new(); l.name = "Lamp"; l.position = lamp.position + Vector3(0, 0.85, 0); l.omni_range = 8.0; l.light_color = Color(1.0, 0.66, 0.36); l.light_energy = 1.3; l.distance_fade_enabled = true; l.distance_fade_begin = 60.0; l.distance_fade_length = 15.0; l.light_cull_mask = 0xFFFFF & ~Unplace.OWN; add_child(l)
	for g: Node in find_children("*", "GeometryInstance3D", true, false): if not door.is_ancestor_of(g): var v := g as GeometryInstance3D; v.layers = 1; v.visibility_range_end = 95.0; v.visibility_range_end_margin = 8.0


func _at(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, main.world.terrain.height_at(x, z) + up, z)
## So low that there is ground under all of its sill.
func _low() -> float:
	var y := main.world.terrain.height_at(DOOR.x, DOOR.y); var low := y
	for z: float in [-0.9, 0.9]:
		for x: float in [-0.2, 0.2]: low = minf(low, main.world.terrain.height_at(DOOR.x + x, DOOR.y + z))
	return low - y
func _put(g: MeshInstance3D, yaw: float, along: bool, solid := false) -> MeshInstance3D:
	g.rotation = Vector3(0, deg_to_rad(yaw), 0); add_child(g)
	if along: var n := main.world.terrain; var p := g.position; var e := 0.4; var up := Vector3(n.height_at(p.x - e, p.z) - n.height_at(p.x + e, p.z), 2.0 * e, n.height_at(p.x, p.z - e) - n.height_at(p.x, p.z + e)).normalized(); g.basis = Basis(Quaternion(Vector3.UP, up)) * g.basis
	if solid: var b := UnKit.solid(g, "wood", true); add_child(b)
	return g


## Beside the door, two steps before it and out of its way: here the game remembers whoever stopped playing in there.
func doorstep() -> Vector3: var p := _at(DOOR.x + 3.4, DOOR.y + 1.6); return p + Vector3.UP * 0.05
