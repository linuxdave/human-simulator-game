shader_type spatial;
render_mode cull_disabled, depth_draw_always, specular_schlick_ggx;
// The pond of the great park: green and quiet, clear at its edge. What it mirrors low down is the trees round it, not the bright haze over the sea.
#include "snow_common.gdshaderinc"
global uniform float daylight;
global uniform float lights_on;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripple_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ripple_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 body : source_color = vec3(0.13, 0.27, 0.21);
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float eye_depth(vec2 uv, mat4 inv) { float z = textureLod(depth_tex, uv, 0.0).r; vec4 q = inv * vec4(uv * 2.0 - 1.0, z, 1.0); return -q.z / q.w; }
void fragment() {
	float d = length(VERTEX), calm = mix(0.115, 0.030, smoothstep(4.0, 70.0, d)); vec2 p = at.xz; vec2 r = texture(ripple_a, p * 0.10 + TIME * vec2(0.012, 0.008)).xy + texture(ripple_b, p * 0.34 - TIME * vec2(0.015, 0.019)).xy - 1.0;
	vec3 w = normalize(vec3(r.x * calm, 1.0, r.y * calm)), n = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz); float mine = -VERTEX.z; vec2 rim = min(SCREEN_UV, 1.0 - SCREEN_UV), bent = SCREEN_UV + r * 0.020 / (1.0 + mine * 0.08) * smoothstep(0.0, 0.06, min(rim.x, rim.y)); float behind = eye_depth(bent, INV_PROJECTION_MATRIX);
	if (behind < mine) { bent = SCREEN_UV; behind = eye_depth(bent, INV_PROJECTION_MATRIX); }
	float through = max(behind - mine, 0.0), murk = 1.0 - exp(-through * 1.15); vec3 seen = textureLod(screen, bent, 0.0).rgb * exp(-through * vec3(1.5, 0.75, 1.1));
	float lace = texture(foam_map, p * 0.31 + TIME * 0.006).r, dust = smoothstep(0.62, 0.80, texture(foam_map, p * 0.045).r * 0.6 + lace * 0.4) * smoothstep(1.6, 0.4, through) * 0.55;		// pollen and small leaves drift to the edge
	vec3 mirror = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz; float high = mirror.y / max(length(mirror.xz), 0.02), turn = atan(mirror.z, mirror.x), crowns = 0.20 + 0.16 * sn_noise(vec2(turn * 5.0, 3.0) + p * 0.02) + 0.07 * sn_noise(vec2(turn * 23.0, high * 9.0) + p * 0.05), trees = smoothstep(crowns + 0.07, crowns - 0.05, high);
	float leaf = sn_noise(vec2(turn * 40.0, high * 30.0) + p * 0.1); RADIANCE = vec4(mix(vec3(0.020, 0.034, 0.016), vec3(0.085, 0.115, 0.045), leaf * smoothstep(0.0, crowns, high)) * mix(0.03, 1.5, daylight), trees * 0.94);
	ALBEDO = mix(body * murk * 0.55, vec3(0.24, 0.26, 0.10), dust); EMISSION = seen * (1.0 - murk) * (1.0 - dust); NORMAL = FRONT_FACING ? n : -n; ROUGHNESS = mix(0.06, 0.7, dust); SPECULAR = 0.45;
}
