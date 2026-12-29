shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Woven things that lie or hang: runners of stair carpet, the great curtains, cords, fringes. UV: metres, UV2: the page of the book and how dull. A curtain that hangs from high up moves a little all the time.
#include "res://shaders/un_common.gdshaderinc"
uniform float tile = 1.2;
uniform float sway = 0.0;		// metres
uniform float carpet = 0.0;		// 1: a runner, with a stripe along each edge; UV.x goes from -1 to 1 across it
uniform vec3 wash : source_color = vec3(1.0);
uniform float wide = 1.6;
varying vec3 at;
void vertex() { if (sway > 0.0) { float h = 1.0 - clamp(VERTEX.y / 58.0, 0.0, 1.0); VERTEX.z += sway * h * (sin(TIME * 0.33 + VERTEX.x * 0.17 + VERTEX.y * 0.05) + 0.5 * sin(TIME * 0.57 + VERTEX.x * 0.43)); } at = VERTEX; }
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 0.4, 0.8)) discard;
	vec2 uv = UV; float page = round(UV2.x), edge = 0.0; vec3 tint = COLOR.rgb * wash; if (carpet > 0.5) { float x = abs(UV.x); uv = vec2(UV.x * wide, UV.y); float stripe = smoothstep(0.70, 0.72, x), line = smoothstep(0.74, 0.755, x) * smoothstep(0.835, 0.82, x); page = stripe > 0.5 ? 1.0 : page; tint = mix(vec3(0.300, 0.034, 0.046), vec3(0.090, 0.008, 0.024), stripe); tint = mix(tint, vec3(0.58, 0.34, 0.085), line); edge = smoothstep(0.93, 1.0, x); }
	vec2 k = uv / tile, dx = dFdx(uv) / tile, dy = dFdy(uv) / tile; vec4 c = textureGrad(book_color, vec3(k, page), dx, dy), s = textureGrad(book_surface, vec3(k, page), dx, dy);
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX); vec2 ux = dFdx(uv), uy = dFdy(uv); vec3 n = NORMAL, a = cross(py, n), b = cross(n, px), t = a * ux.x + b * uy.x, v = a * ux.y + b * uy.y; float l = inversesqrt(max(max(dot(t, t), dot(v, v)), 1e-12)); vec2 q = s.ag * 2.0 - 1.0; n = normalize(n + (t * l * q.x - v * l * q.y) * 0.9);
	NORMAL = n; float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.5), nap = NAP[int(page)]; vec3 pic = c.rgb * 2.0; if (carpet > 0.5) pic = mix(pic * pic, pic, edge); vec3 col = tint * pic; float old = un_noise(at.xz * 0.6 + at.y * 0.3); col *= mix(0.72, 1.12, old) * (1.0 - 0.35 * edge);
	ALBEDO = min(col * (0.50 + 0.50 * COLOR.a * s.b) + col * rim * nap * 1.4, vec3(1.0)); ROUGHNESS = clamp(s.r * UV2.y, 0.12, 1.0); SPECULAR = mix(0.5, 0.15, nap); AO = COLOR.a; AO_LIGHT_AFFECT = 0.55; BACKLIGHT = col * 0.10;
}
