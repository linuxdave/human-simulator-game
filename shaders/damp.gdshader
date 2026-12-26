shader_type spatial;
render_mode specular_schlick_ggx;
// Old brick and stone under the ground: wet near the water, wet streaks down the walls, puddles on the floors, and a little moss.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform float has_map = 1.0;
uniform float bumps = 1.0;
uniform float water_y = 400.55;
uniform float moist = 1.0;
varying vec3 wp; varying vec3 wn;
float h1(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h1(i), h1(i + vec3(1, 0, 0)), f.x), mix(h1(i + vec3(0, 1, 0)), h1(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h1(i + vec3(0, 0, 1)), h1(i + vec3(1, 0, 1)), f.x), mix(h1(i + vec3(0, 1, 1)), h1(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 a = tint.rgb * COLOR.rgb * mix(vec3(1.0), texture(albedo_map, UV).rgb, has_map); vec3 q = vec3(wp.x, wp.y - 400.0, wp.z); float h = wp.y - water_y, n = n3(q * 0.55) * 0.6 + n3(q * 2.1) * 0.4, streak = n3(vec3(q.x * 2.6, q.y * 0.22, q.z * 2.6)), flat_ = smoothstep(0.6, 0.95, wn.y), side = 1.0 - smoothstep(0.35, 0.7, abs(wn.y));
	float wet = smoothstep(0.95, 0.10, h + (n - 0.5) * 1.1); wet = max(wet, smoothstep(0.56, 0.74, streak * 0.8 + n * 0.25) * 0.85 * side); wet = max(wet, smoothstep(0.52, 0.66, n) * flat_) * moist;
	float moss = smoothstep(0.50, 0.72, n + 0.28 * smoothstep(1.4, 0.1, h) - 0.10) * smoothstep(2.4, 0.3, h) * (0.35 + 0.65 * n3(q * 9.0)) * moist * (1.0 - metal);
	a *= mix(1.0, 0.50, wet); a = mix(a, vec3(0.055, 0.085, 0.022) * (0.6 + 0.9 * n3(q * 14.0)), moss * 0.75);
	ALBEDO = a; METALLIC = metal; ROUGHNESS = mix(mix(rough, 0.14, wet), 0.9, moss * 0.8); SPECULAR = 0.5; NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(normal_map, UV).rgb, bumps); NORMAL_MAP_DEPTH = mix(1.0, 0.30, wet * flat_);
}
