shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Leaves that somebody has shaken off a tree: each one rocks to and fro and turns over on its way down, and lies flat for a moment before it is gone.
uniform vec3 green : source_color = vec3(0.24, 0.40, 0.10);
uniform vec3 yellow : source_color = vec3(0.62, 0.50, 0.14);
varying vec3 tone; varying float rib;
float r1(float n) { return fract(sin(n * 127.1) * 43758.5); }
mat3 about(vec3 a, float w) { float c = cos(w), s = sin(w), k = 1.0 - c; return mat3(vec3(c + a.x * a.x * k, a.y * a.x * k + a.z * s, a.z * a.x * k - a.y * s), vec3(a.x * a.y * k - a.z * s, c + a.y * a.y * k, a.z * a.y * k + a.x * s), vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, c + a.z * a.z * k)); }
void vertex() {
	float id = float(INSTANCE_ID), age = INSTANCE_CUSTOM.y; vec3 axis = normalize(vec3(r1(id) - 0.5, 0.25 * r1(id + 3.0), r1(id + 7.0) - 0.5) + vec3(0.001)); float turn = r1(id + 11.0) * 6.28 + age * (6.0 + 9.0 * r1(id + 17.0)) + 0.9 * sin(age * 15.0 + id);
	mat3 m = about(axis, turn) * about(vec3(0.0, 1.0, 0.0), r1(id + 23.0) * 6.28); float size = (0.75 + 0.6 * r1(id + 29.0)) * smoothstep(1.0, 0.94, age); VERTEX = m * VERTEX * size; NORMAL = m * NORMAL; tone = mix(green, yellow, smoothstep(0.45, 1.0, r1(id + 31.0))) * (0.75 + 0.5 * r1(id + 37.0)); rib = UV.x;
}
void fragment() { float vein = smoothstep(0.05, 0.0, abs(rib - 0.5)) + 0.35 * smoothstep(0.08, 0.0, abs(fract(UV.y * 7.0 + abs(rib - 0.5) * 3.0) - 0.5)); ALBEDO = tone * (1.0 + 0.35 * vein); ROUGHNESS = 0.62; SPECULAR = 0.35; BACKLIGHT = tone * 0.5; if (!FRONT_FACING) NORMAL = -NORMAL; }
