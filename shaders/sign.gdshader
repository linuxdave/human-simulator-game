shader_type spatial;
// A painted board: its picture, its relief, and on some a strip where words come and go. The words are in the paint, not in front of it: they are looked up in one
// picture of all of them (words.png), each through its own smaller copies, so that they neither shimmer in the distance nor stand off the board.
global uniform float lights_on;
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D words : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float lamp = 0.22;		// how much light falls on it at night
uniform float shine = 0.0;		// letters that shine by themselves: the screens of the lifts
const int MOST = 20;
uniform int many = 0;
uniform vec4 spot[MOST];		// where on the board: left, top, right, bottom
uniform vec4 piece[MOST];		// what from the picture of the words
uniform vec4 tone[MOST] : source_color;

void fragment() {
	vec3 c = texture(face, UV).rgb; float lit = 0.0; vec2 dx = dFdx(UV); vec2 dy = dFdy(UV);
	for (int i = 0; i < many; i++) {
		vec4 s = spot[i]; vec2 k = (UV - s.xy) / (s.zw - s.xy);
		if (k.x > 0.0 && k.y > 0.0 && k.x < 1.0 && k.y < 1.0) {
			vec4 q = piece[i]; vec2 g = (q.zw - q.xy) / (s.zw - s.xy); float a = textureGrad(words, q.xy + k * (q.zw - q.xy), dx * g, dy * g).r;
			c = mix(c, tone[i].rgb, a); lit = max(lit, a);
		}
	}
	ALBEDO = c; ROUGHNESS = rough; METALLIC = metal; NORMAL_MAP = texture(relief, UV).xyz; NORMAL_MAP_DEPTH = 1.0;
	EMISSION = c * (lights_on * lamp + shine * (0.12 + lit));
}
