shader_type spatial;
render_mode cull_disabled;
// A white dove: bird.gdshader in its Sunday best. INSTANCE_CUSTOM: wing beat, how hard it beats, how far the wings are folded, 0 gull or 1 pigeon.
varying flat vec4 who; varying vec3 part; varying vec3 here;
void vertex() {
	who = INSTANCE_CUSTOM; part = COLOR.rgb; here = VERTEX; float t = COLOR.r, side = COLOR.g > 0.5 ? 1.0 : -1.0;
	if (t > 0.001) {
		float beat = sin(who.x), up = beat * who.y * 0.95 + 0.16 * (1.0 - who.y), tip = sin(who.x - 0.9) * who.y * 0.7 - 0.10; float a = up, b = up + tip, len = abs(VERTEX.x) - 0.045;
		float first = min(len, 0.24), second = max(len - 0.24, 0.0); vec3 open = vec3(side * (0.045 + cos(a) * first + cos(b) * second), VERTEX.y + sin(a) * first + sin(b) * second, VERTEX.z);
		vec3 shut = vec3(side * (0.050 + 0.012 * sin(t * 3.14)), 0.150 + (VERTEX.z + 0.02) * 0.30 - t * 0.012, 0.055 - t * 0.27 + VERTEX.z * 0.35); VERTEX = mix(open, shut, who.z);
	}
	if (here.y < 0.101 && t < 0.02) { VERTEX.y += 0.055 * (1.0 - who.z); VERTEX.z -= 0.07 * (1.0 - who.z); }		// legs tucked away in the air
}
void fragment() {
	vec3 c = vec3(0.90, 0.89, 0.87); float gloss = 0.7;
	if (part.b > 0.9) { c = vec3(0.01); gloss = 0.15; }
	else if (part.b > 0.6) c = vec3(0.86, 0.46, 0.42);
	else if (part.b > 0.2) c = vec3(0.80, 0.80, 0.82) - 0.10 * step(0.62, part.r);
	ALBEDO = c; ROUGHNESS = gloss; BACKLIGHT = c * 0.45 * step(0.01, part.r); EMISSION = c * 0.06; if (!FRONT_FACING) NORMAL = -NORMAL;
}
