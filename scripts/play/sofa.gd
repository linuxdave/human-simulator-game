class_name Sofa extends Prop
## Somewhere to lie down, wherever it happens to stand. Whoever has a nap wakes up at the other end of the day.

var sleeper: Human
var _t := 0.0
var _zed: Label3D


func _ready() -> void: add_to_group("usable")
func can_use(h: Human) -> bool: return sleeper == null and h.state == Human.WALK and not _held and global_basis.y.y > 0.85 and h.global_position.distance_to(global_position) < 2.2 and absf(h.global_position.y - global_position.y) < 1.3
func use_text() -> String: return "Have a nap"


func use(h: Human) -> void:
	sleeper = h; _t = 0.0; h.lie_down(self); sleeping = false
	if _zed == null: _zed = Beast.label(); _zed.modulate = Color(0.75, 0.86, 1.0, 0.0); add_child(_zed); _zed.top_level = true
	Bus.nap.emit(h)


## On your back, along the cushions, with your head on the arm.
func bed() -> Transform3D:
	var b := global_basis.orthonormalized(); return Transform3D(Basis(b.z, b.x, b.y), global_position + b.x * -0.86 + b.y * 0.13 + b.z * 0.10)
## Where to put your feet when you get up.
func beside() -> Vector3: var b := global_basis.orthonormalized(); return global_position + b.z * 1.0 + Vector3.UP * (0.15 - middle.y)


func _process(dt: float) -> void:
	if sleeper and (sleeper.state != Human.NAP or sleeper.bed != self): sleeper = null
	if _zed == null: return
	_t += dt; var s := fposmod(_t, 1.7) / 1.7; _zed.text = ["z", "Z", "zz", "Zzz"][int(_t / 1.7) % 4]; _zed.global_position = global_position + global_basis.x.normalized() * (0.8 + 0.25 * s) + Vector3.UP * (0.55 + s * 0.9); _zed.modulate.a = sin(s * PI) if sleeper else 0.0
