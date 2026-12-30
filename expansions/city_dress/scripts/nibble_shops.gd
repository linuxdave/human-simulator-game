class_name NibbleShops extends Node3D
## The twelve shops one can walk into (data/city_dress/inside.json; built by tools/city_dress/pieces_inside.py). What one bumps into in them is always there. What one sees is fetched when somebody comes near and let go when everybody has left, for such a room weighs as much as a street.

const COME := 130.0					# metres from which a room is fetched
const GO := 185.0					# and beyond which it is let go
const SEEN := 98.0
const LAYER := 1 << 12				# the rooms are drawn on a layer of their own: the lamp in them is for whoever walks in, they are as bright as they were painted
const DO := ["look", "talk", "listen", "phone", "look", "listen"]		# what somebody behind a counter does all day
const MINUTE := 60.0				# so long one keeps what one has tried on
const ICE := Vector2(0.455, 0.865)	# how far the puck gets
static var _in := {}
var fun: NibbleFun
var rooms: Array[Room] = []
var _t := 0.0
var _tick := 0
var _on := 0.0						# how much it is night
var _tried := {}					# player -> [until when, slot, what]
var _bubbles := {}					# player -> { node, t }
var _soft := {}						# player -> when the bear may throw them again


class Room extends Node3D:
	var kind := ""
	var trade := ""
	var wide := 0.0
	var deep := 0.0
	var facts: Dictionary
	var words: Dictionary
	var look: MeshInstance3D
	var toys := {}					# what moves in there: name -> [nodes]
	var home := {}					# node -> where it belongs
	var lamp: OmniLight3D
	var mirror: ReflectionProbe		# what shines in there shows the room, not the sky
	var taken := -9.0				# and how much night it was when that was looked at last
	var asked := false
	var been := {}					# player -> when they were in here last
	var m := {}						# how everything that moves is moving
	func path() -> String: return "res://assets/city_dress/pieces/%s.res" % kind
	## In the room, and not only under its awning.
	func holds(p: Vector3) -> bool: var q := global_transform.affine_inverse() * p; return absf(q.x) < wide * 0.5 and q.z < -0.45 and q.z > -deep and q.y > -0.5 and q.y < 3.6


func setup(f: NibbleFun) -> void:
	fun = f; var said: Dictionary = Data.read("city_dress/hand").shops
	for b in fun.gen.blocks:
		for h: Dictionary in b.ring.houses: if h.has("inside"): _room(h, b.global_transform * (h.fronts[0].at as Transform3D), said)
	process_priority = 20


func _room(h: Dictionary, at_: Transform3D, said: Dictionary) -> void:
	var r := Room.new(); r.kind = h.inside; r.trade = r.kind.trim_prefix("in_"); r.name = r.kind.to_pascal_case(); r.transform = at_; r.wide = h.fronts[0].real; r.deep = h.deep; r.facts = DressCells.facts(r.kind); r.words = said[r.trade]; add_child(r); rooms.append(r)
	var body := StaticBody3D.new(); body.name = "Solid"; body.collision_layer = 1; body.collision_mask = 0; r.add_child(body); for s: Array in r.facts.solid: var c := CollisionShape3D.new(); c.transform = s[0]; c.shape = s[1]; body.add_child(c)
	r.lamp = OmniLight3D.new(); r.lamp.position = Vector3(0, 2.75, -r.deep * 0.5); r.lamp.omni_range = r.deep * 0.5 + 3.5; r.lamp.light_color = Color(1.0, 0.86, 0.66); r.lamp.light_cull_mask = 0xFFFFF & ~LAYER; r.lamp.shadow_enabled = false; r.lamp.light_bake_mode = Light3D.BAKE_DISABLED; r.lamp.distance_fade_enabled = true; r.lamp.distance_fade_begin = 45.0; r.lamp.distance_fade_length = 12.0; r.lamp.visible = false; r.add_child(r.lamp)
	for q: Array in r.facts.spots:
		var at := r.transform * Vector3(q[1], q[2], q[3]); var yaw := r.basis.get_euler().y + float(q[4]); if not String(q[0]).begins_with("@"): fun.talk_later.append([q[0], at, yaw])
		elif String(q[0]) == "@toy_gummy": _gummy(r, Vector3(q[1], q[2], q[3]), q[4])
	if fun.crowd == null: return
	var i := 0
	if not FriendShops.keeps(r.trade): for q: Array in r.facts.posts: var s := fun.crowd._place(r.transform, Vector3(q[0], 0.012, q[2]), Vector3(sin(float(q[3])), 0, cos(float(q[3]))), Vector3(q[0], 0.012, q[2]), true); s["do"] = DO; s["own"] = r.words.keeper; s["keep"] = true
	for q: Array in r.facts.seats: i += 1; if i % 3 == 1 and r.trade in ["barber", "bakery", "laundry"]: fun.crowd._place(r.transform, q[0], q[1], q[2], true)		# a customer


func seats() -> Array:
	var a := []; for r in rooms: for q: Array in r.facts.seats: a.append([r.transform * (q[0] as Vector3), r.basis * (q[1] as Vector3), r.transform * (q[2] as Vector3)])
	return a
func room_of(p: Vector3) -> Room:
	for r in rooms: if r.holds(p): return r
	return null
func shop(trade: String) -> Room:
	for r in rooms: if r.trade == trade: return r
	return null


# ---- to be seen ----------------------------------------------------------------------------------------------------------
## The materials of what lies in the shop windows, only that these shops have their lamps on by day as well.
static func paint(part: String, moves := false) -> ShaderMaterial:
	var key := part + (" moves" if moves else ""); if not _in.has(key): var m: ShaderMaterial = DressCells.material(part, true).duplicate(); m.set_shader_parameter("room", 1.0); m.set_shader_parameter("dirt", 0.0 if moves else 0.12); _in[key] = m
	return _in[key]
static func forget() -> void: _in.clear()
static func picture(m: ArrayMesh, moves := false) -> MeshInstance3D:
	var g := MeshInstance3D.new(); g.mesh = m; g.layers = LAYER; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 30.0 if moves else SEEN; for i in m.get_surface_count(): g.set_surface_override_material(i, paint(m.surface_get_name(i), moves))
	if moves: g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return g


func _fetch(r: Room) -> void:
	if not r.asked: r.asked = ResourceLoader.load_threaded_request(r.path()) == OK; return
	match ResourceLoader.load_threaded_get_status(r.path()):
		ResourceLoader.THREAD_LOAD_LOADED: furnish(r, ResourceLoader.load_threaded_get(r.path())); r.asked = false
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: r.asked = false; push_error("no such room: " + r.path())
func furnish(r: Room, m: ArrayMesh) -> void:
	r.look = picture(m); r.look.set_meta("asset", r.kind); r.add_child(r.look)
	for q: Array in r.facts.spots:
		var n := String(q[0]); if not n.begins_with("@"): continue
		var g := picture(load("res://assets/city_dress/pieces/%s.res" % n.trim_prefix("@")), true); g.transform = Transform3D(Basis(Vector3.UP, float(q[4])), Vector3(q[1], q[2], q[3])); r.add_child(g); r.home[g] = g.transform; (r.toys.get_or_add(n.trim_prefix("@toy_"), []) as Array).append(g)
	r.m = { "bear": 0.0, "bear_v": 0.0, "rise": 0.0, "dough": 0, "gong": 0.0, "gong_v": 0.0, "sing": 0.0, "head": 0.0, "lever": 0.0, "up": 0.0, "rabbit": 0.0, "spin": 0.0, "globe": 0.0, "puck": Vector2(0.1, 0.2), "puck_v": Vector2.ZERO, "eyes": 0.0 }
	if fun.friends: fun.friends.open(r)
func _clear(r: Room) -> void:
	if fun.friends: fun.friends.shut(r)
	if r.mirror: r.mirror.queue_free(); r.mirror = null; r.taken = -9.0
	r.look.queue_free(); r.look = null; for g: Node in r.home: g.queue_free()
	r.home.clear(); r.toys.clear()
## Once when somebody comes, and again when it has got dark: only the room itself, without the street.
func _look_round(r: Room) -> void:
	if r.mirror: r.mirror.queue_free()
	var g := ReflectionProbe.new(); g.size = Vector3(r.wide - 0.4, 3.5, r.deep - 0.1); g.position = Vector3(0, 1.75, -r.deep * 0.5); g.origin_offset = Vector3(0, -0.1, 0.4); g.box_projection = true; g.interior = false; g.enable_shadows = false; g.cull_mask = LAYER; g.max_distance = 20.0; g.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; g.update_mode = ReflectionProbe.UPDATE_ONCE; g.blend_distance = 0.3; r.mirror = g; r.taken = _on; r.add_child(g)
## At once, for the tests and for pictures.
func fetch_now(r: Room) -> void: if r.look == null: furnish(r, load(r.path())); r.asked = false


func _physics_process(dt: float) -> void:
	_t += dt; _tick += 1; _blow(dt); _on = move_toward(_on, 1.0 if fun.main.world.mood and fun.main.world.mood.night else 0.0, dt * 0.2)
	if _tick % 12 == 0:
		for r in rooms:
			var far := INF; for h in Human.all: if is_instance_valid(h): far = minf(far, (h.global_position - r.global_position).length())
			if r.look == null and far < COME: _fetch(r)
			elif r.look and far > GO: _clear(r)
			if r.look and far < 26.0 and absf(r.taken - _on) > 0.4: _look_round(r)
			elif r.mirror and far > 40.0: r.mirror.queue_free(); r.mirror = null; r.taken = -9.0
			r.lamp.visible = r.look != null and far < 60.0; r.lamp.light_energy = 0.35 + 1.05 * _on
		for who: int in _tried.keys(): if _t > float(_tried[who][0]): var h := fun.human(who); _tried.erase(who); if h: h.rig.dress()
	for h in Human.all:
		if not is_instance_valid(h) or (_tick + h.player) % 6: continue
		var r := room_of(h.global_position); if r == null: continue
		if _t - float(r.been.get(h.player, -99.0)) > 12.0: Sfx.play("city_shopbell", r.global_transform * Vector3(0, 2.6, -0.4), -4.0, randf_range(0.97, 1.03)); if not r.been.has(h.player): fun.tell(h, r.words.hello, 3.6)
		r.been[h.player] = _t


# ---- what moves ----------------------------------------------------------------------------------------------------------
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	for r in rooms: if r.look and not r.toys.is_empty() and fun.near(r.global_position, 32.0): _move(r, dt)
func _move(r: Room, dt: float) -> void:
	var m := r.m
	for g: MeshInstance3D in r.toys.get("gummy", []): m.bear_v = (float(m.bear_v) - float(m.bear) * 190.0 * dt) * exp(-dt * 2.6); m.bear = clampf(float(m.bear) + float(m.bear_v) * dt, -0.30, 0.30); g.transform = (r.home[g] as Transform3D) * Transform3D(Basis(Vector3.FORWARD, float(m.bear) * 0.25).scaled(Vector3(1.0 - float(m.bear) * 0.5, 1.0 + float(m.bear), 1.0 - float(m.bear) * 0.5)), Vector3.ZERO)
	for g: MeshInstance3D in r.toys.get("dough", []): m.rise = lerpf(m.rise, 0.05 * float(m.dough), 1.0 - exp(-dt * 2.0)); var y := 1.0 + float(m.rise) + 0.030 * sin(_t * 1.7); g.transform = (r.home[g] as Transform3D) * Transform3D(Basis().scaled(Vector3(1.0 + float(m.rise) * 0.25, y, 1.0 + float(m.rise) * 0.15)), Vector3(0, 0.52 * (1.0 - y), 0))
	for g: MeshInstance3D in r.toys.get("gong", []): m.gong_v = (float(m.gong_v) - float(m.gong) * 11.0 * dt) * exp(-dt * 0.35); m.gong = float(m.gong) + float(m.gong_v) * dt; g.transform = (r.home[g] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, float(m.gong)), Vector3.ZERO)
	for g: MeshInstance3D in r.toys.get("singer", []): var open := 0.0 if float(m.sing) <= 0.0 else 0.30 + 0.55 * absf(sin(_t * 7.5)); m.sing = maxf(float(m.sing) - dt, 0.0); m.head = lerpf(m.head, open, 1.0 - exp(-dt * 14.0)); g.transform = (r.home[g] as Transform3D) * Transform3D(Basis(Vector3.UP, float(m.head)), Vector3.ZERO)
	for g: MeshInstance3D in r.toys.get("lever", []): m.lever = maxf(float(m.lever) - dt, 0.0); m.up = lerpf(m.up, 1.0 if float(m.lever) > 0.0 else 0.0, 1.0 - exp(-dt * (16.0 if float(m.lever) > 0.0 else 5.0))); g.transform = (r.home[g] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, float(m.up) * 1.25), Vector3.ZERO)
	for g: MeshInstance3D in r.toys.get("rabbit", []): m.rabbit = maxf(float(m.rabbit) - dt, 0.0); m.up = lerpf(m.up, 1.0 if float(m.rabbit) > 0.0 else 0.0, 1.0 - exp(-dt * 7.0)); g.transform = (r.home[g] as Transform3D) * Transform3D(Basis(Vector3.UP, 0.35 * sin(_t * 0.9) * float(m.up)).rotated(Vector3.FORWARD, 0.05 * sin(_t * 2.2)), Vector3(0, 0.62 * float(m.up) + 0.012 * sin(_t * 1.6), 0))
	for g: MeshInstance3D in r.toys.get("globe", []): m.spin = float(m.spin) * exp(-dt * 0.55); m.globe = fposmod(float(m.globe) + float(m.spin) * dt, TAU); g.transform = (r.home[g] as Transform3D) * Transform3D(Basis(Vector3.FORWARD, 0.38) * Basis(Vector3.UP, float(m.globe)), Vector3.ZERO)
	for g: MeshInstance3D in r.toys.get("puck", []): _slide(r, g, dt)
	var eyes: Array = r.toys.get("eye", []); if eyes.is_empty(): return
	m.eyes = float(m.eyes) - dt; if float(m.eyes) < -0.14: m.eyes = randf_range(2.0, 6.0)
	for g: MeshInstance3D in eyes:		# they follow whoever is nearest
		var o := r.global_transform * (r.home[g] as Transform3D).origin; var who: Human = null; var far := 11.0; for h in Human.all: if is_instance_valid(h) and h.global_position.distance_to(o) < far: far = h.global_position.distance_to(o); who = h
		var to := Vector3(0.25 * sin(_t * 0.5), 0.0, 1.0) if who == null else r.global_basis.inverse() * (who.global_position + Vector3.UP * 1.5 - o); var yaw := clampf(atan2(to.x, maxf(to.z, 0.05)), -0.75, 0.75); var tilt := clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.55, 0.45)
		var want := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt); g.transform = Transform3D(g.transform.basis.orthonormalized().slerp(want, 1.0 - exp(-dt * 6.0)).scaled(Vector3(1, 0.12 if float(m.eyes) < 0.0 else 1.0, 1)), (r.home[g] as Transform3D).origin)
func _slide(r: Room, g: MeshInstance3D, dt: float) -> void:
	var v: Vector2 = r.m.puck_v; if v.length() < 0.02: return
	var p: Vector2 = r.m.puck; p += v * dt; v *= exp(-dt * 0.22); var at := r.global_transform * (r.home[g] as Transform3D).origin
	if absf(p.x) > ICE.x: p.x = signf(p.x) * ICE.x; v.x = -v.x * 0.92; Sfx.play("city_puck", at, -8.0, randf_range(0.9, 1.15))
	if absf(p.y) > ICE.y and absf(p.x) >= 0.17: p.y = signf(p.y) * ICE.y; v.y = -v.y * 0.92; Sfx.play("city_puck", at, -8.0, randf_range(0.8, 1.05))
	elif absf(p.y) > ICE.y:
		p = Vector2(randf_range(-0.2, 0.2), 0.0); v = Vector2.ZERO; Sfx.play("dump_ding", at, -4.0); Fx.confetti(fun.main.world, at + Vector3.UP * 0.8); r.m.goal = int(r.m.get("goal", 0)) + 1
		for h in Human.all: if is_instance_valid(h) and h.global_position.distance_to(at) < 4.0: fun.tell(h, ["Goal! Nobody was in it.", "Goal! That makes %d for the table." % int(r.m.goal), "Goal! You have beaten yourself."][int(r.m.goal) % 3], 2.6)
	r.m.puck = p; r.m.puck_v = v if v.length() > 0.12 else Vector2.ZERO; var home: Transform3D = r.home[g]; g.position = Vector3(p.x, home.origin.y, home.origin.z - 0.2 + p.y)


## A bear of gum: whoever runs into it or lands on it flies off again.
func _gummy(r: Room, at: Vector3, yaw: float) -> void:
	var b := StaticBody3D.new(); b.name = "Bear"; b.collision_layer = 1; b.collision_mask = 0; b.transform = Transform3D(Basis(Vector3.UP, yaw), at); for s: Array in DressCells.facts("toy_gummy").solid: var c := CollisionShape3D.new(); c.transform = s[0]; c.shape = s[1]; b.add_child(c)
	r.add_child(b); var zone := Area3D.new(); zone.name = "AtBear"; zone.collision_layer = 0; zone.collision_mask = 2; zone.monitorable = false; zone.transform = b.transform; var shape := CylinderShape3D.new(); shape.radius = 0.80; shape.height = 2.1; var c := CollisionShape3D.new(); c.shape = shape; c.position.y = 1.05; zone.add_child(c); r.add_child(zone); zone.body_entered.connect(_boing.bind(r, b))
func _boing(o: Node3D, r: Room, bear: Node3D) -> void:
	var h := o as Human; if h == null or h.state != Human.WALK or r.look == null or _t < float(_soft.get(h.player, 0.0)): return
	var to := Vector2(bear.global_position.x - h.global_position.x, bear.global_position.z - h.global_position.z); var v := Vector2(h.velocity.x, h.velocity.z); if not (v.length() > 5.4 and v.dot(to.normalized()) > 3.0 or h.velocity.y < -2.0 and to.length() < 0.95): return		# a little before the tummy, as long as one is still fast: at the tummy itself one already stands
	var away := h.global_position - bear.global_position; away.y = 0.0; away = bear.global_basis.z if away.length() < 0.1 else away.normalized(); _soft[h.player] = _t + 0.5; h.flung(away * 5.2 + Vector3.UP * 3.6); r.m.bear_v = -5.5; Sfx.play("city_boing", bear.global_position + Vector3.UP, 0.0, randf_range(0.8, 1.0))


# ---- what one can do in there --------------------------------------------------------------------------------------------
func _of(t: NibbleTalk.Thing) -> Room: var r := room_of(t.at); return r if r and r.look else null
func _before(t: NibbleTalk.Thing, far := 0.8, high := 1.0) -> Vector3: return t.at - t.out() * far + Vector3.UP * high


## The machine gives you one, and you blow the largest bubble of your life. It lifts.
func do_gum(h: Human, t: NibbleTalk.Thing) -> void:
	Sfx.play("city_clonk", _before(t), -4.0, 1.3); await fun.wait(0.45); if not is_instance_valid(h) or _bubbles.has(h.player): return
	var g := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 28; s.rings = 14; var m := StandardMaterial3D.new(); var c := Color.from_hsv([0.94, 0.33, 0.55, 0.13, 0.78][randi() % 5], 0.55, 1.0); m.albedo_color = Color(c, 0.62); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.06; m.rim_enabled = true; m.rim = 0.8; m.emission_enabled = true; m.emission = c * 0.16; s.material = m; g.mesh = s; g.scale = Vector3.ONE * 0.02; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(g)
	Sfx.play("city_blow", h.global_position + Vector3.UP * 1.5, 0.0, randf_range(0.92, 1.1)); _bubbles[h.player] = { "node": g, "t": 0.0, "human": h, "tone": c }
func _blow(dt: float) -> void:
	for who: int in _bubbles.keys():
		var b: Dictionary = _bubbles[who]; var g: MeshInstance3D = b.node; b.t += dt; var t: float = b.t; if not is_instance_valid(b.human): g.queue_free(); _bubbles.erase(who); continue
		var h: Human = b.human; var size := 0.02 + 0.50 * smoothstep(0.0, 2.3, t); g.scale = Vector3(1.0 + 0.04 * sin(t * 9.0), 1.0 - 0.04 * sin(t * 9.0), 1.0) * size; g.global_position = h.rig.mouth_point() + h.rig.mouth_forward() * size * 0.92
		if h.state in [Human.WALK, Human.FLOP] and t > 0.8 and t < 3.0: b.low = b.get("low", h.global_position.y); h.velocity.y = clampf((float(b.low) + 1.15 + 0.12 * sin(t * 4.0) - h.global_position.y) * 3.0, -1.2, 1.6); h.air = 0.0; h.flapped = false; h.floor_snap_length = 0.0; h._bounce = 0.2		# as high as the ceiling lets one
		if t < 3.0 and h.state in [Human.WALK, Human.FLOP]: continue
		Sfx.play("pop", g.global_position, 2.0, 0.6); Fx.burst(fun.main.world, g.global_position, 34, 1.0, Vector2(0.08, 0.08), 3.4, 70.0, [b.tone, Color(1, 1, 1)], -6.0, true); g.queue_free(); _bubbles.erase(who)


func do_poke(_h: Human, t: NibbleTalk.Thing) -> void: var r := _of(t); Sfx.play("city_boing", _before(t), -4.0, randf_range(0.7, 0.9)); if r: r.m.bear_v = 4.4 * (1.0 if randf() < 0.5 else -1.0)
## Whoever tucks it in too often finds that it has risen.
func do_dough(h: Human, t: NibbleTalk.Thing) -> void:
	var r := _of(t); Sfx.play("city_snore", _before(t), -6.0, 1.1); if r == null: return
	r.m.dough = int(r.m.dough) + 1; if int(r.m.dough) < 6: return
	await fun.wait(0.7); if r.look == null: return
	r.m.dough = 0; Sfx.play("dump_raspberry", _before(t), 0.0, 0.8); for i in 4: fun.loose.pop("bread", _before(t, 0.8, 1.25), Vector3(randf_range(-1.6, 1.6), randf_range(3.0, 4.2), randf_range(-1.6, 1.6)))
	Fx.dust(fun.main.world, _before(t, 0.8, 1.2), Color(0.97, 0.95, 0.90)); fun.tell(h, "It has risen. Everybody out of bed!", 3.4)
func do_flour(_h: Human, t: NibbleTalk.Thing) -> void:
	Sfx.play("city_puff", _before(t), -4.0, 1.2); for i in 3: Fx.dust(fun.main.world, _before(t, 0.5, 0.8 + 0.3 * i), Color(0.97, 0.96, 0.93))
	await fun.wait(0.5); Sfx.play("hiccup", t.at + Vector3.UP * 1.5, 0.0, 1.3)
func do_flush(_h: Human, t: NibbleTalk.Thing) -> void: Sfx.play("dump_flush", _before(t, 1.3), 2.0, 0.85); Fx.burst(fun.main.world, _before(t, 1.25, 0.9), 40, 1.2, Vector2(0.06, 0.06), 3.6, 26.0, [Color(1.0, 0.80, 0.22), Color(0.75, 0.90, 1.0), Color(1, 1, 1)], -8.0, true)
func do_drums(_h: Human, t: NibbleTalk.Thing) -> void:
	var at := _before(t); var beat := ["city_drum", "city_snare", "city_drum", "city_drum", "city_snare", "city_cymbal"]; var gap := randf_range(0.17, 0.24)
	for i in 11: Sfx.play(beat[randi() % 5 if i < 10 else 5], at, -3.0, randf_range(0.85, 1.25)); await fun.wait(gap * [1.0, 1.0, 0.5, 0.5][randi() % 4])
func do_gong(h: Human, t: NibbleTalk.Thing) -> void:
	var r := _of(t); if r: r.m.gong_v = -1.9
	Sfx.play("city_gong", _before(t, 0.7, 1.1), 4.0, randf_range(0.94, 1.04)); if h.state == Human.WALK: h.flung(t.out() * 3.4 + Vector3.UP * 2.6)
	for p: Prop in fun.loose.near_by(t.at, 5.0, true): p.sleeping = false; p.apply_central_impulse(Vector3.UP * p.mass * randf_range(1.2, 2.4))
func do_sock(h: Human, t: NibbleTalk.Thing) -> void:
	Sfx.play("nom", _before(t, 0.9, 0.7), 0.0, 0.62); await fun.wait(0.7); Sfx.play("city_grumble", _before(t, 0.9, 0.7), 0.0, 0.8); if t.asked % 4 == 3: Sfx.play("burp", _before(t), 2.0, 0.7); fun.loose.pop("pants", _before(t, 0.6, 1.0), t.out() * 3.2 + Vector3.UP * 3.0); fun.tell(h, "Burp. Those were trousers. It wants socks!", 3.2)
## One song, and nobody knows which.
func do_sing(_h: Human, t: NibbleTalk.Thing) -> void:
	var r := _of(t); var n := randi() % 3; if r: r.m.sing = 3.4
	for i in 8: n = clampi(n + randi_range(-2, 2), 0, 6); Sfx.play("city_sing", _before(t, 0.8, 1.5), -1.0, pow(2.0, float([0, 2, 4, 7, 9, 12, 14][n]) / 12.0)); await fun.wait([0.42, 0.42, 0.21, 0.21][randi() % 4])
func do_hug(h: Human, t: NibbleTalk.Thing) -> void: for i in 3: Sfx.play("city_blip", _before(t, 0.6, 2.0), -6.0, 0.7 + 0.25 * i); await fun.wait(0.14); if is_instance_valid(h): Fx.hearts(fun.main.world, h.global_position + Vector3.UP * 1.9)
## It works.
func do_off(h: Human, t: NibbleTalk.Thing) -> void:
	var r := _of(t); if r: r.m.lever = 2.2
	Sfx.play("city_off", _before(t), 2.0); await fun.wait(0.35); if is_instance_valid(h) and h.state == Human.WALK: h.tongue.let_go(); h.state = Human.FLOP; h.flop_left = 2.0
## What comes out of the big hat is never what one was looking for.
func do_hat(h: Human, t: NibbleTalk.Thing) -> void:
	if fun.friends and fun.friends.toy(h, "hats"): return		# whoever keeps this shop does it with a wand (RoleHat)
	var r := _of(t); Sfx.play("city_rustle", _before(t, 1.0, 1.2), 0.0, 0.9); await fun.wait(0.5); if not is_instance_valid(h): return
	if r and t.asked % 4 == 0: r.m.rabbit = 2.6; Sfx.play("dump_squeak", _before(t, 1.2, 1.4), 0.0, 1.6); fun.tell(h, ["Occupied!", "He says: not now.", "Knock first, says the rabbit."][(t.asked / 4) % 3], 2.8); return
	var all: Array = NibbleLoose.KINDS.keys(); fun.loose.pop(all[randi() % all.size()], _before(t, 1.35, 1.45), t.out() * randf_range(1.6, 2.6) + Vector3.UP * randf_range(3.4, 4.6)); Fx.confetti(fun.main.world, _before(t, 1.35, 1.4)); if t.asked % 2: fun.tell(h, fun.talk.say("tophat", fun.talk.words.kinds.tophat.say), 3.0)
func do_tryhat(h: Human, t: NibbleTalk.Thing) -> void: Sfx.play("city_rustle", _before(t), -2.0, 1.1); try_on(h, "hat")
func do_cut(h: Human, t: NibbleTalk.Thing) -> void:
	if fun.friends and fun.friends.toy(h, "barber"): return		# whoever keeps this shop does it properly (RoleBarber)
	var tone: Color = [Color(0.36, 0.20, 0.10), Color(0.80, 0.50, 0.18), Color(0.10, 0.09, 0.09), Color(0.86, 0.72, 0.40)][randi() % 4]
	for i in 2: Sfx.play("city_snip", t.at + Vector3.UP * 1.6, 0.0, randf_range(0.92, 1.1)); if is_instance_valid(h): Fx.burst(fun.main.world, h.global_position + Vector3.UP * 1.75, 16, 1.2, Vector2(0.09, 0.02), 1.6, 70.0, [tone, tone * 0.7, tone.lightened(0.2)], -5.0); await fun.wait(0.9)
	if is_instance_valid(h): try_on(h, "hair")
## Somebody else's hat or hair for a minute. Nothing of it is written down: what one owns is still what one owns.
func try_on(h: Human, slot: String) -> void:
	var all := Data.items.keys().filter(func(id: String) -> bool: return Data.items[id].slot == slot and (Data.items[id].wear.has("mesh") or Data.items[id].wear.has("kind"))); var had: String = _tried[h.player][2] if _tried.has(h.player) else String(h.outfit().get(slot, "")); all.erase(had); if all.is_empty(): return
	var id: String = all[randi() % all.size()]; var o := h.outfit().duplicate(); o[slot] = id; h.rig.dress(o); _tried[h.player] = [_t + MINUTE, slot, id]; Fx.burst(fun.main.world, h.global_position + Vector3.UP * 1.9, 14, 0.8, Vector2(0.05, 0.05), 1.8, 50.0, [Color(1.0, 0.9, 0.5), Color(1, 1, 1)], -2.0, true)
## The whole look of somebody else, for a minute.
func borrow(h: Human, look: Dictionary) -> void: h.rig.dress(look); _tried[h.player] = [_t + MINUTE, "hat", String(look.get("hat", ""))]
func do_globe(_h: Human, t: NibbleTalk.Thing) -> void: var r := _of(t); if r: r.m.spin = 11.0; Sfx.play("city_squeal", _before(t), -14.0, 1.4)
func do_puck(h: Human, t: NibbleTalk.Thing) -> void:
	var r := _of(t); Sfx.play("city_puck", _before(t), 0.0); if r == null: return
	var local := r.global_basis.inverse() * h.facing(); r.m.puck_v = Vector2(local.x + randf_range(-0.7, 0.7), local.z + randf_range(-0.25, 0.25)).normalized() * randf_range(2.2, 3.4)
func do_claw(h: Human, t: NibbleTalk.Thing) -> void:
	for i in 6: Sfx.play("city_tick", _before(t, 0.6, 1.8), -4.0, 0.8 + 0.05 * i); await fun.wait(0.24)
	if not is_instance_valid(h): return
	if randi() % 3: Sfx.play("city_over", _before(t), -6.0, 1.1); fun.tell(h, fun.talk.say("claw", fun.talk.words.kinds.claw.say), 3.2); return
	Sfx.play("dump_ding", _before(t), -2.0); fun.loose.pop(["bear", "duck", "ball", "bananas"][randi() % 4], _before(t, 0.5, 0.9), t.out() * 2.2 + Vector3.UP * 2.6); fun.tell(h, "It let go on the right side! It is as surprised as you are.", 3.4)
