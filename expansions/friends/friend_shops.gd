class_name FriendShops extends Node3D
## Otto's six friends keep six of the shops in New Nibbling (data/friends/shops.json). Each of them does something with whoever comes in; whoever has been to all six gets Otto's cap.
## What one sees of them is only there while their room is (NibbleShops fetches it when somebody comes near). What is kept: Save.state.friend_shops.
const SAVE := "friend_shops"
const JOB := "nib_friends"
const PRIZE := "hat_cactus"
const HELLO := 25.0				# seconds: after that they are glad to see one again
const GAP := 1.36				# metres between the posts in the door
const POSTS := -0.30
const COIN := 4.4				# seconds a coin is to be seen
static var now: FriendShops
static var _faces := {}
static var _small := {}
var fun: NibbleFun
var facts: Dictionary
var rooms := {}					# id -> NibbleShops.Room
var keepers := {}				# id -> FriendKeeper
var boxes := {}					# id -> what they stand on
var roles := {}					# id -> FriendRole
var glow := {}					# id -> a lamp over the door that shines on faces, not on the room: the lamp of the room is behind them
var met: Array[String] = []		# who has given their stamp
var _seen := {}					# id + player -> when they were last there
var _t := 0.0
var _tick := 0
var _here: Array[int] = []
var _due := 0.0					# until the cap comes, after the sixth stamp
var _told := {}					# player + id -> has been told where that is; with the faces of all six on the map that is enough once


## What one can get from them, to wear: id, slot, name, joke, where from ({…}: who), how high it sits, turn.
const WEAR := [["hat_cactus", "hat", "The Cactus Cap", "Hug the cap. Not the cactus.", "Visit all six friends in their shops in New Nibbling.", 1.612, [-15, 0, 3]], ["hat_tiny", "hat", "The Tiny Topper", "There is a very small rabbit in it.", "{ciaran} in New Nibbling knows what is in the hat. Sometimes it is this.", 1.655, [-5, 0, 0]],
	["hat_lid", "hat", "Bin Lid, First Class", "The bin wants it back.", "Go bin bowling with {dax} in New Nibbling.", 1.690, [-6, 0, 5]], ["hat_bun", "hat", "The Bun", "Please do not lick the customers.", "Take {turtle}'s bread to everybody while it is warm.", 1.592, [-7, 0, 3]],
	["hair_one", "hair", "The Hair", "There it is. It has been washed.", "", 1.505, [0, 0, 0]], ["hair_rooster", "hair", "The Rooster", "Up at five every morning.", "", 1.505, [0, 0, 0]], ["hair_bowl", "hair", "The Pudding Bowl", "The dog wants its bowl back.", "", 1.505, [0, 0, 0]],
	["hair_tower", "hair", "The Tower", "It is a bit colder up there.", "", 1.505, [0, 0, 0]], ["hair_clown", "hair", "Half a Clown", "He only did the sides.", "", 1.505, [0, 0, 0]], ["hair_hedge", "hair", "The Hedge", "Water twice a week.", "", 1.505, [0, 0, 0]]]


static func register_data() -> void:
	for d: Array in WEAR:
		if not Packs._mesh.has("nibbling/" + String(d[0])): Packs._mesh["nibbling/" + String(d[0])] = NibbleFun.mesh(d[0])
		if Data.items.has(d[0]): continue
		Data.items[d[0]] = { "id": d[0], "slot": d[1], "name": d[2], "joke": d[3], "hint": FriendKeeper.named(d[4] if d[4] != "" else "{roland}'s chair in New Nibbling. You never know."), "wear": { "pack": "nibbling", "mesh": d[0], "at": [0, d[5], 0], "k": 1.0, "turn": d[6], "bone": "head" } }; Data.item_order.append(d[0])
	if Prop.kinds.is_empty(): Prop.kinds = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json")).kinds
	Prop.kinds["nib_cactus"] = { "pack": "nibbling", "mesh": "loose_cactus", "mass": 14.0, "shape": "cyl", "grip": 0.8, "bounce": 0.35 }; if not Packs._mesh.has("nibbling/loose_cactus"): Packs._mesh["nibbling/loose_cactus"] = NibbleFun.mesh("loose_cactus")		# comes to the lawn when all six have been visited (data/furniture.json)
	Data.missions[JOB] = { "id": JOB, "name": "Six friends, six shops", "ask": "Visit all six friends in their shops.", "done": "All six! And one cap.", "count": 6, "reward": PRIZE, "kind": "city", "place": "city", "where": "Their faces are on the map of New Nibbling." }


func setup(f: NibbleFun) -> void:
	fun = f; now = self; facts = Data.read("friends/shops").friends
	for id: String in FriendRoster.all():
		var r := f.shops.shop(FriendRoster.all()[id].trade); if r == null or f.crowd == null: continue
		rooms[id] = r; var q: Array = facts[id].stand; var high := float(q[3]); var local := Transform3D(Basis(Vector3.UP, deg_to_rad(q[2])), Vector3(q[0], 0.012, q[1])); _box(id, r, local, high)
		var k := FriendKeeper.new(); add_child(k); k.stand(f.crowd, id, r.global_transform * local.translated_local(Vector3.UP * high), facts[id]); k.offers = offer.bind(id); k.asked = use.bind(id); keepers[id] = k; _show(id, false)
		var role := _role(id); role.shops = self; role.id = id; role.name = "Role" + id.to_pascal_case(); add_child(role); roles[id] = role; role.setup()
	load_data(Save.state.get(SAVE, {}))
func _exit_tree() -> void: if now == self: now = null
func _role(id: String) -> FriendRole:
	match id:
		"otto": return RoleSour.new()
		"ciaran": return RoleHat.new()
		"dax": return RoleBowling.new()
		"roland": return RoleBarber.new()
		"turtle": return RoleBread.new()
		"ottobot": return RoleRobot.new()
	return FriendRole.new()


## What they stand on, so that one sees their whole face from the door.
func _box(id: String, r: NibbleShops.Room, local: Transform3D, high: float) -> void:
	var n := stand_of(id, high); n.transform = local; r.add_child(n); boxes[id] = n; n.add_child(NibbleShops.picture(NibbleFun.mesh("fr_box_" + id))); _posts(id, r)
## As solid as it has to be to stand on, without the picture.
static func stand_of(id: String, high: float) -> Node3D:
	var n := Node3D.new(); n.name = "Box" + id.to_pascal_case(); var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.36; s.height = high; c.shape = s; c.position.y = high * 0.5; b.add_child(c); n.add_child(b); return n
## A row of posts just inside the door: people go through between them, cars do not.
func _posts(id: String, r: NibbleShops.Room) -> void:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = NibbleFun.mesh("fr_post_" + id); var at: Array[Vector3] = []; var x := GAP * 0.5
	while x < r.wide * 0.5 - 0.2: at.append(Vector3(x, 0.012, POSTS)); at.append(Vector3(-x, 0.012, POSTS)); x += GAP
	var b := StaticBody3D.new(); b.name = "Posts" + id.to_pascal_case(); b.collision_layer = 1; b.collision_mask = 0; r.add_child(b); m.instance_count = at.size()
	for i in at.size(): m.set_instance_transform(i, Transform3D(Basis(), at[i])); var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.07; s.height = 1.1; c.shape = s; c.position = at[i] + Vector3.UP * 0.55; b.add_child(c)
	var g := MultiMeshInstance3D.new(); g.multimesh = m; g.layers = NibbleShops.LAYER; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.add_child(g); g.material_override = NibbleShops.paint(m.mesh.surface_get_name(0)); g.visibility_range_end = 45.0


## Is this shop kept by one of them? Then nobody else stands behind its counter.
static func keeps(trade: String) -> bool: return FriendRoster.all().values().any(func(q: Dictionary) -> bool: return q.trade == trade)
func who_in(r: NibbleShops.Room) -> String:
	for id: String in rooms: if rooms[id] == r: return id
	return ""
## The room has been fetched, or is let go.
func open(r: NibbleShops.Room) -> void:
	var id := who_in(r); if id == "": return
	_show(id, true); roles[id].open(); if glow.has(id): return
	var l := SpotLight3D.new(); var k: FriendKeeper = keepers[id]; l.position = Vector3(0.0, 2.95, 1.7); r.add_child(l); l.look_at(k.global_position + Vector3.UP * 0.7); l.spot_range = r.deep + 4.0; l.spot_angle = 52.0; l.spot_angle_attenuation = 0.6; l.spot_attenuation = 0.35; l.light_color = Color(1.0, 0.90, 0.76); l.light_specular = 0.35; l.light_cull_mask = 0xFFFFF & ~NibbleShops.LAYER; l.shadow_enabled = false; l.light_bake_mode = Light3D.BAKE_DISABLED; l.distance_fade_enabled = true; l.distance_fade_begin = 30.0; l.distance_fade_length = 10.0; glow[id] = l; _lit(id)
func shut(r: NibbleShops.Room) -> void:
	var id := who_in(r); if id == "": return
	_show(id, false); roles[id].shut(); if glow.has(id): glow[id].queue_free(); glow.erase(id)
func _lit(id: String) -> void: glow[id].light_energy = 0.25 + 1.5 * fun.shops._on
func _show(id: String, on: bool) -> void: var k: FriendKeeper = keepers[id]; k.visible = on; k.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED; boxes[id].visible = on


func offer(h: Human, id: String) -> String: return roles[id].offer(h) if rooms[id].look else ""
func use(h: Human, id: String) -> void: if offer(h, id) != "": begin(h, id)
func begin(h: Human, id: String) -> void: keepers[id].mood("cheeky", 2.0); roles[id].start(h); stamp(id, h)
## What somebody who sits in the barber's chair can have done, or "".
func seated(h: Human) -> String: return roles.roland.offer(h) if roles.has("roland") and rooms.roland.look and roles.roland.sits(h) >= 0 else ""
## One of the toys of their room has been used that belongs to what they do. Says whether it was one.
func toy(h: Human, trade: String) -> bool:
	for id: String in rooms:
		if rooms[id].trade != trade: continue
		if rooms[id].look and roles[id].ask(h) != "": begin(h, id)
		return true
	return false


# ---- they notice you -----------------------------------------------------------------------------------------------------
func _physics_process(dt: float) -> void:
	_t += dt; _tick += 1; var here: Array[int] = []; for h in Human.all: here.append(h.player)
	for who in _here: if not here.has(who): for id: String in roles: roles[id].gone(who)
	_here = here
	for id: String in roles: if roles[id].moving() or keepers[id].visible and fun.near(keepers[id].global_position, 40.0): roles[id].run(dt)
	if _due > 0.0: _due -= dt; if _due <= 0.0: _prize()
	if _tick % 90 == 0: for h in Human.all: if is_instance_valid(h) and h.playing(): _help(h)
	if _tick % 9: return
	for id: String in glow: _lit(id)
	for h in Human.all:
		if not is_instance_valid(h) or h.state == Human.PREY: continue
		for id: String in keepers:
			var k: FriendKeeper = keepers[id]; if not k.visible: continue
			var r: NibbleShops.Room = rooms[id]; var q := r.global_transform.affine_inverse() * h.global_position; var in_ := r.holds(h.global_position); var key := id + str(h.player)
			if not in_ and (q.z > 7.0 or q.z < -0.5 or absf(q.x) > r.wide * 0.5 + 1.5 or absf(q.y) > 2.5): continue
			var was := float(_seen.get(key, -99.0)); _seen[key] = _t
			if _t - was > HELLO and not k.busy(): k.perform("wave", 2.4); k.mood("proud", 2.0); if k._said <= 0.5: _hello(k, h, was < 0.0)
			elif in_ and k._quiet < -7.0 and k._said < -5.0 and not k.busy() and not roles[id].going(): _chat(k, h)
func _process(dt: float) -> void: for id: String in roles: if roles[id].moving() or keepers[id].visible and fun.near(keepers[id].global_position, 30.0): roles[id].move(minf(dt, 0.05))


func _hello(k: FriendKeeper, h: Human, first: bool) -> void:
	if first or k._r.randf() < 0.45: k.tell("hello")
	else: _chat(k, h)
## Something about you, if there is anything to say about you; otherwise something about life.
func _chat(k: FriendKeeper, h: Human) -> void:
	var a: Array[String] = []; if String(h.outfit().get("hat", "")) != "": a.append("hat")
	if fun.main.world.mood and fun.main.world.mood.night: a.append("night")
	if dented(k.global_position, 40.0): a.append("dent"); a.append("dent")
	var other := fun.human(1 - h.player); if other: a.append("two" if other.global_position.distance_to(k.global_position) < 8.0 else "*" + doing(other))
	var pick := a[k._r.randi() % a.size()] if not a.is_empty() and k._r.randf() < 0.55 else "say"
	if pick.begins_with("*"): var l: Array = Data.read("friends/shops").other.get(pick.trim_prefix("*"), []); if not l.is_empty(): k.speak(l[k._r.randi() % l.size()]); return
	k.tell(pick if k.has(pick) else "say"); if k._r.randf() < 0.5: k.perform("talk", 3.2)
static func doing(h: Human) -> String:
	match h.state:
		Human.SWIM: return "swim"
		Human.HELICOPTER: return "air"
		Human.CITY_CAR, Human.DRIVE: return "car"
		Human.FLOP: return "flop"
		Human.SIT, Human.NAP: return "sit"
		Human.PREY: return "eaten"
	return "far"


## The nearest car with a dent, not further away than that; null if they are all in order.
func dented(p: Vector3, far: float) -> MuseRoadCar:
	var best: MuseRoadCar = null
	for c: MuseRoadCar in all_cars(): if is_instance_valid(c) and harm(c) > 0.02: var d := c.global_position.distance_to(p); if d < far: far = d; best = c
	return best
func all_cars() -> Array:
	var t := fun.main.muse_city.traffic if fun.main.muse_city else null; if t == null: return []
	var a: Array = t.cars.duplicate(); for n in get_tree().get_nodes_in_group("city_cars"): if n is MuseRoadCar and not a.has(n): a.append(n)
	return a
static func harm(c: MuseRoadCar) -> float: var v: Variant = c.get("harm"); return maxf(float(v) if v is float else 0.0, float(c.get_meta("harm", 0.0)))


# ---- six stamps, one cap -------------------------------------------------------------------------------------------------
func stamp(id: String, h: Human) -> void:
	if met.has(id): return
	met.append(id); var n := met.size(); var done := n >= roles.size(); Save.state.missions[JOB] = { "done": done or bool(Save.state.missions.get(JOB, {}).get("done", false)), "count": n, "best": 0.0 }; keep()
	_coin(id, h, n); if done: _due = COIN + 0.6
	Bus.mission_changed.emit(JOB)
## A big golden coin with their face on it flies over, turns round above whoever has earned it, and goes into the pocket.
func _coin(id: String, h: Human, n: int) -> void:
	var c := Node3D.new(); c.add_child(roles[id].piece("coin")); for side: float in [0.0, PI]: var f := MeshInstance3D.new(); f.mesh = _face(id); f.transform = Transform3D(Basis(Vector3.UP, side), Basis(Vector3.UP, side) * Vector3(0, 0, 0.0142)); c.add_child(f)
	var from: Vector3 = keepers[id].hand(); var rang := [false]; var all: Array[Node3D] = [c]
	roles[id].swarm(all, COIN, func(_i: int, t: float, m: Node3D) -> void:
		var q := clampf((t - 0.9) / 0.8, 0.0, 1.0); var into := clampf((t - COIN + 0.45) / 0.45, 0.0, 1.0); var over := h.global_position + Vector3.UP * lerpf(2.42 + 0.05 * sin(t * 3.0), 1.0, into * into)
		m.global_position = from.lerp(over, smoothstep(0.0, 1.0, q)) + Vector3.UP * 1.1 * 4.0 * q * (1.0 - q); m.basis = Basis(Vector3.UP, t * (9.0 if q < 1.0 else 3.4)).scaled(Vector3.ONE * maxf(1.9 * minf(t / 0.9 * 4.0, 1.0) * (1.0 - into), 0.01) * (1.0 if t > 0.6 else 0.01))
		if q >= 1.0 and not rang[0]: rang[0] = true; Sfx.play("dump_ding", h.global_position, -2.0, 0.8 + 0.07 * n); Fx.burst(fun.main.world, over, 16, 0.7, Vector2(0.03, 0.03), 2.4, 180.0, [Color(1.0, 0.85, 0.3), Color(1, 1, 0.8)], -5.0, true); fun.tell(h, "%s's coin! That makes %d of %d." % [FriendRoster.called(id), n, roles.size()], 4.0), h)
static func _face(id: String) -> Mesh:
	if not _faces.has(id):
		var q := QuadMesh.new(); q.size = Vector2.ONE * 0.254; var m := StandardMaterial3D.new(); m.albedo_texture = load("res://assets/signs/badge_%s.webp" % id); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.5; m.roughness = 0.28; m.metallic_specular = 0.7; m.clearcoat_enabled = true; q.material = m; _faces[id] = q
	return _faces[id]
func _prize() -> void:
	for h in Human.all: if is_instance_valid(h): Fx.confetti(fun.main.world, h.global_position + Vector3.UP * 2.0); fun.main.give(PRIZE, h)
	if Human.all.is_empty(): Save.unlock(PRIZE)
	else: Sfx.play("city_clap", Human.all[0].global_position)
	if fun.main.house: fun.main.house.deliver(JOB)


# ---- where they are ------------------------------------------------------------------------------------------------------
## For the map: where their shops are, and whether somebody still has to go there.
func marks() -> Array[Dictionary]:
	var a: Array[Dictionary] = []; for id: String in rooms: var p: Vector3 = rooms[id].global_position; a.append({ "pos": Vector2(p.x, p.z), "kind": "friend", "id": id, "label": FriendRoster.called(id), "shop": FriendRoster.all()[id].shop })
	return a
## Their face on the map, small enough that nothing flickers.
static func face_small(id: String) -> Texture2D:
	if not _small.has(id):
		var i: Image = (load("res://assets/signs/badge_%s.webp" % id) as Texture2D).get_image(); if i.is_compressed(): i.decompress()
		i.clear_mipmaps(); i.resize(64, 64, Image.INTERPOLATE_LANCZOS); i.generate_mipmaps(); _small[id] = ImageTexture.create_from_image(i)
	return _small[id]
## One line for whoever comes to the city and has not been to all of them: which of them is the nearest; and one more for each of them when their shop is just over there.
func _help(h: Human) -> void:
	if met.size() >= roles.size() or not (h.state == Human.WALK or h.state == Human.CITY_CAR) or roles.values().any(func(q: FriendRole) -> bool: return q.has_plans(h)): return
	var p := h.global_position; if absf(p.y - MuseCityConfig.WALK_Y) > 6.0 or not MuseCityConfig.in_bounds(p): return
	var best := nearest(h); if best == "": return
	var far: float = rooms[best].global_position.distance_to(p)
	var first := not _told.has(str(h.player)); if not first and (far > 42.0 or _told.has(str(h.player) + best)) or fun.shops.room_of(p) != null: return
	_told[str(h.player)] = true; _told[str(h.player) + best] = true; fun.tell(h, whereabouts(best) + (" Look for the faces on your map." if first else ""), 6.5)
## Whom one has not visited yet, and who is the nearest of those.
func nearest(h: Human) -> String:
	var best := ""; var far := INF; for id: String in rooms: var d: float = rooms[id].global_position.distance_squared_to(h.global_position); if d < far and not met.has(id): far = d; best = id
	return best
func whereabouts(id: String) -> String: return "%s's shop: the %s one on %s." % [FriendRoster.called(id), facts[id].front, NibbleToys.street(rooms[id].global_position)]


## Where a player's map points because of one of them.
func target(who: int) -> Dictionary:
	for id: String in roles: var t: Dictionary = roles[id].target(who); if not t.is_empty(): return t
	return {}


# ---- kept in the save ----------------------------------------------------------------------------------------------------
func keep() -> void: Save.state[SAVE] = save_data(); Save.touch()
func save_data() -> Dictionary:
	var d := { "met": met.duplicate() }; for id: String in roles: var v: Variant = roles[id].save_data(); if v != null: d[id] = v
	return d
func load_data(d: Variant) -> void:
	met.clear(); if not d is Dictionary: d = {}
	if d.get("met") is Array: for v: Variant in d.met: if v is String and roles.has(v) and not met.has(v): met.append(v)
	for id: String in roles: roles[id].load_data(d.get(id))
	# whoever has been to all of them has the cap, whatever happened in between
	var m: Variant = Save.state.missions.get(JOB); var done := m is Dictionary and bool(m.get("done", false)) or not roles.is_empty() and met.size() >= roles.size()
	if done: Save.state.missions[JOB] = { "done": true, "count": roles.size(), "best": 0.0 }; if not Save.has(PRIZE): Save.unlock(PRIZE)
	if done and fun.main.house: fun.main.house.deliver(JOB)
