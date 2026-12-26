class_name Jungle extends Node3D
## Everything that moves on Sweltering: the big animals, the lighthouse and the odd jobs.

var world: World
var human: Human
var plan: Dictionary
var beasts: Array[Beast] = []
var notes: MissionNotes
var wash: MissionWash
var regatta: MissionRace
var _beam: Node3D
var _turn := 0.0
var _glow: OmniLight3D


func setup(w: World, h: Human) -> void: world = w; human = h; plan = Data.read("sweltering"); beasts = Beast.herd("sweltering", w, h); _lighthouse(); _fire()


func missions(done: Callable) -> void:
	notes = MissionNotes.new(); notes.name = "Notes"; add_child(notes); notes.setup(self); notes.finished.connect(done); wash = MissionWash.new(); wash.name = "Wash"; add_child(wash); wash.setup(self); wash.finished.connect(done)
	regatta = MissionRace.new(); regatta.name = "Regatta"; regatta.id = "regatta"; world.add_child(regatta); regatta.setup(world, human, func(x: float, z: float) -> Vector3: return Vector3(x, world.terrain.sea - 0.55, z)); regatta.finished.connect(done)
	Bus.greeted.connect(_asked)


func _asked(p: Person) -> void:
	match p.d.get("job", ""):
		"notes": notes.start()
		"wash": wash.start()


## Two long beams that go round when it gets dark.
func _lighthouse() -> void:
	var at: Array = plan.lighthouse; _beam = Node3D.new(); _beam.position = Vector3(at[0], at[1] + 18.6, at[2]); add_child(_beam); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/lighthouse.gdshader")
	for i in 2: var c := CylinderMesh.new(); c.top_radius = 0.5; c.bottom_radius = 15.0; c.height = 190.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 24; c.rings = 1; c.material = m; var g := MeshInstance3D.new(); g.mesh = c; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.transform = Transform3D(Basis(Vector3.UP, PI * i) * Basis(Vector3.RIGHT, -PI / 2.0 - 0.03), Basis(Vector3.UP, PI * i) * Vector3(0, -2.8, 95.0)); _beam.add_child(g)
	var l := OmniLight3D.new(); l.omni_range = 26.0; l.light_energy = 3.0; l.light_color = Color(1.0, 0.86, 0.60); l.distance_fade_enabled = true; l.distance_fade_begin = 160.0; _beam.add_child(l)


## The Professor's fire has been going since 1987.
func _fire() -> void:
	var at := Vector3(plan.fire[0], plan.fire[1], plan.fire[2]); var q := QuadMesh.new(); q.size = Vector2(1.15, 1.5); q.center_offset = Vector3(0, 0.80, 0); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/flame.gdshader"); var g := MeshInstance3D.new(); g.mesh = q; g.material_override = m; g.position = at; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3(-0.8, 0, -0.8), Vector3(1.6, 1.8, 1.6)); add_child(g)
	_glow = OmniLight3D.new(); _glow.position = at + Vector3.UP * 0.9; _glow.light_color = Color(1.0, 0.55, 0.20); _glow.omni_range = 9.0; _glow.distance_fade_enabled = true; _glow.distance_fade_begin = 60.0; add_child(_glow)


func _process(dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001; _glow.light_energy = (1.5 + 0.35 * sin(t * 11.0) + 0.25 * sin(t * 17.3 + 1.0)) * (1.6 if world.mood and world.mood.lamp_power > 0.0 else 0.5)
	_turn = fposmod(_turn + dt * 0.42, TAU); _beam.rotation.y = _turn; _beam.visible = world.mood != null and world.mood.lamp_power > 0.0
