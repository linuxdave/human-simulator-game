shader_type spatial;
render_mode skip_vertex_transform, cull_back;
// A thick rubber cable along a curve (Tongue._tube). flow: how much of a glow runs through it, lump after lump.
uniform vec3 p0; uniform vec3 p1; uniform vec3 p2; uniform vec3 p3; uniform float thick = 0.017; uniform float flow = 0.0;
uniform vec3 rubber : source_color = vec3(0.045, 0.05, 0.06); uniform vec3 light : source_color = vec3(0.35, 0.95, 1.0);
varying vec2 q; varying float lump;
vec3 path(float t) { float s = 1.0 - t; return s * s * s * p0 + 3.0 * s * s * t * p1 + 3.0 * s * t * t * p2 + t * t * t * p3; }
void vertex() {
	float t = VERTEX.z; vec3 c = path(t), d = normalize(path(min(t + 0.02, 1.0)) - path(max(t - 0.02, 0.0)) + vec3(0.0001)); vec3 side = normalize(cross(d, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0)), up = cross(side, d);
	lump = flow * smoothstep(0.55, 1.0, sin(t * 16.0 - TIME * 9.0)); float r = thick * (1.0 + 0.75 * lump); vec3 w = c + (side * VERTEX.x + up * VERTEX.y) * r; VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(side * NORMAL.x + up * NORMAL.y, 0.0)).xyz); q = UV;
}
void fragment() { float rib = 0.5 + 0.5 * sin(q.y * 420.0); ALBEDO = rubber * (0.75 + 0.5 * rib); ROUGHNESS = 0.42 + 0.15 * rib; SPECULAR = 0.5; EMISSION = light * lump * 0.85; }
