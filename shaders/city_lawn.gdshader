shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Lawn and gravel in the parks of the city: the ground of the old country, cut to size. COLOR.r: 0 grass, 1 gravel.
#include "city_lamps.gdshaderinc"
global uniform float lights_on;
uniform sampler2DArray ground_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grass_layer = 0.0;
uniform float gravel_layer = 3.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = at.xz; float blot = texture(skin, vec3(p * 0.045, 6.0)).g * 3.26, fine = texture(skin, vec3(p * 0.21 + 0.4, 6.0)).g * 3.26; float edge = smoothstep(0.35, 0.65, COLOR.r + (fine - 1.0) * 0.55);
	vec3 a = mix(texture(ground_color, vec3(p * 0.42, grass_layer)).rgb, texture(ground_color, vec3(p.yx * 0.17 + 0.3, grass_layer)).rgb, 0.4) * mix(vec3(0.42, 0.62, 0.34), vec3(0.66, 0.80, 0.50), clamp(blot - 0.5, 0.0, 1.0)); float mown = 0.94 + 0.12 * step(0.5, fract((p.x + p.y * 0.35) / 3.2)); a *= mown;
	vec3 b = mix(texture(ground_color, vec3(p * 0.55, gravel_layer)).rgb, texture(ground_color, vec3(p.yx * 0.23, gravel_layer)).rgb, 0.4) * vec3(1.18, 1.10, 0.96); vec3 c = mix(a, b, edge);
	ALBEDO = c; ROUGHNESS = 0.93; SPECULAR = 0.25; if (lights_on > 0.0) EMISSION = c * lamps(at, vec3(0.0, 1.0, 0.0)) * lights_on;
}
