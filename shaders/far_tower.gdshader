shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The three crooked towers out at sea: floors of glass between white frames, in the haze like everything else, and at night with light behind some of their windows.
global uniform float lights_on;
uniform float glass = 1.0;
varying vec3 at; varying vec3 out_;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; out_ = normalize(mat3(MODEL_MATRIX) * NORMAL); }

void fragment() {
	vec3 n = normalize(out_); vec2 g = vec2(dot(at.xz, normalize(vec2(-n.z, n.x) + vec2(1e-4, 0.0))) / 3.1, at.y / 3.7), w = max(fwidth(g), vec2(1e-3)), f = abs(fract(g) - 0.5), id = floor(g); float far = smoothstep(0.35, 0.9, max(w.x, w.y));
	float pane = smoothstep(0.42 + w.x * 0.5, 0.42 - w.x * 0.5, f.x) * smoothstep(0.36 + w.y * 0.5, 0.36 - w.y * 0.5, f.y); pane = mix(pane, 0.60, far) * glass * step(abs(n.y), 0.8);
	float lit = step(0.64, h(id + floor(n.xz * 3.0) * 17.0)); lit = mix(lit, 0.36, far); vec3 lamp = mix(vec3(1.0, 0.66, 0.36), vec3(0.95, 0.92, 0.84), step(0.80, h(id * 1.7 + 3.0)));
	ALBEDO = mix(mix(vec3(0.50, 0.49, 0.46), vec3(0.22, 0.25, 0.27), glass), vec3(0.055, 0.105, 0.145), pane); ROUGHNESS = mix(0.8, 0.12, pane); METALLIC = 0.55 * pane; SPECULAR = 0.5;
	EMISSION = lamp * lit * pane * lights_on * 0.55;
}
