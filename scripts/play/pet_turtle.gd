class_name PetTurtle extends PetBeast
## Olive. On foot she is not fast. When you run, she pulls everything in and slides along behind you, spinning.

var body: TurtleBody
var small := 0.5
var words: Array = []			# what she has to say just now
var still := false				# she is looking at something
var stare := Vector3.INF
var _lie := 0.0
var _spin := 0.0
var _tuck_for := 0.0


func _build() -> void:
	var d: Dictionary = Data.pets[id]; small = d.k; words = d.say; k = { "say": d.say, "tall": 1.42 * small, "run": 4.4 }; body = TurtleBody.make(d); model = Node3D.new(); add_child(model); model.add_child(body)
	_say = Beast.label(); add_child(_say); remove_from_group("usable")


func licked(h: Human) -> bool: super(h); body.tucked = true; _tuck_for = 1.2; return false


func _physics_process(dt: float) -> void:
	k.say = words; _tuck_for = maxf(_tuck_for - dt, 0.0)
	if still: _wiggle = maxf(_wiggle - dt * 1.3, 0.0); _speed = 0.0; _move(0.0); if stare.is_finite(): _yaw = lerp_angle(_yaw, atan2(stare.x - at.x, stare.z - at.z), 1.0 - exp(-dt * 2.0))
	if still: global_position = at; rotation = Vector3(0, _yaw, 0); return
	super(dt)


func _move(sp: float) -> void:
	if body.tucked: body.tucked = sp > 2.4 or _tuck_for > 0.0
	elif sp > 4.8: body.tucked = true
	body.speed = minf(sp, 2.0) if not body.tucked else 0.0; if body.tucked: _spin += sp * 1.3 / Engine.physics_ticks_per_second


func _process(dt: float) -> void:
	super(dt); if _said > 1.35: body.say_for(1.0)
	_lie = move_toward(_lie, 1.0 if body.tucked else 0.0, dt * (5.0 if body.tucked else 1.6)); var e := smoothstep(0.0, 1.0, _lie); if not body.tucked: _spin = lerp_angle(_spin, 0.0, 1.0 - exp(-dt * 5.0))
	body.transform = Transform3D(Basis(Vector3.UP, _spin), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, e * 1.571).scaled(Vector3.ONE * small), Vector3(0, e * 0.24 * small, -e * 0.70 * small))
	body.target = stare if still and stare.is_finite() else (human.mouth() if human and following and global_position.distance_to(human.global_position) < 7.0 else Vector3.INF); body.animate(dt)
