class_name MuseHubCap extends Node3D
## A hub cap that has come off: it rolls away over the road, in a bend that gets narrower and narrower, leans over, and falls down spinning, faster and faster, wowowowow. Then it lies there until nobody looks.
const ROLLS := 3.3						# seconds; the sound (cap_roll) is just as long
const FALLS := 1.5
const R := 0.185
static var _disc: ArrayMesh
static var all: Array[MuseHubCap] = []
var t := 0.0
var fast := 5.5
var way := 0.0							# which way it rolls
var bend := 1.0							# and to which side it leans
var _spin := 0.0
var _turn := 0.0
var _floor := 0.0


static func forget() -> void: _disc = null; all.clear()
## One more, from there, that fast. There are never more than five.
static func roll(parent: Node, from: Vector3, v: Vector3) -> void:
	all.assign(all.filter(func(c: Variant) -> bool: return is_instance_valid(c))); if all.size() >= 5: all[0].queue_free(); all.remove_at(0)
	var c := MuseHubCap.new(); c.name = "HubCap"; c.fast = clampf(Vector2(v.x, v.z).length(), 3.5, 8.0); c.way = atan2(-v.x, -v.z); c.bend = 1.0 if randf() < 0.5 else -1.0; parent.add_child(c); c.global_position = from; c._floor = from.y - R; all.append(c); Sfx.play("cap_roll", from, -4.0)


static func disc() -> ArrayMesh:
	if _disc: return _disc
	var k := MuseKit.new(); k.use(MuseCars.CHROME, 0, MuseCars.W); k.lathe(PackedVector2Array([Vector2(0.0, -0.004), Vector2(R * 0.93, -0.010), Vector2(R, -0.006), Vector2(R, 0.004), Vector2(R * 0.95, 0.014), Vector2(R * 0.86, 0.015), Vector2(R * 0.80, 0.004), Vector2(R * 0.60, 0.006), Vector2(R * 0.54, 0.022), Vector2(R * 0.40, 0.034), Vector2(R * 0.22, 0.042), Vector2(0.0, 0.046)]), Vector3.ZERO, 48, 0.0, TAU, true)
	k.use(MuseCars.TONE, 0, Color(0.70, 0.10, 0.07)); k.lathe(PackedVector2Array([Vector2(R * 0.17, 0.0445), Vector2(R * 0.10, 0.0475), Vector2(0.0, 0.0480)]), Vector3.ZERO, 24, 0.0, TAU, true); k.use(MuseCars.DARK, 0, Color(0.02, 0.02, 0.022)); for i in 12: var a := TAU * i / 12.0; k.xf = Transform3D(Basis(Vector3.UP, a), Vector3.ZERO); k.box(Vector3(R * 0.70, 0.0062, 0), Vector3(R * 0.13, 0.004, 0.016))
	k.xf = Transform3D(); _disc = k.mesh(); _disc.surface_set_material(0, MuseCars.material()); return _disc


func _ready() -> void: physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; var g := MeshInstance3D.new(); g.name = "Disc"; g.mesh = disc(); g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(g)


func _process(dt: float) -> void:
	t += dt; var p := global_position; var space := get_world_3d().direct_space_state; var u := clampf(t / ROLLS, 0.0, 1.0); var v := fast * (1.0 - u) * (1.0 - u * 0.35) + 0.12; if t > ROLLS: v = 0.0
	var go := Vector3(-sin(way), 0, -cos(way)); if v > 0.4: var w := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.1, p + Vector3.UP * 0.1 + go * (0.22 + v * dt), 1 | 4)); if not w.is_empty() and w.normal.y < 0.6: var off := go.bounce(w.normal); way = atan2(-off.x, -off.z); go = Vector3(-sin(way), 0, -cos(way)); Sfx.play("city_lid", p, -14.0, 1.7)
	way += bend * dt * lerpf(0.35, 4.6, u * u) * (1.0 if v > 0.0 else 0.0); p += go * v * dt; _spin += v * dt / R
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.35, p + Vector3.DOWN * 3.0, 1)); var ground: float = r.position.y if not r.is_empty() else _floor; _floor = maxf(ground, _floor - dt * 5.0) if ground < _floor else lerpf(_floor, ground, 1.0 - exp(-dt * 25.0))
	# Upright at first, more and more to the side; then, on its edge, round and round, flatter and flatter.
	var fall := clampf((t - ROLLS) / FALLS, 0.0, 1.0); var lean := lerpf(0.10, 0.62, u * u) if fall == 0.0 else lerpf(0.62, PI / 2.0 - 0.012, sqrt(fall)); if fall > 0.0 and fall < 1.0: _turn += dt * lerpf(7.0, 46.0, fall * fall)
	var low := R * cos(lean) + 0.008; global_position = Vector3(p.x, _floor + low, p.z); var b := Basis(Vector3.UP, way + bend * _turn) * Basis(Vector3.BACK, bend * (lean if fall < 1.0 else PI / 2.0)) * Basis(Vector3.RIGHT, -_spin); global_basis = b * Basis(Vector3.BACK, -bend * PI / 2.0)
	if fall >= 1.0: set_process(false); get_tree().create_timer(24.0).timeout.connect(_leave)
func _leave() -> void:
	if not is_inside_tree(): return
	if Rumble.seen(global_position, 60.0): get_tree().create_timer(6.0).timeout.connect(_leave)
	else: queue_free()
