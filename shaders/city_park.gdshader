shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The ground of Central Snack: the grass, the sand and the woodland floor of the old country, and between them paths laid with the pavings of the city. What lies where stands in two maps (tools/city_dress/park.py).
#include "city_lamps.gdshaderinc"
#include "snow_common.gdshaderinc"
#include "city_paving.gdshaderinc"
#include "city_drops.gdshaderinc"
global uniform float lights_on;
uniform sampler2DArray wild_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;		// 0 grass, 1 rock, 2 sand, 3 trail, 4 woodland
uniform sampler2DArray wild_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soft_map : filter_linear, repeat_disable;		// to the edge of a path (more than nothing: beside it), woodland, long grass, sand
uniform sampler2D kind_map : filter_linear, repeat_disable;		// which path, flower bed, to the water (less than nothing: under it), into the park
uniform vec2 map_from;
uniform float map_step = 0.5;
uniform float water = 2.84;
varying vec3 at;
varying vec3 out_;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; out_ = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
Look old(float i, vec2 p, vec2 gx, vec2 gy, float s) { mat2 t = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * s; vec3 k = vec3(t * p, i); vec4 c = textureGrad(wild_color, k, t * gx, t * gy), q = textureGrad(wild_surface, k, t * gx, t * gy); vec2 n = q.ag * 2.0 - 1.0; return Look(c.rgb, q.r, c.a, vec2(n.x, -n.y) * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)), 0.0); }
// b comes up through a where it is higher
void grow(inout Look a, Look b, float t) { float h = smoothstep(-0.16, 0.16, t * 1.6 - 0.8 + (b.h - a.h) * 0.6 * (1.0 - abs(t * 2.0 - 1.0))); over(a, b, h); }
void fragment() {
	vec2 p = at.xz, gx = dFdx(p), gy = dFdy(p); float w = clamp(length(fwidth(p)) * 0.6, 0.004, 0.6), d = -VERTEX.z, far = smoothstep(12.0, 70.0, d);
	float c1 = cloud(p + 7.0, gx, gy, 0.031), c2 = cloud(p.yx, gx.yx, gy.yx, 0.113), c3 = cloud(p + 3.0, gx, gy, 0.47); vec2 px = vec2(textureSize(soft_map, 0)), g = (p - map_from) / map_step; vec4 s = texture(soft_map, (g + 0.5) / px), k = texture(kind_map, (g + 0.5) / px);
	float edge = (s.r - 0.5) * 5.0, wood = s.g, wild = s.b, pond = (k.b - 0.5) * 16.0, under = water - at.y, trod = 0.0, wet = 0.0;
	// grass: mown in stripes on the lawns, longer and darker where nobody goes, thin where many have walked
	float turned = smoothstep(26.0, 60.0, d); Look o = old(0.0, p, gx, gy, 0.42); if (turned > 0.0) over(o, old(0.0, p + 9.0, gx, gy, 0.115), turned); float patchy = c1 * 0.6 + c2 * 0.4; o.c *= mix(vec3(0.42, 0.66, 0.34), vec3(0.68, 0.88, 0.48), patchy); o.c *= mix(1.0 + 0.10 * (step(0.5, fract((p.x * 0.92 + p.y * 0.38) / 3.4)) - 0.5), 0.86, wild);
	Look e = old(3.0, p, gx, gy, 0.46); float bare = smoothstep(1.1, 0.0, edge) * smoothstep(0.35, 0.75, c3 * 0.55 + c2 * 0.45) * 0.8; grow(o, e, bare);
	if (wood > 0.01) { Look l = old(4.0, p, gx, gy, 0.44); l.c *= mix(vec3(0.78), vec3(1.12, 1.04, 0.92), c2); grow(o, l, clamp(wood * 1.25 + (c3 - 0.5) * 0.35, 0.0, 1.0)); }
	if (s.a > 0.01) { Look l = old(2.0, p, gx, gy, 0.38); over(o, l, smoothstep(0.35, 0.65, s.a + (c3 - 0.5) * 0.3)); }
	if (k.g > 0.01) { Look l = lay(MUD, p, false, gx, gy); l.c *= vec3(0.62, 0.50, 0.42); over(o, l, smoothstep(0.3, 0.6, k.g)); }
	// the paths. Which one is asked of the four nearest points of the map, so that one ends where the other begins
	if (edge < 0.7) {
		ivec2 i = clamp(ivec2(floor(g)), ivec2(0), ivec2(px) - 2); vec2 f = clamp(g - vec2(i), 0.0, 1.0); vec4 v = vec4(texelFetch(kind_map, i, 0).r, texelFetch(kind_map, i + ivec2(1, 0), 0).r, texelFetch(kind_map, i + ivec2(0, 1), 0).r, texelFetch(kind_map, i + ivec2(1, 1), 0).r) * 255.0, u = vec4((1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y); int kind = 9; float best = 0.0;
		for (int j = 0; j < 6; j++) { float sum = dot(u, vec4(1.0) - step(vec4(0.5), abs(v - float(j)))); if (sum > best) { best = sum; kind = j; } }
		float in_ = -edge, ragged = in_ + (c3 - 0.5) * 0.45, on = 0.0; Look a = o; trod = smoothstep(0.1, 0.8, in_) * 0.85;
		if (kind == 0) { a = lay(TAR_OLD, p, false, gx, gy); Look b = lay(TAR, p + 3.3, true, gx, gy); over(a, b, smoothstep(0.4, 0.6, c1)); a.c *= 0.92 + 0.2 * c2; Look c = lay(SETTS, p, false, gx, gy); over(a, c, smoothstep(0.32 + w, 0.32 - w, in_)); line(a, band(in_ - 0.32, 0.012, w)); on = smoothstep(-w, w, in_); wet = 0.25; }
		else if (kind == 1) { a = lay(FAN, p, false, gx, gy); a.c *= vec3(1.08, 1.00, 0.92); Look c = lay(GRANITE, p, false, gx, gy); over(a, c, max(smoothstep(0.24 + w, 0.24 - w, in_), band(in_ - 1.1, 0.07, w))); Look b = lay(HEX, p, false, gx, gy); over(a, b, within(in_, 0.24, 1.03, w)); on = smoothstep(-w, w, in_); wet = 0.25; }
		else if (kind == 2) { a = lay(GRAVEL, p, false, gx, gy); a.c *= vec3(1.16, 1.02, 0.84); Look b = old(3.0, p, gx, gy, 0.46); over(a, b, 0.35 * smoothstep(0.4, 0.7, c2)); on = smoothstep(-0.10, 0.16, ragged); wet = 0.4; }
		else if (kind == 3) { a = old(3.0, p, gx, gy, 0.5); Look b = old(4.0, p, gx, gy, 0.6); over(a, b, 0.45); a.c *= 0.92; on = smoothstep(-0.25, 0.30, ragged); wet = 0.4; trod *= 0.6; }
		else if (kind == 4) { a = lay(CRAZY, p, false, gx, gy); a.c *= vec3(1.04, 1.0, 0.92); grow(a, o, smoothstep(0.40, 0.10, a.h) * (0.55 + 0.5 * smoothstep(0.7, 0.1, in_))); on = smoothstep(-0.03, 0.05, ragged + 0.1); wet = 0.35; }
		over(o, a, on); float shade = smoothstep(0.0, 0.22, edge) * smoothstep(0.55, 0.22, edge) * step(0.0, edge); o.c *= 1.0 - 0.18 * shade;
	}
	// steep banks show their stones; at the water's edge there is mud, and under it pebbles
	float steep = 1.0 - out_.y; if (steep > 0.12) { vec2 q = vec2(abs(out_.x) > abs(out_.z) ? p.y : p.x, -at.y) , a = dFdx(q), b = dFdy(q); Look r = old(1.0, q, a, b, 0.22); grow(o, r, smoothstep(0.22, 0.36, steep + (c2 - 0.5) * 0.12)); }
	if (pond < 2.2) { Look m = lay(MUD, p, false, gx, gy); m.c *= vec3(0.85, 0.80, 0.70); grow(o, m, smoothstep(0.75, 0.05, pond + (c3 - 0.5) * 0.7) * step(-0.05, edge)); Look r = lay(GRAVEL, p, true, gx, gy); r.c *= vec3(0.62, 0.66, 0.52); grow(o, r, smoothstep(0.0, 0.25, under)); float damp = smoothstep(0.30, 0.02, -under + (c3 - 0.5) * 0.12); o.c *= mix(vec3(1.0), vec3(0.54, 0.52, 0.47), damp); o.r = mix(o.r, 0.18, damp * 0.8); }
	if (under > 0.0) { vec2 q = p * 0.9; float a = cloud(q + TIME * vec2(0.10, 0.06), gx, gy, 0.35), b = cloud(q.yx - TIME * vec2(0.07, 0.10), gx, gy, 0.44); o.c += o.c * pow(max(1.0 - abs(a - b), 0.0), 12.0) * 1.3 * smoothstep(0.0, 0.25, under); o.c *= mix(vec3(1.0), vec3(0.62, 0.86, 0.66), smoothstep(0.1, 0.6, under)); trod = 1.0; }
	if (under < 0.0 && pond > 0.15) strew(o, p, gx, gy, vec3(0.05, 0.0, 0.0) * smoothstep(0.5, 0.0, abs(edge)), mix(1.0, 0.55, trod) * mix(1.0, 1.25, wood), smoothstep(0.25, 0.75, c1 * 0.4 + c2 * 0.6));
	float low = 1.0 - smoothstep(0.10, 0.55, o.h); o.c *= 0.88 + 0.24 * c1; float pool = wet * smoothstep(0.62, 0.74, c1 * 0.6 + c2 * 0.4 + 0.10 * low - 0.04) * step(edge, -0.1); o.c *= 1.0 - 0.45 * pool; o.r = mix(o.r, 0.07, pool); o.n *= 1.0 - pool * 0.75;
	if (snow > 0.01) { float t = snow_town(at, out_.y, far) * (1.0 - trod * 0.9) * smoothstep(0.0, 0.5, 0.75 + low - pool); o.c = mix(o.c, snow_tone(at), t); o.r = mix(o.r, 0.75, t); o.n *= 1.0 - t * 0.8; }
	vec3 T = normalize(vec3(out_.y, -out_.x, 0.0)), B = cross(T, out_); vec2 n = o.n * mix(1.0, 0.5, far); vec3 bent = normalize(out_ + T * n.x + -B * n.y);
	ALBEDO = o.c; ROUGHNESS = clamp(o.r, 0.06, 1.0); SPECULAR = 0.38; NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz); AO = mix(1.0, 0.65 + 0.35 * smoothstep(0.0, 0.4, o.h), 1.0 - far); AO_LIGHT_AFFECT = 0.4;
	if (lights_on > 0.0) EMISSION = o.c * lamps(vec3(at.x, middle.y, at.z), vec3(0.0, 1.0, 0.0)) * lights_on * (1.0 - smoothstep(0.0, 0.5, under));
}
