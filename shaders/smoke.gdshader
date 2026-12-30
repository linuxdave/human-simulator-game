shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
// Steam and smoke: soft round heaps of it, which turn over as they rise, and thin out towards their edge and where they touch something. Drawn by particles: INSTANCE_CUSTOM.y is how much of its life is over.
#include "res://shaders/clouds.gdshaderinc"
uniform vec3 young : source_color = vec3(0.9);
uniform vec3 old : source_color = vec3(0.8);
uniform float thick = 0.6;
uniform float glow = 0.0;		// lit from below by what burns there, while it is young
uniform sampler2D behind : hint_depth_texture, filter_nearest, repeat_disable;
varying float phase; varying float high; varying vec3 whole;
void vertex() {
	phase = INSTANCE_CUSTOM.y; float seed = fract(INSTANCE_CUSTOM.x * 0.159 + INSTANCE_CUSTOM.z * 7.0); vec3 d = normalize(VERTEX), a = normalize(cross(d, vec3(0.31, 0.95, 0.11))), b = cross(d, a); float h = bulge(d, seed, TIME * 0.5), h1 = bulge(normalize(d + a * 0.12), seed, TIME * 0.5), h2 = bulge(normalize(d + b * 0.12), seed, TIME * 0.5);
	whole = (MODELVIEW_MATRIX * vec4(d, 0.0)).xyz; high = h; VERTEX = VERTEX * (0.74 + 0.40 * h); NORMAL = normalize(d - a * (h1 - h) * 2.4 - b * (h2 - h) * 2.4);
}
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), edge = clamp(dot(normalize(whole), VIEW), 0.0, 1.0); float z = texture(behind, SCREEN_UV).r; vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float gap = (VERTEX.z - q.z / q.w);
	ALBEDO = mix(young, old, smoothstep(0.0, 0.7, phase)) * mix(0.66, 1.08, high); ROUGHNESS = 1.0; BACKLIGHT = ALBEDO * 0.35; EMISSION = vec3(1.0, 0.36, 0.06) * glow * pow(1.0 - phase, 4.0) * (1.1 - high);
	ALPHA = thick * smoothstep(0.10, 0.72, edge) * mix(0.45, 1.0, smoothstep(0.05, 0.75, face)) * smoothstep(0.0, 0.10, phase) * (1.0 - smoothstep(0.45, 1.0, phase)) * smoothstep(0.0, 0.28, gap) * smoothstep(0.5, 1.4, -VERTEX.z);
}
