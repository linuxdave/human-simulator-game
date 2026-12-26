// Wall of water thrown up when something very large arrives. UV.x goes round, UV.y goes up.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

uniform sampler2D web_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blob_map : filter_linear_mipmap, repeat_enable;
uniform vec3 foam_color : source_color = vec3(0.93, 0.97, 0.98);
uniform vec3 water_color : source_color = vec3(0.10, 0.34, 0.38);
uniform float age : hint_range(0.0, 1.0) = 1.0;
uniform float radius_from = 5.0;
uniform float radius_to = 11.0;
uniform float height = 7.0;
uniform float seed = 0.0;

float jag(float x) {
	return texture(blob_map, vec2(x * 2.0 + seed, seed * 0.7)).r * 0.65 + texture(blob_map, vec2(x * 7.0 - seed, 0.31 + seed)).r * 0.55 - 0.25;
}

void vertex() {
	float a = UV.x * 6.2831853;
	float grow = 1.0 - pow(max(1.0 - age, 0.0), 2.2);
	float up = 4.0 * age * (1.0 - age);
	float r = mix(radius_from, radius_to, grow) * (1.0 + UV.y * UV.y * (0.10 + 0.55 * age));
	float y = UV.y * height * up * (0.45 + 0.85 * jag(UV.x));
	VERTEX = vec3(cos(a) * r, y - 0.2, sin(a) * r);
	NORMAL = normalize(vec3(cos(a), 0.45, sin(a)));
}

void fragment() {
	// strands: the cells of the web pulled upwards, bent a little, finer towards the top
	vec2 q = vec2(UV.x + 0.004 * sin(UV.y * 9.0 + UV.x * 60.0), UV.y);
	float s = texture(web_map, vec2(q.x * 27.0 + seed, q.y * 0.62 - age * 0.60)).r * 0.48 + texture(web_map, vec2(q.x * 61.0 - seed, q.y * 1.70 - age * 1.3)).r * 0.34 + texture(web_map, vec2(q.x * 118.0 + seed, q.y * 2.6 - age * 2.0)).r * 0.22 + texture(blob_map, vec2(q.x * 13.0, q.y * 0.5 - age * 0.8)).r * 0.30;
	// young water is still one sheet
	s = mix(s, 0.34 + s * 0.70, smoothstep(0.55, 0.0, age) * (1.0 - UV.y * 0.85));
	float gone = smoothstep(0.30, 1.0, age) * 0.80 + UV.y * UV.y * 0.50;
	gone += 0.30 * smoothstep(0.16, 0.0, UV.y) * smoothstep(0.1, 0.4, age);
	float body = smoothstep(gone, gone + 0.42, s);
	ALBEDO = mix(water_color, foam_color, smoothstep(0.26, 0.92, s * 0.90 + UV.y * 0.34));
	float foot = smoothstep(0.0, 0.10 + 0.22 * jag(UV.x * 1.7), UV.y);
	ALPHA = body * foot * smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.80, 1.0, age)) * 0.88;
	ROUGHNESS = 0.35;
	SPECULAR = 0.4;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	BACKLIGHT = vec3(0.35, 0.45, 0.45);
}
