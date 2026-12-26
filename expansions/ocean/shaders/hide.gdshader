// Skin of the creature. Colours, wrinkles and roughness come from the sculpture's own textures; this only grades them and
// adds what the set piece needs: a pale belly, wet sheen, a travelling gulp, puffed cheeks and a queasy tint.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_map : hint_default_white, filter_linear_mipmap, repeat_enable;
// breaks up the sheen at close range
uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;
uniform vec3 back_color : source_color = vec3(0.40, 0.50, 0.60);
uniform vec3 belly_color : source_color = vec3(0.60, 0.575, 0.52);
uniform vec3 queasy_color : source_color = vec3(0.45, 0.72, 0.30);
uniform float brightness = 2.1;
uniform float wet : hint_range(0.0, 1.0) = 1.0;
uniform float queasy : hint_range(0.0, 1.0) = 0.0;
// 1 = nothing but a dark shape
uniform float shade : hint_range(0.0, 1.0) = 0.0;
uniform vec3 shade_color : source_color = vec3(0.012, 0.035, 0.055);
// gulp: where along the body (0 nose, 1 tail), how far it bulges and how long it is, in metres of the unscaled animal
uniform float gulp_at = 0.0;
uniform float gulp_size = 0.0;
uniform float gulp_length = 0.055;
uniform float cheeks = 0.0;

// world height of the water; below it the hide sinks into the colour of the deep, whatever the host's water looks like
uniform float water_level = -10000.0;
uniform vec3 deep_color : source_color = vec3(0.010, 0.060, 0.080);

varying vec2 body;
varying float height;

void vertex() {
	body = UV2;
	float d = (UV2.x - gulp_at) / gulp_length;
	float g = gulp_size * exp(-d * d);
	float c = (UV2.x - 0.205) / 0.055;
	float side = smoothstep(0.35, 0.95, abs(NORMAL.x)) * smoothstep(0.80, 0.45, UV2.y);
	g += cheeks * exp(-c * c) * side;
	VERTEX += NORMAL * g;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 t = texture(albedo_map, UV).rgb;
	vec3 arm = texture(arm_map, UV).rgb;
	float light = dot(t, vec3(0.3, 0.5, 0.2));
	float grain = texture(detail_map, UV * 17.0).r * 0.6 + texture(detail_map, UV.yx * 41.0).r * 0.4 - 0.5;
	float pale = smoothstep(0.10, 0.26, light);
	float groove = smoothstep(0.93, 0.74, arm.r);
	float mottle = smoothstep(0.20, 0.40, arm.g);
	float belly = smoothstep(0.52, 0.26, body.y + (arm.g - 0.27) * 0.55 - (light - 0.05) * 0.6) * smoothstep(0.86, 0.58, body.x);
	vec3 base = t * brightness;
	vec3 slate = mix(base, vec3(light * brightness) * vec3(0.80, 1.0, 1.16), 0.62);
	vec3 back = mix(slate * back_color * 1.75, slate, 0.35);
	vec3 low = belly_color * (0.66 + 3.2 * light);
	low *= mix(vec3(1.0), vec3(0.60, 0.68, 0.62), mottle * 0.75);
	low = mix(low, belly_color * vec3(0.20, 0.17, 0.19), groove * 0.88);
	vec3 col = mix(back, low, belly * 0.90);
	col = mix(col, base * vec3(1.05, 1.0, 0.92), pale * 0.6);
	col = mix(col, col * 0.35 + queasy_color * (0.10 + light * 1.5), queasy * smoothstep(0.42, 0.20, body.x) * 0.85);
	float sunk = smoothstep(0.1, 3.2, water_level - height);
	col = mix(col, deep_color * (0.5 + 4.0 * light), sunk * 0.90);
	col *= 1.0 + 0.22 * grain;
	ALBEDO = mix(col, shade_color, shade);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = 1.15 * (1.0 - shade);
	AO = mix(1.0, arm.r, 0.85);
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = mix(clamp(arm.g * 0.9 + 0.12, 0.3, 0.95), clamp(arm.g * 0.55 + 0.22 - grain * 0.30, 0.24, 0.75), wet);
	SPECULAR = mix(0.42, 0.1, max(shade, sunk));
	METALLIC = 0.0;
	RIM = 0.10 * wet * (1.0 - shade);
	RIM_TINT = 0.4;
}
