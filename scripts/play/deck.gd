class_name Deck extends AnimatableBody3D
## Something large that moves and can be stood on: a ship, or a whale. Whoever stands on it, or has just jumped off it, moves along.

var velocity := Vector3.ZERO
var spin := 0.0					# radians a second
var dizzy := false				# small and quick, like a roundabout: the view stands still over its middle while somebody goes round on it, and does not turn with it


func holds(_p: Vector3) -> bool: return false
func going(p: Vector3) -> Vector3: return velocity + Vector3(0, spin, 0).cross(p - global_position)
## Where company stands.
func berth_for(place: int) -> Vector3: return global_transform * Vector3(0.6 * (1 if place % 2 else -1), 2.0, -0.8 * place)
