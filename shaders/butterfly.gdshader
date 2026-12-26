shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
#include "flutter_common.gdshaderinc"
varying vec3 tone;
global uniform float snow;
void vertex() {
	vec3 c; vec2 go, own, k; float keep; spot(float(INSTANCE_ID), 1.0, c, go, own, k, keep);
	float f = sin(TIME * mix(15.0, 24.0, k.y) + own.x * 50.0) * 0.95 + 0.25, w = abs(VERTEX.x), side = sign(VERTEX.x), size = mix(0.045, 0.085, own.y) * keep * (1.0 - snow); vec3 l = vec3(cos(f) * w * side, sin(f) * w, VERTEX.z * 0.85) * size, fw = vec3(go.x, 0.0, go.y), rt = vec3(go.y, 0.0, -go.x);
	VERTEX = (VIEW_MATRIX * vec4(c + rt * l.x + vec3(0.0, l.y, 0.0) + fw * l.z, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(0.0, cos(f), 0.0) - rt * sin(f) * side), 0.0)).xyz);
	float q = fract(own.x * 7.3 + k.x) * 5.0; tone = q < 1.0 ? vec3(0.95, 0.42, 0.04) : q < 2.0 ? vec3(0.98, 0.82, 0.12) : q < 3.0 ? vec3(0.93, 0.95, 0.98) : q < 4.0 ? vec3(0.12, 0.38, 0.95) : vec3(0.85, 0.12, 0.38);
}
void fragment() {		// a large wing in front, a small round one behind, and a dark edge
	vec2 q = vec2(abs(UV.x), UV.y); float front = length((mat2(vec2(0.86, -0.5), vec2(0.5, 0.86)) * (q - vec2(0.46, 0.42))) / vec2(0.56, 0.44)), back = length((q - vec2(0.34, -0.42)) / vec2(0.36, 0.42)), e = min(front, back);
	if (q.x > 0.06 ? e > 1.0 : abs(q.y) > 0.62) discard;
	float rim = q.x > 0.06 ? smoothstep(0.70, 0.86, e) : 1.0; if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = mix(mix(tone, vec3(0.03, 0.02, 0.02), rim), vec3(0.95), step(length(q - vec2(0.62, 0.62)), 0.09) * 0.8); ROUGHNESS = 0.7; BACKLIGHT = tone * 0.5 * (1.0 - rim);
}
