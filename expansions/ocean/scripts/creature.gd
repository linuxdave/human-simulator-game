extends Node3D
## The creature as a puppet. It has no will of its own: the encounter sets the handles below and calls pose(delta).
## Local frame: nose towards -Z, back towards +Y, origin in the middle of the body, metres at scale 1.

const MODEL := preload("res://expansions/ocean/assets/creature/enormouth.glb")
const MATERIALS := {
	"skin": preload("res://expansions/ocean/materials/hide.tres"),
	"mouth": preload("res://expansions/ocean/materials/mouth.tres"),
	"tongue": preload("res://expansions/ocean/materials/tongue.tres"),
	"baleen": preload("res://expansions/ocean/materials/baleen.tres"),
	"eye": preload("res://expansions/ocean/materials/eye.tres"),
	"rock": preload("res://expansions/ocean/materials/rock.tres"),
	"wood": preload("res://expansions/ocean/materials/pole.tres"),
	"buoy": preload("res://expansions/ocean/materials/lifebuoy.tres"),
	"brass": preload("res://expansions/ocean/materials/lantern.tres"),
	"glass": preload("res://expansions/ocean/materials/flame.tres"),
}
const LENGTH := 32.9
const JAW_WIDE := 64.0
## Points on the animal at rest: [bone that carries it, position].
const ANCHORS := {
	"nose": ["Head", Vector3(0, 0.4, -16.0)],
	"chin": ["Jaw", Vector3(0, -0.6, -15.6)],
	"blowhole": ["Head", Vector3(0, 2.62, -9.2)],
	"palate": ["Head", Vector3(0, 0.6, -12.2)],
	"tongue": ["Tongue2", Vector3(0, -0.75, -12.2)],
	"tongue_tip": ["Tongue3", Vector3(0, -0.45, -13.9)],
	"fin": ["Spine3", Vector3(0.05, 4.7, 3.6)],
	"fluke": ["Tail", Vector3(0, 0, 15.2)],
	"flame": ["Lantern", Vector3(0, 2.88, -18.37)],
	"eye_l": ["Head", Vector3(-3.4, 0.38, -7.7)],
	"eye_r": ["Head", Vector3(3.4, 0.38, -7.8)],
	"back": ["Spine2", Vector3(0, 3.0, 0)],
	"belly": ["Spine2", Vector3(0, -3.3, -1.0)],
}
const EYE_AXIS := {"L": Vector3(-0.38723, 0.0, 0.92198), "R": Vector3(-0.38723, 0.0, -0.92198)}
const EYE_FORWARD := {"L": Vector3(-0.92183, -0.01844, -0.38717), "R": Vector3(0.92183, -0.01844, -0.38717)}

## 0 shut, 1 wide open.
var jaw := 0.0
## Throat pouch, 0 slack, 1 full.
var throat := 0.0
var cheeks := 0.0
## Where the lump travels (0 nose, 1 tail) and how far it sticks out, in metres.
var gulp_at := 0.0
var gulp_size := 0.0
## Tongue: degrees up (+) or down, and extra curl at the tip.
var tongue := 0.0
var tongue_curl := 0.0
## x is the animal's left, y its right. 0 open, 1 closed.
var lid_top := Vector2(0.35, 0.35)
var lid_low := Vector2(0.2, 0.2)
## -1 cross, 0 plain, 1 astonished.
var brow := Vector2.ZERO
## Where the eyes point, degrees: x to the front (+) or back, y up (+) or down.
var look := Vector2.ZERO
## A point in the world the eyes should meet, and how much they try (0..1).
var gaze := Vector3.ZERO
var gaze_weight := 0.0
## 1 makes the eyes stand out.
var pop := 0.0
var pupil := 1.0
var eye_glow := 0.0
var queasy := 0.0
## 1 shows only a dark shape.
var shade := 0.0
var wet := 1.0
## World height of the water, so that what is under it sinks into the deep.
var water_level := -10000.0
## Body: arch bends nose and tail up, curve bends both to the left, tail adds to the last joints only. Degrees in all.
var arch := 0.0
var curve := 0.0
var tail_lift := 0.0
var tail_twist := 0.0
var swim := 1.0
var swim_speed := 0.8
var flippers := 0.0
## The right flipper raised towards the nose, degrees: a wave, when the animal stands upright.
var wave := 0.0
## Lantern light, 0 dark, 1 lit.
var lantern := 1.0
## 1 lays the pole down along the nose, out of sight under water.
var lure_fold := 0.0

var skeleton: Skeleton3D
var light: OmniLight3D
var halo: MeshInstance3D
var _anim: AnimationPlayer
var _bone := {}
var _rest: Array[Vector3] = []
var _mats := {}
var _bob := Vector3.ZERO
var _bob_v := Vector3.ZERO
var _bob_ready := false
var _t := 0.0


func _ready() -> void:
	# Moved every drawn frame by the encounter, so engine interpolation would only add lag.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var model := MODEL.instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_anim.get_animation("swim").loop_mode = Animation.LOOP_LINEAR
	_anim.play("swim")
	for i in skeleton.get_bone_count():
		_bone[skeleton.get_bone_name(i)] = i
		_rest.append(skeleton.get_bone_global_rest(i).origin)
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		# the engine follows the bones; this is for what the skin shader pushes out: the gulp and the cheeks
		m.extra_cull_margin = 2.0
		for s in m.mesh.get_surface_count():
			var key := m.mesh.surface_get_material(s).resource_name
			if not _mats.has(key):
				_mats[key] = (MATERIALS[key] as Material).duplicate()
			m.set_surface_override_material(s, _mats[key])
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.66, 0.32)
	light.omni_range = 16.0
	light.omni_attenuation = 1.4
	light.light_specular = 0.6
	light.shadow_enabled = false
	add_child(light)
	pose.call_deferred(0.0)


func material(key: String) -> Material:
	return _mats[key]


func meshes() -> Array[MeshInstance3D]:
	var r: Array[MeshInstance3D] = []
	for m in skeleton.find_children("*", "MeshInstance3D", true, false):
		r.append(m)
	return r


## World position of a named point, following the pose.
func anchor(point: String) -> Vector3:
	var a: Array = ANCHORS[point]
	return global_transform * _carry(a[0], a[1])


func _carry(bone: String, at: Vector3) -> Vector3:
	var i: int = _bone[bone]
	return skeleton.get_bone_global_pose(i) * (at - _rest[i])


func _turn(bone: String, axis: Vector3, degrees: float) -> void:
	skeleton.set_bone_pose_rotation(_bone[bone], Quaternion(axis, deg_to_rad(degrees)))


func pose(delta: float) -> void:
	if not is_node_ready():
		return
	_t += delta
	_anim.advance(delta * swim_speed)
	# spine: the swim clip, scaled, with the bends on top
	for p: Array in [["Head", 0.26, 0.24], ["Spine1", 0.14, 0.16], ["Spine2", -0.10, -0.12], ["Spine3", -0.22, -0.22], ["Spine4", -0.26, -0.24], ["Tail", -0.16, -0.14]]:
		var i: int = _bone[p[0]]
		var q := Quaternion.IDENTITY.slerp(skeleton.get_bone_pose_rotation(i), swim) if p[0] != "Spine1" else Quaternion.IDENTITY
		var bend := Quaternion(Vector3.UP, deg_to_rad(curve * p[2])) * Quaternion(Vector3.RIGHT, deg_to_rad(arch * p[1]))
		if p[0] == "Spine4" or p[0] == "Tail":
			bend = bend * Quaternion(Vector3.RIGHT, deg_to_rad(-tail_lift * 0.5)) * Quaternion(Vector3.BACK, deg_to_rad(tail_twist * 0.5))
		skeleton.set_bone_pose_rotation(i, bend * q)
	for s: String in ["L", "R"]:
		var g := 1.0 if s == "R" else -1.0
		for n: String in ["FlipperTop", "FlipperMid", "FlipperBottom"]:
			var i: int = _bone[n + s]
			var q := Quaternion.IDENTITY.slerp(skeleton.get_bone_pose_rotation(i), swim)
			var turn := Quaternion(Vector3.BACK, deg_to_rad(flippers * g * 0.34))
			if s == "R" and wave != 0.0:
				turn = Quaternion(Vector3.UP, deg_to_rad(wave * (0.60 if n == "FlipperTop" else 0.24))) * turn
			skeleton.set_bone_pose_rotation(i, turn * q)
	# mouth
	_turn("Jaw", Vector3.RIGHT, -JAW_WIDE * jaw)
	skeleton.set_bone_pose_position(_bone["Throat"], _rest[_bone["Throat"]] - _rest[_bone["Jaw"]] + Vector3(0, -1.5 * throat, 0.35 * throat))
	_turn("Tongue1", Vector3.RIGHT, tongue * 0.45)
	_turn("Tongue2", Vector3.RIGHT, tongue * 0.35 + tongue_curl * 0.4)
	_turn("Tongue3", Vector3.RIGHT, tongue * 0.2 + tongue_curl * 0.6)
	# face
	for s: String in ["L", "R"]:
		var k := 0 if s == "L" else 1
		var ax: Vector3 = EYE_AXIS[s]
		var fw: Vector3 = EYE_FORWARD[s]
		var out := 1.0 if s == "R" else -1.0
		_turn("LidTop" + s, ax, lerpf(-27.0, 42.0, lid_top[k]))
		_turn("LidLow" + s, ax, -lerpf(-12.0, 31.0, lid_low[k]))
		var ei: int = _bone["Eye" + s]
		var aim := Quaternion(Vector3.UP, deg_to_rad(look.x * out)) * Quaternion(ax, deg_to_rad(-look.y))
		if gaze_weight > 0.0:
			var head := global_transform * skeleton.get_bone_global_pose(_bone["Head"])
			var to := (head.basis.inverse() * (gaze - global_transform * _carry("Head", _rest[ei]))).normalized()
			var across := fw.cross(to)
			if across.length() > 0.001:
				aim = aim.slerp(Quaternion(across.normalized(), minf(fw.angle_to(to), deg_to_rad(42.0))), gaze_weight)
		skeleton.set_bone_pose_rotation(ei, aim)
		var out_by := fw * 0.24 * pop
		for n: String in ["Eye", "LidTop", "LidLow"]:
			var bi2: int = _bone[n + s]
			skeleton.set_bone_pose_position(bi2, _rest[bi2] - _rest[_bone["Head"]] + out_by * (1.0 if n == "Eye" else 0.55))
		var b := brow[k]
		var bi: int = _bone["Brow" + s]
		skeleton.set_bone_pose_position(bi, _rest[bi] - _rest[_bone["Head"]] + Vector3(0, 0.42 * maxf(b, 0.0) + 0.30 * minf(b, 0.0), 0))
		skeleton.set_bone_pose_rotation(bi, Quaternion(fw, deg_to_rad((24.0 if b < 0.0 else 10.0) * b * out)))
	# lure and lantern
	var sway := sin(_t * 1.3) * 2.0
	for n: String in ["Lure1", "Lure2", "Lure3", "Lure4"]:
		_turn(n, Vector3.RIGHT, sway * 0.6 + sin(_t * 2.1 + float(_bone[n])) * 0.7 - (52.0 if n == "Lure1" else 4.0) * lure_fold)
	_swing(delta)
	# colours
	var hide := _mats["skin"] as ShaderMaterial
	hide.set_shader_parameter("gulp_at", gulp_at)
	hide.set_shader_parameter("gulp_size", gulp_size)
	hide.set_shader_parameter("cheeks", cheeks)
	hide.set_shader_parameter("queasy", queasy)
	hide.set_shader_parameter("shade", shade)
	hide.set_shader_parameter("wet", wet)
	hide.set_shader_parameter("water_level", water_level)
	(_mats["mouth"] as ShaderMaterial).set_shader_parameter("shade", shade)
	(_mats["tongue"] as ShaderMaterial).set_shader_parameter("shade", shade)
	(_mats["eye"] as ShaderMaterial).set_shader_parameter("pupil", pupil)
	(_mats["eye"] as ShaderMaterial).set_shader_parameter("glow", eye_glow)
	var flame := _mats["glass"] as StandardMaterial3D
	var flicker := 1.0 + 0.07 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0)
	flame.emission_energy_multiplier = 9.0 * lantern * flicker
	light.light_energy = 5.0 * lantern * flicker
	light.visible = lantern > 0.01
	light.position = _carry("Lantern", ANCHORS["flame"][1])


## The lantern hangs from the tip of the pole and always finds down again.
func _swing(delta: float) -> void:
	var i: int = _bone["Lantern"]
	skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)
	var hold := skeleton.get_bone_global_pose(i)
	var pivot := global_transform * hold.origin
	var length := 1.6 * global_basis.get_scale().y
	if not _bob_ready or _bob.distance_to(pivot) > length * 4.0:
		_bob = pivot + Vector3.DOWN * length
		_bob_v = Vector3.ZERO
		_bob_ready = true
	var steps := clampi(ceili(delta / 0.012), 0, 8)
	for s in steps:
		var h := minf(delta / float(steps), 0.02)
		_bob_v += Vector3.DOWN * 14.0 * h
		_bob_v *= exp(-1.1 * h)
		var was := _bob
		_bob = pivot + (_bob + _bob_v * h - pivot).normalized() * length
		_bob_v = ((_bob - was) / h).limit_length(30.0)
	var down := ((global_basis * hold.basis).inverse() * (_bob - pivot)).normalized()
	var axis := Vector3.DOWN.cross(down)
	if axis.length() > 0.0001:
		skeleton.set_bone_pose_rotation(i, Quaternion(axis.normalized(), Vector3.DOWN.angle_to(down)))


## Call after a cut, so that the lantern does not whip across the screen.
func settle() -> void:
	_bob_ready = false
