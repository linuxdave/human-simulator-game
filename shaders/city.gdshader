shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The houses, pavements and street things of the city: all of one material. Every corner point says what its face is made of (UV2.x: layer + 64 * whose colour) and in which colour.
#include "city_rooms.gdshaderinc"
#include "city_lamps.gdshaderinc"
uniform sampler2DArray skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray boards : source_color, filter_linear_mipmap_anisotropic, repeat_disable;		// what a shop is called, its picture, its prices, a bill: a layer for each trade
uniform sampler2DArray names : source_color, filter_linear_mipmap_anisotropic, repeat_disable;		// its three other names, one below the other (MuseNames)
uniform vec4 stuff[32];		// one over the average colour of the picture; how rough
uniform vec4 feel[32];		// metal, how deep the relief is
uniform float street = 3.39;
#include "city_shops.gdshaderinc"
// what a house is given: the colours of its walls, its stone, its woodwork and its awnings, which shop is in it, and a number of its own
instance uniform vec3 wall : source_color = vec3(0.62, 0.50, 0.42);
instance uniform vec3 trim : source_color = vec3(0.78, 0.74, 0.66);
instance uniform vec3 wood : source_color = vec3(0.10, 0.24, 0.22);
instance uniform vec3 cloth : source_color = vec3(0.62, 0.17, 0.14);
instance uniform float shop = 0.0;		// its trade, plus 64 times which of its names it has
instance uniform float own = 0.0;
const float MOST_RED = 0.70;
varying flat int lay; varying flat int whose; varying flat float who_shop; varying vec3 at; varying vec3 out_; varying flat vec4 who; varying vec3 tone;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; out_ = normalize(mat3(MODEL_MATRIX) * NORMAL); int code = int(UV2.x + 0.5); lay = code & 63; whose = code >> 6; who = COLOR;
	who_shop = (lay == 61 || lay == 62) && COLOR.g < 0.5 ? floor(COLOR.r * 255.0 + 0.5) : shop;		// in a block that is one piece the shop is written into the corner points
	vec3 c = pow(COLOR.rgb, vec3(2.2)); tone = whose == 0 ? c : (whose == 1 ? wall : whose == 2 ? trim : whose == 3 ? wood : cloth) * c;
}

// Pure red that fills the picture and is gone again is hard on the eyes (the red flash of WCAG 2.2: R / (R + G + B) from 0.8, on the screen, with the sun on it). Awnings and fronts pass very close by.
// So where a red has hardly anything of the other two colours, it is given a little of both. Every other colour stays what it is.
vec3 calm(vec3 c) { return c + vec3(0.0, 0.62, 0.38) * max(c.r * (1.0 / MOST_RED - 1.0) - c.g - c.b, 0.0); }

void fragment() {
	if (lay == 60) {
		vec4 r = room(normalize(out_), at - CAMERA_POSITION_WORLD, UV, who, own); ALBEDO = vec3(0.0); EMISSION = r.rgb; ROUGHNESS = 0.045; SPECULAR = 0.62; METALLIC = 0.0;
		vec3 wob = vec3(sin(at.x * 2.1 + at.y * 1.3), sin(at.y * 1.7 + at.z * 2.3), sin(at.z * 1.9 + at.x * 1.1)) * 0.006; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(out_) + wob, 0.0)).xyz);
	} else if (lay == 62) {
		vec3 e = at - CAMERA_POSITION_WORLD; EMISSION = hall(normalize(out_), e, UV, UV2.y, who_shop, own, dFdx(UV), dFdy(UV), dFdx(e), dFdy(e)); ALBEDO = vec3(0.0); ROUGHNESS = 0.9; SPECULAR = 0.1;
	} else if (lay == 61) {
		float which = floor(who_shop / 64.0), trade = who_shop - which * 64.0; vec3 c = which > 0.5 && UV.y < 0.334 ? texture(names, vec3(UV.x, (UV.y / 0.33203 * 0.997 + which - 1.0) / 3.0, trade)).rgb : texture(boards, vec3(UV, trade)).rgb;
		vec3 n = normalize(out_); float along = dot(at.xz, vec2(-n.z, n.x)), run = texture(skin, vec3(along * 0.42 + own, at.y * 0.05, 6.0)).g * 3.26, blot = texture(skin, vec3(along * 0.31, at.y * 0.27 + own, 6.0)).g * 3.26; c *= mix(1.0, clamp(run, 0.45, 1.12), 0.34) * mix(1.0, clamp(blot, 0.6, 1.15), 0.26); c = calm(c); ALBEDO = c * who.a; ROUGHNESS = 0.42; SPECULAR = 0.45; EMISSION = c * lights_on * UV2.y; if (lights_on > 0.0) EMISSION += ALBEDO * lamps(at, n) * lights_on;
	} else if (lay == 63) {
		ALBEDO = tone * 0.6; ROUGHNESS = 0.35; EMISSION = tone * (UV2.y + max(UV2.y, 1.0) * lights_on * 3.0);
	} else {
		vec3 n = normalize(out_); vec4 s = stuff[lay]; vec4 f = feel[lay]; vec3 c = min(texture(skin, vec3(UV, float(lay))).rgb * s.rgb, vec3(2.6)) * tone;
		// Weather: large blots, streaks that run down the walls, and the dirt that splashes up from the street.
		float along = dot(at.xz, vec2(-n.z, n.x)), up = abs(n.y); vec2 q = up > 0.6 ? at.xz * 0.11 : vec2(along * 0.13, at.y * 0.09); float blot = texture(skin, vec3(q + own * 0.37, 6.0)).g * 3.26, run = up > 0.6 ? 1.0 : texture(skin, vec3(along * 0.42 + own, at.y * 0.030, 6.0)).g * 3.26;
		float ao = who.a, low = smoothstep(1.0, 0.0, at.y - street) * step(up, 0.6) * smoothstep(0.75, 1.25, blot + 0.18);
		c *= mix(1.0, clamp(blot, 0.55, 1.4), 0.34) * mix(1.0, clamp(run, 0.5, 1.25), 0.30 + 0.35 * (1.0 - ao)); c = mix(c, vec3(0.055, 0.048, 0.040), low * 0.42 + (1.0 - ao) * 0.10); c = calm(c);
		ALBEDO = c; ROUGHNESS = clamp(s.a * mix(1.10, 0.90, clamp(blot - 0.5, 0.0, 1.0)), 0.05, 1.0); METALLIC = f.x; SPECULAR = 0.42; NORMAL_MAP = texture(bump, vec3(UV, float(lay))).xyz; NORMAL_MAP_DEPTH = f.y;
		AO = ao; AO_LIGHT_AFFECT = 0.30; EMISSION = c * UV2.y * lights_on; if (lights_on > 0.0) EMISSION += c * lamps(at, n) * lights_on * ao;
	}
}
