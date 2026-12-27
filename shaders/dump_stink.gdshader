shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, blend_mix;
// How it smells, drawn: soft puffs, and in between the wavy lines everybody knows from comics. INSTANCE_CUSTOM: where in its life, how big, how high it goes, and 0 puff, 1 wavy lines or 2 a fly that will not go away.
#include "res://shaders/snow_common.gdshaderinc"
global uniform float daylight;
uniform vec3 tone : source_color = vec3(0.52, 0.60, 0.16);
uniform float reach = 95.0;
uniform float thick = 1.0;
varying flat vec4 who;
varying flat float age;
varying flat float seen;

void vertex() {
	who = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz; age = 0.5;
	if (who.w > 1.5) {		// round and round, never the same way twice
		float t = TIME * (2.3 + who.x * 1.7) + who.x * 60.0; o += vec3(sin(t) * 0.62 + sin(t * 2.7) * 0.16, 0.55 + sin(t * 1.37 + who.x * 9.0) * 0.42 + sin(t * 4.1) * 0.06, cos(t * 1.13) * 0.62 + cos(t * 3.3) * 0.13);
		float far = length(CAMERA_POSITION_WORLD - o); seen = smoothstep(26.0, 18.0, far) * smoothstep(0.4, 0.9, far); VERTEX = (VIEW_MATRIX * vec4(o, 1.0)).xyz + VERTEX * who.y * step(0.004, seen); NORMAL = vec3(0.0, 0.0, 1.0);
	} else {
	float lines = step(0.5, who.w); age = fract(TIME * mix(0.075, 0.11, lines) + who.x); float s = who.y * mix(0.55 + 1.1 * age, 1.0, lines);
	o += vec3(sin(age * 6.0 + who.x * 40.0) * 0.35, age * who.z, cos(age * 5.0 + who.x * 70.0) * 0.35) * mix(1.0, 0.35, lines) + vec3(0.55, 0.0, 0.25) * age * age * who.z * 0.35;
	vec3 away = CAMERA_POSITION_WORLD - o; float d = length(away); seen = smoothstep(0.0, 0.18, age) * smoothstep(1.0, 0.55, age) * smoothstep(reach, reach * 0.7, d) * smoothstep(0.7, 2.6, d); vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), away)), top = mix(normalize(cross(away, side)), vec3(0.0, 1.0, 0.0), lines);
	VERTEX = (VIEW_MATRIX * vec4(o + (side * VERTEX.x * mix(1.0, 0.62, lines) + top * VERTEX.y * mix(1.0, 1.5, lines)) * s * step(0.004, seen), 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0; float a;
	if (who.w > 1.5) { float wing = step(length((vec2(abs(p.x), p.y) - vec2(0.55, 0.25 + 0.35 * sin(TIME * 70.0))) * vec2(1.0, 2.2)), 0.42), body = step(length(p * vec2(1.6, 1.0)), 0.55); ALBEDO = mix(vec3(0.55), vec3(0.012, 0.016, 0.010), body) * mix(0.10, 1.0, clamp(daylight, 0.0, 1.0)); ALPHA = max(body, wing * 0.45) * seen; }
	else {
	if (who.w > 0.5) { a = 0.0; float y = UV.y; for (int i = -1; i <= 1; i++) { float x = p.x - float(i) * 0.52 - sin(y * 8.0 + TIME * 1.6 + float(i) * 1.7 + who.x * 20.0) * 0.15; a = max(a, smoothstep(0.105, 0.045, abs(x)) * smoothstep(0.0, 0.22, y) * smoothstep(1.0, 0.70, y + float(i * i) * 0.12)); } a *= 0.62; }
	else { float r = length(p); vec2 q = p * 1.6 + who.x * 30.0; float n = sn_noise(q + vec2(0.0, TIME * 0.22)) * 0.6 + sn_noise(q * 2.3 - vec2(TIME * 0.17, 0.0)) * 0.4; a = smoothstep(1.0, 0.15, r + (n - 0.5) * 0.9) * 0.30; }
	ALBEDO = tone * mix(0.10, 1.0, clamp(daylight, 0.0, 1.0)); ALPHA = min(a * thick, 0.85) * seen;
	}
}
