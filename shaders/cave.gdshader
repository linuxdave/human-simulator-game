shader_type spatial;
render_mode cull_back;
// Rock that was built and not photographed: the cave and the hillside over it. The same stone, turf and snow as the ground and the cliffs round it, and darker the further in it is.
#include "ground_common.gdshaderinc"
#include "snow_common.gdshaderinc"
uniform sampler2DArray ground_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray ground_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 grass_tint : source_color = vec3(0.52, 0.66, 0.36);
uniform float under = 0.0;		// 1: the vault, where nothing grows and no snow falls
varying vec3 at;
varying vec3 out_way;
varying float day;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; out_way = normalize(MODEL_NORMAL_MATRIX * NORMAL); day = COLOR.r; }
void fragment() {
	vec3 n = normalize(out_way), w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z;
	vec2 a = vec2(at.z, -at.y) * 0.16, b = vec2(at.x, -at.y) * 0.16, c = at.xz * 0.16;
	vec3 stone = texture(ground_color, vec3(a, 1.0)).rgb * w.x + texture(ground_color, vec3(b, 1.0)).rgb * w.z + texture(ground_color, vec3(c, 1.0)).rgb * w.y;
	vec4 sa = texture(ground_surface, vec3(a, 1.0)), sb = texture(ground_surface, vec3(b, 1.0)), sc = texture(ground_surface, vec3(c, 1.0));
	vec2 na = sa.ag * 2.0 - 1.0, nb = sb.ag * 2.0 - 1.0, nc = sc.ag * 2.0 - 1.0; vec3 bump = vec3(0.0, na.y, na.x) * w.x + vec3(nb.x, nb.y, 0.0) * w.z + vec3(nc.x, 0.0, -nc.y) * w.y; float rough = sa.r * w.x + sb.r * w.z + sc.r * w.y;
	float patchy = vnoise(at.xz * 0.045) * 0.6 + vnoise(at.xz * 0.21) * 0.4; vec3 tone = mix(vec3(0.80, 0.82, 0.84), vec3(1.14, 1.10, 1.02), patchy);
	vec3 col = stone * tone * vec3(1.42, 1.10, 0.80) * (0.72 + 0.5 * vnoise(vec2(at.x + at.z, at.y * 2.4) * 0.35));
	float above = at.y - sea_level, turf = smoothstep(0.70, 0.86, n.y + (vnoise(at.xz * 0.9) - 0.5) * 0.22) * smoothstep(2.0, 4.5, above) * (1.0 - under);
	if (turf > 0.0) { float far = length(VERTEX); vec2 g = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (at.xz * mix(0.42, 0.115, step(0.5, smoothstep(26.0, 60.0, far)))); col = mix(col, texture(ground_color, vec3(g, 0.0)).rgb * tone * grass_tint * mix(0.95, 1.35, smoothstep(45.0, 110.0, far)), turf); bump *= 1.0 - turf * 0.7; }		// the lawn of the ground, to the letter
	float wet = smoothstep(0.9, 0.05, above + (vnoise(at.xz * 0.6 + TIME * 0.05) - 0.5) * 0.4); col *= mix(vec3(1.0), vec3(0.50, 0.48, 0.45), wet);
	float white = snow_on(at, n.y, smoothstep(30.0, 90.0, length(VERTEX))) * (1.0 - under); col = mix(col, snow_tone(at), white * 0.94);
	ALBEDO = col * mix(0.82, 1.0, day); AO = day; AO_LIGHT_AFFECT = 0.35; ROUGHNESS = clamp(mix(mix(rough, 0.30, wet * 0.8), 0.72, white), 0.1, 1.0); SPECULAR = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bump * 1.1), 0.0)).xyz);
}
