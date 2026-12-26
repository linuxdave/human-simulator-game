shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_schlick_ggx;
// Rings on still water, round whoever stands or floats in it.
instance uniform float power = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), a = atan(p.y, p.x), w = r * 19.0 - TIME * 3.4 + sin(a * 3.0 + TIME * 0.4) * 0.35, s = sin(w), fall = smoothstep(1.0, 0.30, r) * smoothstep(0.10, 0.22, r);
	vec2 out_ = p / max(r, 1e-3); NORMAL = normalize((VIEW_MATRIX * vec4(-out_.x * cos(w) * 0.55, 1.0, -out_.y * cos(w) * 0.55, 0.0)).xyz);
	ALBEDO = vec3(0.42, 0.58, 0.54); ROUGHNESS = 0.12; SPECULAR = 0.7; ALPHA = clamp((0.10 + 0.42 * smoothstep(0.30, 1.0, s)) * fall * power, 0.0, 0.8);
}
