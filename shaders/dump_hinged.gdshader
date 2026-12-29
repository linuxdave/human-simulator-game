shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The same book as everything at the landfill (dump.gdshader), for what turns: the dirt lies on the thing and turns with it, not in the air it moves through.
#define HINGED
#include "res://shaders/dump_common.gdshaderinc"
