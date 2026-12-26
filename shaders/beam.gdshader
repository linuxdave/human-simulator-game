shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// A soft column of light that says: over here.
void fragment() { float edge = pow(abs(dot(NORMAL, VIEW)), 1.6), up = 1.0 - UV.y; ALBEDO = vec3(1.0, 0.72, 0.22); ALPHA = edge * smoothstep(1.0, 0.1, up) * smoothstep(0.0, 0.03, up) * (0.26 + 0.05 * sin(TIME * 2.4 + up * 14.0)); }
