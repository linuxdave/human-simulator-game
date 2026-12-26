class_name LooseLimbs extends SkeletonModifier3D
## Takes the arms and legs of a recorded movement out of its hands while somebody is flying through the air.

const LIMBS := [["armL", "foreL", "handL"], ["armR", "foreR", "handR"], ["thighL", "shinL", "footL"], ["thighR", "shinR", "footR"]]
var floppy := Floppy.new()
var floor_at := Vector3.DOWN * 1000.0
var up := Vector3.UP
var speed := Vector3.ZERO
var fade := 0.0				# seconds left of letting go
var _bones: Array[PackedInt32Array] = []
var _long := PackedFloat32Array()
var _trunk := PackedInt32Array()


func _init() -> void: active = false
func begin(v: Vector3) -> void: speed = v; floppy.at.clear(); influence = 1.0; fade = 0.0; active = true
func finish() -> void: fade = 0.35


func _process(dt: float) -> void:
	if fade <= 0.0: return
	fade -= dt; influence = clampf(fade / 0.35, 0.0, 1.0); if fade <= 0.0: active = false


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton(); if sk == null: return
	if _bones.is_empty():
		_trunk = PackedInt32Array([sk.find_bone("hips"), sk.find_bone("neck")])
		for q: Array in LIMBS: _bones.append(PackedInt32Array([sk.find_bone(q[0]), sk.find_bone(q[1]), sk.find_bone(q[2])]))
	var world := sk.global_transform; var roots := PackedVector3Array(); var ends := PackedVector3Array(); _long.clear()
	for q in _bones: var a := world * sk.get_bone_global_pose(q[0]).origin; var m := world * sk.get_bone_global_pose(q[1]).origin; var c := world * sk.get_bone_global_pose(q[2]).origin; roots.append(a); ends.append(c); _long.append(a.distance_to(m) + m.distance_to(c))
	if floppy.at.is_empty(): floppy.take(ends, roots, speed)
	if fade <= 0.0: floppy.step(dt, roots, _long, floor_at, up, world * sk.get_bone_global_pose(_trunk[0]).origin, world * sk.get_bone_global_pose(_trunk[1]).origin)
	var back := world.affine_inverse()
	for i in _bones.size(): _reach(sk, _bones[i], back * floppy.at[i])


## Turns two bones so that the end of the second one gets to a point, bending the way they were bent before.
static func _reach(sk: Skeleton3D, q: PackedInt32Array, to: Vector3) -> void:
	var a := sk.get_bone_global_pose(q[0]); var m := sk.get_bone_global_pose(q[1]).origin; var c := sk.get_bone_global_pose(q[2]).origin; var l1 := a.origin.distance_to(m); var l2 := m.distance_to(c)
	var d := to - a.origin; var far := clampf(d.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.998); var dir := d.normalized() if d.length() > 0.001 else (c - a.origin).normalized(); var x := (far * far + l1 * l1 - l2 * l2) / (2.0 * far); var out := (m - a.origin) - dir * (m - a.origin).dot(dir)
	if out.length() < 0.004: out = a.basis.z.normalized() - dir * a.basis.z.normalized().dot(dir)
	var bend := a.origin + dir * x + out.normalized() * sqrt(maxf(l1 * l1 - x * x, 0.0)); var end := a.origin + dir * far
	sk.set_bone_global_pose(q[0], Transform3D(Basis(Quaternion((m - a.origin).normalized(), (bend - a.origin).normalized())) * a.basis, a.origin))
	var b := sk.get_bone_global_pose(q[1]); var tip := sk.get_bone_global_pose(q[2]).origin; sk.set_bone_global_pose(q[1], Transform3D(Basis(Quaternion((tip - b.origin).normalized(), (end - b.origin).normalized())) * b.basis, b.origin))
