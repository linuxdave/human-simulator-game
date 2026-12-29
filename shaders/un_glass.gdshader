shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
// Glass: hardly there where one looks straight through it, and thicker and thicker towards its edge.
#include "res://shaders/un_common.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.74, 0.93, 0.90);
uniform float middle = 0.10;
uniform float edge = 0.80;
uniform float clear_of = 0.5;
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, clear_of, clear_of * 2.0)) discard;
	float side = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); float rim = smoothstep(0.06, 0.80, side);
	ALBEDO = mix(tint * 0.55, tint, rim); ALPHA = mix(middle, edge, rim); ROUGHNESS = 0.05; SPECULAR = 0.75; METALLIC = 0.0;
}
