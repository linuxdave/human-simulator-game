shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The eyes of Otto's friends: one picture for both, wet and round. The iris goes where he looks; the white gives way for it, so that nothing tears at the lids.
#include "res://shaders/near.gdshaderinc"
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 look = vec2(0.0);		// to his left, up: in the picture, where the iris is 0.23 wide
uniform float own = 0.03;		// (odd) light of their own: the robot's have more
varying float side;		// 1: his left eye, -1: the other one, whose picture lies the other way round

void vertex() { side = UV2.x; }
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 0.35, 0.7)) discard;
	vec2 go = vec2(look.x * side, -look.y); vec2 q = UV - vec2(0.5) - go; float k = 1.0 - smoothstep(0.235, 0.46, length(q));
	ALBEDO = texture(colour, UV - go * k).rgb; ROUGHNESS = 0.06; SPECULAR = 0.65; EMISSION = ALBEDO * own;
}
