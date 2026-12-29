class_name Fx
## Small throwaway effects: confetti, splashes and dust.

static var _cut := {}			# little pictures, made once


## What a scrap is cut out as: a round drop or a heart.
static func cut_out(shape: String) -> Texture2D:
	if _cut.has(shape): return _cut[shape]
	const N := 48; var im := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N: var u := (x + 0.5) * 2.0 / N - 1.0; var v := 1.0 - (y + 0.5) * 2.0 / N; var a := u * 1.22; var b := v * 1.18 + 0.12; var on := u * u + v * v < 0.92 if shape == "drop" else pow(a * a + b * b - 1.0, 3.0) - a * a * b * b * b < 0.0; im.set_pixel(x, y, Color(1, 1, 1, 1.0 if on else 0.0))
	im.generate_mipmaps(); _cut[shape] = ImageTexture.create_from_image(im); return _cut[shape]


static func burst(parent: Node, at: Vector3, n: int, life: float, size: Vector2, up: float, spread: float, colors: Array, gravity := -7.0, shiny := false, shape := "drop") -> void:
	var p := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = spread; m.initial_velocity_min = up * 0.55; m.initial_velocity_max = up; m.gravity = Vector3(0, gravity, 0); m.angular_velocity_min = -400.0; m.angular_velocity_max = 400.0; m.angle_max = 360.0; m.scale_min = 0.6; m.scale_max = 1.3; m.damping_min = 0.6; m.damping_max = 1.8; m.particle_flag_rotate_y = true
	var g := Gradient.new(); g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT; g.offsets = PackedFloat32Array(range(colors.size()).map(func(i: int) -> float: return float(i) / colors.size())); g.colors = PackedColorArray(colors); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_initial_ramp = gt; p.process_material = m
	var q := QuadMesh.new(); q.size = size; var s := StandardMaterial3D.new(); s.vertex_color_use_as_albedo = true; s.cull_mode = BaseMaterial3D.CULL_DISABLED; s.roughness = 0.3 if shiny else 0.7; s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if shiny else BaseMaterial3D.BILLBOARD_DISABLED; q.material = s; p.draw_pass_1 = q
	if shiny: s.albedo_texture = cut_out(shape); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; s.alpha_scissor_threshold = 0.5; if shape == "heart": m.angular_velocity_min = -30.0; m.angular_velocity_max = 30.0; m.angle_min = -25.0; m.angle_max = 25.0
	p.amount = n; p.lifetime = life; p.one_shot = true; p.explosiveness = 0.95; p.position = at; parent.add_child(p); p.emitting = true; p.finished.connect(p.queue_free)


## Little lights that fly up and drift about.
static func sparks(parent: Node, at: Vector3, n: int, life: float, up: float, spread: float, colors: Array) -> void:
	var p := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = spread; m.initial_velocity_min = up * 0.4; m.initial_velocity_max = up; m.gravity = Vector3(0, 0.25, 0); m.damping_min = 0.8; m.damping_max = 1.6; m.scale_min = 0.5; m.scale_max = 1.4; m.turbulence_enabled = true; m.turbulence_noise_strength = 1.6; m.turbulence_noise_scale = 2.5; m.turbulence_influence_min = 0.10; m.turbulence_influence_max = 0.24
	var fade := Curve.new(); fade.add_point(Vector2(0.0, 0.2)); fade.add_point(Vector2(0.12, 1.0)); fade.add_point(Vector2(0.7, 0.8)); fade.add_point(Vector2(1.0, 0.0)); var ft := CurveTexture.new(); ft.curve = fade; m.scale_curve = ft
	var g := Gradient.new(); g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT; g.offsets = PackedFloat32Array(range(colors.size()).map(func(i: int) -> float: return float(i) / colors.size())); g.colors = PackedColorArray(colors); var gt := GradientTexture1D.new(); gt.gradient = g; gt.use_hdr = true; m.color_initial_ramp = gt; p.process_material = m
	var ball := GradientTexture2D.new(); var bg := Gradient.new(); bg.offsets = PackedFloat32Array([0.0, 0.18, 0.4, 1.0]); bg.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(0.22, 0.22, 0.22), Color.BLACK]); ball.gradient = bg; ball.fill = GradientTexture2D.FILL_RADIAL; ball.fill_from = Vector2(0.5, 0.5); ball.fill_to = Vector2(1.0, 0.5); ball.width = 64; ball.height = 64
	var q := QuadMesh.new(); q.size = Vector2(0.24, 0.24); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.vertex_color_use_as_albedo = true; s.albedo_texture = ball; s.albedo_color = Color(3.0, 3.0, 3.0); s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; s.disable_fog = true; q.material = s; p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.amount = n; p.lifetime = life; p.one_shot = true; p.explosiveness = 0.75; p.position = at; parent.add_child(p); p.emitting = true; p.finished.connect(p.queue_free)


static func confetti(parent: Node, at: Vector3) -> void: burst(parent, at, 90, 1.8, Vector2(0.05, 0.03), 6.5, 38.0, [Color(0.9, 0.1, 0.08), Color(0.1, 0.35, 0.95), Color(1.0, 0.8, 0.1), Color(0.1, 0.7, 0.25), Color(1, 1, 1)])
static func hearts(parent: Node, at: Vector3) -> void: burst(parent, at, 16, 1.1, Vector2(0.12, 0.12), 2.2, 35.0, [Color(0.95, 0.12, 0.22), Color(1.0, 0.45, 0.55)], -1.0, true, "heart")
static func splash(parent: Node, at: Vector3) -> void: if not DumpGoo.splash(parent, at): burst(parent, at, 110, 1.1, Vector2(0.07, 0.07), 6.0, 30.0, [Color(0.85, 0.95, 1.0), Color(1, 1, 1), Color(0.6, 0.85, 0.92)] if at.y < Belly.LOW else Unplace.DROPS if Unplace.holds(at) else [Color(0.26, 0.60, 0.14), Color(0.46, 0.80, 0.28), Color(0.13, 0.38, 0.09)], -16.0, true)


## Soft puffs that spread along the ground, grow and are gone.
static func dust(parent: Node, at: Vector3, tone := Color(0.72, 0.66, 0.56)) -> void:
	var p := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 85.0; m.initial_velocity_min = 0.5; m.initial_velocity_max = 1.7; m.gravity = Vector3(0, 0.25, 0); m.damping_min = 1.6; m.damping_max = 2.6; m.angle_max = 360.0; m.scale_min = 0.6; m.scale_max = 1.25
	var grow := Curve.new(); grow.max_value = 2.0; grow.add_point(Vector2(0.0, 0.35)); grow.add_point(Vector2(0.35, 1.1)); grow.add_point(Vector2(1.0, 1.7)); var gt := CurveTexture.new(); gt.curve = grow; m.scale_curve = gt
	var fade := Gradient.new(); fade.offsets = PackedFloat32Array([0.0, 0.12, 1.0]); fade.colors = PackedColorArray([Color(tone, 0.0), Color(tone, 0.42), Color(tone.lightened(0.12), 0.0)]); var ft := GradientTexture1D.new(); ft.gradient = fade; m.color_ramp = ft; p.process_material = m
	if not _cut.has("puff"): var soft := GradientTexture2D.new(); var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.5, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)]); soft.gradient = g; soft.fill = GradientTexture2D.FILL_RADIAL; soft.fill_from = Vector2(0.5, 0.5); soft.fill_to = Vector2(1.0, 0.5); soft.width = 64; soft.height = 64; _cut["puff"] = soft
	var q := QuadMesh.new(); q.size = Vector2(0.42, 0.42); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.vertex_color_use_as_albedo = true; s.albedo_texture = _cut["puff"]; s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; s.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; q.material = s; p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.amount = 12; p.lifetime = 0.95; p.one_shot = true; p.explosiveness = 0.95; p.position = at; parent.add_child(p); p.emitting = true; p.finished.connect(p.queue_free)


## Rings on still water. Whoever asks for them puts them where they belong.
static func rings(parent: Node, size: float) -> MeshInstance3D:
	var g := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(size, size); g.mesh = q; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ripples.gdshader"); m.render_priority = 1; g.material_override = m; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.top_level = true; g.visibility_range_end = 30.0; parent.add_child(g); return g
