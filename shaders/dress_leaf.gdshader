shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Leaves, petals, fringes and nets: cut out along their edges, lit through from behind.
#include "res://shaders/near.gdshaderinc"
#include "res://shaders/dress_common.gdshaderinc"
#include "res://shaders/dress_leaves.gdshaderinc"
