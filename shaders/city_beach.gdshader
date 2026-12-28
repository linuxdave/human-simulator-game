shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The beach of New Nibbling (expansions/muse_city/scripts/quay.gd): the sand of the old country. Dry and trodden at the top, a line of small finds where the water last turned back, dark and smooth where it still comes, ripples below.
#include "city_lamps.gdshaderinc"
#include "snow_common.gdshaderinc"
#include "city_paving.gdshaderinc"
global uniform float lights_on;
uniform sampler2DArray wild_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;		// 2 sand, 3 trail
uniform sampler2DArray wild_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float water = -2.6;
varying vec3 at;
varying vec3 out_;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; out_ = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
Look old(float i, vec2 p, vec2 gx, vec2 gy, float s) { mat2 t = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * s; vec3 k = vec3(t * p, i); vec4 c = textureGrad(wild_color, k, t * gx, t * gy), q = textureGrad(wild_surface, k, t * gx, t * gy); vec2 n = q.ag * 2.0 - 1.0; return Look(c.rgb, q.r, c.a, vec2(n.x, -n.y) * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)), 0.0); }
void grow(inout Look a, Look b, float t) { float h = smoothstep(-0.16, 0.16, t * 1.6 - 0.8 + (b.h - a.h) * 0.6 * (1.0 - abs(t * 2.0 - 1.0))); over(a, b, h); }
void fragment() {
	vec2 p = at.xz, gx = dFdx(p), gy = dFdy(p); float d = -VERTEX.z, far = smoothstep(12.0, 70.0, d);
	float c1 = cloud(p + 7.0, gx, gy, 0.031), c2 = cloud(p.yx, gx.yx, gy.yx, 0.113), c3 = cloud(p + 3.0, gx, gy, 0.47); float under = water - at.y, above = -under + (c2 - 0.5) * 0.45;
	Look o = old(2.0, p, gx, gy, 0.38); over(o, old(2.0, p + 5.0, gx, gy, 0.105), 0.30 + 0.45 * far); o.c *= mix(vec3(0.94, 0.87, 0.76), vec3(1.12, 1.05, 0.93), c1);
	float trod = smoothstep(1.4, 3.0, above) * smoothstep(0.42, 0.72, c3 * 0.6 + c2 * 0.4); grow(o, old(3.0, p, gx, gy, 0.46), trod * 0.35);
	float tide = smoothstep(0.42, 0.0, abs(above - 1.05 - (c1 - 0.5) * 0.8)); Look g = lay(GRAVEL, p, false, gx, gy); g.c *= vec3(0.92, 0.86, 0.76); grow(o, g, tide * smoothstep(0.30, 0.62, c3) * 0.85);
	float damp = smoothstep(0.80, 0.10, above); o.c *= mix(vec3(1.0), vec3(0.58, 0.52, 0.45), damp); o.r = mix(o.r, 0.24, damp * 0.85); o.n *= 1.0 - damp * 0.55;
	if (under > 0.0) { float a = cloud(p * 0.9 + TIME * vec2(0.10, 0.06), gx, gy, 0.35), b = cloud(p.yx * 0.9 - TIME * vec2(0.07, 0.10), gx, gy, 0.44); o.c += o.c * pow(max(1.0 - abs(a - b), 0.0), 12.0) * 1.2 * smoothstep(0.0, 0.3, under) * smoothstep(5.0, 1.0, under); }
	o.c *= 0.88 + 0.24 * c1;
	if (snow > 0.01) { float t = snow_town(at, out_.y, far) * smoothstep(0.5, 1.6, above) * (1.0 - trod * 0.6); o.c = mix(o.c, snow_tone(at), t); o.r = mix(o.r, 0.75, t); o.n *= 1.0 - t * 0.8; }
	vec3 T = normalize(vec3(out_.y, -out_.x, 0.0)), B = cross(T, out_); vec2 n = o.n * mix(1.0, 0.5, far); vec3 bent = normalize(out_ + T * n.x + -B * n.y);
	ALBEDO = o.c; ROUGHNESS = clamp(o.r, 0.06, 1.0); SPECULAR = 0.38; NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz); AO = mix(1.0, 0.65 + 0.35 * smoothstep(0.0, 0.4, o.h), 1.0 - far); AO_LIGHT_AFFECT = 0.4;
	if (lights_on > 0.0) EMISSION = o.c * lamps(vec3(at.x, middle.y, at.z), vec3(0.0, 1.0, 0.0)) * lights_on * (1.0 - smoothstep(0.0, 0.5, under));
}
