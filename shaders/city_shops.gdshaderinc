// What is behind the goods in a shop window: a room 5.2 m deep that is not there. Its walls, its counter, what stands about, who is in it and its lamps are photographs of real pieces
// (tools/city_dress/pieces_room.py, shoot_rooms.gd), each put back to where it stood, so that they shift against each other when you walk by.
// Needs skin, stuff and feel of city.gdshader (the floors are the ones of the streets), and h1() and lights_on of city_rooms.gdshaderinc.
uniform sampler2DArray rooms : source_color, filter_linear_mipmap_anisotropic, repeat_enable;		// walls, 8 m x 3.3125 m, that join round at the ends
uniform sampler2DArray stock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;		// 8 m x 2 m, alpha multiplied in: a counter (4 m) and two things (2 m each); then three rows of people, 1 m each; then lamps
const float DEEP = 5.2, TOP = 3.3, PEOPLE = 18.0, LAMPS = 21.0, BAR = 3.62;
// Which of the eighteen rooms each of the 64 shops of MuseTrades has: 0 books, 1 jars, 2 boxes, 3 kitchen, 4 green, 5 clothes, 6 gallery, 7 laundry, 8 a fine hall, 9 workshop, 10 music, 11 bakery, 12 curios, 13 fish, 14 barber, 15 wool, 16 toys, 17 pets
const int SHOP_ROOM[64] = { 11,11,2,1,16,11,0,4,5,3,10,13,11,9,17,12, 1,1,2,16,10,3,3,11,4,5,7,1,9,8,8,8, 6,0,16,16,16,12,5,12,12,12,12,1,11,3,3,6, 9,9,9,0,14,16,2,14,8,3,1,15,8,6,2,9 };
const float SHOP_LAMP[18] = { 6.0,0.0,5.0,3.0,2.0,4.0,7.0,1.0,4.0,5.0,6.0,2.0,4.0,0.0,1.0,2.0,3.0,0.0 };
// what lies on the floor: a layer of the skin, its colour, and the colour of every other square of 0.42 m
const int SHOP_FLOOR[18] = { 11,14,10,14,16,11,5,14,5,10,11,14,10,14,14,11,9,14 };
const vec3 FLOOR_A[18] = { vec3(0.22,0.12,0.06),vec3(0.55,0.42,0.28),vec3(0.34,0.27,0.19),vec3(0.62,0.60,0.54),vec3(0.42,0.39,0.33),vec3(0.36,0.22,0.12),vec3(0.52,0.50,0.47),vec3(0.70,0.74,0.76),vec3(0.62,0.56,0.46),vec3(0.36,0.28,0.19),vec3(0.24,0.12,0.06),vec3(0.62,0.54,0.42),vec3(0.24,0.15,0.08),vec3(0.50,0.60,0.62),vec3(0.66,0.63,0.56),vec3(0.42,0.29,0.17),vec3(0.80,0.56,0.20),vec3(0.60,0.62,0.52) };
const vec3 FLOOR_B[18] = { vec3(0.22,0.12,0.06),vec3(0.26,0.15,0.09),vec3(0.34,0.27,0.19),vec3(0.075,0.075,0.08),vec3(0.42,0.39,0.33),vec3(0.36,0.22,0.12),vec3(0.52,0.50,0.47),vec3(0.12,0.34,0.42),vec3(0.30,0.055,0.050),vec3(0.36,0.28,0.19),vec3(0.24,0.12,0.06),vec3(0.42,0.15,0.09),vec3(0.24,0.15,0.08),vec3(0.13,0.27,0.36),vec3(0.055,0.055,0.06),vec3(0.42,0.29,0.17),vec3(0.16,0.46,0.50),vec3(0.24,0.40,0.32) };

// one of the pictures that stand in the room. q: metres from its left end and from the floor; from, wide: where in the row it begins and ends
vec4 cut(vec2 q, float from, float wide, float row, vec2 gx, vec2 gy) {
	if (q.x < 0.0 || q.x > wide || q.y < -0.05 || q.y > 1.93) return vec4(0.0); return textureGrad(stock, vec3((from + q.x) / 8.0, 1.0 - (q.y + 0.06) / 2.0, row), gx / vec2(8.0, -2.0), gy / vec2(8.0, -2.0));
}

// The inside of a shop behind its window display. o: metres from its middle and from its floor; half_: half as wide as it is.
vec3 hall(vec3 n, vec3 eye, vec2 o, float half_, float sign_, float own, vec2 ox, vec2 oy, vec3 ex, vec3 ey) {
	vec3 side = normalize(cross(vec3(0, 1, 0), n) + vec3(1e-6, 0.0, 0.0)); mat3 into = mat3(side, vec3(0, 1, 0), -n); vec3 d = eye * into; float dz = max(d.z, 0.02 * length(d)); vec2 a = d.xy / dz, ax = ((ex * into).xy - a * dot(ex, -n)) / dz, ay = ((ey * into).xy - a * dot(ey, -n)) / dz;		// where a ray is after one metre inwards, and how that changes from point to point
	int kind = SHOP_ROOM[int(sign_ + 0.5) & 63]; float row = float(kind), k = sign_ * 1.37 + floor(own * 61.0), turn = h1(k + 8.0) > 0.5 ? -1.0 : 1.0, slide = floor(h1(k + 3.0) * 8.0);
	float tx = (half_ - sign(d.x) * o.x) / max(abs(a.x), 1e-4), ty = (a.y < 0.0 ? max(o.y, 0.0) : max(TOP - o.y, 0.0)) / max(abs(a.y), 1e-4), t = min(min(tx, ty), DEEP); vec2 p = o + a * t; vec3 c; float shade = 1.0;
	// how far the counter goes, in the direction q = x * turn, from the left wall. In a hall there is one on each side
	float bar = clamp(half_ * 1.15, 1.7, 4.0); bool both = half_ > 5.4;
	#define ACROSS(x) (both ? -abs(x) : (x) * turn)
	#define SIGN_(x) (both ? ((x) > 0.0 ? -1.0 : 1.0) : turn)
	// two rows of things that stand about: every cell one, in turns nearer and further
	float cells = max(floor(half_ * 2.0 / 3.3 + 0.35), 1.0), cell = half_ * 2.0 / cells, many = max(floor(half_ * 2.0 / 1.45), 1.0), gap = half_ * 2.0 / many;
	if (t == DEEP) { c = textureGrad(rooms, vec3((p.x + slide) / 8.0, 1.0 - p.y / 3.3125, row), (ox + ax * DEEP) / vec2(8.0, -3.3125), (oy + ay * DEEP) / vec2(8.0, -3.3125)).rgb; }
	else if (t == tx) {
		float s = sign(d.x), w = s * half_ - o.x, e = 1.0 / a.x; vec2 g = vec2(e, a.y * e), gx = vec2(-ax.x * e * e, (ax.y - g.y * ax.x) * e) * w - g * ox.x + vec2(0.0, ox.y), gy = vec2(-ay.x * e * e, (ay.y - g.y * ay.x) * e) * w - g * oy.x + vec2(0.0, oy.y);
		c = textureGrad(rooms, vec3((-s * t + slide + 3.0) / 8.0, 1.0 - p.y / 3.3125, row), vec2(-s * gx.x, gx.y) / vec2(8.0, -3.3125), vec2(-s * gy.x, gy.y) / vec2(8.0, -3.3125)).rgb * 0.86;
	} else {
		float e = 1.0 / a.y, w = (a.y < 0.0 ? 0.0 : TOP) - o.y; vec2 q = vec2(p.x, t), g = vec2(a.x * e, e), gx = vec2((ax.x - g.x * ax.y) * e, -ax.y * e * e) * w - g * ox.y + vec2(ox.x, 0.0), gy = vec2((ay.x - g.x * ay.y) * e, -ay.y * e * e) * w - g * oy.y + vec2(oy.x, 0.0);
		if (a.y > 0.0) { c = vec3(0.74, 0.71, 0.65) * stuff[7].rgb * textureGrad(skin, vec3(q / 3.0, 7.0), gx / 3.0, gy / 3.0).rgb; c *= 1.0 - 0.30 * lights_on; if (kind == 9 || kind == 2 || kind == 13) c *= vec3(0.42, 0.40, 0.38); float beam = abs(fract(q.y / 1.3) - 0.5); if (kind == 0 || kind == 11 || kind == 12 || kind == 9) { if (beam > 0.42) c = vec3(0.16, 0.095, 0.055); else c *= 0.75 + 0.25 * smoothstep(0.42, 0.30, beam); } }
		else {
			int l = SHOP_FLOOR[kind]; vec2 f = floor(q / 0.42); c = mix(FLOOR_A[kind], FLOOR_B[kind], mod(f.x + f.y, 2.0)) * stuff[l].rgb * textureGrad(skin, vec3(q * feel[l].z, float(l)), gx * feel[l].z, gy * feel[l].z).rgb;
			float u = ACROSS(q.x) + half_; shade *= 1.0 - 0.62 * smoothstep(0.34, 0.0, max(max(u - bar, 0.0), abs(q.y - BAR - 0.15) - 0.30));		// what stands on the floor darkens it
			for (int i = 0; i < 2; i++) { float z = i == 0 ? 2.55 : 1.55, id = floor((q.x + half_) / cell); if (mod(id + float(i), 2.0) > 0.5 || (cells < 2.0 && i == 0)) continue; vec2 m = vec2(q.x + half_ - (id + 0.5) * cell, q.y - z); shade *= 1.0 - 0.55 * smoothstep(1.25, 0.35, length(m * vec2(1.0, 2.2))); }
			for (int i = 0; i < 2; i++) { float z = i == 0 ? 2.95 : 2.05, id = floor((q.x + half_) / gap), r = h1(id * 3.1 + k * 1.7 + float(i) * 9.0); if (r > (i == 0 ? 0.62 : 0.34)) continue; vec2 m = vec2(q.x + half_ - (id + 0.5 + (r - 0.3) * 0.5) * gap, q.y - z); shade *= 1.0 - 0.6 * smoothstep(0.42, 0.05, length(m)); }
		}
	}
	vec3 light = vec3(1.0); float far_ = t; c *= shade; vec3 sum = c; float reach = t;
	// from the back to the front, each laid over what is behind it. deep_: how far the ray went to what is seen
	float z = DEEP - 0.70; if (z < reach) { vec2 q = o + a * z; float u = ACROSS(q.x) + half_ - bar * (0.30 + 0.35 * h1(k + 9.0)), who = floor(h1(k + 17.0) * 8.0); vec4 s = cut(vec2(u + 0.5, q.y), who, 1.0, PEOPLE, (ox + ax * z) * vec2(SIGN_(q.x), 1.0), (oy + ay * z) * vec2(SIGN_(q.x), 1.0)); sum = sum * (1.0 - s.a) + s.rgb; far_ = mix(far_, z, s.a); }
	z = BAR; if (z < reach) { vec2 q = o + a * z; float u = ACROSS(q.x) + half_; vec4 s = cut(vec2(u, q.y), 0.0, bar, row, (ox + ax * z) * vec2(SIGN_(q.x), 1.0), (oy + ay * z) * vec2(SIGN_(q.x), 1.0)); sum = sum * (1.0 - s.a) + s.rgb; far_ = mix(far_, z, s.a); }
	for (int i = 0; i < 4; i++) {
		z = i == 0 ? 2.95 : i == 1 ? 2.55 : i == 2 ? 2.05 : 1.55; if (z >= reach) continue; vec2 q = o + a * z, gx = ox + ax * z, gy = oy + ay * z; vec4 s = vec4(0.0);
		if (i == 0 || i == 2) { float id = floor((q.x + half_) / gap), r = h1(id * 3.1 + k * 1.7 + (i == 0 ? 0.0 : 9.0)); if (r < (i == 0 ? 0.62 : 0.34)) { float who = floor(h1(id * 7.7 + k + float(i)) * 16.0); s = cut(vec2(q.x + half_ - (id + 0.5 + (r - 0.3) * 0.5) * gap + 0.5, q.y / (0.95 + 0.10 * h1(who + k))), mod(who, 8.0), 1.0, PEOPLE + 1.0 + floor(who / 8.0), gx, gy); } }
		else { float id = floor((q.x + half_) / cell); if (mod(id + (i == 1 ? 0.0 : 1.0), 2.0) < 0.5 && !(cells < 2.0 && i == 1)) s = cut(vec2(q.x + half_ - (id + 0.5) * cell + 1.0, q.y), 4.0 + 2.0 * mod(id + floor(h1(k + 23.0) * 2.0), 2.0), 2.0, row, gx, gy); }
		sum = sum * (1.0 - s.a) + s.rgb; far_ = mix(far_, z, s.a);
	}
	// By day the street lights the front of the room, and lamps the rest; at night it is all lamps.
	vec3 warm = kind == 6 || kind == 7 || kind == 13 ? vec3(1.0, 0.90, 0.76) : kind == 8 || kind == 12 || kind == 0 ? vec3(1.0, 0.70, 0.40) : vec3(1.0, 0.78, 0.52); float lamps_ = mix(0.46, 0.50 + 0.22 * h1(k * 2.7), lights_on), most = max(sum.r, max(sum.g, sum.b)); vec3 lit = sum * (daylight * 0.34 * exp(-far_ * 0.55) + warm * lamps_) + sum * warm * smoothstep(0.88, 1.0, min(most, 1.0)) * (0.20 + 0.30 * lights_on);
	for (int i = 0; i < 2; i++) { z = i == 0 ? 3.0 : 1.3; if (z >= reach) continue; vec2 q = o + a * z; float id = floor(q.x / 1.7); if (abs((id + 0.5) * 1.7) > half_ - 0.3) continue; vec2 m = vec2(q.x - (id + 0.5) * 1.7 + 0.5, q.y - 1.80); vec4 s = cut(m + vec2(0.0, -0.06), SHOP_LAMP[kind], 1.0, LAMPS, ox + ax * z, oy + ay * z); if (far_ < z) s *= 0.0; lit = lit * (1.0 - s.a) + s.rgb * warm * (0.75 + 0.55 * lights_on) * (1.0 + 1.1 * smoothstep(0.75, 1.0, s.r)); }
	return lit;
}
