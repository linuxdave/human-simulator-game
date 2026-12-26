shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 swell_color : source_color = vec4(0.08, 0.36, 0.50, 0.60);
uniform vec4 foam_color : source_color = vec4(0.56, 0.78, 0.86, 0.72);
uniform float intensity : hint_range(0.0, 1.0) = 0.70;
uniform float pulse_speed = 1.6;

void vertex() {
	float r = length(VERTEX.xz);
	float wave = sin(r * 0.42 - TIME * pulse_speed * 2.0) * 0.28 * intensity;
	VERTEX.y += wave * smoothstep(2.0, 16.0, r) * (1.0 - smoothstep(26.0, 38.0, r));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	// Crisp concentric ocean ripples with restrained luminance (never blows out to white)
	float ring1 = exp(-pow((r - fract(TIME * 0.22)) * 18.0, 2.0));
	float ring2 = exp(-pow((r - fract(TIME * 0.22 + 0.33)) * 18.0, 2.0));
	float ring3 = exp(-pow((r - fract(TIME * 0.22 + 0.66)) * 18.0, 2.0));
	float outer = exp(-pow((r - 0.86) * 20.0, 2.0));
	float wisp = 0.55 + 0.45 * sin(ang * 18.0 + TIME * 2.1 + r * 18.0) * cos(ang * 7.0 - r * 10.0);
	float rings = clamp(ring1 * 0.45 + ring2 * 0.38 + ring3 * 0.32 + outer * 0.55, 0.0, 1.0);
	float radial_mask = smoothstep(0.99, 0.88, r) * smoothstep(0.08, 0.24, r);
	float alpha = clamp(rings * wisp * radial_mask * intensity * 0.58, 0.0, 0.56);
	vec3 col = mix(swell_color.rgb, foam_color.rgb, clamp(outer * 0.75 + ring1 * 0.45, 0.0, 0.85));
	ALBEDO = col;
	ALPHA = alpha;
}
