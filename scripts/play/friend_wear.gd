class_name FriendWear
## What one of Otto's friends can put on over what they are: assets/friends/<who>_<thing>.gltf, made by tools/friends/odd_things.py. In the bakery the turtle has a cap and an apron with flour on it; without them he looks as in his drawing.
##   FriendWear.put_on(person, "cap")          FriendWear.take_off(person, "cap")
## A cap sits on the head and goes where that goes. An apron has bones of its own, the same ones as the body, and moves with it. (What they hold in the hand is the business of FriendHand.)
const FAR := 60.0


## p: a Person, or only a body from assets/friends. -> what was put on, or null if there is no such thing.
static func put_on(p: Node3D, what: String) -> Node3D:
	take_off(p, what); var who: String = p.d.get("who", "") if p is Person else FriendFace.whose(p); var file := "res://assets/friends/%s_%s.gltf" % [who, what]; if not ResourceLoader.exists(file): return null
	var all := p.find_children("*", "Skeleton3D", true, false); if all.is_empty(): return null
	var sk: Skeleton3D = all[0]; var g: Node3D = (load(file) as PackedScene).instantiate(); var on: Node3D
	if g.find_children("*", "Skeleton3D", true, false).is_empty(): var head := BoneAttachment3D.new(); head.bone_name = "head"; sk.add_child(head); head.add_child(g); on = head
	else:
		var m: MeshInstance3D = g.find_children("*", "MeshInstance3D", true, false)[0]; m.owner = null; m.get_parent().remove_child(m); sk.add_child(m); m.skeleton = NodePath(".."); m.transform = Transform3D.IDENTITY; g.free(); on = m
	on.name = "Wears_" + what; for m: Node in [on] + on.find_children("*", "MeshInstance3D", true, false): if m is MeshInstance3D: (m as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; (m as MeshInstance3D).visibility_range_end = FAR
	return on


static func take_off(p: Node3D, what: String) -> void: for o in p.find_children("Wears_" + what, "", true, false): o.get_parent().remove_child(o); o.queue_free()
static func has(p: Node3D, what: String) -> bool: return not p.find_children("Wears_" + what, "", true, false).is_empty()
