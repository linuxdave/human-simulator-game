shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// The inside of something very large: wet, ribbed, warm, and it breathes. Light runs along its veins with every heartbeat.
// COLOR: how much of a rib it is, how open to the air, how high up.
uniform sampler2D web : filter_linear_mipmap_anisotropic, repeat_enable;		// veins
uniform sampler2D folds : filter_linear_mipmap_anisotropic, repeat_enable;		// low where it is dark
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 low : source_color = vec3(0.250, 0.055, 0.210);
uniform vec3 middle : source_color = vec3(0.620, 0.180, 0.280);
uniform vec3 high : source_color = vec3(0.360, 0.095, 0.320);
uniform vec3 rib : source_color = vec3(0.860, 0.600, 0.520);
uniform vec3 vein : source_color = vec3(0.060, 0.900, 0.720);
uniform float lake = -1000.0;		// how high the water stands, in its own space
uniform float beat = 0.0;			// seconds since the last heartbeat
uniform float breath = 1.0;
uniform float size = 1.0;			// smaller for smaller things
uniform float lit = 0.03;			// how much it shines by itself
varying vec3 at;
varying vec3 up;
varying vec3 vc;

void vertex() {
	vc = COLOR.rgb; at = VERTEX * size; up = NORMAL;
	VERTEX += NORMAL * breath * 0.10 * sin(TIME * 0.85 + VERTEX.x * 0.13) * smoothstep(1.0, 6.0, VERTEX.y);
}

float three(sampler2D s, vec3 p, vec3 w) { return texture(s, p.zy).r * w.x + texture(s, p.xz).r * w.y + texture(s, p.xy).r * w.z; }
// how steep a picture is, taken as a height, laid on from three sides
vec4 steep(sampler2D s, vec3 p, vec3 w, float e) {
	float a = texture(s, p.zy).r, b = texture(s, p.xz).r, c = texture(s, p.xy).r; vec2 u = vec2(e, 0.0), v = vec2(0.0, e);
	vec3 g = vec3(0.0, texture(s, p.zy + v).r - a, texture(s, p.zy + u).r - a) * w.x + vec3(texture(s, p.xz + u).r - b, 0.0, texture(s, p.xz + v).r - b) * w.y + vec3(texture(s, p.xy + u).r - c, texture(s, p.xy + v).r - c, 0.0) * w.z;
	return vec4(g, a * w.x + b * w.y + c * w.z);
}

void fragment() {
	vec3 flat_n = normalize(up), w = abs(flat_n); w = w * w * w; w /= max(w.x + w.y + w.z, 0.0001);
	vec3 p = at * 0.115, q = at * vec3(0.36, 0.27, 0.36) + 0.25 * sin(at.yzx * 0.5);
	float big = three(web, p, w), slow = texture(web, p.xz * 0.13 + 0.3).r * 0.6 + texture(web, p.xy * 0.11).r * 0.4;
	vec4 f = steep(folds, q, w, 0.014); float deep = smoothstep(0.45, 1.0, f.w), calm = 1.0 - 0.75 * vc.r;		// deep: down in a crease
	vec3 r = at * 0.55; vec2 nx = texture(grain, r.zy).xy * 2.0 - 1.0, ny = texture(grain, r.xz).xy * 2.0 - 1.0, nz = texture(grain, r.xy).xy * 2.0 - 1.0;
	vec3 n = flat_n + f.xyz * 5.5 * calm + (vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z) * 0.16; n = normalize(n);
	vec3 c = mix(low, middle, smoothstep(-1.5, 6.0, at.y)); c = mix(c, high, smoothstep(8.0, 17.0, at.y));
	c *= mix(1.15, 0.55, deep * calm) * (0.85 + 0.30 * big);
	c = mix(c, rib * (0.90 + 0.15 * big), vc.r * 0.74);
	float film = smoothstep(lake + 1.1, lake - 0.1, at.y);		// still wet from the last time
	c *= mix(1.0, 0.66, film) * mix(0.35, 1.0, vc.g);
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	// the light in the veins: always a little, and a wave of it from the back to the front with each beat
	float line = smoothstep(0.50, 0.86, big) * smoothstep(0.42, 0.66, slow) * (1.0 - vc.r) * smoothstep(-2.0, 2.0, at.y);
	float run = (at.x + 34.0) / 62.0 - beat * 0.95, wave = exp(-run * run * 60.0);
	EMISSION = vein * line * (0.14 + 1.5 * wave) + c * lit;
	ROUGHNESS = clamp(mix(0.40, 0.22, film) + 0.20 * vc.r + 0.10 * deep, 0.12, 0.9);
	SPECULAR = 0.5;
	BACKLIGHT = c * 0.30;
	AO = mix(0.25, 1.0, vc.g) * mix(1.0, 0.55, deep * calm); AO_LIGHT_AFFECT = 0.35;
}
