// What smoke, steam and the big soft clouds of a burst are made of: noise in three dimensions, and a round thing that is not quite round.
float ch3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float cn3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(ch3(i), ch3(i + vec3(1, 0, 0)), f.x), mix(ch3(i + vec3(0, 1, 0)), ch3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(ch3(i + vec3(0, 0, 1)), ch3(i + vec3(1, 0, 1)), f.x), mix(ch3(i + vec3(0, 1, 1)), ch3(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
// How far it bulges out there, 0 to 1: round bumps with narrow clefts between them, as on a cauliflower. d: which way from its middle.
float bulge(vec3 d, float seed, float t) { vec3 p = d * 1.9 + vec3(seed * 13.7, seed * 5.1 - t * 0.55, seed * 9.3); float a = 1.0 - abs(cn3(p) * 2.0 - 1.0), b = 1.0 - abs(cn3(p * 2.3 + 4.0) * 2.0 - 1.0); return 1.0 - (a * 0.68 + b * 0.32); }
