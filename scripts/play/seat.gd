class_name Seat extends Node3D
## A place on a bench, a café chair or somebody's sofa, for as long as a player sits on it. It stands where the feet would, and looks the way one looks.

const HIGH := 0.46				# from the feet up to the seat
const TOWARDS := 0.40			# and from the seat to the feet
var tilt := Basis()
var lift := 0.0
var speed := 0.0
var before := Vector3.ZERO		# where one stands when one gets up
var place := {}					# the same seat in the book of the townspeople: nobody else sits down on one's lap
var _t := randf() * 9.0


static func at(where: Vector3, looks: Vector3, off: Vector3) -> Seat: var s := Seat.new(); s.position = where; s.rotation.y = atan2(looks.x, looks.z); s.before = off; return s
func _process(dt: float) -> void: _t += dt
func seat() -> Vector3: return Vector3(0, HIGH, 0)
func rack() -> Vector3: return Vector3(0.52, HIGH, 0.04)		# whoever comes along sits next to one
func foot(i: int) -> Vector3: var x := 1.0 if i == 0 else -1.0; return Vector3(x * 0.13, 0.085 + maxf(sin(_t * 1.7 + i * PI), 0.0) * 0.05, TOWARDS + sin(_t * 1.7 + i * PI) * 0.05)		# and dangles its feet
func grip(i: int) -> Vector3: var x := 1.0 if i == 0 else -1.0; return Vector3(x * 0.17, HIGH + 0.17, 0.27)
func leave() -> void:
	if not place.is_empty() and place.get("by") == self: place.by = null
	place = {}; queue_free()
