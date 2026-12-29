shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// The Milk. It is thick, it is lukewarm, somebody has put strawberry in it, it has a skin that wrinkles near the shore, and very large slow swells go through it. The painted sky lies in it upside down.
#include "res://shaders/un_ground_common.gdshaderinc"
#include "res://shaders/un_far.gdshaderinc"
uniform vec4 foot[12];		// what stands in it: x, z, how wide
uniform vec4 ring[8];		// where something has just fallen in: x, z, seconds ago, how large
varying vec2 at; varying float lift;
float swell(vec2 p, float t) { return 0.17 * sin(p.x * 0.19 + p.y * 0.06 + t * 0.50 + 1.4 * un_noise(p * 0.045)) + 0.15 * sin(p.y * 0.25 - t * 0.43 + 1.3 + 1.8 * un_noise(p * 0.06 + 5.0)) + 0.060 * sin((p.x + p.y) * 0.52 + t * 0.8) + 0.035 * sin((p.x - p.y * 1.4) * 0.9 - t * 0.9); }
float rings(vec2 p) { float h = 0.0; for (int i = 0; i < 8; i++) if (ring[i].w > 0.0) { float l = distance(p, ring[i].xy), a = ring[i].z, front = a * 2.4; h += ring[i].w * 0.16 * sin((l - front) * 3.2) * exp(-abs(l - front) * 0.8) * exp(-a * 0.55) * smoothstep(0.0, 0.25, a); } return h; }
float round_feet(vec2 p, float t) { float h = 0.0; for (int i = 0; i < 12; i++) if (foot[i].z > 0.0) { float l = distance(p, foot[i].xy) - foot[i].z; if (l > -1.0 && l < 16.0) h += 0.034 * sin(l * 2.5 - t * 1.1 + float(i)) * exp(-max(l, 0.0) * 0.24) * smoothstep(16.0, 10.0, l); } return h; }
float wave_at(vec2 p) { float deep = -4.0 - land_at(p); return (swell(p, TIME) * smoothstep(-0.1, 2.5, deep) + round_feet(p, TIME) + rings(p)); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - middle.xz; lift = wave_at(at); VERTEX.y += lift; NORMAL = vec3(0, 1, 0); }
void fragment() {
	vec2 p = at; float deep = -4.0 - land_at(p), d = length(VERTEX), e = 0.12; vec3 n = vec3(wave_at(p - vec2(e, 0)) - wave_at(p + vec2(e, 0)), 2.0 * e, wave_at(p - vec2(0, e)) - wave_at(p + vec2(0, e)));
	float shore = smoothstep(2.4, 0.1, deep), w = un_noise(p * vec2(1.1, 2.6) + un_noise(p * 0.5) * 3.0 + TIME * 0.03), w2 = un_noise(p * vec2(1.1, 2.6) + vec2(0.12, 0.0) + un_noise(p * 0.5) * 3.0 + TIME * 0.03), near = 1.0 - smoothstep(20.0, 70.0, d); n.x += (w - w2) * 2.4 * shore * near * e; n.z += (un_noise(p * 0.7 + TIME * 0.06) - un_noise(p * 0.7 + vec2(0.0, 0.2) + TIME * 0.06)) * 0.30 * near * e; n = normalize(n);
	vec3 k = mix(vec3(0.62, 0.62, 0.65), vec3(0.72, 0.64, 0.55), shore); k = mix(k, vec3(0.40, 0.45, 0.62), smoothstep(0.10, -0.32, lift) * 0.60); vec2 q = p * 0.050 + 2.2 * vec2(un_noise(p * 0.036 + TIME * 0.012), un_noise(p * 0.036 + 40.0 - TIME * 0.010)); float pink = un_noise(q * 1.5 + 1.1 * un_noise(q * 3.1)), vein = smoothstep(0.13, 0.0, abs(pink - 0.52)) * 0.45 + smoothstep(0.58, 0.80, pink) * 0.75; k = mix(k, vec3(0.70, 0.33, 0.38), vein * 0.75);
	float touch = 1.0; for (int i = 0; i < 12; i++) if (foot[i].z > 0.0) touch *= mix(0.62, 1.0, smoothstep(-0.2, 1.7, distance(p, foot[i].xy) - foot[i].z)); k *= touch;
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), back = reflect(way, n); back.y = abs(back.y); vec3 up = textureLod(far, far_uv(back), 1.0 + d * 0.012).rgb; up = mix(up, night(up, back), evening); float f = 0.045 + 0.90 * pow(1.0 - clamp(dot(-way, n), 0.0, 1.0), 4.0); k *= 1.0 - f;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0); ALBEDO = k; EMISSION = up * f * 0.92; ROUGHNESS = mix(0.10, 0.26, shore); SPECULAR = 0.24; BACKLIGHT = vec3(0.16, 0.12, 0.11); AO = 1.0;
}
