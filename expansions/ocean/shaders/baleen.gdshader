shader_type spatial;
render_mode cull_disabled;

uniform vec3 root_color : source_color = vec3(0.30, 0.25, 0.18);
uniform vec3 tip_color : source_color = vec3(0.72, 0.62, 0.42);
uniform float sway = 0.0;

void vertex() {
	VERTEX.x += sin(TIME * 5.0 + VERTEX.z * 3.0) * sway * UV.y * UV.y;
}

void fragment() {
	float line = 0.75 + 0.25 * sin(UV.x * 40.0);
	ALBEDO = mix(root_color, tip_color, UV.y) * COLOR.r * line;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	BACKLIGHT = tip_color * 0.35;
}
