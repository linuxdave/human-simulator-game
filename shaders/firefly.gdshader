shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
#include "flutter_common.gdshaderinc"
varying vec3 tone; varying float glow;
void vertex() {
	vec3 c; vec2 go, own, k; float keep; spot(float(INSTANCE_ID), 0.35, c, go, own, k, keep); float on = smoothstep(0.30, 1.0, sin(TIME * mix(1.1, 2.2, k.y) + own.x * 40.0));
	VERTEX = (VIEW_MATRIX * vec4(c, 1.0)).xyz + vec3(VERTEX.x, VERTEX.z, 0.0) * 0.17 * keep * step(0.01, on); NORMAL = vec3(0.0, 0.0, 1.0); glow = on; tone = mix(vec3(0.62, 1.0, 0.20), vec3(1.0, 0.82, 0.25), k.x);
}
void fragment() { float r = length(UV); if (r > 1.0) discard; ALBEDO = tone * (smoothstep(0.24, 0.07, r) * 7.0 + pow(max(1.0 - r, 0.0), 3.0) * 0.55) * glow; }
