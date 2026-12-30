shader_type spatial;
// Where a saw went through plywood, and the back of it, which nobody has painted. COLOR.r: 1 on the back. UV: metres; along a cut edge x runs with the saw, and y goes through the wood from 0 to 1.
const int LAYERS = 7;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float cloud(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }

void fragment() {
	vec3 light = vec3(0.66, 0.47, 0.27); vec3 dark = vec3(0.36, 0.22, 0.11); vec3 c;
	if (COLOR.r > 0.5) {	// one large veneer: long, quiet flames
		vec2 p = vec2(UV.x * 2.6 + cloud(UV * vec2(0.9, 0.35)) * 2.4, UV.y * 0.22); float rings = abs(fract(p.x * 1.7 + cloud(p * vec2(1.0, 2.0)) * 1.3) - 0.5) * 2.0; float near = 1.0 - smoothstep(0.02, 0.16, fwidth(p.x * 1.7));
		c = mix(light, dark, 0.20 + 0.34 * mix(0.5, rings, near) + 0.10 * cloud(UV * vec2(38.0, 2.2)) * near); c *= 0.80 + 0.22 * cloud(UV * 0.8);
	} else {
		float y = UV.y * float(LAYERS); float near = 1.0 - smoothstep(0.35, 1.1, fwidth(y)); float odd = mod(floor(y), 2.0); float seam = smoothstep(0.86, 1.0, abs(fract(y) - 0.5) * 2.0);
		c = mix(light, dark, mix(0.36, 0.14 + 0.44 * odd, near)) * (1.0 - 0.35 * seam * near) * (0.86 + 0.24 * cloud(vec2(UV.x * 46.0, y * 0.7)));
	}
	ALBEDO = c; ROUGHNESS = 0.86; SPECULAR = 0.18;
}
