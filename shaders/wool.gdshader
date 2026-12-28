shader_type spatial;
#include "res://shaders/near.gdshaderinc"
render_mode depth_draw_opaque, cull_back;
// One layer of a fleece: short curls, thickest at the root. The mesh carries where each point is when the sheep stands still (UV2 and red), and how much wool grows there (green).
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float deep = 0.075;
instance uniform float layer = 0.5;
float h1(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void vertex() { VERTEX += NORMAL * deep * COLOR.g * layer; }
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 0.5, 1.0)) discard;
	vec3 rest = vec3(UV2, COLOR.r * 1.4), q = rest * 46.0; q += 0.55 * sin(q.yzx * 1.7 + layer * 2.4) + 0.30 * sin(q.zxy * 3.3); vec3 cell = floor(q), f = fract(q) - 0.5;
	float len = h1(cell), thick = 0.74 * sqrt(max(1.0 - layer / (0.55 + 0.45 * len), 0.0)); if (COLOR.g < 0.12 || length(f) > thick) discard;
	vec3 c = mix(vec3(0.80, 0.76, 0.68), texture(albedo_map, UV).rgb * 1.25, 0.35) * mix(0.86, 1.08, len); ALBEDO = c * mix(0.52, 1.05, layer); ROUGHNESS = 0.95; SPECULAR = 0.1; AO = mix(0.42, 1.0, layer); AO_LIGHT_AFFECT = 0.3; BACKLIGHT = c * 0.18 * layer; RIM = 0.15 * layer; RIM_TINT = 0.8;
}
