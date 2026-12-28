shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Thick, slow and full of bubbles. The froth goes round with the great arm that skims it; bubbles swell up, shine and pop, a few at a time and never all at once.
uniform vec3 deep_tone : source_color = vec3(0.20, 0.115, 0.045);
uniform vec3 tone : source_color = vec3(0.44, 0.285, 0.13);
uniform vec3 froth_tone : source_color = vec3(0.70, 0.55, 0.34);
uniform float froth : hint_range(0.0, 1.0) = 0.3;
uniform float swirl = 0.0;
uniform vec2 reach = vec2(12.0);
varying vec2 at;
varying vec2 here;

float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { return vn(p) * 0.52 + vn(p * 2.03 + 7.1) * 0.27 + vn(p * 4.11 + 3.7) * 0.14 + vn(p * 8.3 + 1.9) * 0.07; }

// how far away the nearest cell wall is: the skins of many small bubbles side by side
vec4 cells(vec2 p) {		// .x: from the nearest middle, .y: to the wall, .zw: which way the middle is
	vec2 i = floor(p), f = fract(p), to = vec2(0.0); float a = 8.0, b = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); vec2 o = vec2(h1(i + g), h1(i + g + 17.3)); vec2 v = g + o * 0.86 - f; float d = length(v); if (d < a) { b = a; a = d; to = v; } else if (d < b) { b = d; } }
	return vec4(a, b - a, to);
}

// one of the two copies of the froth: how it shines, how it is domed, and how small its bubbles are
struct Froth { float skin; vec2 domes; float small; vec2 bump; float pale; float shade; };
Froth froth_at(vec2 fq, float far) {
	Froth o; vec2 fw = fq + 0.10 * vec2(vn(fq * 4.0), vn(fq * 4.0 + 5.0)); vec4 c1 = cells(fw * 5.0), c2 = cells(fw * 14.0); o.small = smoothstep(0.22, 0.50, vn(fq * 1.7 + 4.0) * 0.7 + vn(fq * 5.0) * 0.3);
	o.skin = mix(mix(smoothstep(-0.10, 0.20, c1.y), smoothstep(-0.15, 0.24, c2.y), o.small), 0.82, far); o.domes = -mix(c1.zw, c2.zw, o.small) * mix(smoothstep(0.0, 0.10, c1.y), smoothstep(0.0, 0.12, c2.y), o.small);
	float b1 = vn(fq * 3.1); o.bump = vec2(vn(fq * 3.1 + vec2(0.12, 0.0)) - b1, vn(fq * 3.1 + vec2(0.0, 0.12)) - b1);
	o.pale = smoothstep(0.35, 0.75, vn(fq * 0.45 + 2.0) * 0.6 + vn(fq * 1.9) * 0.4); o.shade = 0.88 + 0.22 * vn(fq * 1.3); return o;
}

void vertex() {
	here = VERTEX.xz; at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; float t = TIME; float edge = 1.0 - smoothstep(0.90, 1.0, length(here / reach));
	VERTEX.y += ((sin(at.x * 0.9 + t * 0.9) + sin(at.y * 1.1 - t * 0.7)) * 0.018 + sin(at.x * 0.37 - at.y * 0.43 + t * 0.5) * 0.02) * edge;
}

void fragment() {
	float t = TIME, far = smoothstep(18.0, 70.0, -VERTEX.z); vec2 q = at;
	// round and round: two copies of the same picture, each turned back before it is wound up too tightly
	float r = length(here), turn = 0.05 * swirl * (1.0 + 4.0 / (2.0 + r)); float pa = fract(t / 24.0), pb = fract(t / 24.0 + 0.5), mixb = abs(pa - 0.5) * 2.0; float aa = turn * (pa - 0.5) * 24.0, ab = turn * (pb - 0.5) * 24.0;
	vec2 qa = mat2(vec2(cos(aa), sin(aa)), vec2(-sin(aa), cos(aa))) * here, qb = mat2(vec2(cos(ab), sin(ab)), vec2(-sin(ab), cos(ab))) * here + 31.7; if (swirl < 0.5) { qa = at + vec2(t * 0.05, t * 0.03); qb = at - vec2(t * 0.04, t * 0.055) + 31.7; }
	float na = fb(qa * 0.33 + 0.8 * vec2(vn(qa * 0.21), vn(qa * 0.21 + 9.0))), nb = fb(qb * 0.33 + 0.8 * vec2(vn(qb * 0.21), vn(qb * 0.21 + 9.0))), n = mix(na, nb, mixb);
	float rim = 1.0 - smoothstep(0.0, 1.3, reach.x == reach.y ? reach.x - r : min(reach.x - abs(here.x), reach.y - abs(here.y)));
	float lay = smoothstep(0.66 - froth * 0.42, 0.78 - froth * 0.36, n + rim * 0.16);			// where the froth lies
	// from one copy to the other in four seconds; in between only one of them is needed
	float over = smoothstep(0.34, 0.66, mixb); Froth fr; if (over < 1.0) fr = froth_at(qa, far); if (over > 0.0) { Froth g = froth_at(qb, far); if (over < 1.0) { fr.skin = mix(fr.skin, g.skin, over); fr.domes = mix(fr.domes, g.domes, over); fr.small = mix(fr.small, g.small, over); fr.bump = mix(fr.bump, g.bump, over); fr.pale = mix(fr.pale, g.pale, over); fr.shade = mix(fr.shade, g.shade, over); } else fr = g; }
	// the big ones
	vec2 bend = vec2(0.0); float in_it = 0.0, ring = 0.0, glint = 0.0;
	for (int i = 0; i < 3; i++) {
		float s = 0.62 + 0.55 * float(i); vec2 g = at * s + vec2(float(i) * 5.3, float(i) * 2.1), cell = floor(g), f = fract(g) - 0.5; float h = h1(cell + float(i) * 11.0), h2 = h1(cell + 71.0), life = fract(t * (0.10 + 0.13 * h2) + h * 9.0);
		float round_ = floor(t * (0.10 + 0.13 * h2) + h * 9.0), on = step(0.52, h1(cell + round_ * 3.1)); vec2 o = (vec2(h1(cell + round_), h1(cell - round_)) - 0.5) * 0.36, d = f - o; float dist = length(d), big = 0.03 + 0.30 * pow(min(life / 0.86, 1.0), 0.6) * (0.35 + 0.65 * h2);
		float dome = on * step(life, 0.86) * smoothstep(big, big - 0.02, dist), popped = on * step(0.86, life) * smoothstep(0.05, 0.0, abs(dist - big * (1.0 + (life - 0.86) * 4.0))) * (1.0 - (life - 0.86) / 0.14);
		bend += d / big * dome + d / max(dist, 0.01) * popped * 0.8; in_it = max(in_it, dome); ring = max(ring, max(popped, dome * smoothstep(big * 0.78, big, dist)));
	}
	vec2 tilt = -fr.bump * mix(1.5, 1.2, lay) * (1.0 - far) + fr.domes * mix(0.9, 0.55, fr.small) * lay * (1.0 - far) + bend * 0.75 * (1.0 - far * 0.6);
	vec3 thick = mix(deep_tone, tone, smoothstep(0.30, 0.72, n) * 0.8 + 0.1); vec3 foam = mix(froth_tone, tone, 0.45 * fr.pale) * (0.58 + 0.46 * fr.skin) * fr.shade; vec3 c = mix(thick, foam, lay); c = mix(c, mix(tone, froth_tone, 0.35), in_it * 0.55); c = mix(c, froth_tone * 1.05, ring * 0.55); c *= 1.0 - 0.35 * rim * (1.0 - lay);
	ALBEDO = c; vec3 up = normalize(vec3(tilt.x, 1.0, tilt.y)); NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz); ROUGHNESS = mix(mix(0.24, 0.34, lay), 0.09, in_it); SPECULAR = 0.5;
}
