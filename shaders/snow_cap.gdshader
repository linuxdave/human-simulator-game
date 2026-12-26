shader_type spatial;
render_mode blend_mix, depth_draw_never;
// What lies on a roof, a wall or a kerb: drawn once more over the thing itself, white where it looks at the sky.
#include "snow_common.gdshaderinc"
uniform float most = 1.0;		// less where people walk
varying vec3 at; varying vec3 way;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; way = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() { float s = snow_on(at, clamp(normalize(way).y * 1.6, 0.0, 1.0), smoothstep(30.0, 90.0, length(VERTEX))) * most; if (s < 0.02) discard; ALBEDO = snow_tone(at); ALPHA = s; ROUGHNESS = 0.75; SPECULAR = 0.25; }
