shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The same for what somebody has found there and put on: it thins out in front of the lens with the rest of the body, the landfill itself does not.
#define WORN
#include "res://shaders/near.gdshaderinc"
#include "res://shaders/dump_common.gdshaderinc"
