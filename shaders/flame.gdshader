shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;
// A small camp fire: one picture that always faces you, licking upwards.
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { vec3 o = MODEL_MATRIX[3].xyz, side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - o)); VERTEX = (VIEW_MATRIX * vec4(o + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0), 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); float t = TIME, w = n(vec2(p.x * 3.0, p.y * 2.6 - t * 2.6)) * 0.6 + n(vec2(p.x * 7.0 + 9.0, p.y * 6.0 - t * 4.4)) * 0.4;
	p.x += (w - 0.5) * 0.7 * p.y; float body = 1.0 - abs(p.x) / max(0.62 * pow(max(1.0 - p.y, 0.0), 0.7) * smoothstep(-0.06, 0.16, p.y), 0.001), f = clamp(body, 0.0, 1.0) * smoothstep(p.y * 0.85, p.y * 0.85 + 0.45, w + 0.30);
	ALBEDO = mix(mix(vec3(0.9, 0.10, 0.01), vec3(1.0, 0.45, 0.06), smoothstep(0.1, 0.5, f)), vec3(1.0, 0.86, 0.45), smoothstep(0.45, 0.95, f)) * f * 3.2;
}
