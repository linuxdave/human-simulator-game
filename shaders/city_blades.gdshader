shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
// Blades of grass, and flowers, on the lawns of the city, in the colours of those in the old country. Every one works out here where it stands, so nothing is stored but where there is gravel.
#include "city_lamps.gdshaderinc"
global uniform float lights_on;
uniform sampler2D open : filter_linear, repeat_disable;		// 1 where grass may grow
uniform vec3 corner;				// of the lawn, in the world
uniform vec2 size = vec2(40.0);		// of the lawn
uniform float gap = 0.27;
uniform float share = 1.0;			// so many of the places are taken
uniform vec3 root_color : source_color = vec3(0.115, 0.165, 0.040);
uniform vec3 tip_color : source_color = vec3(0.42, 0.55, 0.15);
varying float up; varying vec3 at; varying float own; varying vec4 paint;
vec2 hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
void vertex() {
	float wide = floor(size.x / gap), i = float(INSTANCE_ID); vec2 g = vec2(mod(i, wide), floor(i / wide)), r = hash(g + corner.xz), r2 = hash(g + 71.7), p = (g + r) * gap;
	vec3 o = corner + vec3(p.x, 0.0, p.y); float d = distance(o, (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz), a = r.x * 6.283, cs = cos(a), sn = sin(a);
	float tall = step(0.5, textureLod(open, p / size, 0.0).r) * step(r2.x, share) * step(p.y, size.y) * (1.0 - smoothstep(38.0, 58.0, d)) * mix(0.65, 1.25, r2.y); up = UV.y; own = r.y; paint = COLOR;
	vec3 v = vec3(cs * VERTEX.x + sn * VERTEX.z, VERTEX.y * tall, cs * VERTEX.z - sn * VERTEX.x); v.xz *= tall > 0.0 ? mix(1.0, 1.7, smoothstep(8.0, 40.0, d)) : 0.0;
	float gust = 0.6 + 0.5 * sin(TIME * 1.1 + dot(o.xz, vec2(0.21, 0.13))) + 0.2 * sin(TIME * 3.1 + r.y * 6.28); v.xz += vec2(0.87, 0.49) * gust * 0.22 * v.y * up;
	at = o + v; VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(vec3(0.0, 1.0, 0.0) + vec3(cs * NORMAL.x + sn * NORMAL.z, 0.0, cs * NORMAL.z - sn * NORMAL.x) * 0.4, 0.0)).xyz);
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;		// both sides of a blade catch the light of the ground it stands on
	vec3 c = mix(mix(root_color, tip_color * mix(0.72, 1.16, own), smoothstep(0.0, 0.85, up)), paint.rgb, paint.a); ALBEDO = c; ROUGHNESS = 0.7; SPECULAR = 0.22 * up; AO = mix(0.55, 1.0, up); AO_LIGHT_AFFECT = 0.5; BACKLIGHT = c * 0.55 * up;
	if (lights_on > 0.0) EMISSION = c * lamps(at, vec3(0.0, 1.0, 0.0)) * lights_on;
}
