// The street lamps of the city stand in the same places at every crossing, so their light can simply be worked out: every lamp shines, near and far, and costs no light of the engine.
// Lamps are 18 m from a crossing along the streets that run east, on both kerbs, and half way between two crossings along those that run north (MuseStreet.lamps).
uniform vec3 middle = vec3(-520.0, 3.39, -490.0);
const vec3 LAMPLIGHT = vec3(1.0, 0.60, 0.27);
float one_lamp(vec3 to, vec3 n) { float d = dot(to, to); return max(dot(n, to) / sqrt(d) * 0.85 + 0.15, 0.0) * 19.0 / (5.0 + d * (1.0 + d * 0.012)); }
vec3 lamps(vec3 at, vec3 n) {
	vec3 p = at - middle; if (abs(p.x) > 241.0 || abs(p.z) > 201.0) return vec3(0.0);
	vec2 grid = vec2(60.0, 50.0), c = floor(p.xz / grid + 0.5) * grid, q = p.xz - c, s = vec2(q.x < 0.0 ? -1.0 : 1.0, q.y < 0.0 ? -1.0 : 1.0); float l = 0.0;		// c: the crossing next to it. Where that is the edge of the city, only the kerb on the land side has lamps
	l += one_lamp(vec3(s.x * 18.0 - q.x, 4.0 - p.y, 6.9 - q.y), n) * step(abs(c.y + 6.9), 200.0); l += one_lamp(vec3(s.x * 18.0 - q.x, 4.0 - p.y, -6.9 - q.y), n) * step(abs(c.y - 6.9), 200.0);
	l += one_lamp(vec3(7.9 - q.x, 4.0 - p.y, s.y * 25.0 - q.y), n) * step(abs(c.x + 7.9), 240.0); l += one_lamp(vec3(-7.9 - q.x, 4.0 - p.y, s.y * 25.0 - q.y), n) * step(abs(c.x - 7.9), 240.0);
	return LAMPLIGHT * l * 1.05;
}
