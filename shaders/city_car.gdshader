shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The cars of the city: lacquer, glass with seats and somebody at the wheel behind it, chrome, rubber, lamps. UV2.x says which, as in MuseCars.
global uniform float lights_on;
global uniform float daylight;
uniform sampler2DArray boards : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec3 paint : source_color = vec3(0.55, 0.12, 0.10);
instance uniform vec3 roof : source_color = vec3(0.88, 0.85, 0.77);
instance uniform float going = 0.0;		// its lamps are on after dark
instance uniform float aboard = 0.0;	// a number for whoever sits at the wheel, 0: nobody
varying flat int what; varying vec3 at; varying vec3 out_; varying flat vec3 eye;
float h1(float n) { return fract(sin(n * 127.1 + 311.7) * 43758.5453); }
void vertex() { at = VERTEX; out_ = NORMAL; what = int(UV2.x + 0.5) & 63; eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; COLOR.rgb = pow(COLOR.rgb, vec3(2.2)); }

float blob(vec2 p, vec2 r) { return length(p / r) - 1.0; }
vec3 cabin(vec3 n, vec3 d) {
	float side = step(0.55, abs(n.x)); vec3 q = at + d * mix(0.62 / max(abs(d.z), 0.08), 0.36 / max(abs(d.x), 0.08), side); vec3 c = mix(vec3(0.030, 0.028, 0.026), vec3(0.16, 0.155, 0.15), smoothstep(0.75, 1.45, q.y)); vec3 seat = vec3(0.12, 0.075, 0.045);
	vec2 a = side > 0.5 ? vec2(q.z - 0.30, q.y) : vec2(abs(q.x) - 0.36, q.y), b = vec2(q.z - 1.12, q.y); float rest = min(max(abs(a.x) - 0.20, a.y - 1.02), blob(a - vec2(0.0, 1.13), vec2(0.13, 0.09))); if (side > 0.5) rest = min(rest, max(abs(b.x) - 0.17, b.y - 1.02)); c = mix(c, seat, step(rest, 0.0));
	if (aboard > 0.0) { vec2 m = side > 0.5 ? vec2(q.z - 0.08, q.y) : vec2(q.x + 0.36, q.y); vec3 skin = mix(vec3(0.62, 0.40, 0.28), vec3(0.24, 0.13, 0.08), h1(aboard)), coat = 0.10 + 0.45 * vec3(h1(aboard + 1.0), h1(aboard + 2.0), h1(aboard + 3.0)); if (blob(m - vec2(0.0, 0.93), vec2(0.21, 0.17)) < 0.0) c = coat; if (blob(m - vec2(0.0, 1.17), vec2(0.088, 0.115)) < 0.0) c = m.y > 1.21 ? 0.05 + 0.20 * vec3(h1(aboard + 5.0), h1(aboard + 5.0) * 0.6, 0.05) : skin; }
	return c * (0.10 + daylight * 0.75) * (0.55 + 0.45 * smoothstep(0.85, 1.3, at.y));
}

void fragment() {
	float ao = COLOR.a; AO = ao; AO_LIGHT_AFFECT = 0.4;
	if (what <= 1) {
		vec3 c = what == 0 ? paint : roof; float low = smoothstep(0.62, 0.18, at.y) * (0.75 + 0.25 * sin(at.z * 7.0 + sin(at.y * 23.0))); ALBEDO = mix(c * COLOR.rgb, vec3(0.085, 0.072, 0.058), low * 0.42); ROUGHNESS = mix(0.36, 0.80, low); SPECULAR = 0.5; CLEARCOAT = 1.0 - low; CLEARCOAT_ROUGHNESS = 0.04;
	} else if (what == 2) {
		vec3 n = normalize(out_), d = normalize(at - eye); ALBEDO = vec3(0.0); ROUGHNESS = 0.04; SPECULAR = 0.75; EMISSION = cabin(n, d) * (1.0 - 0.8 * pow(1.0 - clamp(abs(dot(n, d)), 0.0, 1.0), 4.0));
	} else if (what == 3) { ALBEDO = vec3(0.72, 0.73, 0.75); METALLIC = 1.0; ROUGHNESS = 0.13; }
	else if (what == 4) { ALBEDO = vec3(0.022, 0.023, 0.025) * COLOR.rgb; ROUGHNESS = 0.78; SPECULAR = 0.3; }
	else if (what == 5) { ALBEDO = vec3(0.62, 0.63, 0.62); ROUGHNESS = 0.10; SPECULAR = 0.7; EMISSION = vec3(1.0, 0.90, 0.72) * going * (0.12 + lights_on * 4.5); }
	else if (what == 6) { ALBEDO = vec3(0.34, 0.010, 0.008); ROUGHNESS = 0.16; SPECULAR = 0.6; EMISSION = vec3(1.0, 0.035, 0.02) * going * lights_on * 1.7; }
	else if (what == 9) { ALBEDO = vec3(0.70, 0.27, 0.02); ROUGHNESS = 0.18; SPECULAR = 0.6; }
	else if (what == 61) { vec3 c = texture(boards, vec3(UV, floor(UV2.y + 0.5))).rgb; ALBEDO = c; ROUGHNESS = 0.4; EMISSION = c * lights_on * 0.10; }
	else { ALBEDO = COLOR.rgb; ROUGHNESS = 0.62; SPECULAR = 0.4; EMISSION = COLOR.rgb * UV2.y * lights_on; }
}
