// Eyeball. UV is polar: the middle of the texture square is the pupil, the rim is the back of the eye.
shader_type spatial;
render_mode cull_back;

uniform vec3 iris_color : source_color = vec3(0.95, 0.62, 0.16);
uniform vec3 iris_edge : source_color = vec3(0.28, 0.12, 0.03);
uniform vec3 white_color : source_color = vec3(0.86, 0.83, 0.74);
uniform float iris_size = 0.150;
// 1 is relaxed, 0.3 a shocked pinprick, 1.6 wide and dark
uniform float pupil = 1.0;
uniform float glow = 0.0;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	float a = atan(p.y, p.x + 0.00001);
	float px = fwidth(r) + 0.0015;
	float ray = 0.0;
	for (int i = 0; i < 3; i++) {
		float n = 23.0 + 17.0 * float(i);
		float k = a / 6.2831853 * n;
		float f = fract(k);
		ray += mix(hash(mod(floor(k), n) + n), hash(mod(floor(k) + 1.0, n) + n), f * f * (3.0 - 2.0 * f));
	}
	ray /= 3.0;
	float q = r / iris_size;
	float hole = iris_size * 0.42 * pupil;
	vec3 iris = mix(iris_color * (0.55 + ray * 0.9), iris_edge, smoothstep(0.55, 1.0, q));
	iris = mix(iris, iris_color * 1.25, smoothstep(0.75, 0.40, q) * 0.5);
	vec3 white = white_color * (1.0 - 0.35 * smoothstep(0.20, 0.36, r));
	white = mix(white, vec3(0.62, 0.25, 0.20), 0.18 * smoothstep(0.22, 0.34, r) * ray);
	vec3 c = mix(iris, white, smoothstep(iris_size - px, iris_size + px, r));
	c = mix(vec3(0.008), c, smoothstep(hole - px, hole + px, r));
	ALBEDO = c;
	EMISSION = c * glow * (1.0 - smoothstep(iris_size, iris_size * 1.3, r)) * iris_color;
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	CLEARCOAT = 0.8;
	CLEARCOAT_ROUGHNESS = 0.03;
}
