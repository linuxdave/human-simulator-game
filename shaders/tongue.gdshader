shader_type spatial;
#include "res://shaders/near.gdshaderinc"
render_mode skip_vertex_transform, cull_disabled;
// One tube, bent along a curve between the mouth and whatever it is stuck to. Thinner when stretched, fat at the end, and wet.
uniform vec3 p0; uniform vec3 p1; uniform vec3 p2; uniform vec3 p3; uniform float tight = 1.0;
uniform vec3 pink : source_color = vec3(0.93, 0.28, 0.38);
varying vec2 q;
vec3 path(float t) { float s = 1.0 - t; return s * s * s * p0 + 3.0 * s * s * t * p1 + 3.0 * s * t * t * p2 + t * t * t * p3; }
void vertex() {
	float t = VERTEX.z; vec3 c = path(t), d = normalize(path(min(t + 0.02, 1.0)) - path(max(t - 0.02, 0.0)) + vec3(0.0001)); vec3 side = normalize(cross(d, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0)), up = cross(side, d);
	float tip = smoothstep(0.82, 0.97, t), round_ = sqrt(max(1.0 - pow(max((t - 0.955) / 0.045, 0.0), 2.0), 0.0)), r = mix(0.052, 0.036, smoothstep(0.0, 0.35, t)) / sqrt(max(tight, 0.4)); r = mix(r, 0.082, tip) * round_ * (1.0 + 0.10 * sin(t * 46.0 - TIME * 16.0) * (1.0 - tip) * smoothstep(1.0, 1.4, tight));
	vec3 w = c + side * VERTEX.x * r * 1.45 + up * VERTEX.y * r * 0.78; VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(side * NORMAL.x * 0.8 + up * NORMAL.y * 1.25 + d * tip * max((t - 0.955) / 0.045, 0.0), 0.0)).xyz); q = UV;
}
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 0.5, 1.0)) discard;
	float groove = smoothstep(0.045, 0.0, abs(q.x - 0.25)); vec2 g = fract(q * vec2(26.0, 190.0)) - 0.5; float bump = smoothstep(0.30, 0.05, length(g)) * step(0.02, q.x) * step(q.x, 0.48);
	ALBEDO = pink * (1.0 - groove * 0.35) * (1.0 + bump * 0.12); ROUGHNESS = 0.22; SPECULAR = 0.6; CLEARCOAT = 0.7; CLEARCOAT_ROUGHNESS = 0.12; BACKLIGHT = pink * 0.35;
}
