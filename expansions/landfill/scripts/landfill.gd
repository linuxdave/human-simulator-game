class_name Landfill extends Node3D
## Mount Stinkmore and the Number Two Works: the dump and the sewage plant on the coast across the water from New Nibbling.
## The ground is a land of its own in Terrain (data/terrain/landfill.json, shaped by tools/landfill/land.py); everything that stands on it is put there from here.
## The truck road comes over from the city's street at ROAD: that line is all the two have in common.

const ROAD := -400.0				# x of the city's street that goes on as the truck road
var main: Main
var plan: Dictionary
var heaps: DumpHeaps
var works: DumpWorks
var goo: DumpGoo
var life: DumpLife
var boards: DumpBoards
var loose: DumpLoose
var jobs: DumpJobs
var whiff: DumpWhiff
var muncher: DumpMuncher
var toys: DumpToys
var flume: DumpFlume
var fun: DumpFun
var _lit := -1.0


static func register_data() -> void:
	if Data.areas.any(func(a: Dictionary) -> bool: return a.id == "landfill"): return
	Data.areas.push_front({ "id": "landfill", "name": "Mount Stinkmore", "shape": "poly", "at": [[-394, -290], [-394, -243], [-262, -218], [-252, -120], [-250, 60], [-285, 122], [-400, 114], [-470, 108], [-524, 82], [-550, 30], [-562, -60], [-562, -92], [-409, -92], [-409, -186], [-426, -186], [-426, -243], [-406, -243], [-406, -290]] })
	Data.areas.push_front({ "id": "sewage", "name": "The Number Two Works", "shape": "poly", "at": [[-426, -243], [-426, -186], [-409, -186], [-409, -92], [-566, -92], [-566, -232]] })
	DumpLoose.register_data(); DumpJobs.register_data()


func setup(m: Main) -> void:
	main = m; plan = Data.read("landfill/plan"); var built: Dictionary = Data.read("landfill/works")
	works = _new(DumpWorks.new(), "Works"); works.setup(built)
	goo = _new(DumpGoo.new(), "Goo"); goo.setup(main.world.terrain, built.goo); main.world.goo = goo
	var lying: Dictionary = Data.read("landfill/heaps"); heaps = _new(DumpHeaps.new(), "Heaps"); heaps.setup(lying)
	life = _new(DumpLife.new(), "Life"); life.setup(main, works, lying)
	boards = _new(DumpBoards.new(), "Boards"); boards.setup(main, works)
	loose = _new(DumpLoose.new(), "Loose"); loose.setup(main)
	jobs = _new(DumpJobs.new(), "Jobs"); jobs.setup(main, boards)
	whiff = _new(DumpWhiff.new(), "Whiff"); whiff.setup(main)
	muncher = _new(DumpMuncher.new(), "Muncher"); muncher.setup(main, works, loose, jobs, boards.dial)
	toys = _new(DumpToys.new(), "Toys"); toys.setup(main, works, loose, jobs, boards, whiff)
	flume = _new(DumpFlume.new(), "Flume"); flume.open(main, works, jobs, whiff)
	fun = _new(DumpFun.new(), "Fun"); fun.setup(main, works, jobs, whiff)


func _new(n: Node, called: String) -> Node: n.name = called; add_child(n); return n


func _process(_dt: float) -> void:
	var power := main.world.mood.lamp_power; if absf(power - _lit) > 0.004: _lit = power; works.set_lamps(power)


## What goes on here while nobody is anywhere near: nothing. From the edge of the dump it is a hundred and fifty metres to the next place where anybody could see a rubber duck nod.
func slumber(s: Slumber) -> void:
	var here := AABB(Vector3(-566, -30, -236), Vector3(316, 110, 358))
	s.still(toys, 150.0, here, func() -> bool: return toys._flying.is_empty() and toys._shower <= 0.0); s.still(fun, 150.0, here); s.still(flume, 150.0, here); if flume.second: s.still(flume.second, 150.0, here)
	s.still(life, 150.0, here, func() -> bool: return life.beds.values().all(func(b: Array) -> bool: return float(b[2]) <= -79.0))
