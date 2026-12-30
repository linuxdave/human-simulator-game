shader_type spatial;
#include "res://shaders/near.gdshaderinc"
render_mode skip_vertex_transform, cull_disabled;
// The tongue after a sour drop: pink where it begins, and from the middle on under a thick coat of lime that runs down it and hangs from its end. It bends like tongue.gdshader, and takes the same settings.
uniform vec3 p0; uniform vec3 p1; uniform vec3 p2; uniform vec3 p3; uniform float tight = 1.0;
uniform vec3 pink : source_color = vec3(0.93, 0.28, 0.38); uniform vec3 lime : source_color = vec3(0.70, 0.98, 0.08);
varying vec2 q; varying float goo;
vec3 path(float t) { float s = 1.0 - t; return s * s * s * p0 + 3.0 * s * s * t * p1 + 3.0 * s * t * t * p2 + t * t * t * p3; }
void vertex() {
	float t = VERTEX.z; vec3 c = path(t), d = normalize(path(min(t + 0.02, 1.0)) - path(max(t - 0.02, 0.0)) + vec3(0.0001)); vec3 side = normalize(cross(d, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0)), up = cross(side, d);
	float a = atan(VERTEX.y, VERTEX.x), edge = 0.44 + 0.07 * sin(a * 3.0 + 1.0) + 0.04 * sin(a * 5.0); goo = smoothstep(edge - 0.012, edge + 0.03, t);
	float tip = smoothstep(0.80, 0.97, t), round_ = sqrt(max(1.0 - pow(max((t - 0.955) / 0.045, 0.0), 2.0), 0.0)), r = mix(0.052, 0.040, smoothstep(0.0, 0.35, t)) / sqrt(max(tight, 0.4)); r = mix(r, 0.086, tip) * round_; r *= 1.0 + goo * (0.10 + 0.30 * exp(-pow((t - 0.60) / 0.11, 2.0)) - 0.52 * smoothstep(0.70, 0.86, t) + 0.24 * smoothstep(0.86, 0.95, t) + 0.05 * sin(t * 34.0 - TIME * 3.2 + a * 2.0));
	vec3 w = c + side * VERTEX.x * r * 1.45 + up * VERTEX.y * r * mix(0.78, 1.0, goo); VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(side * NORMAL.x * 0.8 + up * NORMAL.y * 1.25 + d * tip * max((t - 0.955) / 0.045, 0.0) - d * goo * 0.35 * cos(t * 34.0 - TIME * 3.2 + a * 2.0), 0.0)).xyz); q = UV;
}
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 0.5, 1.0)) discard;
	float groove = smoothstep(0.045, 0.0, abs(q.x - 0.25)); vec2 g = fract(q * vec2(26.0, 190.0)) - 0.5; float bump = smoothstep(0.30, 0.05, length(g)) * step(0.02, q.x) * step(q.x, 0.48);
	vec3 skin = pink * (1.0 - groove * 0.35) * (1.0 + bump * 0.12); float on = clamp(goo, 0.0, 1.0);
	ALBEDO = mix(skin, lime, on); ROUGHNESS = mix(0.22, 0.06, on); SPECULAR = 0.6; CLEARCOAT = 0.8; CLEARCOAT_ROUGHNESS = 0.06; BACKLIGHT = mix(pink * 0.35, lime * 0.6, on); EMISSION = lime * on * 0.16;
}
