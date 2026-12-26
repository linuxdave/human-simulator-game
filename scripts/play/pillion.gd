class_name Pillion extends Node3D
## The place behind somebody who is riding: a cow, an elephant, a scooter. One holds on to their shoulders.

const BACK := 0.50
var host: Human
var _was := Basis()


func _under() -> Node3D: return host.perch() if is_instance_valid(host) else null
var tilt: Basis:
	get:
		var u := _under(); if u: _was = u.tilt
		return _was
var lift: float:
	get: return _under().lift if _under() else 0.0
var speed: float:
	get: return _under().speed if _under() else 0.0
func seat() -> Vector3: var u := _under(); return (u.seat() if u else Vector3(0, 0.6, 0)) + Vector3(0, 0.03, -BACK)
func rack() -> Vector3: return seat() + Vector3(0, 0.02, -0.4)
func foot(i: int) -> Vector3: var u := _under(); return (u.foot(i) if u else Vector3(0.2 if i == 0 else -0.2, 0.1, 0.1)) + Vector3(0, 0.05, -BACK - 0.04)
func grip(i: int) -> Vector3: return seat() + Vector3(0.17 if i == 0 else -0.17, 0.60, BACK - 0.10)
