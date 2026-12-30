class_name Crowd extends Node3D
## Everybody who lives in town, and the map of where they can walk.

var world: World
var human: Human
var gnome: Pet
var people: Array[Person] = []
var lines: Dictionary
var animals: Dictionary
var eyes2: Marker3D
var eyes: Marker3D					# where the Human's face is, for people to stare at
var eye := Vector3.ZERO				# the camera
var _map: RID
var _tris: Array[PackedVector3Array] = []
var _sum := PackedFloat32Array()
var _near := {}
var _tick := 0
var _bag: Array = []


func setup(w: World, h: Human, g: Pet) -> void:
	world = w; human = h; gnome = g; var data := Data.read("people"); lines = data.lines; animals = data.animals; eyes = Marker3D.new(); add_child(eyes)
	var nav: NavigationMesh = load("res://assets/people/walkways.res"); _map = get_world_3d().navigation_map; NavigationServer3D.map_set_cell_size(_map, nav.cell_size); NavigationServer3D.map_set_cell_height(_map, nav.cell_height); var r := NavigationRegion3D.new(); r.navigation_mesh = nav; add_child(r); var v := nav.get_vertices(); var total := 0.0
	for i in nav.get_polygon_count():
		var p := nav.get_polygon(i)
		for k in range(1, p.size() - 1): var t := PackedVector3Array([v[p[0]], v[p[k]], v[p[k + 1]]]); var a := (t[1] - t[0]).cross(t[2] - t[0]).length(); if a > 0.6: total += a; _tris.append(t); _sum.append(total)
	var size: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/people.json"))
	for d: Dictionary in data.people:
		if not w.districts.has(d.get("in", "old_town")): continue
		var p := Person.new(); add_child(p); p.setup(self, d, size[d.who]); p.begin(); people.append(p)


func anywhere(r: RandomNumberGenerator) -> Vector3:
	var x := r.randf() * _sum[-1]; var i := _sum.bsearch(x); var t := _tris[mini(i, _tris.size() - 1)]; var a := r.randf(); var b := r.randf(); if a + b > 1.0: a = 1.0 - a; b = 1.0 - b
	return t[0] + (t[1] - t[0]) * a + (t[2] - t[0]) * b


func way(a: Vector3, b: Vector3) -> PackedVector3Array:
	if a.x > 320.0 or a.z < -290.0: return PackedVector3Array([a, b])		# on the farm there is no map: they walk straight there
	var p := NavigationServer3D.map_get_path(_map, a, b, true) if NavigationServer3D.map_get_iteration_id(_map) > 0 else PackedVector3Array()
	return Winter.now.round_it(p) if is_instance_valid(Winter.now) else p
func floor_at(p: Vector3) -> Vector3: var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 1.6, p.z), Vector3(p.x, p.y - 2.0, p.z), 1)); return r.position if not r.is_empty() else Vector3(p.x, 0.2, p.z)


func chair_near(x: float, z: float) -> Prop:
	var best: Prop = null; var far := 1.2
	for c in world.props.get_children(): if c is Prop and c.kind.ends_with("chair"): var m := Vector2(c.global_position.x - x, c.global_position.z - z).length(); if m < far: far = m; best = c
	return best


func table_near(p: Vector3) -> Vector3:
	var best := p + Vector3.FORWARD; var far := 3.0
	for id: String in world.districts:
		for i: Dictionary in world.districts[id].data.items: if String(i.asset).begins_with("paris_table"): var q := Vector3(i.x[9], p.y, i.x[11]); if q.distance_to(p) < far: far = q.distance_to(p); best = q
	return best


## How far a spot is from whoever could see it.
func gap(p: Vector3) -> float:
	var d := p.distance_to(eye); for h in Human.all: if h.player > 0: d = minf(d, p.distance_to(h.global_position))
	return d


## Where somebody's face is, for people to stare at.
func face(h: Human) -> Marker3D:
	if h == null or h.player == 0: return eyes
	if eyes2 == null: eyes2 = Marker3D.new(); add_child(eyes2)
	return eyes2


## Whoever is within a few steps. Worked out a few times a second.
func near(p: Person) -> Array: return _near.get(p, [])


func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d(); eye = c.global_position if c else human.global_position; _tick += 1; for h in Human.all: face(h).global_position = h.global_position + Vector3.UP * 1.62
	if people.is_empty(): return
	if _far.size() == people.size(): if _tick % 3 == 0: _bedtime(people[(_tick / 3) % people.size()])
	if _far.size() == people.size(): return		# nobody there to bump into anybody
	var p := people[_tick % people.size()]; var a := []; for o in people: if o != p and o.global_position.distance_squared_to(p.global_position) < 9.0: a.append(o)
	_near[p] = a
	if _tick % 6 == 0: _flying_things()
	if _tick % 3 == 0: _bedtime(people[(_tick / 3) % people.size()])


## After dark most people go home, and in the morning they are back. It happens where nobody is looking. Whoever has a job to do stays up.
var _abed := {}
func _bedtime(p: Person) -> void:
	if world.mood == null or p.d.has("in") or p.d.who == "lucien": return		# the farm and the jungle need theirs, and the café never closes
	var h := world.mood.hour; var owl := hash(p.d.who) % 3; var up := not (h > 22.2 or h < 6.3) or owl == 0 or (owl == 1 and h > 22.2)
	if up != _abed.has(p): return
	var far := gap(p.global_position); var c := get_viewport().get_camera_3d(); if not (far > 48.0 or (far > 15.0 and c and not c.is_position_in_frustum(p.global_position + Vector3.UP))) or not p.calm(): return
	if up: _abed.erase(p)
	else: _abed[p] = true
	p.visible = up; p.collision_layer = 24 if up else 0; _wake(p)


## Two things switch somebody off: it is night, or nobody is anywhere near (Slumber says so).
var _far := {}
func away(far: bool, p: Person) -> void:
	if far: _far[p] = true
	else: _far.erase(p)
	_wake(p)
func _wake(p: Person) -> void: p.process_mode = Node.PROCESS_MODE_DISABLED if _abed.has(p) or _far.has(p) else Node.PROCESS_MODE_INHERIT


## A chair in the back at speed counts as an accident.
func _flying_things() -> void:
	for b in world.props.get_children():
		if not b is RigidBody3D or b.sleeping or b.freeze or b.linear_velocity.length_squared() < 30.0: continue
		for p in people: if p.state != Person.FLY and p.state != Person.RISE and p.global_position.distance_squared_to(b.global_position) < 1.0: p.bowl(b.linear_velocity * 0.8)


## Which animal comes next: one you have not seen yet, more often than not.
func next_animal(r: RandomNumberGenerator) -> String:
	var fresh := animals.keys().filter(func(k: String) -> bool: return not Save.state.get("animals", []).has(k)); var from: Array = fresh if not fresh.is_empty() and r.randf() < 0.8 else animals.keys(); return from[r.randi() % from.size()]


func found(clip: String, n: String, p: Person) -> void:
	if not Save.state.has("animals"): Save.state.animals = []
	var fresh: bool = not Save.state.animals.has(clip); if fresh: Save.state.animals.append(clip); Save.touch()
	Bus.animal.emit(clip, n, p, fresh)


## The hat comes along with the tongue, and lands on you.
func hat_away(p: Person) -> void:
	var m := MeshInstance3D.new(); m.mesh = Packs.mesh("hats", "trilby"); add_child(m); m.global_position = p.global_position + Vector3.UP * p.tall; var from := m.global_position; var t := m.create_tween()
	t.tween_method(func(k: float) -> void: m.global_position = from.lerp(human.global_position + Vector3.UP * 1.75, k) + Vector3.UP * sin(k * PI) * 0.6; m.rotation = Vector3(k * 6.0, k * 3.0, 0), 0.0, 1.0, 0.45); t.tween_callback(func() -> void: m.queue_free(); Bus.hat.emit(p, p.d.hat))
