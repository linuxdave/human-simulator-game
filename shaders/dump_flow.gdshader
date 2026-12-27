shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Thin soup on its way down a trough. UV.x is across it from 0 to 1, UV.y is metres along it.
uniform vec3 deep_tone : source_color = vec3(0.20, 0.115, 0.045);
uniform vec3 tone : source_color = vec3(0.44, 0.285, 0.13);
uniform vec3 froth_tone : source_color = vec3(0.70, 0.55, 0.34);
uniform float pace = 4.6;

float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }

// Long streaks and no patches: whoever rides along has them rushing by under the nose.
float soup(vec2 q, float t) { return vn(vec2(q.x * 6.0 + 0.5 * sin(q.y * 0.7), (q.y - t) * 0.22)) * 0.45 + vn(vec2(q.x * 13.0 + 3.7, (q.y - t * 1.22) * 0.6)) * 0.33 + vn(vec2(q.x * 23.0 + 1.3, (q.y - t * 1.1) * 2.2)) * 0.22; }

void fragment() {
	float t = TIME * pace, edge = abs(UV.x - 0.5) * 2.0, far = smoothstep(14.0, 60.0, -VERTEX.z); vec2 q = vec2((UV.x - 0.5) * 1.6, UV.y);
	if (edge > 0.80 + 0.20 * vn(vec2(UV.y * 1.9 - t * 0.35, UV.x * 3.0)) + far * 0.2) discard;
	float n = soup(q, t), e = 0.035; vec2 bump = vec2(soup(q + vec2(e, 0.0), t) - n, soup(q + vec2(0.0, e * 3.0), t) - n) * (1.0 - far);
	float foam = smoothstep(0.52, 0.66, n + edge * edge * 0.17), skin = vn(vec2(q.x * 34.0, (q.y - t * 1.1) * 26.0));
	ALBEDO = mix(mix(mix(deep_tone, tone, 0.45), tone, smoothstep(0.22, 0.58, n)), froth_tone * (0.70 + 0.30 * skin), foam * 0.62);
	NORMAL = normalize(NORMAL - (TANGENT * bump.x * 2.0 + BINORMAL * bump.y * 1.6)); ROUGHNESS = mix(0.36, 0.55, foam); SPECULAR = 0.28;
}
