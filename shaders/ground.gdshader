shader_type spatial;
render_mode cull_back;
// The ground: nested square grids that follow the camera and take their height from one picture. Five photographed materials,
// chosen by the control picture and by how steep it is, and blended by their own height so that stones poke through the grass.
#include "ground_common.gdshaderinc"
#include "snow_common.gdshaderinc"
uniform sampler2DArray ground_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray ground_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray dump_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;		// the landfill has gravel, churned mud and trodden rubbish where the others have sand, trail and woodland
uniform sampler2DArray dump_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 grass_tint : source_color = vec3(0.52, 0.66, 0.36);
uniform vec2 eye;
uniform float still = 0.0;		// 1: a fixed sheet over one island, for when it is far away
uniform vec4 away;				// 1 for each island that such a sheet is drawing just now
instance uniform float cell = 0.5;
instance uniform float half_cells = 48.0;
varying vec3 at;
void vertex() {
	float snap = cell * 2.0;
	vec2 middle = floor(eye / snap) * snap, g = VERTEX.xz;
	float far = max(abs(g.x), abs(g.y)) / half_cells, melt = smoothstep(0.70, 0.92, far);
	g -= fract(g * 0.5) * 2.0 * melt;
	vec2 p = middle + g * cell;
	if (still > 0.5) p = VERTEX.xz;
	at = vec3(p.x, ground_at(p), p.y); if (still < 0.5 && (inside(p, field_c) ? away.z : inside(p, field_b) ? away.y : inside(p, field_d) ? away.w : inside(p, field) ? away.x : 0.0) > 0.5) at.y = -60.0;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz; NORMAL = vec3(0, 1, 0); TANGENT = vec3(1, 0, 0); BINORMAL = vec3(0, 0, 1);
}
void layer(vec2 uv, vec2 dx, vec2 dy, float k, float w, inout vec3 col, inout vec2 nor, inout float rough, inout float best, inout float sum) {
	if (w < 0.02) return;
	vec4 c = textureGrad(ground_color, vec3(uv, k), dx, dy), s = textureGrad(ground_surface, vec3(uv, k), dx, dy);
	float h = w + c.a * 0.55 * min(w * 4.0, 1.0), b = max(h - best + 0.22, 0.0);
	if (h > best) { float drop = max(1.0 - (h - best) / 0.22, 0.0); col *= drop; nor *= drop; rough *= drop; sum *= drop; best = h; b = 0.22; }
	col += c.rgb * b; nor += (s.ag * 2.0 - 1.0) * b; rough += s.r * b; sum += b;
}
void tip(vec2 uv, vec2 dx, vec2 dy, float k, float w, inout vec3 col, inout vec2 nor, inout float rough, inout float best, inout float sum) {
	if (w < 0.02) return;
	vec4 c = textureGrad(dump_color, vec3(uv, k), dx, dy), s = textureGrad(dump_surface, vec3(uv, k), dx, dy);
	float h = w + c.a * 0.7 * min(w * 4.0, 1.0), b = max(h - best + 0.16, 0.0);
	if (h > best) { float drop = max(1.0 - (h - best) / 0.16, 0.0); col *= drop; nor *= drop; rough *= drop; sum *= drop; best = h; b = 0.16; }
	col += c.rgb * b; nor += (s.ag * 2.0 - 1.0) * b; rough += s.r * b; sum += b;
}
void fragment() {
	vec2 p = at.xz; float d = length(VERTEX), e = mix(0.6, 3.0, smoothstep(20.0, 160.0, d));
	vec3 n = normalize(vec3(ground_at(p - vec2(e, 0)) - ground_at(p + vec2(e, 0)), 2.0 * e, ground_at(p - vec2(0, e)) - ground_at(p + vec2(0, e))));
	vec4 c = cover_at(p); float under = smoothstep(2.2, 2.9, c.g + c.b + c.a); c = mix(c, vec4(0.0, 1.0, 0.0, 0.0), under);		// sand, trail and woodland all at once: the floor of a cave
	float steep = 1.0 - n.y, wob = vnoise(p * 0.35) - 0.5;
	float rock = smoothstep(0.20, 0.34, steep + wob * 0.10 - (c.r < 0.5 && west(p) ? 0.30 * smoothstep(0.02, 0.2, c.g + c.b + c.a) : 0.0)), sand = c.g * (1.0 - rock), trail = c.b * (1.0 - rock), litter = c.a * (1.0 - rock) * smoothstep(0.35, 0.6, c.a + wob * 0.5), grass = max(1.0 - rock - sand - trail - litter, 0.0);
	float big = smoothstep(26.0, 60.0, d); vec3 col = vec3(0); vec2 nor = vec2(0); float rough = 0.0, best = 0.0, sum = 0.0;
	vec2 uv = p * mix(0.42, 0.115, step(0.5, big)); uv = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv; vec2 dx = dFdx(p) * 0.42, dy = dFdy(p) * 0.42; float soft = mix(1.0, 9.0, smoothstep(70.0, 190.0, d)); dx *= mix(1.0, 0.27, step(0.5, big)) * soft; dy *= mix(1.0, 0.27, step(0.5, big)) * soft;		// far away a photograph laid out again and again would show, so only its colour is left there
	bool dump = c.r < 0.5 && inside(p, field_d);
	if (dump) {	// two lots of rubbish, one turned against the other, so that nobody finds the same pizza box every four metres
		vec2 ax = dFdx(p), ay = dFdy(p); float hazy = mix(1.0, 3.0, smoothstep(90.0, 260.0, d)); ax *= hazy; ay *= hazy; float other = smoothstep(0.46, 0.54, vnoise(p * 0.19) * 0.7 + vnoise(p * 0.9) * 0.3); mat2 turn = mat2(vec2(0.62, 0.785), vec2(-0.785, 0.62));
		tip(p * 0.40, ax * 0.40, ay * 0.40, 0.0, grass * 0.8, col, nor, rough, best, sum); float turned = smoothstep(0.44, 0.56, vnoise(p * 0.27 + 5.0) * 0.65 + vnoise(p * 1.1) * 0.35);		// the gravel too: rows of the same stones are the first thing one sees from a helicopter
		if (turned < 0.99) tip(p * 0.36 + 3.1, ax * 0.36, ay * 0.36, 2.0, sand * (1.0 - turned), col, nor, rough, best, sum);
		if (turned > 0.01) { vec2 q = turn * p * 0.31 + 1.7, m = vec2(0); tip(q, turn * ax * 0.31, turn * ay * 0.31, 2.0, sand * turned, col, m, rough, best, sum); nor += m * turn; } tip(p * 0.30 + 7.7, ax * 0.30, ay * 0.30, 3.0, trail + grass * 0.35, col, nor, rough, best, sum);
		if (other < 0.99) tip(p * 0.25, ax * 0.25, ay * 0.25, 4.0, litter * (1.0 - other), col, nor, rough, best, sum);
		if (other > 0.01) { vec2 q = turn * p * 0.27 + 0.37, m = vec2(0); tip(q, turn * ax * 0.27, turn * ay * 0.27, 4.0, litter * other, col, m, rough, best, sum); nor += m * turn; }
		grass *= 0.5;
	} else {
	layer(uv, dx, dy, 0.0, grass, col, nor, rough, best, sum); layer(uv * 0.9 + 3.1, dx, dy, 2.0, sand, col, nor, rough, best, sum); layer(uv * 1.1 + 7.7, dx, dy, 3.0, trail, col, nor, rough, best, sum); layer(uv * 1.05 + 5.3, dx, dy, 4.0, litter, col, nor, rough, best, sum);
	}
	vec3 side = vec3(0);
	if (rock > 0.02) {	// steep ground is dressed from the side, so that nothing is stretched
		vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.z + 0.0001; vec2 a = vec2(p.y, -at.y) * 0.16, b = vec2(p.x, -at.y) * 0.16; vec2 u = w.x > w.z ? a : b; layer(u, dFdx(u) * soft, dFdy(u) * soft, 1.0, rock, col, nor, rough, best, sum);
	}
	col /= max(sum, 0.0001); nor /= max(sum, 0.0001); rough /= max(sum, 0.0001);
	if (dump) { float damp = smoothstep(0.50, 0.74, vnoise(p * 0.085 + 11.0) * 0.62 + vnoise(p * 0.47) * 0.38) * (sand + trail); col *= 1.0 - 0.34 * damp; rough = mix(rough, 0.42, damp * (0.25 + 0.75 * trail)); }
	float patchy = vnoise(p * 0.045) * 0.6 + vnoise(p * 0.21) * 0.4; col *= mix(vec3(0.80, 0.82, 0.84), vec3(1.14, 1.10, 1.02), patchy);
	float lawn = clamp(grass * 1.4, 0.0, 1.0); col = mix(col, col * grass_tint * mix(0.95, 1.35, smoothstep(45.0, 110.0, d)), lawn * c.r + lawn * (1.0 - c.r) * 0.6); col = mix(col, col * vec3(1.42, 1.10, 0.80) * (0.72 + 0.5 * vnoise(vec2(p.x + p.y, at.y * 2.4) * 0.35)) * mix(1.0, 0.80 + 0.40 * vnoise(vec2(p.x - p.y, at.y * 1.7) * 0.11), smoothstep(70.0, 190.0, d)), rock);
	float above = at.y - sea_level, wet = smoothstep(0.42, 0.02, above + (vnoise(p * 0.6 + TIME * 0.05) - 0.5) * 0.22); col *= mix(vec3(1.0), vec3(0.52, 0.50, 0.47), wet); rough = mix(rough, 0.16, wet * 0.85); nor *= 1.0 - wet * 0.6;
	float deep = max(-above, 0.0); if (deep > 0.0) { vec2 q = p * 0.9; float w1 = vnoise(q + TIME * vec2(0.5, 0.3)), w2 = vnoise(q * 1.3 - TIME * vec2(0.4, 0.55) + 9.0); float net = pow(max(1.0 - abs(w1 - w2), 0.0), 14.0); col += col * net * 1.6 * smoothstep(0.0, 0.5, deep) * exp(-deep * 0.45); }
	float white = snow_on(at, n.y, smoothstep(30.0, 90.0, d)) * (1.0 - 0.55 * trail) * (1.0 - under); if (white > 0.0) { col = mix(col, snow_tone(at), white * 0.94); rough = mix(rough, 0.72, white); nor *= 1.0 - 0.55 * white; }
	vec3 t = normalize(vec3(n.y, -n.x, 0.0)), bt = cross(t, n); vec3 w = normalize(n + (t * nor.x - bt * nor.y) * mix(1.1, 0.7, big));
	ALBEDO = col; ROUGHNESS = clamp(rough, 0.1, 1.0); SPECULAR = mix(0.35, 0.5, wet); AO = 1.0 - 0.74 * under; AO_LIGHT_AFFECT = 0.35; NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz);
}
