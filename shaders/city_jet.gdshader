shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_schlick_ggx;
// Water in the air: threads that run along the arc. UV.x across, UV.y metres along it, COLOR.a how thick it is there.
// Close to the lens it is clear. Somebody whom it lifts takes the camera right through the curtain that falls all round, and that was white, dark and white again within a second.
void fragment() {
	float t = TIME * 3.6, a = abs(UV.x - 0.5) * 2.0; float n = sin(UV.y * 23.0 - t * 5.0 + sin(UV.x * 9.0 + UV.y * 3.0) * 1.7) * 0.5 + 0.5, m = sin(UV.y * 9.0 - t * 2.7 + UV.x * 14.0) * 0.5 + 0.5;
	float body = smoothstep(1.0, 0.25, a + (n * 0.35 - 0.1) * COLOR.a); ALBEDO = vec3(0.80, 0.90, 0.95); ALPHA = body * mix(0.30, 0.78, m * n) * mix(0.95, 0.55, COLOR.a); ROUGHNESS = 0.12; SPECULAR = 0.6;
	ALPHA *= smoothstep(1.4, 3.6, length(VERTEX));
}
