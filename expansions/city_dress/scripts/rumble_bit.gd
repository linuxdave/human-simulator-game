class_name RumbleBit extends RigidBody3D
## One loose piece of something that stood in the street. There is a heap of them, used over and over again (Rumble).
## Larger ones (BIG) are pushed about by cars, by feet and by each other. Small ones (LITTLE) know the ground, each other and what is larger than they are; paper only knows the ground. Nobody is ever stopped by either of them: a street full of chairs is no place to be locked up in.
const BIG := 1 << 8
const LITTLE := 1 << 9
const OPEN := 0.62				# how light it is at least in what was hidden before it came apart
var part: RumbleParts.Part
var of: RefCounted				# the thing it belongs to (Rumble.Fallen), or null: it came out of something
var home := Transform3D()		# where it belongs
var size := 1.0
var look: MeshInstance3D
var used := false
var loose := false				# something has touched it
var till := 0					# when it may go (milliseconds), if it belongs to nothing
var cool := 0					# until when nothing hits it again (ticks)
var was := Vector3.ZERO			# how fast it was a moment ago: a jerk makes a sound
var quiet := 0					# until when it makes no sound (ticks)
var age := 0.0				# seconds since it was touched
var wet := false				# it has fallen into the sea
var _stood := Vector3.ZERO


func _init() -> void:
	collision_layer = 0; collision_mask = 0; disable_mode = DISABLE_MODE_REMOVE; process_mode = Node.PROCESS_MODE_DISABLED; visible = false; can_sleep = true; freeze_mode = FREEZE_MODE_STATIC
	look = MeshInstance3D.new(); look.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; look.lod_bias = 3.0; look.set_meta("asset", "city_dress"); add_child(look); set_meta("asset", "city_dress")


## at: where the thing stands of which this is a part, as large as it is there.
func take(p: RumbleParts.Part, at: Transform3D) -> void:
	part = p; used = true; loose = false; size = at.basis.get_scale().x; var turn := at.basis.orthonormalized(); home = Transform3D(turn, at * p.at); var s: Array = RumbleParts.SORTS[p.sort]
	for o in get_shape_owners(): remove_shape_owner(o)
	for i in range(0, p.shapes.size(), 2): var o := create_shape_owner(self); var t: Transform3D = p.shapes[i + 1]; shape_owner_set_transform(o, Transform3D(t.basis, t.origin * size)); shape_owner_add_shape(o, RumbleParts.sized(p.shapes[i], size))
	mass = maxf(p.kg * size * size * size, 0.02); physics_material_override = RumbleParts.feel(p.sort); linear_damp = s[3]; angular_damp = s[4]; gravity_scale = s[5]; continuous_cd = false
	if p.sort == "cone": center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0, -0.13 * size, 0)
	else: center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_AUTO
	look.mesh = p.mesh; look.scale = Vector3.ONE * size; look.position = p.shift * size; for i in p.looks.size(): look.set_surface_override_material(i, p.looks[i])
	var h := at * Transform3D(Basis(), p.at); var b := h.basis; look.set_instance_shader_parameter("home_x", Vector4(b.x.x, b.y.x, b.z.x, h.origin.x)); look.set_instance_shader_parameter("home_y", Vector4(b.x.y, b.y.y, b.z.y, h.origin.y)); look.set_instance_shader_parameter("home_z", Vector4(b.x.z, b.y.z, b.z.z, h.origin.z)); _stood = at.origin; look.set_instance_shader_parameter("stood", Vector4(_stood.x, _stood.y, _stood.z, 0.0))
	was = Vector3.ZERO; quiet = 0; cool = 0; age = 0.0; wet = false


## There it is, in the place of the picture that stood there. asleep: nothing has touched it yet, so it stands like a rock (a body that only sleeps wakes up at once when something changes round it, and every tower of pizza boxes sags).
func show_up(asleep: bool) -> void:
	transform = home; linear_velocity = Vector3.ZERO; angular_velocity = Vector3.ZERO; visible = true
	if part.sort == "stay": reset_physics_interpolation(); return
	var little := part.small; collision_layer = LITTLE if little else BIG; collision_mask = (1 | 4 | BIG | LITTLE if little else 1 | 2 | 4 | 16 | BIG) | RumbleFolk.DOORS
	if part.sort in RumbleParts.FLAT: collision_mask = 1 | RumbleFolk.DOORS
	freeze = asleep; process_mode = Node.PROCESS_MODE_INHERIT; loose = not asleep; reset_physics_interpolation()


func wake_up() -> void:
	if freeze: freeze = false; look.set_instance_shader_parameter("stood", Vector4(_stood.x, _stood.y, _stood.z, OPEN))
	loose = true
	sleeping = false


## Its middle by weight, in its own frame.
func middle() -> Vector3: return center_of_mass if center_of_mass_mode == RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM else part.box.get_center() * size


## Not to be seen and not to be hit any more, until the thing it belongs to stands there again.
func hide_away() -> void: visible = false; collision_layer = 0; collision_mask = 0; process_mode = Node.PROCESS_MODE_DISABLED


func put_away() -> void:
	used = false; loose = false; of = null; hide_away(); part = null


## Something pushes it at p with the speed v, along n; a tin is lower than any bumper and any shoe, so it is pushed near its middle, or it would only spin. heavy: how heavy that is. Gives back how hard it was, in newton seconds.
func shove(v: Vector3, p: Vector3, n: Vector3, heavy: float, bounce_ := 0.3) -> float:
	wake_up(); var st := PhysicsServer3D.body_get_direct_state(get_rid()); if st == null: return 0.0
	var c := st.transform * st.center_of_mass_local; var r := (p - c).limit_length(part.r * size * (0.22 if part.small else 0.9)); var into := (v - linear_velocity - angular_velocity.cross(r)).dot(n); if into <= 0.05: return 0.0
	var w := st.inverse_inertia_tensor * r.cross(n); var j := (1.0 + bounce_) * into / (1.0 / heavy + 1.0 / mass + maxf(w.cross(r).dot(n), 0.0)); apply_impulse(n * j, c + r - global_position); return j
