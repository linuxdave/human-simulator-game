shader_type spatial;
render_mode cull_disabled;
// One sheet of paper on a wall of the city, torn where its picture ends, in the light of the lamps in the street (FriendFronts: the travel poster in the alley).
#include "res://shaders/city_lamps.gdshaderinc"
global uniform float lights_on;
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 at;
varying vec3 out_;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; out_ = normalize(MODEL_NORMAL_MATRIX * NORMAL); }

void fragment() {
	vec4 c = texture(face, UV); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5; vec3 ink = FRONT_FACING ? c.rgb * 0.80 : vec3(0.60, 0.57, 0.50);
	ALBEDO = ink; ROUGHNESS = 0.92; SPECULAR = 0.2; NORMAL_MAP = texture(relief, UV).xyz; NORMAL_MAP_DEPTH = 1.0;
	if (lights_on > 0.0) EMISSION = ink * lamps(at, normalize(out_ + vec3(0.0, 0.2, 0.0))) * lights_on;
}
