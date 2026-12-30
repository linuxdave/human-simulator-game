class_name FriendHand extends BoneAttachment3D
## What one of Otto's friends has in his fist: the wand, the game pad, the comb, the scissors with the round ends, the lollipop.
##   FriendHand.give(person, "wand")          FriendHand.take(person)
## The things are models of their own (assets/friends/<who>_<thing>.gltf, made by tools/friends/things.py) and are made for the place inside the fist.

const FAR := 45.0					# from there on nobody can tell a comb from a finger
## The fist of the left hand as it is in the file, seen from the wrist: where the hole in it is, which way the thumb, the back of the hand and the forearm look. The other hand is its mirror image.
const HOLE := Vector3(0.017875, -0.039647, 0.036150)
const THUMB := Vector3(-0.657140, 0.324192, 0.680490)
const AHEAD := Vector3(0.505087, -0.480736, 0.716784)
const GRIP := Vector3(0.0891, 0.004, -0.0486)		# the game pad lies between both fists; this is where the left one is
var thing := ""
var _g: Node3D


## p: a Person, or only a body from assets/friends. The pad belongs into the left hand, and the right one takes hold of it whenever it is near; all the others go into either. -> the thing, or null if there is no such thing.
static func give(p: Node3D, what: String, left := false) -> FriendHand:
	take(p, left); var who: String = p.d.get("who", "") if p is Person else FriendFace.whose(p); var file := "res://assets/friends/%s_%s.gltf" % [who, what]; if not ResourceLoader.exists(file): return null
	var all := p.find_children("*", "Skeleton3D", true, false); if all.is_empty(): return null
	var o := FriendHand.new(); o.name = "InHandL" if left else "InHandR"; o.thing = what; o.bone_name = "handL" if left else "handR"; (all[0] as Skeleton3D).add_child(o); var g := (load(file) as PackedScene).instantiate() as Node3D; var m := Vector3.ONE if left else Vector3(-1, 1, 1); var y := THUMB * m; var z := AHEAD * m
	g.transform = Transform3D(Basis(y.cross(z), y, z), HOLE * m); o.add_child(g); o._g = g
	if what == "pad": g.transform = g.transform.translated_local(-GRIP); for q in all[0].get_children(): if q is FriendPose: q.pad = o
	for q: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): q.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; q.visibility_range_end = FAR
	return o


## The game pad: both fists have it as long as they are near each other, otherwise the left one alone. FriendPose asks for it, after it has moved the arms.
func align(sk: Skeleton3D) -> void:
	var l := sk.get_bone_global_pose(sk.find_bone("handL")); var a := l * HOLE; var b := sk.get_bone_global_pose(sk.find_bone("handR")) * (HOLE * Vector3(-1, 1, 1)); var k := smoothstep(0.36, 0.22, a.distance_to(b))
	var one := l.basis.orthonormalized() * Basis(THUMB.cross(AHEAD), THUMB, AHEAD); var c := sk.get_bone_global_pose(sk.find_bone("chest")).basis; var x := (a - b).normalized(); var z := x.cross((c.y + c.z * 0.22).normalized()).normalized(); var two := Basis(x, z.cross(x), z)
	var q := one.orthonormalized().slerp(two, k); _g.transform = l.affine_inverse() * Transform3D(q, (a - q * GRIP).lerp((a + b) * 0.5 - q * Vector3(0, GRIP.y, GRIP.z), k))


static func take(p: Node3D, left := false) -> void:
	for o in p.find_children("InHandL" if left else "InHandR", "BoneAttachment3D", true, false): o.get_parent().remove_child(o); o.queue_free()


## What he has there now, or "".
static func has(p: Node3D, left := false) -> String:
	for o in p.find_children("InHandL" if left else "InHandR", "BoneAttachment3D", true, false): return (o as FriendHand).thing
	return ""
