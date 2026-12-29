class_name UnLife extends Node3D
## Everybody who lives in The Unplace, and everything in it that does something. The scenery only stands there; this is what waits.

# every door in here: where it stands (over the ground there, or so high), which way it looks (degrees), whose picture hangs in it, and what is said beside it
const DOORS := {
	"foyer": [Vector3(0, INF, 148.4), 180.0, "woods", "Go back to the woods"], "wings": [Vector3(30.0, INF, 126.0), -62.0, "sky", "Open the door"], "sky": [Vector3.ZERO, 0.0, "wings", "Open the door"], "sky_out": [Vector3.ZERO, 0.0, "woods", "Go back to the woods"],
	"herd": [Vector3(-126.0, INF, 10.0), 100.0, "tea", "Open the door"], "tea": [Vector3(-5.6, -1.52, -131.4), 152.0, "herd", "Open the door"], "tea_out": [Vector3(5.6, -1.52, -131.4), -152.0, "woods", "Go back to the woods"],
	"choir": [Vector3(94.0, INF, 8.0), 205.0, "bed", "Open the door"], "bed": [Vector3(0.0, 10.46, 3.0), 180.0, "choir", "Open the door"] }
const POST := Vector2(1.9, 69.0)
var scenery: UnScenery
var main: Main
var moon: UnMoon
var folk: Array[UnFolk] = []
var doors := {}					# id -> UnDoor
var choir: UnChoir


func setup(s: UnScenery, m: Main) -> void:
	scenery = s; main = m; name = "Life"; moon = UnMoon.new(); add_child(moon); moon.setup(s)
	_person("usher", "Mr. Presently", Vector2(3.4, 127.0), -12.0, UnStory.usher); _person("tuffet", "Old Tuffet", Vector2(-88.0, 13.5), 60.0, UnStory.tuffet)
	var easel := UnBehind.spot(-13.6, 9.6); _person("paint", "Madame Undercoat", Vector2(easel.x, easel.z), rad_to_deg(UnBehind.way(-13.6, -108.0)), UnStory.paint)
	choir = UnChoir.new(); for q: Node3D in [choir, UnHerd.new(), UnAunts.new(), UnQueue.new(), UnHedge.new(), UnBehind.new()]: add_child(q); q.setup(self)
	_doors(); _post(); _tuesdays()


## Where the middle of the bed is in the world: everything in here is measured from there.
static func origin(n: Node3D) -> Vector3:
	var p: Node = n; while p and not p is UnScenery: p = p.get_parent()
	return (p as Node3D).global_position if p else Vector3.ZERO


func _person(what: String, who: String, at: Vector2, yaw: float, says: Callable) -> UnFolk:
	var f := UnFolk.make(what, who); f.position = scenery.land.at(at.x, at.y); f.rotation.y = deg_to_rad(yaw); f.lines = says; add_child(f); folk.append(f); return f


# ---- doors ------------------------------------------------------------------------------------------------------------------------
## They stand about in pairs. Whoever goes in at the pasture comes out on the tea table, and nobody in here has ever found that odd.
func _doors() -> void:
	for id: String in DOORS:
		var q: Array = DOORS[id]; var at: Vector3 = q[0]; var yaw: float = q[1]
		if at.y == INF: at = scenery.land.at(at.x, at.z, -0.03)
		if id == "sky": at = UnBehind.spot(-3.0, 21.0, -0.02); yaw = rad_to_deg(UnBehind.way(-3.0, 178.0))
		if id == "sky_out": at = UnBehind.spot(3.4, 21.6, -0.02); yaw = rad_to_deg(UnBehind.way(3.4, 186.0))
		if id == "bed": at -= moon.lap.position
		var d := UnDoor.make(q[2], at, yaw, main); d.id = id; d.says = q[3]; doors[id] = d; (moon.lap if id == "bed" else self as Node3D).add_child(d)
		if q[2] == "woods": var s := UnKit.cast("sign_out", Vector3(0, 3.52, 0.06), 1.12, { "tile": 0.5 }); s.rotation = Vector3(0.06, 0, 0.035); d.add_child(s)
	for id: String in DOORS: if doors.has(DOORS[id][2]): doors[id].twin = doors[DOORS[id][2]]
## All the ways out lead to the one in the woods, and that one leads in at the front.
func out(woods: UnDoor) -> void:
	for id: String in DOORS: if DOORS[id][2] == "woods": doors[id].twin = woods
	woods.twin = doors.foyer


## Where the carpets part. It is perfectly clear, to somebody who knows the way.
func _post() -> void:
	var at := scenery.land.at(POST.x, POST.y, -0.10); var o := { "tile": 0.5 }; scenery.put(UnKit.cast("post", at, 1.0, o), "wood", true); var n := 0
	for q: Array in [["sign_opening", 3.02, 52.0], ["sign_pasture", 2.66, -31.0], ["sign_choir", 2.30, 36.0], ["sign_hedge", 1.94, 12.0], ["sign_queue", 1.58, -5.0], ["sign_aunts", 1.22, -52.0]]:
		var s := UnKit.cast(q[0], at + Vector3(0, q[1], 0), 1.0, o); s.rotation = Vector3(0, deg_to_rad(q[2]), [0.03, -0.05, 0.04, 0.02, -0.03, 0.05][n]); s.position += s.basis.z * 0.085; add_child(s); n += 1


# ---- seven days in jars ---------------------------------------------------------------------------------------------------------------
func _tuesdays() -> void:
	for q: Array in [["sky", UnBehind.spot(-39.5, 1.1, 0.05), self], ["head", Vector3(-125.6, 26.72, -38.7), self], ["shell", Vector3(-141.65, 14.42, 54.45), self], ["tea", Vector3(5.2, -0.30, -139.0), self], ["bed", scenery.land.at(3.4, -26.2, 0.10), self]]:
		if UnStory.has(UnStory.DAYS, q[0]): continue
		var on: Node3D = q[2]; on.add_child(UnDay.jar(q[0], (q[1] as Vector3) - (on.position if on != self else Vector3.ZERO)))
	if not UnStory.has(UnStory.DAYS, "choir"): choir.mouths[4].swallow()
