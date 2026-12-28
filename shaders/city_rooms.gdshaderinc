// Rooms that are not there: worked out for every point of a window from where you are looking. The same idea as shaders/window.gdshader in the old town.
global uniform float lights_on;		// 0 by day, 1 when the lamps are lit
global uniform float daylight;		// how bright it is outside
float h1(float n) { return fract(sin(n * 127.1 + 11.7) * 43758.5453); }
vec3 paint(float n) {		// wall colours, quiet ones
	n = fract(n); if (n < 0.18) return vec3(0.62, 0.55, 0.44); if (n < 0.34) return vec3(0.40, 0.50, 0.47); if (n < 0.50) return vec3(0.55, 0.37, 0.30); if (n < 0.66) return vec3(0.36, 0.42, 0.55); if (n < 0.82) return vec3(0.66, 0.62, 0.54); return vec3(0.52, 0.46, 0.56);
}

// A room of a flat. o: where on the pane, metres from its middle. who: two numbers of its own, and a fifth of its width and height.
vec4 room(vec3 n, vec3 eye, vec2 o, vec4 who, float own) {
	vec3 side = normalize(cross(vec3(0, 1, 0), n) + vec3(1e-6, 0.0, 0.0)), ray = normalize(eye); if (dot(ray, n) > 0.0) n = -n;
	vec2 w = who.zw * 5.0; float a = floor(who.x * 255.0 + 0.5) + floor(own * 97.0) * 7.0, b = floor(who.y * 255.0 + 0.5) + floor(own * 89.0) * 5.0; vec3 d = vec3(dot(ray, side), ray.y, max(-dot(ray, n), 0.02));
	float wide = max(w.x * 0.5 + 0.55, 1.5), up = max(w.y * 0.5 + 0.35, 1.25), down = max(w.y * 0.5 + 0.5, 1.35), deep = 2.6 + h1(a) * 2.2;
	float sx = (d.x < 0.0 ? -1.0 : 1.0), sy = (d.y < 0.0 ? -1.0 : 1.0), high = (d.y < 0.0 ? down : up);
	float tx = max(wide - sx * o.x, 0.0) / max(abs(d.x), 1e-4), ty = max(high - sy * o.y, 0.0) / max(abs(d.y), 1e-4), tz = deep / d.z, t = min(min(tx, ty), tz); vec3 h = vec3(o, 0.0) + d * t;
	vec3 wallc = paint(h1(a + 3.0)), c; vec3 face;
	if (t == tz) {
		c = wallc; face = vec3(0, 0, -1); float k = h1(b + 5.0); vec2 q = h.xy + vec2(0.0, down);
		if (k < 0.34) { float dx = (h1(b) - 0.5) * wide; if (abs(q.x - dx) < 0.42 && q.y < 2.05) c = mix(vec3(0.30, 0.19, 0.11), vec3(0.62, 0.60, 0.55), step(0.5, h1(b + 1.0))) * (abs(abs(q.x - dx) - 0.24) < 0.012 || abs(fract(q.y / 0.95) - 0.5) > 0.47 ? 0.6 : 1.0); }
		else if (k < 0.70) { vec2 m = vec2((h1(b) - 0.5) * wide * 0.7, 1.55 + h1(b + 2.0) * 0.2), r = vec2(0.34 + h1(b + 4.0) * 0.3, 0.26 + h1(b + 6.0) * 0.16), e = abs(q - m) - r; if (max(e.x, e.y) < 0.0) c = max(e.x, e.y) > -0.045 ? vec3(0.33, 0.22, 0.10) : mix(paint(h1(b + 8.0)) * 1.2, vec3(0.80, 0.74, 0.62), smoothstep(-0.3, 0.3, q.y - m.y + sin(q.x * 7.0 + b) * 0.06)); }
		else if (abs(q.x) < wide * 0.72 && q.y < 2.1) { float row = floor(q.y / 0.36), in_row = fract(q.y / 0.36), book = floor(q.x / 0.055 + h1(row + b) * 9.0); c = in_row < 0.08 ? vec3(0.20, 0.12, 0.07) : in_row < 0.62 + h1(book + row * 7.0) * 0.28 ? paint(h1(book * 1.7 + row * 3.1)) * 0.85 : vec3(0.07, 0.05, 0.04); }
	} else if (t == tx) { c = wallc * 0.82; face = vec3(-sx, 0, 0); }
	else if (sy > 0.0) { c = vec3(0.74, 0.72, 0.68); face = vec3(0, -1, 0); }
	else { c = vec3(0.26, 0.16, 0.09) * (0.75 + 0.35 * h1(floor(h.x / 0.14) + b)); face = vec3(0, 1, 0); if (abs(h.x) < wide * 0.55 && abs(h.z - deep * 0.5) < deep * 0.28) c = paint(h1(b + 9.0)) * vec3(0.9, 0.55, 0.5); }
	if (t == tz || t == tx) c *= h.y + down < 0.12 ? 0.55 : 1.0;
	float on = step(0.42, h1(a * 1.3 + b)) * lights_on; vec3 lamp = vec3((h1(a + 7.0) - 0.5) * 0.8, up - 0.55, deep * 0.5) - h; float far2 = dot(lamp, lamp); vec3 warm = mix(vec3(1.0, 0.46, 0.14), vec3(1.0, 0.68, 0.34), h1(b + 12.0)); if (h1(a + b * 2.0) > 0.93) warm = vec3(0.45, 0.62, 1.0);
	vec3 lit = c * (daylight * 0.30 * exp(-max(h.z, 0.0) * 0.55) * (0.5 + 0.5 * max(face.z * -1.0, 0.25)) + on * warm * 2.3 * (0.25 + 0.75 * max(dot(normalize(lamp), face), 0.0)) / (0.6 + far2 * 0.55));
	vec2 k = o + d.xy * (0.10 / d.z); float half_ = w.x * 0.5, folds = 0.78 + 0.22 * sin(k.x * 46.0 + sin(k.x * 13.0 + a) * 2.0), open = mix(0.30, 0.72, h1(a + 21.0)), cur = step(half_ * open, abs(k.x)) * step(0.45, h1(b + 17.0)); vec3 cloth_ = mix(vec3(0.80, 0.76, 0.68), paint(h1(a + 5.0)), step(0.5, h1(b + 19.0)));
	lit = mix(lit, cloth_ * folds * (daylight * 0.34 + on * warm * 0.42), cur); float net = step(0.72, h1(a + 31.0)) * (1.0 - cur) * smoothstep(0.06, -0.02, k.y); lit = mix(lit, vec3(0.85) * (0.85 + 0.15 * folds) * (daylight * 0.32 + on * warm * 0.36), net * 0.62);
	float grazing = pow(1.0 - clamp(d.z, 0.0, 1.0), 5.0); return vec4(lit * (1.0 - 0.9 * grazing) * vec3(0.92, 0.97, 0.95), 1.0);
}

// ---- shops ----------------------------------------------------------------------------------------------------------------
// What is behind the counter of each of the 64 shops of MuseTrades: 0 books, 1 jars, 2 boxes, 3 a kitchen, 4 plants, 5 clothes, 6 pictures, 7 machines, 8 a fine hall
const int SHOP_KIND[64] = { 3,3,2,1,1,3,0,4,5,3,1,3,3,2,1,6, 1,1,2,6,0,3,3,3,4,5,7,1,2,8,8,8, 6,0,7,7,6,1,5,6,1,8,1,1,3,3,3,6, 2,2,2,0,6,7,6,6,1,3,1,5,8,6,2,2 };
vec3 bright(float n) { vec3 c = 0.5 + 0.5 * cos(6.2832 * (fract(n) + vec3(0.0, 0.33, 0.67))); return mix(vec3(0.62), c, 0.72) * 0.85; }

// The wall of a shop. q: metres along it and up from the floor
vec3 shop_wall(vec2 q, int kind, float k, vec3 wallc, vec3 wood_, out float shine) {
	shine = 0.0; vec3 c = wallc * (q.y < 0.95 ? 0.72 : 1.0); if (abs(q.y - 0.97) < 0.035 || q.y < 0.14) c = wood_ * 0.9;
	if (kind == 0) {		// books, back to back
		float row = floor((q.y - 0.12) / 0.36), r = fract((q.y - 0.12) / 0.36), part = floor(q.x / 0.31 + row * 0.37), wide = mix(0.030, 0.058, h1(part + row * 7.0 + k)), cell = floor(q.x / wide), in_ = fract(q.x / wide), post = abs(fract(q.x / 1.24) - 0.5);
		if (q.y > 0.12 && q.y < 2.64) { float tall = 0.58 + 0.32 * h1(cell * 1.7 + row * 3.1 + k); c = vec3(0.045, 0.030, 0.022); if (r > 0.09 && r < 0.09 + tall && h1(cell * 3.3 + row * 11.0 + k) > 0.07) { c = mix(paint(h1(cell * 1.7 + row * 3.1 + k)), bright(h1(cell * 5.1 + row)), 0.45) * (0.62 + 0.5 * sin(in_ * 3.1416)); if (abs(r - 0.09 - tall * 0.78) < 0.025) c = vec3(0.72, 0.58, 0.28); } if (r < 0.09) c = wood_; if (post > 0.482) c = wood_ * 1.1; }
	} else if (kind == 1) {		// jars, tins and bottles
		float row = floor((q.y - 0.30) / 0.40), r = fract((q.y - 0.30) / 0.40) * 0.40, wide = 0.125 + 0.035 * h1(row + k * 3.0), cell = floor(q.x / wide), in_ = (fract(q.x / wide) - 0.5) * wide, post = abs(fract(q.x / 1.5) - 0.5), id = cell + row * 31.0 + k * 7.0;
		if (q.y > 0.30 && q.y < 2.70) { float tall = 0.17 + 0.13 * h1(id), fat = 0.036 + 0.018 * h1(id * 1.3), neck = r > 0.035 + tall * 0.72 ? 0.55 : 1.0; c = wood_ * 0.30; if (r > 0.035 && r < 0.035 + tall && abs(in_) < fat * neck) { float round_ = sqrt(max(1.0 - in_ * in_ / (fat * fat * neck * neck), 0.0)); c = bright(h1(id * 2.3) * 0.55 + k * 0.17) * (0.35 + 0.65 * round_); if (r > 0.035 + tall * 0.90) c = vec3(0.70, 0.52, 0.24) * round_; else if (abs(r - 0.035 - tall * 0.36) < tall * 0.15) c = vec3(0.86, 0.82, 0.72) * (0.5 + 0.5 * round_); } if (r < 0.035) c = wood_; if (post > 0.486) c = wood_ * 1.1; }
	} else if (kind == 2) {		// boxes and drawers
		float row = floor((q.y - 0.10) / 0.52), r = fract((q.y - 0.10) / 0.52), wide = 0.34 + 0.28 * h1(row + k), cell = floor(q.x / wide), in_ = fract(q.x / wide), id = cell + row * 17.0 + k;
		if (q.y > 0.10 && q.y < 2.70) { float tall = 0.52 + 0.36 * h1(id * 1.9); c = wood_ * 0.28; if (r > 0.07 && r < 0.07 + tall && in_ > 0.05 && in_ < 0.95) { c = mix(vec3(0.60, 0.44, 0.27), bright(h1(id)), step(0.62, h1(id * 3.7)) * 0.8) * (0.80 + 0.25 * h1(id * 5.0)); if (abs(in_ - 0.5) < 0.045) c *= 1.35; if (abs(in_ - 0.72) < 0.11 && abs(r - 0.07 - tall * 0.5) < 0.09) c = vec3(0.88, 0.86, 0.80); } if (r < 0.07) c = vec3(0.36, 0.37, 0.39); }
	} else if (kind == 3) {		// tiles, and what there is to eat today on black boards
		vec2 b = vec2(q.x / 0.20 + 0.5 * floor(q.y / 0.10), q.y / 0.10), f = fract(b); c = mix(vec3(0.80, 0.79, 0.74), bright(k * 0.31), step(q.y, 1.25) * 0.55) * (0.90 + 0.12 * h1(floor(b.x) + floor(b.y) * 9.0)); if (f.x < 0.035 || f.y < 0.07) c *= 0.62;
		vec2 m = vec2(q.x - (floor(q.x / 1.3) + 0.5) * 1.3, q.y - 2.18), e = abs(m) - vec2(0.55, 0.42); if (max(e.x, e.y) < 0.0) { c = max(e.x, e.y) > -0.04 ? wood_ : vec3(0.030, 0.034, 0.032); float line = floor((m.y + 0.40) / 0.085), id = line + floor(q.x / 1.3) * 13.0 + k; if (max(e.x, e.y) < -0.07 && fract((m.y + 0.40) / 0.085) < 0.42) { if (line > 7.5) { if (abs(m.x) < 0.30) c = vec3(0.92, 0.72, 0.30); } else if ((m.x + 0.46 < 0.30 + 0.30 * h1(id) || m.x > 0.32) && fract(m.x * 21.0 + h1(id)) > 0.24) c = vec3(0.80, 0.79, 0.74); } shine = 0.25; }
		if (q.y > 1.42 && q.y < 1.50) c = wood_ * 0.8; if (q.y >= 1.50 && q.y < 1.66) { float cell = floor(q.x / 0.13); if (abs(fract(q.x / 0.13) - 0.5) < 0.33 && q.y < 1.55 + 0.10 * h1(cell + k)) c = mix(vec3(0.86, 0.84, 0.78), bright(h1(cell * 1.3 + k)), 0.5) * (0.6 + 0.4 * sin(fract(q.x / 0.13) * 3.1416)); }
	} else if (kind == 4) {		// green from the floor to the ceiling
		float n = 0.0, a = 1.0; vec2 p = q * 5.0 + k; for (int i = 0; i < 3; i++) { vec2 g = floor(p), f = fract(p) - 0.5; float w = h1(g.x + g.y * 57.0 + float(i) * 9.0); f = mat2(vec2(cos(w * 6.0), sin(w * 6.0)), vec2(-sin(w * 6.0), cos(w * 6.0))) * f; n = max(n, smoothstep(0.42, 0.10, length(f * vec2(1.0, 2.4))) * (0.45 + 0.55 * w) * a); p = p * 1.7 + 3.1; a *= 0.86; }
		c = mix(vec3(0.025, 0.045, 0.022), mix(vec3(0.10, 0.27, 0.07), vec3(0.36, 0.52, 0.16), n), n); vec2 g = floor(q * vec2(7.0, 6.0)); if (h1(g.x * 3.0 + g.y * 41.0 + k) > 0.80 && length(fract(q * vec2(7.0, 6.0)) - 0.5) < 0.30) c = bright(h1(g.x + g.y * 3.0 + k)) * 1.1; float row = fract(q.y / 0.72); if (row < 0.055) c = wood_; else if (row < 0.27 && abs(fract(q.x / 0.34) - 0.5) < 0.30 - row * 0.2) c = vec3(0.56, 0.26, 0.14) * (0.6 + 0.4 * sin(fract(q.x / 0.34) * 3.1416));
	} else if (kind == 5) {		// clothes on two rails
		float up = step(1.62, q.y), y = q.y - (up > 0.5 ? 1.62 : 0.42), cell = floor(q.x / 0.085), in_ = fract(q.x / 0.085), id = cell + up * 77.0 + k, long = 0.62 + 0.30 * h1(id * 1.9); if (y > 0.98 - long && y < 0.98 && h1(id * 7.0) > 0.10) { c = mix(paint(h1(id * 2.1)), bright(h1(id)), 0.35) * (0.45 + 0.65 * sin(in_ * 3.1416)); if (y > 0.93 - 0.05 * in_) c = wallc * 0.6; } if (abs(y - 1.0) < 0.012) { c = vec3(0.78, 0.66, 0.40); shine = 0.2; }
	} else if (kind == 6) {		// pictures
		float cell = floor(q.x / 0.95), id = cell + k * 3.0; vec2 m = vec2(q.x - (cell + 0.5) * 0.95, q.y - 1.72 - 0.10 * h1(id)), r = vec2(0.24 + 0.16 * h1(id * 1.7), 0.28 + 0.22 * h1(id * 2.9)), e = abs(m) - r; float o = max(e.x, e.y); if (o < 0.0) { c = o > -0.035 ? vec3(0.62, 0.44, 0.18) : o > -0.085 ? vec3(0.88, 0.86, 0.80) : mix(bright(h1(id * 4.3)), bright(h1(id * 6.1)), smoothstep(-0.12, 0.12, m.y + 0.09 * sin(m.x * 13.0 + id))); if (o < -0.085 && length(m - vec2(0.06, 0.08)) < 0.075) c = bright(h1(id * 8.7)) * 1.15; }
	} else if (kind == 7) {		// things with lights
		c = vec3(0.085, 0.090, 0.115); float cell = floor(q.x / 0.78), id = cell + k; vec2 m = vec2(q.x - (cell + 0.5) * 0.78, q.y - 1.28); if (abs(m.x) < 0.34 && q.y < 1.86) { c = bright(h1(id * 3.1)) * 0.34; vec2 e = abs(m) - vec2(0.25, 0.20); if (max(e.x, e.y) < 0.0) { c = bright(h1(floor(m.x * 24.0) + floor(m.y * 24.0) * 7.0 + id)) * 0.8 * step(0.45, h1(floor(m.x * 24.0) * 3.0 + floor(m.y * 24.0) * 13.0 + id)) + vec3(0.03, 0.06, 0.12); shine = 1.0; } else if (abs(q.y - 0.92) < 0.03 && abs(fract(m.x * 9.0) - 0.5) < 0.22) { c = bright(floor(m.x * 9.0) * 0.21); shine = 0.8; } } if (abs(q.y - 2.35) < 0.03) { c = bright(k * 0.23); shine = 1.0; }
	} else {		// panels, pilasters and gold
		float x = fract(q.x / 1.7) - 0.5, o = abs(x) * 1.7; c = wood_ * (0.85 + 0.2 * h1(floor(q.x / 0.12))); vec2 e = vec2(o - 0.60, abs(q.y - 1.65) - 0.78); if (max(e.x, e.y) < 0.0) c = max(e.x, e.y) > -0.03 ? vec3(0.66, 0.48, 0.20) : wallc; if (o > 0.72) c = vec3(0.74, 0.70, 0.60) * (0.70 + 0.30 * sin(o * 90.0)); if (q.y > 2.62) c = q.y < 2.70 ? vec3(0.66, 0.48, 0.20) : vec3(0.78, 0.74, 0.64);
	}
	return c;
}

// Somebody who stands there. q: metres from the point between the feet; n: who it is; a: 0 where nobody is
vec4 shop_person(vec2 q, float n, vec3 apron, float serves) {
	q.y /= 0.94 + 0.10 * h1(n * 3.0); q.x += (q.y - 0.9) * 0.02 * sin(TIME * 0.7 + n * 9.0); float x = abs(q.x); vec3 skin_ = mix(vec3(0.78, 0.56, 0.43), vec3(0.30, 0.18, 0.12), h1(n * 5.3) * h1(n * 2.1)), hair = mix(vec3(0.07, 0.045, 0.03), vec3(0.48, 0.31, 0.14), h1(n * 7.7) * h1(n * 1.1)), top = mix(paint(h1(n * 2.9)), bright(h1(n * 4.7)), 0.4);
	vec2 hd = (q - vec2(0.0, 1.60)) / vec2(0.098, 0.130); float r = length(hd); vec4 c = vec4(0.0);
	float waist = 0.155 + 0.055 * smoothstep(1.02, 1.36, q.y) - 0.13 * smoothstep(1.36, 1.46, q.y); if (q.y > 0.80 && q.y < 1.46 && x < waist) { c = vec4(top * (0.55 + 0.5 * sqrt(1.0 - x * x / (waist * waist))), 1.0); if (serves > 0.5 && x < 0.115 && q.y < 1.30) c.rgb = apron * (0.7 + 0.3 * sqrt(1.0 - x * x / 0.0135)); }
	float ax = x - 0.215 - 0.02 * (1.35 - q.y); if (abs(ax) < 0.042 && q.y > 0.84 && q.y < 1.40) c = vec4((q.y < 1.02 ? skin_ : top * 0.85) * (0.6 + 0.4 * sqrt(1.0 - ax * ax / 0.00177)), 1.0);
	if (q.y <= 0.82 && q.y > 0.0 && abs(x - 0.075) < 0.068) c = vec4((q.y < 0.07 ? vec3(0.05) : vec3(0.10, 0.12, 0.17) + 0.10 * h1(n * 6.1)) * (0.6 + 0.4 * sqrt(1.0 - pow((x - 0.075) / 0.068, 2.0))), 1.0); if (x < 0.045 && q.y > 1.40 && q.y < 1.52) c = vec4(skin_ * 0.75, 1.0);
	if (length(hd * vec2(0.90, 0.88) - vec2(0.0, 0.10)) < 1.0) c = vec4(hair * (0.7 + 0.4 * max(hd.y, 0.0)), 1.0); if (r < 0.95 && hd.y < 0.42 + 0.12 * sin(hd.x * 3.0 + n)) c = vec4(skin_ * (0.62 + 0.45 * sqrt(max(1.0 - r * r, 0.0))), 1.0); if (length((vec2(x, q.y) - vec2(0.037, 1.612)) / vec2(0.011, 0.014)) < 1.0) c = vec4(vec3(0.03), 1.0); return c;
}

// The inside of a shop behind its window display. o: metres from its middle and from its floor; half_: half as wide as it is.
vec3 hall(vec3 n, vec3 eye, vec2 o, vec4 who, float half_, float shop, float own) {
	vec3 side = normalize(cross(vec3(0, 1, 0), n) + vec3(1e-6, 0.0, 0.0)), ray = normalize(eye); vec3 d = vec3(dot(ray, side), ray.y, max(-dot(ray, n), 0.02)); int kind = SHOP_KIND[clamp(int(shop + 0.5), 0, 63)];
	float deep = 5.2, top = 3.3, sx = d.x < 0.0 ? -1.0 : 1.0, tx = max(half_ - sx * o.x, 0.0) / max(abs(d.x), 1e-4), ty = (d.y < 0.0 ? max(o.y, 0.0) : max(top - o.y, 0.0)) / max(abs(d.y), 1e-4), tz = deep / d.z, t = min(min(tx, ty), tz); vec3 h = vec3(o, 0.0) + d * t;
	float k = shop + floor(own * 13.0) * 0.37, shine = 0.0; vec3 wallc = mix(paint(h1(k + 2.0)), bright(h1(k * 1.9)), 0.18), wood_ = mix(vec3(0.36, 0.21, 0.11), vec3(0.16, 0.085, 0.045), h1(k + 4.0)), c;
	if (t == tz) c = shop_wall(vec2(h.x + 40.0, h.y), kind, k, wallc, wood_, shine); else if (t == tx) c = shop_wall(vec2(h.z + 20.0, h.y), kind == 3 ? 6 : kind, k + 5.0, wallc, wood_, shine) * 0.85;
	else if (d.y > 0.0) { c = kind == 8 ? vec3(0.82, 0.78, 0.68) : vec3(0.72, 0.69, 0.62); vec2 g = abs(fract(h.xz / 1.2) - 0.5); if (max(g.x, g.y) > 0.46) c *= kind == 7 ? 0.3 : 0.72; if (kind == 7) c *= 0.12; }
	else if (kind == 3 || kind == 1) { vec2 q = floor(h.xz / 0.34); c = mix(kind == 3 ? vec3(0.10, 0.10, 0.11) : wood_ * 1.3, vec3(0.66, 0.62, 0.54), mod(q.x + q.y, 2.0)) * 0.8; }
	else if (kind == 8 || kind == 7) { vec2 q = abs(fract(vec2(h.x + h.z, h.x - h.z) * 0.9) - 0.5); c = mix(kind == 8 ? vec3(0.38, 0.045, 0.055) : vec3(0.07, 0.05, 0.16), kind == 8 ? vec3(0.62, 0.42, 0.16) : bright(k * 0.29) * 0.4, step(0.44, max(q.x, q.y))); }
	else c = wood_ * 1.5 * (0.72 + 0.42 * h1(floor(h.x / 0.13) + floor(h.z / 1.6 + h1(floor(h.x / 0.13))) * 7.0));
	// a counter with somebody behind it, and one or two who have come to buy something
	float z0 = deep - 1.75, x0 = -half_ * 0.80, x1 = half_ * 0.30; if (h1(k + 8.0) > 0.5) { float q = -x0; x0 = -x1; x1 = q; } float buyers = 1.0 + floor(h1(k + 21.0) * 2.99);
	float zs = deep - 0.72, s = zs / d.z; if (s < t) { vec3 p = vec3(o, 0.0) + d * s; vec4 w = shop_person(p.xy - vec2(mix(x0, x1, 0.34 + 0.3 * h1(k + 9.0)), 0.0), k + 1.0, mix(vec3(0.85, 0.83, 0.78), bright(k * 0.31), 0.35), 1.0); if (w.a > 0.5) { c = w.rgb; t = s; h = p; shine = 0.0; } }
	if (kind != 8 && kind != 5) {
		if (d.y < 0.0) { s = (o.y - 1.04) / -d.y; if (s > 0.0 && s < t) { vec3 p = vec3(o, 0.0) + d * s; if (p.z > z0 && p.z < z0 + 0.62 && p.x > x0 && p.x < x1) { c = kind == 3 ? vec3(0.62, 0.62, 0.60) : wood_ * 1.6; t = s; h = p; shine = 0.0; } } }
		s = z0 / d.z; if (s < t) { vec3 p = vec3(o, 0.0) + d * s; if (p.x > x0 && p.x < x1 && p.y < 1.04) { float g = fract((p.x - x0) / 0.62); c = kind == 3 && p.y > 0.42 && p.y < 0.92 ? mix(vec3(0.42, 0.36, 0.28), bright(h1(floor((p.x - x0) / 0.155) + floor((p.y - 0.42) / 0.25) * 9.0 + k)), step(length(vec2(fract((p.x - x0) / 0.155) - 0.5, (fract((p.y - 0.42) / 0.25) - 0.30) * 1.5)), 0.36)) * 1.15 : (abs(g - 0.5) > 0.42 || p.y < 0.12 || p.y > 0.92 ? wood_ * 1.25 : wood_ * 0.85); t = s; h = p; shine = kind == 3 && p.y > 0.42 && p.y < 0.92 ? 0.22 : 0.0; } }
	}
	for (float i = 0.0; i < buyers; i += 1.0) { float z = mix(2.75, 1.25, h1(k * 1.3 + i * 3.7)); s = z / d.z; if (s < t) { vec3 p = vec3(o, 0.0) + d * s; vec4 w = shop_person(p.xy - vec2((h1(k * 2.3 + i * 5.1) * 1.5 - 0.75) * half_, 0.0), k * 3.0 + i * 17.0 + own * 31.0 + 5.0, vec3(0.5), 0.0); if (w.a > 0.5) { c = w.rgb; t = s; h = p; shine = 0.0; } } }
	// lamps hang from the ceiling in two rows
	vec3 warm = kind == 7 ? vec3(0.50, 0.52, 1.0) : kind == 6 || kind == 2 ? vec3(1.0, 0.86, 0.66) : vec3(1.0, 0.74, 0.44); float glow = 0.0, flat_ = step(0.5, h1(k + 14.0)); for (int i = 0; i < 2; i++) { float z = 1.3 + 1.7 * float(i); s = z / d.z; if (s < t) { vec3 p = vec3(o, 0.0) + d * s; float cx = (floor(p.x / 1.6) + 0.5) * 1.6; vec2 e = p.xy - vec2(cx, 2.58); if (abs(cx) < half_ - 0.2) { float shade = flat_ > 0.5 ? max(abs(e.x) * 0.62 + e.y * 0.55 - 0.02, abs(e.y) - 0.10) : length(e) - 0.150; glow = max(glow, flat_ > 0.5 ? smoothstep(0.012, 0.0, max(abs(e.x) - 0.17 + max(e.y, 0.0) * 1.2, abs(e.y + 0.02) - 0.075)) : smoothstep(0.012, 0.0, shade)); if (abs(e.x) < 0.008 && e.y > 0.12) c *= 0.25; } } }
	float lamps = (kind == 7 ? 0.20 : 0.34) + 0.95 * lights_on; vec3 lit = c * (daylight * 0.20 * exp(-h.z * 0.42) + warm * lamps * (0.40 + 0.60 * smoothstep(-0.4, 2.8, h.y))) + c * shine * (0.35 + 0.9 * lights_on); return mix(lit, warm * (1.1 + 1.6 * lights_on), glow);
}
