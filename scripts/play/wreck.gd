class_name Wreck extends Deck
## The Overconfident Custard, sister ship of the Reluctant Pudding. She sailed out past the buoys. When the lake comes up, she floats again.

const REST := Vector3(-6.0, -1.95, 0.6)			# where she lies on the bottom
const YAW := PI / 2.0								# her bow points at the way out
const SEAT := Vector3(-0.15, 3.99, -8.9)			# where the Captain stands
var belly: Belly
var afloat := 0.0
var _t := 0.0
var _hop := 0.0
var _hop_v := 0.0
var lamp: OmniLight3D


func setup(b: Belly) -> void:
	belly = b; sync_to_physics = false; collision_layer = 1; collision_mask = 0; process_physics_priority = -10; set_meta("surface", "deck"); if Ship.spec.is_empty(): Ship.spec = Data.read("ship")
	var g := MeshInstance3D.new(); g.mesh = Packs.mesh("ship", "ship_hull"); g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(g); var wood := g.mesh.surface_get_material(0)
	for q: Array in [[0, 0.22, 3.0], [1, 0.13, -8.0], [2, 0.36, 2.0]]:		# what is left of three masts
		var m: Array = Ship.spec.masts[int(q[0])]; var foot := Ship._v(m[0]); var top := Ship._v(m[1]); var long: float = foot.distance_to(top) * q[1]; var s := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = float(m[2]) * 0.8; c.bottom_radius = m[2]; c.height = long; c.radial_segments = 14; s.mesh = c; s.material_override = _wood(wood); s.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(q[2])), foot) * Transform3D(Basis(), Vector3.UP * long * 0.5); add_child(s); _solid(s.transform, long, m[2])
	var f := PackedVector3Array(); var v: Array = Ship.spec.deck; f.resize(v.size() / 3); for i in f.size(): f[i] = Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2])
	var col := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(f); col.shape = sh; add_child(col)
	var lamp_mesh := MeshInstance3D.new(); lamp_mesh.mesh = Packs.mesh("lost", "barn_lamp"); lamp_mesh.position = Vector3(0.0, 6.55, -6.05); lamp_mesh.scale = Vector3.ONE * 1.3; lamp_mesh.rotation.y = PI; add_child(lamp_mesh)		# on the last mast, where he can read by it
	var bulb := MeshInstance3D.new(); var ball := SphereMesh.new(); ball.radius = 0.09; ball.height = 0.18; bulb.mesh = ball; var hot := StandardMaterial3D.new(); hot.albedo_color = Color(1.0, 0.8, 0.5); hot.emission_enabled = true; hot.emission = Color(1.0, 0.72, 0.36); hot.emission_energy_multiplier = 9.0; bulb.material_override = hot; bulb.position = Vector3(0.0, 6.16, -6.39); bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bulb)
	lamp = OmniLight3D.new(); lamp.position = Vector3(0.0, 6.0, -6.55); lamp.omni_range = 17.0; lamp.omni_attenuation = 1.1; lamp.light_color = Color(1.0, 0.74, 0.42); lamp.light_energy = 3.2; lamp.shadow_enabled = true; lamp.light_volumetric_fog_energy = 1.2; add_child(lamp)
	var stern := OmniLight3D.new(); stern.position = Vector3(0.0, 5.7, -10.75); stern.omni_range = 5.5; stern.light_color = Color(1.0, 0.70, 0.36); stern.light_energy = 1.6; stern.light_volumetric_fog_energy = 0.6; add_child(stern); var halo := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE; halo.mesh = q; halo.scale = Vector3.ONE * 1.3; halo.position = Vector3(0.0, 5.56, -10.08); halo.material_override = _halo(); halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(halo)		# the big lantern at the back still burns, too
	reset()


## A soft glow round a lamp.
func _halo() -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = preload("res://shaders/halo.gdshader"); m.set_shader_parameter("tone", Color(1.0, 0.66, 0.30)); m.set_shader_parameter("nearer", 0.45); return m


func _wood(m: Material) -> StandardMaterial3D: var w := StandardMaterial3D.new(); w.albedo_color = Color(0.42, 0.33, 0.25); w.roughness = 0.85; w.albedo_texture = m.albedo_texture if m is StandardMaterial3D else null; w.uv1_scale = Vector3(0.4, 0.6, 0.4); return w
func _solid(t: Transform3D, long: float, r: float) -> void: var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = r; s.height = long + r * 2.0; c.shape = s; c.transform = t; add_child(c)


func reset() -> void: _hop = 0.0; _hop_v = 0.0; _place(0.0); velocity = Vector3.ZERO; reset_physics_interpolation()
func bump(v: float) -> void: _hop_v += v
func holds(p: Vector3) -> bool: var q := global_transform.affine_inverse() * p; return absf(q.x) < 2.9 and q.z > -10.6 and q.z < 13.5 and q.y > 1.1 and q.y < 16.0
func berth_for(place: int) -> Vector3: return global_transform * (Ship._v(Ship.spec.waist) + Vector3(0.7 * (1 if place % 2 else -1), 0.05, 0.9 * place))


func _place(dt: float) -> void:
	_t += dt; var up := belly.risen(); afloat = smoothstep(0.2, 2.8, up); _hop_v += (-_hop * 42.0 - _hop_v * 5.0) * dt; _hop += _hop_v * dt
	var y := lerpf(REST.y, up - 0.45, afloat) + _hop * 0.35 + 0.06 * afloat * sin(_t * 0.9); var roll := lerpf(0.22, 0.025 * sin(_t * 0.63), afloat); var pitch := lerpf(0.09, 0.02 * sin(_t * 0.47 + 1.0), afloat) + _hop * 0.05
	transform = Transform3D(Basis(Vector3.UP, YAW) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll), Vector3(REST.x, y, REST.z))


func _physics_process(dt: float) -> void: var was := position; _place(dt); velocity = (position - was) / dt; spin = 0.0
func _process(_dt: float) -> void: lamp.light_energy = 3.2 * (1.0 + 0.06 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0))
