shader_type spatial;
render_mode cull_disabled;
// Paper beside a road: what is printed on it (tools/paint_signs.gd), its creases and edges, and at night four lamps that stand over it and shine down. They do not flicker.
global uniform float lights_on;
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rough = 0.88;
uniform vec2 full = vec2(12.0, 5.0);	// metres
uniform float flood = 1.0;
const int LAMPS = 4;

void fragment() {
	vec3 c = FRONT_FACING ? texture(face, UV).rgb : vec3(0.62, 0.59, 0.52); float lit = 0.0;
	for (int i = 0; i < LAMPS; i++) { vec2 d = vec2((UV.x - (float(i) + 0.5) / float(LAMPS)) * full.x, UV.y * full.y + 0.55); lit += pow(1.55 / sqrt(dot(d, d) + 1.55 * 1.55), 1.5); }
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = 0.22; NORMAL_MAP = texture(relief, UV).xyz; NORMAL_MAP_DEPTH = 1.0;
	EMISSION = c * vec3(1.0, 0.90, 0.76) * lights_on * flood * (0.02 + 0.19 * lit) * (FRONT_FACING ? 1.0 : 0.3);
}
