shader_type spatial;
// The skin of a goat, under its hair. Vertex colour: red is how dark the patch is, green is bare skin, blue is how long the hair grows.
uniform vec3 pale : source_color = vec3(0.86, 0.80, 0.70);
uniform vec3 dark : source_color = vec3(0.30, 0.16, 0.08);
void fragment() {
	vec3 rest = vec3(UV, UV2.x); float grain = fract(sin(dot(floor((rest + 0.01 * sin(rest.zxy * 97.0)) * 210.0), vec3(12.99, 78.23, 37.72))) * 43758.55); vec3 c = mix(pale, dark, smoothstep(0.30, 0.70, COLOR.r)) * mix(0.62, 0.92, grain) * mix(1.0, 0.72, COLOR.b);
	c = mix(c, vec3(0.62, 0.34, 0.31), COLOR.g); ALBEDO = c; ROUGHNESS = mix(0.85, 0.42, COLOR.g); SPECULAR = 0.3; AO = mix(1.0, 0.72, COLOR.b);
}
