// What is printed and painted on boards, posters and cards.
uniform float room = 0.0;			// 1: in a shop one can walk into, whose lamps are on by day as well
uniform float indoors = 0.0;		// see dress.gdshader
uniform sampler2DArray book_color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
#ifdef WORN
uniform vec2 lens = vec2(0.5, 1.0);
#endif
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = normalize(MODEL_NORMAL_MATRIX * NORMAL); dye = dyed(o, UV2.y);
	if (UV2.y >= 2.0 && UV2.y < 4.0) { at = swung(at, o, UV2.y, TIME); VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz; }
}
void fragment() {
#ifdef WORN
	if (too_near(VERTEX, FRAGCOORD.xy, lens.x, lens.y)) discard;
#endif
	float code = UV2.y, far = smoothstep(20.0, 60.0, -VERTEX.z), shine = code >= 4.0 ? fract(code) : 0.0; vec3 c = texture(book_color, vec3(UV, round(UV2.x))).rgb * COLOR.rgb * dye; float n = sn_noise(at.xz * 3.1 + at.y * 2.3) * 0.6 + sn_noise(at.zx * 11.0 + at.y * 9.0) * 0.4;
	c = mix(c, c * vec3(0.80, 0.76, 0.68), dirt * smoothstep(0.35, 0.9, n) * step(shine, 0.0)); float white = snow * (1.0 - indoors) > 0.01 ? snow_town(at, up.y, far) : 0.0; c = mix(c, snow_tone(at), white); ALBEDO = c * (0.55 + 0.45 * COLOR.a); ROUGHNESS = code < 2.0 ? clamp(code, 0.1, 1.0) : 0.8; SPECULAR = 0.4; AO = COLOR.a; AO_LIGHT_AFFECT = 0.35;
	if (shine > 0.0) EMISSION = c * shine * 3.0 * (code < 5.0 ? max(lights_on, 0.6 * room) : mix(0.35, 1.0, lights_on)); else if (lights_on > 0.0) EMISSION = c * lamps(at, normalize(up + vec3(0.0, 0.2, 0.0))) * lights_on * COLOR.a;
	EMISSION += c * vec3(1.0, 0.86, 0.68) * indoors * step(shine, 0.0) * (0.24 + 0.50 * lights_on + 0.30 * room * (1.0 - lights_on)) * COLOR.a;
}
