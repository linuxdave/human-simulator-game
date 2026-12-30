shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// The same for what has been knocked over and flies about (Rumble).
#define WORN
#define LOOSE
#include "res://shaders/near.gdshaderinc"
#include "res://shaders/dress_common.gdshaderinc"
#include "res://shaders/dress_leaves.gdshaderinc"
