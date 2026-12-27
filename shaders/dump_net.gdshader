shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley;
// Wire netting: diamonds of thin wire. Far off, where the wires would only flicker, it turns into a thin grey veil.
#include "res://shaders/snow_common.gdshaderinc"
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = vec2(UV.x * 4.0, UV.y * 2.2) / 0.075; vec2 q = vec2(p.x + p.y, p.x - p.y); vec2 f = abs(fract(q) - 0.5), w = fwidth(q); float px = max(w.x, w.y);
	vec2 line = smoothstep(vec2(0.07) + w * 0.6, vec2(0.07) - w * 0.6, 0.5 - f); float wire = max(line.x, line.y), veil = 0.24; float a = mix(wire, veil, smoothstep(0.35, 0.9, px));
	float n = sn_noise(at.xz * 1.7 + at.y * 2.3); vec3 c = mix(vec3(0.46, 0.47, 0.47), vec3(0.30, 0.15, 0.07), smoothstep(0.52, 0.80, n));
	ALBEDO = c * 0.75; ALPHA = a; ROUGHNESS = 0.5; METALLIC = 0.35 * (1.0 - smoothstep(0.35, 0.9, px));
}
