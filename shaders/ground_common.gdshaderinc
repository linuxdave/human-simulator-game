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
uniform sampler2D height_map_d : filter_linear, repeat_disable;		// the coast with the landfill: the main island goes on in it to the west
uniform sampler2D control_map_d : filter_linear, repeat_disable;
uniform vec4 field_d = vec4(-1000000.0, -1000000.0, 1.0, 1.0);
uniform float sea_level = -2.6;
vec2 field_uv(vec2 p, vec4 f) { return ((p - f.xy) / f.z + 0.5) / f.w; }
bool inside(vec2 p, vec4 f) { vec2 q = p - f.xy; float w = f.z * (f.w - 1.0); return q.x > 0.0 && q.y > 0.0 && q.x < w && q.y < w; }
bool west(vec2 p) { return p.x < field_d.x + field_d.z * (field_d.w - 1.0); }		// everything on that side belongs to it, its edge drawn out as far as one can see
float beyond(vec2 p, vec4 f) { float w = f.z * (f.w - 1.0); vec2 q = max(f.xy - p, p - f.xy - w); return max(q.x, q.y); }		// metres outside a land
float sunk(float h, float out_) { return mix(h, min(h, -14.0), smoothstep(0.0, 85.0, out_)); }		// past the edge of the map the last hills go down into the sea instead of on for ever
float ground_at(vec2 p) { if (inside(p, field_c)) return textureLod(height_map_c, field_uv(p, field_c), 0.0).r; if (inside(p, field_b)) return textureLod(height_map_b, field_uv(p, field_b), 0.0).r; if (west(p)) return sunk(textureLod(height_map_d, field_uv(p, field_d), 0.0).r, beyond(p, field_d)); return sunk(textureLod(height_map, field_uv(p, field), 0.0).r, beyond(p, field)); }
vec4 cover_at(vec2 p) { if (inside(p, field_c)) return textureLod(control_map_c, field_uv(p, field_c), 0.0); if (inside(p, field_b)) return textureLod(control_map_b, field_uv(p, field_b), 0.0); if (west(p)) return textureLod(control_map_d, field_uv(p, field_d), 0.0); return textureLod(control_map, field_uv(p, field), 0.0); }
float water_over(vec2 p) { if (west(p) && !inside(p, field_c) && !inside(p, field_b)) return mix(12.0, sea_level - ground_at(p), smoothstep(0.0, 14.0, p.y - field_d.y) * smoothstep(0.0, 60.0, p.x - field_d.x)); return inside(p, field_c) || inside(p, field_b) || inside(p, field) ? sea_level - ground_at(p) : 12.0; }		// how deep it is when the sea is flat
float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 hash22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y); }
