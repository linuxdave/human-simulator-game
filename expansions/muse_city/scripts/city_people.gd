class_name MuseCrowd extends Crowd
## The people of the city. There are never more than MOST of them, and they are where the players are: whoever has been left behind, out of sight, turns up again in another street.
## They keep to the clear part of the pavement (MuseStreet), wait at the kerb, cross where the stripes are, look into windows, chat, and sit down on benches and café chairs. The cars let them cross (MuseTraffic.hold).
const MOST := 46
const LATE := 26				# so many of them are still about at night
const CLOSE := 22.0				# nobody turns up nearer than this while somebody might be looking
const REACH := 78.0				# and nobody stays who is further away than this
const Y := MuseBlock.STREET
const IN := 1.72				# the two tracks on a pavement, so far from the house fronts: one for each way
const OUT := 2.28
const NOT := { "3,3": [MuseCityPlan.SOUTH, MuseCityPlan.EAST] }		# where the bridge arrives the pavement is too narrow
## who lends the figure, name, walk, waist in the picture, how far the colours are turned (shirt, legs), how light (legs), hair, height
const CAST := [
	["amara", "Ida", "walk_happy", 0.207, 2.3, 0.0, "4a5a78", "5a3a28", 0.98], ["kofi", "Bruno", "walk_bouncy", 0.207, 3.4, 0.0, "ffffff", "ffffff", 0.97], ["mei", "Suki", "walk_slow", 0.0, 1.4, 0.0, "ffffff", "ffffff", 1.02], ["ingrid", "Lena", "walk_brisk", 0.207, 4.4, 0.0, "8a8478", "c8641e", 1.0], ["haruki", "Theo", "walk", 0.0, 0.7, 0.0, "ffffff", "9a7a50", 1.02], ["greta", "Mabel", "walk_slow", 0.207, 3.0, 0.0, "4a4a52", "a8683c", 0.96],
	["pavel", "Viktor", "walk", 0.0, 0.0, 0.0, "ffffff", "ffffff", 1.03], ["omar", "Desmond", "walk_brisk", 0.28, 2.5, 0.0, "ffffff", "ffffff", 0.99], ["yuki", "Paloma", "walk_happy", 0.207, 2.0, 0.0, "6a4a3a", "7a4028", 1.03], ["nadia", "Carmen", "walk_brisk", 0.207, 3.7, 0.0, "ffffff", "b08a4a", 1.0], ["luca", "Axel", "walk_bouncy", 0.207, 2.7, 0.0, "39424e", "d8b060", 0.98], ["henrik", "Jonas", "walk", 0.0, 5.0, 0.0, "ffffff", "8a5a34", 0.95],
	["claudette", "Wanda", "walk_slow", 0.0, 2.2, 0.0, "ffffff", "e0d8c8", 1.0], ["samir", "Hugo", "walk", 0.0, 0.0, 0.0, "ffffff", "9a9a9a", 0.98], ["anjali", "Priya", "walk_happy", 0.207, 2.9, 0.0, "3a5a6a", "ffffff", 0.99], ["winston", "Otis", "walk_slow", 0.0, 3.9, 0.0, "ffffff", "ffffff", 0.98], ["farida", "Noor", "walk", 0.0, 3.3, 0.0, "ffffff", "ffffff", 1.0], ["rosa", "Dot", "walk_brisk", 0.0, 1.2, 0.0, "ffffff", "e8d8b0", 0.97],
	["tomas", "Felix", "walk", 0.207, 2.6, 0.0, "6a5c48", "6a4a34", 1.0], ["beatriz", "Lucia", "walk_brisk", 0.0, 4.0, 0.0, "ffffff", "5a4636", 1.02], ["emile", "Marlon", "walk_bouncy", 0.0, 3.6, 0.0, "ffffff", "4a3a2e", 1.02], ["bernard", "Edgar", "walk_slow", 0.0, 1.5, 0.0, "ffffff", "b8a890", 0.97], ["philippa", "Agnes", "walk_slow", 0.207, 4.6, 0.0, "ffffff", "d8c8b8", 0.97], ["colin", "Rufus", "walk", 0.0, 1.0, 0.0, "ffffff", "b86a30", 0.98],
	["marge", "Bea", "walk_happy", 0.207, 5.2, 0.0, "ffffff", "d8b088", 0.98], ["norbert", "Milo", "walk_brisk", 0.0, 4.9, 0.0, "ffffff", "7a5a40", 0.99], ["barnaby", "Gus", "walk_bouncy", 0.0, 2.0, 0.0, "ffffff", "6a4a30", 1.01], ["lucien", "Armand", "walk", 0.0, 0.0, 0.0, "ffffff", "c8a888", 0.95],
	["amara", "Zadie", "walk", 0.207, 4.1, 0.0, "6a5a4a", "2e2420", 1.0], ["kofi", "Cyrus", "walk_brisk", 0.207, 1.2, 0.0, "ffffff", "ffffff", 1.01], ["mei", "Hana", "walk_brisk", 0.0, 3.9, 0.0, "ffffff", "6a4a3a", 0.99], ["ingrid", "Freya", "walk", 0.207, 1.9, 0.0, "4a5a78", "e0c080", 1.02], ["haruki", "Kenji", "walk_bouncy", 0.0, 3.1, 0.0, "ffffff", "ffffff", 0.98], ["pavel", "Boris", "walk_slow", 0.0, 2.4, 0.0, "ffffff", "b0b0b0", 0.99],
	["omar", "Samson", "walk", 0.28, 4.4, 0.0, "ffffff", "8a7a6a", 1.02], ["yuki", "Mika", "walk_bouncy", 0.207, 4.7, 0.0, "39424e", "c05a7a", 0.98], ["nadia", "Vera", "walk_slow", 0.207, 1.1, 0.0, "ffffff", "8a8a90", 0.98], ["luca", "Nico", "walk", 0.207, 5.1, 0.0, "6a5c48", "5a3a28", 1.02], ["samir", "Elias", "walk_brisk", 0.0, 3.2, 0.0, "ffffff", "3a2a20", 1.0], ["anjali", "Leela", "walk", 0.207, 0.9, 0.0, "4a4a52", "ffffff", 1.02],
	["winston", "Clyde", "walk", 0.0, 1.8, 0.0, "ffffff", "ffffff", 1.01], ["tomas", "Oskar", "walk_bouncy", 0.207, 0.8, 0.0, "4a5a78", "c89a5a", 0.97], ["beatriz", "Ines", "walk_happy", 0.0, 1.6, 0.0, "ffffff", "2e2420", 0.99], ["emile", "Jules", "walk_slow", 0.0, 5.3, 0.0, "ffffff", "9a7a5a", 0.99], ["colin", "Fergus", "walk_brisk", 0.0, 3.4, 0.0, "ffffff", "e0d0b0", 1.01], ["marge", "Rita", "walk_slow", 0.207, 2.0, 0.0, "ffffff", "a84a30", 1.01]]
const TALK := {
	"hello": ["Hello! You are new. I would have noticed.", "Morning! Are you going up or down?", "Good day. I am nearly on time.", "Oh! I thought you were a bus.", "Nice arms. Do they help with the shopping?", "Please do not lick me. This coat is clean.", "Everybody here is in a hurry. I am only pretending."],
	"hints": ["The cars stop for you at the stripes. Every time. I tried it all morning.", "Any car that stands still will take you along. They are very polite, for cars.", "The lifts go right up to the roofs. Hold on to your hat.", "There is a golden star in the fountain. And there are more on the roofs.", "Press the button beside the lift and it comes to you. I press it just to feel important.", "The boards by the plaza have jobs. They pay in hats.", "Somebody delivers letters by helicopter here. The stamps are enormous.",
		"The old town is just over the bridge. They have a goat.", "I have lived here all my life. I have never been on my own roof.", "My cousin drives for Moon Cheese. It is ordinary cheese. Do not tell anybody.", "If you fall off the quay, swim to a red and white ring. There are steps.", "There is a park with a pond. The ducks are on holiday.", "There is a bandstand in the other park. Nobody has brought a band yet.", "I counted the windows once. I got to nine thousand and then somebody waved.", "You can walk along this street and never pass the same shop twice. I passed the same shop twice."],
	"night": ["The whole city is lit up. Somebody must have a very long switch.", "I count the windows that are still awake. That one is mine.", "Late, isn't it? The kiosk never sleeps.", "At night one can hear the lifts hum.", "From the roofs you can see all the way to the old town. It looks like a cake."] }
static var _coats := {}
var main: Main
var traffic: MuseTraffic
var gen: MuseCityGenerator
var on := false
var places := {}				# Vector3i(block x, block z, side): the seats there. Side 4: what is on a square, away from its pavements
var _shape := PhysicsShapeQueryParameters3D.new()
var _wide := PhysicsShapeQueryParameters3D.new()
var _views := PackedVector3Array()		# where the cameras are, and where they look


static func forget() -> void: _coats.clear()


func setup_city(m: Main, g: MuseCityGenerator, t: MuseTraffic) -> void:
	main = m; gen = g; traffic = t; world = m.world; human = m.human; var data := Data.read("people"); lines = data.lines.duplicate(); for k: String in TALK: lines[k] = TALK[k]
	animals = data.animals; eyes = Marker3D.new(); add_child(eyes); var size: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/people.json"))
	_seats(); var cap := CapsuleShape3D.new(); cap.radius = 0.26; cap.height = 1.5; _shape.shape = cap; _shape.collision_mask = 1 | 4; _wide.shape = BoxShape3D.new(); _wide.collision_mask = 1 | 4
	for i in MOST:
		var c: Array = CAST[i % CAST.size()]; var p := MuseCitizen.new(); add_child(p); var d := { "who": c[0], "name": c[1], "walk": c[2], "do": MuseCitizen.OFTEN, "k": c[8] }; if c[0] in ["mei", "claudette", "farida", "beatriz"]: d.skirt = true
		p.city = self; p.setup(self, d, size[c[0]]); p.name = "City" + String(c[1]); p._r.seed = 77 + i * 13; _dress(p, c, i); people.append(p); p.vanish(); p.process_mode = Node.PROCESS_MODE_DISABLED


## In clothes of their own.
func _dress(p: MuseCitizen, c: Array, i: int) -> void:
	for m: MeshInstance3D in p._model.find_children("*", "MeshInstance3D", true, false):
		for q in m.mesh.get_surface_count():
			var was := m.mesh.surface_get_material(q) as BaseMaterial3D; if was == null: continue
			if was.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or was.albedo_texture == null or was.resource_name == "hair":
				var h := was.duplicate() as BaseMaterial3D; h.albedo_color = Color(String(c[7])); HumanRig.near(h, 1.2, 2.6); m.set_surface_override_material(q, h); continue
			var key := [c[0], i]; if not _coats.has(key):
				var s := ShaderMaterial.new(); s.shader = preload("res://shaders/city_person.gdshader"); s.set_shader_parameter("colour", was.albedo_texture); s.set_shader_parameter("surface", was.roughness_texture); s.set_shader_parameter("bumps", was.normal_texture); s.set_shader_parameter("middle", Vector3(MuseCityConfig.CENTER.x, Y, MuseCityConfig.CENTER.z)); s.set_shader_parameter("waist", c[3]); s.set_shader_parameter("shirt", Vector4(1, 1, 1, c[4])); var l := Color(String(c[6])).srgb_to_linear(); var plain := String(c[6]) == "ffffff"; s.set_shader_parameter("legs", Vector4(1, 1, 1, c[5]) if plain else Vector4(l.r * 2.2, l.g * 2.2, l.b * 2.2, c[5])); s.set_shader_parameter("shoes", [Vector3(1, 1, 1), Vector3(0.45, 0.42, 0.42), Vector3(0.9, 0.7, 0.55)][i % 3]); _coats[key] = s
			m.set_surface_override_material(q, _coats[key])


# ---- who is where --------------------------------------------------------------------------------------------------------
func _process(_dt: float) -> void:
	_tick += 1; var c := get_viewport().get_camera_3d(); eye = c.global_position if c else human.global_position
	if _tick % 20 == 1:
		var there := Human.all.any(func(h: Human) -> bool: return MuseCityAdapter.outside(h.global_position) < 60.0)
		if there != on:
			on = there
			for p: MuseCitizen in people: p.vanish(); p.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
			if on: for p: MuseCitizen in people: if p.lost: move_on(p, true)
	if not on: return
	_views.clear(); for h in Human.all: var e: Camera3D = h.camera.cam if h.camera else null; if e: _views.append(e.global_position); _views.append(-e.global_basis.z)
	for h in Human.all: face(h).global_position = h.global_position + Vector3.UP * 1.62
	for k in 2:
		var p: MuseCitizen = people[(_tick * 2 + k) % people.size()]; var a := []; var met: MuseCitizen = null
		if not p.lost and p.state == Person.STROLL:
			for o: MuseCitizen in people:
				if o == p or o.lost or o.state != Person.STROLL or o.global_position.distance_squared_to(p.global_position) > 9.0: continue
				var alike := o.facing().dot(p.facing()); if alike > 0.2: a.append(o)		# whoever goes the same way, but slower: past them on the right
				elif alike < -0.8 and (o.global_position - p.global_position).dot(p.facing()) > 1.1: met = o		# those who come the other way have a track of their own
		_near[p] = a; if met: _meet(p, met)
	if _tick % 2 == 0: var q: MuseCitizen = people[(_tick / 2) % people.size()]; if q.lost or (q.calm() and (gap(q.global_position) > REACH or _wanted(q)) and not seen(q.global_position)): move_on(q)


## Two who come towards one another on the same pavement: now and then they step aside, close to the houses where they are in nobody's way, and have a word.
func _meet(p: MuseCitizen, o: MuseCitizen) -> void:
	if p._met == o or o._met == p: return
	p._met = o; o._met = p; if p.with or o.with or p._over >= 0 or o._over >= 0 or p._r.randf() > 0.35: return
	var w := whereabouts((p.global_position + o.global_position) * 0.5); if w.is_empty() or not clear(w[0], w[1], w[2], 1.12, Vector2(0.80, 0.30)): return
	var mid := spot(w[0], w[1], w[2], 1.10); if people.any(func(q: MuseCitizen) -> bool: return q != p and q != o and not q.lost and q.global_position.distance_squared_to(mid) < 2.6): return
	var on := MuseCityPlan.turned(w[1]) * Vector3.RIGHT; var secs := p._r.randf_range(14.0, 45.0)
	for q: MuseCitizen in [p, o]:
		var goes := 1 if on.dot(q.facing()) > 0.0 else -1; q.stop_for(o if q == p else p, spot(w[0], w[1], w[2] - goes * 0.30, 1.10), q == p, secs + (0.0 if q == p else 1.5)); q.block = w[0]; q.side = w[1]; q.way_ = goes


## Which pavement is that, and how far along it: [block, side, x]. Nothing on the roads and near the corners.
func whereabouts(at: Vector3) -> Array:
	var c := MuseCityConfig.CENTER; var b := Vector2i(floori((at.x - c.x) / 60.0), floori((at.z - c.z) / 50.0)); if off_the_map(b): return []
	for s in 4: var q := MuseCityPlan.stand(s, 0.0).affine_inverse() * (at - middle_of(b)); if q.z > 1.0 and q.z < 2.9 and absf(q.x) < half(s) - 2.0: return [b, s, q.x]
	return []


## The two of them are far apart, and round the other one are many fewer.
func _wanted(q: MuseCitizen) -> bool:
	if Human.all.size() < 2 or gap(q.global_position) < CLOSE: return false
	var n := [0, 0]; for i in 2: if MuseCityAdapter.outside(Human.all[i].global_position) > 60.0: return false
	if Human.all[0].global_position.distance_to(Human.all[1].global_position) < REACH: return false
	for o: MuseCitizen in people: if not o.lost: n[0 if o.global_position.distance_squared_to(Human.all[0].global_position) < o.global_position.distance_squared_to(Human.all[1].global_position) else 1] += 1
	var mine := 0 if q.global_position.distance_squared_to(Human.all[0].global_position) < q.global_position.distance_squared_to(Human.all[1].global_position) else 1; return n[mine] - n[1 - mine] > 3


func at_something(h: Human) -> bool:
	for a: Array in [gen.elevators, main.muse_city.boards, main.muse_city.helis]: for n in a: if n.can_use(h): return true
	return false


## In front of one of the cameras, or nearly.
func in_view(p: Vector3) -> bool:
	for i in range(0, _views.size(), 2): var to := p - _views[i]; if to.dot(_views[i + 1]) > to.length() * 0.45 - 1.0: return true
	return false


## Could one of the players see somebody turn up there?
func seen(p: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	for h in Human.all:
		var e: Camera3D = h.camera.cam if h.camera else null; if e == null: continue
		var d := e.global_position.distance_to(p); if d > 150.0 or not (e.is_position_in_frustum(p + Vector3.UP * 0.2) or e.is_position_in_frustum(p + Vector3.UP * 1.7)): continue
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(e.global_position, p + Vector3.UP * 1.5, 1)).is_empty(): return true
	return false


## To another street near the player with the fewest people round them. first: the players have only just arrived, and find the city awake.
func move_on(p: MuseCitizen, first := false) -> void:
	p.vanish(); if world.mood and world.mood.night and people.find(p) >= LATE: return
	var to: Human = null; var few := 1000
	for h in Human.all:
		if MuseCityAdapter.outside(h.global_position) > 60.0: continue
		var n := people.filter(func(o: MuseCitizen) -> bool: return not o.lost and o.global_position.distance_to(h.global_position) < REACH).size(); if n < few: few = n; to = h
	if to == null: return
	var c := MuseCityConfig.CENTER; var here := MuseCityAdapter._block_at(to.global_position); var ok := func(at: Vector3) -> bool: return _fits(at, first)
	if p._r.randf() < 0.45:			# somebody has to dance at the fountain
		for x in [0, -1, 1]:
			for z in [0, -1, 1]:
				for s: Dictionary in places.get(Vector3i(here.x + x, here.y + z, 4), []):
					if s.by != null or not (s.has("do") or p._r.randf() < 0.3) or not ok.call(s.at): continue
					p.block = here + Vector2i(x, z); p.side = 0; p.turn_up(s.at, s.yaw)
					if s.has("do"): p.global_position = floor_at(s.at); p.take(s); p._go(Person.BUSY, 0.0)
					else: p.sit(s, true)
					return
	var best := []; var far := INF
	for n in 9:
		var b := Vector2i(clampi(here.x + p._r.randi_range(-1, 1), MuseCityPlan.LOW, 3), clampi(here.y + p._r.randi_range(-1, 1), MuseCityPlan.LOW, 3)); var side := p._r.randi_range(0, 3); if closed(b, side): continue
		var long := half(side); var x := p._r.randf_range(-long + 2.0, long - 2.0); var at := spot(b, side, x, IN if n % 2 else OUT); var off := absf(at.distance_to(to.global_position) - (16.0 if first else 34.0) - p._r.randf() * 20.0)
		if off < far and ok.call(at): far = off; best = [b, side, x, at, 1 if n % 2 else -1]
	if best.is_empty(): return
	if p._r.randf() < 0.7: var nearer := signf((MuseCityPlan.turned(best[1]) * Vector3.RIGHT).dot(to.global_position - best[3])); if nearer != 0.0 and int(nearer) != best[4]: best[4] = int(nearer); best[3] = spot(best[0], best[1], best[2], IN if nearer > 0.0 else OUT)		# mostly they come towards the players
	p.block = best[0]; p.side = best[1]; p.way_ = best[4]; var on_ := MuseCityPlan.turned(p.side) * Vector3(p.way_, 0, 0); p.turn_up(best[3], atan2(on_.x, on_.z)); var what := p._r.randf()
	if what < 0.34: var s := seat(p); if not s.is_empty() and ok.call(s.at): p.sit(s, true)
	elif what < 0.52:
		var a := spot(p.block, p.side, best[2] - 0.46, 1.10); var b := spot(p.block, p.side, best[2] + 0.46, 1.10); var two := [] if not clear(p.block, p.side, best[2], 1.12, Vector2(0.80, 0.30)) else people.filter(func(o: MuseCitizen) -> bool: return o != p and o.lost and not (world.mood and world.mood.night and people.find(o) >= LATE))
		if two.is_empty() or not ok.call(b): return
		var o: MuseCitizen = two[p._r.randi() % two.size()]; o.block = p.block; o.side = p.side; o.way_ = -p.way_; p.turn_up(a, 0.0); o.turn_up(b, 0.0); var secs := p._r.randf_range(25.0, 80.0); p.chat(o, true, secs); o.chat(p, false, secs + 2.0)
	elif what < 0.68: if clear(p.block, p.side, best[2], 1.32, Vector2(0.62, 0.52)): p.global_position = spot(p.block, p.side, best[2], 1.05); p.window()


func _fits(at: Vector3, first: bool) -> bool:
	for h in Human.all: var d := h.global_position.distance_to(at); if d < (6.0 if first else CLOSE): return false
	if not first and seen(at): return false
	return not people.any(func(o: MuseCitizen) -> bool: return not o.lost and o.global_position.distance_squared_to(at) < 1.0)


## Is there room for somebody to stand?
func room(at: Vector3) -> bool: _shape.transform = Transform3D(Basis(), at + Vector3.UP * 0.95); return get_world_3d().direct_space_state.intersect_shape(_shape, 1).is_empty()


## And is nothing in the way on so many metres of pavement, half along and half across?
func clear(b: Vector2i, side: int, x: float, out: float, reach: Vector2) -> bool:
	_wide.shape.size = Vector3(reach.x * 2.0, 1.5, reach.y * 2.0); _wide.transform = Transform3D(MuseCityPlan.turned(side), spot(b, side, x, out) + Vector3.UP * 0.95); return get_world_3d().direct_space_state.intersect_shape(_wide, 1).is_empty()


# ---- seats and posts -----------------------------------------------------------------------------------------------------
func _seats() -> void:
	for b in gen.get_children():
		if b is MuseBlock: for s: Array in b.plan.seats: _place(Vector3i(b.plan.gx, b.plan.gz, s[0]), b.position, s[1], s[2], s[3], false)
	for m in gen.get_children():
		if not m is MuseSquare: continue
		var c := MuseCityConfig.CENTER; var key := Vector3i(floori((m.position.x - c.x) / 60.0), floori((m.position.z - c.z) / 50.0), 4)
		for s: Array in m.seats: _place(key, m.position, s[0], s[1], s[2], true)
		for s: Array in m.posts: var q := _place(key, m.position, s[0], s[1], s[0], true); q.do = s[2]; if s.size() > 3: q.own = s[3]


func _place(key: Vector3i, o: Vector3, at: Vector3, face_: Vector3, off: Vector3, stay: bool) -> Dictionary: var s := { "at": o + at, "yaw": atan2(face_.x, face_.z), "off": o + off, "by": null, "stay": stay }; (places.get_or_add(key, []) as Array).append(s); return s


## A seat on their side of the block that nobody has taken.
func seat(p: MuseCitizen) -> Dictionary:
	var free: Array = (places.get(Vector3i(p.block.x, p.block.y, p.side), []) as Array).filter(func(s: Dictionary) -> bool: return s.by == null); return free[p._r.randi() % free.size()] if not free.is_empty() else {}


# ---- the pavements -------------------------------------------------------------------------------------------------------
static func half(side: int) -> float: return MuseCityPlan.LINE.x if side in [MuseCityPlan.SOUTH, MuseCityPlan.NORTH] else MuseCityPlan.LINE.y
static func off_the_map(b: Vector2i) -> bool: return b.x < MuseCityPlan.LOW or b.y < MuseCityPlan.LOW or b.x > 3 or b.y > 3
static func closed(b: Vector2i, side: int) -> bool: return (NOT.get("%d,%d" % [b.x, b.y], []) as Array).has(side)
static func middle_of(b: Vector2i) -> Vector3: return Vector3(MuseCityConfig.CENTER.x + b.x * 60.0 + 30.0, Y, MuseCityConfig.CENTER.z + b.y * 50.0 + 25.0)
static func inwards(side: int) -> float: var o := MuseCityPlan.turned(side) * Vector3(0, 0, -1); return atan2(o.x, o.z)
## A place on the pavement: along the side from its middle, and so far in front of the houses.
static func spot(b: Vector2i, side: int, x: float, out: float) -> Vector3: return middle_of(b) + MuseCityPlan.stand(side, x) * Vector3(0, 0, out)


## A walk: to the end of this side, round corners or across a street, and to a place somewhere along the last side. cross says which steps lead over stripes.
const CORNERS := [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]		# south-east, north-east, north-west, south-west
func stroll(p: MuseCitizen) -> void:
	var out := IN if p.way_ > 0 else OUT; var b := p.block; var side := p.side; var way := p.way_; var cross := {}; var here := MuseCityPlan.stand(side, 0.0).affine_inverse() * (p.global_position - middle_of(b)); var path := PackedVector3Array([p.global_position]); if absf(here.z - out) > 0.1 and absf(here.x) < half(side) + 1.0: path.append(spot(b, side, clampf(here.x, -half(side), half(side)), out))
	for leg in p._r.randi_range(1, 3):
		var corner := side if way > 0 else posmod(side - 1, 4)		# every side ends at the corner of its own number when one keeps the houses on the left
		path.append(_node(b, corner, out)); var over := p._r.randf(); var c: Vector2 = CORNERS[corner]; var next := b; var arrive := corner
		if over < 0.55:
			var along_x := side in [MuseCityPlan.SOUTH, MuseCityPlan.NORTH]; if over < 0.16: along_x = not along_x		# mostly straight on
			next = b + (Vector2i(int(c.x), 0) if along_x else Vector2i(0, int(c.y))); arrive = CORNERS.find(Vector2(-c.x, c.y) if along_x else Vector2(c.x, -c.y))
			if off_the_map(next) or _shut(next, arrive): next = b; arrive = corner
			else:
				var from := _node(b, corner, 2.0); var to := _node(next, arrive, 2.0); var dir := (to - from).normalized(); var sway := dir.cross(Vector3.UP) * p._r.randf_range(-0.55, 0.55)
				path.append(from + dir * 1.45 + sway); path.append(to - dir * 1.45 + sway); cross[path.size() - 1] = MuseTraffic.crossing(Vector2((from.x + to.x) * 0.5, (from.z + to.z) * 0.5))
		# from here along one of the two sides that meet at this corner, not back the way they came
		var sides := [[arrive, -1], [posmod(arrive + 1, 4), 1]].filter(func(s: Array) -> bool: return not closed(next, s[0]) and not (next == b and s[0] == side))
		if sides.is_empty(): b = next; way = -way; break
		var s: Array = sides[p._r.randi() % sides.size()]; if sides.size() > 1 and gap(p.global_position) > 30.0 and p._r.randf() < 0.6: s = sides[0] if _leads(next, sides[0]) < _leads(next, sides[1]) else sides[1]
		b = next; side = s[0]; way = s[1]; out = IN if way > 0 else OUT; path.append(_node(b, arrive, out))
	p.block = b; p.side = side; p.way_ = way; p.cross = cross; var long := half(side); var x := p._r.randf_range(-long + 2.5, long - 2.5); var what := p._r.randf(); var s := seat(p) if what < 0.34 else {}; var w := spot(b, side, x, 1.05)
	if not s.is_empty(): path.append(spot(b, side, (MuseCityPlan.stand(side, 0.0).affine_inverse() * (s.off - middle_of(b))).x, out)); path.append(s.off); p.place = s; s.by = p; p._end = "seat"
	else:
		path.append(spot(b, side, x, out)); if what > 0.60 and clear(b, side, x, 1.32, Vector2(0.62, 0.52)): path.append(w); p._end = "window"
	p.path = path


## How far from the nearest player that side of the block ends, walked that way.
func _leads(b: Vector2i, s: Array) -> float: return gap(_node(b, s[0] if s[1] > 0 else posmod(s[0] - 1, 4), OUT))
static func _node(b: Vector2i, corner: int, out: float) -> Vector3: var c: Vector2 = CORNERS[corner]; return middle_of(b) + Vector3(c.x * (MuseCityPlan.LINE.x + out), 0, c.y * (MuseCityPlan.LINE.y + out))
static func _shut(b: Vector2i, corner: int) -> bool: return closed(b, corner) or closed(b, posmod(corner + 1, 4))


func anywhere(r: RandomNumberGenerator) -> Vector3: return spot(Vector2i(r.randi_range(MuseCityPlan.LOW, 3), r.randi_range(MuseCityPlan.LOW, 3)), r.randi_range(0, 3), 0.0, OUT)
func way(a: Vector3, b: Vector3) -> PackedVector3Array: return PackedVector3Array([a, b])
