class_name RumbleFolk extends Node3D
## Who has something to do with what is knocked over in New Nibbling (Rumble): whoever sits at that table is up in time and has something to say about it, nobody rummages in a bin that is not there, Otto's friends and their doors are left in peace, and now and then somebody lived in the bin.
const DOORS := 1 << 10			# across the doors one can walk in by. Only loose pieces notice: nothing flies into a shop
const NEAR := 1.3				# metres round a door where nothing is left lying
const SOON := 15000				# milliseconds until it is gone from there, as soon as nobody looks
const ROOM := 1.05				# and so far round one of Otto's friends nothing comes to rest
const GUESTS := { "cat": 3, "rat": 5, "pigeon": 6, "chicken": 2 }		# who lives in a bin, and how often
const LIVED := 0.24				# in so many bins somebody does
const PAUSE := 8.0				# seconds: not one after the other
var all: Rumble
var city: MuseCityAdapter
var friends: Array[Person] = []
var guests: Array[RumbleGuest] = []
var _doors := {}				# 4 m squares -> places
var _lines := {}
var _turn := {}					# list -> how many of its lines have been said
var _book := {}					# the seats of the townspeople, by where they are
var _said := -99.0				# when somebody last said something about it
var _came := -99.0				# when somebody last came out of a bin
var _t := 0.0
var _ready_ := false


func setup(r: Rumble) -> void: all = r; city = r.city; _lines = Data.read("city_dress/rumble")
func line(of: String) -> String: var a: Array = _lines[of]; var n: int = _turn.get(of, all._r.randi() % a.size()); _turn[of] = n + 1; return a[n % a.size()]


## Once the shops stand there: where their doors are, and something across them that only loose pieces notice.
func _open() -> void:
	_ready_ = true; if city.fun == null: return
	for q: Array in city.fun.plan.doors: _door(Vector3(q[0], q[1], q[2]))
	var b := StaticBody3D.new(); b.name = "Doors"; b.collision_layer = DOORS; b.collision_mask = 0; add_child(b)
	for r in city.fun.shops.rooms:
		var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(r.wide, 3.2, 0.24); c.shape = s; c.transform = r.global_transform * Transform3D(Basis(), Vector3(0, 1.6, -0.14)); b.add_child(c); for x: float in [-1.6, 0.0, 1.6]: if absf(x) < r.wide * 0.5: _door(r.global_transform * Vector3(x, 0, 0.5))
func _door(p: Vector3) -> void: (_doors.get_or_add(Vector2i(floori(p.x / 4.0), floori(p.z / 4.0)), []) as Array).append(p)
func at_door(p: Vector3) -> bool:
	var c := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
	for i in range(-1, 2): for j in range(-1, 2): for q: Vector3 in _doors.get(c + Vector2i(i, j), []): if absf(q.y - p.y) < 2.0 and Vector2(q.x - p.x, q.z - p.z).length_squared() < NEAR * NEAR: return true
	return false


## Now and then: who of them is about.
func look_round(dt: float) -> void:
	_t += dt; if not _ready_: _open()
	friends.clear(); if FriendShops.now: for k: FriendKeeper in FriendShops.now.keepers.values(): if k.visible: friends.append(k)
	if city.people: for p in city.people.people: if FriendRoster.safe(p): friends.append(p)


## Nothing stays on one of Otto's friends, nor right beside them: it rolls away again.
func keep_off(b: RumbleBit) -> void:
	for q: Variant in friends:
		if not is_instance_valid(q): continue
		var p: Person = q; var d := b.global_position - p.global_position; if absf(d.y - 0.8) > 1.5 or d.x * d.x + d.z * d.z > ROOM * ROOM: continue
		d.y = 0.0; var n := d.normalized() if d.length_squared() > 0.0004 else p.facing(); if b.linear_velocity.dot(n) < 1.3: b.sleeping = false; b.linear_velocity += (n * 1.5 + Vector3.UP * 0.5)


# ---- those who sit there -------------------------------------------------------------------------------------------------
## Does one of Otto's friends sit there, or lean on it? Then it stays where it is.
func minds(th: DressCells.Thing) -> bool:
	for i in th.seats: var by: Variant = _seat(i).get("by"); if by is Person and FriendRoster.safe(by): return true
	return friends.any(func(p: Variant) -> bool: return is_instance_valid(p) and Vector2(p.global_position.x - th.mid.x, p.global_position.z - th.mid.z).length() < 0.7 + minf(th.half.x, th.half.z) and absf(p.global_position.y - th.mid.y) < 2.0)
## Is that place one of its seats?
func _sits(th: DressCells.Thing, p: Vector3, r2: float) -> bool:
	for i in th.seats: if (all.cells.seats[i][0] as Vector3).distance_squared_to(p) < r2: return true
	return false
func _seat(i: int) -> Dictionary:
	if city.people == null: return {}
	if _book.is_empty(): for list: Array in city.people.places.values() + [city.people.stays]: for s: Dictionary in list: _book[Vector3i((s.at as Vector3) * 4.0)] = s
	return _book.get(Vector3i((all.cells.seats[i][0] as Vector3) * 4.0), {})


## It has come loose: whoever of the town sits there jumps up, nobody else sits down, and nobody can ask it anything.
func rise(f: Rumble.Fallen) -> void:
	for i in f.thing.seats:
		var s := _seat(i); if s.is_empty(): continue
		var by: Variant = s.get("by"); if by is MuseCitizen: _up(by, f); by = s.get("by")
		if by == null: s.by = all; f.seats.append(s)
	if f.push.size() or f.who and is_instance_valid(f.who) and is_instance_valid(f.who.city_car) and absf(f.who.city_car.speed) > 4.0: for h in _sitting(f): _hop(h, f)
	_steam(f.thing, false); var talk: NibbleTalk = city.fun.talk if city.fun else null; if talk == null: return
	var m := f.thing.mid; var c := talk._cell(m); var wide := maxf(f.thing.half.x, f.thing.half.z)
	for i in range(-1, 2): for j in range(-1, 2): for t: NibbleTalk.Thing in talk._grid.get(c + Vector2i(i, j), []):
		if t.far < 0.0 or absf(t.at.y - m.y) > 2.0: continue
		if t.kind == "seat":
			if not _sits(f.thing, t.at, 0.04): continue
		elif not _is(f.kind.name, t.kind) or Vector2(t.at.x - m.x, t.at.z - m.z).length() > wide * 1.15 + 0.3: continue
		f.talk.append([t, t.far]); t.far = -1.0
static func _is(thing: String, kind: String) -> bool:
	match kind:
		"bin": return thing.contains("trashcan") or thing.begins_with("wheelie")
		"bags": return thing.begins_with("bags_")
		"hydrant": return thing.begins_with("hydrant")
		"post": return thing == "post_a" or thing == "post_b"
	return thing == kind
## What people talk about when that goes over.
func _about(thing: String) -> String:
	if all._r.randf() < 0.25: return "stand"
	if thing == "post_a" or thing == "post_b": return "post"
	if thing == "show_music": return "piano"
	if thing == "cheese_wheels": return "cheese"
	if thing.begins_with("stall_") or thing.begins_with("cart_") or thing == "show_fruit": return "market"
	return "stand"


## What steams on a cart (sausages, coffee) does not go on steaming above an empty place.
func _steam(th: DressCells.Thing, on: bool) -> void:
	if city.fun == null or city.fun.life == null or not (th.kind.begins_with("cart_") or th.kind == "coffee_van"): return
	var list: Array = city.fun.plan.steam; var mm: MultiMesh = city.fun.life.steam.multimesh; var each := mm.instance_count / maxi(list.size(), 1)
	for i in list.size(): var p: Array = list[i]; if Vector2(p[0] - th.at.origin.x, p[2] - th.at.origin.z).length() < 1.2: for k in each: mm.set_instance_transform(i * each + k, Transform3D(Basis(), Vector3(p[0], float(p[1]) if on else -300.0, p[2])))


## To the side, out of its way, wherever there is room: [that way, how many metres].
func _side(p: Vector3, f: Rumble.Fallen, face: Vector3) -> Array:
	var from := f.thing.mid; var way := Vector3.ZERO
	if f.push.size(): from = f.push[0]
	elif f.who and is_instance_valid(f.who): from = f.who.global_position; way = (f.who.city_car.velocity if is_instance_valid(f.who.city_car) else f.who.velocity) * Vector3(1, 0, 1)
	var off := (p - from) * Vector3(1, 0, 1); way = way.normalized(); off -= way * off.dot(way); var side := off.normalized() if off.length() > 0.08 else way.cross(Vector3.UP) if way != Vector3.ZERO else face
	var best := side; var far := 0.0; var space := get_world_3d().direct_space_state
	for go: Vector3 in [side, (side + way * 0.9).normalized(), (side - way * 0.9).normalized(), -side]:
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.7, p + Vector3.UP * 0.7 + go * 2.0, 1)); var free := 2.0 if r.is_empty() else p.distance_to(r.position) - 0.6
		if free > far + 0.25: far = free; best = go
		if far >= 2.0: break
	return [best, far, from]
## Up they get, and away from there; and then a word about it.
func _up(p: MuseCitizen, f: Rumble.Fallen) -> void:
	if p.state != Person.SIT: p.let_go(); return
	p._leave_chair(); var q := _side(p.global_position, f, p.facing()); var from: Vector3 = q[2]
	p._v = (q[0] as Vector3) * clampf((float(q[1]) - 0.3) * 4.4, 0.6, 7.2); p.yaw = atan2(from.x - p.global_position.x, from.z - p.global_position.z); p.collision_layer = 8; p._quiet = 3.0; p._go(Person.DODGE, 0.75); p.play("scared", 0.08, 1.6); p.say(line("bench" if f.kind.name.contains("bench") else "table"), 2.6)
## A player who sits there and whom somebody drives at, or beside whom something bursts: with both feet, over whatever comes, to the side.
func _hop(h: Human, f: Rumble.Fallen) -> void:
	h.stand_up(); var q := _side(h.global_position, f, h.global_basis.z); h.flung((q[0] as Vector3) * clampf((float(q[1]) - 0.2) * 3.0, 0.5, 5.0) + Vector3.UP * 5.6); Sfx.play("loose_cloth", h.global_position, -6.0, 1.3); if city.fun: city.fun.tell(h, line("up"), 2.4)
	for i in f.thing.seats: var s := _seat(i); if not s.is_empty() and s.get("by") == null: s.by = all; f.seats.append(s)


## The players who sit there, but not whoever has done it.
func _sitting(f: Rumble.Fallen) -> Array[Human]:
	var out: Array[Human] = []; for h: Human in Human.all: if h.state == Human.SIT and is_instance_valid(h.chair) and h != f.who and _sits(f.thing, h.chair.global_position, 0.12): out.append(h)
	return out


## It has been hit: whoever still sits there hops off it. Whoever stands near has an opinion.
func hit(f: Rumble.Fallen, at: Vector3) -> void:
	for h in _sitting(f): _hop(h, f)
	if f.kind.out.size() and f.kind.out[0] == "rubbish" and _t - _came > PAUSE and all._r.randf() < LIVED: _came = _t; f.guest = _somebody()
	if city.people == null or _t - _said < 2.2: return
	var near: MuseCitizen = null; var far := 9.0
	for p: Person in city.people.people: if p is MuseCitizen and not p.lost and p.state in [Person.STROLL, Person.PAUSE] and p._said <= 0.0: var d := p.global_position.distance_to(at); if d < far and d > 2.0: far = d; near = p
	if near == null: return
	_said = _t; near.say(line(_about(f.kind.name)), 2.8); if near.state == Person.PAUSE: near._go(Person.WATCH, 2.6); near.play("argue" if all._r.randf() < 0.5 else "laugh", 0.3)
func _somebody() -> String:
	var n := 0; for k: String in GUESTS: n += int(GUESTS[k])
	n = all._r.randi() % n
	for k: String in GUESTS: n -= int(GUESTS[k]); if n < 0: return k
	return "cat"


## It stands there again: one can sit down, and ask it things.
func settle(f: Rumble.Fallen) -> void:
	_steam(f.thing, true)
	for s in f.seats: if s.get("by") is Rumble: s.by = null
	for t: Array in f.talk: t[0].far = t[1]
	f.seats.clear(); f.talk.clear()


# ---- those who live there ------------------------------------------------------------------------------------------------
func come_out(kind: String, at: Vector3, away: Vector3, h: Human, look := Transform3D(), part: RumbleParts.Part = null) -> RumbleGuest:
	guests.assign(guests.filter(func(g: Variant) -> bool: return is_instance_valid(g) and not g.is_queued_for_deletion())); if guests.size() >= 5: return null
	var g := RumbleGuest.new(); add_child(g); g.begin(kind, at, away, h, look, part, all._r); guests.append(g); if part == null and h and city.fun: city.fun.tell(h, line(kind), 3.6)
	return g
func everybody_home() -> void:
	for g: Variant in guests: if is_instance_valid(g): g.queue_free()
	guests.clear()
