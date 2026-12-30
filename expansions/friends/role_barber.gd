class_name RoleBarber extends FriendRole
## A haircut. One hops into the chair, he comes rolling along on his stool, it snips, hair flies, one hairdo after the other goes by, a cloud of powder, and there one sits with something new on one's head. Or with nothing on it. Whoever gets up in the middle keeps the head they came with.
const DOES := ["hair_rooster", "hair_bowl", "", "hair_tower", "hair_clown", "hair_one", "hair_hedge"]
const CHAIRS := [Vector3(-1.912, 0.0, -1.45), Vector3(-1.912, 0.0, -3.45)]		# where they stand in his room; the one across is always taken
const BESIDE := Vector3(0.98, 0.0, 0.42)		# and there he stops
const POWDER := 4.55			# seconds from the first snip to the cloud
const BITS := [Color(0.36, 0.20, 0.10), Color(0.80, 0.50, 0.18), Color(0.10, 0.09, 0.09), Color(0.86, 0.72, 0.40), Color(0.75, 0.22, 0.12)]
var cuts := 0					# so far; kept in the save
var _bag: Array[String] = []
var _under := {}				# player -> { "human", "from": what they had, "next", "t", "snip", "look", "done" }
var _home := Transform3D.IDENTITY
var _box := Transform3D.IDENTITY
var _along := 0.0				# 0 at home, 1 beside the chair he is at
var _to := 0
var _roll := 0.0


func setup() -> void: _home = keeper().global_transform; _box = shops.boxes[id].transform
func ours(t: NibbleTalk.Thing) -> bool: return t.kind == "haircut"
## Which of his chairs this one is, or -1.
func chair_of(p: Vector3) -> int:
	for i in CHAIRS.size(): var d := at(CHAIRS[i].x, 0.0, CHAIRS[i].z) - p; if Vector2(d.x, d.z).length() < 0.5: return i
	return -1
func sits(h: Human) -> int: return chair_of(h.global_position) if h.state == Human.SIT else -1
func _empty_seat(i: int) -> NibbleTalk.Thing:
	var want := at(CHAIRS[i].x, 0.58, CHAIRS[i].z); var talk := shops.fun.talk; var c := talk._cell(want)
	for x: int in [-1, 0, 1]: for z: int in [-1, 0, 1]: for t: NibbleTalk.Thing in talk._grid.get(c + Vector2i(x, z), []):
		if t.kind == "seat" and t.at.distance_to(want) < 0.7: return null if talk.taken(t) else t
	return null
func offer(h: Human) -> String: return ask(h) if h.state == Human.SIT and within(h, 5.0) else super(h)
func ask(h: Human) -> String:
	if _under.has(h.player) and not _under[h.player].has("rest"): return ""
	if h.state == Human.SIT: return "" if sits(h) < 0 else "Get a haircut" if cuts == 0 else "Another haircut"
	return "Get a haircut" if _empty_seat(0) or _empty_seat(1) else ""


func start(h: Human) -> void:
	var k := keeper(); var q := { "human": h, "t": 0.0, "snip": 0.0, "look": 0.0, "done": false, "next": _next(h), "chair": 0, "on": false, "shown": "" }
	if h.state == Human.SIT: q.chair = sits(h); q.on = true; _under[h.player] = q
	else:
		var t := _empty_seat(0); if t == null or _empty_seat(1) and h.global_position.distance_to(at(CHAIRS[1].x, 0.0, CHAIRS[1].z)) < h.global_position.distance_to(at(CHAIRS[0].x, 0.0, CHAIRS[0].z)): t = _empty_seat(1); q.chair = 1
		if t == null: return
		_under[h.player] = q; var c: Vector3 = CHAIRS[q.chair]; if not h.leap(at(c.x + 0.78, 0.05, c.z)): _under.erase(h.player); return
		h._leap["high"] = 0.75		# a hop: there is a ceiling
	if _under.size() == 1: _to = q.chair
	k.tell("seat", 3.0); k.mood("cheeky", 3.0)
func _next(h: Human) -> String:
	if _bag.is_empty(): _bag.assign(DOES); if cuts > 0: _bag.shuffle()
	var now_ := String(h.outfit().get("hair", "")); var i := 0; while i < _bag.size() - 1 and _bag[i] == now_: i += 1
	var w := _bag[i]; _bag.remove_at(i); return w if w != now_ else "hair_one" if now_ != "hair_one" else "hair_bowl"
func going() -> bool: return super() or not _under.is_empty() or _along > 0.0


func tick(dt: float) -> void:
	for who: int in _under.keys():
		var q: Dictionary = _under[who]; var h: Human = q.human if is_instance_valid(q.human) else null; if not plays(h): _under.erase(who); continue
		if not q.on:		# on the way to the chair
			if h.state == Human.HOP: continue
			var t := _empty_seat(q.chair) if h.state == Human.WALK else null
			if t: shops.fun.talk._sit(h, t); q.on = true
			else: _under.erase(who)
			continue
		if sits(h) < 0: _leave(q); continue
		q.t += dt; _cut(q, h, dt)
	# he and his stool: over to the chair, and home again when nobody sits there any more
	var go := not _under.is_empty() and _under.values().any(func(q: Dictionary) -> bool: return q.on or q.human.state == Human.HOP); if go and _along <= 0.0: _to = _under.values()[0].chair
	if go and not _under.values().any(func(q: Dictionary) -> bool: return q.chair == _to): go = false		# first home, then to the other one
	var was := _along; _along = move_toward(_along, 1.0 if go else 0.0, dt * 0.95); if was == _along: return
	var u := smoothstep(0.0, 1.0, _along); var c: Vector3 = CHAIRS[_to] + BESIDE; var spot := _box; spot.origin = _box.origin.lerp(c, u) + Vector3(0, 0, 0.35 * sin(u * PI)); spot.basis = Basis(Vector3.UP, lerp_angle(_box.basis.get_euler().y, atan2(CHAIRS[_to].x - c.x, CHAIRS[_to].z - c.z) + 0.35, u) + (TAU if u < 1.0 else 0.0) * u); shops.boxes[id].transform = spot
	var k := keeper(); var w := room().global_transform * spot.translated_local(Vector3.UP * (_home.origin.y - (room().global_transform * _box).origin.y)); k._home = w.origin; k.global_position = w.origin; k._home_yaw = atan2(w.basis.z.x, w.basis.z.z); k.yaw = k._home_yaw; _roll -= dt; if _roll <= 0.0: _roll = 0.22; Sfx.play("city_squeal", w.origin, -17.0, 1.7)


## One moment under the scissors.
func _cut(q: Dictionary, h: Human, dt: float) -> void:
	var t: float = q.t; var k := keeper(); var head := h.rig.sk.global_transform * h.rig.sk.get_bone_global_pose(h.rig.sk.find_bone("head")).origin + Vector3.UP * 0.12
	if q.snip == 0.0: q.snip = 0.35; q.look = 0.9; _view(h, q.chair); _tools(h, q); var less := h.outfit().duplicate(); less.hat = ""; h.rig.dress(less); if _under.size() == 1: k.perform("talk", POWDER, 1.3, head)
	if q.done:
		if t > POWDER + 2.6 and q.has("filmed"): q.erase("filmed"); if h.camera: h.camera.view({})
		if t > POWDER + 0.5 and not q.has("back"): q["back"] = true; keeper().hold()
		if t > POWDER + 2.7: q["rest"] = true		# one may stay, and have another one
		return
	if t < POWDER:
		if t > float(q.snip): q.snip = float(q.snip) + randf_range(0.17, 0.30); Sfx.play("city_snip", head, -1.0, randf_range(0.9, 1.2)); h.rig.kick(randf_range(0.15, 0.5)); var c: Color = BITS[randi() % BITS.size()]; Fx.burst(world(), head + Vector3(randf_range(-0.2, 0.2), 0.16, randf_range(-0.2, 0.2)), 12, 1.3, Vector2(0.10, 0.018), 1.7, 75.0, [c, c * 0.7, c.lightened(0.2)], -5.0)
		if t > float(q.look): q.look = float(q.look) + 0.62; var all := DOES.filter(func(s: String) -> bool: return s != "" and s != q.shown and s != q.next); q.shown = all[randi() % all.size()]; var o := h.outfit().duplicate(); o.hat = ""; o.hair = q.shown; h.rig.dress(o); Sfx.play("pop", head, -6.0, randf_range(1.0, 1.4))
		return
	q.done = true; cuts += 1; Sfx.play("city_puff", head, 2.0, 0.9); for i in 7: Fx.dust(world(), head + Vector3(randf_range(-0.25, 0.25), randf_range(-0.1, 0.3), randf_range(-0.25, 0.25)), Color(0.98, 0.95, 0.96))
	Sfx.play("city_cymbal", head, -3.0); Fx.burst(world(), head + Vector3.UP * 0.2, 30, 0.9, Vector2(0.05, 0.05), 2.6, 80.0, [Color(1.0, 0.85, 0.3), Color(1, 1, 1)], -3.0, true); _wear(h, q.next); k.perform("laugh_big" if randi() % 2 else "happy", 2.6, 1.0, head); k.mood("proud", 3.0); k.tell(q.next if q.next != "" else "bald", 4.2); shops.keep()
## It is theirs to keep, in the wardrobe as well. The hat comes back on when they get up.
func _wear(h: Human, what: String) -> void:
	if what != "" and not Save.has(what): shops.fun.main.give(what, h)
	else: Save.wear("hair", what, h.player)
	var o := h.outfit().duplicate(); o.hat = ""; h.rig.dress(o)
## Got up in the middle of it.
func _leave(q: Dictionary) -> void:
	var h: Human = q.human; _under.erase(h.player); if q.has("filmed") and h.camera: h.camera.view({})
	if not q.has("back"): keeper().hold()
	h.rig.dress(); if not q.done: keeper().tell("half", 3.6); keeper().mood("oh", 2.0)
func _view(h: Human, chair: int) -> void:
	if h.camera == null: return
	var c: Vector3 = CHAIRS[chair]; _under[h.player]["filmed"] = true; h.camera.view({ "from": at(c.x - 0.45, 1.80, c.z + 1.15), "to": at(c.x + 0.14, 1.52, c.z), "fov": 66.0 })		# from in front, beside the mirror: one sees one's face and all of the hair, and the barber next to it


## The scissors know the way by themselves.
func _tools(h: Human, q: Dictionary) -> void:
	var a := piece("scissor"); var b := piece("scissor"); var comb := piece("comb"); b.scale = Vector3(-1, 1, -1); keeper().hold(false)		# out of his hands they go
	swarm([a, b, comb], POWDER + 0.5, func(i: int, t: float, g: Node3D) -> void:
		var sk := h.rig.sk; var head := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin + Vector3.UP * 0.14; g.visible = _under.get(h.player) == q and t > 0.05; if not g.visible: return
		var hand := keeper().hand(i < 2); var u := smoothstep(0.05, 0.45, t) * (1.0 - smoothstep(POWDER, POWDER + 0.45, t)); var w := t * 2.3 + (0.0 if i < 2 else PI * 0.8); var out := Vector3(sin(w), 0.45 + 0.35 * sin(t * 1.7 + i), cos(w)).normalized(); var p := head + out * (0.40 if i < 2 else 0.33); var into := -out; var side := into.cross(Vector3.UP).normalized(); var turn := Basis(side, into, side.cross(into))
		if i < 2: var open := 0.16 + 0.30 * absf(sin(t * 13.0)); turn = turn * Basis(Vector3.BACK, open if i == 0 else -open) * (Basis() if i == 0 else Basis(Vector3.UP, PI)); g.global_transform = Transform3D(turn.scaled(Vector3.ONE * 1.35), hand.lerp(p, u)); return
		g.global_transform = Transform3D((Basis(into, side, into.cross(side)) * Basis(Vector3.UP, 0.35 * sin(t * 9.0))).scaled(Vector3.ONE * 1.25), hand.lerp(p, u) + side * 0.06 * sin(t * 9.0)), h)


func gone(who: int) -> void: _under.erase(who)
func shut() -> void:
	super()
	for q: Dictionary in _under.values(): if plays(q.human): _leave(q)
	_under.clear(); _along = 0.0; shops.boxes[id].transform = _box; keeper().put(_home)
func save_data() -> Variant: return { "cuts": cuts }
func load_data(d: Variant) -> void: cuts = whole(d.get("cuts") if d is Dictionary else null)
