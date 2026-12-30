shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
// A soap bubble, many times. INSTANCE_CUSTOM.r: which one it is. It wobbles, and the colours of its skin run down.
varying vec3 here; varying flat float one;
void vertex() { one = INSTANCE_CUSTOM.r; here = VERTEX; VERTEX *= 1.0 + 0.045 * sin(TIME * 5.0 + one * 40.0) * vec3(1.0, -1.0, 1.0); }
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); float skin = here.y * 1.7 + 0.22 * sin(here.x * 5.0 + TIME * 0.9 + one * 31.0) + 0.18 * sin(here.z * 7.0 - TIME * 0.7) + edge * 1.3 + one * 3.0 - TIME * 0.12;
	vec3 film = 0.5 + 0.5 * cos(6.2832 * (skin + vec3(0.0, 0.33, 0.67))); ALBEDO = mix(vec3(0.95), film, 0.72); ALPHA = 0.05 + 0.60 * edge; ROUGHNESS = 0.03; SPECULAR = 0.95; EMISSION = film * edge * 0.18; RIM = 0.6; RIM_TINT = 0.4;
}
