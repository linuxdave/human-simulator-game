class_name NibbleDrive extends Node3D
## The way out to New Nibbling: the bridge as one sees it, its lamps, the span that opens, the boards beside the road and the signs along it, and whoever else is on the road.
## What is solid of the bridge itself is MuseBridge; the meshes come from tools/drive (dress.py, bascule.py, boards.py), what is solid of them stands in data/drive/solids.json.

const FAR := 1400.0
static var _solids := {}
static var _looks := {}
var main: Main
var city: MuseCityAdapter
var draw: Drawbridge
var way: Wayside
var boat: TallBoat
var lights: Array[OmniLight3D] = []
var _lit := -1.0


## Three jumps over the gap, each player for themselves, and there are wings to be had. A little later the wheel arrives as well.
const JOB := "city_jump"
const PRIZE := "hat_jump"
const JUMPS := 3


static func register_data() -> void:
	Packs._loaded["drive"] = true; for k: String in [PRIZE, "prop_wheel"]: Packs._mesh["drive/" + k] = mesh(k, "leaf")
	if Prop.kinds.is_empty(): Prop.kinds = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json")).kinds
	Prop.kinds["drive_wheel"] = { "pack": "drive", "mesh": "prop_wheel", "mass": 7, "shape": "cyl", "grip": 0.8, "bounce": 0.45 }
	if not Data.items.has(PRIZE):
		var i: Dictionary = Data.items["hat_crown"].duplicate(true); i.id = PRIZE; i.name = "Wings for Beginners"; i.joke = "They do nothing. It was the bridge."; i.hint = "Jump over the open drawbridge on the way to New Nibbling. Three times."
		i.wear = { "pack": "drive", "mesh": PRIZE, "at": [0, 1.515, -0.004], "k": 1.0, "turn": [-3, 0, 0], "bone": "head" }; Data.items[PRIZE] = i; Data.item_order.append(PRIZE)
	Data.missions[JOB] = { "id": JOB, "name": "Mind the gap", "ask": "Jump over the open drawbridge three times.", "done": "You can fly! Nearly. Here are some wings.", "count": JUMPS, "reward": PRIZE, "kind": "city", "place": "city", "where": "Halfway to New Nibbling: pull the lever, take a run-up, and do not slow down." }


## One more jump for that player. What there is to say about it.
func counted(h: Human) -> String:
	var key := "bridge_jumps_%d" % h.player; var n := int(Save.state.stats.get(key, 0)) + 1; Save.state.stats[key] = n; if n > JUMPS: return ""
	if not Save.state.missions.get(JOB, {}).get("done", false): Save.state.missions[JOB] = { "done": n >= JUMPS, "count": n if n >= JUMPS else maxi(n, int(Save.state.missions.get(JOB, {}).get("count", 0))), "best": 0.0 }
	Save.touch(); Bus.mission_changed.emit(JOB); if n < JUMPS: return "● ".repeat(n) + "○ ".repeat(JUMPS - n)
	Fx.confetti(main.world, h.global_position + Vector3.UP * 2.0); main.give(PRIZE, h); if main.house: main.house.deliver(JOB)
	return Data.missions[JOB].done


static func forget() -> void: _solids.clear(); _looks.clear()
static func look(name_ := "bridge") -> Material:
	if not _looks.has(name_): _looks[name_] = load("res://assets/drive/%s.tres" % name_)
	return _looks[name_]
static func mesh(k: String, coat := "bridge") -> Mesh: var m: Mesh = load("res://assets/drive/mesh/%s.res" % k); m.surface_set_material(0, look(coat)); return m
static func shapes(k: String) -> Array:
	if _solids.is_empty():
		var all := Data.read("drive/solids"); for q: String in all: _solids[q] = DumpWorks._shapes(all[q])
	return _solids.get(k, [])
static func fill(b: Node3D, k: String, t := Transform3D.IDENTITY) -> void: for s: Array in shapes(k): var c := CollisionShape3D.new(); c.shape = s[0]; c.transform = t * (s[1] as Transform3D); b.add_child(c)


## One mesh, and beside it what is solid of it.
static func put(parent: Node3D, k: String, t: Transform3D, coat := "bridge", solid := true) -> MeshInstance3D:
	var g := MeshInstance3D.new(); g.name = k.to_pascal_case(); g.mesh = mesh(k, coat); g.transform = t; g.set_meta("asset", "drive/" + k); var big := g.mesh.get_aabb().size.length(); g.visibility_range_end = clampf(big * 60.0, 120.0, FAR); parent.add_child(g)
	if solid and not shapes(k).is_empty(): var b := StaticBody3D.new(); b.name = k.to_pascal_case() + "Solid"; b.collision_layer = 1; b.collision_mask = 0; b.transform = t; fill(b, k); parent.add_child(b)
	return g


## Glass with a light in it: dark by day, unless it says something.
static func glass(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = colour.darkened(0.25); m.roughness = 0.12; m.metallic_specular = 0.7; m.emission_enabled = true; m.emission = colour; m.emission_energy_multiplier = 0.0; return m


func setup(m: Main, c: MuseCityAdapter) -> void:
	main = m; city = c; _wear(); _lamps()
	draw = Drawbridge.new(); draw.name = "Drawbridge"; add_child(draw); draw.setup(m, c)
	way = Wayside.new(); way.name = "Wayside"; add_child(way); way.setup(self)
	boat = TallBoat.new(); add_child(boat); boat.setup(draw); draw.guests.append(boat)


## The bridge itself, span by span.
func _wear() -> void:
	for i in MuseBridge.PATH.size() - 1:
		var mid := (MuseBridge.PATH[i] + MuseBridge.PATH[i + 1]) * 0.5
		for k: String in ["span_7a", "span_7b"] if i == MuseBridge.DRAW else ["span_%d" % i]: put(self, k, Transform3D(Basis(), mid), "bridge", false)


## Lamps along it, left and right in turn. Each stands on a bracket of its own outside the railing, so nobody drives into one.
var _bulbs: StandardMaterial3D
func _lamps() -> void:
	_bulbs = glass(Color(1.0, 0.80, 0.52))
	for q: Array in Data.read("drive/lamps").lamps:
		var i := int(q[0]); var s := float(q[1]); var side := float(q[2]); var at := MuseBridge.edge(i, side, 6.95).lerp(MuseBridge.edge(i + 1, side, 6.95), s); var on := MuseBridge.PATH[i].lerp(MuseBridge.PATH[i + 1], s); var to := on - at; at.y = on.y
		var t := Transform3D(Basis(Vector3.UP, atan2(to.z, -to.x)), at); put(self, "lamp", t); var g := put(self, "lamp_glass", t, "bridge", false); g.material_override = _bulbs
		var l := OmniLight3D.new(); l.position = t * Vector3(-1.60, 4.55, 0); l.omni_range = 17.0; l.omni_attenuation = 1.2; l.light_color = Color(1.0, 0.78, 0.50); l.light_energy = 0.0; l.visible = false; l.distance_fade_enabled = true; l.distance_fade_begin = 110.0; l.distance_fade_length = 40.0; l.light_specular = 0.3; add_child(l); lights.append(l)


func _process(_dt: float) -> void:
	var power := main.world.mood.lamp_power; if absf(power - _lit) < 0.004: return
	_lit = power; _bulbs.emission_energy_multiplier = power * 5.0
	for l in lights: l.visible = power > 0.01; l.light_energy = power * 1.9
	draw.set_lamps(power); way.set_lamps(power); boat.set_lamps(power)
