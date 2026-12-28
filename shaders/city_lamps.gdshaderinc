// The light of all the street lamps of New Nibbling, near and far, without a light of the engine: a map says how much of it falls where, and from which side (tools/city_dress/light.py).
uniform vec3 middle = vec3(-520.0, 3.39, -490.0);
uniform sampler2D lamp_map : filter_linear, repeat_disable, hint_default_black;
const vec4 LAMP_BOX = vec4(-820.5, -752.5, 581.0, 499.0);
const vec3 LAMPLIGHT = vec3(1.0, 0.60, 0.27);
vec3 lamps(vec3 at, vec3 n) {
	vec2 uv = (at.xz - LAMP_BOX.xy) / LAMP_BOX.zw; if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0 || at.y > middle.y + 24.0) return vec3(0.0);
	vec3 q = textureLod(lamp_map, uv, 0.0).rgb; float l = q.r * q.r * 4.0; if (l < 0.002) return vec3(0.0);
	vec2 d = (q.gb * 2.0 - 1.0) * 16.0; float up = 4.1 - (at.y - middle.y), r = dot(d, d), s = r + up * up; vec3 to = vec3(d.x, up, d.y) / sqrt(s + 0.01);
	return LAMPLIGHT * 1.05 * l * max(dot(n, to) * 0.85 + 0.15, 0.0) * min((r + 21.8) / (s + 5.0), 2.6) * smoothstep(-6.0, 0.5, up);		// little of it goes up
}
