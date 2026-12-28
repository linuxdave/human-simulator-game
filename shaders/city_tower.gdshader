shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The towers. The corner points say of which make a wall is and how large its bays and floors are. How deep the windows lie, the floors behind them and the city that is mirrored in the glass are worked out here, so that a tower is a handful of faces.
#include "city_rooms.gdshaderinc"
#include "city_lamps.gdshaderinc"
uniform sampler2DArray skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 stuff[32];		// one over the average colour of the picture; how rough
uniform vec4 feel[32];		// metal, how deep the relief is, one over the metres it covers
uniform sampler2D skyline : filter_nearest, repeat_disable, hint_default_black;		// what stands where, as the glass mirrors it: how high (a metre a step) and whether of glass (0), stone (0.6) or brick (1)
uniform vec4 sky_box = vec4(-820.0, -752.0, 580.0, 498.0);
// The makes: 0 all glass, 1 stone piers from the ground to the top, 2 a grid of deep windows, 3 windows in a wall, 4 bands of glass, 5 balconies.
// Of one bay: how much wall there is beside the window, how much below it, how much above it, and how deep it lies.
const vec4 HOLE[6] = { vec4(0.035, 0.95, 0.04, 0.10), vec4(0.52, 0.0, 0.0, 0.42), vec4(0.34, 0.66, 0.40, 0.58), vec4(0.62, 0.92, 0.60, 0.20), vec4(0.0, 1.10, 0.36, 0.24), vec4(0.20, 0.12, 0.34, 1.20) };
const vec3 GLASS[6] = { vec3(0.34, 0.50, 0.60), vec3(0.30, 0.47, 0.44), vec3(0.58, 0.47, 0.32), vec3(0.52, 0.57, 0.62), vec3(0.20, 0.31, 0.50), vec3(0.44, 0.44, 0.42) };
varying flat vec4 cell_; varying flat vec4 make_; varying vec3 at; varying vec3 out_; varying vec2 q;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; out_ = normalize(mat3(MODEL_MATRIX) * NORMAL); q = UV; cell_ = CUSTOM0; make_ = vec4(UV2, 0.0, 0.0); COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)); BINORMAL = cross(NORMAL, TANGENT);
}

float cover(float d, float half_, float w) { return clamp(half_ * 2.0 / w, 0.0, 1.0) * smoothstep(half_ + w * 0.5, max(half_ - w * 0.5, 0.0), abs(d)); }		// a line, never thinner than what can be drawn, but paler

// An office: lamps in the ceiling, desks, a wall at the back, blinds. x along the front and y up from its floor, d: how far one gets along and up for every metre one goes in
vec3 office(float x, float y, vec2 d, float high, float bay, vec2 id, float seed) {
	float top = high - 0.5, deep = 5.0 + 6.0 * h1(id.y * 3.1 + seed), part = floor(id.x / 4.0), k = h1(id.y * 7.3 + part * 3.7 + seed * 11.0), on = step(0.50, k) * lights_on;
	float tu = d.y > 0.0 ? (top - y) / d.y : y / max(-d.y, 1e-4), ts = (d.x > 0.0 ? (part + 1.0) * 4.0 * bay - x : x - part * 4.0 * bay) / max(abs(d.x), 1e-4); tu = max(tu, 0.0); float t = min(deep, min(tu, ts)); vec3 h = vec3(x + d.x * t, y + d.y * t, t), c; float lamp = 0.0;
	if (t == tu && d.y > 0.0) { c = vec3(0.62); vec2 g = abs(fract(vec2(h.x / 1.6, h.z / 2.3)) - 0.5); lamp = step(g.x, 0.36) * step(g.y, 0.085); c *= g.x > 0.485 || g.y > 0.488 ? 0.6 : 1.0; }
	else if (t == tu) c = mix(vec3(0.10, 0.12, 0.15), vec3(0.22, 0.17, 0.13), step(0.6, h1(id.y + seed)));
	else if (t == ts) c = vec3(0.52, 0.50, 0.47) * (h.y < 0.12 ? 0.4 : 1.0);
	else { c = mix(vec3(0.58, 0.56, 0.52), paint(h1(id.y * 1.9 + part + seed)), 0.45); float m = fract(h.x / 2.7), i = floor(h.x / 2.7); if (h1(i + id.y * 5.0) > 0.45 && m > 0.3 && m < 0.72 && h.y > 1.2 && h.y < 2.1) c = paint(h1(i * 3.0 + id.y)) * 1.1; if (h.y < 0.12) c *= 0.4; }
	if (id.y < 0.5 && t < tu) { vec2 g = vec2((t == ts ? h.z : h.x) / 0.62, h.y / 0.52), e = fract(g), n = floor(g); float r = h1(n.x * 3.0 + n.y * 19.0 + part), u = h1(r * 31.0); if (n.y < 4.0) c = e.y < 0.07 || e.x < 0.03 ? vec3(0.25, 0.20, 0.14) : r > 0.28 && e.x > 0.10 && e.x < 0.34 + 0.6 * u && e.y < 0.34 + 0.58 * h1(r * 17.0) ? (r > 0.78 ? paint(u) : vec3(0.42, 0.29, 0.16) * (0.6 + 0.7 * u)) : vec3(0.10, 0.095, 0.09); }		// on the ground floor: the store, with shelves
	if (d.y < 0.0) { float td = (y - 0.74) / -d.y; if (td > 0.5 && td < t) { vec2 g = vec2(x + d.x * td, td) / vec2(2.3, 2.7), e = fract(g); if (h1(floor(g.x) * 3.0 + floor(g.y) * 17.0 + id.y * 5.0) > 0.28 && e.x > 0.10 && e.x < 0.78 && e.y > 0.30 && e.y < 0.62) { c = h1(id.y + seed * 3.0) > 0.5 ? vec3(0.55, 0.53, 0.50) : vec3(0.36, 0.23, 0.13); if (abs(e.x - 0.44) < 0.09 && abs(e.y - 0.52) < 0.045) c = vec3(0.05) + on * vec3(0.35, 0.55, 0.85); t = td; h.z = td; } } }
	vec3 warm = mix(vec3(1.0, 0.72, 0.42), vec3(0.86, 0.92, 1.0), step(0.72, h1(id.y * 1.3 + seed * 5.0))); warm *= id.y < 0.5 ? 0.62 : 1.0; vec3 lit = c * (daylight * 0.34 * exp(-h.z * 0.30) + on * warm * 0.32 * (0.6 + 0.4 * h.y / top)) + lamp * (on * warm * 1.3 + daylight * 0.10);
	float down = step(0.62, h1(id.x * 5.0 + id.y * 11.0 + seed)) * h1(id.x * 3.0 + id.y * 7.0 + seed) * 1.9; if (y > top - down) lit = vec3(0.72, 0.70, 0.65) * (0.86 + 0.14 * sin(y * 70.0)) * (daylight * 0.30 + on * warm * 0.20);
	return lit;
}

// What stands opposite: the mirrored ray feels its way over the map of the roofs, in longer and longer steps. a: 1 where it meets something, 0 where it is the sky
vec4 mirrored(vec3 from, vec3 r) {
	float level = length(r.xz); if (level < 0.06) return vec4(0.0);
	vec2 d = r.xz / level; float up = r.y / level, t = 5.5, last = 3.0;
	for (int i = 0; i < 19; i++) {
		float y = from.y + up * t; vec2 uv = (from.xz + d * t - sky_box.xy) / sky_box.zw; if (y > 225.0 || y < middle.y || uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) break;
		vec2 b = textureLod(skyline, uv, 0.0).rg;
		if (b.r > 0.0 && y < b.r * 255.0 + middle.y) {
			for (int n = 0; n < 4; n++) { float m = (last + t) * 0.5; vec2 e = textureLod(skyline, (from.xz + d * m - sky_box.xy) / sky_box.zw, 0.0).rg; if (e.r > 0.0 && from.y + up * m < e.r * 255.0 + middle.y) { t = m; b = e; } else last = m; }
			vec2 at_ = from.xz + d * t; y = from.y + up * t - middle.y; bool x_face = textureLod(skyline, (at_ - vec2(sign(d.x) * 2.4, 0.0) - sky_box.xy) / sky_box.zw, 0.0).r * 255.0 < y; float along = x_face ? at_.y : at_.x; vec2 cell = floor(at_ / 14.0);
			vec3 stone = b.g < 0.25 ? vec3(0.13, 0.19, 0.24) : mix(vec3(0.42, 0.38, 0.31), vec3(0.26, 0.12, 0.08), smoothstep(0.55, 0.95, b.g)); stone *= x_face ? 0.72 : 1.0;
			vec2 g = vec2(along / 2.6, y / 3.7), f = fract(g); float win = step(0.26, f.x) * step(f.x, 0.80) * step(0.24, f.y) * step(f.y, 0.80), on = step(0.55, h1(floor(g.x) * 3.0 + floor(g.y) * 13.0 + cell.x)); return vec4(mix(stone, vec3(0.05, 0.065, 0.08), win) * daylight * 0.85 + win * on * lights_on * vec3(1.0, 0.62, 0.30) * mix(0.10, 0.8, smoothstep(14.0, 60.0, t)), 1.0);
		}
		last = t; t += max(2.6, t * 0.17);
	}
	return vec4(0.0);
}

void fragment() {
	vec3 n = normalize(out_), side = normalize(cross(vec3(0.0, 1.0, 0.0), n)), ray = normalize(at - CAMERA_POSITION_WORLD); int code = int(make_.x + 0.5), k = code & 7, lay = (code >> 3) & 31, tint = (code >> 8) & 7; float seed = make_.y;
	vec2 size = cell_.xy, id = floor(q / size), f = q - id * size; float w = clamp(length(fwidth(q)) * 0.75, 0.002, 6.0); vec4 o = HOLE[k]; vec2 lo = o.xy, hi = size - vec2(o.x, o.z); float deep = o.w;
	// the wall
	vec2 uv = q * feel[lay].z; vec3 c = min(texture(skin, vec3(uv, float(lay))).rgb * stuff[lay].rgb, vec3(2.4)) * COLOR.rgb; float blot = texture(skin, vec3(q * vec2(0.09, 0.06) + seed, 6.0)).g * 3.26, run = texture(skin, vec3(q.x * 0.31 + seed, q.y * 0.019, 6.0)).g * 3.26; c *= mix(1.0, clamp(blot, 0.6, 1.35), 0.26) * mix(1.0, clamp(run, 0.55, 1.2), 0.30);
	float rough = stuff[lay].a, metal = feel[lay].x, spec = 0.42, relief = feel[lay].y; vec3 wallc = c, normal = n, glow = vec3(0.0); float ao = 1.0;
	if (k == 0) { float post = cover(min(f.x, size.x - f.x), 0.035, w); vec3 sp = GLASS[tint] * 0.10; c = mix(sp, vec3(0.30, 0.31, 0.32), post); rough = mix(0.10, 0.42, post); metal = 0.55; relief = 0.0; }
	else if (k == 3) { float sill = cover(f.y - lo.y + 0.09, 0.085, w) * smoothstep(-0.10 - w, -0.10 + w, min(f.x - lo.x, hi.x - f.x)), cap = cover(f.y - hi.y - 0.13, 0.13, w) * smoothstep(-0.13 - w, -0.13 + w, min(f.x - lo.x, hi.x - f.x)); c = mix(c, vec3(0.50, 0.47, 0.41) * (0.8 + 0.2 * blot), max(sill, cap)); ao = 1.0 - 0.35 * smoothstep(0.30, 0.0, lo.y - 0.18 - f.y) * step(f.y, lo.y - 0.17) * step(lo.x, f.x) * step(f.x, hi.x); }
	else if (k == 4) { c = mix(c, c * 0.55, cover(f.y - 0.55, 0.012, w)); c = mix(c, c * 0.55, cover(min(f.x, size.x - f.x), 0.010, w)); }
	else if (k == 2 || k == 5) c = mix(c, c * 0.55, cover(f.y - 0.05, 0.014, w));
	// the hole in it
	float hole = (k == 4 ? 1.0 : smoothstep(-w * 0.5, w * 0.5, min(f.x - lo.x, hi.x - f.x))) * (k == 1 ? 1.0 : smoothstep(-w * 0.5, w * 0.5, min(f.y - lo.y, hi.y - f.y)));
	if (hole > 0.001) {
		vec2 d = vec2(dot(ray, side), ray.y) / max(-dot(ray, n), 0.05), p = clamp(f, lo + 0.001, hi - 0.001); if (k == 4) p.x = f.x; if (k == 1) p.y = f.y;
		float tx = k == 4 ? 1e4 : (d.x > 0.0 ? hi.x - p.x : p.x - lo.x) / max(abs(d.x), 1e-4), ty = k == 1 ? 1e4 : (d.y > 0.0 ? hi.y - p.y : p.y - lo.y) / max(abs(d.y), 1e-4), t = min(deep, min(tx, ty)); vec2 g = p + d * t, cell = id; if (k == 4) { float m = floor(g.x / size.x); cell.x += m; g.x -= m * size.x; } if (k == 1) { float m = floor(g.y / size.y); cell.y += m; g.y -= m * size.y; }
		vec3 hc, hn = n, hg = vec3(0.0); float hr = 0.5, hm = 0.0, hs = 0.42, ha = 1.0;
		if (t < deep) { hc = wallc * (k == 5 ? 1.0 : 0.9); hn = tx < ty ? side * (d.x > 0.0 ? -1.0 : 1.0) : vec3(0.0, d.y > 0.0 ? -1.0 : 1.0, 0.0); ha = mix(0.75, 0.42, t / deep); hr = rough; if (k == 0) { hc = vec3(0.25); hm = 0.5; } if (k == 5 && tx < ty) hc = mix(wallc, paint(h1(seed * 31.0)), 0.55); }
		else {
			float shade = 1.0 - 0.45 * smoothstep(deep * 0.9 + 0.12, 0.0, (k == 1 ? 9.0 : hi.y - g.y)); bool panel = k == 1 && (g.y < 0.96 || g.y > size.y - 0.22); float mid = (lo.x + hi.x) * 0.5, wide = hi.x - lo.x, fw = k == 3 ? 0.050 : k == 0 ? 0.0 : 0.045, bars = 0.0; float y0 = k == 1 ? 0.96 : lo.y, y1 = k == 1 ? size.y - 0.22 : hi.y;
			if (k == 4) { bars = cover(min(g.x, size.x - g.x), 0.032, w); bars = max(bars, max(cover(g.y - y0, 0.05, w), cover(g.y - y1, 0.05, w))); }
			else if (k == 0) bars = cover(g.y - 2.95, 0.022, w);
			else { bars = max(max(cover(g.x - lo.x, fw, w), cover(g.x - hi.x, fw, w)), max(cover(g.y - y0, fw, w), cover(g.y - y1, fw, w))); if (k == 2) bars = max(bars, max(cover(g.x - lo.x - wide / 3.0, 0.028, w), cover(g.x - hi.x + wide / 3.0, 0.028, w))); else bars = max(bars, cover(g.x - mid, k == 3 ? 0.020 : 0.035, w)); if (k == 3) bars = max(bars, cover(g.y - mix(y0, y1, 0.52), 0.035, w)); if (k == 1) bars = max(bars, cover(g.y - y1 + 0.62, 0.025, w)); }
			vec3 bar_ = k == 3 ? vec3(0.62, 0.60, 0.55) : k == 1 ? vec3(0.10, 0.075, 0.045) : vec3(0.07, 0.072, 0.075);
			if (panel) { float z = abs(fract((g.x - mid) * 1.9 + abs(fract(g.y * 1.35) - 0.5) * 2.0) - 0.5) * 2.0; hc = mix(vec3(0.13, 0.17, 0.145), vec3(0.34, 0.25, 0.12), smoothstep(0.62 - w * 4.0, 0.62 + w * 4.0, z) * (1.0 - smoothstep(0.05, 0.3, w))) * shade; hr = 0.45; hm = 0.45; ha = 0.8; }
			else {
				vec3 wob = (side * (h1(cell.x * 3.0 + cell.y * 17.0 + seed) - 0.5) + vec3(0.0, h1(cell.x * 7.0 + cell.y * 5.0 + seed) - 0.5, 0.0)) * (k == 0 || k == 4 ? 0.022 : 0.012); hn = normalize(n + wob); vec3 r = reflect(ray, hn); float facing = clamp(-dot(ray, hn), 0.0, 1.0), f0 = k == 0 ? 0.42 : k == 4 ? 0.30 : 0.10, fres = f0 + (1.0 - f0) * pow(1.0 - facing, 5.0);
				vec3 inside; if (w > 0.9) inside = vec3(0.045, 0.05, 0.055) * daylight + step(0.55, h1(cell.x + cell.y * 9.0 + seed)) * vec3(1.0, 0.68, 0.38) * 0.42 * lights_on;
				else if (k == 0 || k == 2 || k == 4) inside = office(cell.x * size.x + g.x, g.y, d, size.y, size.x, cell, seed);
				else inside = room(n, ray, vec2(g.x - mid, g.y - (y0 + y1) * 0.5), vec4(h1(cell.x * 1.7 + cell.y * 3.3 + seed), h1(cell.x * 5.1 + cell.y * 1.9 + seed * 3.0), min(wide, 5.0) / 5.0, (y1 - y0) / 5.0), seed).rgb;
				vec4 m = mirrored(at, r); vec3 tone = mix(vec3(1.0), GLASS[tint] * 1.9, k == 0 || k == 4 ? 0.85 : 0.25); hg = inside * (1.0 - fres) * tone * shade + m.rgb * m.a * fres * tone; hc = GLASS[tint] * 1.7 * f0 * (1.0 - m.a); hm = 1.0 - m.a; hs = 0.0; hr = 0.05;
			}
			hc = mix(hc, bar_, bars); hg *= 1.0 - bars; hm = mix(hm, 0.3, bars); hr = mix(hr, 0.5, bars); hs = mix(hs, 0.4, bars); if (bars > 0.5) hn = n;
		}
		if (k == 5) { float rail = cover(f.y - 1.10, 0.030, w), pane = step(f.y, 1.10) * (1.0 - rail); hc = mix(hc, vec3(0.30, 0.38, 0.38), pane * 0.22); hc = mix(hc, vec3(0.10), rail); hg *= 1.0 - max(rail, pane * 0.25); hr = mix(hr, 0.35, max(rail, pane * 0.5)); }
		c = mix(c, hc, hole); normal = normalize(mix(normal, hn, step(0.5, hole))); glow = hg * hole; rough = mix(rough, hr, hole); metal = mix(metal, hm, hole); spec = mix(spec, hs, hole); ao = mix(ao, ha, hole); relief *= 1.0 - step(0.02, hole);
	}
	ALBEDO = c * (0.55 + 0.45 * ao); ROUGHNESS = clamp(rough, 0.05, 1.0); METALLIC = metal; SPECULAR = spec; NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz); NORMAL_MAP = texture(bump, vec3(uv, float(lay))).xyz; NORMAL_MAP_DEPTH = relief; AO = ao; AO_LIGHT_AFFECT = 0.25;
	EMISSION = glow; if (lights_on > 0.0 && at.y < middle.y + 26.0) EMISSION += c * (1.0 - metal) * lamps(at, normal) * lights_on * ao;
}
