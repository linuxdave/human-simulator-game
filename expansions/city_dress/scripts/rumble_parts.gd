class_name RumbleParts
## What can be knocked over in New Nibbling, and what it is made of: a café is a table, two chairs, two cups and a slice of cake.
## The parts were cut out of the finished pieces by tools/city_dress/loosen.py, so they look exactly as they did when they still stood together. What each of them weighs, what sort it is, and what comes out of a thing: data/city_dress/loose.json.
const AT := "res://assets/city_dress/loose/"
## sort -> what it sounds like, how it bounces, how rough it is, how soon the air stops it and its spin, how heavy it feels, how steeply a car throws it up, how much it spins
const SORTS := {
	"iron": ["iron", 0.30, 0.45, 0.05, 0.25, 1.0, 0.36, 6.0], "wood": ["wood", 0.25, 0.55, 0.05, 0.3, 1.0, 0.30, 4.5], "crate": ["crate", 0.22, 0.6, 0.05, 0.4, 1.0, 0.34, 4.0], "barrel": ["barrel", 0.30, 0.35, 0.02, 0.08, 1.0, 0.20, 2.0], "stone": ["stone", 0.08, 0.7, 0.05, 0.5, 1.0, 0.10, 1.2],
	"pot": ["stone", 0.12, 0.6, 0.05, 0.4, 1.0, 0.22, 2.5], "china": ["glass", 0.35, 0.4, 0.05, 0.4, 1.0, 0.75, 14.0], "tin": ["tin", 0.40, 0.45, 0.06, 0.8, 1.0, 0.55, 9.0], "bin": ["bin", 0.32, 0.35, 0.03, 0.2, 1.0, 0.26, 3.5], "lid": ["lid", 0.38, 0.3, 0.25, 0.3, 0.85, 0.85, 9.0],
	"bag": ["bag", 0.05, 0.8, 0.15, 1.2, 1.0, 0.40, 4.0], "soft": ["bag", 0.10, 0.8, 0.1, 0.9, 1.0, 0.30, 3.0], "rubber": ["rubber", 0.65, 0.8, 0.02, 0.06, 1.0, 0.36, 4.5], "card": ["card", 0.18, 0.6, 0.45, 0.8, 0.9, 0.55, 6.0], "sheet": ["paper", 0.05, 0.7, 1.7, 1.1, 0.55, 0.95, 7.0], "paper": ["paper", 0.10, 0.7, 1.5, 1.2, 0.6, 0.9, 9.0], "pizza": ["card", 0.08, 0.6, 1.1, 0.8, 0.6, 0.95, 7.0],
	"bottle": ["bottle", 0.35, 0.4, 0.04, 0.15, 1.0, 0.55, 10.0], "cone": ["cone", 0.55, 0.6, 0.05, 0.6, 1.0, 0.60, 8.0], "plant": ["plant", 0.05, 0.9, 0.5, 1.2, 0.9, 0.50, 4.0], "fruit": ["fruit", 0.42, 0.5, 0.03, 0.12, 1.0, 0.60, 8.0], "ball": ["rubber", 0.75, 0.5, 0.05, 0.1, 1.0, 0.7, 8.0], "duck": ["duck", 0.6, 0.5, 0.1, 0.3, 1.0, 0.9, 8.0], "bell": ["bell", 0.3, 0.45, 0.05, 0.3, 1.0, 0.5, 6.0],
	"book": ["card", 0.1, 0.7, 0.2, 0.8, 1.0, 0.55, 7.0], "board": ["wood", 0.22, 0.5, 0.25, 0.4, 1.0, 0.55, 7.0], "box": ["bin", 0.12, 0.5, 0.05, 0.4, 1.0, 0.16, 2.0], "pole": ["pole", 0.25, 0.5, 0.05, 0.2, 1.0, 0.10, 0.6], "sail": ["cloth", 0.10, 0.6, 0.55, 1.6, 0.42, 1.10, 1.2], "piano": ["piano", 0.10, 0.5, 0.05, 0.5, 1.0, 0.10, 1.0], "bong": ["gas", 0.35, 0.35, 0.02, 0.08, 1.0, 0.22, 2.6], "cheese": ["bag", 0.16, 0.7, 0.008, 0.02, 1.0, 0.16, 2.0],
	"runs": ["squeak", 0.0, 0.6, 0.1, 1.0, 1.0, 0.0, 0.0], "stay": ["", 0.0, 1.0, 0.0, 0.0, 1.0, 0.0, 0.0],
}
const SMALL := 0.95				# lighter than this it is only in the way of the ground: feet and wheels go over it
const FLAT := ["paper", "sheet"]

class Part:
	var name := ""; var mesh: Mesh; var shapes: Array = []; var kg := 1.0; var sort := "wood"; var at := Vector3.ZERO; var looks: Array[Material] = []; var r := 0.3; var small := false; var box := AABB(); var k := 1.0; var shift := Vector3.ZERO; var often := 2		# (only what comes out of a bin: how much larger than its mesh, where its middle is, how often one finds it)
class Kind:
	var name := ""; var speed := 1.2; var points := 10; var out: Array = []; var parts: Array[Part] = []; var heavy := 0.0; var loud := ""

static var _facts := {}
static var _kinds := {}
static var _looks := {}
static var _feel := {}
static var _sized := {}


static func forget() -> void: _kinds.clear(); _lots.clear(); _mail.clear(); _looks.clear(); _sized.clear()
static func facts() -> Dictionary:
	if _facts.is_empty(): _facts = Data.read("city_dress/loose").kinds
	return _facts
## Everything is read once, behind the loading screen: the first bin is hit in the middle of a drive, and that is no moment to go and fetch it.
static func ready_() -> void:
	for k: String in facts(): kind(k)
	for s: Array in SORTS.values(): var id := "loose_" + String(s[0]); if s[0] != "" and DisplayServer.get_name() != "headless" and not Sfx._made.has(id): Sfx._made[id] = load("res://assets/sounds/%s.ogg" % id)
static func has(kind: String) -> bool: return facts().has(kind)


static func kind(name: String) -> Kind:
	if _kinds.has(name): return _kinds[name]
	var d: Dictionary = facts()[name]; var k := Kind.new(); k.name = name; k.speed = d.speed; k.points = int(d.points); k.out = d.out; var lib: MeshLibrary = load(AT + name.replace("/", "_") + ".res"); var i := 0
	for q: Dictionary in d.parts:
		var p := Part.new(); p.name = q.n; p.kg = q.kg; p.sort = q.sort; p.at = Vector3(q.at[0], q.at[1], q.at[2]); p.mesh = lib.get_item_mesh(i); p.shapes = lib.get_item_shapes(i); p.small = p.kg < SMALL; p.box = p.mesh.get_aabb(); p.r = p.box.size.length() * 0.5; p.k = q.get("k", 1.0); p.often = q.get("often", 2); k.heavy = maxf(k.heavy, p.kg); i += 1
		for s in p.mesh.get_surface_count(): p.looks.append(look(p.mesh.surface_get_name(s) if name != "dump" else "dump", name))
		if name == "dump": p.shift = -p.box.get_center(); p.box.position += p.shift
		k.parts.append(p)
	_kinds[name] = k; return k


## What a surface of a part is painted with: a page out of the city's book, but it remembers where it stood; or what the thing itself is made of ("=0": its first surface).
static func look(what: String, whose: String) -> Material:
	var key := whose + what if what.begins_with("=") else what; if _looks.has(key): return _looks[key]
	var m: Material
	if what == "dump": var s := (load("res://assets/landfill/things.tres") as ShaderMaterial).duplicate() as ShaderMaterial; s.shader = load("res://shaders/dump_loose.gdshader"); s.set_shader_parameter("lamp_map", load("res://assets/city_dress/lamps.png")); m = s
	elif what.begins_with("="): m = DressLens.thin((DressCells.piece(whose).mesh as Mesh).surface_get_material(int(what.substr(1))))
	else:
		var s := DressCells.material(what).duplicate() as ShaderMaterial; s.resource_name = "city " + what + " loose"; s.shader = load({ "book": "res://shaders/dress_loose.gdshader", "leaf": "res://shaders/dress_leaf_loose.gdshader", "print": "res://shaders/dress_print_loose.gdshader" }[what]); s.set_shader_parameter("lens", Vector2(DressLens.GONE, DressLens.THERE)); m = s
	_looks[key] = m; return m


## Something out of a bin: what lies in there often comes more often.
static var _lots: Array[Part] = []
static func rubbish(r: RandomNumberGenerator) -> Part:
	if _lots.is_empty(): for k in ["rubbish", "dump"]: for p in kind(k).parts: for i in p.often: _lots.append(p)
	return _lots[r.randi() % _lots.size()]
## And out of a letter box: letters, postcards, and now and then a parcel that somebody has shaken.
static var _mail: Array[Part] = []
static func post(r: RandomNumberGenerator) -> Part:
	if _mail.is_empty(): for p in kind("letters").parts: for i in p.often: _mail.append(p)
	return _mail[r.randi() % _mail.size()]
## The first part of that kind of thing whose name begins like that.
static func named(of: String, start: String) -> Part:
	for p in kind(of).parts: if p.name.begins_with(start): return p
	return null
static func paper(r: RandomNumberGenerator) -> Part: var p := kind("dump").parts; var n := "one_news_a" if r.randf() < 0.4 else "one_news_b" if r.randf() < 0.65 else "one_flyer"; return p[p.find_custom(func(q: Part) -> bool: return q.name == n)]


static func feel(sort: String) -> PhysicsMaterial:
	if not _feel.has(sort): var f := PhysicsMaterial.new(); f.bounce = SORTS[sort][1]; f.friction = SORTS[sort][2]; _feel[sort] = f
	return _feel[sort]


## The same shape for a copy of another size.
static func sized(s: Shape3D, k: float) -> Shape3D:
	if absf(k - 1.0) < 0.01: return s
	var key := [s, snappedf(k, 0.01)]; if _sized.has(key): return _sized[key]
	var r: Shape3D
	if s is SphereShape3D: r = SphereShape3D.new(); (r as SphereShape3D).radius = (s as SphereShape3D).radius * k
	else: r = DressCells._sized(s, k); r.margin = s.margin
	_sized[key] = r; return r
