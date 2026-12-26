extends Prop
## A fish having a look round. It flops about until somebody sends it home.
signal splash(f: Node)
var gone := false
var met := false		# has anybody licked, shoved or carried it yet? If not, it only came back for another look
var _next := 1.0


func grabbed() -> void: super(); met = true


func lick_weight() -> float: return 0.45


func _physics_process(dt: float) -> void:
	super(dt); if gone: return
	var w := get_parent().get_parent() as World; if w == null or w.terrain == null: return
	var p := global_position; var bed := w.terrain.height_at(p.x, p.z)
	if p.y < w.terrain.sea + 0.02 and bed < w.terrain.sea - 0.45:
		if met: gone = true; splash.emit(self)
		else: back()
		return
	_next -= dt
	if _next <= 0.0:
		_next = randf_range(0.7, 2.2); sleeping = false
		var homeward := Vector3(home.origin.x - p.x, 0, home.origin.z - p.z) * (0.5 if not met else 0.0)
		if linear_velocity.length() < 1.5: apply_central_impulse((Vector3(randf_range(-1, 1), randf_range(1.8, 3.1), randf_range(-1, 1)) + homeward.limit_length(1.2)) * mass); apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * mass * 0.35)
