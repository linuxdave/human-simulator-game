class_name Spot extends Node3D
## A place where one can press E: a ladder, a bell, a chain.

var reach := 1.6
var text := ""
var act := Callable()
var when := Callable()


static func at(where: Vector3, what: String, do: Callable, far := 1.6, only := Callable()) -> Spot: var s := Spot.new(); s.position = where; s.text = what; s.act = do; s.reach = far; s.when = only; return s
func _ready() -> void: add_to_group("usable")
func can_use(h: Human) -> bool: return h.global_position.distance_to(global_position) < reach and h.state in [Human.WALK, Human.SWIM] and (when.is_null() or when.call())
func use_text() -> String: return text
func use(_h: Human) -> void: act.call()
