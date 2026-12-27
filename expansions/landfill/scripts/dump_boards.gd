class_name DumpBoards extends Node3D
## Every painted board of the dump and the works, each on its wall, its posts or its stake. What is on them stands in Signs.ALL.

const EAST := PI * 0.5
const SOUTH := 0.0
const WEST := -PI * 0.5
const NORTH := PI
var main: Main
var works: DumpWorks
var jobs := {}						# which job -> its board
var weight: MeshInstance3D
var dial: MeshInstance3D


func setup(m: Main, w: DumpWorks) -> void:
	main = m; works = w; var gate := works.spot("gate"); var hall := works.spot("hall")
	for side: float in [1.0, -1.0]: Signs.on_wall(self, "dump_gate", gate * Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(0, 6.55, 0.68 * side)))
	Signs.on_wall(self, "dump_hall", hall * Transform3D(Basis(), Vector3(-2.0, 6.62, 11.06)))
	Signs.on_wall(self, "dump_muncher", works.spot("hopper") * Transform3D(Basis(), Vector3(0, 3.02, -1.84)))
	weight = Signs.on_wall(self, "dump_scale", works.spot("scale_house") * Transform3D(Basis(Vector3.UP, WEST), Vector3(-2.42, 4.24, 0)))
	# The face of the meter hangs in its frame; what turns on it is a child of the board itself.
	var held := Node3D.new(); held.name = "Dial"; held.set_meta("holds", "wall"); held.transform = works.spot("meter") * Transform3D(Basis(), Vector3(0, 5.3, 0.135)); add_child(held); dial = Signs.board("dump_meter"); dial.set_meta("held", "wall"); held.add_child(dial)
	posts("dump_works", -409.0, -171.5, EAST, 1.5); posts("dump_king", -416.6, -183.4, EAST, 0.95); posts("dump_loos", -411.9, -138.0, EAST, 1.7); posts("dump_buns", -439.6, -104.5, EAST, 1.0)
	posts("tank_gravy", -501.6, -181.3, SOUTH, 1.25, false); posts("tank_peas", -465.6, -181.3, SOUTH, 1.25, false); posts("tank_choc", -489.4, -164.6, EAST, 1.25, false); posts("tank_bath", -491.4, -127.0, NORTH, 1.25, false)
	posts("dump_gas", -453.0, -119.6, 0.32 * PI, 1.05); posts("tank_soap", -469.6, -163.4, SOUTH, 1.25, false); posts("tank_not", -465.2, -163.4, SOUTH, 1.25, false)
	posts("egg_bert", -464.6, -159.0, 0.75 * PI, 1.1); posts("egg_na", -445.6, -145.0, 0.75 * PI, 1.1); posts("dump_summit", -310.8, -46.2, -0.75 * PI, 1.0); posts("dump_flush", -312.0, -55.2, NORTH, 1.0)
	for q: Array in [["skip_paper", -368.0], ["skip_glass", -364.4], ["skip_tins", -360.8], ["skip_rest", -357.2]]: posts(q[0], q[1], -187.85, SOUTH, 2.3, false)
	jobs["feed"] = posts("job_feed", -416.4, -156.4, EAST, 1.02); jobs["sort"] = posts("job_sort", -373.4, -179.2, -0.23 * PI, 1.02); jobs["plunge"] = posts("job_plunge", -391.2, -217.0, WEST, 1.02)
	stake(-407.4, -213.4, NORTH, [["to_works", 2.05, 0.10, 0.03], ["to_hall", 1.62, -0.10, -0.04]]); stake(-393.0, -166.4, WEST, [["to_top", 2.05, 0.10, -0.03], ["to_city", 1.62, -0.31, 0.04]]); stake(-406.7, -99.0, NORTH, [["to_pond", 1.9, 0.12, -0.05]])
	stake(-427.4, -152.2, EAST, [["dump_pull", 1.5, -0.12, 0.05]]); stake(-415.0, -138.9, EAST, [["dump_rinse", 1.7, 0.14, -0.03]])

	# what somebody has made of it
	posts("fun_flume", -457.9, -132.0, -0.267 * PI, 1.05); posts("fun_henge", -538.4, -98.8, EAST, 1.0); posts("fun_beds", -452.6, -99.8, NORTH, 1.05); posts("fun_cinema", -382.4, -152.9, WEST, 1.05); posts("fun_push", -374.6, 45.4, WEST, 1.05); posts("fun_bins", -309.6, -205.8, WEST, 1.0)
	var hall_ := works.spot("museum"); var turn := hall_.basis.get_euler().y; var door := hall_ * Vector3(0, 0, 7.75); posts("fun_museum", door.x, door.z, turn, 2.45)
	for i in DumpFun.WHO.size(): var a := deg_to_rad((i - 3) * 33.0); var p := hall_ * Vector3(sin(a) * 6.45, 0, -cos(a) * 6.45); stake(p.x, p.z, turn - a, [["who_" + DumpFun.WHO[i], 2.42, 0.0, [0.03, -0.02, 0.025, -0.03, 0.02, -0.025, 0.03][i]]])

## The highest solid thing there: some of them stand on slabs.
func ground(x: float, z: float) -> float: return main._floor(x, z).y
func posts(id: String, x: float, z: float, turn: float, low: float, both := true) -> MeshInstance3D: return Signs.on_posts(self, id, Vector3(x, main.world.terrain.height_at(x, z), z), turn, low, 0.5, both)
func stake(x: float, z: float, turn: float, planks: Array) -> void: Signs.on_stake(self, Vector3(x, main.world.terrain.height_at(x, z), z), turn, planks)
