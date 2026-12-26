shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// A soft ball of light that always faces you. It can stand a little nearer than it is, so that whatever it shines out of does not cut it in half.
uniform vec3 tone : source_color = vec3(0.70, 1.0, 0.24);
uniform float nearer = 0.0;
instance uniform float power = 1.0;
instance uniform float core = 1.0;
void vertex() { vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz; float k = length(MODEL_MATRIX[0].xyz); VERTEX = c + vec3(VERTEX.xy * k, 0.0) + normalize(-c) * nearer; NORMAL = vec3(0.0, 0.0, 1.0); }
void fragment() { float r = length(UV * 2.0 - 1.0); if (r > 1.0) discard; ALBEDO = tone * (smoothstep(0.24, 0.05, r) * 6.0 * core + pow(max(1.0 - r, 0.0), 2.6) * 0.85) * power; }
