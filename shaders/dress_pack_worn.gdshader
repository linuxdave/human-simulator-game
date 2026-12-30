shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The same for what is right in front of a lens (DressLens), and for what has been knocked over (Rumble).
#define WORN
#include "res://shaders/near.gdshaderinc"
#include "res://shaders/dress_pack.gdshaderinc"
