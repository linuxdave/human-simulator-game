shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_schlick_ggx, skip_vertex_transform;
// What comes down again round a broken hydrant (RumbleWater): each drop is a small streak that flies out of the top of the water in an arc, over and over.
// INSTANCE_CUSTOM: when it sets off, to which side, how far out, how large it is. rise: how high the water stands just now, 0 to 1.
// Near the lens they are clear, for whoever is lifted goes right through them.
uniform float tall = 5.4;
instance uniform float rise = 0.0;
varying float there;
void vertex() {
	vec4 c = INSTANCE_CUSTOM; float up = 2.4 + 1.6 * fract(c.x * 7.3), top = tall * rise * (0.80 + 0.16 * fract(c.x * 3.7)), life = (up + sqrt(up * up + 19.6 * max(top, 0.01))) / 9.8, t = fract(TIME / 1.5 + c.x) * 1.5;
	float a = c.y * 6.2832; vec3 way = vec3(cos(a), 0.0, sin(a)) * (0.5 + 1.9 * c.z), at = way * t + vec3(0.0, top + up * t - 4.9 * t * t, 0.0), v = way + vec3(0.0, up - 9.8 * t, 0.0);
	there = step(t, life) * smoothstep(0.02, 0.25, rise) * smoothstep(0.0, 0.10, t);
	vec3 p = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz, along = normalize((MODELVIEW_MATRIX * vec4(v, 0.0)).xyz + vec3(0.0001)), side = normalize(cross(along, normalize(p) + vec3(0.0002)));
	float size = 0.6 + 0.9 * c.w; VERTEX = p + along * VERTEX.y * (0.045 + 0.016 * length(v)) * size + side * VERTEX.x * 0.030 * size; NORMAL = normalize(-p); if (there < 0.01) VERTEX = vec3(0.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float r = dot(q, q); ALBEDO = vec3(0.86, 0.94, 0.98); ROUGHNESS = 0.10; SPECULAR = 0.7; ALPHA = smoothstep(1.0, 0.15, r) * 0.62 * there * smoothstep(0.9, 2.6, length(VERTEX));
}
