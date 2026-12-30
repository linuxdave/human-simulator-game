shader_type spatial;
render_mode blend_premul_alpha, cull_disabled, depth_draw_never, specular_schlick_ggx;
// The windows of the little helicopter: one looks through them, the sky lies on them, there is a band of rubber round the edge, and last week's rain has dried in the corners.
// UV.x: how far it is to the edge of the opening, in metres. UV.y: how much dust there is.
varying vec3 at;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { at = VERTEX; }
void fragment() {
	float w = max(fwidth(UV.x), 0.0002), band = 1.0 - smoothstep(0.010 - w, 0.010 + w, UV.x), corner = 1.0 - smoothstep(0.0, 0.16, UV.x); vec2 q = vec2(at.z + at.x * 0.7, at.y);
	float dry = smoothstep(0.45, 0.95, n2(q * 9.0) * 0.6 + n2(q * 31.0) * 0.4), run = smoothstep(0.62, 0.95, n2(vec2(q.x * 46.0, q.y * 2.2))); float dust = clamp((0.05 + 0.20 * corner) * dry * (0.5 + UV.y) + 0.07 * run * corner, 0.0, 0.35);
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0); float a = max(clamp(0.075 + dust + 0.22 * rim, 0.0, 1.0), band);
	ALBEDO = mix(mix(vec3(0.10, 0.17, 0.18), vec3(0.42, 0.38, 0.31), clamp(dust * 3.0, 0.0, 1.0)), vec3(0.012), band) * a; ALPHA = a; PREMUL_ALPHA_FACTOR = 1.0; ROUGHNESS = mix(0.03 + dust * 0.5, 0.55, band); SPECULAR = 0.62;
}
