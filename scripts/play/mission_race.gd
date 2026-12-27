class_name MissionRace extends Node3D
## Once Round the Houses: golden rings along a road, to be ridden or run through in order. It can be done again and again; it remembers the best time.
signal finished(id: String)
var id := "round_houses"
const REACH := 2.7
var world: World
var human: Human
var spots: Array[Vector3] = []
var next := 0				# the ring to go through now; 0 is the start
var running := false
var time := 0.0
var best := 0.0
var _rings: Array[MeshInstance3D] = []
var _beam: MeshInstance3D
var _board: MeshInstance3D		# beside the start: what it is called, and the best time on the strip below
var _lost := 0.0
var _gold: StandardMaterial3D
var _faint: StandardMaterial3D


func setup(w: World, h: Human, floor_at: Callable) -> void:
	world = w; human = h; var m: Dictionary = Data.missions[id]; best = Save.state.missions.get(id, {}).get("best", 0.0)
	for p: Array in m.rings: spots.append(floor_at.call(p[0], p[1]) + Vector3.UP * 1.15)
	_gold = StandardMaterial3D.new(); _gold.albedo_color = Color(1.0, 0.72, 0.16); _gold.metallic = 0.7; _gold.roughness = 0.25; _gold.emission_enabled = true; _gold.emission = Color(1.0, 0.62, 0.10); _gold.emission_energy_multiplier = 0.9
	_faint = _gold.duplicate(); _faint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _faint.albedo_color.a = 0.28; _faint.emission_energy_multiplier = 0.3; var t := TorusMesh.new(); t.inner_radius = 1.55; t.outer_radius = 1.78; t.rings = 48; t.ring_segments = 10
	for i in spots.size():
		var g := MeshInstance3D.new(); g.mesh = t; var a := spots[maxi(i - 1, 0)]; var b := spots[mini(i + 1, spots.size() - 1)]; var d := b - a; d.y = 0.0; g.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, PI / 2.0), spots[i] + Vector3.UP * 0.35); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.visibility_range_end = 160.0; add_child(g); _rings.append(g)
	var c := CylinderMesh.new(); c.top_radius = 0.9; c.bottom_radius = 0.9; c.height = 26.0; c.cap_top = false; c.cap_bottom = false; var light := ShaderMaterial.new(); light.shader = preload("res://shaders/beam.gdshader"); c.material = light; _beam = MeshInstance3D.new(); _beam.mesh = c; _beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _beam.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(_beam)
	var q: Array = m.board; var foot: Vector3 = floor_at.call(q[0], q[1]); _board = Signs.on_posts(self, m.sign, foot, deg_to_rad(q[2]), q[3], q[4]); _show()


func _show() -> void:
	for i in _rings.size(): _rings[i].visible = i == next or (running and i == next + 1); _rings[i].material_override = _gold if i == next else _faint
	_beam.visible = running; _beam.position = spots[mini(next, spots.size() - 1)] + Vector3.UP * 11.0; MissionRace.tell(_board, best, "Go through the ring!")


## The best time so far, or what to do if there is none yet.
static func tell(b: MeshInstance3D, best: float, else_: String) -> void: Signs.say(b, [[["BEST", Color(0.62, 0.86, 0.98)], ["%.1f" % best, Color(1.0, 0.86, 0.35)], ["s", Color(1.0, 0.86, 0.35), 0.2]]] if best > 0.0 else [[[else_, Color(1.0, 0.86, 0.45)]]])


func _physics_process(dt: float) -> void:
	human = Human.near(spots[next])		# either of two can take the next ring
	if not human.playing(): return
	if running: time += dt
	var to := spots[next] - human.global_position - Vector3.UP * 0.9; var flat := Vector2(to.x, to.z).length(); _rings[next].rotate_object_local(Vector3.UP, dt * 0.9)
	if flat < REACH and absf(to.y) < 3.2 and _allowed(): _through()
	elif running: _lost = _lost + dt if flat > 70.0 else 0.0; if _lost > 10.0: stop(); Bus.toast.emit("Never mind. The rings are still there.", "")


## Some races are only for hippos.
func _allowed() -> bool: var on: Array = Data.missions[id].get("mounts", []); return on.is_empty() or (human.mount != null and on.has(human.mount.kind))


func _through() -> void:
	if not running: running = true; time = 0.0; next = 0; Bus.toast.emit(Data.missions[id].name, "mission")
	Fx.burst(world, spots[next] + Vector3.UP * 0.3, 26, 0.8, Vector2(0.06, 0.06), 4.0, 70.0, [Color(1.0, 0.8, 0.2), Color(1.0, 0.95, 0.6)], -5.0, true); next += 1; _lost = 0.0
	if next < spots.size(): _show(); Bus.mission_changed.emit(id); return
	var s: Dictionary = Save.state.missions.get(id, {}); var first: bool = not s.get("done", false); var record := best <= 0.0 or time < best; if record: best = time
	Save.state.missions[id] = { "done": true, "count": spots.size(), "best": snappedf(best, 0.01) }; Save.touch(); var took := time; stop(); if human.camera: human.camera.shake(0.2)
	if first: finished.emit(id)
	else: Fx.confetti(world, human.global_position + Vector3.UP * 2.0); Bus.toast.emit("Round in %.1f seconds. %s" % [took, "A new best!" if record else "Your best is %.1f." % best], "mission")


## Which ring, and how long it has taken: for the corner of the screen.
func line() -> String: return "Ring %d of %d      %.1f s%s" % [next + 1, spots.size(), time, "\nBest %.1f s" % best if best > 0.0 else ""]


func stop() -> void: running = false; next = 0; _lost = 0.0; _show(); Bus.mission_changed.emit(id)
