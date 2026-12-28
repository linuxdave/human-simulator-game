shader_type spatial;
#include "res://shaders/near.gdshaderinc"
render_mode cull_disabled;
// Cotton with a woven surface. Kind 1: a plain top with a stitched hem. Kind 2: shorts with a blue striped edge. Kind 3: cow, zebra, tiger or giraffe, from a picture of one. Kind 4: a sailor's stripes.
uniform vec3 base : source_color = vec3(0.7, 0.05, 0.05);
uniform vec3 trim : source_color = vec3(0.1, 0.2, 0.9);
uniform int kind = 1;
uniform vec3 photo_dye : source_color = vec3(1.0);
uniform float photo_dye_strength = 0.0;
uniform sampler2D hide : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 rect = vec4(0.306, 0.115, 0.272, 0.200);		// the part of the coat that is used
uniform vec2 fit = vec2(0.47, 1.05);
varying vec3 vc;
void vertex() { vc = COLOR.rgb; }
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 0.5, 1.0)) discard;
	vec2 p = vec2(UV.x * 0.62, UV.y); vec2 w = p * 520.0; float far = clamp(1.0 - fwidth(p.y) * 420.0, 0.0, 1.0); vec2 t = vec2(sin(w.x * 6.2832), sin(w.y * 6.2832)) * 0.22 * far; vec3 c = base * (0.92 + 0.16 * fract(sin(dot(floor(w * 0.5), vec2(12.9, 78.2))) * 43758.5)); float leg = vc.r;
	if (kind == 2) { float edge = 1.0 - smoothstep(0.0600, 0.0615, p.y), bar = smoothstep(0.42, 0.46, abs(fract((UV.x * 14.0) + p.y * 9.0) - 0.5) * 2.0); vec3 stripe = mix(base * 1.7 + 0.06, trim, bar); c = mix(c, stripe, edge * leg); c = mix(c, trim, leg * (1.0 - smoothstep(0.0045, 0.0060, abs(p.y - 0.066)))); c = mix(c, trim, leg * (1.0 - smoothstep(0.0045, 0.0060, abs(p.y - 0.004)))); }
	else if (kind == 3) { vec2 q = abs(fract(vec2(UV.x, UV.y) * fit + vec2(0.08, 0.07)) * 2.0 - 1.0); c = texture(hide, rect.xy + q * rect.zw).rgb * (0.96 + 0.08 * c / max(base, 0.01)); c = mix(c, c * photo_dye * 0.76 + photo_dye * 0.24, photo_dye_strength); }
	else if (kind == 4) { float s = fract(p.y * 13.0 + 0.2); c = mix(c, trim, smoothstep(0.52, 0.54, s) * (1.0 - smoothstep(0.98, 1.0, s))); }
	else if (kind == 5) { // Offset dots on a woven knit.
		vec2 spot = vec2(UV.x * 12.0, p.y * 14.0); spot.x += floor(spot.y) * 0.5;
		float d = length(fract(spot) - 0.5); c = mix(c, trim, 1.0 - smoothstep(0.20, 0.24, d));
	}
	else if (kind == 6) { // Woven checks, gentle diagonal detail.
		float xx = step(0.5, fract(UV.x * 11.0)), yy = step(0.5, fract(p.y * 14.0));
		c = mix(c, trim, 0.28 * xx + 0.28 * yy + 0.35 * xx * yy);
	}
	else if (kind == 7) { // Denim with an outer seam and stitched hem.
		float seam = 1.0 - smoothstep(0.009, 0.014, abs(fract(UV.x + 0.5) - 0.5));
		float hem = 1.0 - smoothstep(0.005, 0.009, abs(p.y - 0.018));
		c = mix(c, trim, max(seam, hem) * 0.70);
	}
	else if (kind == 8) { // Four broad festive stripes, all recolorable.
		float s = fract(p.y * 8.0); c = mix(base, trim, smoothstep(0.20, 0.35, s) * (1.0 - smoothstep(0.72, 0.87, s)));
	}
	else { float hem = 1.0 - smoothstep(0.0010, 0.0022, abs(p.y - 0.020)); c = mix(c, trim, hem * step(0.35, fract(UV.x * 90.0)) * 0.85); c = mix(c, base * 0.78, 1.0 - smoothstep(0.0, 0.012, p.y)); }
	ALBEDO = c; ROUGHNESS = 0.88; SPECULAR = 0.22; NORMAL = normalize(NORMAL + (TANGENT * t.x + BINORMAL * t.y) * 0.35); RIM = 0.28; RIM_TINT = 0.75;
}
