shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley;
// Scanned leaves, dyed in the colours of The Unplace: lit through from behind, nodding slowly, and gone where they would be too small to see.
#include "res://shaders/un_common.gdshaderinc"
uniform sampler2D skin_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_surface : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 wash : source_color = vec3(1.0);
uniform vec3 other : source_color = vec3(1.0);		// every plant is somewhere between the two
uniform float grey = 0.0;
uniform float lift = 1.0;
uniform float sway = 0.05;		// how far its top goes, for each metre of height
uniform float reach = 0.0;		// farther away than this there is none
uniform float through = 0.75;
instance uniform float kind = 0.0;
varying vec3 tone;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float size = length(MODEL_MATRIX[1].xyz), h = max(VERTEX.y, 0.0); if (reach > 0.0) VERTEX *= smoothstep(reach, reach * 0.80, distance(o, CAMERA_POSITION_WORLD));
	float a = TIME * 0.55 + dot(o.xz, vec2(0.13, 0.09)), b = TIME * 1.25 + dot(VERTEX, vec3(2.1, 1.3, 1.7)) + o.x; vec3 go = vec3(sin(a) + 0.35 * sin(b), 0.0, cos(a * 0.8) + 0.35 * cos(b * 1.1)) * sway * h * h / (h + 0.4); VERTEX += go * transpose(turned(MODEL_MATRIX)); tone = mix(wash, other, kind);
}
void fragment() {
	float near = smoothstep(0.6, 1.8, -VERTEX.z); if (near < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > near) discard;
	vec4 c = texture(skin_color, UV), s = texture(skin_surface, UV); float l = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722)); vec3 k = min(mix(c.rgb, vec3(l), grey) * lift * tone, vec3(1.0)); ALBEDO = k; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.4; NORMAL_MAP = vec3(s.a, s.g, 1.0); ROUGHNESS = clamp(s.r, 0.25, 1.0); SPECULAR = 0.35; BACKLIGHT = k * through;
}
