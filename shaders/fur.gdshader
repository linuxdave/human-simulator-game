shader_type spatial;
render_mode depth_draw_opaque, cull_back;
// One layer of hair. Each layer is the same shape, a little further out, with only the hairs that reach that far.
uniform vec3 pale : source_color = vec3(0.86, 0.80, 0.70);
uniform vec3 dark : source_color = vec3(0.30, 0.16, 0.08);
uniform float hair = 0.052;
instance uniform float layer = 0.5;
float h1(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void vertex() { float l = hair * COLOR.b * layer; VERTEX += NORMAL * l + vec3(0.0, -0.75, -0.22) * l * layer; }
void fragment() {
	vec3 rest = vec3(UV, UV2.x); const mat3 ASKEW = mat3(vec3(0.62, 0.55, -0.56), vec3(-0.77, 0.58, -0.28), vec3(0.17, 0.60, 0.78)); vec3 p = ASKEW * (rest + 0.012 * sin(rest.yzx * 61.0) + 0.006 * sin(rest.zxy * 143.0)) * 118.0 + layer * vec3(0.0, 0.9, 0.5) * COLOR.b; vec3 cell = floor(p), f = fract(p) - 0.5; float len = h1(cell), thick = 0.62 * (1.0 - layer / max(0.25 + 0.75 * len, 0.01)); float clump = 0.75 + 0.25 * h1(floor(rest * 26.0));
	if (COLOR.b < 0.04 || length(f) > thick * clump) discard;
	vec3 c = mix(pale, dark, smoothstep(0.30, 0.70, COLOR.r + (len - 0.5) * 0.18)) * mix(0.80, 1.12, len); c = mix(c, vec3(0.62, 0.34, 0.31), COLOR.g); ALBEDO = c * mix(0.50, 1.06, layer); ROUGHNESS = 0.82; SPECULAR = 0.22; AO = mix(0.45, 1.0, layer); AO_LIGHT_AFFECT = 0.35; BACKLIGHT = c * 0.22 * layer; RIM = 0.18 * layer; RIM_TINT = 0.7;
}
