shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley;
// What blows and fire leave on anything, laid over whatever it is made of: scratches down to the metal, soot round the engine, and in the end nothing but coal and rust.
#include "res://shaders/clouds.gdshaderinc"
uniform float harm = 0.0;
uniform float burnt = 0.0;
varying vec3 at; varying vec3 face;
void vertex() { at = VERTEX; face = NORMAL; }
void fragment() {
	float a = cn3(at * 6.0), b = cn3(at * 17.0 + 7.0), f = a * 0.65 + b * 0.35; float line = cn3(vec3(at.z * 1.4, at.y * 46.0, at.x * 7.0)) * 0.7 + cn3(vec3(at.z * 4.0, at.y * 95.0, 3.0)) * 0.3;
	float scratch = smoothstep(0.90 - harm * 0.24, 0.93 - harm * 0.24, line) * smoothstep(0.35, 0.60, cn3(at * vec3(1.6, 2.2, 1.1)) + harm * 0.22) * smoothstep(0.05, 0.25, harm); float soot = smoothstep(0.35, 1.0, harm) * smoothstep(0.62, 0.86, cn3(at * 1.3 + 2.0) * 0.6 + f * 0.4 + harm * 0.16);
	vec3 coal = mix(vec3(0.015, 0.014, 0.013), vec3(0.036, 0.031, 0.028), f); coal = mix(coal, vec3(0.085, 0.041, 0.022), burnt * smoothstep(0.50, 0.86, cn3(at * 2.2 + 3.0) * 0.75 + b * 0.25) * 0.8); coal = mix(coal, vec3(0.12, 0.112, 0.104), burnt * smoothstep(0.45, 1.0, face.y) * smoothstep(0.42, 0.80, cn3(at * 3.6 + 11.0) * 0.7 + b * 0.3) * 0.7);
	float black = max(soot * 0.8, burnt * 0.97); ALBEDO = mix(vec3(0.50, 0.50, 0.51), coal, black); METALLIC = scratch * (1.0 - black) * 0.85; ROUGHNESS = mix(0.42, 0.95, black); SPECULAR = mix(0.5, 0.15, black); ALPHA = max(scratch, black);
}
