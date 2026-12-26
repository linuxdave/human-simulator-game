shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// A beam of light in the evening air: bright at the lamp, gone at the far end.
uniform vec3 tone : source_color = vec3(1.0, 0.84, 0.55);
uniform float power = 0.20;
void fragment() { float edge = pow(abs(dot(NORMAL, VIEW)), 2.2), along = 1.0 - UV.y * 2.0; along = clamp(along, 0.0, 1.0); ALBEDO = tone; ALPHA = edge * along * along * power; }
