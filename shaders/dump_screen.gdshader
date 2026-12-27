shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Fifteen old screens with one film between them: fat clouds of colour that drift past slowly. It never flickers.
uniform float on = 0.0;
varying vec3 who;
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() { who = INSTANCE_CUSTOM.xyz; }
void fragment() {
	vec2 q = vec2(UV.x / 5.0 + who.x, (1.0 - UV.y) / 3.0 + who.y) * vec2(5.0, 3.0); float a = vn(q * 0.8 + vec2(TIME * 0.35, 0.0)), b = vn(q * 1.3 + vec2(4.0, TIME * 0.28));
	vec3 c = mix(mix(vec3(0.10, 0.30, 0.55), vec3(0.60, 0.34, 0.10), smoothstep(0.3, 0.7, a)), vec3(0.35, 0.60, 0.20), smoothstep(0.45, 0.8, b) * 0.7);
	vec2 e = abs(UV - 0.5) * 2.0; float edge = smoothstep(1.0, 0.72, pow(pow(e.x, 5.0) + pow(e.y, 5.0), 0.2));
	float mine = smoothstep(who.z * 0.6, who.z * 0.6 + 0.4, on);		// one after the other, softly
	ALBEDO = c * (0.90 + 0.10 * sin(UV.y * 120.0)) * edge * mine * 0.95; ALPHA = 1.0;
}
