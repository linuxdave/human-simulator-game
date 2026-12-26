// Inside of the mouth: wet, ribbed roof, dark throat (vertex colour carries the shading).
shader_type spatial;
render_mode cull_disabled;

uniform vec3 flesh : source_color = vec3(0.66, 0.20, 0.21);
uniform sampler2D web_map : filter_linear_mipmap, repeat_enable;
uniform float ribs = 1.0;
// a little of its own light, so that the inside stays readable against the sun
uniform float fill = 0.10;
uniform float shade : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float w = texture(web_map, UV * 0.9).r;
	float v = texture(web_map, UV * 2.7 + 0.3).r;
	float fine = texture(web_map, UV * 7.3).r;
	float rib = sin(UV.y * 26.0 + sin(UV.x * 5.0) * 0.6);
	vec3 c = flesh * COLOR.rgb;
	c *= 0.80 + 0.14 * rib * ribs + 0.22 * w + 0.07 * fine;
	c = mix(c, c * vec3(0.62, 0.42, 0.52), smoothstep(0.35, 0.85, v) * 0.32);
	ALBEDO = mix(c, vec3(0.004, 0.006, 0.008), shade);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 0.0, cos(UV.y * 26.0) * 0.14 * ribs, 0.0)).xyz + vec3(dFdx(w), dFdy(w), 0.0) * -1.1);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ROUGHNESS = clamp(0.20 + 0.25 * w + 0.22 * v, 0.0, 1.0);
	SPECULAR = 0.55 * (1.0 - shade);
	BACKLIGHT = flesh * 0.08 * COLOR.rgb;
	EMISSION = c * fill * COLOR.rgb * (1.0 - shade);
	AO = mix(0.35, 1.0, COLOR.r);
	AO_LIGHT_AFFECT = 0.5;
}
