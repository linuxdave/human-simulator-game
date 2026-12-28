shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://shaders/near.gdshaderinc"
// Six-sided plates with growth rings and pale rays, and a row of small ones round the edge.
uniform vec3 dark : source_color = vec3(0.27, 0.15, 0.06);
uniform vec3 light : source_color = vec3(0.78, 0.55, 0.20);
varying vec3 rest;
void vertex() { rest = vec3(UV, UV2.x); }
vec4 hex(vec2 p) { const vec2 s = vec2(1.0, 1.7320508); vec2 a = mod(p, s) - s * 0.5, b = mod(p - s * 0.5, s) - s * 0.5, g = dot(a, a) < dot(b, b) ? a : b; vec2 q = abs(g); return vec4(g, 0.5 - max(dot(q, s * 0.5), q.x), fract(sin(dot(p - g, vec2(12.9898, 78.233))) * 43758.5)); }
void fragment() {
	if (too_near(VERTEX, FRAGCOORD.xy, 0.5, 1.0)) discard;		// it is also worn on the back, right in front of the camera
	vec3 d = normalize((rest - vec3(0.0, 0.70, -0.03)) / vec3(0.405, 0.50, 0.345)); float ang = acos(clamp(-d.z, -1.0, 1.0)); vec2 q = d.xy / max(length(d.xy), 1e-4) * ang * vec2(1.22, 1.36); vec4 c = hex(q + vec2(0.5, 0.86602540)); float a = atan(rest.y - 0.70, rest.x) * 24.0 / 6.2832, edge = c.z, lip = smoothstep(1.24, 1.34, ang);
	float groove = smoothstep(0.0, 0.055, edge), rings = 0.5 + 0.5 * sin(edge * 95.0), rayd = pow(abs(sin(atan(c.y, c.x) * 4.0 + c.w * 6.0)), 14.0) * smoothstep(0.02, 0.10, edge) * smoothstep(0.5, 0.30, edge); float g2 = smoothstep(0.0, 0.10, abs(fract(a) - 0.5) * 1.0); groove = mix(groove, 1.0 - (1.0 - g2) * 0.9, lip); rings = mix(rings, 0.5, lip);
	float h = groove * 0.010 + rings * 0.0007 * (1.0 - lip) + (1.0 - lip) * smoothstep(0.0, 0.5, edge) * 0.012; vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), r1 = cross(dy, NORMAL), r2 = cross(NORMAL, dx); float det = dot(dx, r1); vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2); NORMAL = normalize((abs(det) + 1e-10) * NORMAL - g);
	vec3 col = mix(dark * (0.8 + 0.5 * c.w), light, max(rayd * 0.85, smoothstep(0.36, 0.48, edge) * 0.55)); col = mix(col, mix(dark, light, 0.35 + 0.35 * step(0.5, fract(a * 0.5))), lip); col *= mix(0.25, 1.0, groove) * (0.88 + 0.12 * rings);
	ALBEDO = col; ROUGHNESS = mix(0.75, 0.26, groove); SPECULAR = 0.55; CLEARCOAT = 0.35; CLEARCOAT_ROUGHNESS = 0.2;
}
