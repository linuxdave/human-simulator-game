shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled;
// Flames as a good cartoon has them: fat tongues that lick upwards, cream inside, orange outside. INSTANCE_CUSTOM: a number for each, how large it is.
#include "res://shaders/clouds.gdshaderinc"
global uniform float lights_on;
instance uniform float fire = 0.0;	// 0 none, 1 as high as they get
varying float up; varying float seed;
void vertex() {
	seed = INSTANCE_CUSTOM.x; up = UV.y; float t = TIME * 2.1 + seed * 40.0, beat = 0.80 + 0.20 * sin(TIME * (3.1 + seed * 1.7) + seed * 9.0); vec2 sway = vec2(cn3(vec3(t, up * 1.6 - t, 1.0)), cn3(vec3(up * 1.6 - t, 7.0, t))) - 0.5; float k = smoothstep(0.0, 1.0, fire * 1.6 - INSTANCE_CUSTOM.y * 0.6);
	float w = 1.0 + 0.30 * (cn3(vec3(NORMAL.xz * 1.4, up * 3.0 - TIME * 3.2 + seed * 11.0)) - 0.5) * smoothstep(0.0, 0.4, up); w *= mix(0.30, 1.0, smoothstep(0.0, 0.30, up)); VERTEX.xz *= w * k; VERTEX.xz += sway * 0.62 * up * up * k; VERTEX.y *= beat * k;
}
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), core = smoothstep(0.42, 0.88, face - up * 0.34), rim = smoothstep(0.05, 0.40, face); vec3 c = mix(vec3(1.0, 0.085, 0.004), vec3(1.0, 0.24, 0.010), rim); c = mix(c, vec3(1.0, 0.60, 0.13), core); c = mix(c, vec3(1.0, 0.86, 0.50), smoothstep(0.75, 1.0, core) * smoothstep(0.45, 0.10, up)); c = mix(c, vec3(0.90, 0.07, 0.004), smoothstep(0.50, 0.95, up) * 0.7);
	float hole = cn3(vec3(UV.x * 9.0, up * 3.4 - TIME * 2.6 + seed * 17.0, seed * 5.0)); ALBEDO = c * mix(1.45, 1.05, lights_on); ALPHA = smoothstep(0.0, 0.22, face) * (1.0 - smoothstep(0.25, 0.60, up - 0.62 + hole * 0.5)) * smoothstep(0.02, 0.36, up) * 0.96;		// it has no foot: it comes out of what burns there
}
