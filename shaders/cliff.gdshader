shader_type spatial;
render_mode cull_disabled;
// Rock faces dressed in the same stone as the ground they stand in, with turf on their ledges, so that the join is hard to see.
// Their own picture only adds light and dark, and their own bumps.
#include "ground_common.gdshaderinc"
#include "snow_common.gdshaderinc"
uniform sampler2DArray ground_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D own_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D own_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 own_mean = vec3(0.1);
uniform vec3 grass_tint : source_color = vec3(0.52, 0.66, 0.36);
varying vec3 at;
varying vec3 out_way;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; out_way = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 n = normalize(out_way); if (!FRONT_FACING) n = -n;
	vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z;
	vec2 a = vec2(at.z, -at.y) * 0.16, b = vec2(at.x, -at.y) * 0.16, c = at.xz * 0.16;
	vec3 stone = texture(ground_color, vec3(a, 1.0)).rgb * w.x + texture(ground_color, vec3(b, 1.0)).rgb * w.z + texture(ground_color, vec3(c, 1.0)).rgb * w.y;
	float patchy = vnoise(at.xz * 0.045) * 0.6 + vnoise(at.xz * 0.21) * 0.4; vec3 tone = mix(vec3(0.80, 0.82, 0.84), vec3(1.14, 1.10, 1.02), patchy);
	vec3 own = texture(own_color, UV).rgb; float shade = clamp(dot(own, vec3(0.3, 0.6, 0.1)) / dot(own_mean, vec3(0.3, 0.6, 0.1)), 0.25, 2.2);
	vec3 col = stone * tone * vec3(1.42, 1.10, 0.80) * (0.72 + 0.5 * vnoise(vec2(at.x + at.z, at.y * 2.4) * 0.35)) * mix(1.0, shade, 0.72);
	float above = at.y - sea_level, turf = smoothstep(0.70, 0.86, n.y + (vnoise(at.xz * 0.9) - 0.5) * 0.22) * smoothstep(2.0, 4.5, above) * float(FRONT_FACING);
	if (turf > 0.0) { float far = length(VERTEX), r = cover_at(at.xz).r; vec2 g = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (at.xz * mix(0.42, 0.115, step(0.5, smoothstep(26.0, 60.0, far)))); col = mix(col, texture(ground_color, vec3(g, 0.0)).rgb * tone * mix(vec3(1.0), grass_tint * mix(0.95, 1.35, smoothstep(45.0, 110.0, far)), 0.6 + 0.4 * r), turf); }		// the lawn of the ground, to the letter
	float wet = smoothstep(0.9, 0.05, above + (vnoise(at.xz * 0.6 + TIME * 0.05) - 0.5) * 0.4); col *= mix(vec3(1.0), vec3(0.50, 0.48, 0.45), wet);
	float white = snow_on(at, n.y, smoothstep(30.0, 90.0, length(VERTEX))) * float(FRONT_FACING); col = mix(col, snow_tone(at), white * 0.94);
	ALBEDO = col; ROUGHNESS = mix(0.92, 0.30, wet * 0.8); SPECULAR = 0.35; NORMAL_MAP = texture(own_normal, UV).rgb; NORMAL_MAP_DEPTH = 1.0 - turf * 0.7;
}
