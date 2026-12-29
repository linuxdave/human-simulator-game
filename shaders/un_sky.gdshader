shader_type sky;
// What lights The Unplace from all sides: the same painting that hangs round it. One never sees this one, only what it does to things.
#include "res://shaders/un_far.gdshaderinc"
void sky() {
	vec3 d = EYEDIR; vec2 uv = far_uv(vec3(d.x, max(d.y, 0.02), d.z)); vec3 c = textureLod(far, uv, 3.0).rgb; c = mix(c, night(c, d) * 1.6, evening); vec3 floor_ = mix(vec3(0.24, 0.20, 0.25), vec3(0.030, 0.030, 0.060), evening); COLOR = mix(c, floor_, smoothstep(0.03, -0.12, d.y));
}
