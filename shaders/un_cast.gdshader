shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Everything in The Unplace that was modelled by hand: latex skins, coats, hats, marzipan cliffs. Every corner of it names its page of the book (UV.x) and how dull it is (UV.y); its own colour is in COLOR.rgb, how open it is in COLOR.a.
// A face opens its mouth by itself: UV2.x says how much a corner goes along with the jaw, UV2.y how much it goes along with a breath.
#include "res://shaders/un_common.gdshaderinc"
uniform float tile = 0.6;		// metres of its own that one page covers
uniform float deep = 1.0;
uniform vec3 hinge = vec3(0.0);
uniform float jaw = 0.42;
uniform float swell = 0.0;		// how far a breath lifts it
uniform float latex = 0.0;		// lit through a little, and slightly shiny
uniform float clear_of = 0.5;	// metres from the lens at which it melts away
// The night, which is a blanket: where its stars are sewn on (x, z), how large they are and how far they are turned. One can stand on them, so their edges are drawn here and not modelled.
uniform vec4 star[20];
uniform int stars = 0;
uniform vec3 star_dye = vec3(0.90, 0.66, 0.26);
uniform float star_page = 6.0;
instance uniform float open = 0.0;
instance uniform float breath = 0.0;
instance uniform vec3 dye : source_color = vec3(1.0);
varying vec3 at; varying vec3 up; varying flat vec2 page;
void vertex() {
	at = VERTEX; up = NORMAL; page = UV; float a = UV2.x * open * jaw, cs = cos(a), sn = sin(a); vec3 q = VERTEX - hinge, n = NORMAL;
	if (a > 0.0001) { VERTEX = hinge + vec3(q.x, q.y * cs - q.z * sn, q.y * sn + q.z * cs); NORMAL = vec3(n.x, n.y * cs - n.z * sn, n.y * sn + n.z * cs); }
	VERTEX += NORMAL * UV2.y * breath * swell;
}
float point_(vec2 p, vec4 s) { float cs = cos(s.w), sn = sin(s.w); vec2 q = p - s.xy; q = vec2(q.x * cs + q.y * sn, q.y * cs - q.x * sn); float b = abs(fract(atan(q.x, q.y) / (TAU / 5.0)) - 0.5) * 2.0; return (length(q) - s.z * (0.46 + 0.54 * pow(b, 1.35))) * 0.62; }
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, clear_of, clear_of * 2.0)) discard;
	float leaf = round(page.x), sewn = 0.0, rim = 1.0, thread = 0.0; vec3 own = COLOR.rgb, tip = vec3(0.0);
	vec2 step_ = fwidth(at.xz);
	if (stars > 0 && up.y > 0.15 && leaf > 11.5 && leaf < 12.5) {
		float d = 9.0; int who = 0; for (int i = 0; i < stars; i++) if (distance(at.xz, star[i].xy) < star[i].z + 0.06) { float e = point_(at.xz, star[i]); if (e < d) { d = e; who = i; } }
		if (d < 0.05) {
			vec2 g = vec2(point_(at.xz + vec2(0.004, 0.0), star[who]), point_(at.xz + vec2(0.0, 0.004), star[who])) - d; g = g / max(length(g), 1e-5); float px = max(length(step_) * 0.45, 0.0004); sewn = 1.0 - smoothstep(-px, px, d);
			float along = abs(fract(length(at.xz - star[who].xy) / 0.036) - 0.5); thread = smoothstep(0.17 + px * 9.0, 0.13, along) * smoothstep(0.0165 + px, 0.0135, abs(d + 0.003)) * smoothstep(0.012, 0.004, px);
			tip = vec3(g.x, 0.0, g.y) * (sewn * 0.85 * smoothstep(-0.032, -0.002, d) - (1.0 - sewn) * 0.45 * smoothstep(0.030, 0.002, d)) + vec3(g.y, 0.0, -g.x) * thread * 2.2 * (fract(length(at.xz - star[who].xy) / 0.036) - 0.5);
			rim = mix(1.0, 0.52, smoothstep(0.026, 0.0, abs(d + 0.002)) * (1.0 - thread)); if (sewn > 0.5) { leaf = star_page; }
			own = mix(own, star_dye * (0.55 + 0.45 * COLOR.a), sewn); own = mix(own, vec3(0.80, 0.70, 0.50), thread) * rim;
		}
	}
	vec4 c; vec2 s; vec3 n, flat_ = normalize(up); laid(at / tile, flat_, leaf, deep, c, s, n); n = normalize(n + tip); vec3 k = own * c.rgb * 2.0 * dye; mat3 m = mat3(VIEW_MATRIX) * turned(MODEL_MATRIX);
	NORMAL = normalize(NORMAL + m * (n - flat_)); float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0), nap = NAP[int(leaf)], skin = latex * step(page.x, 0.5);
	ALBEDO = min(k * (0.62 + 0.38 * s.y) + (k * 0.75 + 0.03) * edge * nap, vec3(1.0)); ROUGHNESS = clamp(s.x * page.y, 0.08, 1.0); SPECULAR = mix(0.5, 0.18, nap);
	BACKLIGHT = k * mix(0.05, 0.26, skin) * vec3(1.0, 0.62, 0.55); CLEARCOAT = 0.22 * skin; CLEARCOAT_ROUGHNESS = 0.42; AO = COLOR.a * mix(1.0, s.y, 0.6); AO_LIGHT_AFFECT = 0.40;
}
