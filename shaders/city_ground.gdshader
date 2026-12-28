shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The ground of New Nibbling: one sheet of streets, and on it the pavements. Where a spot lies stands in the maps of the survey (tools/city_dress/lay_ground.py): how far it is to the kerb, to the houses and to the sea,
// how far along and across which street, and in which quarter. What is laid there and what is painted on it is worked out here.
#include "city_lamps.gdshaderinc"
#include "snow_common.gdshaderinc"
#include "city_paving.gdshaderinc"
#include "city_drops.gdshaderinc"
global uniform float lights_on;
uniform sampler2D cover : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cover_bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D near_map : filter_linear, repeat_disable;		// to the kerb (more than nothing: pavement), to the line of the houses (more than nothing: behind it), to the sea, to the end of a row of parked cars
uniform sampler2D way_map : filter_nearest, repeat_disable;		// along the street, across it from its middle (right of whoever goes along it: more than nothing)
uniform sampler2D kind_map : filter_nearest, repeat_disable;		// which piece of street, which street, which block, quarter + 16 * place
uniform vec2 map_from;
uniform float map_step = 0.5;
uniform vec4 pieces[64];		// from, to, half as wide, whether it is a quiet one
uniform vec4 stripes[64];		// the middles of up to four crossings on it
uniform int way_kind[48];		// what a street is paved with: 0 asphalt
uniform vec2 heart;		// the fountain
uniform int part = 0;		// 0 streets, 1 pavements, 2 the wall of the quay
varying vec3 at;
varying vec3 out_;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; out_ = normalize(MODEL_NORMAL_MATRIX * NORMAL); }


// All about as bright as one another, and none much brighter than the asphalt: run across them, and the ground must not flicker.
const vec3 PAINTS[7] = { vec3(0.56, 0.085, 0.065), vec3(0.52, 0.185, 0.030), vec3(0.030, 0.27, 0.34), vec3(0.42, 0.275, 0.045), vec3(0.29, 0.12, 0.42), vec3(0.07, 0.27, 0.10), vec3(0.50, 0.145, 0.24) };
vec3 paints(float i) { return PAINTS[int(mod(i, 7.0))]; }
// What the painters have left on the street: one large thing every nine metres. a: whether there is paint at all.
vec4 art(vec2 u, float seed, float w) {
	float n = floor(u.x / 9.0), t = mod(n * 5.0 + seed * 3.0, 6.0), o = floor(h2(vec2(n, seed + 3.0)) * 7.0); vec2 v = vec2(u.x - (n + 0.5) * 9.0, u.y); float r = length(v), a = atan(v.y, v.x); vec3 c = paints(o); float on = 0.0;
	if (t < 1.0) { float k = floor(r / 0.82); c = paints(k + o); on = smoothstep(4.95, 4.90, r); }
	else if (t < 2.0) { float k = floor((v.x + abs(mod(v.y, 2.6) - 1.3) * 1.2) / 1.25); c = paints(k * 2.0 + o); on = step(0.30, h2(vec2(k, n + 9.0))) * smoothstep(5.2, 5.1, abs(v.y)); }
	else if (t < 3.0) { vec2 g = floor(v / 1.7), e = v - (g + 0.5) * 1.7; float s = 0.32 + 0.42 * h2(g + n); c = paints(floor(h2(g + n + 4.0) * 7.0)); on = smoothstep(s + w, s - w, length(e)); }
	else if (t < 4.0) { float p = 2.7 + 1.5 * cos(a * 7.0 + o); c = paints(o); on = smoothstep(p + w, p - w, r); if (r < 1.45) c = paints(o + 3.0); if (r < 0.75) c = paints(o + 1.0); }
	else if (t < 5.0) { float k = floor((v.x + v.y * 0.7) / 0.95); c = paints(k + o); on = step(0.5, fract(k * 0.5)) * smoothstep(4.9, 4.8, abs(v.y)); }
	else { float e = abs(v.y) - 3.4 * (1.0 - v.x * v.x / 19.0); c = vec3(0.34, 0.33, 0.30); on = smoothstep(w, -w, e); if (r < 2.1) c = paints(o + 2.0); if (r < 1.0) c = vec3(0.05); if (length(v - vec2(0.45, -0.5)) < 0.36) c = vec3(0.40); }
	return vec4(mix(c, vec3(0.30, 0.22, 0.17), clamp(w * 0.8 - 0.1, 0.0, 0.7)), on);
}

// A street of its own kind. p: along it, across it from its middle; side: to its edge.
Look lane(int kind, vec2 p, float side, float w, vec2 gx, vec2 gy) {
	float u = p.x, v = p.y, a = abs(v); const bool x = true, ns = false; Look o;
	if (kind == 1) { o = lay(SETTS, p, x, gx, gy); o.c *= vec3(1.08, 1.0, 0.90); Look t = lay(GRANITE, p, x, gx, gy); t.c *= vec3(0.98, 0.93, 0.84); float s = band(a - 1.05, 0.26, w); over(o, t, s); line(o, band(abs(a - 1.05) - 0.27, 0.018, w)); Look e = lay(OLD, p, x, gx, gy); over(o, e, smoothstep(1.62, 1.50, side)); Look g = lay(SLATE, p, ns, gx, gy); over(o, g, band(side - 1.72, 0.14, w)); }
	else if (kind == 2) { o = lay(FAN_FINE, p, x, gx, gy); float s = fract((v + sin(u * 0.571) * 1.15) / 3.2), f = fwidth(v) / 3.2 + 0.004; float dark = smoothstep(0.0, f, s) * smoothstep(0.5 + f, 0.5, s); dark = mix(dark, 0.5, clamp(w * 1.2 - 0.2, 0.0, 1.0)); o.c *= mix(vec3(1.00, 0.95, 0.85), vec3(0.50, 0.54, 0.60), dark);		// long waves and not too dark: whoever runs along here crosses fewer than two a second
		 Look e = lay(GRANITE, p, x, gx, gy); over(o, e, smoothstep(0.62, 0.58, side)); line(o, band(side - 0.6, 0.02, w)); }
	else if (kind == 3) { o = lay(TAR, p, x, gx, gy); Look e = lay(TOFFEE, p, x, gx, gy); over(o, e, smoothstep(0.72, 0.68, side)); line(o, band(side - 0.7, 0.03, w)); }
	else if (kind == 4) { o = lay(TAR_STONES, p, x, gx, gy); o.c *= vec3(0.96, 1.0, 1.04); float d = abs(v + 1.4); Look b = lay(PLANKS, p, ns, gx, gy); over(o, b, band(d, 0.62, w)); float rail = band(d - 0.72, 0.035, w), gap = band(d - 0.66, 0.030, w); o.c = mix(o.c, vec3(0.012), gap); o.c = mix(o.c, vec3(0.42, 0.40, 0.38), rail); o.m = rail * 0.85; o.r = mix(o.r, 0.30, rail); o.n *= 1.0 - max(rail, gap); Look e = lay(SQUARE, p, x, gx, gy); over(o, e, smoothstep(1.62, 1.55, side)); }
	else if (kind == 5) { o = lay(COBBLE_MOSS, p, x, gx, gy); Look b = lay(HERRING, p, x, gx, gy); float s = 1.25 + 0.30 * sin(u * 0.42); over(o, b, smoothstep(s + 0.02, s - 0.02, a)); Look e = lay(BRICK, p, x, gx, gy); over(o, e, band(a - s - 0.11, 0.11, w)); }
	else if (kind == 6) { o = lay(HEX, p, x, gx, gy); Look b = lay(CHECK, p, x, gx, gy); b.c *= vec3(1.05, 0.98, 0.90); over(o, b, step(a, 0.9)); Look e = lay(HERRING_RED, p, x, gx, gy); over(o, e, max(smoothstep(0.72, 0.68, side), band(a - 1.04, 0.14, w))); line(o, max(band(side - 0.7, 0.02, w), band(abs(a - 1.04) - 0.14, 0.015, w))); }
	else if (kind == 7) { o = lay(GRANITE, p, x, gx, gy); Look b = lay(SLATE, p, x, gx, gy); over(o, b, max(band(mod(u, 5.7) - 2.85, 0.24, w), band(a - 2.86, 0.24, w))); float brass = band(a - 2.86, 0.03, w); o.c = mix(o.c, vec3(0.52, 0.35, 0.12), brass); o.m = brass; o.r = mix(o.r, 0.28, brass); o.n *= 1.0 - brass; }
	else if (kind == 8) { o = lay(HERRING_RED, p, x, gx, gy); Look b = lay(SETTS, p, x, gx, gy); over(o, b, max(band(mod(u, 9.6) - 4.8, 0.42, w), smoothstep(0.72, 0.68, side))); Look f = lay(FRAMED, p, x, gx, gy); over(o, f, step(a, 0.9) * (1.0 - band(mod(u, 9.6) - 4.8, 0.42, w))); }
	else if (kind == 9) { o = lay(FAN, p, x, gx, gy); o.c *= vec3(1.10, 1.02, 0.95); Look e = lay(RECT, p, x, gx, gy); over(o, e, smoothstep(0.82, 0.78, side)); Look g = lay(SLATE, p, ns, gx, gy); over(o, g, max(band(side - 0.92, 0.12, w), band(a, 0.22, w))); }
	else if (kind == 10) { o = lay(TOFFEE, p, x, gx, gy); Look e = lay(SETTS, p, x, gx, gy); over(o, e, max(smoothstep(0.62, 0.58, side), band(a, 0.34, w))); }
	else if (kind == 11) { o = lay(STARS, p, x, gx, gy); Look f = lay(TOFFEE, p, x, gx, gy); vec2 q = abs(vec2(mod(u, 6.6) - 3.3, v)); float s = max(q.x, q.y); over(o, f, smoothstep(2.12, 2.08, s)); Look e = lay(BRICK, p, x, gx, gy); over(o, e, max(band(s - 2.2, 0.12, w), smoothstep(0.62, 0.58, side))); }
	else if (kind == 12) { o = lay(CHESS, p, x, gx, gy); Look e = lay(SANDSTONE, p, x, gx, gy); over(o, e, smoothstep(0.72, 0.68, side)); line(o, band(side - 0.7, 0.03, w)); }
	else if (kind == 13) { o = lay(BIG, p, x, gx, gy); Look e = lay(OLD, p, x, gx, gy); over(o, e, smoothstep(1.2, 0.8, side)); }
	else { o = lay(PLANKS, p, ns, gx, gy); Look e = lay(GRAVEL, p, x, gx, gy); over(o, e, smoothstep(1.2, 1.0, side)); }
	return o;
}

// Rings and a star round a place that everybody meets at.
Look rose(int a_, int b_, vec2 q, float big, float n, float w, vec2 gx, vec2 gy) {
	float r = length(q), a = atan(q.y, q.x); Look o = lay(a_, q, false, gx, gy), b = lay(b_, q, false, gx, gy); float s = big * (0.40 + 0.34 * (1.0 - abs(fract(a * n / 6.2831853) - 0.5) * 2.0));
	Look f = lay(FINE, q, false, gx, gy); over(o, f, smoothstep(big, big - 0.05, r) * smoothstep(big * 0.80, big * 0.80 + 0.05, r)); over(o, b, smoothstep(s + 0.02 + w, s - 0.02 - w, r)); over(o, b, band(r - big, 0.24, w)); Look g = lay(GRANITE, q, false, gx, gy); over(o, g, smoothstep(big * 0.2 + 0.02, big * 0.2 - 0.02, r)); line(o, max(band(r - big * 0.2, 0.02, w), max(band(r - big - 0.24, 0.02, w), band(r - big + 0.24, 0.02, w)))); return o;
}

void fragment() {
	vec2 p = at.xz, gx = dFdx(p), gy = dFdy(p), g = (p - map_from) / map_step; float w = clamp(length(fwidth(p)) * 0.6, 0.004, 0.6), grow = 0.0, dirt = 0.30, wet = 0.0, deep = 1.0, trod = 0.0, even = 0.0; Look o;		// even: along the kerb moss sits in every joint and in no large patches; a camera goes past there at arm's length
	 vec3 N = vec3(0.0, 1.0, 0.0);
	float c1 = cloud(p + 7.0, gx, gy, 0.031), c2 = cloud(p.yx, gx.yx, gy.yx, 0.113), c3 = cloud(p + 3.0, gx, gy, 0.47); vec2 tx = vec2(1.0, 0.0);		// tx: which way the paving runs here
	vec2 px = vec2(textureSize(near_map, 0)); vec4 m = texture(near_map, (g + 0.5) / px); float kerb = m.r, house = -m.g, sea = m.b;
	// along and across the street: from the four corners of the map that belong to the same one
	ivec2 i = clamp(ivec2(floor(g)), ivec2(0), ivec2(px) - 2); vec2 f = clamp(g - vec2(i), 0.0, 1.0); ivec2 e10 = i + ivec2(1, 0), e01 = i + ivec2(0, 1), e11 = i + ivec2(1, 1); vec4 k00 = texelFetch(kind_map, i, 0), k10 = texelFetch(kind_map, e10, 0), k01 = texelFetch(kind_map, e01, 0), k11 = texelFetch(kind_map, e11, 0);
	vec4 k = f.x < 0.5 ? (f.y < 0.5 ? k00 : k01) : (f.y < 0.5 ? k10 : k11); vec4 t = vec4((1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y) * vec4(step(abs(k00.g - k.g), 0.001), step(abs(k10.g - k.g), 0.001), step(abs(k01.g - k.g), 0.001), step(abs(k11.g - k.g), 0.001));
	vec2 v00 = texelFetch(way_map, i, 0).rg, v10 = texelFetch(way_map, e10, 0).rg, v01 = texelFetch(way_map, e01, 0).rg, v11 = texelFetch(way_map, e11, 0).rg, way = (v00 * t.x + v10 * t.y + v01 * t.z + v11 * t.w) / max(t.x + t.y + t.z + t.w, 1e-5);
	int piece = int(k.r * 255.0 + 0.5), which = int(k.g * 255.0 + 0.5), last = int(k.a * 255.0 + 0.5), quarter = min(last & 15, 8), place = last >> 4; bool known = which < 48 && t.x + t.y + t.z + t.w > 0.02; int kind = known ? way_kind[which] : 0;
	if (known) { vec2 d = vec2(v10.y - v00.y + v11.y - v01.y, v01.y - v00.y + v11.y - v10.y); if (step(abs(k00.g - k10.g) + abs(k00.g - k01.g) + abs(k00.g - k11.g), 0.001) > 0.5 && dot(d, d) > 0.2) { d = normalize(d); tx = vec2(d.y, -d.x); } else { d = vec2(way.y); known = false; } }
	vec2 ty = vec2(-tx.y, tx.x), q = known ? way : p, qx = vec2(dot(gx, tx), dot(gx, ty)), qy = vec2(dot(gy, tx), dot(gy, ty)); float seed = h2(vec2(float(which), float(piece)) + 3.7);
	if (part == 0) {
		bool open = piece < 64 && known; vec4 pc = open ? pieces[piece] : vec4(0.0, 0.0, 6.0, 0.0); float across = q.y, a = abs(across), half_ = pc.z, side = half_ - a, end = open ? min(q.x - pc.x, pc.y - q.x) : -1.0, k_ = -kerb;		// k_: how far it is to the pavement
		if (kind > 0 && open) {
			o = lane(kind, q, side, w, qx, qy); grow = kind == 13 ? 0.44 : 0.2; dirt = 0.34; wet = 0.35;
			float gut = smoothstep(0.34 + w, 0.34 - w, k_); Look s = lay(SLATE, q, false, qx, qy); s.c *= 1.5; over(o, s, gut); wet = max(wet, gut * 0.8);
		} else {
			// asphalt: two photographs of it, blotches as large as a car, tracks where wheels run, oil where cars wait, patches where somebody has dug
			o = lay(TAR, q, true, qx, qy); Look s = lay(TAR_OLD, p.yx + 1.7, false, gx.yx, gy.yx); if (known) s.n = vec2(dot(s.n, tx), dot(s.n, ty)); over(o, s, smoothstep(0.35, 0.65, c1 * 0.7 + c2 * 0.3)); o.c *= 0.80 + 0.36 * c1; dirt = 0.10; wet = 0.12; trod = 0.75; float worn = smoothstep(0.30, 0.75, c3 * 0.6 + c1 * 0.4), ink = 0.0; vec3 ink_ = vec3(0.0); float mid = half_ * 0.36;
			vec4 z_ = open ? stripes[piece] - q.x : vec4(1e3); float z = abs(z_.x) < abs(z_.y) ? z_.x : z_.y; z = abs(z_.z) < abs(z) ? z_.z : z; z = abs(z_.w) < abs(z) ? z_.w : z; float before = z * sign(across);		// so far on is the next crossing, for whoever drives on this side
			if (open) { float off = a - mid, track = band(abs(off) - 0.78, 0.30, 0.26), oil = band(off, 0.42, 0.40) * smoothstep(0.45, 0.8, c3) * smoothstep(20.0, 3.0, before) * step(1.5, before); o.c *= 1.0 - 0.15 * track; o.r -= 0.12 * track; o.c *= 1.0 - 0.40 * oil; o.r -= 0.24 * oil; trod = max(trod, track); }
			vec2 b = floor(q / vec2(7.3, 6.1)), e = fract(q / vec2(7.3, 6.1)) * vec2(7.3, 6.1); float dug = h2(b + 0.5 + float(which)); if (dug < 0.30 && known) { vec2 lo = vec2(h2(b + 1.1), h2(b + 2.2)) * 2.4 + 0.3, hi = lo + vec2(1.0, 0.8) + vec2(h2(b + 3.3), h2(b + 4.4)) * vec2(3.2, 2.4); float in_ = within(e.x, lo.x, hi.x, w) * within(e.y, lo.y, hi.y, w), seam = in_ - within(e.x, lo.x + 0.06, hi.x - 0.06, w) * within(e.y, lo.y + 0.06, hi.y - 0.06, w); if (dug < 0.08) { Look u = lay(SETTS, q, false, qx, qy); u.c *= 0.8; over(o, u, in_); } else o.c *= mix(1.0, dug < 0.19 ? 0.68 : 1.20, in_); o.c = mix(o.c, vec3(0.016), seam * 0.8); o.r = mix(o.r, 0.42, seam); worn *= 1.0 - in_ * 0.9; }
			// what is painted: a double line in the middle, a line where one stops, stripes where people cross (dull ones, on brick: in a car, bright and dark went past up to five times a second), and where one may park
			if (open) {
				const vec3 white = vec3(0.60, 0.59, 0.55), dull = vec3(0.47, 0.45, 0.41), yellow = vec3(0.66, 0.40, 0.06); float row = m.a, strip = smoothstep(2.12 + w, 2.12 - w, side), bay = strip * smoothstep(-w, w, row); int under = quarter == 6 ? SLATE : quarter == 4 ? COBBLE_MOSS : quarter == 1 ? HERRING_RED : quarter == 2 ? TOFFEE : quarter == 0 ? TAR_STONES : quarter == 3 ? OLD : SETTS;
				Look u = lay(under, q, false, qx, qy); u.c *= 0.86; over(o, u, bay); dirt = mix(dirt, 0.4, bay); trod *= 1.0 - bay * 0.6; Look l = lay(GRANITE, q, false, qx, qy); l.c *= 0.92; over(o, l, max(band(side - 2.12, 0.11, w) * step(-0.1, row), band(row, 0.10, w) * strip)); worn *= 1.0 - bay;
				float cross_ = smoothstep(1.55 + w, 1.55 - w, abs(z)) * smoothstep(0.40 - w, 0.40 + w, k_); Look c = lay(HERRING_RED, q, false, qx, qy); c.c *= vec3(0.86, 0.80, 0.78); over(o, c, cross_); line(o, band(abs(z) - 1.55, 0.03, w) * step(0.4, k_));
				float free = smoothstep(2.3, 2.4, abs(z)) * step(1.0, end) * (1.0 - pc.w), two = band(a - 0.17, 0.06, w) * free; ink_ = mix(ink_, yellow, two); ink = max(ink, two); float bars = cross_ * band(mod(across + 0.55, 1.10) - 0.55, 0.27, w), stop = within(before, 2.25, 2.65, w) * within(a, 0.35, half_ - 2.3, w) * (1.0 - pc.w); ink_ = mix(mix(ink_, dull, bars), white, stop); ink = max(ink, max(bars, stop));
				float box = band(mod(row + 2.9, 5.8) - 2.9, 0.05, w) * strip * step(0.3, row) * step(0.4, side); ink_ = mix(ink_, white, box); ink = max(ink, box);
				vec2 v = vec2(a - mid, before - 7.4); float shaft = within(v.y, -0.2, 1.6, w) * band(v.x, 0.09, w), tip = within(v.y, -1.0, -0.2, w) * smoothstep(w, -w, abs(v.x) - (v.y + 1.0) * 0.42); if (seed > 0.35 && pc.w < 0.5) { float arrow = max(shaft, tip); ink_ = mix(ink_, white, arrow); ink = max(ink, arrow); }
			}
			ink *= mix(1.0, 0.22, worn) * (0.72 + 0.28 * smoothstep(0.2, 0.5, o.h)); o.c = mix(o.c, ink_ * (0.80 + 0.35 * o.h), ink * 0.90); o.r = mix(o.r, 0.58, ink); o.n *= 1.0 - ink * 0.5;
			float gut = smoothstep(0.36 + w, 0.36 - w, k_); Look s2 = lay(SLATE, q, false, qx, qy); s2.c *= 1.7; over(o, s2, gut); wet = max(wet, gut); trod *= 1.0 - gut;
		}
		// the drains, and a lid in the road
		if (open) {
			float n = floor(q.x / 23.0); vec2 d = vec2(q.x - (n + 0.3 + 0.4 * h2(vec2(n, float(which)))) * 23.0, k_ - 0.21); if (abs(d.x) < 0.42 && abs(d.y) < 0.19) { float bar_ = step(0.5, fract(d.x / 0.085)); o = Look(mix(vec3(0.004), vec3(0.070, 0.067, 0.064), bar_), 0.5, bar_, vec2(0.0), 0.55 * bar_); wet = 0.0; }
			n = floor(q.x / 31.0); float s = h2(vec2(n, float(which) + 5.0)); vec2 l = vec2(across - (s > 0.5 ? 1.0 : -1.0) * (0.9 + s), q.x - (n + 0.2 + 0.6 * h2(vec2(n, 9.1))) * 31.0) / 0.36; float r = length(l); if (r < 1.12) { if (r < 1.0) { vec2 u = l * 0.5 + 0.5; vec2 b = texture(cover_bump, u).xy * 2.0 - 1.0; o = Look(texture(cover, u).rgb * 0.62, 0.46, 0.6, vec2(b.x, -b.y), 0.55); wet = 0.0; } else o.c *= 0.45; }
		}
	} else if (part == 1) {
		float side = 1e3; bool foot = kind > 0 && known && piece > 63;
		if (foot) side = pieces[63].z;		// not used: the edge of a lane is the wall of a house
		int MAIN[9] = { SQUARE, HEX, TOFFEE, RECT, HERRING, HERRING_RED, GRANITE, RECT, FAN }, EDGE[9] = { TAR_STONES, HERRING_RED, SETTS, BIG, COBBLE_MOSS, SETTS, SLATE, SETTS, SETTS }, HOUSE[9] = { OLD, BRICK, CRAZY, SETTS, CRAZY, SLATE, FAN_FINE, FAN, OLD }, YARD[9] = { SETTS, TAR_OLD, BRICK, GRAVEL, OLD, COBBLE_MOSS, TAR_STONES, BIG, OLD };
		// the three strips of a pavement are different stones, but about equally bright: whoever runs across them does not see them blink
		float MAIN_[9] = { 1.0, 0.86, 1.0, 0.92, 1.0, 1.12, 0.85, 0.90, 1.0 }, EDGE_[9] = { 1.20, 1.50, 0.80, 0.70, 0.70, 0.68, 1.65, 0.90, 0.85 }, HOUSE_[9] = { 0.90, 1.26, 0.90, 0.90, 0.90, 1.17, 0.72, 0.90, 0.90 };
		if (house < -0.02) {		// behind the houses: what nobody tidies
			o = lay(YARD[quarter], p, true, gx, gy); Look s = lay(quarter == 1 ? BRICK : TAR_OLD, p, false, gx, gy); known = false; over(o, s, smoothstep(0.57, 0.62, c1 * 0.6 + c2 * 0.4)); grow = 0.46; dirt = 0.58; wet = 0.62; o.c *= 1.02;
		} else if (foot && place == 0) {
			o = lane(kind, q, house, w, qx, qy); grow = kind == 5 ? 0.62 : kind == 13 ? 0.50 : kind == 2 || kind == 7 ? 0.0 : 0.22; dirt = kind == 7 || kind == 2 ? 0.16 : 0.36; wet = kind == 1 ? 0.55 : 0.30; trod = 0.35;
			if (kind == 3) { vec4 u = art(q, 3.0, w); float worn = smoothstep(0.62, 0.86, c3 * 0.55 + o.h * 0.20 + c2 * 0.30), s = u.a * step(0.7, house) * mix(0.96, 0.30, worn); o.c = mix(o.c * 1.5, u.rgb * (0.95 + 0.4 * o.h), s); grow *= 1.0 - s; o.r = mix(o.r, 0.55, s); }
		} else if (place == 1) {		// Fountain Square: rings of dark stone round the fountain, fans between them, and a star
			vec2 r_ = p - heart; float r = length(r_); if (r < 9.6) o = rose(TOFFEE, SLATE, r_, 9.2, 16.0, w, gx, gy); else { o = lay(FAN, p, false, gx, gy); o.c *= vec3(1.08, 1.02, 0.94); Look s = lay(GRANITE, p, false, gx, gy); float a = atan(r_.y, r_.x), ray = abs(fract(a * 12.0 / 6.2831853) - 0.5) * r * 0.5236; over(o, s, max(band(ray, 0.22, w) * step(r, 25.0), max(band(r - 17.0, 0.34, w), band(r - 25.0, 0.34, w)))); Look u = lay(SLATE, p, false, gx, gy); over(o, u, max(band(r - 16.4, 0.18, w), max(band(r - 17.6, 0.18, w), band(r - 25.6, 0.18, w)))); Look b = lay(SQUARE, p, false, gx, gy); over(o, b, step(25.8, r)); }
			known = false; grow = 0.10; dirt = 0.22; wet = 0.22; trod = 0.35;
		} else if (place > 1 && place < 6) {
			vec2 r_ = p; if (place == 2) { o = lay(CRAZY, p, false, gx, gy); grow = 0.5; } else if (place == 3) { o = lay(OLD, p, false, gx, gy); Look s = lay(BIG, p, false, gx, gy); over(o, s, band(mod(p.x + p.y, 6.4) - 3.2, 0.5, w)); grow = 0.36; } else if (place == 4) { o = lay(TAR, p, false, gx, gy); vec4 u = art(vec2(p.x * 0.9 + p.y * 0.4, mod(p.y * 0.9 - p.x * 0.4, 10.0) - 5.0), 7.0, w); o.c = mix(o.c * 1.2, u.rgb * (0.95 + 0.4 * o.h), u.a * 0.85); } else { o = lay(CHESS, p, false, gx, gy); grow = 0.2; }
			known = false; dirt = 0.4; wet = 0.4; trod = 0.25;
		} else if (place == 6) { o = lay(GRASS, p, false, gx, gy); known = false; trod = 0.0; }
		else if (quarter == 8 || house > 40.0 || sea < 30.0 && house > 20.0) {		// along the sea
			o = lay(FAN, q, true, qx, qy); grow = 0.42; dirt = 0.4; wet = 0.35;
		} else {
			o = lay(MAIN[quarter], q, true, qx, qy); o.c *= MAIN_[quarter]; if (quarter == 3) o.c *= vec3(1.04, 0.97, 0.88); else if (quarter == 7) o.c *= vec3(0.97, 0.98, 1.0); Look h = lay(HOUSE[quarter], q, true, qx, qy); h.c *= HOUSE_[quarter]; over(o, h, smoothstep(0.52, 0.48, house)); line(o, band(house - 0.5, 0.015, w));
			grow = quarter == 4 ? 0.6 : quarter == 6 ? 0.0 : 0.26; grow *= mix(1.0, 0.35, smoothstep(0.4, 1.2, house) * smoothstep(1.2, 1.8, kerb)); wet = 0.12;
		}
		if (house > -0.02) { dirt = max(dirt, 0.28 + 0.5 * smoothstep(0.7, 0.0, house)); trod = max(trod, 0.30 * smoothstep(0.8, 1.6, house)); }
		if (place != 1 && kerb < 1.62 && known && !foot) { Look s = lay(EDGE[quarter], q, true, qx, qy); s.c *= EDGE_[quarter]; over(o, s, smoothstep(1.47, 1.43, kerb)); even = smoothstep(1.6, 1.4, kerb) * 0.8; Look b = lay(GRANITE, q, true, qx, qy); over(o, b, band(kerb - 1.52, 0.08, w)); line(o, band(abs(kerb - 1.52) - 0.09, 0.012, w)); trod *= smoothstep(1.2, 1.8, kerb); }
		if (sea < 6.0) { Look s = lay(BIG, p, false, gx, gy); over(o, s, smoothstep(5.42, 5.38, sea)); Look u = lay(SANDSTONE, p, false, gx, gy); u.c *= 1.12; over(o, u, smoothstep(1.32, 1.28, sea)); Look b = lay(SLATE, p, false, gx, gy); over(o, b, max(band(sea - 1.42, 0.12, w), band(sea - 5.4, 0.12, w))); known = known && sea > 5.6; wet = 0.4; }
		if (kerb < 0.34) { Look s = lay(GRANITE, q, true, qx, qy); s.c = mix(s.c, vec3(0.34, 0.33, 0.315), 0.55); over(o, s, smoothstep(0.302, 0.298, kerb)); line(o, max(band(kerb - 0.30, 0.010, w), band(mod(q.x, 1.1) - 0.55, 0.007, w) * step(kerb, 0.30))); if (kerb < 0.31) { grow = 0.0; dirt = 0.25; wet = 0.0; } }
		if (out_.y < 0.5) { N = out_; deep = 0.0; trod = 1.0; }		// the face of the kerb
	} else {
		bool x = abs(out_.x) > 0.7; vec2 u = vec2(x ? at.z : at.x, -at.y), a = dFdx(u), b = dFdy(u); o = lay(BIG, u, false, a, b); Look s = lay(SANDSTONE, u, false, a, b); over(o, s, smoothstep(2.62, 2.68, at.y)); line(o, band(at.y - 2.65, 0.03, 0.01)); float tide = smoothstep(-0.2, -1.6, at.y + 0.5 * c2); o.c *= mix(vec3(1.0), vec3(0.30, 0.38, 0.26), tide); o.r = mix(o.r, 0.35, tide); N = out_; deep = 0.0; dirt = 0.5; known = false; trod = 1.0;
	}
	if (known) o.n = tx * o.n.x + ty * o.n.y;
	// time: dirt in the joints, moss where nobody walks, a little water that has not run off
	float low = 1.0 - smoothstep(0.10, 0.55, o.h); vec3 soil = vec3(0.095, 0.072, 0.048); o.c = mix(o.c, soil * (0.6 + 0.8 * c2), clamp(dirt * (low * 0.75 + smoothstep(0.55, 0.85, c1 * 0.45 + c3 * 0.55) * 0.7), 0.0, 0.85)); o.c *= 0.86 + 0.28 * c1;
	if (grow > 0.0 && deep > 0.0) { float s = smoothstep(0.0, 0.22, grow * (0.55 + 0.9 * mix(c2, 0.5, even)) - o.h * 0.85 - 0.12 + 0.18 * (c3 - 0.5) * (1.0 - even)); Look u = lay(GRASS, p, false, gx, gy); u.c *= mix(vec3(0.75, 0.86, 0.60), vec3(1.0), c1); over(o, u, s * 0.92); }
	if (deep > 0.0 && N.y > 0.5) {		// what people and trees have let fall: against the kerbs, along the walls, least where cars and feet go
		float side = part == 0 ? -kerb : kerb, wall_ = part == 0 ? 9.0 : abs(house); vec3 blown = vec3(0.10, 0.045, 0.05) * smoothstep(part == 0 ? 0.9 : 0.35, 0.05, side) + vec3(0.07, 0.05, 0.04) * smoothstep(0.7, 0.1, wall_);
		strew(o, p, gx, gy, blown * (0.4 + 1.2 * c2), part == 0 ? mix(1.0, 0.30, smoothstep(0.6, 1.6, side)) : 1.0, smoothstep(0.25, 0.75, c1 * 0.4 + c2 * 0.6)); low = min(low, 1.0 - smoothstep(0.10, 0.55, o.h));
	}
	float pool = deep * wet * smoothstep(0.60, 0.72, c1 * 0.6 + c2 * 0.4 + 0.10 * low - 0.06); o.c *= 1.0 - 0.45 * pool; o.r = mix(o.r, 0.06, pool * (0.35 + 0.65 * low)); o.n *= 1.0 - pool * 0.75; float far = smoothstep(12.0, 70.0, -VERTEX.z);
	if (snow > 0.01 && deep > 0.0) { float s = snow_town(at, 1.0, far) * (1.0 - trod * 0.92) * smoothstep(0.0, 0.5, 0.75 + low - pool); o.c = mix(o.c, snow_tone(at) * 0.72, s); o.r = mix(o.r, 0.75, s); o.m *= 1.0 - s; o.n *= 1.0 - s * 0.8; o.c *= 1.0 - 0.22 * snow * trod; o.r = mix(o.r, o.r * 0.7, snow * trod); }
	ALBEDO = o.c; ROUGHNESS = clamp(o.r, 0.05, 1.0); METALLIC = o.m; SPECULAR = 0.42; vec2 n = o.n * mix(1.0, 0.45, far); vec3 bent = N; if (deep > 0.0) bent = normalize(vec3(n.x, 1.0, n.y)); else bent = normalize(N + (abs(N.x) > 0.7 ? vec3(0.0, -n.y, n.x) : vec3(n.x, -n.y, 0.0)) * 0.8);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz); AO = mix(1.0, 0.62 + 0.38 * smoothstep(0.0, 0.4, o.h), 1.0 - far); AO_LIGHT_AFFECT = 0.4; if (lights_on > 0.0) EMISSION = o.c * lamps(at, vec3(0.0, 1.0, 0.0)) * lights_on;
}
