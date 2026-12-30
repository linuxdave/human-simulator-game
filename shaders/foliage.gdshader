shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// Leaves, needles, ferns, ivy and hedges: cut out, lit through from behind, and moved by the wind.
#include "snow_common.gdshaderinc"
global uniform vec4 shaken;		// (crash) a tree that something has just been driven into: where it stands (x, z), when, and how hard
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float cut = 0.4;
uniform float rough = 0.62;
uniform float glow_through = 0.34;
uniform float sway = 1.0;
uniform float flutter = 1.0;
uniform bool painted = false;		// the mesh carries its own wind weights and shade in its vertex colours
uniform bool bumpy = false;
uniform vec3 tone : source_color = vec3(0.78, 0.84, 0.72);		// what painted leaves are multiplied by
uniform bool varied = false;		// a crowd of copies, each with its own tint
varying vec4 paint; varying vec3 shade_tint;
float n2(vec2 p) { return sin(p.x) * sin(p.y); }
void vertex() {
	paint = painted ? COLOR : vec4(0.35, 0.5, 0.5, 1.0); vec3 o = MODEL_MATRIX[3].xyz, w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = TIME;
	vec2 dir = vec2(0.87, 0.49); float slow = sin(t * 0.9 + dot(o.xz, vec2(0.11, 0.07))) * 0.6 + 0.6 + sin(t * 2.1 + o.x) * 0.25; vec3 push = vec3(dir.x, 0.0, dir.y) * slow * paint.r * paint.r * 0.16 * sway;
	float ph = paint.g * 37.0 + dot(w, vec3(0.7, 1.1, 0.6)); push += vec3(sin(t * 4.3 + ph), sin(t * 5.1 + ph * 1.3) * 0.7, cos(t * 4.7 + ph)) * 0.030 * paint.b * flutter;
	if (shaken.w > 0.0) { vec2 off = o.xz - shaken.xy; float hit = shaken.w * smoothstep(2.6, 0.8, length(off)) * (0.35 + paint.r); push += vec3(sin(shaken.z * 23.0 + ph * 0.25), 0.45 * cos(shaken.z * 27.0 + ph * 0.3), cos(shaken.z * 21.0 + ph * 0.2)) * 0.20 * hit; }
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w + push, 1.0)).xyz;
	float c = varied ? INSTANCE_CUSTOM.x : 0.0; shade_tint = c > 0.0 ? mix(vec3(1.0), vec3(1.42, 0.98, 0.42), c) : mix(vec3(1.0), vec3(0.72, 0.94, 0.72), -c);
}
void fragment() {
	float near = smoothstep(0.7, 2.9, -VERTEX.z); if (near < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > near) discard;		// leaves right in front of the lens melt away
	vec4 c = texture(albedo_map, UV); vec3 leaf = c.rgb * tint * shade_tint; if (painted) leaf = mix(vec3(dot(leaf, vec3(0.3, 0.6, 0.1))), leaf, 1.12) * tone; ALBEDO = leaf; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = cut; ROUGHNESS = rough; SPECULAR = 0.3; AO = paint.a; AO_LIGHT_AFFECT = 0.35;
	if (bumpy) { NORMAL_MAP = texture(normal_map, UV).xyz; }
	if (!FRONT_FACING && painted) NORMAL = -NORMAL;		// a crown of leaves is lit as one round thing, whichever way each leaf turns
	float white = 0.0; if (snow > 0.01) { vec3 way = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; white = snow_by((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, way.y, smoothstep(20.0, 60.0, -VERTEX.z), 0.82) * 0.88; ALBEDO = mix(leaf, vec3(0.62, 0.67, 0.76), white); }
	BACKLIGHT = leaf * glow_through * paint.a * (1.0 - white);
}
