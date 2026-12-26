// Closing and opening of the picture. Inside it is dark water with a few bubbles going up.
shader_type canvas_item;

uniform sampler2D bubble_map : filter_linear_mipmap, repeat_disable;
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform vec2 focus = vec2(0.5, 0.5);
uniform float aspect = 1.7777;
uniform vec3 deep : source_color = vec3(0.012, 0.055, 0.075);
uniform vec3 glow : source_color = vec3(0.10, 0.34, 0.38);
uniform float time = 0.0;

float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void fragment() {
	vec2 p = (UV - focus) * vec2(aspect, 1.0);
	float reach = length(max(focus, 1.0 - focus) * vec2(aspect, 1.0)) * 1.06;
	float r = open * reach;
	float wob = sin(atan(p.y, p.x + 0.00001) * 7.0 + time * 3.0) * 0.012 * open;
	float cover = smoothstep(r - 0.004, r + 0.012, length(p) + wob);
	vec3 c = mix(deep, glow, 0.30 * (1.0 - UV.y) + 0.10);
	c = mix(c * 0.8, glow, smoothstep(0.05, 0.0, abs(length(p) + wob - r - 0.02)) * 0.5 * step(0.001, open));
	for (int i = 0; i < 22; i++) {
		float f = float(i);
		float size = mix(0.02, 0.085, hash(f + 3.0));
		vec2 at = vec2(hash(f) * aspect + sin(time * 2.0 + f) * 0.015, 1.15 - fract(hash(f + 7.0) + time * mix(0.35, 0.75, hash(f + 1.0))) * 1.3);
		vec2 q = (UV * vec2(aspect, 1.0) - at) / size + 0.5;
		if (all(greaterThan(q, vec2(0.0))) && all(lessThan(q, vec2(1.0)))) {
			c += vec3(0.45, 0.75, 0.78) * texture(bubble_map, q * 0.5).r * 0.55;
		}
	}
	COLOR = vec4(c, cover);
}
