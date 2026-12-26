shader_type spatial;
render_mode cull_disabled, depth_draw_always, specular_schlick_ggx;
// Water under the ground: dark, clear at the edges, and quick where it is told to run.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripple_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ripple_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 body : source_color = vec3(0.045, 0.210, 0.185);
instance uniform vec2 flow = vec2(0.10, 0.04);		// metres a second along the sheet
instance uniform float swirl = 0.0;					// turns round its own middle
instance uniform float froth = 0.0;					// water that falls is white
varying vec2 at;
void vertex() { at = UV; }
float eye_depth(vec2 uv, mat4 inv) { float z = textureLod(depth_tex, uv, 0.0).r; vec4 q = inv * vec4(uv * 2.0 - 1.0, z, 1.0); return -q.z / q.w; }
void fragment() {
	vec2 p = at; float quick = length(flow), t = TIME, ring = length(p); if (swirl > 0.0) { float a = t * swirl * 3.4 / (ring + 0.7) ; p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p; quick = swirl * 5.0; }
	vec2 g = p - flow * t; vec2 r = texture(ripple_a, g * 0.23 + t * vec2(0.016, 0.011)).xy + texture(ripple_b, g * 0.61 - t * vec2(0.021, 0.027)).xy - 1.0;
	vec3 d1 = dFdx(VERTEX), d2 = dFdy(VERTEX); vec2 u1 = dFdx(at), u2 = dFdy(at); vec3 T = d1 * u2.y - d2 * u1.y, B = d2 * u1.x - d1 * u2.x; float k = max(dot(T, T), dot(B, B)); T *= inversesqrt(max(k, 1e-12)); B *= inversesqrt(max(k, 1e-12));
	vec3 n = normalize(NORMAL + (T * r.x + B * r.y) * mix(0.16, 0.75, min(quick * 0.10, 1.0))); float mine = -VERTEX.z; vec2 rim = min(SCREEN_UV, 1.0 - SCREEN_UV), bent = SCREEN_UV + n.xy * 0.030 / (1.0 + mine * 0.08) * smoothstep(0.0, 0.06, min(rim.x, rim.y)); float behind = eye_depth(bent, INV_PROJECTION_MATRIX);
	if (behind < mine) { bent = SCREEN_UV; behind = eye_depth(bent, INV_PROJECTION_MATRIX); }
	float through = max(behind - mine, 0.0), murk = 1.0 - exp(-through * 0.75); vec3 seen = textureLod(screen, bent, 0.0).rgb * exp(-through * vec3(1.25, 0.42, 0.50));
	vec2 f = abs(flow.y) > abs(flow.x) ? vec2(0.55, 0.16) : vec2(0.16, 0.55); float lace = texture(foam_map, g * f).r * 0.6 + texture(foam_map, g * f * 2.3 + 0.3).r * 0.4, foam = smoothstep(0.52, 0.80, lace) * clamp(quick * 0.10 - 0.05, 0.0, 0.85); foam += smoothstep(0.16, 0.0, through) * smoothstep(0.42, 0.70, lace) * 0.55;
	foam += froth * (0.25 + 1.1 * smoothstep(0.30, 0.62, lace)); if (swirl > 0.0) foam += smoothstep(1.9, 1.2, ring) * 0.5 * swirl; foam = clamp(foam, 0.0, 1.0);
	ALBEDO = mix(body * murk, vec3(0.80, 0.86, 0.82), foam); EMISSION = seen * (1.0 - murk) * (1.0 - foam); NORMAL = FRONT_FACING ? n : -n; ROUGHNESS = mix(0.045, 0.6, foam); SPECULAR = 0.55;
}
