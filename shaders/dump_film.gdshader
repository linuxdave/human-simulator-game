shader_type spatial;
render_mode depth_draw_never;
// What is left on somebody who has been swimming in it. It wears off in patches, or comes off at once under the shower.
uniform float dirt = 1.0;
uniform vec3 tone : source_color = vec3(0.30, 0.19, 0.08);
uniform vec3 light_tone : source_color = vec3(0.50, 0.36, 0.18);
varying vec3 rest;
#include "res://shaders/snow_common.gdshaderinc"
#include "res://shaders/near.gdshaderinc"
void vertex() { rest = vec3(UV * 14.0, UV2.x * 3.0); VERTEX += NORMAL * 0.006; }
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 0.5, 1.0)) discard;		// what it lies on is gone there as well
	float a = sn_noise(rest.xy) * 0.6 + sn_noise(rest.yx * 2.7 + 9.0) * 0.4, line = 1.0 - dirt * 0.53, on = smoothstep(line, line + 0.035, a); if (on < 0.02) discard;
	float d = sn_noise(rest.xy * 5.0); ALBEDO = mix(tone, light_tone, d * 0.55 + (1.0 - smoothstep(line, line + 0.12, a)) * 0.35); ROUGHNESS = 0.22; SPECULAR = 0.6; ALPHA = on * 0.97;
}
