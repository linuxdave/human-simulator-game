shader_type spatial;
#include "res://shaders/near.gdshaderinc"
// The gnome's hat: blue, with diagonal green stripes that wind upwards.
uniform vec3 blue : source_color = vec3(0.06, 0.24, 0.85);
uniform vec3 green : source_color = vec3(0.12, 0.66, 0.18);
void fragment() { if (too_near(VERTEX, FRAGCOORD.xy, 0.5, 1.0)) discard; float s = fract(UV.x * 3.0 + UV.y * 5.2), px = fwidth(UV.y) * 5.2 + 0.002; float k = smoothstep(0.62 - px, 0.62 + px, s) * smoothstep(1.0, 1.0 - px * 2.0, s); ALBEDO = mix(blue, green, k); ROUGHNESS = 0.36; CLEARCOAT = 0.6; CLEARCOAT_ROUGHNESS = 0.15; }
