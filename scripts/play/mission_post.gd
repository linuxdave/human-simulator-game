class_name MissionPost extends Node3D
## The Morning Post: five parcels for five people, and all of them on your head. They wobble, and whoever is thrown over loses the lot.
## It can be done again and again, for other people each time, and remembers the best time.

signal finished(id: String)
const SIZE := 0.52				# against the parcels that lie about to be opened
const EACH := 0.30				# how high one of them is
const HAND_OVER := 2.5
var id := "morning_post"
var main: Main
var world: World
var at := Vector3.ZERO			# the pile
var who: Human					# whose head they are on
var people: Array[Person] = []	# who is still waiting, the next one first
var running := false
var time := 0.0
var best := 0.0
var next := 0
var stack: Array[Node3D] = []	# on the head, from below
var loose: Array[Prop] = []		# all over the road
var _sway := PackedVector3Array()
var _sway_v := PackedVector3Array()
var _last := Vector3.ZERO
var _pile: Pile
var _sign: Label3D
var _beam: MeshInstance3D
var _arrow: MeshInstance3D
var _t := 0.0
var _r := RandomNumberGenerator.new()


## Five parcels on the pavement.
class Pile extends StaticBody3D:
	var post: MissionPost
	func can_use(h: Human) -> bool: return visible and h.state in [Human.WALK, Human.DRIVE] and h.global_position.distance_to(global_position) < 2.2
	func use_text() -> String: return "Take the post"
	func use(h: Human) -> void: post.start(h)
	func lick_point(_f: Vector3) -> Vector3: return global_position + Vector3.UP * 0.4
	func lick_weight() -> float: return 0.35
	func licked(h: Human) -> bool:
		if visible: post.start(h)
		return false


func setup(m: Main) -> void:
	main = m; world = m.world; _r.randomize(); best = Save.state.missions.get(id, {}).get("best", 0.0); var p: Array = Data.missions[id].pile; at = main._floor(p[0], p[1])
	_pile = Pile.new(); _pile.post = self; _pile.collision_layer = 1 | 8; _pile.collision_mask = 0; var s := BoxShape3D.new(); s.size = Vector3(1.15, 0.6, 0.45); var c := CollisionShape3D.new(); c.shape = s; c.position.y = 0.3; _pile.add_child(c); add_child(_pile); _pile.global_position = at; _pile.rotation.y = deg_to_rad(p[2]); _pile.add_to_group("usable")
	for q: Array in [[-0.42, 0.0, 0.1], [0.0, 0.0, -0.2], [0.42, 0.0, 0.15], [-0.20, EACH, 0.3], [0.23, EACH, -0.1]]: var g := parcel(); _pile.add_child(g); g.position = Vector3(q[0], q[1], 0.0); g.rotation.y = q[2]
	_sign = Label3D.new(); _sign.font = load("res://assets/ui/fredoka.woff2"); _sign.font_size = 64; _sign.outline_size = 20; _sign.pixel_size = 0.0052; _sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; _sign.outline_modulate = Color(0.05, 0.08, 0.15); _sign.position = at + Vector3.UP * 1.55; _sign.visibility_range_end = 26.0; add_child(_sign)
	var y := StandardMaterial3D.new(); y.albedo_color = Color(1.0, 0.72, 0.10); y.emission_enabled = true; y.emission = Color(1.0, 0.60, 0.05); y.emission_energy_multiplier = 0.9; y.roughness = 0.4; var k := CylinderMesh.new(); k.top_radius = 0.26; k.bottom_radius = 0.0; k.height = 0.46; k.radial_segments = 24; k.material = y; _arrow = MeshInstance3D.new(); _arrow.mesh = k; _arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_arrow)
	var b := CylinderMesh.new(); b.top_radius = 0.7; b.bottom_radius = 0.7; b.height = 30.0; b.cap_top = false; b.cap_bottom = false; var light := ShaderMaterial.new(); light.shader = preload("res://shaders/beam.gdshader"); b.material = light; _beam = MeshInstance3D.new(); _beam.mesh = b; _beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _beam.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(_beam); _show()


static func parcel() -> Node3D:
	var n := Node3D.new(); for q: Array in [["parcel", 0.0], ["parcel_lid", 0.54]]: var g := MeshInstance3D.new(); g.mesh = Packs.mesh("level", q[0]); g.scale = Vector3.ONE * SIZE; g.position.y = float(q[1]) * SIZE; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; n.add_child(g)
	return n


func _show() -> void:
	_pile.visible = not running; _pile.collision_layer = 0 if running else 1 | 8; _sign.visible = not running; _arrow.visible = running; _beam.visible = running; _sign.text = String(Data.missions[id].name) + ("\nbest %.1f s" % best if best > 0.0 else "")


## The next person, how many are done, and how long it has taken: for the corner of the screen.
func line() -> String: return "%s\n%d of %d      %.1f s%s" % ["Pick them up!" if stack.is_empty() and not loose.is_empty() else "For %s" % people[0].title if not people.is_empty() else "", next, Data.missions[id].count, time, "\nBest %.1f s" % best if best > 0.0 else ""]


func start(h: Human) -> void:
	if running: return
	people = _round(int(Data.missions[id].count)); if people.is_empty(): Bus.toast.emit("Nobody is up. The post can wait.", ""); return
	who = h; running = true; time = 0.0; next = 0; _last = h.velocity
	for i in people.size(): var g := parcel(); world.add_child(g); g.global_position = at + Vector3.UP * EACH * i; _up(g)
	_show(); Bus.toast.emit(Data.missions[id].name, "mission"); if not Save.state.missions.has(id): Bus.toast.emit(Data.missions[id].ask, "")
	Bus.mission_changed.emit(id)


## Five who are up and about in town, in an order that makes a walk of it.
func _round(many: int) -> Array[Person]:
	var all: Array[Person] = main.crowd.people.filter(func(p: Person) -> bool: return p.visible and p.calm() and p.state != Person.ASLEEP and p.global_position.x < 300.0 and p.global_position.z > -200.0 and p.global_position.distance_to(at) > 7.0 and p.global_position.distance_to(at) < 95.0)
	for i in range(all.size() - 1, 0, -1): var j := _r.randi_range(0, i); var x := all[i]; all[i] = all[j]; all[j] = x
	all = all.slice(0, many); var out: Array[Person] = []; var here := at
	while not all.is_empty():
		var near := all[0]; for p in all: if p.global_position.distance_to(here) < near.global_position.distance_to(here): near = p
		out.append(near); all.erase(near); here = near.global_position
	return out


# ---- on the head ---------------------------------------------------------------------------------------------------------
func _up(g: Node3D) -> void: stack.append(g); _sway.append(Vector3.ZERO); _sway_v.append(Vector3(_r.randf_range(-1, 1), 0, _r.randf_range(-1, 1)) * 0.6); g.set_meta("in", 0.0); g.set_meta("from", g.global_transform); g.set_meta("yaw", _r.randf_range(-0.35, 0.35))


func _top() -> Vector3: return who.rig.sk.global_transform * (who.rig.pose[who.rig.b.head] * Vector3(0, 0.355, -0.01))


func _process(dt: float) -> void:
	_t += dt; if not running: return
	var hat: Array = who.rig.worn.get("hat", []); for n: Node3D in hat: n.visible = stack.is_empty()
	if not people.is_empty(): var p := people[0].global_position; _arrow.global_position = p + Vector3.UP * (people[0].tall + 0.75 + 0.12 * sin(_t * 5.0)); _arrow.rotation.y = _t * 2.0; _beam.global_position = p + Vector3.UP * 16.0
	if stack.is_empty() or dt <= 0.0: _last = who.velocity; return
	var pull := ((who.velocity - _last) / dt).limit_length(45.0); _last = who.velocity; pull.y = 0.0; var base := _top(); var n := clampi(ceili(dt * 120.0), 1, 6); var h := dt / n
	for i in stack.size():
		for k in n: _sway_v[i] += (-_sway[i] * 95.0 - _sway_v[i] * 5.5 - pull * (0.16 + 0.07 * i)) * h; _sway[i] = (_sway[i] + _sway_v[i] * h).limit_length(0.11)
		base += _sway[i]; var lean := Basis(Quaternion(Vector3.UP, (Vector3.UP * EACH + _sway[i]).normalized())); var to := Transform3D(lean * Basis(Vector3.UP, who.heading + float(stack[i].get_meta("yaw"))), base); base += lean.y * EACH
		var f := minf(float(stack[i].get_meta("in")) + dt * 2.6, 1.0); stack[i].set_meta("in", f); if f < 1.0: var from: Transform3D = stack[i].get_meta("from"); var e := f * f * (3.0 - 2.0 * f); to = from.interpolate_with(to, e); to.origin.y += sin(f * PI) * 0.9
		stack[i].global_transform = to


func _physics_process(dt: float) -> void:
	if not running: return
	if not is_instance_valid(who) or not Human.all.has(who): stop("The post has walked back to its pile."); return
	if not who.playing(): return
	time += dt; if who.state in [Human.NAP, Human.HELM] or (main.drains and main.drains.inside): stop("The post has walked back to its pile."); return
	if who.state in [Human.FLOP, Human.SWIM]: _spill()
	for q: Prop in loose.duplicate():			# walk over them; after a while they come back by themselves
		if not is_instance_valid(q): loose.erase(q); continue
		var age: float = q.get_meta("age") + dt; q.set_meta("age", age); var far := q.global_position.distance_to(who.global_position + Vector3.UP * 0.6)
		if (who.state in [Human.WALK, Human.DRIVE, Human.MOUNT, Human.BEHIND] and ((age > 0.9 and far < 2.0) or age > 6.0)) or far > 60.0 or q.global_position.y < world.terrain.sea - 1.5: loose.erase(q); var g := parcel(); world.add_child(g); g.global_transform = Transform3D(q.global_basis.orthonormalized(), q.global_position); _up(g); q.queue_free()
	if people.is_empty(): return
	var p := people[0]; if not p.visible or p.state == Person.ASLEEP: var other := _round(8).filter(func(o: Person) -> bool: return not people.has(o)); if not other.is_empty(): people[0] = other[0]; Bus.mission_changed.emit(id); return
	var to := p.global_position - who.global_position; var flat := Vector2(to.x, to.z).length(); if flat < 13.0 and p.state == Person.STROLL: p._go(Person.PAUSE, 2.0)
	if flat < HAND_OVER and absf(to.y) < 2.5 and not stack.is_empty() and who.state in [Human.WALK, Human.DRIVE, Human.MOUNT, Human.BEHIND] and p.state not in [Person.FLY, Person.RISE]: _hand_over(p)


func _hand_over(p: Person) -> void:
	var g: Node3D = stack.pop_back(); _sway.resize(stack.size()); _sway_v.resize(stack.size()); people.pop_front(); next += 1; var a := g.global_transform; var t := create_tween(); var to := p.global_position + p.facing() * 0.35 + Vector3.UP * p.tall * 0.62
	t.tween_method(func(f: float) -> void: g.global_transform = Transform3D(a.basis.slerp(Basis(Vector3.UP, a.basis.get_euler().y + 2.0), f).orthonormalized(), a.origin.lerp(to, f) + Vector3.UP * sin(f * PI) * 0.7), 0.0, 1.0, 0.42)
	t.tween_property(g, "scale", Vector3.ONE * 0.05, 0.22).set_delay(0.7); t.tween_callback(g.queue_free); if p.calm() and p.state != Person.SIT: p._go(Person.WATCH, 3.5); p.play("happy", 0.25)
	p.say(p.pick("post"), 3.4); Fx.hearts(world, to + Vector3.UP * 0.5); Save.state.stats["post"] = int(Save.state.stats.get("post", 0)) + 1; if who.camera: who.camera.shake(0.12)
	if people.is_empty(): _all_done()
	else: Bus.mission_changed.emit(id)


func _all_done() -> void:
	var s: Dictionary = Save.state.missions.get(id, {}); var first: bool = not s.get("done", false); var record := best <= 0.0 or time < best; if record: best = time
	Save.state.missions[id] = { "done": true, "count": int(Data.missions[id].count), "best": snappedf(best, 0.01) }; Save.touch(); var took := time; var h := who; stop("")
	if first: finished.emit(id)
	else: Fx.confetti(world, h.global_position + Vector3.UP * 2.0); Bus.toast.emit("All five in %.1f seconds. %s" % [took, "A new best!" if record else "Your best is %.1f." % best], "mission")


## Over you go, and so does the post.
func _spill() -> void:
	if stack.is_empty(): return
	for i in stack.size():
		var g := stack[i]; var q := Prop.make("post", g.global_transform.orthonormalized()); world.props.add_child(q); q.set_meta("age", 0.0)
		var a := _r.randf() * TAU; q.linear_velocity = who.velocity * 0.7 + Vector3(cos(a), 0, sin(a)) * _r.randf_range(1.0, 2.8) + Vector3.UP * _r.randf_range(1.5, 4.0); q.angular_velocity = Vector3(_r.randf_range(-6, 6), _r.randf_range(-6, 6), _r.randf_range(-6, 6)); loose.append(q); g.queue_free()
	stack.clear(); _sway.clear(); _sway_v.clear(); Bus.toast.emit(["The post is all over the road.", "Fragile, it said.", "Express delivery."][_r.randi() % 3], ""); Bus.mission_changed.emit(id)


func stop(why := "") -> void:
	for g in stack: g.queue_free()
	for q in loose: if is_instance_valid(q): q.queue_free()
	if is_instance_valid(who): for n: Node3D in who.rig.worn.get("hat", []): n.visible = true
	stack.clear(); loose.clear(); _sway.clear(); _sway_v.clear(); people.clear(); running = false; next = 0; _show(); if why != "": Bus.toast.emit(why, "")
	Bus.mission_changed.emit(id)
