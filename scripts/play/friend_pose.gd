class_name FriendPose extends SkeletonModifier3D
## The movements were recorded with grown-ups. Otto's friends have a head almost as big as the rest of them, and short arms.
## So this one holds their chin up, because otherwise all one would ever see is hair, and keeps their hands and elbows out of the head and the tummy.

const LOW := -0.05					# how far down they look before it gets hard, in radians
const ARMS := [["armL", "foreL", "handL"], ["armR", "foreR", "handR"]]
const HEAD := Vector3(0.275, 0.275, 0.240)			# the head with a fist against it: half of it to the side, up, to the front
const TUMMY := Vector3(0.180, 0.300, 0.165)
var head := HEAD					# (odd) the turtle and the robot are wider than the boys: "head" and "tummy" in friends.json
var tummy := TUMMY
var pad: FriendHand			# what he holds with both hands
var _neck := -1
var _head := -1
var _hips := -1
var _chest := -1
var _arms: Array[PackedInt32Array] = []


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton(); if sk == null: return
	if _neck < 0:
		_neck = sk.find_bone("neck"); _head = sk.find_bone("head"); _hips = sk.find_bone("hips"); _chest = sk.find_bone("chest")
		for q: Array in ARMS: _arms.append(PackedInt32Array([sk.find_bone(q[0]), sk.find_bone(q[1]), sk.find_bone(q[2])]))
	var lying := sk.get_bone_global_pose(_chest).basis.y.y < 0.45		# on the ground, or doing a somersault: then everything is as it is
	if not lying: _chin_up(sk)
	var h := sk.get_bone_global_pose(_head); var a := sk.get_bone_global_pose(_hips); var c := sk.get_bone_global_pose(_chest); var middle := Transform3D(c.basis, a.origin.lerp(c.origin, 0.62)); var skull := Transform3D(h.basis, h * Vector3(0.0, 0.205, 0.005))
	for q in _arms:
		var elbow := sk.get_bone_global_pose(q[1]).origin; var wrist := sk.get_bone_global_pose(q[2]).origin; var fist := wrist + (wrist - elbow).normalized() * 0.055; var go := _out(fist, middle, tummy); go += _out(fist + go, skull, head); var go2 := _out(elbow.lerp(wrist, 0.35) + go, skull, head * 0.93)
		if go.length_squared() + go2.length_squared() > 0.000004: LooseLimbs._reach(sk, q, wrist + go + go2)
	if is_instance_valid(pad): pad.align(sk)


## What friends.json knows about how wide he is.
func fit(d: Dictionary) -> void:
	if d.has("head"): head = Vector3(d.head[0], d.head[1], d.head[2])
	if d.has("tummy"): tummy = Vector3(d.tummy[0], d.tummy[1], d.tummy[2])


## Most of the way down the neck goes, it does not go.
func _chin_up(sk: Skeleton3D) -> void:
	var f := sk.get_bone_global_pose(_head).basis.z.normalized(); var e := asin(clampf(f.y, -1.0, 1.0)); var want := LOW + (e - LOW) * 0.22 if e < LOW else 0.38 + (e - 0.38) * 0.4 if e > 0.38 else e
	var axis := Vector3(f.z, 0.0, -f.x); if absf(want - e) < 0.002 or axis.length_squared() < 0.0001: return
	axis = axis.normalized(); var n := sk.get_bone_global_pose(_neck); n.basis = Basis(axis, (e - want) * 0.65) * n.basis; sk.set_bone_global_pose(_neck, n)
	var h := sk.get_bone_global_pose(_head); h.basis = Basis(axis, (e - want) * 0.35) * h.basis; sk.set_bone_global_pose(_head, h)


## How far something has to go to be outside of an egg.
static func _out(p: Vector3, egg: Transform3D, r: Vector3) -> Vector3:
	var q := (egg.basis.inverse() * (p - egg.origin)) / r; var l := q.length(); if l >= 1.0: return Vector3.ZERO
	if l < 0.01: q = Vector3(0, 0, 1); l = 1.0
	return egg.basis * (q / l * r) + egg.origin - p
