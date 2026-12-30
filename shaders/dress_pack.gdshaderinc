// A piece out of the old town's box (assets/town): its own paint, just as the engine would show it, and on it the light of the street lamps of New Nibbling, of which that knows nothing. A bin was a black hole by night.
#include "res://shaders/city_lamps.gdshaderinc"
global uniform float lights_on;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D feel : filter_linear_mipmap_anisotropic, repeat_enable;		// green: how rough, blue: how much of it is metal
#ifdef WORN
uniform vec2 lens = vec2(0.5, 1.0);		// nearer to the lens than this it is gone, and beyond that all there
#endif
varying vec3 at;
varying vec3 up;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
#ifdef WORN
	if (too_near(VERTEX, FRAGCOORD.xy, lens.x, lens.y)) discard;
#endif
	vec3 c = texture(paint, UV).rgb * COLOR.rgb; vec4 f = texture(feel, UV); ALBEDO = c; NORMAL_MAP = texture(bumps, UV).xyz; ROUGHNESS = f.g; METALLIC = f.b;
	if (lights_on > 0.0) EMISSION = c * lamps(at, normalize(up + vec3(0.0, 0.2, 0.0))) * lights_on;
}
