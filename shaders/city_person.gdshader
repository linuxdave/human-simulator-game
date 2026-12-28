shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The people of the city: the pictures of the people of the town, in clothes and with skin of their own. In those pictures skin is above on the left, cloth above on the right, shoes below on the left, eyes below on the right.
#include "city_lamps.gdshaderinc"
#include "res://shaders/near.gdshaderinc"
global uniform float lights_on;
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 skin = vec3(1.0);
uniform vec3 shoes = vec3(1.0);
uniform vec4 shirt = vec4(1.0, 1.0, 1.0, 0.0);		// how light, and how far round the circle of colours (w)
uniform vec4 legs = vec4(1.0, 1.0, 1.0, 0.0);
uniform float waist = 0.0;		// from here down in the picture are the legs; 0: one piece
varying vec3 at; varying vec3 up_;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up_ = normalize(mat3(MODEL_MATRIX) * NORMAL); COLOR.rgb = COLOR.rgb; }
vec3 turned(vec3 c, float a) { vec3 k = vec3(0.57735); float s = sin(a), o = cos(a); return max(c * o + cross(k, c) * s + k * dot(k, c) * (1.0 - o), 0.0); }

void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 1.2, 2.6)) discard;		// whoever walks past right in front of the lens, between it and the player
	vec3 c = texture(colour, UV).rgb; vec2 u = fract(UV);
	if (u.y < 0.5) {
		if (u.x < 0.5) c *= skin;
		else { bool low = waist > 0.0 && u.y > waist && !(waist < 0.25 && u.x > 0.862); vec4 w = low ? legs : shirt; c = turned(c, w.w) * w.rgb; }
	} else if (u.x < 0.5) c *= shoes;
	ALBEDO = c * COLOR.rgb; vec4 s = texture(surface, UV); ROUGHNESS = s.g; METALLIC = 0.0; NORMAL_MAP = texture(bumps, UV).xyz; SPECULAR = 0.4;
	if (lights_on > 0.0) EMISSION = ALBEDO * lamps(at, up_) * lights_on;
}
