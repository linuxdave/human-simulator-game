// The things that stand about in the city: their pictures come out of one book, they grow dirty and snowed in, and some of them shine.
uniform sampler2DArray book_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float room = 0.0;			// 1: in a shop one can walk into, whose lamps are on by day as well
uniform float indoors = 0.0;		// 1: it lies in a shop window, in the light of the shop, where it does not snow
uniform sampler2DArray book_surface : filter_linear_mipmap_anisotropic, repeat_enable;		// how rough, normal y, metal, normal x
#ifdef WORN
uniform vec2 lens = vec2(0.5, 1.0);		// nearer to the lens than this it is gone, and beyond that all there
#endif
void vertex() {
	vec3 o = STOOD; HOME(VERTEX) at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = normalize(MODEL_NORMAL_MATRIX * NORMAL); dye = dyed(o, UV2.y);
	if (UV2.y >= 2.0 && UV2.y < 4.0) { at = swung(at, o, UV2.y, TIME); VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz; }
}
void fragment() {
#ifdef WORN
	if (too_near(VERTEX, FRAGCOORD.xy, lens.x, lens.y)) discard;
#endif
	vec3 k = vec3(UV, round(UV2.x)); vec4 s = texture(book_surface, k); float code = UV2.y, far = smoothstep(20.0, 60.0, -VERTEX.z), dull = code < 2.0 ? code : code < 4.0 ? 1.0 : 0.6; vec3 c = texture(book_color, k).rgb * COLOR.rgb * dye; float shine = code >= 4.0 ? fract(code) : 0.0;
	float n = mix(sn_noise(WAS.xz * 2.1 + WAS.y * 1.7) * 0.6 + sn_noise(WAS.zx * 7.3 + WAS.y * 5.0) * 0.4, 0.5, far * 0.7), grime = dirt * smoothstep(0.42, 0.9, n * 0.60 + (1.0 - COLOR.a) * 0.60) * (1.0 - step(0.01, shine)), foot = smoothstep(3.75, 3.42, WAS.y) * 0.35 * dirt * step(3.0, WAS.y);
	c = mix(c, vec3(0.105, 0.080, 0.056) * (0.6 + 0.6 * n), clamp(grime * 0.75 + foot * n, 0.0, 1.0)); float white = snow * (1.0 - indoors) > 0.01 ? snow_town(at, up.y, far) * step(shine, 0.01) : 0.0; c = mix(c, snow_tone(at), white);
	ALBEDO = c * (0.55 + 0.45 * CORNER); NORMAL_MAP = vec3(s.a, s.g, 1.0); NORMAL_MAP_DEPTH = mix(1.0, 0.45, white); ROUGHNESS = clamp(mix(s.r * dull, 0.95, max(grime * 0.7, white)), 0.05, 1.0); METALLIC = code >= 2.0 && code < 4.0 ? 0.0 : s.b * (1.0 - max(grime, white));		// iron under a coat of paint is no metal any more
	 SPECULAR = 0.45; AO = CORNER; AO_LIGHT_AFFECT = 0.35;
	if (shine > 0.0) EMISSION = c * shine * 5.0 * (code < 5.0 ? max(lights_on, 0.6 * room) : mix(0.35, 1.0, lights_on)); else if (lights_on > 0.0) EMISSION = c * lamps(at, normalize(up + vec3(0.0, 0.2, 0.0))) * lights_on * CORNER;
	EMISSION += c * vec3(1.0, 0.83, 0.62) * indoors * step(shine, 0.0) * (0.24 + 0.60 * lights_on + 0.30 * room * (1.0 - lights_on)) * CORNER * (1.0 - 0.8 * room * METALLIC);		// what is of metal in there mirrors the room instead
}
