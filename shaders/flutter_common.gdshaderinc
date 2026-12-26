// Where a butterfly or a firefly is. Each keeps to its own patch of grass; patches come round again every 36 metres.
#include "ground_common.gdshaderinc"
uniform vec2 eye;
const float SIDE = 36.0;
void spot(float id, float quick, out vec3 c, out vec2 go, out vec2 own, out vec2 k, out float keep) {
	vec2 s = hash22(vec2(id * 1.37, 3.7)), cell = s * SIDE, home = cell + SIDE * floor((eye - cell) / SIDE + 0.5); k = hash22(vec2(id * 2.11, 91.3)); own = hash22(floor(home) * 0.37 + 5.0);
	float t = TIME * mix(0.65, 1.15, k.x) + own.x * 60.0; vec2 a = vec2(t * 0.53 * quick + s.x * 40.0, t * 0.47 * quick + s.y * 40.0), b = vec2(t * 1.9 * quick + k.y * 20.0, t * 2.3 * quick + k.x * 20.0);
	vec2 p = home + vec2(sin(a.x), cos(a.y)) * 2.6 + vec2(sin(b.x), cos(b.y)) * 0.55; go = normalize(vec2(cos(a.x) * 1.38 + cos(b.x) * 1.05, -sin(a.y) * 1.22 - sin(b.y) * 1.27) + 0.0001);
	float d = distance(p, eye), y = ground_at(p); keep = step(0.22 + own.y * 0.35, cover_at(home).r) * smoothstep(SIDE * 0.5, SIDE * 0.42, d) * step(sea_level + 0.4, y) * step(0.7, d);
	c = vec3(p.x, y + max(mix(0.45, 1.6, own.y) + 0.30 * sin(t * 1.3 + s.x * 30.0) + 0.10 * sin(t * 8.0) * step(0.9, quick), 0.25), p.y);
}
