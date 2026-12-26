shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The light that comes up from below before something else does, with the outline of it in the middle. It lies on the game's own sea, just under the Enormouth module's patch, and only ever adds a little.
uniform sampler2D web : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shape_map : filter_linear_mipmap, repeat_disable;
uniform vec3 tone : source_color = vec3(0.060, 0.780, 0.640);
uniform vec3 warm : source_color = vec3(1.000, 0.560, 0.180);
uniform vec4 shape = vec4(0.0, 4.0, 1.0, 0.0);		// strength, blur, scale, bend, as the module has it
uniform vec4 shape_at = vec4(0.0, 0.0, 0.0, 1.0);		// x, z, sine and cosine of where it points
uniform vec4 lamp = vec4(0.0);							// x, z, how far it reaches, how bright
uniform vec4 below = vec4(0.0, 0.0, 20.0, 0.0);			// the same for the cold light
uniform vec2 eye;
uniform float clock = 0.0;
global uniform float daylight;
varying vec3 world;

const vec4 WAVES[5] = { vec4(0.82, 0.57, 17.0, 0.135), vec4(0.95, -0.30, 9.5, 0.075), vec4(0.45, 0.89, 6.1, 0.045), vec4(-0.35, 0.94, 3.7, 0.024), vec4(0.99, 0.12, 2.3, 0.013) };		// the same as in sea.gdshader, so that it lies on them

void vertex() {
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec2 p = v.xz; float d = distance(p, eye);
	for (int i = 0; i < 5; i++) { float k = 6.2832 / WAVES[i].z, a = WAVES[i].w * smoothstep(WAVES[i].z * 34.0, WAVES[i].z * 12.0, d); vec2 w = normalize(WAVES[i].xy); float f = k * dot(w, p) - sqrt(9.8 * k) * clock; v.xz += w * cos(f) * a * 0.75; v.y += sin(f) * a; }
	world = vec3(p.x, v.y, p.y); vec3 o = (VIEW_MATRIX * vec4(v, 1.0)).xyz; float l = max(length(o), 0.001), back = 1.0 - min(0.7, l * 0.5) / l; vec4 clip = PROJECTION_MATRIX * vec4(o, 1.0); clip.z = (PROJECTION_MATRIX * vec4(o * back, 1.0)).z / back; POSITION = clip;		// a little nearer than it is, so that no wave cuts it
}

void fragment() {
	vec2 p = world.xz; float t = TIME;
	vec2 bend = vec2(sin(p.y * 0.23 + t * 0.7), cos(p.x * 0.19 - t * 0.6)) * 1.1;
	float rays = texture(web, (p + bend) * 0.041 + t * vec2(0.004, 0.002)).r * 0.6 + texture(web, (p.yx - bend) * 0.093 - t * vec2(0.003, 0.006)).r * 0.4;
	vec2 q = p - shape_at.xy; q = vec2(q.x * shape_at.w - q.y * shape_at.z, q.x * shape_at.z + q.y * shape_at.w) / max(shape.z, 0.01); q.x += shape.w * q.y * q.y * 0.012;
	q += vec2(sin(p.y * 0.9 + t * 1.7), cos(p.x * 0.8 + t * 1.3)) * 0.25; vec2 suv = q / 40.0 + 0.5;
	float mask = all(greaterThan(suv, vec2(0.0))) && all(lessThan(suv, vec2(1.0))) ? textureLod(shape_map, suv, shape.y).r * min(shape.x * 1.6, 1.0) : 0.0;
	float dark = smoothstep(0.04, 0.55, mask), rim = smoothstep(0.01, 0.16, mask) * (1.0 - smoothstep(0.16, 0.55, mask));
	float c = distance(p, below.xy) / max(below.z, 0.1), cold = below.w * exp(-c * c * 1.9) * (0.30 + 1.15 * rays * rays + 0.45 * rays);
	float w = distance(p, lamp.xy) / max(lamp.z, 0.1), hot = lamp.w * (exp(-w * w * 2.4) * (0.35 + 0.9 * rays) + 0.55 * exp(-w * w * 26.0));
	float edge = smoothstep(58.0, 44.0, distance(p, NODE_POSITION_WORLD.xz));
	ALBEDO = (tone * cold * (1.0 - 0.94 * dark) + tone * rim * below.w * exp(-c * c * 0.8) * 0.45 + warm * hot * (1.0 - 0.15 * dark)) * edge * mix(0.34, 1.0, smoothstep(0.05, 0.60, daylight));		// at night the eye is wide open, and a third of it is as bright
}
