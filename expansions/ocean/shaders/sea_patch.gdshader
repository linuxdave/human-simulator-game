// A disc laid over the host's own water. It is invisible except where the encounter needs something: the shape below, a glow,
// boiling bubbles, the swelling dome, the foam round the body and the rings that run outwards. The host's water is never touched.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx, shadows_disabled;

uniform sampler2D web_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blob_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D shape_map : filter_linear_mipmap, repeat_disable;
uniform vec3 water_color : source_color = vec3(0.016, 0.105, 0.135);
uniform vec3 crest_color : source_color = vec3(0.09, 0.36, 0.38);
uniform vec3 foam_color : source_color = vec3(0.93, 0.97, 0.98);
uniform vec3 shadow_color : source_color = vec3(0.004, 0.022, 0.034);
uniform vec3 glow_color : source_color = vec3(1.0, 0.62, 0.24);
uniform float patch_radius = 60.0;
// moves the disc towards the camera for the depth test only, so that small waves of the host's sea cannot cut into it
uniform float depth_bias = 0.8;

uniform vec2 dome_at;
uniform float dome_height = 0.0;
uniform float dome_radius = 8.0;
// foam where the body breaks the surface: radius, width, amount
uniform vec3 collar = vec3(5.0, 1.5, 0.0);
// running ring: radius, width, foam, height
uniform vec4 ring = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 ring_b = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec2 ring_at;
// what is left behind: radius, amount
uniform vec2 churn = vec2(0.0, 0.0);
// bubbles from below: x, z, radius, amount
uniform vec4 boil = vec4(0.0, 0.0, 1.0, 0.0);
// ring of bubbles round the swimmer: radius, amount
uniform vec2 noose = vec2(6.0, 0.0);
// the shape: strength, blur (mip level), scale, bend
uniform vec4 shape = vec4(0.0, 4.0, 1.0, 0.0);
// x, z, sin and cos of the heading
uniform vec4 shape_at = vec4(0.0, 0.0, 0.0, 1.0);
// x, z, radius, energy
uniform vec4 glow = vec4(0.0, 0.0, 3.0, 0.0);

varying vec3 world;
varying float lift;

float height_at(vec2 p) {
	float r = distance(p, dome_at);
	float k = clamp(1.0 - (r * r) / (dome_radius * dome_radius), 0.0, 1.0);
	float h = dome_height * k * k * (3.0 - 2.0 * k);
	float a = (distance(p, ring_at) - ring.x) / max(ring.y, 0.01);
	float b = (distance(p, ring_at) - ring_b.x) / max(ring_b.y, 0.01);
	return h + ring.w * exp(-a * a) + ring_b.w * exp(-b * b);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = height_at(w.xz);
	float e = 0.4;
	float hx = height_at(w.xz + vec2(e, 0.0)) - height_at(w.xz - vec2(e, 0.0));
	float hz = height_at(w.xz + vec2(0.0, e)) - height_at(w.xz - vec2(0.0, e));
	VERTEX.y += h;
	NORMAL = normalize(vec3(-hx, 2.0 * e, -hz));
	lift = h;
	world = vec3(w.x, w.y + h, w.z);
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 clip = PROJECTION_MATRIX * vec4(v, 1.0);
	float l = max(length(v), 0.001);
	float back = 1.0 - min(depth_bias, l * 0.5) / l;
	clip.z = (PROJECTION_MATRIX * vec4(v * back, 1.0)).z / back;
	POSITION = clip;
}

float lace(vec2 p, float t) {
	vec2 warp = vec2(sin(p.y * 0.35 + t * 0.5), cos(p.x * 0.31 - t * 0.4)) * 0.35;
	float a = texture(web_map, (p + warp) * 0.135 + vec2(t * 0.006, 0.0)).r;
	float b = texture(web_map, (p.yx - warp) * 0.34 - vec2(0.0, t * 0.010)).r;
	float c = texture(blob_map, (p + warp * 2.0) * 0.06).r;
	return clamp(a * 0.62 + b * 0.38 + (c - 0.65) * 0.55, 0.0, 1.0);
}

void fragment() {
	vec2 p = world.xz;
	vec2 dome_p = p - dome_at;
	float r = length(dome_p);
	float rr = distance(p, ring_at);
	float l = lace(p, TIME);

	// how much foam is wanted here
	float want = 0.0;
	float a = (rr - ring.x) / max(ring.y, 0.01);
	float b = (rr - ring_b.x) / max(ring_b.y, 0.01);
	want = max(want, ring.z * exp(-a * a * (a > 0.0 ? 3.0 : 0.6)));
	want = max(want, ring_b.z * exp(-b * b * (b > 0.0 ? 3.0 : 0.6)));
	float c = (r - collar.x) / max(collar.y, 0.01);
	want = max(want, collar.z * exp(-c * c));
	want = max(want, churn.y * smoothstep(churn.x, churn.x * 0.45, rr));
	float bd = distance(p, boil.xy) / max(boil.z, 0.01);
	float fizz = texture(blob_map, p * 0.22 + vec2(TIME * 0.21, -TIME * 0.17)).r * texture(blob_map, p * 0.37 - vec2(TIME * 0.13, TIME * 0.29)).r;
	want = max(want, boil.w * exp(-bd * bd * 2.0) * smoothstep(0.30, 0.62, fizz));
	float nd = (r - noose.x) / 1.1;
	want = max(want, noose.y * exp(-nd * nd) * smoothstep(0.10, 0.42, fizz));
	float foam = smoothstep(1.0 - want, 1.0 - want + 0.32, l) * smoothstep(0.0, 0.12, want);

	// swelling water: streaks run down the dome
	float swell = smoothstep(0.04, 0.55, lift);
	float ang = atan(dome_p.y, dome_p.x + 0.00001) / 6.2831853;
	float streak = texture(web_map, vec2(ang * 9.0, r * 0.055 - TIME * 0.32)).r * texture(web_map, vec2(ang * 5.0 + 0.3, r * 0.03 - TIME * 0.21)).r;
	float run = smoothstep(0.10, 0.55, streak * (0.6 + lift * 0.16)) * swell;
	foam = max(foam, run * 0.85);

	// the shape in the deep
	vec2 q = p - shape_at.xy;
	q = vec2(q.x * shape_at.w - q.y * shape_at.z, q.x * shape_at.z + q.y * shape_at.w) / max(shape.z, 0.01);
	q.x += shape.w * q.y * q.y * 0.012;
	q += vec2(sin(p.y * 0.9 + TIME * 1.7) + 0.6 * sin(p.y * 2.3 - TIME * 2.1), cos(p.x * 0.8 + TIME * 1.3) + 0.6 * cos(p.x * 2.1 + TIME * 1.9)) * 0.22;
	vec2 suv = q / 40.0 + 0.5;
	float mask = shape.x > 0.001 && all(greaterThan(suv, vec2(0.0))) && all(lessThan(suv, vec2(1.0))) ? textureLod(shape_map, suv, shape.y).r : 0.0;
	float dark = smoothstep(0.02, 0.85, mask) * shape.x * (0.86 + 0.14 * l);

	float gd = distance(p, glow.xy) / max(glow.z, 0.01);
	float g = glow.w * exp(-gd * gd * 1.6) * (0.75 + 0.5 * fizz);

	float edge = smoothstep(patch_radius, patch_radius * 0.80, length(p - NODE_POSITION_WORLD.xz));
	vec3 col = shadow_color;
	float alpha = dark;
	float body = swell * 0.94;
	col = mix(col, mix(water_color, crest_color, smoothstep(0.5, 5.0, lift) * 0.55), body);
	alpha = max(alpha, body);
	col = mix(col, foam_color, foam);
	alpha = max(alpha, foam * 0.93);
	float lit = clamp(g, 0.0, 1.0);
	ALBEDO = col;
	EMISSION = glow_color * g * (1.0 - foam * 0.6) * mix(1.0, 0.06, body);
	ALPHA = clamp(max(alpha, lit * 0.55), 0.0, 1.0) * edge;
	// small ripples, so that dome and shape carry the same broken sky as the sea around them
	vec2 tilt = vec2(0.0);
	for (int i = 0; i < 3; i++) {
		float f = 0.14 * pow(2.3, float(i));
		vec2 o = p * f + TIME * vec2(0.021, -0.017) * (1.0 + float(i));
		float h0 = texture(blob_map, o).r;
		tilt += vec2(texture(blob_map, o + vec2(0.012, 0.0)).r - h0, texture(blob_map, o + vec2(0.0, 0.012)).r - h0);
	}
	vec3 n = normalize(NORMAL + (VIEW_MATRIX * vec4(tilt.x, 0.0, tilt.y, 0.0)).xyz * 0.42);
	n = FRONT_FACING ? n : -n;
	// a wave never mirrors what lies below the horizon
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 ray = reflect(-VIEW, n);
	float low = 0.06 - dot(ray, up);
	if (low > 0.0 && FRONT_FACING) { n = normalize(normalize(ray + up * low * 2.0) + VIEW); }
	NORMAL = n;
	ROUGHNESS = mix(0.15, 0.9, foam);
	SPECULAR = mix(max(0.5 * body, 0.13 * smoothstep(0.0, 0.3, dark)), 0.15, foam);
}
