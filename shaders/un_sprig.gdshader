shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Clipped box: thousands of small twigs with five leaves each, on whatever the hedge has been cut into. Every one has a green of its own, and the tips are new.
#include "res://shaders/un_common.gdshaderinc"
uniform float reach = 90.0;
varying vec3 tone; varying float open;
void vertex() { vec3 o = (MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz; VERTEX *= smoothstep(reach, reach * 0.8, distance(o, CAMERA_POSITION_WORLD)); float r = INSTANCE_CUSTOM.r, r2 = INSTANCE_CUSTOM.g; open = mix(0.35, 1.0, smoothstep(0.0, 1.0, VERTEX.y)); VERTEX.xz += VERTEX.y * 0.05 * vec2(sin(TIME * 0.9 + r * 40.0), cos(TIME * 0.8 + r2 * 40.0)); tone = mix(vec3(0.040, 0.115, 0.045), vec3(0.115, 0.215, 0.050), r) * mix(0.7, 1.25, r2); tone = mix(tone, vec3(0.26, 0.36, 0.09), smoothstep(0.86, 1.0, r2) * 0.7); NORMAL = normalize(mix(NORMAL, vec3(0, 1, 0), 0.45)); }
void fragment() { if (too_near(VERTEX, FRAGCOORD.xy, 0.25, 0.6)) discard; float rib = smoothstep(0.10, 0.02, abs(UV.x)) * 0.35; vec3 k = tone * (0.75 + 0.5 * UV.y) * (1.0 + rib); if (!FRONT_FACING) { NORMAL = -NORMAL; k *= vec3(1.15, 1.10, 0.95); } ALBEDO = k * open; ROUGHNESS = mix(0.36, 0.55, rib); SPECULAR = 0.45; BACKLIGHT = k * vec3(1.1, 1.0, 0.5); AO = open; AO_LIGHT_AFFECT = 0.4; }
