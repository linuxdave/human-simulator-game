shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// A rubber belt that never stops. UV.y is metres along it.
uniform sampler2DArray book_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray book_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float page = 17.0;
uniform float pace = 0.9;
void fragment() { vec3 k = vec3(UV.x, UV.y - TIME * pace, page); vec4 s = texture(book_surface, k); ALBEDO = texture(book_color, k).rgb * 0.8; NORMAL_MAP = vec3(s.a, s.g, 1.0); ROUGHNESS = s.r; if (!FRONT_FACING) NORMAL = -NORMAL; }
