shader_type spatial;
render_mode cull_disabled;
// Everything that flies over New Nibbling. The wings lie flat in the mesh and beat here. INSTANCE_CUSTOM: which one it is, how wide it flies, how fast (its sign says which way round) and how high it wanders.
// How wide = 0: somebody else says where it is (NibbleLife), and the third number how hard it beats its wings.
#include "res://shaders/city_lamps.gdshaderinc"
global uniform float lights_on;
uniform sampler2DArray book_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;
void vertex() {
	vec4 c = INSTANCE_CUSTOM; float body = 0.055, half_ = 0.24, s = sign(VERTEX.x), len = max(abs(VERTEX.x) - body, 0.0), t = TIME * (c.y > 0.0 ? 8.0 : 21.0) + c.x * 50.0;
	float strong = c.y > 0.0 ? smoothstep(0.15, 0.75, 0.5 + 0.5 * sin(TIME * 0.5 + c.x * 31.0)) * 0.80 : c.z, up = sin(t) * strong * 0.95 + 0.14, tip = sin(t - 0.9) * strong * 0.7 - 0.08, first = min(len, half_), second = max(len - half_, 0.0);
	if (len > 0.0) { float b = up + tip; VERTEX = vec3(s * (body + cos(up) * first + cos(b) * second), VERTEX.y + sin(up) * first + sin(b) * second, VERTEX.z); float n = second > 0.0 ? b : up; NORMAL = normalize(vec3(NORMAL.x * cos(n) - s * NORMAL.y * sin(n), NORMAL.y * cos(n), NORMAL.z)); }
	if (c.y > 0.0) {
		float dir = sign(c.z), a = c.x * 6.2832 + TIME * c.z / max(c.y, 1.0), wide = c.y * (1.0 + 0.22 * sin(a * 3.0 + c.x * 9.0)), bank = 0.34 * dir; vec3 v = VERTEX; v = vec3(v.x * cos(bank) - v.y * sin(bank), v.x * sin(bank) + v.y * cos(bank), v.z);
		vec3 nose = vec3(-sin(a) * dir, 0.0, cos(a) * dir), right = vec3(nose.z, 0.0, -nose.x); mat3 m = mat3(right, vec3(0.0, 1.0, 0.0), nose); VERTEX = m * v + vec3(cos(a) * wide, c.w * sin(a * 2.0 + c.x * 17.0), sin(a) * wide); NORMAL = m * NORMAL;
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = texture(book_color, vec3(UV, round(UV2.x))).rgb * COLOR.rgb; ALBEDO = c * (0.6 + 0.4 * COLOR.a); ROUGHNESS = 0.75; SPECULAR = 0.3; BACKLIGHT = c * 0.18; if (!FRONT_FACING) NORMAL = -NORMAL;
	if (lights_on > 0.0 && at.y < 14.0) EMISSION = c * lamps(at, vec3(0.0, 1.0, 0.0)) * lights_on * 0.7;
}
