// Shared by all that has to know how high the ground of The Unplace is: the ground, what grows on it as thick as a carpet, and the milk.
#include "res://shaders/un_common.gdshaderinc"
uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D cover_a : hint_default_black, filter_linear, repeat_disable;		// quilt, pasture, sugar stone, red carpet
uniform sampler2D cover_b : hint_default_black, filter_linear, repeat_disable;		// how open, how wet, which of two colours, how much grows there
uniform vec3 middle;		// where the middle of it all is in the world
uniform vec3 field = vec3(-255.75, 0.5, 1024.0);		// its edge, metres from point to point, points
uniform float sky = 215.0;
vec2 land_uv(vec2 p) { return ((p - field.x) / field.y + 0.5) / field.z; }
float land_at(vec2 p) { return textureLod(heights, land_uv(p), 0.0).r; }
// The pasture has been hoovered, up one lane and down the next
float lanes(vec2 p) { return smoothstep(-0.22, 0.22, sin((p.x * 0.80 + p.y * 0.60 + 7.0 * un_noise(p * 0.030)) * 1.05)); }
vec3 pasture(vec2 p, float hue) { return mix(vec3(0.150, 0.500, 0.390), vec3(0.460, 0.570, 0.300), hue) * mix(0.74, 1.16, lanes(p)); }
