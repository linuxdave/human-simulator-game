class_name FriendRole extends Node
## What one of the friends does with whoever comes to them. The six are in role_*.gd; FriendShops runs them.
const REACH := 2.4				# metres from the friend: there the button is theirs
const COLOR := [Color(0.36, 0.66, 1.0), Color(1.0, 0.56, 0.20)]		# the two players
const WHO := ["Blue", "Orange"]
var shops: FriendShops
var id := ""
var acts: Array[Act] = []
var _flying: Array[Dictionary] = []
var _words: Array[Dictionary] = []
var _swarms: Array[Dictionary] = []


## Something that happens bit by bit: at which moment what. Nobody waits for anything here, so whoever leaves in the middle can simply be left out of it.
class Act extends RefCounted:
	var human: Human
	var t := 0.0
	var todo: Array = []
	func at(when: float, what: Callable) -> Act: todo.append([when, what]); return self
	func run(dt: float) -> bool:
		t += dt; while not todo.is_empty() and t >= float(todo[0][0]): var q: Array = todo.pop_front(); (q[1] as Callable).call()
		return not todo.is_empty()


func act(h: Human) -> Act: var a := Act.new(); a.human = h; acts.append(a); return a
## Is that somebody who is playing just now? A second player who has left is still there somewhere, unseen, and nothing must go on with them.
static func plays(h: Variant) -> bool: return is_instance_valid(h) and Human.all.has(h)
func acting(h: Human) -> bool: return acts.any(func(a: Act) -> bool: return a.human == h)
func keeper() -> FriendKeeper: return shops.keepers.get(id)
func room() -> NibbleShops.Room: return shops.rooms.get(id)
func at(x: float, y: float, z: float) -> Vector3: return room().global_transform * Vector3(x, y, z)
func world() -> Node3D: return shops.fun.main.world
func within(h: Human, far: float) -> bool: return is_instance_valid(h) and h.global_position.distance_to(keeper().global_position) < far
func tell(h: Human, line: String, secs := 3.4) -> void: shops.fun.tell(h, FriendKeeper.named(line), secs)
func note(who: int, line: String) -> void: if shops.fun.main.playing: shops.fun.main.ui.note(who, line)
func piece(n: String, moves := true) -> MeshInstance3D: return NibbleShops.picture(NibbleFun.mesh("fr_" + n), moves)


func setup() -> void: pass
## What the button would do for them just now, or "". Whoever stands right at one of the toys in the room keeps the toy.
func offer(h: Human) -> String:
	if h.state != Human.WALK or acting(h): return ""
	var far := h.global_position.distance_to(keeper().global_position); if far > REACH: return ""
	var toy := shops.fun.talk.reach(h); if toy and toy.kind != "seat" and not ours(toy) and toy.at.distance_to(h.global_position) < 1.35 and _towards(h, toy.at) < minf(0.45, _towards(h, keeper().global_position) - 0.45): return ""
	return ask(h)
## How near something is on the ground, and nearer still if one looks at it: with the machine before one's nose and the friend beside one, the button means the machine.
func _towards(h: Human, p: Vector3) -> float: var d := p - h.global_position; d.y = 0.0; var far := d.length(); return far - 0.45 * d.dot(h.facing()) / maxf(far, 0.05)
## Toys that belong to the friend's own game.
func ours(_t: NibbleTalk.Thing) -> bool: return false
func ask(_h: Human) -> String: return "Say hello to " + FriendRoster.called(id)
func start(_h: Human) -> void: pass
## Every moment, as long as somebody is near the shop or something is still going on.
func tick(_dt: float) -> void: pass
func frame(_dt: float) -> void: pass
## Is anything of theirs still under way, even if the game is over?
func moving() -> bool: return going() or not _swarms.is_empty() or not _flying.is_empty() or not _words.is_empty()
func going() -> bool: return not acts.is_empty()
## Has that player something to do for them just now, somewhere in the city?
func has_plans(_h: Human) -> bool: return false
## That player is not in the game any more: nothing of it may stay on them.
func gone(_who: int) -> void: pass
## The room has been fetched, and is let go again because everybody is far away.
func open() -> void: pass
func shut() -> void: acts.clear(); _drop_all()
## Where the map of that player should point, if this is what they are at: {"pos", "label"} or nothing.
func target(_who: int) -> Dictionary: return {}
func save_data() -> Variant: return null
func load_data(_d: Variant) -> void: pass
static func whole(v: Variant, most := 1000000) -> int: return clampi(int(v), 0, most) if (v is float or v is int) and is_finite(v) else 0
static func real(v: Variant, most := 1000000.0) -> float: return clampf(float(v), 0.0, most) if (v is float or v is int) and is_finite(v) else 0.0
static func pair(v: Variant, most := 1000000) -> Array[int]:
	var a: Array[int] = [0, 0]; for i in 2: a[i] = whole(v[i], most) if v is Array and v.size() > i else 0
	return a


func run(dt: float) -> void:
	for a: Act in acts.duplicate(): if not plays(a.human) or not a.run(dt): acts.erase(a)
	tick(dt)
## What flies through the air, and words that float up. Everything ends by itself.
func move(dt: float) -> void:
	for f: Dictionary in _flying.duplicate():
		f.t += dt; var u := clampf(float(f.t) / float(f.secs), 0.0, 1.0); if not is_instance_valid(f.node): _flying.erase(f); continue
		var b: Vector3 = (f.to as Callable).call(); f.node.global_position = (f.from as Vector3).lerp(b, u) + Vector3.UP * float(f.high) * 4.0 * u * (1.0 - u); f.node.rotate(Vector3(0.3, 1.0, 0.2).normalized(), float(f.spin) * dt)
		if u >= 1.0: _flying.erase(f); f.node.queue_free(); if (f.done as Callable).is_valid(): (f.done as Callable).call()
	for w: Dictionary in _words.duplicate():
		w.t += dt; if not is_instance_valid(w.node): _words.erase(w); continue
		var u := float(w.t) / float(w.secs); w.node.position.y += dt * 1.1 * (1.0 - u * 0.6); w.node.modulate.a = clampf((1.0 - u) * 2.5, 0.0, 1.0); w.node.outline_modulate.a = w.node.modulate.a; w.node.scale = Vector3.ONE * (1.0 + 0.45 * maxf(0.0, 1.0 - float(w.t) * 7.0)); if u >= 1.0: _words.erase(w); w.node.queue_free()
	for s: Dictionary in _swarms.duplicate():
		s.t += dt; if float(s.t) >= float(s.secs) or s.own and (not plays(s.who)): _swarms.erase(s); _free(s.all); continue
		for i in s.all.size(): if is_instance_valid(s.all[i]): (s.where as Callable).call(i, float(s.t), s.all[i])
	frame(dt)
## Many things at once, each of which knows where it has to be at any moment: where(number, seconds, node). With who, it ends when they are gone.
func swarm(all: Array[Node3D], secs: float, where: Callable, who: Human = null) -> void:
	for i in all.size(): all[i].physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; if not all[i].is_inside_tree(): world().add_child(all[i])
	for i in all.size(): where.call(i, 0.0, all[i])
	_swarms.append({ "all": all, "secs": secs, "where": where, "who": who, "own": who != null, "t": 0.0 })
func _free(a: Array) -> void: for n: Variant in a: if is_instance_valid(n): n.queue_free()
## Sends a thing in an arc to wherever that is by then; when it is there it is gone, and something happens.
func fly(n: Node3D, from: Vector3, to: Callable, secs: float, high := 0.4, done := Callable(), spin := 7.0) -> void:
	if not n.is_inside_tree(): world().add_child(n)
	n.global_position = from; _flying.append({ "node": n, "from": from, "to": to, "secs": secs, "high": high, "done": done, "spin": spin, "t": 0.0 })
## A word that floats up from a place in the world, for everybody to see.
func word(t: String, p: Vector3, color := Color.WHITE, size := 1.0, secs := 1.5) -> void: var l := Beast.label(); l.text = t; l.modulate = color; l.pixel_size *= size; l.no_depth_test = true; l.visibility_range_end = 60.0; world().add_child(l); l.global_position = p; _words.append({ "node": l, "t": 0.0, "secs": secs })
func _drop_all() -> void:
	for f: Dictionary in _flying + _words: if is_instance_valid(f.node): f.node.queue_free()
	for s: Dictionary in _swarms: _free(s.all)
	_flying.clear(); _words.clear(); _swarms.clear()
func _exit_tree() -> void: _drop_all()
## A sign with a few big letters in the light of the room.
static func label(t: String, size: float, color: Color) -> Label3D: var l := Label3D.new(); l.set_meta("for", "score"); l.font = load("res://assets/ui/fredoka.woff2"); l.font_size = 96; l.outline_size = 0; l.pixel_size = size / 96.0; l.modulate = color; l.text = t; l.layers = NibbleShops.LAYER; l.visibility_range_end = 26.0; l.shaded = false; return l
