class_name Shine extends MeshInstance3D
## What shines up from below: the lamp that it carries, warm and small, and then, when everything has gone quiet, a cold light under the whole swimmer, with the outline of something in it.

var hunt: Hunt
var cold := 0.0
var warm := 0.0
var _m := ShaderMaterial.new()


static func under(q: Hunt) -> Shine:
	var s := Shine.new(); s.hunt = q; s.name = "Shine"; var p := PlaneMesh.new(); p.size = Vector2(120, 120); p.subdivide_width = 119; p.subdivide_depth = 119; s.mesh = p; s.extra_cull_margin = 2.0; s._m.shader = preload("res://shaders/deep_shine.gdshader"); s._m.set_shader_parameter("web", load("res://expansions/ocean/assets/fx/foam_web.jpg")); s._m.set_shader_parameter("shape_map", load("res://expansions/ocean/assets/creature/shape_top.png")); s._m.render_priority = 22; s.material_override = s._m
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; s.top_level = true; s.visible = false; q.add_child(s); return s


## Called in every frame, once everything else has been put where it belongs.
func paint(dt: float) -> void:
	var d := hunt.get_dread(); var want := 0.0; var show: HuntShow = hunt._show
	if hunt.noticed(): want = 0.36 * smoothstep(0.74, 0.90, d)
	elif show and show.stage == &"sea" and not show._fired.has("breach"): want = 0.60
	cold = move_toward(cold, want, dt * (0.30 if want > cold else 1.4)); var v: Dictionary = hunt.fx._values; var g: Vector4 = v.get("glow", Vector4.ZERO); warm = move_toward(warm, g.w * 0.75, dt * 0.6); visible = cold > 0.004 or warm > 0.003; if not visible: return
	var o: Vector3 = hunt.fx._patch.global_position; global_position = o - Vector3.UP * 0.01; var t := hunt.deep.world.terrain.clock
	_m.set_shader_parameter("lamp", Vector4(g.x, g.y, 9.0, warm)); _m.set_shader_parameter("below", Vector4(o.x, o.z, lerpf(14.0, 30.0, minf(cold / 0.36, 1.0)), cold * (0.80 + 0.20 * pow(0.5 + 0.5 * sin(t * 5.2), 3.0)))); _m.set_shader_parameter("clock", hunt.deep.world.terrain.clock); _m.set_shader_parameter("eye", hunt.deep.world.terrain.sea_mat.get_shader_parameter("eye")); _m.set_shader_parameter("shape", v.get("shape", Vector4(0, 4, 1, 0))); _m.set_shader_parameter("shape_at", v.get("shape_at", Vector4(0, 0, 0, 1)))
