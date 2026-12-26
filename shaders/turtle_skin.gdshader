shader_type spatial;
render_mode specular_schlick_ggx;
// Old turtle: folds round the neck and arms, small scales, paler underneath. Red: pale; green: spots; blue: how wrinkled.
uniform vec3 tone : source_color = vec3(0.34, 0.42, 0.17);
uniform vec3 pale : source_color = vec3(0.74, 0.70, 0.44);
uniform vec3 spot : source_color = vec3(0.17, 0.25, 0.09);
varying vec3 rest;
void vertex() { rest = vec3(UV, UV2.x); }
float h1(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
vec3 h3(vec3 p) { return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h1(i), h1(i + vec3(1, 0, 0)), f.x), mix(h1(i + vec3(0, 1, 0)), h1(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h1(i + vec3(0, 0, 1)), h1(i + vec3(1, 0, 1)), f.x), mix(h1(i + vec3(0, 1, 1)), h1(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
vec2 cells(vec3 p) { vec3 i = floor(p), f = fract(p); float a = 9.0, b = 9.0; for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) { vec3 o = vec3(float(x), float(y), float(z)), r = o + h3(i + o) - f; float d = dot(r, r); if (d < a) { b = a; a = d; } else if (d < b) b = d; } return sqrt(vec2(a, b)); }
void fragment() {
	vec3 q = rest; float near = smoothstep(9.0, 3.0, length(VERTEX)); vec2 c = near > 0.01 ? cells(q * 46.0) : vec2(0.3, 0.7); float scale = smoothstep(0.02, 0.16, c.y - c.x), fold = abs(n3(vec3(q.x * 13.0, q.y * 46.0, q.z * 13.0) + n3(q * 9.0) * 2.2) * 2.0 - 1.0), h = (scale * 0.0008 * near + smoothstep(0.0, 0.35, fold) * 0.0026 * COLOR.b);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), r1 = cross(dy, NORMAL), r2 = cross(NORMAL, dx); float det = dot(dx, r1); vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2); NORMAL = normalize((abs(det) + 1e-10) * NORMAL - g);
	vec3 a = mix(tone * (0.80 + 0.40 * n3(q * 7.0)), spot, COLOR.g * 0.75); a = mix(a, pale, COLOR.r * 0.85); a *= mix(1.0, 0.72 + 0.28 * scale, near) * mix(1.0, 0.62 + 0.38 * smoothstep(0.0, 0.30, fold), COLOR.b);
	ALBEDO = a; ROUGHNESS = 0.52; SPECULAR = 0.42; BACKLIGHT = a * vec3(0.30, 0.22, 0.12);
}
