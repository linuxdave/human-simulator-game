shader_type spatial;
render_mode cull_disabled;
// One little bird, many times. INSTANCE_CUSTOM: wing beat, how hard it beats, how far the wings are folded, 0 gull or 1 pigeon.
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
	bool pigeon = who.w > 0.5; vec3 c = pigeon ? vec3(0.30, 0.33, 0.39) : vec3(0.88, 0.88, 0.86); float gloss = 0.7;
	if (part.b > 0.9) { c = vec3(0.01); gloss = 0.15; }
	else if (part.b > 0.6) c = pigeon ? vec3(0.62, 0.22, 0.20) : vec3(0.90, 0.48, 0.06);
	else if (part.b > 0.4) c = pigeon ? vec3(0.13, 0.14, 0.17) : vec3(0.06, 0.06, 0.07);
	else if (part.b > 0.2) c = pigeon ? mix(vec3(0.42, 0.45, 0.50), vec3(0.10), step(0.62, part.r) * step(part.r, 0.72)) : vec3(0.52, 0.56, 0.62);
	else if (part.b > 0.1) c = pigeon ? vec3(0.20, 0.22, 0.26) : vec3(0.92);
	else if (pigeon && here.z > 0.08 && here.z < 0.15) { c = mix(vec3(0.05, 0.28, 0.20), vec3(0.30, 0.12, 0.34), smoothstep(0.17, 0.22, here.y)); gloss = 0.35; }
	ALBEDO = c; ROUGHNESS = gloss; BACKLIGHT = c * 0.25 * step(0.01, part.r); if (!FRONT_FACING) NORMAL = -NORMAL;
}
