shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// The ground of The Unplace: lilac and teal moss, a pasture of carpet, banks of peach sugar stone, a theatre's red carpet, and round the bed a patchwork quilt of 3.2 metre patches.
// One flat sheet is laid out again and again, and every copy takes its height from the picture of heights.
#include "res://shaders/un_ground_common.gdshaderinc"
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - middle.xz; VERTEX.y = land_at(at); NORMAL = vec3(0, 1, 0); }
// col: colour and how dull, nor: its slope, best: the highest so far
void layer(vec2 uv, vec2 dx, vec2 dy, float page, vec3 tint, float w, inout vec4 col, inout vec2 nor, inout float best, inout float sum) {
	if (w < 0.02) return;
	vec3 k = vec3(uv, page); vec4 c = textureGrad(book_color, k, dx, dy), s = textureGrad(book_surface, k, dx, dy); float h = w + c.a * 0.5 * min(w * 4.0, 1.0), b = max(h - best + 0.18, 0.0); if (h > best) { float drop = max(1.0 - (h - best) / 0.18, 0.0); col *= drop; nor *= drop; sum *= drop; best = h; b = 0.18; }
	col += vec4(c.rgb * 2.0 * tint * (0.55 + 0.45 * s.b), s.r) * b; nor += (s.ag * 2.0 - 1.0) * b; sum += b;
}
// The carpet of every picture palace there ever was: fans over fans. -> how far out on its fan, and a number for the fan
vec2 fans(vec2 p) { float first = ceil((p.y - 1.0) * 2.0); for (int i = 0; i < 5; i++) { float row = first + float(i), odd = mod(row, 2.0); vec2 c = vec2(2.0 * round((p.x - odd) * 0.5) + odd, row * 0.5); float l = distance(p, c); if (l < 1.0) return vec2(l, un_hash(c * 2.0 + 60.0)); } return vec2(1.0, 0.5); }
vec3 palace(vec2 p) {
	vec2 q = p / 1.7, f = fans(q); float px = clamp(length(fwidth(p)) / 1.7, 0.002, 0.5), l = f.x * 5.0 + 0.10, ring = abs(fract(l) - 0.5) * 2.0, thin = smoothstep(0.86 - px * 6.0, 0.93 + px * 6.0, ring), seen = 1.0 - smoothstep(0.05, 0.22, px);
	vec3 k = mix(vec3(0.150, 0.010, 0.020), vec3(0.052, 0.006, 0.022), step(0.5, fract(floor(l) * 0.5)) * seen + 0.5 * (1.0 - seen)); k = mix(k, vec3(0.030, 0.070, 0.080), smoothstep(1.30, 1.20, l) * seen * 0.85); k = mix(k, vec3(0.300, 0.150, 0.045), max(thin, smoothstep(0.955 - px, 0.975, f.x)) * seen * 0.80); return k * mix(0.85, 1.12, f.y);
}
void fragment() {
	vec2 p = at; float d = length(VERTEX), e = mix(0.5, 2.0, smoothstep(30.0, 160.0, d)); vec3 n = normalize(vec3(land_at(p - vec2(e, 0)) - land_at(p + vec2(e, 0)), 2.0 * e, land_at(p - vec2(0, e)) - land_at(p + vec2(0, e)))); vec4 a = texture(cover_a, land_uv(p)), b = texture(cover_b, land_uv(p)); float hue = b.b, y = land_at(p); vec2 dx = dFdx(p), dy = dFdy(p); float soft = mix(1.0, 3.0, smoothstep(60.0, 200.0, d)); dx *= soft; dy *= soft;
	float creep = smoothstep(0.52, 0.66, un_noise(p * 0.11 + 4.0) * 0.65 + un_noise(p * 0.55) * 0.35) * a.a; a.a -= creep; vec4 col = vec4(0); vec2 nor = vec2(0); float best = 0.0, sum = 0.0, outside = smoothstep(sky - 1.5, sky - 1.0, length(p)), base = clamp(1.0 - a.r - a.g - a.b - a.a - outside, 0.0, 1.0), mossy = smoothstep(0.35, 0.65, un_noise(p * 0.21) * 0.7 + un_noise(p * 0.8) * 0.3); mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec3 mo = mix(vec3(0.085, 0.330, 0.290), vec3(0.370, 0.205, 0.470), smoothstep(0.32, 0.68, hue)); mo = mix(mo, vec3(0.50, 0.36, 0.26), 0.35 * smoothstep(0.55, 0.9, un_noise(p * 0.047 + 9.0)));
	layer(p * 0.46, dx * 0.46, dy * 0.46, 14.0, mo, base * (1.0 - mossy), col, nor, best, sum); layer(turn * p * 0.38, turn * dx * 0.38, turn * dy * 0.38, 15.0, mo * vec3(1.12, 1.05, 0.95), base * mossy, col, nor, best, sum);
	layer(turn * p * 0.22, turn * dx * 0.22, turn * dy * 0.22, 5.0, pasture(p, hue), a.g, col, nor, best, sum);
	float band = 0.5 + 0.5 * sin(y * 2.6 + un_noise(p * 0.11) * 5.0); layer(p * 0.17, dx * 0.17, dy * 0.17, 16.0, mix(vec3(0.62, 0.33, 0.235), vec3(0.70, 0.47, 0.36), band), a.b * (0.9 + 0.2 * un_noise(p * 0.5)), col, nor, best, sum); layer(turn * p * 0.33, turn * dx * 0.33, turn * dy * 0.33, 20.0, vec3(0.64, 0.42, 0.34), a.b * (0.65 + 0.5 * un_noise(p * 0.37 + 3.0)), col, nor, best, sum);
	layer(p * 0.30, dx * 0.30, dy * 0.30, 1.0, palace(p) * mix(0.72, 1.20, un_noise(p * 0.33)), a.a, col, nor, best, sum); layer(p * 0.24, dx * 0.24, dy * 0.24, 22.0, vec3(0.115, 0.085, 0.062), outside, col, nor, best, sum);
	float seam = 0.0;
	if (a.r > 0.02) {	// every patch of the quilt is another piece of cloth
		vec2 q = p / 3.2 + 0.5, id = floor(q), f = fract(q) - 0.5; float r = un_hash(id + 3.7), r2 = un_hash(id + 19.1); float pg = r < 0.20 ? 9.0 : r < 0.36 ? 2.0 : r < 0.50 ? 8.0 : r < 0.63 ? 4.0 : r < 0.74 ? 6.0 : r < 0.86 ? 11.0 : 7.0;
		vec3 t = r2 < 0.18 ? vec3(0.70, 0.36, 0.36) : r2 < 0.34 ? vec3(0.76, 0.66, 0.46) : r2 < 0.50 ? vec3(0.34, 0.58, 0.54) : r2 < 0.66 ? vec3(0.50, 0.40, 0.66) : r2 < 0.82 ? vec3(0.78, 0.74, 0.66) : vec3(0.36, 0.50, 0.68); mat2 w = r2 > 0.5 ? mat2(vec2(0.0, 1.0), vec2(-1.0, 0.0)) : mat2(1.0); float size = pg == 9.0 ? 0.62 : pg == 2.0 ? 0.40 : 0.85;
		vec2 m = abs(f) * 3.2; float gap = 1.6 - max(m.x, m.y), along = m.x > m.y ? p.y : p.x, px = max(length(fwidth(p)), 0.004); seam = smoothstep(0.10 + px, 0.0, gap) * a.r; layer(w * p * size, w * dx * size, w * dy * size, pg, t, a.r, col, nor, best, sum);
		float stitch = smoothstep(0.018 + px, 0.018, abs(gap - 0.16)) * smoothstep(0.30, 0.24, abs(fract(along * 2.6) - 0.5)) * a.r * (1.0 - smoothstep(14.0, 40.0, d)); col.rgb = mix(col.rgb, vec3(0.80, 0.74, 0.60) * sum, stitch * 0.85);
	}
	col /= max(sum, 0.0001); nor /= max(sum, 0.0001); float ao = b.r * (1.0 - 0.60 * seam), wet = b.g; col.rgb *= mix(0.80, 1.16, un_noise(p * 0.06) * 0.6 + un_noise(p * 0.27) * 0.4) * (0.45 + 0.55 * ao) * (1.0 - 0.45 * wet * (1.0 - a.r)); col.a = mix(col.a, 0.20, wet * 0.8);
	vec3 t = normalize(vec3(n.y, -n.x, 0.0)), bt = cross(t, n); NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + (t * nor.x - bt * nor.y) * mix(1.15, 0.5, smoothstep(40.0, 160.0, d))), 0.0)).xyz); float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = min(col.rgb * (1.0 + 0.55 * edge * (1.0 - a.b)), vec3(1.0)); ROUGHNESS = clamp(col.a, 0.12, 1.0); SPECULAR = 0.32; AO = ao; AO_LIGHT_AFFECT = 0.35;
}
