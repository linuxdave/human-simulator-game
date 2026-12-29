shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Scanned furniture, china, stone and wood. In The Unplace it may have been dyed, it may be as large as a house, and moss may have settled on it.
#include "res://shaders/un_common.gdshaderinc"
uniform sampler2D skin_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;		// alpha: how open it is
uniform sampler2D skin_surface : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;		// how dull, its slope up, how much metal, its slope sideways
uniform vec3 wash : source_color = vec3(1.0);
uniform float grey = 0.0;		// how much of its own colour goes before it is dyed
uniform float lift = 1.0;
uniform float page = 0.0;		// for the very large ones: threads or grain from the book, so that one can stand right in front of them ...
uniform float tile = 0.0;		// ... one page every so many metres of its own; 0 for none
uniform float moss = 0.0;
uniform vec3 moss_tone : source_color = vec3(0.40, 0.62, 0.52);
uniform float dull = 1.0;
uniform float clear_of = 0.5;
instance uniform vec3 dye : source_color = vec3(1.0);
varying vec3 at; varying vec3 up; varying vec3 way;
void vertex() { at = VERTEX; up = NORMAL; way = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, clear_of, clear_of * 2.0)) discard;
	vec4 c = texture(skin_color, UV), s = texture(skin_surface, UV); vec3 k = c.rgb; float l = dot(k, vec3(0.2126, 0.7152, 0.0722)); k = mix(k, vec3(l), grey) * lift * wash * dye; float rough = s.r, open = c.a, metal = s.b, nap = 0.0; vec3 more = vec3(0.0);
	if (tile > 0.0) { vec4 d; vec2 e; vec3 n, f = normalize(up); laid(at / tile, f, page, 0.8, d, e, n); k *= mix(vec3(1.0), d.rgb * 2.0, 0.75); rough = mix(rough, rough * e.x * 1.5, 0.5); open *= mix(1.0, e.y, 0.5); more = n - f; nap = NAP[int(page)] * 0.7; }
	if (moss > 0.0) { vec4 d; vec2 e; vec3 n, f = normalize(up); float big = un_noise(at.xz * 7.0 + at.y * 5.0); laid(at / max(tile, 0.12) * 0.7, f, 14.0, 1.1, d, e, n); float g = smoothstep(0.42, 0.60, way.y * 0.62 + big * 0.42 + (1.0 - c.a) * 0.5 + d.a * 0.22 - 0.62 + moss * 0.6); k = mix(k, moss_tone * d.rgb * 2.0, g); rough = mix(rough, 0.95, g); metal *= 1.0 - g; more = mix(more, n - f, g); nap = mix(nap, 0.5, g); }
	NORMAL_MAP = vec3(s.a, s.g, 1.0); NORMAL_MAP_DEPTH = 1.0; NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * turned(MODEL_MATRIX) * more); float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = min(k * (0.62 + 0.38 * open) + k * edge * nap * 0.7, vec3(1.0)); ROUGHNESS = clamp(rough * dull, 0.06, 1.0); METALLIC = metal; SPECULAR = mix(0.5, 0.2, nap); AO = open; AO_LIGHT_AFFECT = 0.40;
}
