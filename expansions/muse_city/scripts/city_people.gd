class_name MuseCrowd extends Crowd
## The people of the city. There are never more than MOST of them, and they are where the players are: whoever has been left behind, out of sight, turns up again in another street.
## They keep to the ways on the plan: a ring round every block, along the shore, round the squares and through the park, and links from one to another, most of them over stripes. They wait at the kerb, look into windows,
## chat, and sit down on benches and café chairs. The cars let them cross (MuseTraffic.hold). On a ring, s counts the metres along it with the houses on the left; what lies on the right of it counts more than nothing.
const MOST := 46
const LATE := 26				# so many of them are still about at night
const CLOSE := 22.0				# nobody turns up nearer than this while somebody might be looking
const REACH := 78.0				# and nobody stays who is further away than this
const Y := MuseBlock.STREET
const TRACK := 0.28				# there are two tracks on a way, one for each direction, so far from its middle
const FRONT := 2.0				# from the middle of a way round a block to the fronts of the houses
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
var places := {}				# way -> the seats there
var stays: Array[Dictionary] = []	# and those on a square, away from the ways: whoever sits there has always sat there
var _shape := PhysicsShapeQueryParameters3D.new()
var _wide := PhysicsShapeQueryParameters3D.new()
var _strip := PhysicsShapeQueryParameters3D.new()
var _views := PackedVector3Array()		# where the cameras are, and where they look


static func forget() -> void: _coats.clear(); ways.clear(); _near_ways.clear()


# ---- the ways ------------------------------------------------------------------------------------------------------------
class Way extends RefCounted:
	var kind := ""				# block, shore, park, square
	var p := PackedVector3Array()		# points on it, evenly
	var n := PackedVector3Array()		# to the right of it there
	var slim := PackedFloat32Array()	# 1: two can pass one another there; 0: only one at a time fits through
	var step := 2.0
	var long := 0.0
	var turns := PackedInt32Array()	# those that are needed to walk along it
	var links: Array = []			# where one can leave it: metres along, which other way, where on that, over which crossing
	func _init(line: PackedVector3Array, k: String) -> void:
		kind = k; p = line; var c := p.size(); long = 0.0; for i in c: long += p[i].distance_to(p[(i + 1) % c])
		slim.resize(c); slim.fill(1.0); step = long / c; for i in c: var t := p[(i + 1) % c] - p[posmod(i - 1, c)]; n.append(Vector3(-t.z, 0, t.x).normalized())
		find_turns()
	func find_turns() -> void:
		var from := 0; turns.clear(); turns.append(0)
		for i in range(2, p.size()):
			var d := (p[i] - p[from]).normalized(); for j in range(from + 1, i): if absf((p[j] - p[from]).dot(Vector3(-d.z, 0, d.x))) > 0.05: turns.append(i - 1); from = i - 1; break
	func at(s: float, off := 0.0) -> Vector3:
		s = fposmod(s, long) / step; var i := int(s) % p.size(); var j := (i + 1) % p.size(); var u := s - floorf(s); if absf(off) <= TRACK: off *= lerpf(slim[i], slim[j], u)
		return p[i].lerp(p[j], u) + n[i].lerp(n[j], u).normalized() * off
	func along(s: float) -> Vector3: var r := right(s); return Vector3(r.z, 0, -r.x)
	func right(s: float) -> Vector3: s = fposmod(s, long) / step; var i := int(s) % p.size(); return n[i].lerp(n[(i + 1) % p.size()], s - floorf(s)).normalized()
	## The bends between two places, in the order one comes to them.
	func bends(s: float, dist: float, way: int, off: float) -> PackedVector3Array:
		var out := PackedVector3Array(); var c := turns.size(); var i0 := turns.bsearch(ceili(fposmod(s, long) / step)) if way > 0 else turns.bsearch(floori(fposmod(s, long) / step), false) - 1
		for k in c:
			var i := turns[posmod(i0 + k * way, c)]; var d := fposmod((i * step - s) * way, long); if d > dist - 0.6: break
			if d > 0.6: out.append(p[i] + n[i] * off * slim[i])
		return out


static var ways: Array[Way] = []
static var _near_ways := {}			# 12 m of city -> points on ways: way * 4096 + point
static func lay_ways() -> void:
	if ways.size(): return
	var plan := MuseCityPlan.read(); var ring := -1
	for w: Dictionary in plan.walks:
		if w.kind == "park": ring = ways.size()
		_lay(MuseCityPlan.line(w.line, Y), w.kind)
	var gates := _park(ring)
	for l: Array in plan.links:
		var a := int(l[0]); var i := float(l[1]); var b := int(l[2]); var j := float(l[3])
		if ring in [a, b]:		# over the street to the nearest gate, if there is one
			var o := ways[b if a == ring else a].at((j if a == ring else i) * ways[b if a == ring else a].step); var z: Dictionary = plan.zebras[int(l[4])]; var end := MuseCityPlan.world(z.at, Y); var over := Vector3(sin(float(z.yaw)), 0, cos(float(z.yaw))) * float(z.half); end += over if over.dot(o - end) < 0.0 else -over
			var gate := []; var far := 18.0; for g: Array in gates: var d := (g[2] as Vector3).distance_to(end); if d < far: far = d; gate = g
			if gate.is_empty(): continue
			if a == ring: a = gate[0]; i = gate[1]
			else: b = gate[0]; j = gate[1]
		_join(a, i, b, j, int(l[4]))
	for w in ways: w.links.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
static func _lay(line: PackedVector3Array, kind: String, instead := -1) -> int:
	var i := ways.size() if instead < 0 else instead; var way := Way.new(line, kind)
	if instead < 0: ways.append(way)
	else:
		ways[i] = way; for c: Vector2i in _near_ways: _near_ways[c] = PackedInt32Array(Array(_near_ways[c]).filter(func(q: int) -> bool: return q / 4096 != i))
	for j in way.p.size():
		var c := _cell(way.p[j]); if not _near_ways.has(c): _near_ways[c] = PackedInt32Array()
		_near_ways[c].append(i * 4096 + j)
	return i
## Two ways meet: point i of the one, point j of the other, over that crossing or none.
static func _join(a: int, i: float, b: int, j: float, zebra: int) -> void: ways[a].links.append([i * ways[a].step, b, j * ways[b].step, zebra]); ways[b].links.append([j * ways[b].step, a, i * ways[a].step, zebra])
## In the park they keep to its paths, up hill and down: its great loop lies where the survey has drawn a ring, and all the others are ways too. One with two ends is a slim ring, there and back.
## They join wherever they touch. Gives back the ends at its gates: which way, which point of it, and where that is.
static func _park(ring: int) -> Array:
	var gates := []; var mine := {}
	for w: Dictionary in DressPark.plan().ways:
		if float(w.wide) < 2.0: continue
		var c: int = w.line.size(); var line := PackedVector3Array(); var off := clampf(float(w.wide) * 0.5 - 0.55, 0.3, 0.7); var mid := PackedVector3Array(); for q: Array in w.line: mid.append(Vector3(q[0], q[1], q[2]))
		if w.closed: line = mid
		else:
			for back in 2:
				for k in c: var i: int = c - 1 - k if back else k; var t := mid[mini(i + 1, c - 1)] - mid[maxi(i - 1, 0)]; var q := mid[i] + Vector3(-t.z, 0, t.x).normalized() * off * (-1.0 if back else 1.0); q.y = DressPark.height(q.x, q.z); line.append(q)
		var n := _lay(line, "park", ring if mine.is_empty() else -1); mine[n] = w.name
		if not w.closed: for e: Array in [[0, mid[0]], [c - 1, mid[c - 1]]]: if DressPark.inside(e[1].x, e[1].z) < 3.5: gates.append([n, e[0], e[1]])
	for a: int in mine:
		var near := {}		# the other way -> how near, my point, its point: as long as they run side by side
		for i in ways[a].p.size() + 1:
			var o := ways[a].p[i % ways[a].p.size()]; var now := {}; var cell := _cell(o)
			if i < ways[a].p.size(): for x in range(-1, 2): for z in range(-1, 2): for q: int in _near_ways.get(cell + Vector2i(x, z), PackedInt32Array()):
				var b := q / 4096; if b <= a or not mine.has(b): continue
				var d := ways[b].p[q % 4096].distance_to(o); if d < 2.6 and d < float(now.get(b, [INF])[0]): now[b] = [d, i, q % 4096]
			for b: int in near.keys(): if not now.has(b): _join(a, near[b][1], b, near[b][2], -1); near.erase(b)
			for b: int in now: if not near.has(b) or now[b][0] < near[b][0]: near[b] = now[b]
	var ends := []		# and over the bow bridge from the one avenue to the other
	for e in _bow():
		var near := []; var far := 4.0
		for n: int in mine:
			if mine[n] == "Pond Way": continue
			for i in ways[n].p.size(): var d := ways[n].p[i].distance_to(e); if d < far: far = d; near = [n, i]
		if near: ends.append(near)
	if ends.size() == 2: _join(ends[0][0], ends[0][1], ends[1][0], ends[1][1], OVER)
	for g: Array in gates: var w := nearest(g[2], 12.0, 32); if w.size(): _join(g[0], g[1], w[0], w[1] / ways[w[0]].step, -1)		# the front avenue begins at the square with the fountain, without a street between
	return gates
static func _cell(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / 12.0), floori(p.z / 12.0))


## The nearest place on any way, not further than about `reach`: [way, metres along it, metres to the right of it], or nothing.
static func nearest(at: Vector3, reach := 12.0, only := -1) -> Array:
	if ways.is_empty(): lay_ways()
	var best := reach * reach; var who := -1; var c := _cell(at); var m := ceili(reach / 12.0)
	for x in range(-m, m + 1):
		for z in range(-m, m + 1):
			for q in _near_ways.get(c + Vector2i(x, z), PackedInt32Array()):
				if only >= 0 and q / 4096 != only: continue
				var o := ways[q / 4096].p[q % 4096]; var d := Vector2(o.x - at.x, o.z - at.z).length_squared(); if d < best: best = d; who = q
	if who < 0: return []
	var w := ways[who / 4096]; var i := who % 4096; var r := w.n[i]; var o := at - w.p[i]; return [who / 4096, fposmod(i * w.step + o.dot(Vector3(r.z, 0, -r.x)), w.long), o.dot(r)]


## The nearest free spot on these ways: where somebody is set down who has to go somewhere. INF if there is none for 72 m.
static func spot(p: Vector3, space: PhysicsDirectSpaceState3D) -> Vector3:
	var w := nearest(p, 72.0); if w.is_empty(): return Vector3.INF
	for step: float in [0.0, 1.5, -1.5, 3.0, -3.0, 5.0, -5.0, 8.0, -8.0, 12.0, -12.0]:
		var q := ways[w[0]].at(w[1] + step) + Vector3.UP; var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(q, q + Vector3.DOWN * 2.5, 1)); if not g.is_empty() and fits(g.position, space): return g.position
	return Vector3.INF
## Whether a player has room to stand there.
static func fits(p: Vector3, space: PhysicsDirectSpaceState3D) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.25; c.height = 1.56; q.shape = c; q.transform = Transform3D(Basis(), p + Vector3.UP * 0.89); q.collision_mask = 1
	return space.intersect_shape(q, 1).is_empty()


func setup_city(m: Main, g: MuseCityGenerator, t: MuseTraffic) -> void:
	main = m; gen = g; traffic = t; world = m.world; human = m.human; var data := Data.read("people"); lines = data.lines.duplicate(); for k: String in TALK: lines[k] = TALK[k]
	animals = data.animals; eyes = Marker3D.new(); add_child(eyes); var size: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/people.json"))
	lay_ways(); _seats(); var cap := CapsuleShape3D.new(); cap.radius = 0.26; cap.height = 1.5; _shape.shape = cap; _shape.collision_mask = 1 | 4; _wide.shape = BoxShape3D.new(); _wide.collision_mask = 1 | 4; _strip.shape = BoxShape3D.new(); _strip.collision_mask = 1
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
				var s := ShaderMaterial.new(); s.shader = preload("res://shaders/city_person.gdshader"); s.set_shader_parameter("colour", was.albedo_texture); s.set_shader_parameter("surface", was.roughness_texture); s.set_shader_parameter("bumps", was.normal_texture); s.set_shader_parameter("middle", Vector3(MuseCityConfig.CENTER.x, Y, MuseCityConfig.CENTER.z)); s.set_shader_parameter("lamp_map", load("res://assets/city_dress/lamps.png")); s.set_shader_parameter("waist", c[3]); s.set_shader_parameter("shirt", Vector4(1, 1, 1, c[4])); var l := Color(String(c[6])).srgb_to_linear(); var plain := String(c[6]) == "ffffff"; s.set_shader_parameter("legs", Vector4(1, 1, 1, c[5]) if plain else Vector4(l.r * 2.2, l.g * 2.2, l.b * 2.2, c[5])); s.set_shader_parameter("shoes", [Vector3(1, 1, 1), Vector3(0.45, 0.42, 0.42), Vector3(0.9, 0.7, 0.55)][i % 3]); _coats[key] = s
			m.set_surface_override_material(q, _coats[key])


# ---- who is where --------------------------------------------------------------------------------------------------------
func _process(_dt: float) -> void:
	_tick += 1; var c := get_viewport().get_camera_3d(); eye = c.global_position if c else human.global_position
	if _tick % 20 == 1:
		var there := Human.all.any(func(h: Human) -> bool: return MuseCityAdapter.outside(h.global_position) < 60.0)
		if there and not _begun: _begun = true; if _tick < 30: _ready = settle()		# a game that begins here
		if there != on and (_ready or not there):
			on = there
			for p: MuseCitizen in people: p.vanish(); p.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
			if on: for p: MuseCitizen in people: if p.lost: move_on(p, true)
	if _begun and not _ready: _ready = settle(3)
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
	if _tick % 30 == 7: _alone = stays.any(func(s: Dictionary) -> bool: return s.has("keep") and s.by == null and gap(s.at) < SHOP)
	if _tick % 2 == 0: var q: MuseCitizen = people[(_tick / 2) % people.size()]; if q.lost or (q.calm() and (gap(q.global_position) > REACH or _alone and not q.place.has("keep") or _wanted(q)) and not seen(q.global_position)): move_on(q)
	if _tick % 15 == 3: _come_round()


const SHOP := 48.0				# a shop this near to a player has somebody behind the counter
var _alone := false				# one of them has not
## Two who come towards one another on the same pavement: now and then they step aside, close to the houses where they are in nobody's way, and have a word.
func _meet(p: MuseCitizen, o: MuseCitizen) -> void:
	if p._met == o or o._met == p: return
	p._met = o; o._met = p; if p.with or o.with or p._over >= 0 or o._over >= 0 or p._r.randf() > 0.45: return
	var mid := (p.global_position + o.global_position) * 0.5; var w := nearest(mid, 3.0); if w.is_empty() or absf(w[2]) > 0.8: return
	var way := ways[w[0]]; for l: Array in way.links: if absf(wrapf(l[0] - w[1], -way.long * 0.5, way.long * 0.5)) < 4.0: return		# not where others want to pass
	var goes := 1 if way.along(w[1]).dot(p.facing()) > 0.0 else -1; var secs := p._r.randf_range(14.0, 45.0)
	for d: float in [0.0, 0.8, -0.8, 1.6, -1.6]:		# the pavements are full of things
		var s: float = w[1] + d; var off := aside(w[0], s); if off == 0.0: continue
		mid = way.at(s, off); if people.any(func(q: MuseCitizen) -> bool: return q != p and q != o and not q.lost and q.global_position.distance_squared_to(mid) < 2.6): continue
		var to := way.along(s) * goes * 0.46; var a := mid - to; var b := mid + to; if not _open(p.global_position, a) or not _open(o.global_position, b): continue
		p.stop_for(o, a, true, secs); o.stop_for(p, b, false, secs + 1.5)
		for q: MuseCitizen in [p, o]: q.ring = w[0]; q.at_ = s; q.way_ = goes if q == p else -goes
		return
const ASIDE := -0.90
## Beside the line of the others: where two have room to talk, close to the houses or, if something stands there, at the kerb. 0: nowhere here.
func aside(ring: int, s: float) -> float:
	for off: float in [ASIDE, -ASIDE]: if MuseCityConfig.kerb(ways[ring].at(s, off)) > 0.45 and clear(ring, s, off, Vector2(0.80, 0.30)): return off
	return 0.0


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


## Is there something to use that this player looks at more than at whoever stands here?
func looks_past(h: Human, p: Vector3) -> bool:
	var fun: NibbleFun = main.muse_city.fun; var t: NibbleTalk.Thing = fun.hands[h.player].thing if fun and fun.hands.size() > h.player else null; if t == null: return false
	var to := t.at - h.global_position; var there := p - h.global_position; to.y = 0.0; there.y = 0.0; return h.facing().dot(to.normalized()) > h.facing().dot(there.normalized())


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
		var side := e.global_basis.x * 0.28
		for q: Vector3 in [Vector3.UP * 1.5, Vector3.UP * 1.0 + side, Vector3.UP * 1.0 - side, Vector3.UP * 0.4]: if space.intersect_ray(PhysicsRayQueryParameters3D.create(e.global_position, p + q, 1)).is_empty(): return true		# a lamp post hides nobody
	return false


const COMPANY := 9				# so many people a player sees in the street they look into, by day, or some are fetched
const IDLE := 26.0				# from so far away, and only from behind the houses
var _came := {}					# who was fetched, and when
## Most of the city is hidden behind its houses, and so were most of its people. When a player can see hardly anybody, one of those behind the houses comes round the next corner instead: off the pavement that this street shares with the next.
func _come_round() -> void:
	var space := get_world_3d().direct_space_state; var least := COMPANY; var to: Human = null
	for h in Human.all:
		var e: Camera3D = h.camera.cam if h.camera else null; if e == null or MuseCityAdapter.outside(h.global_position) > 20.0: continue
		var n := 0; for o: MuseCitizen in people: if not o.lost and o.global_position.distance_to(h.global_position) < 64.0 and e.is_position_in_frustum(o.global_position + Vector3.UP * 1.3) and _sight(space, e.global_position, o.global_position + Vector3.UP * 1.4): n += 1
		if n < least: least = n; to = h
	if to == null or (world.mood and world.mood.night and least > COMPANY / 2): return
	var best: MuseCitizen = null; var far := IDLE
	for q: MuseCitizen in people:
		if q.lost or not q.calm() or q.place.has("keep") or q.with != null or _tick - int(_came.get(q, -9999)) < 1500: continue
		var d := gap(q.global_position); if d > far and not seen(q.global_position): far = d; best = q
	if best == null: return
	var c := _corner(to, best._r); if c.is_empty(): return
	best.vanish(); _came[best] = _tick; best.ring = c[0]; best.at_ = c[1]; best.way_ = c[2]; var on_ := ways[c[0]].along(c[1]) * float(c[2]); best.turn_up(c[3], atan2(on_.x, on_.z))
func _sight(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool: return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()
## Along one of the pavements the player looks at, as far as they can see it, and just round the corner: [way, metres along it, which direction leads back, the place], or nothing.
func _corner(h: Human, r: RandomNumberGenerator) -> Array:
	var e := h.camera.cam; var look := -e.global_basis.z; look.y = 0.0; look = look.normalized(); var space := get_world_3d().direct_space_state
	var w := nearest(h.global_position + look * r.randf_range(4.0, 26.0) + look.cross(Vector3.UP) * r.randf_range(-13.0, 13.0), 12.0); if w.is_empty(): return []
	var way := ways[w[0]]; var go := 1 if way.along(w[1]).dot(look) > 0.0 else -1; if r.randf() < 0.25: go = -go
	for k in range(1, 23):
		var s: float = w[1] + go * k * 3.5; var at := way.at(s, TRACK * go); var d := at.distance_to(h.global_position); if d > REACH - 6.0: return []
		if d < CLOSE or _sight(space, e.global_position, at + Vector3.UP * 1.5): continue
		return [w[0], fposmod(s, way.long), -go, at] if _fits(at, false) and room(at) else []
	return []


## To another street near the player with the fewest people round them. first: the players have only just arrived, and find the city awake.
func move_on(p: MuseCitizen, first := false) -> void:
	p.vanish(); if world.mood and world.mood.night and people.find(p) >= LATE: return
	var to: Human = null; var few := 1000
	for h in Human.all:
		if MuseCityAdapter.outside(h.global_position) > 60.0: continue
		var n := people.filter(func(o: MuseCitizen) -> bool: return not o.lost and o.global_position.distance_to(h.global_position) < REACH).size(); if n < few: few = n; to = h
	if to == null: return
	var ok := func(at: Vector3) -> bool: return _fits(at, first)
	var here := to.global_position
	for s: Dictionary in stays:
		if not s.has("keep") or s.by != null or gap(s.at) > SHOP or not _fits(s.at, true) or seen(s.at): continue		# through the back door of the shop: as near as one likes, as long as nobody sees it
		var w := nearest(s.at, 40.0); if w.is_empty(): continue
		p.ring = w[0]; p.at_ = w[1]; p.turn_up(s.at, s.yaw); p.global_position = floor_at(s.at); p.take(s); p._go(Person.BUSY, 0.0); return
	if p._r.randf() < 0.30:			# somebody has to dance at the fountain
		var near_ := stays.filter(func(s: Dictionary) -> bool: return s.by == null and here.distance_squared_to(s.at) < 4900.0 and (s.has("do") or p._r.randf() < 0.3))
		while near_.size():
			var s: Dictionary = near_.pop_at(p._r.randi() % near_.size()); if not ok.call(s.at): continue
			var w := nearest(s.at, 40.0); if w.is_empty(): continue
			p.ring = w[0]; p.at_ = w[1]; p.turn_up(s.at, s.yaw)
			if s.has("do"): p.global_position = floor_at(s.at); p.take(s); p._go(Person.BUSY, 0.0)
			else: p.sit(s, true)
			return
	var best := []; var far := INF; var eye_ := to.camera.cam.global_position if first and to.camera else here
	for n in 12:
		var a := p._r.randf() * TAU; var off := (12.0 if first else 26.0) + p._r.randf() * 34.0; var w := nearest(here + Vector3(cos(a), 0, sin(a)) * off, 12.0); if w.is_empty(): continue
		var s: float = w[1] + p._r.randf_range(-6.0, 6.0); var go := 1 if n % 2 else -1; var at := ways[w[0]].at(s, -TRACK * go); var d := absf(at.distance_to(here) - (16.0 if first else 34.0) - p._r.randf() * 20.0); if first and not _sight(get_world_3d().direct_space_state, eye_, at + Vector3.UP * 1.4): d += 16.0		# those who arrive find the street awake, not what lies behind the houses
		if d < far and ok.call(at) and room(at): far = d; best = [w[0], s, go, at]
	if best.is_empty(): return
	var way := ways[best[0]]; var on_ := way.along(best[1])
	if p._r.randf() < 0.7: var nearer := signf(on_.dot(here - best[3])); if nearer != 0.0 and int(nearer) != best[2]: best[2] = int(nearer); best[3] = way.at(best[1], -TRACK * nearer)		# mostly they come towards the players
	p.ring = best[0]; p.at_ = best[1]; p.way_ = best[2]; on_ *= p.way_; p.turn_up(best[3], atan2(on_.x, on_.z)); var what := p._r.randf(); var talk := 0.42 if people.filter(func(o: MuseCitizen) -> bool: return o.with != null).size() < 8 else 0.12		# three or four pairs are always about
	if what < 0.14:
		var s := seat(p, 60.0)
		if not s.is_empty() and ok.call(s.at): p.sit(s, true)
	elif what < 0.14 + talk:
		var off := 0.0
		for d: float in [0.0, 1.6, -1.6, 3.2, -3.2, 4.8, -4.8]:
			off = aside(p.ring, p.at_ + d); var arm := way.along(p.at_ + d) * 0.46; if off != 0.0 and ok.call(way.at(p.at_ + d, off) - arm) and ok.call(way.at(p.at_ + d, off) + arm): p.at_ += d; break
			off = 0.0
		var half_ := way.along(p.at_) * 0.46; var a := way.at(p.at_, off) - half_; var b := way.at(p.at_, off) + half_; var two := [] if off == 0.0 else people.filter(func(o: MuseCitizen) -> bool: return o != p and o.lost and not (world.mood and world.mood.night and people.find(o) >= LATE))
		if two.is_empty(): return
		var o: MuseCitizen = two[p._r.randi() % two.size()]; o.ring = p.ring; o.at_ = p.at_; o.way_ = -p.way_; p.turn_up(a, 0.0); o.turn_up(b, 0.0); var secs := p._r.randf_range(25.0, 80.0); p.chat(o, true, secs); o.chat(p, false, secs + 2.0)
	elif what < 0.28 + talk and way.kind == "block": if clear(p.ring, p.at_, -0.70, Vector2(0.62, 0.52)): p.global_position = way.at(p.at_, WINDOW); p.window()
const WINDOW := -0.95			# so near to the glass


func _fits(at: Vector3, first: bool) -> bool:
	for h in Human.all: var d := h.global_position.distance_to(at); if d < (6.0 if first else CLOSE): return false
	if not first and seen(at): return false
	return not people.any(func(o: MuseCitizen) -> bool: return not o.lost and o.global_position.distance_squared_to(at) < 1.0)


## Is there room for somebody to stand?
func room(at: Vector3) -> bool: _shape.transform = Transform3D(Basis(), at + Vector3.UP * 0.95); return get_world_3d().direct_space_state.intersect_shape(_shape, 1).is_empty()


## And is nothing in the way on so many metres of pavement, half along and half across?
func clear(ring: int, s: float, off: float, reach: Vector2) -> bool:
	var w := ways[ring]; var r := w.right(s); _wide.shape.size = Vector3(reach.x * 2.0, 1.5, reach.y * 2.0); _wide.transform = Transform3D(Basis(Vector3(r.z, 0, -r.x), Vector3.UP, r), w.at(s, off) + Vector3.UP * 0.95); return get_world_3d().direct_space_state.intersect_shape(_wide, 1).is_empty()


# ---- seats and posts -----------------------------------------------------------------------------------------------------
func _seats() -> void:
	for m in gen.squares:
		for s: Array in m.seats: _place(m.global_transform, s[0], s[1], s[2], true)
		for s: Array in m.posts: var q := _place(m.global_transform, s[0], s[1], s[0], true); q.do = s[2]; if s.size() > 3: q.own = s[3]
	for s: Array in gen.cells.seats: _place(Transform3D(), s[0], s[1], s[2], false)


func _place(t: Transform3D, at: Vector3, face_: Vector3, off: Vector3, stay: bool) -> Dictionary:
	var f := t.basis * face_; var s := { "at": t * at, "yaw": atan2(f.x, f.z), "off": t * off, "by": null, "stay": stay }; var w := [] if stay else nearest(s.off, 7.0)
	if w.is_empty(): s.stay = true; stays.append(s)
	else: s.s = w[1]; (places.get_or_add(w[0], []) as Array).append(s)
	return s


## The survey draws the ways along the middle of the pavements. Then come lamps, bins, boards and café tables, and some of them stand right on the line. When somebody comes near the city for the first time, all things have their bodies,
## and the people look round once before they set out: each way goes round what stands on it, so does every crossing from one to another, and a chair that nobody can get to stays empty. A little of it in every picture; all at once for the tests.
var _done := 0
var _begun := false
var _ready := false
func settle(most := 1 << 20) -> bool:
	for k in most:
		if not _settle_one(_done): return true
		_done += 1
	return false
func _settle_one(k: int) -> bool:
	var n := ways.size(); if k < n: bend(ways[k]); return true
	k -= n
	if k < n:
		for l: Array in ways[k].links: _look_over(ways[k], l)
		return true
	k -= n; var keys := places.keys(); if k > keys.size(): return false
	var w: Way = ways[keys[k]] if k < keys.size() else null; var had: Array = places[keys[k]] if w else stays; var free: Array = had.filter(func(s: Dictionary) -> bool: return s.has("do") or _get_to(s, w)); lost_seats += had.size() - free.size()
	if w: places[keys[k]] = free
	else: stays.assign(free)
	return true
## As far to the side as it must, but neither on to the road nor into a house nor over the edge of the quay.
func bend(w: Way) -> void:
	var c := w.p.size(); var was := w.p.duplicate(); var off := PackedFloat32Array(); off.resize(c); var park := w.kind == "park"; var sides: Array[float] = [0.0]; var most := 4.0 if w.kind == "shore" else 3.2 if park else 1.7
	var d_ := 0.25; while d_ <= most: sides.append(d_); sides.append(-d_); d_ += 0.25 if d_ < 0.9 else 0.3
	var on := func(i: int, d: float) -> Vector3:
		var q := was[i] + w.n[i] * d; if park: q.y = DressPark.height(q.x, q.z)
		elif d != 0.0 and (MuseCityConfig.kerb(q) < TRACK + 0.35 or MuseCityConfig.wall(q) > -0.45 or MuseCityConfig.shore(q) < 0.9): return Vector3.INF
		return q
	var free := func(i: int, a: Vector3, j: int, b: Vector3) -> bool: return free_strip(a, b, TRACK * minf(w.slim[i], w.slim[j]))
	var narrow := false
	for turn in 16:		# where a bend has brought it before the next thing, once more
		var any := false; var shut := PackedInt32Array()
		for i in c:
			var j := (i + 1) % c; if free.call(i, w.p[i], j, w.p[j]): continue
			shut.append(i)
			var h := posmod(i - 1, c); var k := (j + 1) % c
			var best := INF; var to := 0.0; var then := 0.0
			for d in sides:
				if absf(d) >= best: break
				var a: Vector3 = on.call(i, d); var b: Vector3 = on.call(j, d); if not a.is_finite() or not b.is_finite() or not free.call(i, a, j, b): continue
				var cost := absf(d) + (absf(d - off[h]) + absf(d - off[k])) * 0.35 + (0.0 if free.call(h, w.p[h], i, a) else 1.5) + (0.0 if free.call(j, b, k, w.p[k]) else 1.5); if cost < best: best = cost; to = d; then = d
			if turn in [2, 9] and (best == INF or best > 2.5): for d in sides: for e in sides:		# round a corner
				if absf(d - e) > 2.6 or absf(d) + absf(e) >= best: continue
				var a: Vector3 = on.call(i, d); var b: Vector3 = on.call(j, e); if a.is_finite() and b.is_finite() and free.call(i, a, j, b): best = absf(d) + absf(e); to = d; then = e
			if is_finite(best) and (off[i] != to or off[j] != then): any = true; off[i] = to; off[j] = then; w.p[i] = on.call(i, to); w.p[j] = on.call(j, then)
		if shut.is_empty() or not any and narrow: break
		if not any or turn == 7: narrow = true; for i in shut: w.slim[i] = 0.0; w.slim[(i + 1) % c] = 0.0		# no room for two: there they go one behind the other
	if w.p != was: w.find_turns()
## Is the ground free from here to there, as wide as two people who pass one another?
func free_strip(a: Vector3, b: Vector3, track := TRACK) -> bool:
	var d := b - a; var long := d.length(); if long < 0.05: return true
	d /= long; var side := d.cross(Vector3.UP).normalized(); var up := side.cross(d); (_strip.shape as BoxShape3D).size = Vector3(2.0 * (track + 0.27), 1.4, long + 0.3); _strip.transform = Transform3D(Basis(side, up, -d), (a + b) * 0.5 + up * 1.0); return get_world_3d().direct_space_state.intersect_shape(_strip, 1).is_empty()
## How one gets from one way to the other: so far beside the middle of the stripes, and round what stands before them or behind. l[4] keeps it: { "by": which of these are free, "before", "behind": where the way bends, "shut": there is none }
func _look_over(w: Way, l: Array) -> void:
	l.resize(5); var from := w.at(l[0]); var goal := ways[l[1]].at(l[2]); var how := { "by": [], "before": PackedVector3Array(), "behind": PackedVector3Array(), "shut": false }; l[4] = how; if int(l[3]) == OVER: return
	if int(l[3]) < 0:
		var r: Variant = _round(from, goal); how.shut = r == null; how.before = r if r else PackedVector3Array(); return
	var k := _kerbs(l, from); for by: float in [0.0, 0.4, -0.4, 0.8, -0.8]: if free_strip(from, k[0] + k[2] * by) and free_strip(k[1] + k[2] * by, goal): how.by.append(by)
	if how.by.is_empty(): var a: Variant = _round(from, k[0]); var b: Variant = _round(k[1], goal); how.shut = a == null or b == null; how.by = [0.0]; how.before = a if a else PackedVector3Array(); how.behind = b if b else PackedVector3Array()
## Before the stripes of a crossing, behind them, and which way is to the side.
func _kerbs(l: Array, from: Vector3) -> Array[Vector3]:
	var z: Dictionary = MuseCityPlan.read().zebras[l[3]]; var mid := MuseCityPlan.world(z.at, Y); var a := Vector3(sin(float(z.yaw)), 0, cos(float(z.yaw))) * (float(z.half) + 0.45); if a.dot(from - mid) < 0.0: a = -a
	return [mid + a, mid - a, Vector3(a.z, 0, -a.x).normalized()]
## Straight there: nothing in between. Or past a lamp at the kerb, a bush, a board: where to turn. Or not at all: null.
func _round(a: Vector3, b: Vector3, deep := 2) -> Variant:
	if free_strip(a, b): return PackedVector3Array()
	var d := b - a; var r := Vector3(d.z, 0, -d.x).normalized(); var tried: Array[Vector3] = []
	for k: float in [0.6, -0.6, 1.1, -1.1, 1.7, -1.7, 2.4, -2.4, 3.2, -3.2]: for t: float in [0.5, 0.25, 0.75]:
		var m := a + d * t + r * k; if MuseCityConfig.kerb(m) < 0.4 or MuseCityConfig.wall(m) > -0.4: continue
		m.y = MuseCityConfig.ground(m.x, m.z); if not free_strip(a, m): continue
		if free_strip(m, b): return PackedVector3Array([m])
		tried.append(m)
	if deep > 1: for m in tried: var rest: Variant = _round(m, b, 1); if rest != null: var out := PackedVector3Array([m]); out.append_array(rest); return out
	return null


## From where one sits down: before the seat, as the workbench says, or from its side, if something stands there or in the way from the pavement.
var lost_seats := 0
func _get_to(s: Dictionary, w: Way) -> bool:
	var f := Vector3(sin(s.yaw), 0, cos(s.yaw)); var r := Vector3(f.z, 0, -f.x); var at := Vector3(s.at.x, s.off.y, s.at.z)
	for q: Vector3 in [s.off, at + r * 0.7, at - r * 0.7, at + f * 0.8, at - f * 0.8, at + r, at - r]:
		if room(q) and (w == null or _open(w.at(s.s), q)): s.off = q; return true
	return false
func _open(from: Vector3, to: Vector3) -> bool:
	_shape.transform = Transform3D(Basis(), from + Vector3.UP * 0.95); _shape.motion = to - from; var r := get_world_3d().direct_space_state.cast_motion(_shape); _shape.motion = Vector3.ZERO; return r.is_empty() or r[0] > 0.98


## A seat on their way that nobody has taken, not too far off.
func seat(p: MuseCitizen, reach := 45.0) -> Dictionary:
	var long := ways[p.ring].long; var free: Array = (places.get(p.ring, []) as Array).filter(func(s: Dictionary) -> bool: return s.by == null and absf(wrapf(s.s - p.at_, -long * 0.5, long * 0.5)) < reach); return free[p._r.randi() % free.size()] if not free.is_empty() else {}


# ---- the walk ------------------------------------------------------------------------------------------------------------
func inwards(p: MuseCitizen) -> float: var o := -ways[p.ring].right(p.at_); return atan2(o.x, o.z)


## Along their way, past some of the links and over others, until they have had enough; and to something at the end of it.
func stroll(p: MuseCitizen) -> void:
	var here := nearest(p.global_position, 14.0, p.ring); if here.is_empty(): here = nearest(p.global_position, 60.0)
	if here.is_empty(): here = [p.ring, p.at_, 0.0]
	var ring: int = here[0]; var s: float = here[1]; var way := p.way_; var cross := {}; var path := PackedVector3Array([p.global_position]); var left := p._r.randf_range(30.0, 110.0); var over := 0
	var seat_ := p._out; p._out = -1.0
	if seat_ >= 0.0 and p.global_position.distance_to(ways[p.ring].at(seat_)) < 8.0: ring = p.ring; s = seat_; path.append(ways[ring].at(s)); path.append(ways[ring].at(s + way * 0.4, -TRACK * way)); s += way * 0.4		# from a chair the way they came to it
	elif absf(float(here[2]) + TRACK * way) > 0.12: path.append(ways[ring].at(s + way * 0.7, -TRACK * way)); s += way * 0.7
	for leg in 14:
		var w := ways[ring]; var best := INF; var link := []
		for l: Array in w.links: var d := fposmod((l[0] - s) * way, w.long); if d > 1.2 and d < best: best = d; link = l
		if best > left or link.is_empty(): path.append_array(w.bends(s, left, way, -TRACK * way)); s += way * left; path.append(w.at(s, -TRACK * way)); break
		path.append_array(w.bends(s, best, way, -TRACK * way)); s = link[0]; left -= best
		var take := 0.5; if over >= 3: take = 0.0
		if gap(p.global_position) > 34.0 and take > 0.0: take += 0.35 if gap(ways[link[1]].at(link[2])) < gap(w.at(s + way * 12.0)) else -0.25		# rather to where the players are
		if p._r.randf() > take or (link.size() > 4 and link[4].shut): path.append(w.at(s, -TRACK * way)); continue
		var to := ways[link[1]]; over += 1; var step := across(link, p._r.randf_range(-0.8, 0.8), w.at(s, -TRACK * way), to.at(link[2])); if step[1] >= 0: cross[path.size() + int(step[1])] = int(link[3])
		path.append_array(step[0])
		ring = link[1]; s = link[2]; way = 1 if p._r.randf() < 0.5 else -1
		if gap(p.global_position) > 30.0 and p._r.randf() < 0.6: way = 1 if gap(to.at(s + 14.0)) < gap(to.at(s - 14.0)) else -1
		s += way * 0.8; path.append(to.at(s, -TRACK * way))
	p.ring = ring; p.at_ = fposmod(s, ways[ring].long); p.way_ = way; p.cross = cross; var w := ways[ring]; var what := p._r.randf(); var q := seat(p) if what < 0.27 else {}
	if not q.is_empty():
		var d := wrapf(q.s - s, -w.long * 0.5, w.long * 0.5); var go := 1 if d > 0.0 else -1; path.append_array(w.bends(s, absf(d), go, -TRACK * go)); path.append(w.at(q.s)); path.append(q.off); p.at_ = q.s; p.way_ = go; p.place = q; q.by = p; p._end = "seat"
	elif what > 0.60 and w.kind == "block" and clear(ring, s, -0.70, Vector2(0.62, 0.52)): path.append(w.at(s, WINDOW)); p._end = "window"
	p.path = path


## From one way to the other: over the stripes, if there are any, about so far beside the middle of them, and round whatever stands before or behind. [the places, which of them is the far kerb or -1]
func across(l: Array, by: float, from: Vector3, goal: Vector3) -> Array:
	var out := PackedVector3Array([from]); var how: Dictionary = l[4] if l.size() > 4 else { "by": [0.0], "before": PackedVector3Array(), "behind": PackedVector3Array() }
	if int(l[3]) == OVER:		# the bow bridge
		var b := _bow(); if from.distance_squared_to(b[1]) < from.distance_squared_to(b[0]): b.reverse()
		for k in 9: out.append(floor_at(b[0].lerp(b[1], k / 8.0) + Vector3.UP * 1.5))
		out.append(goal); return [out, -1]
	out.append_array(how.before); if int(l[3]) < 0: out.append(goal); return [out, -1]
	var best := INF; for q: float in how.by: if absf(q - by) < absf(best - by): best = q
	if absf(best - by) > 0.2: by = best
	var k := _kerbs(l, from); out.append(k[0] + k[2] * by); out.append(k[1] + k[2] * by); var kerb := out.size() - 1; out.append_array(how.behind); out.append(goal); return [out, kerb]
const OVER := -2
static func _bow() -> Array[Vector3]: var b: Array = DressPark.plan().bridge; return [Vector3(b[0][0], b[0][1], b[0][2]), Vector3(b[1][0], b[1][1], b[1][2])]


func anywhere(r: RandomNumberGenerator) -> Vector3: lay_ways(); var w := ways[r.randi() % ways.size()]; return w.at(r.randf() * w.long)
func way(a: Vector3, b: Vector3) -> PackedVector3Array: return PackedVector3Array([a, b])
