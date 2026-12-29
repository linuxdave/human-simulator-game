class_name UnBehind extends Node3D
## Behind the sky. It is held up by beams, somebody is painting tomorrow, yesterday leans against the wall, and there are always a few spare moons.
## It is dark in here, because the sky is in the way; only through the slit a bar of afternoon comes in.

const SLIT := 0.6791			# the angle of the slit in the sky, seen from the bed
const ROUND := 215.0
const FLOOR := 12.0
var life: UnLife
var s: UnScenery


## So far along the sky from the slit (to the left if one has just come in, and in metres), so far behind it, so high.
static func spot(along: float, out: float, up := 0.0) -> Vector3: var a := SLIT + along / ROUND; return Vector3(cos(a) * (ROUND + out), FLOOR + up, sin(a) * (ROUND + out))
## Which way somebody looks who has the sky at their back, turned by so many degrees.
static func way(along: float, turn := 0.0) -> float: var a := SLIT + along / ROUND; return atan2(cos(a), sin(a)) + deg_to_rad(turn)


func setup(l: UnLife) -> void:
	life = l; s = l.scenery; name = "Behind"; var cloth := s._sheet("backcloth", Vector3.ZERO, { "tile": 2.2, "sway": 0.0 }); cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.solids.add_child(UnKit.solid(cloth, "cloth"))
	var shade := UnKit.cast("sky_shade"); var m := StandardMaterial3D.new(); m.cull_mode = BaseMaterial3D.CULL_DISABLED; shade.material_override = m; shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; s.add_child(shade)
	var y := way(-9.0, 0.0); var words := UnKit.cast("stencil", spot(-9.6, 1.10, 9.4), 1.15, { "tile": 0.5 }); words.rotation = Vector3(-0.02, y, 0.035); words.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.add_child(words)
	_braces(); _tomorrow(); _yesterday(); _moons(); _bits(); _dim()


func _put(id: String, at: Vector3, k: float, yaw: float, o := {}, solid := "", convex := true) -> MeshInstance3D:
	var g := UnKit.scan(id, at, k, rad_to_deg(yaw), o) if ResourceLoader.exists(UnKit.HOME + "scan/" + id + ".res") else UnKit.cast(id, at, k, o); g.rotation.y = yaw; return s.put(g, solid, convex)
## A beam from one place to another.
func _beam(a: Vector3, b: Vector3, thick := 1.5) -> void:
	var d := b - a; var g := UnKit.cast("timber", (a + b) * 0.5, 1.0, { "tile": 0.8 }); var x := d.normalized(); var z := x.cross(Vector3.UP if absf(x.y) < 0.95 else Vector3.BACK).normalized(); g.basis = Basis(x, z.cross(x), z).scaled_local(Vector3(d.length() / 4.0, thick, thick)); s.add_child(g)
	var q := StaticBody3D.new(); q.collision_layer = 1; var c := CollisionShape3D.new(); var e := BoxShape3D.new(); e.size = Vector3(d.length(), 0.12 * thick, 0.17 * thick); c.shape = e; q.add_child(c); q.transform = Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5); q.set_meta("surface", "wood"); s.solids.add_child(q)


## What holds the sky up. On every beam there lies a bag of sand, for when it is windy.
func _braces() -> void:
	for i in range(-6, 7):
		var a := i * 9.6 + (3.2 if i >= 0 else -3.2); if i == 0: a = 7.4
		if absf(a) > 62.0: continue
		var high := 7.2 + 1.3 * sin(i * 2.1); _beam(spot(a, 0.5, -0.1), spot(a, 0.7, high + 1.2), 1.7); _beam(spot(a, 5.4, 0.0), spot(a, 0.8, high), 1.5); _beam(spot(a, 0.8, 0.10), spot(a, 5.9, 0.10), 1.3); _put("sandbag", spot(a + 0.10, 5.0, 1.22), 1.15, i * 1.3, { "tile": 0.5 }).rotate_object_local(Vector3.RIGHT, 0.05)
	# bags of sand on long ropes, from somewhere above
	for q: Array in [[-9.0, 12.0, 6.5], [13.5, 16.0, 5.0], [-27.0, 18.0, 7.5], [31.0, 10.5, 9.0], [5.0, 22.0, 8.0], [-44.0, 14.0, 6.0], [46.0, 19.0, 6.5]]:
		var at := spot(q[0], q[1], q[2]); s.add_child(UnKit.cast("sandbag", at, 1.3, { "tile": 0.5 })); for j in 4: s.add_child(UnKit.cast("cord", at + Vector3(0, j * 5.88 * 1.4, 0), 1.4, { "tile": 0.5 }))


## Madame Undercoat's easel. The picture on it is of the day after this one.
func _tomorrow() -> void:
	var at := spot(-17.0, 13.0); var y := way(-17.0, 180.0 + 38.0); var g := _picture(at + Vector3(0, 0.62, 0), y, 5.6, -0.13, "tomorrow", Rect2(0, 0, 1, 1), Color(1.35, 1.3, 1.4)); var x := g.global_basis.x.normalized() if g.is_inside_tree() else Basis(Vector3.UP, y).x; var z := Basis(Vector3.UP, y).z
	for side: float in [-1.0, 1.0]: _beam(at + x * side * 2.1 + z * 0.55, at + x * side * 1.2 - z * 0.72 + Vector3(0, 5.9, 0), 1.3)
	_beam(at - z * 2.9, at - z * 0.8 + Vector3(0, 5.6, 0), 1.3); _beam(at + x * -2.3 + z * 0.62 + Vector3(0, 0.52, 0), at + x * 2.3 + z * 0.62 + Vector3(0, 0.52, 0), 1.5)
	var w := _put("sign_wet", at + x * 3.4 + z * 1.0 + Vector3(0, 0.36, 0), 1.25, y - 0.35, { "tile": 0.5 }); w.rotate_object_local(Vector3.RIGHT, -0.22)
	for q: Array in [[-2.7, 1.7, 1.0, 0.4], [-3.3, 1.2, 1.15, 2.0], [-2.2, 2.4, 0.9, 4.0], [2.3, 1.9, 1.05, 1.1]]: _put("bucket", at + x * float(q[0]) + z * float(q[1]), q[2], q[3], { "tile": 0.5 }, "wood")
	var l := _put("ladder", at + x * -4.2 + z * -0.4, 2.3, y + 0.5, { "bright": 0.24, "wash": Color(0.95, 0.80, 0.62) }, "wood", false); l.name = "Ladder"; _lamp(at + x * -2.4 + z * 3.0, 5.0)


## A framed picture, five metres high if one likes, with a piece of one of the views in it (tools/unplace/views.gd).
func _picture(at: Vector3, yaw: float, k: float, lean: float, what: String, piece: Rect2, tone: Color) -> MeshInstance3D:
	var g := UnKit.scan("frame", at, k, 0.0, { "bright": 0.20, "wash": Color(1.0, 0.82, 0.55) }); g.basis = (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean)).scaled(Vector3.ONE * k); var m := StandardMaterial3D.new(); var file := UnKit.HOME + what + ".webp"; m.albedo_texture = UnKit.fetch(file if ResourceLoader.exists(file) else UnKit.HOME + "far.webp"); m.albedo_color = tone; m.uv1_scale = Vector3(piece.size.x, piece.size.y, 1.0); m.uv1_offset = Vector3(piece.position.x, piece.position.y, 0.0); m.roughness = 0.42; m.metallic_specular = 0.4
	for i in g.mesh.get_surface_count(): if String((g.mesh as ArrayMesh).surface_get_name(i)).contains("canvas"): g.set_surface_override_material(i, m)
	s.put(g, "wood", true); return g


## The days that have been used. They are kept, one never knows. All of them were in here, there was nowhere else.
func _yesterday() -> void:
	for q: Array in [[-35.0, 2.2, 4.4, 0.20, "tea", 0.62, 0.10, Color(1.7, 1.45, 1.15)], [-39.5, 2.9, 5.6, 0.24, "bed", 0.31, 0.20, Color(1.55, 1.36, 1.12)], [-43.0, 2.0, 3.6, 0.18, "choir", 0.68, 0.20, Color(2.0, 1.7, 1.35)], [-37.4, 3.7, 3.0, 0.30, "foyer", 0.34, 0.28, Color(1.5, 1.28, 1.02)], [-51.0, 2.4, 5.0, 0.22, "herd", 0.25, 0.32, Color(2.0, 1.75, 1.4)]]:
		_picture(spot(q[0], q[1], 0.05), way(q[0], 6.0 * sin(float(q[0]))), q[2], -float(q[3]), "view_" + String(q[4]), Rect2(q[5], q[6], 0.31, 0.50), q[7])
	_lamp(spot(-39.0, 9.0), 4.6)


## Spare ones, by size. One of them has fallen asleep on the shelf.
func _moons() -> void:
	for q: Array in [[21.0, 9.0, 5.2, 0.3], [27.0, 7.4, 3.6, 1.4], [31.0, 10.8, 6.8, 2.6], [38.5, 8.4, 4.4, 4.0], [24.2, 13.6, 2.2, 5.1], [28.4, 14.4, 1.5, 0.9], [35.0, 15.8, 2.8, 3.3]]: _put("moonrock", spot(q[0], q[1], -0.08 * float(q[2])), q[2], q[3], { "grey": 0.8, "bright": 0.62, "wash": Color(1.0, 0.94, 0.80) }, "stone")
	var b := _put("sign_moons", spot(24.6, 16.6, 0.85), 1.5, way(24.6, 172.0), { "tile": 0.5 }); b.rotate_object_local(Vector3.RIGHT, -0.05); for side: float in [-0.8, 0.8]: _beam(spot(24.6 + side, 16.7, 0.0), spot(24.6 + side, 16.7, 1.3), 0.7)
	var f := UnFace.make("moon", 1.15); f.lid = 1.0; f.mouth = 0.12; f.position = spot(19.2, 13.0, 1.75); f.rotation = Vector3(-0.35, way(19.2, 62.0), 0.10); f.lively = 0.3; add_child(f); var cap := UnKit.cast("moon_cap", Vector3.ZERO, 1.0, { "tile": 0.34 }); f.add_child(cap); _put("suitcase", spot(19.2, 13.0, 0.0), 2.6, way(19.2, 62.0), { "bright": 0.14 }, "wood"); _lamp(spot(27.0, 17.5), 5.2)


## Things that are not needed until later.
func _bits() -> void:
	_put("projector", spot(11.0, 19.0, 1.62), 3.6, way(11.0, 180.0), {}, "wood"); for q: Array in [[11.0, 19.0, 0.0, 2.9, 0.1], [12.4, 19.9, 0.0, 2.2, 1.2]]: _put("suitcase", spot(q[0], q[1], q[2]), q[3], q[4], { "bright": 0.16, "wash": Color(0.9, 0.7, 0.6) }, "wood")
	var beam := SpotLight3D.new(); beam.position = spot(11.0, 18.2, 2.2); s.add_child(beam); beam.look_at_from_position(beam.position, spot(6.0, 0.0, 8.0)); beam.spot_range = 26.0; beam.spot_angle = 15.0; beam.light_color = Color(1.0, 0.86, 0.62); beam.light_energy = 7.0; beam.layers = Unplace.OWN; beam.light_cull_mask = Unplace.OWN; beam.light_volumetric_fog_energy = 3.0; beam.distance_fade_enabled = true; beam.distance_fade_begin = 70.0
	_put("horse", spot(-7.5, 17.0, 0.0), 9.0, 0.7, { "grey": 0.6, "bright": 0.34, "wash": Color(1.0, 0.72, 0.62) }, "stone"); _put("cat", spot(16.4, 8.2, 0.0), 4.2, way(16.4, 60.0), { "bright": 0.30, "wash": Color(0.8, 0.86, 1.0) }, "stone"); _put("ladder", spot(6.6, 3.4, 0.0), 3.0, way(6.6, 95.0), {}, "wood", false); _put("mirror", spot(-5.6, 9.5, 0.0), 3.2, way(-5.6, 150.0), {}, "wood"); _put("candles", spot(-10.5, 20.5, 0.0), 1.9, 0.3, {}, "")
	for q: Array in [[-24.0, 20.0, 1.5, 2.0, Color(0.7, 0.4, 0.6)], [-26.5, 21.0, 1.5, 2.7, Color(0.4, 0.6, 0.7)], [43.0, 18.0, 1.5, 0.4, Color(0.8, 0.6, 0.3)]]: _put("armchair", spot(q[0], q[1], 0.0), q[2], q[3], { "grey": 0.88, "bright": 0.28, "wash": q[4], "tile": 0.5, "page": 1.0 }, "cloth")
	_put("cliff_c", spot(50.0, 12.0, -0.5), 0.42, 1.0, { "tile": 5.0, "deep": 1.1 }, "stone", false); _put("hedge_ball", spot(-30.5, 9.5, 0.0), 1.7, 0.0, { "tile": 0.24, "deep": 1.3 }, "ground").add_child(UnKit.leafy("hedge_ball", 4200, 0.050)); _lamp(spot(4.0, 12.5), 6.2); _lamp(spot(52.0, 20.0), 5.0)


## A lampshade on a rope, with a bulb that has been on since the beginning.
func _lamp(at: Vector3, up: float) -> void:
	var p := at + Vector3(0, up, 0); s.add_child(UnKit.cast("shade_hat", p, 1.7, { "tile": 0.5 })); for j in 3: s.add_child(UnKit.cast("cord", p + Vector3(0, 0.35 + j * 5.88 * 1.3, 0), 1.3, { "tile": 0.5 }))
	var b := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = 0.10; q.height = 0.23; b.mesh = q; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.3, 0.2, 0.1); m.emission_enabled = true; m.emission = Color(1.0, 0.72, 0.38); m.emission_energy_multiplier = 5.0; b.material_override = m; b.position = p - Vector3(0, 0.02, 0); b.layers = Unplace.OWN; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.add_child(b)
	var l := s.glow(p - Vector3(0, 0.25, 0), 15.0, 5.5, Color(1.0, 0.74, 0.46)); l.set_meta("full", 6.5); l.shadow_enabled = true; l.distance_fade_shadow = 40.0; l.light_volumetric_fog_energy = 1.6


## The sky lights everything out there. In here it does not.
func _dim() -> void:
	for i in 3: var a := (i - 1) * 62.0; var p := ReflectionProbe.new(); p.name = "Dim%d" % i; p.size = Vector3(70.0, 62.0, 40.0); p.position = spot(a, 16.0, 24.0); p.rotation.y = way(a); p.interior = true; p.ambient_mode = ReflectionProbe.AMBIENT_COLOR; p.ambient_color = Color(0.30, 0.22, 0.34); p.ambient_color_energy = 0.16; p.intensity = 0.45; p.update_mode = ReflectionProbe.UPDATE_ONCE; p.cull_mask = Unplace.OWN; p.reflection_mask = Unplace.OWN; p.layers = Unplace.OWN; p.max_distance = 60.0; p.blend_distance = 5.0; s.add_child(p)
