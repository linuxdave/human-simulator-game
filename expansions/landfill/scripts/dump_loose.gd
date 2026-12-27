class_name DumpLoose extends Node
## Everything loose at the dump that a job wants: the poops, and what has to be sorted. There is a fixed number of them and nothing is ever used up: what has been eaten waits out of sight until the Plopper or its old place wants it back.

const POOPS := ["dookie", "dookie_big", "nugget"]
const SORTS := { "sort_carton": "paper", "sort_news": "paper", "sort_pizza": "paper", "sort_bottle": "glass", "sort_flask": "glass", "sort_tin": "tins", "sort_soda": "tins", "sort_can": "tins", "sort_banana": "rest", "sort_bone": "rest", "sort_plunger": "rest" }
# mesh, whose pictures, size, mass, shape, grip, bounce; what they are called stands in data/furniture.json
const KINDS := {
	"dookie": ["dookie", "works", 1.0, 5.0, "hull", 0.85, 0.30], "dookie_big": ["dookie_big", "works", 1.0, 24.0, "hull", 0.85, 0.22], "nugget": ["nugget", "works", 1.0, 1.6, "hull", 0.8, 0.35],
	"sort_carton": ["one_carton", "things", 1.5, 2.5, "box", 0.7, 0.15], "sort_news": ["one_news_a", "things", 1.35, 1.6, "box", 0.8, 0.1], "sort_pizza": ["one_pizza_shut", "things", 1.9, 1.6, "box", 0.7, 0.15],
	"sort_bottle": ["one_bottle_a", "things", 2.6, 2.0, "cyl", 0.5, 0.3], "sort_flask": ["one_bottle_b", "things", 2.6, 2.0, "cyl", 0.5, 0.3], "sort_tin": ["one_tin_c", "things", 3.4, 1.6, "cyl", 0.5, 0.35], "sort_soda": ["one_soda_a", "things", 3.8, 1.6, "cyl", 0.5, 0.35], "sort_can": ["one_soda_b", "things", 3.8, 1.6, "cyl", 0.5, 0.35],
	"sort_banana": ["one_banana", "things", 2.9, 1.6, "box", 0.4, 0.1], "sort_bone": ["one_fishbone", "things", 1.7, 1.6, "box", 0.6, 0.2], "sort_plunger": ["one_plunger", "things", 1.5, 2.0, "cyl", 0.8, 0.4],
	"bin_own": ["one_wheelie_green", "things", 1.0, 9.0, "box", 0.7, 0.1], "toilet_pink": ["one_toilet_pink", "things", 1.0, 24.0, "hull", 0.8, 0.1] }		# the last two are presents, see House
const LIE := {						# where they are to begin with: x, z, turn
	"dookie": [[-423.6, -163.2, 20], [-422.4, -157.4, 140], [-419.8, -160.6, 250], [-424.6, -145.6, 70], [-416.2, -148.8, 10], [-409.6, -160.0, 190], [-417.4, -132.6, 60], [-404.9, -212.0, 80], [-392.6, -190.4, 200], [-323.4, -127.2, 30], [-331.8, -121.8, 160], [-311.6, -54.8, 100]],
	"dookie_big": [[-415.4, -174.6, 30], [-319.9, -45.6, 210]], "nugget": [[-421.4, -154.2, 0], [-418.6, -166.0, 90], [-425.2, -166.4, 45], [-410.4, -146.4, 200], [-409.4, -131.0, 120], [-433.4, -160.0, 300]],
	"sort_carton": [[-372.4, -177.6, 20], [-353.8, -175.2, 130]], "sort_news": [[-366.0, -176.2, 80]], "sort_pizza": [[-359.6, -178.4, 15]], "sort_bottle": [[-363.4, -174.6, 0], [-374.8, -173.4, 0]], "sort_flask": [[-356.2, -178.0, 0]], "sort_tin": [[-368.8, -173.8, 0]], "sort_soda": [[-361.2, -177.0, 0], [-351.6, -178.6, 0]], "sort_can": [[-371.0, -180.2, 0]], "sort_banana": [[-357.8, -174.2, 45]], "sort_bone": [[-365.2, -179.4, 100]], "sort_plunger": [[-376.2, -177.8, 0], [-354.6, -181.2, 0]] }
const STAINS := 10					# as many brown splashes stay on the ground at once
var main: Main
var all: Array[Prop] = []
var away: Array[Prop] = []			# eaten, and waiting
var targets: Array[Vector3] = []	# the middle of everything one can throw into, as high as its rim
var _had := {}
var _thrown: Array[Prop] = []
var _was := {}
var _quiet := {}
var _stains: Array[Decal] = []
var _next := 0
var _wait := 20.0


static func register_data() -> void:
	if Prop.kinds.is_empty(): Prop.kinds = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json")).kinds
	Packs._loaded["landfill"] = true; var clean := {}
	for k: String in ["works", "things"]: clean[k] = (load("res://assets/landfill/%s.tres" % k) as Material).duplicate(); (clean[k] as ShaderMaterial).set_shader_parameter("dirt", 0.0)		# their grime is painted by where they are: it would slide about on something that moves
	for k: String in KINDS:
		var d: Array = KINDS[k]; Prop.kinds[k] = { "pack": "landfill", "mesh": k, "mass": d[3], "shape": d[4], "grip": d[5], "bounce": d[6], "k": d[2] }; if not Packs._mesh.has("landfill/" + k): Packs._mesh["landfill/" + k] = _own("res://assets/landfill/mesh/%s.res" % d[0], clean[d[1]])
	for k: String in ["hat_dookie", "hat_plunger", "plunger_gold"]: if not Packs._mesh.has("landfill/" + k): Packs._mesh["landfill/" + k] = _own("res://assets/landfill/mesh/%s.res" % k, clean.works)
static func _own(path: String, coat: Material) -> Mesh: var m: Mesh = (load(path) as Mesh).duplicate(); m.surface_set_material(0, coat); return m


func setup(m: Main) -> void:
	main = m; _star()
	for k: String in LIE: for q: Array in LIE[k]: add(k, Vector3(q[0], main.world.terrain.height_at(q[0], q[1]) + 0.12, q[1]), deg_to_rad(q[2]))


func add(k: String, at: Vector3, turn: float) -> Prop:
	var p := Prop.make(k, Transform3D(Basis(Vector3.UP, turn), at)); p.position.y -= p.sole; p.home = p.transform; p.uid = "dump:%s%d" % [k, all.size()]; p.sleeping = false; p.name = "%s_%d" % [k, all.size()]; main.world.props.add_child(p); all.append(p); return p


static func poop(b: Node) -> bool: return b is Prop and POOPS.has((b as Prop).kind)
static func sort(b: Node) -> String: return String(SORTS.get((b as Prop).kind, "")) if b is Prop else ""
func out(p: Prop) -> bool: return away.has(p)


## Whoever had it on the tongue last; if nobody ever had, whoever is nearest.
func thrower(b: Node3D) -> Human:
	if b.has_meta("by"): for h in Human.all: if h.player == int(b.get_meta("by")): return h
	return Human.near(b.global_position)


## What a tongue holds. It may just have ceased to exist, and only the tongue itself looks out for that.
static func held(h: Human) -> RigidBody3D: return h.tongue.holding() if is_instance_valid(h.tongue.body) else null
func free_from_tongues(b: Node3D) -> void: for h in Human.all: if held(h) == b: h.tongue.let_go()


## Gone, for now: it shrinks away towards a spot and is kept until somebody calls it back.
func swallow(p: Prop, into: Vector3) -> void:
	if out(p): return
	away.append(p); free_from_tongues(p); p._held = false; p.freeze = true; p.collision_layer = 0; p.collision_mask = 0; var g: Node3D = p.get_child(0); var t := create_tween().set_parallel(); t.tween_property(p, "global_position", into, 0.22); t.tween_property(g, "scale", Vector3.ONE * 0.05 * _size(p), 0.22).set_ease(Tween.EASE_IN); t.chain().tween_callback(func() -> void: if out(p): p.visible = false)


## Back again, somewhere, with some speed.
func appear(p: Prop, at: Vector3, v := Vector3.ZERO, spin := Vector3.ZERO) -> void:
	away.erase(p); free_from_tongues(p); if p.has_meta("by"): p.remove_meta("by")
	var g: MeshInstance3D = p.get_child(0); g.scale = Vector3.ONE * _size(p); p.visible = true; p.freeze = false; p.collision_layer = 4; p.collision_mask = 1 | 2 | 4; p.global_transform = Transform3D(Basis(Vector3.UP, randf() * TAU), at); p.linear_velocity = v; p.angular_velocity = spin; p.sleeping = false; p.reset_physics_interpolation(); _quiet[p] = 0.25; _was[p] = v
func _size(p: Prop) -> float: return float(KINDS[p.kind][2])


## One poop for the Plopper: one that waits, or else the one that lies furthest from everybody, and nobody nearer to it than this.
func spare(big: bool, far := 24.0) -> Prop:
	var best: Prop = null; var score := -INF
	for p in all:
		if not poop(p) or (p.kind == "dookie_big") != big or p._held or (main.house and main.house.has(p.global_position)): continue
		var s := 1e6 if out(p) else (Human.near(p.global_position).global_position.distance_to(p.global_position) if Human.all.size() else 50.0); if s > score: score = s; best = p
	return best if score > far else null


func _physics_process(dt: float) -> void:
	for p in _thrown: if is_instance_valid(p) and not p._held and not out(p): _help(p)
	_thrown.clear()
	for h in Human.all:
		var b := held(h); var was: Variant = _had.get(h.player)
		if b is Prop and (b as Prop).uid.begins_with("dump:"): b.set_meta("by", h.player); _had[h.player] = b
		elif was != null: _had.erase(h.player); if is_instance_valid(was): _thrown.append(was)
	for p in all:
		if p.sleeping or p.freeze: continue
		var v := p.linear_velocity; var w: Vector3 = _was.get(p, v); _was[p] = v; _quiet[p] = float(_quiet.get(p, 0.0)) - dt
		if (v - w).length() > 4.2 and w.length() > 4.0 and not p._held and _quiet[p] <= 0.0 and poop(p): _quiet[p] = 0.35; _splat(p, w)
	_wait -= dt; if _wait > 0.0: return
	_wait = 7.0; if away.size() > 5: var p := away[0]; if Human.near(p.home.origin).global_position.distance_to(p.home.origin) > 5.0: appear(p, p.home.origin + Vector3.UP * 0.3)


## A throw that goes roughly towards one of the mouths goes in. Which one is up to whoever throws: where they look counts for more than where it was dangling.
func _help(p: Prop) -> void:
	var h := thrower(p); if h == null or h.global_position.distance_to(p.global_position) > 6.0: return
	var v := p.linear_velocity; var look := h.wish if h.wish.length() > 0.2 and not h.puppet.has("aim") else h.tongue._look(); look.y = 0.0; look = look.normalized() if look.length() > 0.1 else h.facing(); var to := Vector3.INF; var best := 0.82
	for t in targets:
		var d := t - h.global_position; d.y = 0.0; var c := d.normalized().dot(look); if d.length() > 1.6 and d.length() < 13.0 and c > best: best = c; to = t
	if to == Vector3.INF or Vector3(v.x, 0, v.z).normalized().dot(look) < -0.2: return
	var g: float = ProjectSettings.get_setting("physics/3d/default_gravity"); var y := p.global_position.y; var top := maxf(to.y + (1.7 if p.kind == "dookie_big" else 1.25), y + 0.4); var t := sqrt(2.0 * (top - y) / g) + sqrt(2.0 * (top - to.y) / g); var d := to - p.global_position; d.y = 0.0
	p.linear_velocity = d / t + Vector3.UP * sqrt(2.0 * g * (top - y)); p.add_collision_exception_with(h); get_tree().create_timer(0.4).timeout.connect(func() -> void: if is_instance_valid(p) and is_instance_valid(h): p.remove_collision_exception_with(h))


func _splat(p: Prop, v: Vector3) -> void:
	var at := p.global_position + v.normalized() * p.middle.y * 0.8; var k := {"dookie": 1.0, "dookie_big": 2.0, "nugget": 0.6}[p.kind] as float
	DumpGoo.burst(main.world, at, int(16 + 12 * k), 0.75, 0.10 * k, 2.4 + 1.2 * k, 72.0, "brown", -12.0); Sfx.play("dump_splat", at, -5.0 + 3.0 * (k - 1.0), randf_range(0.92, 1.18) / sqrt(k)); _squash(p)
	var hit := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position, p.global_position + (v.normalized() + Vector3.DOWN * 0.3) * 1.6 * maxf(k, 1.0), 1))
	if not hit.is_empty(): stain(hit.position, hit.normal, 0.75 + 0.55 * k)
	for h in Human.all: if h.global_position.distance_to(p.global_position - Vector3.UP * 0.8) < 0.9 + 0.4 * k and p.get_meta("by", -1) != h.player and main.landfill.whiff: main.landfill.whiff.add(h, 0.6); main.ui.tell(h.player, "Splat! Direct hit.", 2.5)


func _squash(p: Prop) -> void:
	var g: MeshInstance3D = p.get_child(0); var s := _size(p); var t := create_tween(); t.tween_property(g, "scale", Vector3(1.28, 0.66, 1.28) * s, 0.05); t.tween_property(g, "scale", Vector3.ONE * s, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## The brown star that stays where one has landed. The oldest makes room for the newest.
func stain(at: Vector3, n: Vector3, wide: float) -> void:
	var d: Decal
	if _stains.size() < STAINS: d = Decal.new(); d.texture_albedo = _star(); d.cull_mask = 1; d.upper_fade = 0.2; d.lower_fade = 0.2; d.distance_fade_enabled = true; d.distance_fade_begin = 38.0; d.distance_fade_length = 10.0; main.world.add_child(d); _stains.append(d)
	else: d = _stains[_next]; _next = (_next + 1) % STAINS
	var x := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT).normalized(); d.global_transform = Transform3D(Basis(x, n, x.cross(n)).orthonormalized().rotated(n, randf() * TAU), at); d.size = Vector3(wide * 1.5, 0.36, wide * 1.5);		# flat: it is for the ground, not for whoever stands on it
	d.modulate = Color(1, 1, 1, 1)


static var _pic: Texture2D
static func _star() -> Texture2D:
	if _pic: return _pic
	const N := 128; var im := Image.create(N, N, false, Image.FORMAT_RGBA8); var arms := []; var r := RandomNumberGenerator.new(); r.seed = 8
	for i in 15: arms.append([TAU * i / 15.0 + r.randf_range(-0.14, 0.14), r.randf_range(0.42, 0.93), r.randf_range(0.045, 0.085)])
	for y in N:
		for x in N:
			var p := Vector2(x + 0.5, y + 0.5) * 2.0 / N - Vector2.ONE; var f := 0.40 - p.length()		# how far inside, more or less
			for a: Array in arms: var u := Vector2.from_angle(a[0]); var s := clampf(p.dot(u), 0.0, a[1]); var w: float = lerpf(0.10, a[2] * 0.55, clampf(s / a[1], 0.0, 1.0)); f = maxf(f, w - p.distance_to(u * s)); f = maxf(f, a[2] - p.distance_to(u * a[1]))
			var on := smoothstep(-0.012, 0.02, f); var c := Color(0.19, 0.105, 0.045).lerp(Color(0.36, 0.215, 0.10), clampf(f * 3.0, 0.0, 1.0)); im.set_pixel(x, y, Color(c.r, c.g, c.b, on * 0.94))
	im.generate_mipmaps(); _pic = ImageTexture.create_from_image(im); return _pic
