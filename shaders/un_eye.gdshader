shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// A glass eye that looks along its own +z: yellowed white with a few fine veins, threads in the iris, and a wet shine that never moves.
#include "res://shaders/un_common.gdshaderinc"
uniform vec3 iris : source_color = vec3(0.30, 0.46, 0.60);
uniform vec3 white : source_color = vec3(0.86, 0.80, 0.68);
uniform float wide = 0.62;		// how wide the iris is
instance uniform float pupil = 0.36;
instance uniform float shine = 0.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 d = normalize(at); float r = acos(clamp(d.z, -1.0, 1.0)), a = atan(d.y, d.x), px = fwidth(r) * 1.2 + 0.004, t = r / wide; float thread = un_noise(vec2(a * 9.0 + 40.0, t * 1.5)) * 0.6 + un_noise(vec2(a * 26.0 + 90.0, t * 2.5)) * 0.4;
	vec3 k = iris * mix(0.45, 1.65, thread) * mix(1.35, 0.75, smoothstep(0.35, 1.0, t)); k = mix(k, iris.bgr * vec3(1.3, 0.9, 0.5) * mix(0.7, 1.4, thread), smoothstep(pupil + 0.26, pupil + 0.02, t) * 0.65); k *= 1.0 - 0.78 * smoothstep(0.80, 0.99, t); k *= smoothstep(pupil - px / wide, pupil + px / wide + 0.03, t);
	float vein = pow(1.0 - abs(un_noise(vec2(a * 5.0 + 7.0, r * 3.2)) * 2.0 - 1.0), 16.0) * smoothstep(0.9, 1.5, r) + pow(1.0 - abs(un_noise(vec2(a * 11.0 + 3.0, r * 5.0 + 9.0)) * 2.0 - 1.0), 20.0) * smoothstep(1.0, 1.7, r) * 0.7; vec3 w = mix(white * (0.92 + 0.12 * un_noise(d.xy * 9.0)), vec3(0.62, 0.20, 0.16), clamp(vein, 0.0, 1.0) * 0.55); w = mix(w, vec3(0.70, 0.42, 0.36), smoothstep(1.2, 1.7, r) * 0.45);
	float in_ = 1.0 - smoothstep(1.0 - px / wide, 1.0 + px / wide + 0.05, t); ALBEDO = mix(w, k, in_); ROUGHNESS = mix(0.24, 0.10, in_); SPECULAR = 0.5; CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.03; BACKLIGHT = vec3(0.10, 0.07, 0.05) * (1.0 - in_); EMISSION = k * in_ * shine;
}
