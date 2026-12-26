shader_type spatial;
render_mode specular_schlick_ggx;
// A window with a room behind it. The room is not there: it is worked out for every point of the glass from where you are looking.
global uniform float lights_on;		// 0 by day, 1 when the lamps are lit
global uniform float daylight;		// how bright it is outside
varying vec3 at; varying vec3 out_; varying flat vec4 who;
float h1(float n) { return fract(sin(n * 127.1 + 11.7) * 43758.5453); }
vec3 paint(float n) {		// wall colours, quiet ones
	n = fract(n); if (n < 0.18) return vec3(0.62, 0.55, 0.44); if (n < 0.34) return vec3(0.40, 0.50, 0.47); if (n < 0.50) return vec3(0.55, 0.37, 0.30); if (n < 0.66) return vec3(0.36, 0.42, 0.55); if (n < 0.82) return vec3(0.66, 0.62, 0.54); return vec3(0.52, 0.46, 0.56);
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; out_ = normalize(mat3(MODEL_MATRIX) * NORMAL); who = COLOR; }
void fragment() {
	vec3 n = normalize(out_), side = normalize(cross(vec3(0, 1, 0), n) + vec3(1e-6, 0.0, 0.0)), ray = normalize(at - CAMERA_POSITION_WORLD); if (dot(ray, n) > 0.0) n = -n;
	vec2 w = who.zw * 5.0, o = UV2; float a = who.x * 255.0, b = who.y * 255.0; vec3 d = vec3(dot(ray, side), ray.y, max(-dot(ray, n), 0.02));
	float wide = max(w.x * 0.5 + 0.55, 1.5), up = max(w.y * 0.5 + 0.35, 1.25), down = max(w.y * 0.5 + 0.5, 1.35), deep = 2.6 + h1(a) * 2.2;		// the room is a little larger than its window
	// How far the ray goes to a side wall, to the floor or ceiling, and to the far wall. Wall and ray must always agree on the side, or the room begins behind you:
	// up to 0.15.0 they did not for a ray that is almost exactly level, and the light in that room was exp(+5000), which is infinite.
	float sx = (d.x < 0.0 ? -1.0 : 1.0), sy = (d.y < 0.0 ? -1.0 : 1.0), high = (d.y < 0.0 ? down : up);
	float tx = max(wide - sx * o.x, 0.0) / max(abs(d.x), 1e-4), ty = max(high - sy * o.y, 0.0) / max(abs(d.y), 1e-4), tz = deep / d.z, t = min(min(tx, ty), tz); vec3 h = vec3(o, 0.0) + d * t;
	vec3 wall = paint(h1(a + 3.0)), c; vec3 face;
	if (t == tz) {		// the far wall: a door, a picture or a shelf of books
		c = wall; face = vec3(0, 0, -1); float k = h1(b + 5.0); vec2 q = h.xy + vec2(0.0, down);
		if (k < 0.34) { float dx = (h1(b) - 0.5) * wide; if (abs(q.x - dx) < 0.42 && q.y < 2.05) c = mix(vec3(0.30, 0.19, 0.11), vec3(0.62, 0.60, 0.55), step(0.5, h1(b + 1.0))) * (abs(abs(q.x - dx) - 0.24) < 0.012 || abs(fract(q.y / 0.95) - 0.5) > 0.47 ? 0.6 : 1.0); }
		else if (k < 0.70) { vec2 m = vec2((h1(b) - 0.5) * wide * 0.7, 1.55 + h1(b + 2.0) * 0.2), r = vec2(0.34 + h1(b + 4.0) * 0.3, 0.26 + h1(b + 6.0) * 0.16), e = abs(q - m) - r; if (max(e.x, e.y) < 0.0) c = max(e.x, e.y) > -0.045 ? vec3(0.33, 0.22, 0.10) : mix(paint(h1(b + 8.0)) * 1.2, vec3(0.80, 0.74, 0.62), smoothstep(-0.3, 0.3, q.y - m.y + sin(q.x * 7.0 + b) * 0.06)); }
		else if (abs(q.x) < wide * 0.72 && q.y < 2.1) { float row = floor(q.y / 0.36), in_row = fract(q.y / 0.36), book = floor(q.x / 0.055 + h1(row + b) * 9.0); c = in_row < 0.08 ? vec3(0.20, 0.12, 0.07) : in_row < 0.62 + h1(book + row * 7.0) * 0.28 ? paint(h1(book * 1.7 + row * 3.1)) * 0.85 : vec3(0.07, 0.05, 0.04); }
	} else if (t == tx) { c = wall * 0.82; face = vec3(-sx, 0, 0); }
	else if (sy > 0.0) { c = vec3(0.74, 0.72, 0.68); face = vec3(0, -1, 0); }
	else { c = vec3(0.26, 0.16, 0.09) * (0.75 + 0.35 * h1(floor(h.x / 0.14) + b)); face = vec3(0, 1, 0); if (abs(h.x) < wide * 0.55 && abs(h.z - deep * 0.5) < deep * 0.28) c = paint(h1(b + 9.0)) * vec3(0.9, 0.55, 0.5); }
	if (t == tz || t == tx) c *= h.y + down < 0.12 ? 0.55 : 1.0;
	// light from the window by day, from a lamp under the ceiling in the evening
	float on = step(0.42, h1(a * 1.3 + b)) * lights_on; vec3 lamp = vec3((h1(a + 7.0) - 0.5) * 0.8, up - 0.55, deep * 0.5) - h; float far2 = dot(lamp, lamp); vec3 warm = mix(vec3(1.0, 0.46, 0.14), vec3(1.0, 0.68, 0.34), h1(b + 12.0)); if (h1(a + b * 2.0) > 0.93) warm = vec3(0.45, 0.62, 1.0);
	vec3 lit = c * (daylight * 0.30 * exp(-max(h.z, 0.0) * 0.55) * (0.5 + 0.5 * max(face.z * -1.0, 0.25)) + on * warm * 2.3 * (0.25 + 0.75 * max(dot(normalize(lamp), face), 0.0)) / (0.6 + far2 * 0.55));
	// a net curtain or a pair of heavier ones, just behind the glass
	vec2 k = o + d.xy * (0.10 / d.z); float half_ = w.x * 0.5, folds = 0.78 + 0.22 * sin(k.x * 46.0 + sin(k.x * 13.0 + a) * 2.0), open = mix(0.30, 0.72, h1(a + 21.0)), cur = step(half_ * open, abs(k.x)) * step(0.45, h1(b + 17.0)); vec3 cloth = mix(vec3(0.80, 0.76, 0.68), paint(h1(a + 5.0)), step(0.5, h1(b + 19.0)));
	lit = mix(lit, cloth * folds * (daylight * 0.34 + on * warm * 0.42), cur); float net = step(0.72, h1(a + 31.0)) * (1.0 - cur) * smoothstep(0.06, -0.02, k.y); lit = mix(lit, vec3(0.85) * (0.85 + 0.15 * folds) * (daylight * 0.32 + on * warm * 0.36), net * 0.62);
	float grazing = pow(1.0 - clamp(d.z, 0.0, 1.0), 5.0); ALBEDO = vec3(0.0); EMISSION = lit * (1.0 - 0.9 * grazing) * vec3(0.92, 0.97, 0.95); ROUGHNESS = 0.045; SPECULAR = 0.62; METALLIC = 0.0;
	vec3 wob = vec3(sin(at.x * 2.1 + at.y * 1.3), sin(at.y * 1.7 + at.z * 2.3), sin(at.z * 1.9 + at.x * 1.1)) * 0.006; NORMAL = normalize((VIEW_MATRIX * vec4(n + wob, 0.0)).xyz);		// old glass is never quite flat
}
