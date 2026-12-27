shader_type spatial;
render_mode cull_disabled;
// Gulls over the dump, round and round. The whole flight is worked out here. INSTANCE_CUSTOM: where on the round, how wide, how fast (its sign says which way), how high it wanders.
varying vec3 part;
void vertex() {
	part = COLOR.rgb; float s = COLOR.g > 0.5 ? 1.0 : -1.0, k = COLOR.r, a = INSTANCE_CUSTOM.x * 6.2832 + TIME * INSTANCE_CUSTOM.z / max(INSTANCE_CUSTOM.y, 1.0), dir = sign(INSTANCE_CUSTOM.z), wide = INSTANCE_CUSTOM.y * (1.0 + 0.22 * sin(a * 3.0 + INSTANCE_CUSTOM.x * 9.0));
	float lazy = smoothstep(0.15, 0.75, 0.5 + 0.5 * sin(TIME * 0.55 + INSTANCE_CUSTOM.x * 31.0)), t = TIME * 9.0 + INSTANCE_CUSTOM.x * 50.0;
	if (k > 0.001) { float up = sin(t) * lazy * 0.85 + 0.16, tip = sin(t - 0.9) * lazy * 0.65 - 0.10, b = up + tip, len = abs(VERTEX.x) - 0.045, first = min(len, 0.24), second = max(len - 0.24, 0.0); VERTEX = vec3(s * (0.045 + cos(up) * first + cos(b) * second), VERTEX.y + sin(up) * first + sin(b) * second, VERTEX.z); }
	else if (VERTEX.y < 0.101) { VERTEX.y += 0.055; VERTEX.z -= 0.07; }
	vec3 v = VERTEX * 1.35; float bank = 0.38 * dir; v = vec3(v.x * cos(bank) - (v.y - 0.15) * sin(bank), v.x * sin(bank) + (v.y - 0.15) * cos(bank), v.z);
	vec3 nose = vec3(-sin(a) * dir, 0.0, cos(a) * dir), right = vec3(nose.z, 0.0, -nose.x); mat3 m = mat3(right, vec3(0.0, 1.0, 0.0), nose); VERTEX = m * v + vec3(cos(a) * wide, INSTANCE_CUSTOM.w * sin(a * 2.0 + INSTANCE_CUSTOM.x * 17.0), sin(a) * wide); NORMAL = m * NORMAL;
}
void fragment() { vec3 c = vec3(0.88, 0.88, 0.86); if (part.b > 0.9) c = vec3(0.01); else if (part.b > 0.6) c = vec3(0.90, 0.48, 0.06); else if (part.b > 0.4) c = vec3(0.06); else if (part.b > 0.2) c = vec3(0.52, 0.56, 0.62); ALBEDO = c; ROUGHNESS = 0.7; BACKLIGHT = c * 0.25 * step(0.01, part.r); if (!FRONT_FACING) NORMAL = -NORMAL; }
