shader_type spatial;
render_mode cull_back;
// Bulbs that light the inside. COLOR.r is where the glass is; the instance says which colour.
uniform float beat = 0.0;
varying vec3 tone;
varying float where;

void vertex() {
	where = COLOR.r; tone = INSTANCE_CUSTOM.rgb; vec3 o = MODEL_MATRIX[3].xyz;
	VERTEX.x += sin(TIME * 1.3 + o.x * 2.0 + o.z) * 0.10 * VERTEX.y * VERTEX.y; VERTEX.z += cos(TIME * 1.1 + o.z * 2.0) * 0.10 * VERTEX.y * VERTEX.y;
}

void fragment() {
	float f = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5), run = beat * 0.95 - 0.5, wave = exp(-run * run * 14.0);
	ALBEDO = mix(vec3(0.42, 0.12, 0.22), tone * 0.7, where);
	EMISSION = tone * where * (0.55 + 1.9 * f) * (0.85 + 0.55 * wave);
	ROUGHNESS = 0.25; SPECULAR = 0.6;
}
