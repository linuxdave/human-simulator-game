shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, blend_mix;
// Warm air over vents and gratings: soft white puffs that take the light of the day, or of the lamps. INSTANCE_CUSTOM: where in its life, how big, how high it goes, and which one it is.
#include "res://shaders/snow_common.gdshaderinc"
#include "res://shaders/city_lamps.gdshaderinc"
global uniform float daylight;
global uniform float lights_on;
varying flat vec4 who;
varying flat float seen;
varying flat vec3 tone;
void vertex() {
	who = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz; float age = fract(TIME * 0.13 + who.x), s = who.y * (0.45 + 1.5 * age), t = TIME * 0.6 + who.w * 40.0;
	o += vec3(sin(age * 5.0 + who.w * 40.0) * 0.16 + 0.55 * age * age * who.z * 0.4, age * who.z, cos(age * 4.0 + who.w * 70.0) * 0.16 + 0.22 * age * age * who.z * 0.4); vec3 away = CAMERA_POSITION_WORLD - o; float d = length(away);
	seen = smoothstep(0.0, 0.14, age) * smoothstep(1.0, 0.35, age) * smoothstep(62.0, 40.0, d) * smoothstep(0.8, 2.6, d); vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), away)), top = normalize(cross(away, side)); float w = who.w * 6.28 + t * 0.3; vec2 q = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * VERTEX.xy;
	VERTEX = (VIEW_MATRIX * vec4(o + (side * q.x + top * q.y) * s * step(0.004, seen), 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0); tone = vec3(0.86, 0.87, 0.88) * (0.035 + 0.80 * clamp(daylight, 0.0, 1.0)) + vec3(0.9, 0.86, 0.8) * lamps(o, vec3(0.0, 1.0, 0.0)) * lights_on * 0.8;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0, q = p * 1.3 + who.w * 30.0; float r = length(p), n = sn_noise(q + vec2(0.0, TIME * 0.15)) * 0.6 + sn_noise(q * 2.4 - vec2(TIME * 0.11, 0.0)) * 0.4;
	ALBEDO = min(tone, vec3(0.92)); ALPHA = smoothstep(1.0, 0.05, r + (n - 0.5) * 0.7) * 0.26 * seen;
}
