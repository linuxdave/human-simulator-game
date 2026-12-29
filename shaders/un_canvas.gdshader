shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The sky of The Unplace, close enough to touch: a painting on cloth, sewn from strips, with creases, a stain where the milk has been, and seams. Whoever runs into it makes a soft dent. From behind it is only cloth.
#include "res://shaders/un_common.gdshaderinc"
#include "res://shaders/un_far.gdshaderinc"
uniform vec4 dent[4];		// where, and how deep
uniform float bright = 1.0;
varying vec3 at; varying vec3 up; varying float pressed;
void vertex() {
	vec3 o = -normalize(vec3(VERTEX.x, 0.0, VERTEX.z)); pressed = 0.0; for (int i = 0; i < 4; i++) { float l = distance(VERTEX, dent[i].xyz); pressed += dent[i].w * (exp(-l * l * 0.10) + 0.10 * cos(l * 1.5) * exp(-l * 0.16)); }
	VERTEX += -o * pressed + o * 0.10 * sin(TIME * 0.4 + UV.x * 0.11 + UV.y * 0.07) * smoothstep(60.0, 0.0, UV.y); at = VERTEX; up = NORMAL;
}
// Close to, the sky is paint: broad strokes laid over one another, each of a single colour, as somebody does it who has a large brush and only until the opening.
vec3 strokes(vec2 p, vec3 here, float size, float seed, vec3 under) {
	vec3 side = normalize(vec3(-here.z, 0.0, here.x)), c = under; vec2 cell = floor(p / size); float top = -1.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 id = cell + vec2(float(i), float(j)), r = un_hash2(id + seed), q = un_hash2(id * 1.7 + seed + 31.0); if (q.y < top || (seed > 0.0 && r.x < 0.35)) continue;
		vec2 mid = (id + 0.5 + (r - 0.5) * 0.6) * size, d = p - mid; float a = 3.0 * (un_noise(mid * 0.035 + seed) - 0.3) + (q.x - 0.5) * 1.1, u = cos(a), v = sin(a); d = vec2(d.x * u + d.y * v, d.y * u - d.x * v) / size;
		float hair = un_noise(vec2(d.y * 34.0, d.x * 2.2) + id * 3.1), edge = length(pow(abs(d) * vec2(1.02, 2.0), vec2(1.6))) + 0.42 * hair * smoothstep(0.15, 0.85, abs(d.x)); if (edge > 0.82) continue;
		vec3 way = normalize(here + side * (mid.x - p.x) + vec3(0.0, mid.y - p.y - 16.0, 0.0)), k = textureLod(far, far_uv(way), 1.0).rgb; k = max(mix(vec3(dot(k, vec3(0.3, 0.6, 0.1))), k, 1.35), vec3(0.0)); k = mix(k, night(k, way), evening);
		top = q.y; c = k * (0.90 + 0.20 * q.x) * (0.90 + 0.20 * hair) * (1.0 + 0.16 * smoothstep(0.45, 0.82, edge) * sign(d.y)); }
	return c;
}
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 0.25, 0.5)) discard;
	float d = length(VERTEX), near = 1.0 - smoothstep(12.0, 55.0, d); vec3 k = vec3(UV / 1.1, 7.0); vec4 w = texture(book_color, k), s = texture(book_surface, k), big = texture(book_color, vec3(UV / 23.0, 27.0)); float cloth_ = mix(1.0, 0.55 + 0.90 * w.r * mix(0.8, 1.0, s.b), near * 0.8);
	vec3 way = normalize(at - vec3(0.0, 16.0, 0.0)); float crease = 0.90 + 0.20 * COLOR.g, thread = smoothstep(0.35, 0.9, COLOR.r) * mix(0.35, 0.18, evening);
	if (FRONT_FACING) {
		vec3 c = texture(far, far_uv(way)).rgb; c = max(mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 1.35), vec3(0.0)); c *= mix(0.94, 1.06, big.r * 1.0 + un_noise(UV * vec2(0.9, 5.0)) * 0.3 * near); vec3 n = night(c, way); n += vec3(1.0, 0.86, 0.62) * far_stars(way) * 2.6 * smoothstep(0.35, 1.0, evening); c = mix(c, n, evening);
		float close = 1.0 - smoothstep(45.0, 130.0, d); if (close > 0.0) { vec3 k = strokes(UV, at, 1.35, 3.0, strokes(UV, at, 3.1, 0.0, c)); c = mix(c, k, close); }
		c = mix(c, c * vec3(1.05, 1.02, 0.98) + 0.05, COLOR.b * 0.4); c = mix(c, vec3(0.86, 0.80, 0.74) * mix(1.0, 0.16, evening), COLOR.b * 0.45 * smoothstep(0.35, 0.65, un_noise(UV * vec2(0.45, 0.25)) + COLOR.b * 0.3));
		ALBEDO = c * crease * cloth_ * (1.0 - thread * 0.5) * bright * (1.0 + 0.25 * pressed);
	} else {
		vec3 c = texture(far, far_uv(way)).rgb; float l = dot(c, vec3(0.3, 0.6, 0.1)); float seam = smoothstep(0.35, 0.9, COLOR.r), damp = smoothstep(0.50, 0.68, un_noise(UV * vec2(0.10, 0.045) + 3.0) * 0.6 + un_noise(UV * vec2(0.5, 0.25)) * 0.4), rim = damp * (1.0 - smoothstep(0.68, 0.80, un_noise(UV * vec2(0.10, 0.045) + 3.0) * 0.6 + un_noise(UV * vec2(0.5, 0.25)) * 0.4)), warp = texture(book_color, vec3(UV / 6.7, 7.0)).r; vec3 bled = mix(vec3(l), c, 0.75);
		ALBEDO = (vec3(0.105, 0.080, 0.054) * (0.30 + 0.75 * w.r + 0.45 * warp) + bled * vec3(0.34, 0.26, 0.20) * mix(1.0, 0.22, evening) * (1.0 - 0.35 * damp)) * mix(0.62, 1.24, COLOR.g) * (1.0 - 0.45 * seam) * (1.0 - 0.25 * rim);
	}
}
