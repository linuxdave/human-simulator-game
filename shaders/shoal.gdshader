shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Small fish that go round together, each a little differently. They keep away from whoever is in the water.
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform vec3 middle; uniform float wide = 3.0; uniform float low = -1.2; uniform float high = -0.3;
uniform vec3 who_a = vec3(0.0, 900.0, 0.0); uniform vec3 who_b = vec3(0.0, 900.0, 0.0);
float h1(float n) { return fract(sin(n * 127.1 + 311.7) * 43758.5453); }
vec3 at_time(float id, float t) {
	float a = h1(id), b = h1(id + 31.0), c = h1(id + 77.0), w = t * 0.42 + a * 2.6 + 0.16 * sin(t * 0.6 + b * 9.0), r = wide * (0.50 + 0.42 * b + 0.10 * sin(t * 0.9 + c * 20.0));
	return middle + vec3(cos(w) * r + sin(t * 0.13) * wide * 0.6, mix(low, high, c) + 0.10 * sin(t * 1.1 + a * 30.0), sin(w) * r * 0.75 + cos(t * 0.17) * wide * 0.6);
}
vec3 shy(vec3 p, vec3 who) { vec2 d = p.xz - who.xz; float n = max(length(d), 0.01); p.xz += d / n * smoothstep(3.4, 0.3, n) * 2.4 * step(abs(p.y - who.y), 3.0); return p; }
void vertex() {
	float id = float(INSTANCE_ID); vec3 p = shy(shy(at_time(id, TIME), who_a), who_b), q = shy(shy(at_time(id, TIME + 0.08), who_a), who_b), f = normalize(q - p + vec3(0.0, 0.0, 1e-5)), s = normalize(cross(vec3(0.0, 1.0, 0.0), f)), u = cross(f, s);
	float k = 0.65 + 0.7 * h1(id + 5.0), tail = smoothstep(0.08, -0.15, VERTEX.z); vec3 v = VERTEX; v.x += sin(TIME * (9.0 + 4.0 * h1(id + 8.0)) + id * 2.1 + VERTEX.z * 15.0) * 0.024 * tail; v *= k;
	VERTEX = p + s * v.x + u * v.y + f * v.z; NORMAL = normalize(s * NORMAL.x + u * NORMAL.y + f * NORMAL.z);
}
void fragment() { vec3 c = texture(skin, UV).rgb; ALBEDO = c * vec3(0.95, 1.05, 1.15); ROUGHNESS = 0.28; METALLIC = 0.25; SPECULAR = 0.6; EMISSION = c * 0.06; }
