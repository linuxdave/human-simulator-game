shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The lamps of the little helicopter: awake by day, and really on after dark.
global uniform float lights_on;
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D light : source_color, filter_linear_mipmap_anisotropic;
uniform float power = 1.0;		// 0: there is nobody at home
void fragment() { ALBEDO = texture(colour, UV).rgb * 0.8; ROUGHNESS = 0.08; SPECULAR = 0.6; EMISSION = texture(light, UV).rgb * power * (0.75 + 2.1 * lights_on); }
