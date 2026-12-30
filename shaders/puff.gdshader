shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;
// The cloud when a car bursts, as in a good cartoon: round heaps that roll out of one another, cream and orange first, then grey, and at last full of holes. Nothing here is a flat picture.
// A MultiMesh of round balls. INSTANCE_CUSTOM: which way it goes, and a number for how it looks; COLOR: which of the three it belongs to (0 the ball, 0.5 the ring along the ground, 1 the pillar of smoke), how large, how late (seconds / 10), how far (metres / 10).
#include "res://shaders/clouds.gdshaderinc"
global uniform float lights_on;
instance uniform float t = 0.0;		// seconds since then
varying float hot; varying float high; varying float over; varying float seed; varying vec3 way; varying flat float kind;
void vertex() {
	seed = INSTANCE_CUSTOM.w; kind = COLOR.r; float s = max(t - COLOR.b * 10.0, 0.0), size = COLOR.g, far = COLOR.a * 10.0; vec3 dir = INSTANCE_CUSTOM.xyz; vec3 go; float r;
	if (kind < 0.25) { go = dir * far * (1.0 - exp(-s * 5.2)) + vec3(0.0, s * 0.85 + s * s * 0.10, 0.0); r = size * (0.22 + 0.78 * (1.0 - exp(-s * 10.0))) * (1.0 + s * 0.10); over = smoothstep(1.15 + seed * 0.5, 2.5 + seed * 0.7, s); hot = exp(-s * (1.8 + seed * 1.3)) * (0.72 + 0.28 * seed); }
	else if (kind < 0.75) { go = dir * far * (1.0 - exp(-s * 2.6)) + vec3(0.0, size * 0.35 + s * 0.18, 0.0); r = size * (0.25 + 0.75 * (1.0 - exp(-s * 4.0))); over = smoothstep(0.55 + seed * 0.2, 1.55 + seed * 0.3, s); hot = 0.0; }
	else { go = dir * far * (1.0 - exp(-s * 0.7)) + vec3(0.0, 6.4 * (1.0 - exp(-s * 0.42)) + s * 0.35, 0.0); r = size * (0.35 + 0.65 * (1.0 - exp(-s * 1.6))) * (1.0 + s * 0.09); over = smoothstep(1.9 + seed * 0.8, 4.0 + seed, s); hot = 0.0; }
	if (t < COLOR.b * 10.0 || over >= 1.0) r = 0.0;
	vec3 d = normalize(VERTEX); float turn = s * (kind < 0.25 ? 1.5 : 0.8) * (seed > 0.5 ? 1.0 : -1.0); d.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * d.xz; way = d; vec3 a = normalize(cross(d, vec3(0.31, 0.95, 0.11))), b = cross(d, a);
	float h = bulge(d, seed, s * 0.8), h1 = bulge(normalize(d + a * 0.10), seed, s * 0.8), h2 = bulge(normalize(d + b * 0.10), seed, s * 0.8); high = h; NORMAL = normalize(d - a * (h1 - h) * 3.2 - b * (h2 - h) * 3.2); VERTEX = go + d * r * (0.70 + 0.46 * h);
}
void fragment() {
	float n = cn3(way * 4.6 + seed * 31.0); if (n * 0.72 + high * 0.28 < over * 1.02) discard;
	// Hot things are brightest where the heaps part. Cream, orange, a deep red brown, and grey, which gets lighter as it thins out.
	float k = clamp(hot * 1.20 - 0.06 + (0.50 - high) * 1.25 * smoothstep(0.02, 0.35, hot), 0.0, 1.0); vec3 ash = kind > 0.25 && kind < 0.75 ? vec3(0.44, 0.385, 0.315) : mix(vec3(0.085, 0.078, 0.076), vec3(0.34, 0.325, 0.31), clamp(over * 0.7 + (1.0 - exp(-t * 0.55)) * 0.75, 0.0, 1.0));
	vec3 c = mix(ash, vec3(0.30, 0.055, 0.012), smoothstep(0.03, 0.16, k)); c = mix(c, vec3(1.0, 0.27, 0.018), smoothstep(0.14, 0.38, k)); c = mix(c, vec3(1.0, 0.66, 0.22), smoothstep(0.40, 0.66, k)); c = mix(c, vec3(1.0, 0.90, 0.66), smoothstep(0.66, 0.94, k));
	float lit = smoothstep(0.10, 0.55, k); ALBEDO = c * mix(mix(0.50, 1.12, high), 0.62, lit); ROUGHNESS = 1.0; BACKLIGHT = c * 0.22; EMISSION = c * lit * mix(0.50, 0.30, lights_on) * (0.55 + 0.6 * k);
}
