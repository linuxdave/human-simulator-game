shader_type sky;
render_mode use_quarter_res_pass;
// Clear air, a warm rim round the horizon on the sun's side, a high veil and a deck of small lit clouds; at night a moon, stars, and now and then one that falls.
uniform vec3 zenith : source_color = vec3(0.10, 0.26, 0.58);
uniform vec3 mid_sky : source_color = vec3(0.36, 0.56, 0.80);
uniform vec3 horizon : source_color = vec3(0.92, 0.72, 0.54);
uniform vec3 under : source_color = vec3(0.24, 0.27, 0.30);
uniform vec3 sun_warm : source_color = vec3(1.0, 0.72, 0.42);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.90, 0.78);
uniform vec3 cloud_dark : source_color = vec3(0.42, 0.46, 0.58);
uniform float cover = 0.46;
uniform float energy = 1.0;
uniform float stars = 0.0;
uniform vec3 sun_at = vec3(0.6, 0.4, -0.6);
uniform vec3 moon_at = vec3(-0.6, 0.5, -0.6);
uniform float moon = 0.0;
uniform sampler2D cloud_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D fine_noise : filter_linear_mipmap, repeat_enable;
float dens(vec2 p, float t) { float a = texture(cloud_noise, p * 0.045 + t * vec2(0.0016, 0.0007)).r, b = texture(fine_noise, p * 0.16 - t * vec2(0.003, 0.001)).r, c = texture(fine_noise, p * 0.53 + t * 0.004).r; return a * 0.70 + b * 0.22 + c * 0.08; }
vec3 h33(vec3 c) { return fract(sin(vec3(dot(c, vec3(127.1, 311.7, 74.7)), dot(c, vec3(269.5, 183.3, 246.1)), dot(c, vec3(113.5, 271.9, 124.6)))) * 43758.5453); }
float h1(float n) { return fract(sin(n * 127.1 + 311.7) * 43758.5453); }
vec3 points(vec3 e, float cells, float some, float wide) {		// a shell of little cells, some with a star in them
	vec3 q = e * cells, c = floor(q), r = h33(c); if (r.x > some) return vec3(0.0);
	float d = length(q - c - 0.25 - 0.5 * h33(c + 17.0)), a = smoothstep(wide, wide * 0.15, d); return mix(mix(vec3(0.72, 0.82, 1.0), vec3(1.0, 0.86, 0.68), r.y * r.y), vec3(1.0), 0.4) * a * (0.16 + pow(r.z, 5.0) * 1.9) * (0.82 + 0.18 * sin(TIME * (2.0 + r.y * 4.0) + r.z * 60.0));
}
vec3 night_sky(vec3 e) {
	vec3 axis = normalize(vec3(0.42, 0.55, -0.72)); float over = dot(e, axis) * 3.1, band = exp(-over * over); vec2 p = vec2(atan(e.x, e.z), e.y) * vec2(1.6, 2.4); float dust = texture(cloud_noise, p * 0.31).r, fine = texture(fine_noise, p * 0.9).r;
	vec3 c = points(e, 61.0, 0.16, 0.125) * 1.7 + points(e, 127.0, 0.26 + band * 0.40, 0.19) + vec3(0.40, 0.48, 0.72) * band * smoothstep(0.30, 0.75, dust * 0.7 + fine * 0.4) * 0.16;
	float every = floor(TIME / 13.0), since = fract(TIME / 13.0) * 13.0;		// a falling star
	if (since < 0.8) { vec3 from = normalize(vec3(h1(every) * 2.0 - 1.0, 0.35 + 0.5 * h1(every + 1.0), h1(every + 2.0) * 2.0 - 1.0)), way = normalize(cross(from, vec3(h1(every + 3.0) - 0.5, 0.25, h1(every + 4.0) - 0.5))); way *= way.y > 0.0 ? -1.0 : 1.0; vec3 head = from + way * since * 0.42; float back = clamp(dot(head - e, way), 0.0, 0.16), d = length(e - head + way * back); c += vec3(0.95, 0.97, 1.0) * smoothstep(0.0024, 0.0004, d) * (1.0 - back / 0.16) * sin(since / 0.8 * 3.1416) * 3.0; }
	return c;
}
void sky() {
	vec3 e = EYEDIR, sun = normalize(sun_at), luna = normalize(moon_at); float h = max(e.y, 0.0), mu = max(dot(e, sun), 0.0), low = 1.0 - smoothstep(0.0, 0.62, sun.y), ml = max(dot(e, luna), 0.0), dark = smoothstep(0.02, -0.22, sun.y);
	vec3 c = mix(mid_sky, zenith, pow(smoothstep(0.02, 0.85, h), 0.62)); float toward = mix(0.5 + 0.5 * dot(normalize(e.xz + 0.0001), normalize(sun.xz)), 0.5, dark); c = mix(c, horizon * mix(0.72, 1.12, toward), exp(-h * mix(9.0, 5.0, toward)) * mix(0.72, 0.95, toward));
	c += sun_warm * (pow(mu, 6.0) * 0.16 + pow(mu, 48.0) * 0.30 + pow(mu, 420.0) * 0.9) * (0.5 + 0.5 * low);
	c += vec3(0.42, 0.56, 0.95) * (pow(ml, 7.0) * 0.10 + pow(ml, 60.0) * 0.16 + pow(ml, 600.0) * 0.45) * moon;
	vec2 key = mix(sun.xz, luna.xz, moon * smoothstep(-0.02, -0.20, sun.y)); vec3 glow = sun_warm * pow(mu, 10.0) + vec3(0.62, 0.74, 1.0) * pow(ml, 10.0) * moon * dark * 0.8;
	if (AT_QUARTER_RES_PASS) {
		vec4 o = vec4(0.0);
		if (e.y > 0.015) {
			vec2 p = e.xz / (e.y + 0.11) * 3.2, l = normalize(key + 0.0001) * 0.42; float d = dens(p, TIME), th = 1.0 - cover, m = smoothstep(th - 0.05, th + 0.16, d), s = 0.0; for (int i = 1; i <= 4; i++) s += max(dens(p + l * float(i) * 0.55, TIME) - th + 0.05, 0.0);
			float lit = exp(-s * 6.5); vec3 k = mix(cloud_dark, cloud_lit, lit) + glow * (1.0 - m * 0.75) * 0.8; float veil = smoothstep(0.42, 0.85, texture(fine_noise, p * vec2(0.03, 0.09) + TIME * 0.0004).r) * 0.34; float fade = smoothstep(0.015, 0.16, e.y);
			float a = m * fade; o = vec4(k * a + (cloud_lit * 0.9) * veil * fade * (1.0 - a), a + veil * fade * (1.0 - a));
		}
		COLOR = o.rgb; ALPHA = o.a;
	} else {
		vec4 k = AT_CUBEMAP_PASS ? vec4(0.0) : QUARTER_RES_COLOR; if (AT_CUBEMAP_PASS && e.y > 0.015) { vec2 p = e.xz / (e.y + 0.11) * 3.2; float m = smoothstep(1.0 - cover - 0.05, 1.0 - cover + 0.16, dens(p, TIME)) * smoothstep(0.015, 0.16, e.y); k = vec4(mix(cloud_dark, cloud_lit, 0.6) * m, m); }
		vec3 far = vec3(0.0);		// what shines by itself, whatever the brightness of the air
		if (!AT_CUBEMAP_PASS && e.y > -0.02) {
			if (stars > 0.0) far = night_sky(e) * stars * smoothstep(0.0, 0.22, e.y);
			vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), luna)), up = cross(luna, side); vec2 q = vec2(dot(e, side), dot(e, up)) / 0.030; float r = length(q);		// larger than the real one, as in every good story
			if (moon > 0.0 && ml > 0.9 && r < 1.06) { float round_ = sqrt(max(1.0 - r * r, 0.0)), seas = smoothstep(0.40, 0.62, texture(cloud_noise, q * 0.055 + 0.31).r * 0.75 + texture(fine_noise, q * 0.12 + 0.7).r * 0.25), pits = texture(fine_noise, q * 0.42 + 0.2).r; far = mix(far, vec3(1.0, 0.955, 0.84) * mix(1.0, 0.42, seas) * (0.80 + 0.4 * pits) * (0.55 + 0.45 * round_) * 0.98 * moon, smoothstep(1.03, 0.97, r)); }
		}
		c = c * (1.0 - k.a) + k.rgb; float disc = smoothstep(0.99985, 0.99996, dot(e, sun)); if (!AT_CUBEMAP_PASS) c += sun_warm * disc * 40.0 * (1.0 - k.a * 0.92);
		c = mix(c, under * mix(0.8, 1.2, toward) * mix(1.0, 0.35, dark), smoothstep(0.0, -0.10, e.y)); COLOR = c * energy + far * (1.0 - k.a * 0.93);
	}
}
