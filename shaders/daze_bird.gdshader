shader_type spatial;
render_mode cull_disabled;
// The little yellow bird that flies round somebody's head after a hard landing (Dazed). COLOR: red how far along a wing, green which side, blue which part. INSTANCE_CUSTOM.r: where its wing beat is just now.
varying vec3 part; varying vec3 here;
void vertex() {
	part = COLOR.rgb; here = VERTEX; float t = COLOR.r;
	if (COLOR.b > 0.15 && COLOR.b < 0.25) {
		float side = COLOR.g > 0.5 ? 1.0 : -1.0, a = sin(INSTANCE_CUSTOM.x) * 0.95 + 0.25 + sin(INSTANCE_CUSTOM.x - 0.9) * 0.75 * t * t; vec2 q = vec2((VERTEX.x - side * 0.055) * side, VERTEX.y - 0.035), n = vec2(NORMAL.x * side, NORMAL.y); float c = cos(a), s = sin(a);
		q = vec2(q.x * c - q.y * s, q.x * s + q.y * c); n = vec2(n.x * c - n.y * s, n.x * s + n.y * c); VERTEX.xy = vec2(q.x * side + side * 0.055, q.y + 0.035); NORMAL.xy = vec2(n.x * side, n.y);
	}
}
void fragment() {
	vec3 c = vec3(1.0, 0.62, 0.03); float gloss = 0.62;
	if (part.b > 0.9) { c = vec3(0.008); gloss = 0.08; }
	else if (part.b > 0.6) { c = vec3(0.95, 0.24, 0.015); gloss = 0.4; }
	else if (part.b > 0.15) c = mix(vec3(1.0, 0.56, 0.02), vec3(0.88, 0.34, 0.01), smoothstep(0.45, 0.95, part.r));
	else c = mix(vec3(1.0, 0.82, 0.30), c, smoothstep(-0.035, 0.03, here.y));
	ALBEDO = c; ROUGHNESS = gloss; RIM = 0.3; RIM_TINT = 0.7; BACKLIGHT = c * 0.25; EMISSION = c * 0.025; if (!FRONT_FACING) NORMAL = -NORMAL;
}
