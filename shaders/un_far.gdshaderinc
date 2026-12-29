// The painted sky, by the way one looks. In the picture north is in the middle, and it goes from 12 degrees under the horizon to straight up.
uniform sampler2D far : source_color, filter_linear_mipmap, repeat_enable;
uniform float evening : hint_range(0.0, 1.0) = 0.0;
vec2 far_uv(vec3 d) { return vec2(atan(d.x, -d.z) / 6.2831853 + 0.5, (90.0 - degrees(asin(clamp(d.y, -1.0, 1.0)))) / 102.0); }
float far_hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
// little holes in the cloth, with something bright behind it. They do not twinkle
float far_stars(vec3 d) { vec2 p = vec2(atan(d.x, -d.z) * 46.0 * mix(1.0, 0.45, smoothstep(0.5, 1.0, d.y)), asin(clamp(d.y, -1.0, 1.0)) * 46.0), i = floor(p), f = fract(p) - 0.5; float r = far_hash(i), s = far_hash(i + 17.3); vec2 o = (vec2(far_hash(i + 5.1), far_hash(i + 9.7)) - 0.5) * 0.6; return smoothstep(0.62, 0.70, r) * smoothstep(0.028 + 0.055 * s * s, 0.010, length(f - o)) * smoothstep(0.10, 0.30, d.y); }
vec3 night(vec3 c, vec3 d) { float up = clamp(d.y, 0.0, 1.0); vec3 k = c * mix(vec3(0.30, 0.17, 0.30), vec3(0.055, 0.095, 0.20), smoothstep(0.0, 0.45, up)); return k + vec3(0.36, 0.145, 0.085) * exp(-up * 9.0) * 0.55; }
