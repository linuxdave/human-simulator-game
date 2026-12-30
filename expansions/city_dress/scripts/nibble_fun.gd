class_name NibbleFun extends Node3D
## What one can do in New Nibbling besides looking: ring at every door, rummage in the bins, sit down on the benches, play with what lies about, and four small jobs.
## Where all of it is was worked out by tools/city_dress/dress_fun.py (data/city_dress/fun.json); what it says stands in data/city_dress/hand.json.

const PIECES := "res://assets/city_dress/pieces/"
static var _clean := {}
static var _own := {}
var main: Main
var gen: MuseCityGenerator
var crowd: MuseCrowd
var plan: Dictionary
var loose: NibbleLoose
var jobs: NibbleJobs
var talk: NibbleTalk
var toys: NibbleToys
var shops: NibbleShops
var friends: FriendShops
var roll: NibbleRoll
var life: NibbleLife
var noise: NibbleNoise
var hands: Array[NibbleHand] = []
var talk_later: Array[Array] = []		# what the toys want to be asked about: kind, where, which way it looks


static func register_data() -> void: NibbleLoose.register_data(); NibbleJobs.register_data(); FriendShops.register_data()


## A piece of the city's own that is going to be moved about.
static func mesh(called: String) -> Mesh:
	if not _own.has(called):
		var m: ArrayMesh = (load(PIECES + called + ".res") as ArrayMesh).duplicate(); for i in m.get_surface_count(): m.surface_set_material(i, clean(m.surface_get_name(i)))
		_own[called] = m
	return _own[called]
## The grime of the pieces is painted by where they stand: it would slide about on something that moves.
static func clean(part: String) -> ShaderMaterial:
	if not _clean.has(part): var m: ShaderMaterial = DressCells.material(part).duplicate(); m.set_shader_parameter("dirt", 0.0); _clean[part] = m
	return _clean[part]
static func place(q: Array) -> Transform3D: return Transform3D(Basis(Vector3.UP, float(q[3]) if q.size() > 3 else 0.0), Vector3(q[0], q[1], q[2]))
func picture(called: String, far: float) -> MeshInstance3D: var g := MeshInstance3D.new(); g.mesh = mesh(called); g.visibility_range_end = far; g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.set_meta("asset", called); return g


func setup(m: Main, g: MuseCityGenerator) -> void:
	main = m; gen = g; crowd = g.get_parent().get("people"); plan = Data.read("city_dress/fun")
	loose = NibbleLoose.new(); loose.name = "Loose"; add_child(loose); loose.setup(self)
	jobs = NibbleJobs.new(); jobs.name = "Jobs"; add_child(jobs); jobs.setup(self)
	noise = NibbleNoise.new(); noise.name = "Noise"; add_child(noise); noise.setup(self)
	toys = NibbleToys.new(); toys.name = "Toys"; add_child(toys); toys.setup(self)
	shops = NibbleShops.new(); shops.name = "Shops"; add_child(shops); shops.setup(self)
	friends = FriendShops.new(); friends.name = "Friends"; add_child(friends); friends.setup(self)
	var fronts := FriendFronts.new(); fronts.name = "Fronts"; add_child(fronts); fronts.setup(self)		# (boards) their signs, and who looks over them
	roll = NibbleRoll.new(); roll.name = "Roll"; add_child(roll); roll.setup(self)
	talk = NibbleTalk.new(); talk.name = "Talk"; add_child(talk); talk.setup(self)
	for who in 2: var h := NibbleHand.new(); h.name = "Hand%d" % who; h.who = who; h.talk = talk; add_child(h); hands.append(h)
	life = NibbleLife.new(); life.name = "Life"; add_child(life); life.setup(self)
	for q: Array in plan.get("plates", []): Signs.off_post(self, "hi_" + String(q[0]), "bye_" + String(q[0]), Vector3(q[1], q[2], q[3]), q[4], 2.36, q[5])		# where a quarter begins


func human(who: int) -> Human:
	for h in Human.all: if is_instance_valid(h) and h.player == who: return h
	return null
func near(at: Vector3, far: float) -> bool: return Human.all.any(func(h: Human) -> bool: return is_instance_valid(h) and h.global_position.distance_to(at) < far)
func tell(h: Human, line: String, secs := 3.2) -> void:
	if main.playing and is_instance_valid(h): main.ui.tell(h.player, line, secs)
func wait(secs: float) -> void: await get_tree().create_timer(secs).timeout
