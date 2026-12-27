class_name DumpThing extends StaticBody3D
## Something that answers when it is licked, or when somebody presses the button next to it. What it does is up to whoever put it there.

var on_lick := Callable()			# (Human)
var on_use := Callable()			# (Human)
var words := Callable()				# (Human) -> String: what the button would do; empty: nothing just now
var reach := 2.2
var _reader: Human


static func make(parent: Node3D, called: String, at: Vector3, shape: Shape3D = null, layer := 8) -> DumpThing:
	var t := DumpThing.new(); t.name = called; t.collision_layer = layer if shape else 0; t.collision_mask = 0; t.position = at; if shape: var c := CollisionShape3D.new(); c.shape = shape; t.add_child(c)
	parent.add_child(t); return t


func usable(text: Callable, f: Callable, far := 2.2) -> DumpThing: words = text; on_use = f; reach = far; add_to_group("usable"); return self
func lick_point(_from: Vector3) -> Vector3: return global_position
func lick_weight() -> float: return -0.15
func licked(h: Human) -> bool:
	if on_lick.is_valid(): on_lick.call(h)
	return false
func can_use(h: Human) -> bool: _reader = h; return h.state == Human.WALK and global_position.distance_to(h.global_position + Vector3.UP * 0.9) < reach and String(words.call(h)) != ""
func use_text() -> String: return String(words.call(_reader)) if is_instance_valid(_reader) else ""
func use(h: Human) -> void: on_use.call(h)
