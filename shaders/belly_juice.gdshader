shader_type spatial;
render_mode cull_disabled, depth_draw_always, specular_schlick_ggx;
// What it had to drink. Clouds of light drift about in it, and it does not agree with fizzy tablets.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripple_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ripple_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D web : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 body : source_color = vec3(0.060, 0.230, 0.080);
uniform vec3 shine : source_color = vec3(0.420, 1.000, 0.300);
uniform float fizz = 0.0;			// 0 flat, 1 boiling over
uniform float glow = 1.0;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float t = TIME; VERTEX.y += (sin(at.x * 0.55 + t * 1.3) + sin(at.y * 0.71 - t * 1.1)) * (0.022 + 0.055 * fizz);
}

float eye_depth(vec2 uv, mat4 inv) { float z = textureLod(depth_tex, uv, 0.0).r; vec4 q = inv * vec4(uv * 2.0 - 1.0, z, 1.0); return abs(q.w) < 0.000001 ? 1000.0 : -q.z / q.w; }

void fragment() {
	float t = TIME, busy = 0.5 + fizz;
	vec2 r = texture(ripple_a, at * 0.13 + t * vec2(0.016, 0.011) * busy).xy + texture(ripple_b, at * 0.37 - t * vec2(0.021, 0.027) * busy).xy - 1.0;
	// bubbles: round caps that come up, grow and burst, more of them when it fizzes
	float pop = 0.0, skin = 0.0; vec2 cap = vec2(0.0);
	for (int i = 0; i < 3; i++) {
		float s = 1.9 + 1.9 * float(i); vec2 g = at * s + vec2(float(i) * 3.7, t * 0.05), cell = floor(g), f = fract(g) - 0.5; float h = fract(sin(dot(cell, vec2(12.9898, 78.233)) + float(i)) * 43758.5453), h2 = fract(h * 57.3), life = fract(t * (0.22 + 0.45 * h2) + h * 7.0);
		vec2 o = (vec2(h, h2) - 0.5) * 0.40; vec2 d = f - o; float far = length(d), big = 0.003 + 0.32 * sqrt(life) * (0.35 + 0.65 * h2), here = step(1.0 - (0.09 + 0.80 * fizz), fract(h * 31.7)) * smoothstep(1.0, 0.94, life), in_it = here * smoothstep(big, big - 0.03, far);
		cap += d / max(big, 0.02) * in_it; skin = max(skin, in_it); pop = max(pop, in_it * smoothstep(big * 0.70, big, far));
	}
	float rough_sea = 0.26 + 0.40 * fizz; vec2 tilt = r * rough_sea + cap * 0.75; vec3 n = normalize((VIEW_MATRIX * vec4(tilt.x, 1.0, tilt.y, 0.0)).xyz);
	float mine = -VERTEX.z; vec2 rim = min(SCREEN_UV, 1.0 - SCREEN_UV), bent = SCREEN_UV + (r + cap * 0.7) * 0.030 / (1.0 + mine * 0.08) * smoothstep(0.0, 0.06, min(rim.x, rim.y)); float behind = eye_depth(bent, INV_PROJECTION_MATRIX);
	if (behind < mine) { bent = SCREEN_UV; behind = eye_depth(bent, INV_PROJECTION_MATRIX); }
	float through = clamp(behind - mine, 0.0, 60.0), murk = 1.0 - exp(-through * 0.42);
	vec3 seen = textureLod(screen, bent, 0.0).rgb * exp(-through * vec3(0.95, 0.16, 0.80));
	// clouds of light deep down, seen where one looks into it and not along it
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz; vec2 down = at - v.xz / max(v.y, 0.18) * 0.9; vec2 wander = vec2(sin(down.y * 0.21 + t * 0.10), cos(down.x * 0.17 - t * 0.08)) * 1.6;
	float cloud = texture(web, (down + wander) * 0.045 + t * vec2(0.0021, -0.0013)).r * 0.65 + texture(web, (down - wander) * 0.10 - t * vec2(0.0030, 0.0022)).r * 0.35; cloud = smoothstep(0.10, 0.75, cloud);
	float lace = texture(foam_map, at * 0.21 + t * 0.01).r * 0.6 + texture(foam_map, at * 0.55 - t * 0.016).r * 0.4;
	float foam = smoothstep(0.35, 0.0, through) * smoothstep(0.30, 0.62, lace) * 0.75 + fizz * 0.62 * smoothstep(0.62 - 0.30 * fizz, 0.90 - 0.16 * fizz, lace) + pop * 0.35; foam = clamp(foam, 0.0, 1.0);
	ALBEDO = mix(body * murk, mix(vec3(0.78, 0.95, 0.66), vec3(0.26, 0.56, 0.15), fizz), foam);
	EMISSION = seen * (1.0 - murk) * (1.0 - foam) + shine * glow * ((0.010 + 0.120 * cloud) * murk + 0.05 * foam * (1.0 - 0.6 * fizz) + 0.05 * skin + 0.07 * fizz * (0.25 + lace));
	NORMAL = FRONT_FACING ? n : -n; ROUGHNESS = mix(0.05, 0.6, foam); SPECULAR = 0.6;
}
