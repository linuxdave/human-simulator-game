shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 primary_color : source_color = vec4(0.14, 0.66, 0.76, 0.65);
uniform vec4 secondary_color : source_color = vec4(0.86, 0.70, 0.28, 0.55);
uniform float intensity : hint_range(0.0, 1.5) = 0.70;
uniform float swirl_speed = 2.2;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float spiral = 0.5 + 0.5 * sin(a * 5.0 + r * 12.0 - TIME * swirl_speed * 2.6);
	float fine = 0.5 + 0.5 * cos(a * 11.0 - r * 18.0 + TIME * swirl_speed * 1.8);
	float band = smoothstep(0.96, 0.42, r) * smoothstep(0.12, 0.36, r);
	vec3 col = mix(primary_color.rgb, secondary_color.rgb, spiral * 0.65 + fine * 0.35);
	ALBEDO = col * (0.58 + 0.28 * spiral);
	// not in front of a camera that is right there: it would cover the whole picture
	ALPHA = clamp(band * (0.28 + 0.42 * spiral) * intensity * 0.68, 0.0, 0.52) * smoothstep(7.0, 18.0, -VERTEX.z);
}
