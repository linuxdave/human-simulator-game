shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The small things of the landfill, when they have come out of a bin in New Nibbling (Rumble): there are street lamps there.
#define WORN
#define LAMPS
#include "res://shaders/near.gdshaderinc"
#include "res://shaders/city_lamps.gdshaderinc"
global uniform float lights_on;
#include "res://shaders/dump_common.gdshaderinc"
