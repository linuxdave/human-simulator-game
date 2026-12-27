shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;
// Flies: a speck each, always busy, never far from what they like. INSTANCE_CUSTOM: which one, how far out, how high up, how quick.
varying float d;
void vertex() {
	float t = TIME * (0.8 + INSTANCE_CUSTOM.w) + INSTANCE_CUSTOM.x * 97.0; vec3 o = MODEL_MATRIX[3].xyz; vec3 w = vec3(sin(t * 1.7) + 0.5 * sin(t * 4.3 + 1.0), 0.6 * sin(t * 2.3 + 2.0) + 0.3 * sin(t * 5.9), cos(t * 1.3 + 0.7) + 0.5 * sin(t * 3.7)) * 0.62; o += vec3(w.x * INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z * (0.55 + 0.45 * w.y), w.z * INSTANCE_CUSTOM.y);
	d = distance(o, CAMERA_POSITION_WORLD); VERTEX = (VIEW_MATRIX * vec4(o, 1.0)).xyz + VERTEX * 0.030 * step(d, 26.0) * step(0.8, d); NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() { vec2 p = UV * 2.0 - 1.0; float wing = step(length((p - vec2(0.0, 0.25)) * vec2(1.0, 2.6)), 1.0) * step(0.5, fract(TIME * 14.0 + p.x)), body = step(length(p * vec2(2.2, 1.2)), 1.0); if (max(wing * 0.7, body) < 0.5) discard; ALBEDO = mix(vec3(0.16), vec3(0.012, 0.014, 0.012), body); }
