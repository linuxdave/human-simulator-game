class_name Olive extends StaticBody3D
## After dark somebody very small looks out of the manhole in the old street. She has heard that there is a sea.

signal finished(id: String)
const ID := "olive_sea"
enum { AWAY, HERE, ALONG, LOOKING }
var main: Main
var world: World
var d: Dictionary
var state := AWAY
var pet: PetTurtle
var body: TurtleBody
var out := 0.0				# how far she is out of the hole
var done := false
var _tall := 0.8
var _duck := 0.0
var _next := 3.0
var _line := 0
var _quiet := 0.0
var _say: Label3D
var _said := 0.0
var _cover: MeshInstance3D		# the lid, on her head
var _yaw := 0.0


func setup(m: Main) -> void:
	main = m; world = m.world; d = Data.pets.olive; done = Save.state.pets.has("olive"); _tall = 1.42 * float(d.k); position = main.drains._at_hole(0.0); collision_layer = 0; collision_mask = 0
	var s := CylinderShape3D.new(); s.radius = 0.26; s.height = 0.52; var c := CollisionShape3D.new(); c.shape = s; c.position.y = 0.26; add_child(c); body = TurtleBody.make(d); add_child(body); _say = Beast.label(); _say.pixel_size *= 0.72; add_child(_say); visible = false
	_cover = MeshInstance3D.new(); _cover.mesh = Packs.mesh("drains", "lid"); body.add_child(_cover); _cover.scale = Vector3.ONE / float(d.k); _cover.position = Vector3(0, 1.455, 0.14); _cover.rotation = Vector3(-0.10, 0.3, 0.07); _cover.visible = false; if not done: add_to_group("usable")


func lick_point(_f: Vector3) -> Vector3: return global_position + Vector3.UP * 0.30
func lick_weight() -> float: return 0.3
func licked(_h: Human) -> bool: _duck = 2.6; say(["Eep!", "It tickles!", "It is wet! Is that the sea?"][randi() % 3], 1.6); return false
func can_use(h: Human) -> bool: return state == HERE and out > 0.85 and _quiet <= 0.0 and h.state == Human.WALK and h.global_position.distance_to(global_position) < 2.4
func use_text() -> String: return "Say hello to Olive" if _line < d.lines.size() - 1 else "Show Olive the sea"
func use(_h: Human) -> void:
	_quiet = 1.6; body.wave = 1.6; say(d.lines[_line], 5.0); _line += 1; _next = 9.0; if not Save.state.missions.has(ID): Save.state.missions[ID] = { "done": false, "count": 0, "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID); Bus.toast.emit(Data.missions[ID].name, "mission")
	if _line >= d.lines.size(): _line = 1; await get_tree().create_timer(2.6).timeout; if state == HERE: climb_out()


func say(t: String, secs := 3.0) -> void: _say.text = t; _said = secs; body.say_for(secs * 0.5)


## She is out, and the lid lies beside the hole.
func climb_out() -> void:
	_uncover(true); state = ALONG; out = 0.0; visible = false; collision_layer = 0; remove_from_group("usable"); var at := main._floor(position.x + 0.9, position.z - 0.5); at = main._floor(at.x, at.z)
	main._bring("olive", at, _yaw); pet = main.pets.olive; pet.follow(true); pet.words = d.trip; pet._word = 5.0; pet.say("Up!"); Fx.dust(world, at); _next = 2.0


func _cover_up() -> void: _cover.visible = true; main.drains.lid.visible = false; main.drains.lid.freeze = true; main.drains.lid.collision_layer = 0
func _uncover(aside: bool) -> void:
	if not _cover.visible: return
	_cover.visible = false; var l := main.drains.lid; l.visible = true; l.freeze = false; l.collision_layer = 4; if aside: l.transform = Transform3D(Basis(Vector3.UP, 0.4), main.drains._at_hole(0.045) + Vector3(0.95, 0.02, 0.35)); l.linear_velocity = Vector3.ZERO; l.home = l.transform; l.reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	if done: return
	_quiet = maxf(_quiet - dt, 0.0); _duck = maxf(_duck - dt, 0.0); _next -= dt
	match state:
		AWAY, HERE: _look_out(dt)
		ALONG: _on_the_way()


func _look_out(dt: float) -> void:
	var h := Human.near(global_position); var far := h.global_position.distance_to(global_position); if far > 60.0 and out <= 0.0: return
	var up: bool = world.mood.night and _duck <= 0.0 and not main.drains.busy and not main.drains.inside and not (main.race and main.race.running) and not (far < 0.75 and out <= 0.0)
	if up and out <= 0.0: visible = true; state = HERE; if not main.drains.open(): _cover_up()
	out = move_toward(out, 1.0 if up else 0.0, dt * (0.55 if up else 4.0)); if out <= 0.0 and visible: visible = false; state = AWAY; _uncover(false)
	collision_layer = (8 | 1) if out > 0.6 else 0; if not visible: return
	body.position.y = lerpf(-_tall - 0.10, -_tall * 0.52, smoothstep(0.0, 1.0, out)); _yaw = rotate_toward(_yaw, atan2(h.global_position.x - global_position.x, h.global_position.z - global_position.z) if far < 9.0 else _yaw + 0.4, dt * (1.6 if far < 9.0 else 0.25)); body.rotation.y = _yaw
	if _next <= 0.0 and out > 0.9 and far < 16.0: _next = randf_range(5.0, 9.0); say(d.idle[randi() % d.idle.size()], 3.2)


## Is that the sea? No. Is that?
func _on_the_way() -> void:
	if not is_instance_valid(pet): state = AWAY; add_to_group("usable"); return
	if Engine.get_physics_frames() % 15 != 0 or main.drains.inside: return
	var p := pet.at; var t := world.terrain.height_at(p.x, p.z); var sea := world.terrain.sea; if t > sea + 1.1 or t < sea - 0.7 or p.y > sea + 2.0 or Human.near(p).global_position.distance_to(p) > 14.0: return
	state = LOOKING; _see(p)


func _see(p: Vector3) -> void:
	var low := p; for i in 24: var a := i * TAU / 24.0; var q := p + Vector3(sin(a), 0, cos(a)) * 14.0; if world.terrain.height_at(q.x, q.z) < world.terrain.height_at(low.x, low.z): low = q
	pet.at = pet._ground(p); pet.still = true; pet.stare = Vector3(low.x, p.y + 0.4, low.z); pet.words = [""]; pet._word = 99.0
	for l: Array in [["Oh.", 2.6], ["It is bigger than the pipe.", 3.4], ["Whose is it?", 2.6]]: pet.say(l[0]); pet._said = l[1]; await get_tree().create_timer(l[1] + 0.3).timeout; if not is_instance_valid(pet): return
	Bus.toast.emit("Everybody's, you tell her.", ""); await get_tree().create_timer(3.0).timeout; pet.say("Mine as well?"); pet._said = 2.6; await get_tree().create_timer(2.8).timeout
	Fx.hearts(world, pet.at + Vector3.UP * 0.9); pet.still = false; pet.words = d.say; pet._word = 4.0; done = true; main._joined("olive"); Save.state.missions[ID] = { "done": true, "count": 1, "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID); await get_tree().create_timer(2.4).timeout; finished.emit(ID); queue_free()


func _process(dt: float) -> void:
	if not visible: return
	_said = maxf(_said - dt, 0.0); _say.modulate.a = minf(_said * 3.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _say.position = Vector3(0, 0.78, 0); var h := Human.near(global_position); body.target = h.mouth() if h.global_position.distance_to(global_position) < 9.0 else global_position + Vector3(sin(_yaw) * 6.0, 7.0, cos(_yaw) * 6.0); body.animate(dt)
