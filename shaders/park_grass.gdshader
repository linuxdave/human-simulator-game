shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
// The grass of the old country (grass.gdshader) in the park of New Nibbling: where it is mown it is short, and at night the street lamps shine on it. The map of the park stands in the place of the jungle.
#include "city_lamps.gdshaderinc"
global uniform float lights_on;
#include "ground_common.gdshaderinc"
#include "snow_common.gdshaderinc"
uniform vec2 eye;
uniform vec2 eye2;		// the second player's, or the same
uniform vec4 step_spot[6];		// places things are pressing the grass flat: x, y, z, radius
uniform vec3 root_color : source_color = vec3(0.115, 0.165, 0.040);
uniform vec3 tip_color : source_color = vec3(0.42, 0.55, 0.15);
uniform vec3 dry_color : source_color = vec3(0.72, 0.62, 0.30);
uniform float wind = 1.0;
instance uniform float gap = 0.2;
instance uniform float side = 48.0;	// tufts along one edge of a patch
instance uniform vec2 first;			// which tuft of the whole world this patch starts with
instance uniform float reach = 20.0;
instance uniform float inner = 0.0;
instance uniform float size = 1.0;
varying float up; varying vec3 tone; varying float ao; varying float white; varying vec3 shine; varying float mown;
void vertex() {
	float i = float(INSTANCE_ID); vec2 g = vec2(mod(i, side), floor(i / side)) + first;
	vec2 r = hash22(g), r2 = hash22(g + 71.7), p = (g + r) * gap; float d = min(distance(p, eye), distance(p, eye2));
	vec4 what = cover_at(p); float cover = what.r, lush = vnoise(p * 0.12), keep = step(0.10 + r2.x * 0.72, cover) * step(d, reach) * step(inner, d + (r2.y - 0.5) * 3.0);
	float shrink = smoothstep(reach, reach * 0.72, d), tall = size * mix(0.55, 1.25, r2.y) * mix(0.55, 1.35, lush) * mix(0.42, 1.0, what.g) * keep * shrink; mown = 1.0 - what.g; shine = vec3(p.x, middle.y + 0.1, p.y);
	float y = ground_at(p); white = snow_on(vec3(p.x, y, p.y), 0.97, 0.0); tall *= 1.0 - 0.30 * white; up = UV.y; float a = r.x * 6.283, cs = cos(a), sn = sin(a); vec3 v = VERTEX; v.xz *= mix(1.0, 1.5, smoothstep(8.0, reach, d)); v = vec3(cs * v.x + sn * v.z, v.y, -sn * v.x + cs * v.z) * tall;
	vec2 dir = normalize(vec2(0.8, 0.45)); float gust = vnoise(p * 0.16 - dir * TIME * 1.5) * 1.3 + 0.35 * sin(TIME * 3.1 + r.y * 6.28 + p.x) * 0.5; vec2 bend = dir * gust * 0.42 * wind + (r - 0.5) * 0.55;
	for (int k = 0; k < 6; k++) { vec3 o = vec3(p.x, y, p.y) - step_spot[k].xyz; float l = length(o); if (step_spot[k].w > 0.0 && l < step_spot[k].w) { float f = 1.0 - l / step_spot[k].w; bend += normalize(o.xz + 0.001) * f * 2.2; v.y *= 1.0 - f * 0.75; } }
	float q = up * up; v.xz += bend * v.y * 0.9 * up; v.y *= 1.0 - 0.18 * dot(bend, bend) * q; v.y = max(v.y, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(vec3(p.x, y - 0.03, p.y) + v, 1.0)).xyz;
	vec3 gn = normalize(vec3(ground_at(p - vec2(0.8, 0)) - ground_at(p + vec2(0.8, 0)), 1.6, ground_at(p - vec2(0, 0.8)) - ground_at(p + vec2(0, 0.8)))); NORMAL = normalize((VIEW_MATRIX * vec4(gn + vec3(cs, 0.0, -sn) * NORMAL.x * 0.45, 0.0)).xyz);
	float dry = smoothstep(0.55, 0.95, vnoise(p * 0.07 + 40.0) * 0.7 + r2.x * 0.42); tone = mix(tip_color * mix(0.72, 1.16, r.y), dry_color, dry * 0.75 * (1.0 - mown * 0.8)); tone *= mix(vec3(0.82, 0.92, 0.80), vec3(0.62, 0.86, 0.58), mown); ao = mix(0.55, 1.0, up);
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;		// both sides of a blade catch the light of the ground it stands on
	float s = white * smoothstep(0.30, 0.95, up) * 0.85; ALBEDO = mix(mix(root_color, tone, smoothstep(0.0, 0.85, up)), vec3(0.62, 0.67, 0.76), s); ROUGHNESS = 0.62; SPECULAR = 0.28 * up; AO = ao; AO_LIGHT_AFFECT = 0.55; BACKLIGHT = tone * 0.95 * mix(0.35, 1.0, up) * (1.0 - 0.7 * s);
	if (lights_on > 0.0) EMISSION = ALBEDO * lamps(shine, vec3(0.0, 1.0, 0.0)) * lights_on;
}
