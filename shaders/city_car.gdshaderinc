// The cars of the city: lacquer, glass with seats and somebody at the wheel behind it, chrome, rubber, lamps. UV2.x says which, as in MuseCars; what may come off has 64, 128 or 192 more.
// city_car.gdshader is the car as it comes out of the shop. city_car_hurt.gdshader is the same one after it has met a tree.
global uniform float lights_on;
global uniform float daylight;
uniform sampler2DArray boards : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec3 paint : source_color = vec3(0.55, 0.12, 0.10);
instance uniform vec3 roof : source_color = vec3(0.88, 0.85, 0.77);
instance uniform float going = 0.0;		// its lamps are on after dark
instance uniform float aboard = 0.0;	// a number for whoever sits at the wheel, 0: nobody
varying flat int what; varying vec3 at; varying vec3 out_; varying flat vec3 eye;
float h1(float n) { return fract(sin(n * 127.1 + 311.7) * 43758.5453); }
#ifdef HURT
// A car that has been driven into things (MuseCarHarm): sheet metal that has been pushed in, scratched and sooted, and in the end a black wreck without glass.
const int MANY = 10;
uniform vec4 dent[10];			// where something hit it, in metres of the car, and how deep that has gone in
uniform vec4 push[10];			// which way it was pushed there, and how wide
uniform int dents = 0;
uniform float harm = 0.0;		// 0 as new, 1 about to burst
uniform float burnt = 0.0;		// 1: charred
uniform vec2 lamps = vec2(1.0);	// 0: that headlamp is out (left, right)
uniform int gone = 0;			// what has come off: 1 the front bumper, 2 the one behind, 4 a hub cap, 8 the left door, 16 the right one
uniform vec4 hang = vec4(0.0);	// the front bumper hangs by one end: how far down, which end (-1 left, 1 right); and the same behind
uniform vec2 door = vec2(-0.66, 0.50);	// from where to where the front doors go
uniform vec3 axles = vec3(-1.36, 1.30, 0.325);	// where its wheels are, and how large
uniform vec3 lamp = vec3(0.60, 0.58, -2.08);	// where the headlamp on the right is
varying float crushed; varying float scraped;
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
float fold(vec3 p) { return abs(n3(p) * 2.0 - 1.0); }		// 0 along the creases, more and more between them
// Where a point of the car has gone. In front of what hit it everything goes back as far as that stood in the car; behind that the metal is squeezed together, less and less; the bonnet buckles upwards.
vec3 bent(vec3 p, out float how) {
	vec3 q = p; how = 0.0;
	for (int i = 0; i < min(dents, MANY); i++) {
		vec3 n = push[i].xyz, d = p - dent[i].xyz; float deep = dent[i].w, wide = push[i].w, t = dot(d, n); vec3 off = d - n * t; off.y *= 0.62; float lies = smoothstep(0.5, 0.9, abs(n.z)), fall = (1.0 - smoothstep(0.45, 1.45, length(off) / wide)) * (1.0 - smoothstep(0.96, 1.30, p.y) * lies); if (fall <= 0.0) continue;		// the cabin holds
		float lon = mix(0.16, 0.34, lies) + deep * 2.4, c = clamp(1.0 - t / lon, 0.0, 1.0), k = fall * c;
		float go = t > 0.0 ? deep * c * sqrt(c) : deep - t * 0.92; q += n * go * fall;
		float ridge = 0.40 + 0.22 * n3(vec3(p.x * 2.3, 1.0, float(i))), tent = c < ridge ? c / ridge : (1.0 - c) / (1.0 - ridge); q.y += fall * tent * (0.75 + 0.25 * tent) * deep * 0.50 * (0.55 + 0.9 * n3(vec3(p.x * 3.1, 4.0, float(i) + 0.5))) * lies * smoothstep(0.55, 0.80, p.y) * (1.0 - smoothstep(0.98, 1.10, p.y));
		vec3 s = p * vec3(4.2, 4.2, 5.4) + float(i) * 3.1; vec3 r = vec3(fold(s), fold(s + 17.0), fold(s + 41.0)) - 0.42; q += r * vec3(0.6, 0.9, 1.0) * k * min(deep, 0.22) * 0.50; how += k * min(deep * 4.2, 1.0);
	}
	how = min(how, 1.0); return q;
}
// The same, but the wheels stay where they are, and the metal lies against them.
vec3 goes(vec3 p, out float how) {
	vec3 q = bent(p, how); float side = smoothstep(0.28, 0.60, abs(p.x)) * (1.0 - smoothstep(0.85, 1.0, p.y)); if (how <= 0.0 || side <= 0.0) return q;
	vec2 hub = vec2(p.z < 0.0 ? axles.x : axles.y, axles.z), o = q.zy - hub; float was = length(p.zy - hub), room = axles.z + 0.04, least = was <= room ? was : room + (was - room) * 0.25, is = length(o); if (is < least) q.zy = mix(q.zy, hub + o * least / max(is, 0.01), side); return q;
}
// Behind a wheel: what one looks into where the side has a hole for it (MuseCars._arch).
bool in_well(vec3 p) { return abs(p.x) > 0.5 && length(p.zy - vec2(p.z < 0.0 ? axles.x : axles.y, axles.z)) < axles.z + 0.095; }
#endif
void vertex() {
	at = VERTEX; out_ = NORMAL; what = int(UV2.x + 0.5) & 63; eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
#ifdef HURT
	int part = int(UV2.x + 0.5) >> 6; vec3 p = VERTEX, n = NORMAL;
	if (part == 1 && (gone & 1) != 0 || part == 2 && (gone & 2) != 0 || part == 3 && (gone & 4) != 0) { VERTEX = vec3(0.0, 0.5, 0.0); crushed = 0.0; scraped = 0.0; }
	else {
		vec3 a = normalize(abs(n.y) < 0.9 ? cross(n, vec3(0.0, 1.0, 0.0)) : cross(n, vec3(1.0, 0.0, 0.0))), b = cross(n, a); float k0, k1, k2; vec3 q;
		if (part == 0 && (what == 9 && p.z < lamp.z + 0.1 || what != 0 && p.z < lamp.z + 0.03 && length(vec2(abs(p.x), p.y) - lamp.xy) < 0.135)) { vec3 c = vec3(sign(p.x) * lamp.x, lamp.yz); q = p + goes(c, k0) - c; k0 = 0.0; }		// a lamp goes in as one piece
		else if (what == 7 && in_well(p)) { q = goes(p, k0); vec2 hub = vec2(p.z < 0.0 ? axles.x : axles.y, axles.z), o = p.zy - hub; float is = length(o); q = vec3(p.x, hub.yx + o.yx * mix(1.0, min(1.0, (axles.z + 0.045) / max(is, 0.01)), smoothstep(0.0, 0.25, k0))); k0 = 0.0; }		// and does not look out through metal that has been pushed against the wheel
		else {
			q = goes(p, k0); if (k0 > 0.001) { vec3 u = goes(p + a * 0.05, k1) - q, v = goes(p + b * 0.05, k2) - q, m = cross(u, v); NORMAL = length(m) > 1e-9 ? normalize(m) : n; }
			if (what == 7 && p.y < 0.27) q.z += (p.z < 0.0 ? 0.30 : -0.30) * k0;		// the floor does not look out from under the bonnet
			if (what == 0 && UV2.y > 0.25) q.x -= sign(p.x) * 0.10 * smoothstep(0.03, 0.22, k0);		// and the rim of the wing goes in with it, instead of standing there by itself
		}
		scraped = 0.0; for (int i = 0; i < min(dents, MANY); i++) scraped = max(scraped, smoothstep(0.35, 0.8, abs(push[i].x)) * step(0.0, -push[i].x * p.x) * (1.0 - smoothstep(0.45, 1.75, abs(p.z - dent[i].z))) * min(dent[i].w * 9.0, 1.0));
		VERTEX = q; crushed = k0; vec2 h = part == 1 ? hang.xy : part == 2 ? hang.zw : vec2(0.0);
		if (h.x != 0.0) { float s = sin(h.x), c = cos(h.x), x = VERTEX.x - h.y * 0.80, y = VERTEX.y - 0.40; VERTEX.xy = vec2(h.y * 0.80 + x * c + y * s * h.y, 0.40 - x * s * h.y + y * c); }
	}
#endif
}

float blob(vec2 p, vec2 r) { return length(p / r) - 1.0; }
vec3 cabin(vec3 n, vec3 d) {
	float side = step(0.55, abs(n.x)); vec3 q = at + d * mix(0.62 / max(abs(d.z), 0.08), 0.36 / max(abs(d.x), 0.08), side); vec3 c = mix(vec3(0.030, 0.028, 0.026), vec3(0.16, 0.155, 0.15), smoothstep(0.75, 1.45, q.y)); vec3 seat = vec3(0.12, 0.075, 0.045);
	vec2 a = side > 0.5 ? vec2(q.z - 0.30, q.y) : vec2(abs(q.x) - 0.36, q.y), b = vec2(q.z - 1.12, q.y); float rest = min(max(abs(a.x) - 0.20, a.y - 1.02), blob(a - vec2(0.0, 1.13), vec2(0.13, 0.09))); if (side > 0.5) rest = min(rest, max(abs(b.x) - 0.17, b.y - 1.02)); c = mix(c, seat, step(rest, 0.0));
	if (aboard > 0.0) { vec2 m = side > 0.5 ? vec2(q.z - 0.08, q.y) : vec2(q.x + 0.36, q.y); vec3 skin = mix(vec3(0.62, 0.40, 0.28), vec3(0.24, 0.13, 0.08), h1(aboard)), coat = 0.10 + 0.45 * vec3(h1(aboard + 1.0), h1(aboard + 2.0), h1(aboard + 3.0)); if (blob(m - vec2(0.0, 0.93), vec2(0.21, 0.17)) < 0.0) c = coat; if (blob(m - vec2(0.0, 1.17), vec2(0.088, 0.115)) < 0.0) c = m.y > 1.21 ? 0.05 + 0.20 * vec3(h1(aboard + 5.0), h1(aboard + 5.0) * 0.6, 0.05) : skin; }
	return c * (0.10 + daylight * 0.75) * (0.55 + 0.45 * smoothstep(0.85, 1.3, at.y));
}

#ifdef HURT
// What is left of a colour where the paint has been scraped off, and where it is sooted or charred. rough: how dull it is there, metal: how much bare metal one sees.
vec3 worn(vec3 c, float low, float next, inout float rough, out float bare, out float black) {
	float a = n3(at * 13.0), b = n3(at * 31.0 + 7.0), f = a * 0.65 + b * 0.35; float line = n3(vec3(at.z * 1.7, at.y * 71.0, at.x * 9.0)) * 0.7 + 0.3 * n3(vec3(at.z * 5.0, at.y * 140.0, 3.0)), side = smoothstep(0.80, 0.55, at.y) * 0.10; float tall = smoothstep(0.55, 0.85, abs(out_.x));
	// Lacquer cracks where the metal is folded: along the creases one sees the metal, and beside them the primer; here and there a whole flake has come off. And long scratches where something went along its side.
	float deep = smoothstep(0.08, 0.80, crushed), open = smoothstep(0.50, 0.62, n3(at * 5.5 + 3.0) + deep * 0.05), off = smoothstep(0.775, 0.795, f + deep * 0.03) * deep; bare = max((1.0 - smoothstep(0.001, 0.003 + 0.006 * b, next)) * deep * open, smoothstep(0.81, 0.83, f + deep * 0.03) * deep);
	float much = max(scraped * 0.9, harm * 0.25), scratch = smoothstep(0.90 - much * 0.34 - side, 0.93 - much * 0.34 - side, line) * tall * smoothstep(0.04, 0.14, harm) * smoothstep(0.42, 0.62, n3(vec3(at.z * 1.4, at.y * 5.0, 9.0)) + scraped * 0.45); bare = max(bare, scratch * smoothstep(0.55, 0.75, line) * scraped * 0.8);
	float under = max(max((1.0 - smoothstep(0.003, 0.006 + 0.011 * b, next)) * deep * open, off), scratch); vec3 q = mix(c, vec3(0.30, 0.27, 0.245), under * 0.85); q = mix(q, vec3(0.42, 0.42, 0.43), bare); rough = mix(mix(rough + crushed * 0.16, 0.62, under), 0.45, bare); q *= 1.0 - 0.22 * crushed * (1.0 - bare) * (0.7 + 0.3 * a);
	float hot = smoothstep(0.55, 1.0, harm) * smoothstep(-0.55, -1.75, at.z) * smoothstep(0.52, 0.92, at.y) * smoothstep(0.25, 0.62, f + harm * 0.18); black = max(hot * 0.75, burnt * (0.93 + 0.07 * a) * (1.0 - 0.42 * smoothstep(0.66, 0.90, n3(at * 3.2 + 5.0) * 0.72 + f * 0.28 + 0.14 * smoothstep(0.2, 2.0, at.z)) * smoothstep(1.05, 0.45, at.y)));
	vec3 coal = mix(vec3(0.016, 0.0145, 0.014), vec3(0.036, 0.031, 0.028), a * 0.6 + b * 0.4); coal = mix(coal, vec3(0.082, 0.040, 0.022), burnt * smoothstep(0.50, 0.86, n3(at * 2.6 + 3.0) * 0.75 + b * 0.25) * 0.75); coal = mix(coal, vec3(0.115, 0.108, 0.100), burnt * smoothstep(0.45, 1.0, out_.y) * smoothstep(0.42, 0.80, n3(at * 4.2 + 11.0) * 0.7 + b * 0.3) * 0.7);
	q = mix(q, coal, black); rough = mix(rough, 0.93, black); bare *= 1.0 - black; return q;
}
// Crumpled sheet metal: large folds with a sharp ridge along each, and nearly flat between them. Triangle waves from four sides, none of them straight, and none of them everywhere. xyz: which way it leans there, w: how far the next ridge is (metres).
const vec3 WAY[4] = { vec3(0.795, 0.348, 0.497), vec3(-0.451, 0.702, 0.551), vec3(0.300, -0.550, 0.780), vec3(-0.651, 0.200, -0.732) };
const vec2 HOW[4] = { vec2(2.3, 0.40), vec2(3.4, 0.36), vec2(4.9, 0.28), vec2(9.0, 0.13) };
vec4 creased(vec3 p) {
	vec3 q = p + (vec3(n3(p * 2.6), n3(p * 2.6 + 9.0), n3(p * 2.6 + 21.0)) - 0.5) * 0.30, g = vec3(0.0); float next = 1.0;
	for (int i = 0; i < 4; i++) {
		float x = dot(q, WAY[i]) * HOW[i].x + float(i) * 0.37, w = clamp(fwidth(x) * 1.2, 0.05, 1.0), u = fract(x) - 0.5, m = smoothstep(0.30, 0.62, n3(p * 1.9 + float(i) * 5.3));
		g += WAY[i] * clamp(u / w, -1.0, 1.0) * clamp((0.5 - abs(u)) / w, 0.0, 1.0) * HOW[i].y * m * (1.0 - smoothstep(0.30, 0.80, w)); if (i < 3) next = min(next, (0.5 - abs(u)) / HOW[i].x / max(m * m, 0.02));
	}
	return vec4(g, next);
}
// The hole where a door was: one looks in.
bool ajar() { return ((gone & 8) != 0 && at.x < 0.0 || (gone & 16) != 0 && at.x > 0.0) && abs(at.x) > 0.62 && at.z > door.x && at.z < door.y && at.y > 0.29 && at.y < 0.845 && abs(out_.x) > 0.5; }
#endif

void fragment() {
	float ao = COLOR.a; AO = ao; AO_LIGHT_AFFECT = 0.4;
#ifdef HURT
	float bare = 0.0, black = 0.0, dull = 0.5, next = 1.0;
	if (what != 2 && what < 5 && abs(out_.x) > 0.25 && abs(at.x) > 0.55 && length(at.zy - vec2(at.z < 0.0 ? axles.x : axles.y, axles.z)) < axles.z + 0.066) discard;		// a real hole for the wheel
	if (crushed > 0.02 && what != 2) { vec4 k = creased(at); next = k.w; vec3 g = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * k.xyz; g -= NORMAL * dot(g, NORMAL); NORMAL = normalize(NORMAL - g * smoothstep(0.0, 0.6, crushed)); }
	if (what <= 4 && what != 2 && ajar()) { vec3 n = normalize(out_), d = normalize(at - eye); ALBEDO = vec3(0.0); ROUGHNESS = 1.0; SPECULAR = 0.0; EMISSION = cabin(n, d) * (1.0 - burnt * 0.8); }
	else if (what <= 1) {
		vec3 c = what == 0 ? paint : roof; float low = smoothstep(0.62, 0.18, at.y) * (0.75 + 0.25 * sin(at.z * 7.0 + sin(at.y * 23.0))); dull = mix(0.36, 0.80, low); c = worn(mix(c * COLOR.rgb, vec3(0.085, 0.072, 0.058), low * 0.42), low, next, dull, bare, black);
		ALBEDO = c; ROUGHNESS = dull; METALLIC = bare * 0.85; SPECULAR = mix(0.5, 0.2, black); CLEARCOAT = (1.0 - low) * (1.0 - max(max(bare, black), max(crushed * 0.55, smoothstep(0.50, 0.62, dull)))); CLEARCOAT_ROUGHNESS = 0.04 + harm * 0.08 + crushed * 0.16;
	} else if (what == 2 && burnt > 0.0) { vec3 n = normalize(out_), d = normalize(at - eye); ALBEDO = vec3(0.0); ROUGHNESS = mix(0.04, 1.0, burnt); SPECULAR = 0.75 * (1.0 - burnt); EMISSION = cabin(n, d) * (1.0 - burnt * 0.80); }
	else if (what == 3) { vec3 c = worn(vec3(0.72, 0.73, 0.75), 0.0, next, dull, bare, black); ALBEDO = mix(vec3(0.72, 0.73, 0.75), c, max(black, crushed * 0.5)); METALLIC = 1.0 - black; ROUGHNESS = mix(0.13 + harm * 0.12 + crushed * 0.25, 0.92, black); }
	else if (what == 5 && (burnt > 0.5 || (at.x < 0.0 ? lamps.x : lamps.y) < 0.5)) { ALBEDO = vec3(0.035) * (0.5 + n3(at * 40.0)); ROUGHNESS = 0.55; SPECULAR = 0.4; }
	else if (what == 61 && burnt > 0.0) { vec3 c = worn(texture(boards, vec3(UV, floor(UV2.y + 0.5))).rgb, 0.0, next, dull, bare, black); ALBEDO = c; ROUGHNESS = dull; }
	else if ((what == 6 || what == 9) && burnt > 0.5) { ALBEDO = vec3(0.03, 0.02, 0.02); ROUGHNESS = 0.8; }
	else if (what > 6 && what < 9 && burnt > 0.0) { vec3 c = worn(COLOR.rgb, 0.0, next, dull, bare, black); ALBEDO = c; ROUGHNESS = dull; }
	else
#endif
	if (what <= 1) {
		vec3 c = what == 0 ? paint : roof; float low = smoothstep(0.62, 0.18, at.y) * (0.75 + 0.25 * sin(at.z * 7.0 + sin(at.y * 23.0))); ALBEDO = mix(c * COLOR.rgb, vec3(0.085, 0.072, 0.058), low * 0.42); ROUGHNESS = mix(0.36, 0.80, low); SPECULAR = 0.5; CLEARCOAT = 1.0 - low; CLEARCOAT_ROUGHNESS = 0.04;
	} else if (what == 2) {
		vec3 n = normalize(out_), d = normalize(at - eye); ALBEDO = vec3(0.0); ROUGHNESS = 0.04; SPECULAR = 0.75; EMISSION = cabin(n, d) * (1.0 - 0.8 * pow(1.0 - clamp(abs(dot(n, d)), 0.0, 1.0), 4.0));
	} else if (what == 3) { ALBEDO = vec3(0.72, 0.73, 0.75); METALLIC = 1.0; ROUGHNESS = 0.13; }
	else if (what == 4) { ALBEDO = vec3(0.022, 0.023, 0.025) * COLOR.rgb; ROUGHNESS = 0.78; SPECULAR = 0.3; }
	else if (what == 5) { ALBEDO = vec3(0.62, 0.63, 0.62); ROUGHNESS = 0.10; SPECULAR = 0.7; EMISSION = vec3(1.0, 0.90, 0.72) * going * (0.12 + lights_on * 4.5); }
	else if (what == 6) { ALBEDO = vec3(0.34, 0.010, 0.008); ROUGHNESS = 0.16; SPECULAR = 0.6; EMISSION = vec3(1.0, 0.035, 0.02) * going * lights_on * 1.7; }
	else if (what == 9) { ALBEDO = vec3(0.70, 0.27, 0.02); ROUGHNESS = 0.18; SPECULAR = 0.6; }
	else if (what == 61) { vec3 c = texture(boards, vec3(UV, floor(UV2.y + 0.5))).rgb; ALBEDO = c; ROUGHNESS = 0.4; EMISSION = c * lights_on * 0.10; }
	else { ALBEDO = COLOR.rgb; ROUGHNESS = 0.62; SPECULAR = 0.4; EMISSION = COLOR.rgb * UV2.y * lights_on; }
}
