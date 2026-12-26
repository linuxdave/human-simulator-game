shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_back;
// Looking into the end of the great pipe: a flat disc that looks like a long brick tunnel with water running out of it and lamps further up.
varying vec3 at; varying vec3 eye;
uniform float radius = 2.0;
void vertex() { at = VERTEX; eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
float bell(float x) { return exp(-x * x); }
float grain(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(grain(i), grain(i + vec2(1, 0)), f.x), mix(grain(i + vec2(0, 1)), grain(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec3 d = normalize(at - eye); vec2 p = at.xy, v = d.xy; if (length(p) > radius) discard;
	float a = dot(v, v), b = dot(p, v), c = dot(p, p) - radius * radius, t = (-b + sqrt(max(b * b - a * c, 0.0))) / max(a, 1e-5), z = min(max(-d.z, 0.001) * t, 90.0); vec2 w = p + v * t; float round_ = atan(w.x, -w.y);
	vec3 day = vec3(0.62, 0.70, 0.78) * exp(-z * 0.42), lamp = vec3(0.10, 0.55, 0.16) * bell((z - 11.0) / 4.5) + vec3(0.75, 0.42, 0.12) * bell((z - 25.0) / 6.0) + vec3(0.06, 0.42, 0.42) * bell((z - 42.0) / 8.0);
	vec2 uv = vec2(z * 3.6, round_ * radius * 11.0); float row = floor(uv.y); vec2 f = vec2(fract(uv.x + 0.5 * mod(row, 2.0)), fract(uv.y)); float fade = clamp(1.0 - z / 14.0, 0.0, 1.0), mortar = clamp(step(f.x, 0.05) + step(f.y, 0.14), 0.0, 1.0) * fade;
	vec3 wall = mix(vec3(0.27, 0.15, 0.10) * (0.7 + 0.5 * grain(vec2(row, floor(uv.x + 0.5 * mod(row, 2.0))))), vec3(0.24, 0.22, 0.19), mortar), slime = vec3(0.09, 0.13, 0.05); wall = mix(wall, slime, 0.65 * smoothstep(1.7, 0.8, abs(round_)) * soft(vec2(z * 1.3, round_ * 6.0)));
	vec3 water = vec3(0.03, 0.12, 0.11) + vec3(0.55, 0.62, 0.60) * smoothstep(0.66, 0.92, soft(vec2(round_ * 16.0, z * 0.9 + TIME * 6.0)) * 0.75 + 0.35 * soft(vec2(round_ * 34.0, z * 2.2 + TIME * 9.0)));
	vec3 col = mix(wall, water, smoothstep(0.90, 0.84, abs(round_)));
	ALBEDO = col * (day + lamp * 1.1);
}
