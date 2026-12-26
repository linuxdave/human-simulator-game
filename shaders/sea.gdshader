shader_type spatial;
render_mode cull_disabled, depth_draw_always, specular_schlick_ggx;
// The bay: round-topped waves that calm down over the shallows, colour from how much water you look through, and foam where it meets land.
#include "ground_common.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripple_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ripple_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.10, 0.52, 0.52);
uniform vec3 deep : source_color = vec3(0.010, 0.115, 0.200);
uniform vec2 eye;
uniform float clock = 0.0;
uniform vec4 wake[26];			// where a ship has been: x, z, seconds ago, how fast; the first is its bow
uniform int wake_n = 0;
uniform vec4 wake_box;
instance uniform float cell = 0.5;
instance uniform float half_cells = 48.0;
varying vec3 at; varying vec2 flat_at; varying float crest;
const vec4 WAVES[5] = { vec4(0.82, 0.57, 17.0, 0.135), vec4(0.95, -0.30, 9.5, 0.075), vec4(0.45, 0.89, 6.1, 0.045), vec4(-0.35, 0.94, 3.7, 0.024), vec4(0.99, 0.12, 2.3, 0.013) };
void vertex() {
	float snap = cell * 2.0; vec2 middle = floor(eye / snap) * snap, g = VERTEX.xz; float far = max(abs(g.x), abs(g.y)) / half_cells; g -= fract(g * 0.5) * 2.0 * smoothstep(0.70, 0.92, far);
	vec2 p = middle + g * cell; flat_at = p; float d = distance(p, eye), bed = water_over(p);
	float calm = smoothstep(0.1, 3.2, bed); vec3 v = vec3(p.x, sea_level, p.y); vec3 n = vec3(0, 1, 0); crest = 0.0;
	for (int i = 0; i < 5; i++) { float k = 6.2832 / WAVES[i].z, a = WAVES[i].w * mix(0.22, 1.0, calm) * smoothstep(WAVES[i].z * 34.0, WAVES[i].z * 12.0, d); vec2 w = normalize(WAVES[i].xy); float f = k * dot(w, p) - sqrt(9.8 * k) * clock, s = sin(f), c = cos(f); v.xz += w * c * a * 0.75; v.y += s * a; n.xz -= w * k * a * c; n.y -= k * a * s * 0.6; crest += s * a; }
	v.y += (sin(clock * 0.55) * 0.05) * (1.0 - calm); at = v; VERTEX = (inverse(MODEL_MATRIX) * vec4(v, 1.0)).xyz; NORMAL = normalize(n); TANGENT = normalize(vec3(n.y, -n.x, 0.0)); BINORMAL = cross(NORMAL, TANGENT);
}
float eye_depth(vec2 uv, mat4 inv) { float z = textureLod(depth_tex, uv, 0.0).r; vec4 q = inv * vec4(uv * 2.0 - 1.0, z, 1.0); return -q.z / q.w; }
void fragment() {
	float d = length(VERTEX); vec2 p = flat_at; vec2 r = (texture(ripple_a, p * 0.115 + clock * vec2(0.018, 0.011)).xy + texture(ripple_b, p * 0.31 - clock * vec2(0.020, 0.031)).xy * 0.8 + texture(ripple_a, p * 0.021 - clock * vec2(0.004, 0.002)).xy * 0.9 - 1.35) ; float soft = mix(0.42, 0.16, smoothstep(15.0, 260.0, d));
	vec3 n = normalize(NORMAL + (TANGENT * r.x + BINORMAL * r.y) * soft); float mine = -VERTEX.z; vec2 rim = min(SCREEN_UV, 1.0 - SCREEN_UV); vec2 bent = SCREEN_UV + n.xy * 0.035 / (1.0 + mine * 0.05) * smoothstep(0.0, 0.06, min(rim.x, rim.y)); float behind = eye_depth(bent, INV_PROJECTION_MATRIX);
	if (behind < mine) { bent = SCREEN_UV; behind = eye_depth(bent, INV_PROJECTION_MATRIX); }
	float through = max(behind - mine, 0.0); float bed = water_over(p) + (at.y - sea_level);
	vec3 seen = textureLod(screen, bent, 0.0).rgb * exp(-through * vec3(0.62, 0.16, 0.13)); float murk = 1.0 - exp(-through * 0.23); vec3 body = mix(shallow, deep, smoothstep(0.4, 7.0, bed + through * 0.12));
	float f1 = texture(foam_map, p * 0.17 + clock * vec2(0.012, 0.02)).r, f2 = texture(foam_map, p * 0.53 - clock * vec2(0.03, 0.01)).r, lace = f1 * 0.62 + f2 * 0.38; float beat = fract(bed * 0.55 + clock * 0.085 + vnoise(p * 0.11) * 0.5), roll = smoothstep(0.0, 0.08, beat) * smoothstep(0.55, 0.08, beat) * smoothstep(1.7, 0.25, bed) ;
	float foam = smoothstep(0.62, 0.86, lace + roll * 0.42) * step(0.0, 1.9 - bed) * 0.9 + smoothstep(0.24, 0.0, bed) * smoothstep(0.32, 0.62, lace + 0.12) + smoothstep(0.16, 0.30, crest + (lace - 0.5) * 0.35) * 0.30 * smoothstep(120.0, 20.0, d); if (wake_n > 1 && p.x > wake_box.x && p.y > wake_box.y && p.x < wake_box.z && p.y < wake_box.w) {	// two arms that spread, and a churned path between them
		float churn = 0.0, arms = 0.0; for (int i = 0; i < wake_n - 1; i++) { vec2 a = wake[i].xy, b = wake[i + 1].xy, ab = b - a; float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.01), 0.0, 1.0), w = distance(p, a + ab * h), old = mix(wake[i].z, wake[i + 1].z, h), go = mix(wake[i].w, wake[i + 1].w, h), wide = (i == 0 ? 2.7 * smoothstep(0.0, 0.5, h) + 0.2 : 2.7 + old * 0.35), arm = (i == 0 ? wide + 0.2 : 2.8 + old * 1.5 * go); churn = max(churn, smoothstep(wide, wide * 0.35, w) * exp(-old * 0.30) * go * (i == 0 ? 0.5 : 1.0)); arms = max(arms, smoothstep(0.9 + old * 0.18, 0.0, abs(w - arm)) * exp(-old * 0.26) * go); }
		float t1 = mix(0.92, 0.36, min(churn, 1.0)), t2 = mix(0.90, 0.40, min(arms, 1.0)); foam += smoothstep(t1, t1 + 0.20, lace) * min(churn * 3.0, 0.9) + smoothstep(t2, t2 + 0.20, lace) * min(arms * 2.5, 0.8); }
	foam = clamp(foam, 0.0, 1.0);
	ALBEDO = mix(body * murk * 0.55, vec3(0.93), foam); EMISSION = seen * (1.0 - murk) * (1.0 - foam) * 0.92; float glint = max(at.y - sea_level + 0.05, 0.0); EMISSION += shallow * glint * 0.10 * murk * (1.0 - foam);
	n = normalize(n + normalize(-VERTEX) * 0.13 * smoothstep(6.0, 140.0, d)); NORMAL = n; ROUGHNESS = mix(mix(0.055, 0.22, smoothstep(30.0, 500.0, d)), 0.7, foam); SPECULAR = 0.55; METALLIC = 0.0; ALPHA = smoothstep(0.0, 0.10, bed + 0.02);
}
