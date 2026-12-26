// Foam ribbon behind the fin. UV.x runs across, UV.y is the age of the foam (0 new, 1 gone), COLOR.a its strength.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D web_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blob_map : filter_linear_mipmap, repeat_enable;
uniform vec3 foam_color : source_color = vec3(0.93, 0.97, 0.98);
uniform float depth_bias = 0.9;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 clip = PROJECTION_MATRIX * vec4(v, 1.0);
	float l = max(length(v), 0.001);
	float back = 1.0 - min(depth_bias, l * 0.5) / l;
	clip.z = (PROJECTION_MATRIX * vec4(v * back, 1.0)).z / back;
	POSITION = clip;
}

void fragment() {
	vec2 p = world.xz;
	vec2 warp = vec2(sin(p.y * 1.1 + TIME * 0.5), cos(p.x * 1.3 - TIME * 0.4)) * 0.10;
	float lace = texture(web_map, (p + warp) * 0.21).r * 0.55 + texture(web_map, (p.yx - warp) * 0.53 + TIME * 0.015).r * 0.45;
	// at multisampled edges the interpolated values run a little past their ends; nothing here may turn into a NaN
	float across = max(1.0 - abs(UV.x * 2.0 - 1.0), 0.0);
	float patchy = texture(blob_map, p * 0.11 + 0.4).r * texture(blob_map, p.yx * 0.29 + 0.1).r;
	// fresh foam is dense, old foam is a net of thin threads
	float want = COLOR.a * pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.4) * smoothstep(0.0, 0.9, across) * mix(0.78, 1.12, smoothstep(0.10, 0.6, patchy));
	ALBEDO = foam_color * 0.86;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = smoothstep(1.0 - want * 0.92, 1.42 - want * 0.92, lace) * smoothstep(0.0, 0.15, want) * mix(0.55, 0.92, want);
	ROUGHNESS = 0.95;
}
