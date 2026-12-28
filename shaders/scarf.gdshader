shader_type spatial;
#include "res://shaders/near.gdshaderinc"
render_mode cull_disabled;
// Knitted stripes, with a fringe at the end.
instance uniform float round_neck = 0.0;
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 0.5, 1.0)) discard;
	float along = mix(UV.y / 0.21, UV.x * 5.0, round_neck), k = fract(along * 0.5); vec3 c = k < 0.5 ? vec3(0.62, 0.02, 0.03) : vec3(0.86, 0.82, 0.74); if (fract(along * 0.125 + 0.06) < 0.125) c = vec3(0.03, 0.13, 0.55);
	vec2 q = mix(UV * vec2(17.0, 120.0), UV * vec2(110.0, 26.0), round_neck); float v = abs(fract(q.x) - 0.5) * 2.0, knit = abs(fract(q.y + v * 0.5) - 0.5) * 2.0; c *= 0.62 + 0.42 * smoothstep(0.05, 0.6, knit) * smoothstep(1.0, 0.7, v);
	if (round_neck < 0.5 && UV.y > 1.60 && fract(UV.x * 9.0) > 0.55) discard;
	ALBEDO = c; ROUGHNESS = 0.92; SPECULAR = 0.2; BACKLIGHT = c * 0.25; if (!FRONT_FACING) NORMAL = -NORMAL;
}
