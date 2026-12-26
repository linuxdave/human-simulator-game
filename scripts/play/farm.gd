class_name Farm extends Node3D
## Everything that moves on Mooring: the animals, the windmill, the wheat, and the odd jobs.

var world: World
var human: Human
var plan: Dictionary
var beasts: Array[Beast] = []
var sails: Sails
var wheat: Wheat
var _tick := 0
var crop: MissionCrop
var counting: MissionSheep
var riding: MissionRide


func setup(w: World, h: Human) -> void:
	world = w; human = h; plan = Data.read("mooring"); _mill(); wheat = Wheat.new(); wheat.name = "Wheat"; world.add_child(wheat); wheat.setup(world.terrain, plan.field); world.wheat = wheat
	beasts = Beast.herd("mooring", w, h)


func missions(crowd: Crowd, done: Callable) -> void:
	crop = MissionCrop.new(); crop.name = "Crop"; add_child(crop); crop.setup(self); crop.finished.connect(done); counting = MissionSheep.new(); counting.name = "Counting"; add_child(counting); counting.setup(self, crowd); counting.finished.connect(done); riding = MissionRide.new(); riding.name = "Riding"; add_child(riding); riding.setup(); riding.finished.connect(done)
	Bus.greeted.connect(func(p: Person) -> void: if p.title == "Colin": counting.start() elif p.title == "Barnaby": crop.start())


func _mill() -> void: var m: Dictionary = plan.mill; var b := Basis(Vector3.UP, deg_to_rad(m.yaw)); sails = Sails.new(); sails.human = human; sails.wall = b; sails.transform = Transform3D(b, Vector3(m.at[0], m.at[1], m.at[2]) + b * Vector3(m.hub[0], m.hub[1], m.hub[2])); add_child(sails)


## Whoever walks through the wheat leaves a path.
func _physics_process(_dt: float) -> void:
	_tick += 1; if _tick % 3 != 0: return
	for who: Human in Human.all:
		var h := who.global_position; if not wheat.has(h) or not (who.is_on_floor() or who.perch() or who.state == Human.FLOP): continue
		var v := who.velocity; var wide := 0.42 if who.perch() == null else 0.75 if who.scooter or who.mount == null else float(who.mount.k.r) + 0.55
		if who.state == Human.FLOP: wide = 0.85
		wheat.tread(h, Vector2(v.x, v.z), wide); if _tick % 12 == 0 and Vector2(v.x, v.z).length() > 4.0: Fx.burst(world, h + Vector3.UP * 0.7, 7, 0.9, Vector2(0.03, 0.012), 2.2, 60.0, [Color(0.90, 0.72, 0.34), Color(0.75, 0.56, 0.22)], -3.0)
	var b := beasts[(_tick / 3) % beasts.size()] if not beasts.is_empty() else null; if b and wheat.has(b.global_position): wheat.tread(b.global_position, Vector2(b.linear_velocity.x, b.linear_velocity.z), float(b.k.r) + 0.12)


## The sails of the windmill go round with the wind, and a tongue holds on to them very well. The longer somebody hangs on, the faster they go.
class Sails extends AnimatableBody3D:
	const SLOW := 0.5
	const FAST := 1.75
	var human: Human
	var wall: Basis
	var long := 6.0
	var speed := SLOW
	var turn := 0.0

	func _ready() -> void:
		sync_to_physics = false; collision_layer = 8; collision_mask = 0; var g := MeshInstance3D.new(); g.mesh = Packs.mesh("farm", "mill_sails"); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; add_child(g); var a := g.mesh.get_aabb(); long = maxf(a.size.x, a.size.y) * 0.5
		for i in 2: var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(long * 2.0, 1.1, 0.3) if i == 0 else Vector3(1.1, long * 2.0, 0.3); c.shape = b; add_child(c)

	func lick_point(from: Vector3) -> Vector3:
		var best := Vector3.INF; for i in 4: var p := global_transform * (Vector3(cos(i * PI / 2.0), sin(i * PI / 2.0), 0) * long * 0.86); if p.distance_to(from) < best.distance_to(from): best = p
		return best
	func lick_weight() -> float: return 0.6
	func licked(_h: Human) -> bool: return true
	func _physics_process(dt: float) -> void: var held := Human.all.any(func(h: Human) -> bool: return h.tongue.state == Tongue.STUCK and h.tongue.body == self); speed = move_toward(speed, FAST if held else SLOW, dt * (0.35 if held else 0.25)); turn = fposmod(turn + speed * dt, TAU); basis = wall * Basis(Vector3.BACK, turn)
