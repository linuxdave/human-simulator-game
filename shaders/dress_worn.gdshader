shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The same for what somebody has won there and put on: it thins out in front of the lens with the rest of the body. And for the few things of the city that are right in front of a lens at the moment (DressLens).
#define WORN
#include "res://shaders/near.gdshaderinc"
#include "res://shaders/dress_common.gdshaderinc"
#include "res://shaders/dress_things.gdshaderinc"
