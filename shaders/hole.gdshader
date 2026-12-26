shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// A manhole without its lid: a flat disc that looks like a deep brick shaft with something glowing at the bottom.
varying vec3 at; varying vec3 eye;
void vertex() { at = VERTEX; eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
void fragment() {
	const float R = 0.385, DEEP = 5.0; vec3 d = normalize(at - eye); vec2 p = at.xz / 1.0, v = d.xz; if (length(p) > R) discard;
	float a = dot(v, v), b = dot(p, v), c = dot(p, p) - R * R, t = (-b + sqrt(max(b * b - a * c, 0.0))) / max(a, 1e-5); float y = -d.y * t; vec3 col;
	if (y > DEEP) { float s = DEEP / max(-d.y, 0.02); vec2 q = p + v * s; col = vec3(0.20, 0.95, 0.80) * (1.0 - 1.4 * length(q)) * (0.8 + 0.2 * sin(TIME * 1.7 + q.x * 14.0)); }
	else { vec2 w = p + v * t; float u = atan(w.y, w.x) * R * 5.0, row = y * 6.5, k = floor(row); vec2 f = vec2(fract(u * 1.1 + 0.5 * mod(k, 2.0)), fract(row)); float mortar = step(f.x, 0.06) + step(f.y, 0.12), rung = step(fract(y * 3.2), 0.10) * step(abs(atan(w.y, w.x)), 0.35); col = mix(vec3(0.30, 0.13, 0.09) * (0.75 + 0.35 * fract(sin(k * 12.9 + floor(u * 1.1 + 0.5 * mod(k, 2.0)) * 78.2) * 437.5)), vec3(0.22, 0.20, 0.18), min(mortar, 1.0)) * exp(-y * 0.62); col = mix(col, vec3(0.10) * exp(-y * 0.4), rung) + vec3(0.05, 0.30, 0.25) * smoothstep(1.0, DEEP, y); }
	ALBEDO = col * 0.30;
}
