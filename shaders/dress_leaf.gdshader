shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Leaves, petals, fringes and nets: cut out along their edges, lit through from behind.
#include "res://shaders/near.gdshaderinc"
#include "res://shaders/dress_common.gdshaderinc"
uniform vec2 lens = vec2(0.0);		// only for what is right in front of a lens at the moment (DressLens)
uniform sampler2DArray book_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray book_surface : filter_linear_mipmap_anisotropic, repeat_enable;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = normalize(MODEL_NORMAL_MATRIX * NORMAL); dye = dyed(o, UV2.y);
	if (UV2.y >= 2.0 && UV2.y < 4.0) { at = swung(at, o, UV2.y, TIME); VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz; }
}
void fragment() {
	if (lens.y > 0.0 && too_near(VERTEX, FRAGCOORD.xy, lens.x, lens.y)) discard;
	vec3 k = vec3(UV, round(UV2.x)); vec4 q = texture(book_color, k), s = texture(book_surface, k); float far = smoothstep(20.0, 60.0, -VERTEX.z); vec3 c = q.rgb * COLOR.rgb * dye; float white = snow > 0.01 ? snow_town(at, abs(up.y), far) * 0.8 : 0.0; c = mix(c, snow_tone(at), white);
	ALPHA = q.a; ALPHA_SCISSOR_THRESHOLD = mix(0.45, 0.28, far); ALBEDO = c * (0.6 + 0.4 * COLOR.a); if (!FRONT_FACING) NORMAL = -NORMAL; NORMAL_MAP = vec3(s.a, s.g, 1.0); ROUGHNESS = clamp(s.r, 0.2, 1.0); SPECULAR = 0.3; BACKLIGHT = c * 0.32 * (1.0 - white); AO = COLOR.a; AO_LIGHT_AFFECT = 0.35;
	if (lights_on > 0.0) EMISSION = c * lamps(at, vec3(0.0, 1.0, 0.0)) * lights_on * COLOR.a;
}
