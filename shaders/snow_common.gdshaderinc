// A dusting of snow over the home shore and over New Nibbling while it is winter: how much of it lies on a spot of the world, from 0 to 1.
global uniform float snow;
float sn_hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float sn_noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(sn_hash(i), sn_hash(i + vec2(1, 0)), f.x), mix(sn_hash(i + vec2(0, 1)), sn_hash(i + vec2(1, 1)), f.x), f.y); }
// up: how much the surface looks at the sky, and how much that counts against the patches. far: 1 where the small crumbs would only shimmer.
float snow_by(vec3 w, float up, float far, float sky) {
	if (snow < 0.01) return 0.0;
	float here = snow * max(smoothstep(290.0, 240.0, w.x) * smoothstep(-235.0, -190.0, w.z), smoothstep(-845.0, -820.0, w.x) * smoothstep(-215.0, -235.0, w.x) * smoothstep(-286.0, -292.0, w.z)) * smoothstep(-1.9, -0.4, w.y) * step(w.y, 300.0); if (here < 0.01) return 0.0;
	float fine = sn_noise(w.xz * 0.21) * 0.55 + sn_noise(w.xz * 0.95 + 7.0) * 0.28 + mix(sn_noise(w.xz * 5.3), 0.5, far) * 0.17;
	return here * smoothstep(0.50, 0.70, fine * (1.1 - sky) + up * sky - 0.12);
}
float snow_on(vec3 w, float up, float far) { return snow_by(w, up, far, 0.55); }
vec3 snow_tone(vec3 w) { return vec3(0.60, 0.65, 0.75) * (0.90 + 0.10 * sn_noise(w.xz * 0.6)); }
float snow_town(vec3 w, float up, float far) { return snow_by(w, up, far, 0.42) * 0.92; }
