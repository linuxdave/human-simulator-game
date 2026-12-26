// Spray and mist sprites from a 2 x 2 atlas, lit from above, softened where they meet other surfaces.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 light_color : source_color = vec3(1.0, 0.99, 0.96);
uniform vec3 shade_color : source_color = vec3(0.86, 0.93, 0.95);
uniform float soften = 0.6;
uniform bool upright = false;
uniform float glow = 0.0;
// drawn as round, shiny bubbles: a thin rim that is bright on the lit side, and a highlight
uniform bool bubble = false;
varying flat vec2 cell;

void vertex() {
	float pick = floor(fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453) * 4.0);
	cell = vec2(mod(pick, 2.0), floor(pick / 2.0));
	mat4 look;
	vec3 at = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	float spin = INSTANCE_CUSTOM.x;
	if (upright) {
		// sprites of size zero have no direction
		vec3 axis = MODEL_MATRIX[1].xyz;
		axis = length(axis) > 0.00001 ? normalize(axis) : vec3(0.0, 1.0, 0.0);
		vec3 side = cross(axis, CAMERA_POSITION_WORLD - at);
		side = length(side) > 0.00001 ? normalize(side) : INV_VIEW_MATRIX[0].xyz;
		look = mat4(vec4(side * s, 0.0), vec4(axis * s * 2.4, 0.0), vec4(cross(side, axis) * s, 0.0), vec4(at, 1.0));
	} else {
		vec3 rx = INV_VIEW_MATRIX[0].xyz;
		vec3 ry = INV_VIEW_MATRIX[1].xyz;
		float c = cos(spin);
		float n = sin(spin);
		look = mat4(vec4((rx * c + ry * n) * s, 0.0), vec4((ry * c - rx * n) * s, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * s, 0.0), vec4(at, 1.0));
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * look;
}

void fragment() {
	float a = texture(atlas, (UV + cell) * 0.5).r;
	float shine = 0.0;
	if (bubble) {
		vec2 u = UV * 2.0 - 1.0;
		float lit = 0.5 - 0.5 * dot(u, vec2(0.55, 0.83)) / max(length(u), 0.01);
		shine = smoothstep(0.24, 0.05, distance(u, vec2(-0.24, -0.34)));
		a = a * mix(0.12, 0.75, lit * lit) + 0.10 * smoothstep(0.75, 0.45, length(u)) + shine * 0.9;
	}
	float d = texture(depth_texture, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float gap = abs(behind.w) < 0.000001 ? 1000.0 : VERTEX.z - behind.z / behind.w;
	ALBEDO = mix(shade_color, light_color, clamp(1.15 - UV.y, 0.0, 1.0)) * COLOR.rgb;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.75, 0.0, 0.0)).xyz + vec3((UV.x - 0.5) * 0.8, (0.5 - UV.y) * 0.8, 0.55));
	EMISSION = ALBEDO * glow;
	ROUGHNESS = 1.0;
	// nothing may hang in front of the lens
	ALPHA = clamp(a, 0.0, 1.0) * COLOR.a * clamp(gap / soften, 0.0, 1.0) * smoothstep(0.8, 3.5, -VERTEX.z);
}
