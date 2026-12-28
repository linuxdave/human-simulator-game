shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The streets of the city: one sheet. Where you are on it says what is painted there. They run every 60 m (north and south, 14 m wide) and every 50 m (east and west, 12 m wide).
#include "city_lamps.gdshaderinc"
global uniform float lights_on;
uniform sampler2D tar : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tar_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cover : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cover_bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); }

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float band(float d, float half_, float w) { return smoothstep(half_ + w, max(half_ - w, 0.0), abs(d)); }
float within(float d, float lo, float hi, float w) { return smoothstep(lo - w, lo + w, d) * smoothstep(hi + w, hi - w, d); }

void fragment() {
	vec2 p = at.xz - middle.xz, grid = vec2(60.0, 50.0), cell = floor(p / grid + 0.5), q = p - cell * grid; float w = clamp(length(fwidth(p)) * 0.6, 0.004, 0.6); bool ns = abs(q.x) < 7.0, ew = abs(q.y) < 6.0;
	// along: from the middle of the crossing. across: from the middle of the street. side: how far it is to the kerb. right: on this side one drives up to the crossing.
	bool n_s = ns && !ew; float across = n_s ? q.x : q.y, along = abs(n_s ? q.y : q.x), wide = n_s ? 7.0 : 6.0, right = n_s ? q.x * sign(q.y) : -q.y * sign(q.x), mid = (n_s ? 25.0 : 30.0) - along, near = n_s ? 6.6 : 7.6, side = wide - abs(across), lane = n_s ? 4.55 : 4.0; vec2 arc = max(vec2(9.5, 8.5) - abs(q), vec2(0.0)); float kerb = length(arc) - 2.5;		// how far it is to the pavement, round its corners (MuseBlock.ROUND)
	vec2 road = cell * 2.0 + (n_s ? vec2(0.0, sign(q.y)) : vec2(sign(q.x), 0.0)); float seed = h2(road + 3.7);
	// asphalt: two sizes of the same picture, blotches as large as a car, tracks where wheels run, oil where cars wait, patches where somebody has dug
	float grain = textureLod(skin, vec3(p * 0.041, 6.0), 1.0).g * 3.26, fine = texture(skin, vec3(p * 0.17 + 0.3, 6.0)).g * 3.26; vec3 c = mix(texture(tar, p * 0.36).rgb, texture(tar, p.yx * 0.093 + 0.37).rgb, 0.42) * vec3(0.92, 0.93, 0.96); float rough = 0.86 - 0.10 * smoothstep(1.0, 1.4, grain), worn = smoothstep(0.62, 1.05, fine * 0.55 + grain * 0.5);
	c *= mix(0.80, 1.16, clamp(grain - 0.5, 0.0, 1.0)); vec3 paint_ = vec3(0.0); float ink = 0.0;
	if (!(ns && ew)) {
		float off = abs(across) - 2.7, track = band(abs(off) - 0.78, 0.30, 0.26), oil = band(off, 0.42, 0.40) * smoothstep(0.75, 1.25, fine) * smoothstep(30.0, 9.0, along) * step(0.0, right); c *= 1.0 - 0.17 * track; rough -= 0.10 * track; c *= 1.0 - 0.42 * oil; rough -= 0.24 * oil;
	} else { float turn = abs(length(abs(q) - vec2(7.6, 6.6)) - 4.7); c *= 1.0 - 0.12 * band(abs(turn - 0.78), 0.26, 0.26); }
	vec2 g = floor(p / vec2(7.3, 6.1)), e = fract(p / vec2(7.3, 6.1)) * vec2(7.3, 6.1); float dug = h2(g + 0.5); if (dug < 0.20 && side > 0.45) { vec2 lo = vec2(h2(g + 1.1), h2(g + 2.2)) * 2.4 + 0.3, hi = lo + vec2(1.0, 0.8) + vec2(h2(g + 3.3), h2(g + 4.4)) * vec2(3.2, 2.4); float in_ = within(e.x, lo.x, hi.x, w) * within(e.y, lo.y, hi.y, w), seam = in_ - within(e.x, lo.x + 0.05, hi.x - 0.05, w) * within(e.y, lo.y + 0.05, hi.y - 0.05, w); c *= mix(1.0, dug < 0.1 ? 0.66 : 1.16, in_); c = mix(c, vec3(0.012), seam * 0.8); rough = mix(rough, 0.45, seam); worn *= 1.0 - in_ * 0.9; }
	float vein = texture(skin, vec3(p * 0.083 + 0.11, 5.0)).g * 2.85, crack = smoothstep(0.014 + w * 0.3, 0.0, abs(vein - 0.97)) * smoothstep(0.95, 1.2, grain); c *= 1.0 - 0.60 * crack;
	// what is painted: a double line in the middle, a line where one stops, stripes where people cross, and where one may park. The stripes are so broad that their white is a duller one: in a car, bright and dark went past up to five times a second.
	if (!(ns && ew)) {
		float open = step(near + 3.8, along); vec3 white = vec3(0.70, 0.70, 0.67), dull = vec3(0.50, 0.50, 0.48), yellow = vec3(0.72, 0.44, 0.055);
		float two = band(abs(across) - 0.17, 0.06, w) * open; paint_ = mix(paint_, yellow, two); ink = max(ink, two);
		float bars = within(along, near, near + 3.1, w) * band(mod(across + 0.55, 1.10) - 0.55, 0.29, w) * smoothstep(0.42 - w, 0.42 + w, kerb); float stop = within(along, near + 3.8, near + 4.25, w) * within(right, 0.35, lane - 0.1, w); paint_ = mix(mix(paint_, dull, bars), white, stop); ink = max(ink, max(bars, stop));
		float a = abs(across), edge = n_s ? 9.0 : 15.0, park = band(a - lane, 0.05, w) * step(mid, edge) * (n_s ? 1.0 : step(3.0, mid)); float m = mod(mid + 3.0, 6.0) - 3.0; m = abs(abs(m) - 3.0); park = max(park, band(m, 0.05, w) * step(lane - 0.05, a) * step(0.4, side) * step(mid, edge + 0.1)); paint_ = mix(paint_, white, park); ink = max(ink, park);
		if (!n_s && mid < 3.0) { float z = band(fract((a - lane + mid * sign(q.x)) / 1.1) - 0.5, 0.055, w) * step(lane + 0.12, a) * step(0.45, side); float frame = max(band(a - lane - 0.06, 0.06, w), 0.0) * step(mid, 2.95); z = max(z, frame); paint_ = mix(paint_, yellow, z); ink = max(ink, z); }
		// an arrow to where the lane goes
		vec2 o = vec2(right - 2.7 + (n_s ? 0.0 : 0.6), along - near - 7.4); float shaft = within(o.y, -0.2, 1.6, w) * band(o.x, 0.09, w), tip = within(o.y, -1.0, -0.2, w) * smoothstep(w, -w, abs(o.x) - (o.y + 1.0) * 0.42); if (seed > 0.35) { float arrow = max(shaft, tip); paint_ = mix(paint_, white, arrow); ink = max(ink, arrow); }
	}
	ink *= mix(1.0, 0.18, worn) * (0.86 + 0.14 * step(0.42, fract(fine * 7.0))); c = mix(c, paint_ * (0.85 + 0.25 * fine * 0.5), ink * 0.90); rough = mix(rough, 0.58, ink);
	vec3 bend = texture(bump, vec3(p * 1.4, 21.0)).xyz; float depth = 0.40 * (1.0 - ink * 0.6), metal = 0.0;
	// the gutter with its drains, and a lid in the road
	if (!(ns && ew)) {
		float gut = smoothstep(0.36 + w, 0.36 - w, kerb); c = mix(c, vec3(0.20, 0.195, 0.185) * (0.6 + 0.45 * fine) * (1.0 - 0.45 * band(mod(arc.x * arc.y > 0.0 ? atan(arc.y, arc.x) * 2.5465 : along, 1.0) - 0.5, 0.006, w)), gut); float wet = gut * smoothstep(0.95, 1.25, grain); c *= 1.0 - 0.45 * wet; rough = mix(rough, 0.22, wet * 0.8);
		vec2 d = vec2(mid - (n_s ? 11.6 : 16.6), side - 0.21); if (abs(d.x) < 0.42 && abs(d.y) < 0.19) { float bar_ = step(0.5, fract(d.x / 0.085)); c = mix(vec3(0.004), vec3(0.060, 0.057, 0.054), bar_); metal = 0.55 * bar_; rough = 0.5; depth = 0.0; }
		vec2 lid = vec2(across - (seed > 0.5 ? 1.0 : -1.0) * (0.9 + seed), mid - 2.0 - h2(road + 9.1) * 7.0) / 0.36; float r = length(lid); if (r < 1.12 && step(seed, 0.86) > 0.5) { vec2 u = vec2(lid.x, lid.y) * 0.5 + 0.5; if (r < 1.0) { c = texture(cover, u).rgb * 0.62; bend = texture(cover_bump, u).xyz; depth = 1.0; metal = 0.55; rough = 0.46; ink = 0.0; } else c *= 0.45; }
	} else { float r = length(q - vec2(0.7, -0.5)) / 0.42; if (r < 1.1) { vec2 u = (q - vec2(0.7, -0.5)) / 0.42 * 0.5 + 0.5; if (r < 1.0) { c = texture(cover, u).rgb * 0.62; bend = texture(cover_bump, u).xyz; depth = 1.0; metal = 0.55; rough = 0.46; } else c *= 0.45; } }
	ALBEDO = c; ROUGHNESS = clamp(rough, 0.1, 1.0); METALLIC = metal; SPECULAR = 0.45; NORMAL_MAP = bend; NORMAL_MAP_DEPTH = depth; if (lights_on > 0.0) EMISSION = c * lamps(at, vec3(0.0, 1.0, 0.0)) * lights_on;
}
