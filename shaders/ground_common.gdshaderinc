// Shared by everything that has to know how high the ground is: the ground itself, the grass and the sea.
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D control_map : filter_linear, repeat_disable;
uniform vec4 field; // west edge, north edge, metres per texel, texels
uniform sampler2D height_map_b : filter_linear, repeat_disable;		// the farm
uniform sampler2D control_map_b : filter_linear, repeat_disable;
uniform vec4 field_b = vec4(1000000.0, 1000000.0, 1.0, 1.0);
uniform sampler2D height_map_c : filter_linear, repeat_disable;		// the jungle
uniform sampler2D control_map_c : filter_linear, repeat_disable;
uniform vec4 field_c = vec4(1000000.0, 1000000.0, 1.0, 1.0);
uniform float sea_level = -2.6;
vec2 field_uv(vec2 p, vec4 f) { return ((p - f.xy) / f.z + 0.5) / f.w; }
bool inside(vec2 p, vec4 f) { vec2 q = p - f.xy; float w = f.z * (f.w - 1.0); return q.x > 0.0 && q.y > 0.0 && q.x < w && q.y < w; }
float ground_at(vec2 p) { if (inside(p, field_c)) return textureLod(height_map_c, field_uv(p, field_c), 0.0).r; if (inside(p, field_b)) return textureLod(height_map_b, field_uv(p, field_b), 0.0).r; return textureLod(height_map, field_uv(p, field), 0.0).r; }
vec4 cover_at(vec2 p) { if (inside(p, field_c)) return textureLod(control_map_c, field_uv(p, field_c), 0.0); if (inside(p, field_b)) return textureLod(control_map_b, field_uv(p, field_b), 0.0); return textureLod(control_map, field_uv(p, field), 0.0); }
float water_over(vec2 p) { return inside(p, field_c) || inside(p, field_b) || inside(p, field) ? sea_level - ground_at(p) : 12.0; }		// how deep it is when the sea is flat
float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 hash22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y); }
