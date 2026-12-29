class_name Deep extends Node3D
## Out where the bay gets deep there is something very large, and it is always hungry. It leaves people on ships and near the shore alone.
## It is not dangerous. It only swallows people, and it never likes the taste.

const HOMES := [Vector3(40, 10, 175), Vector3(594, 12, 135), Vector3(330, -420, 135), Vector3(-520,-490,335), Vector3(-400,-60,240), Vector3(-345,120,215)]		# home waters, where nothing ever happens: middle x, middle z, and how far they reach
const BRIDGE := 45.0			# along the bridge to the city it is home waters too, this far to either side: steps lead up from the water at its piers
const SHORE := 45.0				# what the module calls the least distance from the shore: exactly at the edge of home waters
const ROOM := 55.0				# how much further out one can swim before the sea carries one back
const FAR := 70.0				# the other player is not left alone further away than this
const FOAM := 16.0				# as far as the foam flies when it comes up, and a little further
const CARRY := 3.5				# as fast as the swell carries the others out of it, at most
var main: Main
var world: World
var hunts := {}					# player -> Hunt
var belly: Belly
var letters: Letters
var shores: Array[Transform3D] = []
var _excuses: Array


func setup(m: Main) -> void:
	main = m; world = m.world; world.deep = self; var d := Data.read("deep"); _excuses = d.excuses
	for s: Array in d.shores: if world.here(s[0], s[1]): shores.append(Transform3D(Basis(Vector3.UP, deg_to_rad(s[2])), main._floor(s[0], s[1])))
	belly = Belly.new(); belly.name = "Belly"; add_child(belly); belly.setup(self); letters = Letters.new(); letters.name = "Letters"; add_child(letters); letters.setup(self); var line := Buoys.new(); line.name = "Buoys"; world.add_child(line); line.setup(world); _mind()


func awake() -> bool: return Save.state.settings.get("deep", "awake") == "awake"
func hunt(h: Human) -> Hunt: return hunts.get(h.player) if h else null
## Swallowed, or on the way in or out.
func away(h: Human) -> bool: var q := hunt(h); return q != null and q.away()
func fate(h: Human) -> StringName: var q := hunt(h); return q.fate if q else &""
func inside(h: Human) -> bool: var q := hunt(h); return q != null and q.inside()
## Something has its eye on them, or they are inside it already.
func hunted(h: Human) -> bool: var q := hunt(h); return q != null and (q.noticed() or q.away())
## Somebody else is being hunted just now. It is a large animal, but it does one thing at a time.
func stage_taken(by: Hunt) -> bool: return hunts.values().any(func(q: Hunt) -> bool: return q != by and q.on_stage())


## How far a spot is outside home waters. Less than nothing: inside them.
static func beyond(p: Vector3) -> float:
	var least := INF; for c: Vector3 in HOMES: least = minf(least, Vector2(p.x - c.x, p.z - c.y).length() - c.z)
	return minf(least, MuseBridge.distance_to_path(p) - BRIDGE)
## The same with a direction: the way out, from the nearest home waters. Nothing inside them.
static func out_of(p: Vector3) -> Vector2:
	var out := Vector2(1e6, 0); for c: Vector3 in HOMES: var d := Vector2(p.x - c.x, p.z - c.y); d = d.normalized() * maxf(d.length() - c.z, 0.0); if d.length() < out.length(): out = d
	var q := MuseBridge.closest(p); var from := Vector2(p.x - q.x, p.z - q.z); from = from.normalized() * maxf(from.length() - BRIDGE, 0.0)
	return from if from.length() < out.length() else out
## A deck as if it lay still: only where it is and which way it points.
static func level(d: Deck) -> Transform3D: return Transform3D(Basis(Vector3.UP, d.global_rotation.y), d.global_position)


## How far out of home waters somebody may swim before the sea carries them back. Whoever has fallen off a ship is carried along at once, as ever, so that they can climb back.
func leeway(h: Human) -> float:
	var q := hunt(h); if q == null or not awake(): return 0.0
	if q.noticed(): return INF
	if main.giants and main.giants.reserves_lane(h): return 145.0
	return 0.0 if main.ship and main.ship.state != Ship.MOORED and main.ship.global_position.distance_to(h.global_position) < 24.0 else ROOM


func water(p: Vector3) -> Dictionary:
	if holds(p) or Unplace.holds(p): return { "zone": "shallow", "level": world.surface(p), "depth": 1.0, "offshore": 0.0 }
	var deep := world.terrain.sea - world.bed(p); var d := beyond(p)
	if MuseCityConfig.is_bridge_safe(p.x,p.z): return {"zone":"shallow","level":world.terrain.sea,"depth":maxf(deep,0.0),"offshore":0.0}
	return { "zone": "land" if deep <= 0.0 else "deep" if d > 0.0 and deep > 4.5 else "shallow", "level": world.terrain.sea, "depth": deep, "offshore": SHORE + d }


## Not up through the ship, and not up through Mildred.
func room_for_it(h: Human) -> bool: return nothing_at(h.global_position)
func nothing_at(p: Vector3, but: Deck = null) -> bool:
	if main.ship and main.ship != but: var q := main.ship.global_transform.affine_inverse() * p; if Vector2(maxf(absf(q.x) - 2.6, 0.0), maxf(absf(q.z - 0.7) - 11.0, 0.0)).length() < 14.0: return false
	if main.whale and main.whale != but and Vector2(main.whale.global_position.x - p.x, main.whale.global_position.z - p.z).length() < 24.0: return false
	for q: Dictionary in [world.plan.pier, world.plan.jetty]: var a := deg_to_rad(q.yaw); var d := Vector2(p.x - q.at[0], p.z - q.at[2]); var way := Vector2(sin(a), cos(a)); if d.distance_to(way * clampf(d.dot(way), 0.0, float(q.length))) < 13.0: return false
	return true


## Neither the ship nor Mildred is in the way of somebody who looks over there.
func in_view(from: Vector3, to: Vector3, but: Deck = null) -> bool:
	for i in range(2, 20):
		var p := from.lerp(to, i / 20.0); if main.ship and main.ship != but: var q := main.ship.global_transform.affine_inverse() * p; if absf(q.x) < 7.0 and q.z > -15.0 and q.z < 18.0: return false
		if main.whale and main.whale != but and Vector2(main.whale.global_position.x - p.x, main.whale.global_position.z - p.z).length() < 11.0: return false
	return true


## Whoever comes along: the pets that follow this player.
func friends(h: Human) -> Array: return main.pets.values().filter(func(p: Pet) -> bool: return p.following and p.human == h and p.visible)


# ---- inside --------------------------------------------------------------------------------------------------------------
func holds(p: Vector3) -> bool: return p.y > Belly.LOW and p.y < Unplace.LOW
func surface(p: Vector3) -> float: return belly.surface(p)
func bed(p: Vector3) -> float: return belly.bed(p)
func astray(p: Vector3) -> bool: return holds(p) and belly.astray(p)


# ---- where they end up ---------------------------------------------------------------------------------------------------
func _nearest(p: Vector3) -> Transform3D:
	var best := Transform3D(Basis(), main._on_ground(Main.START_AT.x, Main.START_AT.z)); var far := INF; for s in shores: var d := Vector2(s.origin.x - p.x, s.origin.z - p.z).length_squared(); if d < far: far = d; best = s
	return best
## The beach that is nearest to where it happened. The game remembers this place when somebody leaves in the middle of it.
func shore_for(h: Human) -> Vector3: var q := hunt(h); return _nearest(q.site if q and q.away() else h.global_position).origin


## Where somebody comes out again: on the beach, but never far from the other one. { at, and perhaps deck, sky or drains }
func landing(h: Human) -> Dictionary:
	var q := hunt(h); var site: Vector3 = q.site if q and q.away() else h.global_position; var o := main.duo.human(1 - h.player) if main.duo.on() else null; if o and away(o): o = null
	if main.drains and main.drains.inside: return { "at": _nearest(site), "drains": true }
	if o == null: return { "at": _nearest(site) }
	var beach := _nearest(o.global_position); if Vector2(beach.origin.x - o.global_position.x, beach.origin.z - o.global_position.z).length() < FAR or o.state in [Human.SWIM, Human.PREY]: return { "at": beach }
	var deck: Deck = o.ship if o.ship else o.aboard; if deck: return { "at": on_deck(deck, h), "deck": deck }
	return { "at": _beside(o), "sky": true }


func on_deck(d: Deck, h: Human) -> Transform3D: return Transform3D(Basis(Vector3.UP, d.global_rotation.y + PI / 2.0), d.global_transform * place_on(d, h))
## Between the hatch and the rail, and not on somebody's toes. As seen from the deck, which may be under way.
func place_on(d: Deck, h: Human) -> Vector3:
	var list: Array[Vector3] = []; var w := Ship._v(Ship.spec.waist) + Vector3.UP * 0.05
	if d is Ship: list.assign([Vector3(0.95, w.y, 0.2), Vector3(-0.95, w.y, 0.2), w, Vector3(-w.x, w.y, w.z)])
	else: list.assign(range(3).map(func(i: int) -> Vector3: return d.global_transform.affine_inverse() * d.berth_for(i)))
	for p in list: if Human.all.all(func(o: Human) -> bool: return o == h or (d.global_transform * p).distance_to(o.global_position) > 1.1): return p
	return list[0]


## Dry and flat ground under the open sky, a few steps from somebody.
func _beside(o: Human) -> Transform3D:
	var p := o.global_position; for far: float in [6.0, 9.0, 13.0, 4.0, 18.0]:
		for i in 12:
			var a := o.heading + 0.4 + i * TAU / 12.0; var x := p.x + sin(a) * far; var z := p.z + cos(a) * far; var f: Vector3 = main._floor(x, z); if f.y < world.terrain.sea + 0.5 or absf(f.y - p.y) > 3.0: continue
			var top := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, f.y + 60.0, z), Vector3(x, f.y - 0.5, z), 1)); if not top.is_empty() and absf(top.position.y - f.y) < 0.2 and top.normal.y > 0.85: return Transform3D(Basis(Vector3.UP, a + PI), f)
	return Transform3D(Basis(Vector3.UP, o.heading), p + Vector3.UP * 0.1)


## The other one has gone down into the drains meanwhile, so that is where they come out: it was the nearest hole.
func down_the_drain(q: Hunt, list: Array) -> void:
	var h := q.h; var d := main.drains.plan; h.put(Vector3(d.drop[0], d.drop[1], d.drop[2]), PI / 2.0); h.camera.cut(); h.velocity = Vector3.DOWN * 7.0
	for n: Node3D in list: if n is Prop: n.global_position = Vector3(d.drop[0], float(d.drop[1]) + 1.5, d.drop[2]); n.linear_velocity = Vector3.DOWN * 5.0; n.reset_physics_interpolation()
	main.ui.open_curtain(h.player); main.ui.tell(h.player, "He spat you down a drain. It happens."); _out({ "outcome": &"washed_ashore", "at": h.global_transform }, q)


## Called off: company catches up by itself, and things go back to where they belong.
func send_home(_h: Human, list: Array) -> void: for n: Node3D in list: if n is Prop: n.back()


## One player less.
func leave(h: Human) -> void: var q := hunt(h); if q: q.quit()


## A second player joins in while the first is not to be found on the lawn: they turn up in the same place, or wait on the beach.
func join(guest: Human, h: Human) -> void:
	_mind(); if inside(h): hunt(guest).drop_in()
	else: guest.put(shore_for(h), h.heading)


## Somebody is put somewhere else in the middle of it. Then it has not happened.
func put_elsewhere(h: Human, at: Vector3) -> void: var q := hunt(h); if q and q.away() and not (q.inside() and holds(at)): q.quit()


# ---- all the time ----------------------------------------------------------------------------------------------------------
## Everybody who plays has a hunt of their own, and whoever stops playing takes theirs along.
func _mind() -> void:
	for h in Human.all: if not hunts.has(h.player): var q := Hunt.new(); hunts[h.player] = q; q.setup(self, h); q.finished.connect(_out.bind(q)); q.phase_changed.connect(_phase.bind(q)); q.cue.connect(_noise)
	for i: int in hunts.keys(): var q: Hunt = hunts[i]; if not Human.all.has(q.h): q.quit(); hunts.erase(i); q.queue_free()


func _physics_process(dt: float) -> void:
	_mind(); if main.drains and main.drains.inside: for q: Hunt in hunts.values(): if q.is_showing(): q.below()
	for q: Hunt in hunts.values(): if q.get_phase() in [&"hush", &"rise"]: _swell(q, dt)


## So much water has to go somewhere. Whoever else swims there is carried out of the way of the foam by it, and nothing else happens to them.
## It begins before there is anything to see, and goes on evenly until the foam no longer reaches them. Its ring would run right under their camera,
## which hangs low over the water, and the open mouth past it: light and dark three and four times in a second. And nobody is carried faster than they have to be, for the crests of the ordinary waves run by under them as well.
func _swell(q: Hunt, dt: float) -> void:
	var at := q.h.global_position if q.noticed() else q.site; var left := maxf((1.0 - q.get_dread()) * q.omen_seconds * 0.8 + 1.0 - (q._show.t if q._show else 0.0), 0.35)		# seconds until the foam comes
	for o in Human.all: if o != q.h and o.state == Human.SWIM and not holds(o.global_position): var d := o.global_position - at; d.y = 0.0; var out := d.normalized() if d.length() > 0.3 else Vector3.RIGHT; var need := minf((FOAM - d.length()) / left, CARRY); if d.length() < FOAM: o.velocity += out * clampf(need - o.velocity.dot(out), 0.0, 30.0 * dt)


## And whoever is near looks on. With their back to it, their camera would hang right over the place where it comes up, and the swell, the foam and the open mouth would go through the middle of the picture:
## dark, light, dark and light again within a second. So shortly before that it turns round, as far as it has to and no further.
func look_on(q: Hunt) -> void:
	var at := q.h.global_position if q.noticed() else q.site
	for o in Human.all: if o != q.h and not holds(o.global_position) and is_instance_valid(o.camera) and Vector2(at.x - o.global_position.x, at.z - o.global_position.z).length() < FOAM + o.camera._arm: o.camera.face(at)


func dress() -> void:
	belly.dress(); for q: Hunt in hunts.values(): q.dress()
func fineness() -> int: return { "low": 0, "medium": 1, "high": 2, "ultra": 3 }.get(Quality.level, 2)


## The sharks notice it first, and have just remembered something.
func _phase(p: StringName, q: Hunt) -> void:
	var from := q.h.global_position
	if p == &"glimmer": Sfx.play("moan", from + Vector3(0, -30, 0), -4.0)
	elif p == &"fin": Sfx.play("moan", from + Vector3(0, -22, 0), -2.0, 0.86)
	elif p == &"hush": Sfx.play("growl", from)
	if p == &"glimmer" and main.sea: for b in main.sea.beasts: if b.rider == null and b.global_position.distance_to(q.h.global_position) < 45.0: b.say(_excuses[randi() % _excuses.size()], 3.4)


func _noise(id: StringName, at: Vector3, strength: float) -> void: if id != &"rise": Sfx.play(id, at, linear_to_db(clampf(strength, 0.1, 1.0)) * 0.5)


func _out(result: Dictionary, q: Hunt) -> void:
	if main.duo.on(): main.duo.apart = true		# they find each other by themselves
	if result.outcome == &"aborted": return
	Save.state.stats.spat = int(Save.state.stats.get("spat", 0)) + 1; Save.touch(); belly.reward(q)
