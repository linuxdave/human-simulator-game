shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
// A field of ripe wheat, sown in rows. As with the grass, every stalk works out for itself where it stands. A picture says where it has been trodden flat, and which way it lies.
#include "ground_common.gdshaderinc"
uniform vec3 eye;
uniform vec3 eye2;		// the second player's, or the same
uniform vec2 middle;
uniform vec2 turn = vec2(1.0, 0.0);	// cosine and sine of the field's angle
uniform float half_side = 20.0;
uniform sampler2D trod : filter_linear, repeat_disable, hint_default_black;
uniform float wind = 1.0;
instance uniform float gap = 0.15;
instance uniform float side = 36.0;
instance uniform vec2 first;
instance uniform float reach = 12.0;
instance uniform float inner = 0.0;
varying float up; varying vec3 tone; varying float ao; varying float shine;
void vertex() {
	float i = float(INSTANCE_ID); vec2 g = vec2(mod(i, side), floor(i / side)) + first, r = hash22(g + 13.0), r2 = hash22(g + 97.3);
	vec2 l = (g + 0.5 + (r - 0.5) * vec2(0.45, 1.0)) * gap - half_side; float edge = max(abs(l.x), abs(l.y)); vec2 p = middle + vec2(l.x * turn.x + l.y * turn.y, -l.x * turn.y + l.y * turn.x);
	float y = ground_at(p), d = min(distance(vec3(p.x, y, p.y), eye), distance(vec3(p.x, y, p.y), eye2)), keep = step(edge, half_side - 0.15 - 0.5 * r2.x) * step(d, reach) * step(inner, d + (r2.y - 0.5) * 2.0);
	vec4 t = textureLod(trod, l / (2.0 * half_side) + 0.5, 0.0); float lies = smoothstep(0.08, 0.75, t.b); vec2 way = t.rg * 2.0 - 1.0 + (r - 0.5) * 0.7; way = length(way) > 0.01 ? normalize(way) : vec2(1.0, 0.0);
	float a = r.x * 6.283, cs = cos(a), sn = sin(a), tall = mix(0.84, 1.10, r2.y) * mix(0.90, 1.08, vnoise(p * 0.22)) * keep; vec3 v = VERTEX; up = clamp(v.y, 0.0, 1.0); v = vec3(cs * v.x + sn * v.z, v.y, -sn * v.x + cs * v.z) * tall; if (UV.x > 1.5) v *= 1.0 - step(0.2, lies);
	vec2 dir = normalize(vec2(0.8, 0.45)); float gust = vnoise(p * 0.085 - dir * TIME * 0.95); vec2 bend = dir * (gust * gust * 0.62 + 0.05 * sin(TIME * 2.7 + r.y * 6.28 + p.x * 2.0)) * wind * (1.0 - lies) + (r - 0.5) * 0.16;
	float lean = lies * (1.34 + r2.x * 0.16); vec3 along = vec3(way.x * sin(lean), cos(lean), way.y * sin(lean)); v = vec3(v.x, 0.0, v.z) * (1.0 + 1.6 * lies) + along * v.y; v.xz += bend * up * up; v.y -= dot(bend, bend) * up * 0.35; v.y = max(v.y, 0.012 + 0.05 * r2.x * lies * up);
	VERTEX = (VIEW_MATRIX * vec4(vec3(p.x, y - 0.02, p.y) + v, 1.0)).xyz; vec3 n = normalize(vec3(cs, 0.0, -sn) * NORMAL.x * (1.0 - lies) * 0.7 + vec3(-dir.x * gust * 0.8, 1.0, -dir.y * gust * 0.8)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 straw = mix(vec3(0.42, 0.25, 0.055), vec3(0.60, 0.39, 0.11), r.y), ear = mix(vec3(0.50, 0.27, 0.05), vec3(0.70, 0.42, 0.11), r2.x), green = vec3(0.20, 0.17, 0.035);
	tone = mix(mix(green, straw, smoothstep(0.0, 0.45, up + r2.x * 0.25)), ear, step(0.75, UV.x)); tone *= 0.72 + 0.56 * fract(sin(dot(VERTEX.xz, vec2(91.7, 47.3))) * 437.5); if (UV.x > 1.5) tone = vec3(0.23, 0.145, 0.036); tone *= mix(0.86, 1.14, gust) * mix(1.0, 1.45, lies); ao = mix(mix(0.22, 1.0, smoothstep(0.0, 0.95, up)), 0.82, lies); shine = lies;
}
void fragment() { if (!FRONT_FACING) NORMAL = -NORMAL; ALBEDO = tone; ROUGHNESS = mix(0.72, 0.45, shine); SPECULAR = 0.25 + 0.25 * shine; AO = ao; AO_LIGHT_AFFECT = 0.75; BACKLIGHT = tone * 0.40 * up; }
