shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled, diffuse_lambert;
// What one sees of blades that are too quick for the eye: a thin grey veil, denser towards the hub, with the painted tips as a ring. It stands nearly still, so nothing in it flickers.
// UV.x: how far from the middle, 0..1. UV.y: how far round, 0..1.
instance uniform float amount = 0.0;		// 0: one sees the blades .. 1: one sees only this
instance uniform float turn = 0.0;		// it drifts, slowly
uniform float blades = 4.0;
uniform float wide = 0.065;		// how wide a blade is, measured by its length
uniform vec3 tint : source_color = vec3(0.13, 0.14, 0.15);
uniform vec3 tip : source_color = vec3(0.95, 0.72, 0.10);
uniform vec3 band : source_color = vec3(0.75, 0.13, 0.08);
void fragment() {
	float r = UV.x, w = fwidth(r) + 0.002; float cover = clamp(blades * wide / (6.2832 * max(r, 0.08)), 0.0, 0.62) * 1.55; float soft = 1.0 + 0.16 * sin((UV.y + turn) * 6.2832 * blades) * smoothstep(0.15, 0.5, r);
	float ring = smoothstep(0.945 - w, 0.945 + w, r), red = ring * (1.0 - smoothstep(0.955 - w, 0.955 + w, abs(r - 0.955) / 0.008)); ALBEDO = mix(mix(tint, tip, ring), band, red); float edge = 1.0 - smoothstep(1.0 - w * 1.5, 1.0, r); ALPHA = clamp(cover * soft * (1.0 + 1.9 * ring), 0.0, 0.66) * edge * smoothstep(0.03, 0.10, r) * amount;
}
