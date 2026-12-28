shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// The pavement round an open hydrant: wet, with rings that run outwards, and dry again after a while.
#include "res://shaders/snow_common.gdshaderinc"
instance uniform float full = 0.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), n = sn_noise(at.xz * 1.7) * 0.6 + sn_noise(at.zx * 5.3) * 0.4, edge = r + (n - 0.5) * 0.45, wet = smoothstep(full, full * 0.72, edge) * step(0.001, full), ring = sin(r * 34.0 - TIME * 9.0) * smoothstep(0.75, 0.15, r) * smoothstep(0.5, 1.0, full);
	ALBEDO = vec3(0.035, 0.038, 0.042); ROUGHNESS = 0.06; SPECULAR = 0.6; NORMAL_MAP = vec3(0.5 + normalize(p + 0.0001) * ring * 0.10, 1.0); NORMAL_MAP_DEPTH = 1.0; ALPHA = wet * 0.62;
}
