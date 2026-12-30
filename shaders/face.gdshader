shader_type spatial;
#include "res://shaders/near.gdshaderinc"
// A round pale face drawn as crisp shapes: two blue dots, a very big blue smile, and a mouth that opens for the tongue.
uniform vec3 skin : source_color = vec3(0.93, 0.80, 0.71);
uniform vec3 ink : source_color = vec3(0.05, 0.22, 0.90);
uniform float open = 0.0;
uniform float blink = 0.0;
uniform vec2 look = vec2(0.0);
uniform float dizzy = 0.0;		// 1: whoever has just come down very hard has spirals for eyes (ThrownClear)
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
varying float ahead;		// how far forward on the head this is: nothing is drawn on the back, where the picture meets itself
void vertex() { ahead = VERTEX.z; }
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 0.5, 1.0)) discard;
	vec2 p = vec2(UV.x * 6.2832 * 0.250, UV.y - 1.505); float px = fwidth(UV.y) * 1.2 + 0.0004; vec2 e = vec2(abs(p.x) - 0.088, p.y - 0.040) - vec2(look.x * 0.016 * sign(p.x), -look.y * 0.020); e.y /= mix(1.0, 0.10, blink);
	float eye = 1.0 - smoothstep(-px, px, (length(e / vec2(0.027, 0.036)) - 1.0) * 0.027);
	if (dizzy > 0.001) { vec2 q = vec2(abs(p.x) - 0.092, p.y - 0.040); float d = length(q), turn = atan(q.y, q.x) * sign(p.x), wind = abs(fract((d / 0.0225) - turn / 6.2832 + TIME * 0.9) - 0.5) * 0.0225; float curl = (1.0 - smoothstep(-px, px, wind - 0.0048)) * (1.0 - smoothstep(-px, px, d - 0.056)); eye = mix(eye, curl, smoothstep(0.35, 0.65, dizzy)); }
	vec2 m = p - vec2(0.0, 0.052); float a = atan(m.x, -m.y), r = length(m * vec2(0.96, 1.0)); float arc = max(abs(r - 0.142) - 0.0115, (abs(a) - 1.13) * 0.142); vec2 end = vec2(sin(1.13), -cos(1.13)) * 0.142; arc = min(arc, length(vec2(abs(m.x), m.y) - end) - 0.0165); float smile = 1.0 - smoothstep(-px, px, arc);
	float lip = mix(-0.135, -0.022, open), hole = max(r - 0.140, m.y - lip); hole = max(hole, (abs(a) - 1.13) * 0.142); float gap = (1.0 - smoothstep(-px, px, hole)) * step(0.02, open); float edge = (1.0 - smoothstep(-px, px, max(abs(m.y - lip) - 0.009, max(r - 0.142, (abs(a) - 1.2) * 0.142)))) * step(0.02, open);
	float front = step(0.02, ahead); smile *= front; eye *= front; gap *= front; edge *= front; float cheek = front * exp(-dot((vec2(abs(p.x) - 0.172, p.y + 0.020)) / 0.034, (vec2(abs(p.x) - 0.172, p.y + 0.020)) / 0.034)); vec3 c = mix(skin, skin * vec3(1.0, 0.70, 0.66), cheek * 0.55); c = mix(c, vec3(0.20, 0.015, 0.035), gap); c = mix(c, ink, max(smile, max(eye, edge)));
	ALBEDO = c; ROUGHNESS = mix(0.46, 0.10, eye); SPECULAR = 0.5; CLEARCOAT = mix(0.30, 1.0, eye); CLEARCOAT_ROUGHNESS = mix(0.28, 0.05, eye); RIM = 0.20; RIM_TINT = 0.7;
}
