class_name FriendFace extends Node
## The face of one of Otto's friends: it blinks, looks about, talks and makes faces. With nothing to do it wears the expression of the drawing it was made after.
## Whoever moves the body moves the face as well (Person does, and only for those who are near), so far away it costs nothing. For a body without a Person: FriendFace.on(model).by_itself().

const NEAR := 25.0
const GAZE := 0.060					# how far the iris can go, in the picture of the eye
## name of a face -> how much of each shape. shut: how far the lids are down, 0..1. look: where the eyes go, (to his left, up).
const MOODS := {
	"proud": { "smile": 0.8, "brow_up": 0.7, "shut": 0.22, "look": Vector2(0.0, 0.35) }, "cheeky": { "smile": 0.7, "squint": 0.55, "brow_down": 0.6, "look": Vector2(0.75, 0.0) }, "oh": { "oh": 1.0, "brow_up": 1.0, "tongue_in": 1.0 },
	"sleepy": { "brow_up": 0.35, "shut": 0.62, "tongue_in": 1.0, "look": Vector2(0.0, -0.5) }, "happy": { "smile": 1.0, "squint": 0.8, "brow_up": 0.4 }, "tongue": { "tongue": 1.0, "squint": 0.4, "smile": 0.3 },
}
static var info: Dictionary

var skin: MeshInstance3D			# the part of the head that moves
var glance := Vector2.ZERO			# where the eyes are now
var _tongue_out := false			# it hangs out all the time, except when he talks
var _eyes: ShaderMaterial
var _at := {}						# shape -> its number in the mesh
var _now := {}						# shape -> how much of it there is
var _mood := ""
var _mood_left := 0.0
var _clock := 0.0
var _blink := 1.5					# seconds to the next one; below nothing: how long it has been going on
var _dart := 0.8					# seconds until the eyes go somewhere else
var _aim := Vector2.ZERO
var _talk := 0.0
var _r := RandomNumberGenerator.new()
var _head: BoneAttachment3D
var pose: FriendPose				# holds his head up
var lamps: RobotLamps				# (odd) only the robot has some


## For a body from assets/friends; anybody else has no such face, and gets null.
static func on(body: Node3D) -> FriendFace:
	var m: MeshInstance3D = null; for g: MeshInstance3D in body.find_children("m_face*", "MeshInstance3D", true, false): if g.mesh and g.mesh.get_blend_shape_count() > 0: m = g
	if m == null: return null
	if info.is_empty(): info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/friends/friends.json"))
	var f := FriendFace.new(); f.name = "Face"; f.skin = m; f._r.seed = hash(body.name); f._clock = f._r.randf() * 20.0; f._tongue_out = info.get(whose(body), {}).get("tongue_out", false)
	for i in m.mesh.get_blend_shape_count(): var n := String((m.mesh as ArrayMesh).get_blend_shape_name(i)); f._at[n] = i; f._now[n] = 0.0
	for g: MeshInstance3D in body.find_children("m_eyes*", "MeshInstance3D", true, false):
		var was := g.mesh.surface_get_material(0) as BaseMaterial3D; f._eyes = ShaderMaterial.new(); f._eyes.shader = preload("res://shaders/friend_eye.gdshader"); f._eyes.set_shader_parameter("colour", was.albedo_texture); g.set_surface_override_material(0, f._eyes)
	var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]; f._head = BoneAttachment3D.new(); f._head.bone_name = "head"; sk.add_child(f._head); f.pose = FriendPose.new(); f.pose.fit(info.get(whose(body), {})); sk.add_child(f.pose); f.set_process(false); body.add_child(f); f.lamps = RobotLamps.on(body, f._eyes); return f


## (odd) Whose body that is. Its name does not say it: the file and the node in it are called the same, and so Godot calls the outer one turtle2.
static func whose(body: Node) -> String: return body.scene_file_path.get_file().get_basename() if body.scene_file_path != "" else String(body.name)


## A body that nobody looks after: in a window, on a poster, in a picture.
func by_itself() -> FriendFace: set_process(true); return self
func _process(dt: float) -> void:
	var c := get_viewport().get_camera_3d(); if c == null: return
	var far := c.global_position.distance_to(_head.global_position); away(far); if far < NEAR: live(dt, false, c.global_position if far < 6.0 else Vector3.INF)


## Farther away than one could tell the difference, nobody holds his head up either.
func away(far: float) -> void: var on_ := far < 70.0; if pose.active != on_: pose.active = on_


## Makes a face for a while: proud, cheeky, oh, sleepy, happy or tongue. "" ends it.
func mood(m: String, secs := 3.0) -> void: _mood = m if MOODS.has(m) else ""; _mood_left = secs
func blink() -> void: _blink = 0.0


## One moment. talks: his mouth is busy. at: what he looks at; INF: whatever there is.
func live(dt: float, talks: bool, at := Vector3.INF) -> void:
	_clock += dt; if _mood_left > 0.0: _mood_left -= dt; if _mood_left <= 0.0: _mood = ""
	var m: Dictionary = MOODS.get(_mood, {}); var want := { "talk": 0.0, "smile": m.get("smile", 0.0), "oh": m.get("oh", 0.0), "brow_up": m.get("brow_up", 0.0), "brow_down": m.get("brow_down", 0.0), "squint": m.get("squint", 0.0), "tongue": 0.0 }
	# the tongue: some have it out, and pull it in to say something
	if _tongue_out: want.tongue = 1.0 if talks or m.has("tongue_in") else 0.0
	else: want.tongue = m.get("tongue", 0.0) if not talks else 0.0
	_talk = move_toward(_talk, 1.0 if talks else 0.0, dt * 7.0)
	if lamps: lamps.live(dt, _talk)		# (odd)
	if _talk > 0.0: var w := sin(_clock * 15.0 + 2.1 * sin(_clock * 6.1)); want.talk = _talk * clampf(0.52 + 0.55 * w, 0.0, 1.0); want.oh = maxf(want.oh, _talk * clampf(sin(_clock * 4.3) * 1.6 - 0.9, 0.0, 0.6)); want.brow_up = maxf(want.brow_up, _talk * clampf(sin(_clock * 1.9), 0.0, 0.5)); want.smile *= 0.5
	var quick := 1.0 - exp(-dt * (26.0 if _talk > 0.0 else 11.0)); for k: String in want: _to(k, lerpf(_now.get(k, 0.0), want[k], quick))
	# lids: down in a moment, up a little more slowly, every few seconds, now and then twice
	_blink -= dt; var shut: float = m.get("shut", 0.0)
	if _blink <= 0.0: var t := -_blink; shut = maxf(shut, clampf(t / 0.06, 0.0, 1.0) if t < 0.09 else 1.0 - clampf((t - 0.09) / 0.12, 0.0, 1.0)); if t > 0.21: _blink = 0.18 if _r.randf() < 0.14 else _r.randf_range(1.6, 5.2)
	_to("half", 1.0 - absf(shut * 2.0 - 1.0)); _to("blink", maxf(shut * 2.0 - 1.0, 0.0))
	# eyes: on whom he looks at, with a small jump now and then, as eyes do
	_dart -= dt
	if _dart <= 0.0: _dart = _r.randf_range(0.5, 2.6); _aim = Vector2(_r.randf_range(-0.9, 0.9), _r.randf_range(-0.35, 0.4)) if at == Vector3.INF else Vector2(_r.randf_range(-0.12, 0.12), _r.randf_range(-0.08, 0.08))
	var to := _aim; if at != Vector3.INF: var q := _head.global_transform.orthonormalized().affine_inverse() * at - Vector3(0, 0.16, 0.10); to += Vector2(clampf(atan2(q.x, maxf(q.z, 0.05)) / 0.6, -1.0, 1.0), clampf(atan2(q.y, maxf(Vector2(q.x, q.z).length(), 0.05)) / 0.6, -0.8, 0.8))
	to += m.get("look", Vector2.ZERO); glance = glance.lerp(to.limit_length(1.0), 1.0 - exp(-dt * 24.0)); if _eyes: _eyes.set_shader_parameter("look", glance * GAZE)


## The expression of the drawing.
func rest() -> void: _mood = ""; _talk = 0.0; _blink = 1.0; glance = Vector2.ZERO; for k: String in _now: _to(k, 0.0)
func _to(k: String, v: float) -> void:
	if v < 0.004: v = 0.0
	if _at.has(k) and _now[k] != v and (v == 0.0 or absf(v - _now[k]) > 0.004): _now[k] = v; skin.set_blend_shape_value(_at[k], v)
