shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, diffuse_burley;
// What grows on the hills of The Unplace: tufts of a very deep carpet, lilac, teal and rose. Like the grass of the bay, every tuft works out its own spot, so nothing has to be stored.
#include "res://shaders/un_ground_common.gdshaderinc"
uniform vec2 eye;
uniform vec2 eye2;
instance uniform float gap = 0.2;
instance uniform float side = 48.0;
instance uniform vec2 first;
instance uniform float reach = 20.0;
instance uniform float inner = 0.0;
instance uniform float size = 1.0;
varying float up; varying vec3 tone; varying float ao;
void vertex() {
	float i = float(INSTANCE_ID); vec2 g = vec2(mod(i, side), floor(i / side)) + first, r = un_hash2(g), r2 = un_hash2(g + 71.7), p = (g + r) * gap; float d = min(distance(p, eye), distance(p, eye2)); vec4 a = textureLod(cover_a, land_uv(p), 0.0), b = textureLod(cover_b, land_uv(p), 0.0);
	float cover = max(b.a * (1.0 - a.r), a.g * 0.75), wild = un_noise(p * 0.13), keep = step(0.12 + r2.x * 0.75, cover) * step(d, reach) * step(inner, d + (r2.y - 0.5) * 3.0), shrink = smoothstep(reach, reach * 0.72, d), tall = size * mix(0.62, 1.15, r2.y) * mix(mix(0.40, 1.30, smoothstep(0.25, 0.8, wild)), 0.62, a.g) * keep * shrink;
	float y = land_at(p); up = UV.y; float an = r.x * 6.283, cs = cos(an), sn = sin(an); vec3 v = VERTEX; v.xz *= mix(1.25, 1.9, smoothstep(8.0, reach, d)); v = vec3(cs * v.x + sn * v.z, v.y, -sn * v.x + cs * v.z) * tall; float curl = up * up; v.xz += (vec2(cs, sn) * (0.55 + 0.5 * sin(g.x * 1.7 + g.y)) + vec2(sin(TIME * 0.7 + p.x * 0.21), cos(TIME * 0.6 + p.y * 0.17)) * 0.16) * v.y * 0.85 * up; v.y *= 1.0 - 0.32 * curl;
	VERTEX = (VIEW_MATRIX * vec4(middle + vec3(p.x, y - 0.03, p.y) + v, 1.0)).xyz; vec3 gn = normalize(vec3(land_at(p - vec2(0.8, 0)) - land_at(p + vec2(0.8, 0)), 1.6, land_at(p - vec2(0, 0.8)) - land_at(p + vec2(0, 0.8)))); NORMAL = normalize((VIEW_MATRIX * vec4(gn + vec3(cs, 0.0, -sn) * NORMAL.x * 0.45, 0.0)).xyz);
	vec3 one = mix(vec3(0.150, 0.420, 0.370), vec3(0.440, 0.290, 0.560), smoothstep(0.32, 0.68, b.b)); one = mix(one, vec3(0.80, 0.46, 0.42), smoothstep(0.60, 0.85, un_noise(p * 0.09 + 30.0) * 0.8 + r2.x * 0.25)); one = mix(one, pasture(p, mix(b.b, r2.x, 0.4)) * 1.1, a.g); tone = one * mix(0.75, 1.25, r.y); ao = mix(0.45, 1.0, up) * b.r;
}
void fragment() { if (!FRONT_FACING) NORMAL = -NORMAL; vec3 k = mix(tone * 0.42, tone * 1.15, smoothstep(0.0, 0.9, up)); ALBEDO = k; ROUGHNESS = 0.85; SPECULAR = 0.15; AO = ao; AO_LIGHT_AFFECT = 0.5; BACKLIGHT = k * 0.7 * up; }
