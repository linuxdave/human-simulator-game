// Everything that was built for the landfill: each triangle names its page in a picture book (UV2.x) and how dull it is (UV2.y). Its own colour is in COLOR.rgb, the shadow in its corners in COLOR.a.
#include "res://shaders/snow_common.gdshaderinc"
uniform sampler2DArray book_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray book_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dirt : hint_range(0.0, 1.0) = 0.55;
uniform vec3 mud : source_color = vec3(0.23, 0.165, 0.095);
varying vec3 at;
varying vec3 up;
#ifdef HINGED
varying vec3 there;
#else
#define there at
#endif

#ifdef RIDES
// What lies on a belt: carried along these places for ever, from the first to the last, where it drops off and begins again. INSTANCE_CUSTOM.x says how far along each one is.
uniform vec3 road[6];
uniform float pace = 0.9;
void vertex() {
	float all = 0.0; for (int i = 0; i < 5; i++) all += distance(road[i], road[i + 1]);
	float s = fract(TIME * pace / all + INSTANCE_CUSTOM.x), left = s * all; vec3 o = road[0]; for (int i = 0; i < 5; i++) { float l = distance(road[i], road[i + 1]); if (left > 0.0) o = mix(road[i], road[i + 1], clamp(left / max(l, 0.001), 0.0, 1.0)); left -= l; }
	mat3 m = mat3(MODEL_MATRIX); VERTEX = VERTEX * smoothstep(0.0, 0.03, s) * smoothstep(1.0, 0.985, s) + inverse(m) * (o + vec3(0.0, 0.0, INSTANCE_CUSTOM.y)); at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
#elif defined(HINGED)
void vertex() { at = VERTEX; there = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
#else
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
#endif

void fragment() {
#ifdef WORN
	if (too_near(VERTEX, FRAGCOORD.xy, 0.5, 1.0)) discard;
#endif
	vec3 k = vec3(UV, round(UV2.x)); vec4 s = texture(book_surface, k); vec3 c = texture(book_color, k).rgb * COLOR.rgb; float far = smoothstep(20.0, 60.0, -VERTEX.z);
	float n = mix(sn_noise(at.xz * 2.1 + at.y * 1.7) * 0.6 + sn_noise(at.zx * 7.3 + at.y * 5.0) * 0.4, 0.5, far * 0.7), grime = dirt * smoothstep(0.42, 0.9, n * 0.62 + (1.0 - COLOR.a) * 0.55 + clamp(up.y, 0.0, 1.0) * 0.10);
	c = mix(c, mud * (0.6 + 0.6 * n), grime * 0.75); float white = snow_on(there, up.y, far); c = mix(c, snow_tone(there), white);
	ALBEDO = c * (0.55 + 0.45 * COLOR.a); NORMAL_MAP = vec3(s.a, s.g, 1.0); NORMAL_MAP_DEPTH = mix(1.0, 0.45, white); ROUGHNESS = clamp(mix(s.r * UV2.y, 0.95, max(grime * 0.8, white)), 0.06, 1.0); METALLIC = s.b * (1.0 - max(grime, white)); SPECULAR = 0.45;
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.35;
#ifdef LAMPS		// out of a bin in the city (dump_loose.gdshader)
	if (lights_on > 0.0) EMISSION = c * lamps(at, normalize(up + vec3(0.0, 0.2, 0.0))) * lights_on;
#endif
}
