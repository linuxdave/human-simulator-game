shader_type spatial;
render_mode cull_disabled;
// The advertisements of the six friends: the paper, and whoever stands sawn out of plywood in front of it (FriendAds). By day they are what the sun makes of them.
// At night four lamps stand below the board, on the walk, and shine upwards: nothing hangs in front of the picture, and nothing throws a shadow on a face. They come on with all the other lamps of the city and do not flicker.
// Printing ink is never as bright as a screen: in full sun it keeps its colour (ALBEDO).
// Everything is measured on the board itself (VERTEX, metres from its middle), so the wood is lit exactly as the paper behind it is.
global uniform float lights_on;
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rough = 0.80;
uniform vec2 full = vec2(12.0, 5.0);	// metres
uniform float flood = 1.0;
uniform float even = 0.0;		// 1: lit from all sides, as what hangs at the shops
uniform float day = 0.16;		// how much of that is on all day, so that nobody looks grey who has the sun behind them; more at the shops, which stand in narrow streets
uniform vec3 behind : source_color = vec3(0.81, 0.79, 0.74);
const int LAMPS = 4;
varying vec2 at;

void vertex() { at = VERTEX.xy; }

float lamps() {
	float s = 5.0 / full.y; float up = max((at.y + full.y * 0.5) * s + 0.60, 0.05); float wide = 0.95 + 0.52 * up; float pool = 0.0;
	for (int i = 0; i < LAMPS; i++) { float x = (at.x / full.x - (float(i) + 0.5) / float(LAMPS) + 0.5) * 12.0; pool += exp(-x * x / (wide * wide)); }
	return mix((0.42 + 0.58 * pool * 1.69 / wide) * mix(1.12, 0.80, smoothstep(1.0, 6.4, up)) * smoothstep(-0.25, 0.75, up), 0.92, even);
}

void fragment() {
	vec3 c = FRONT_FACING ? texture(face, UV).rgb : behind;
	ALBEDO = pow(c, vec3(1.10)) * 0.74; ROUGHNESS = rough; SPECULAR = 0.12; NORMAL_MAP = texture(relief, UV).xyz; NORMAL_MAP_DEPTH = 1.0;
	EMISSION = c * vec3(1.0, 0.945, 0.86) * mix(day, 1.0, lights_on) * flood * 0.40 * lamps() * (FRONT_FACING ? 1.0 : 0.15);
}
