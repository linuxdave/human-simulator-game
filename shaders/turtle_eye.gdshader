shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec2 look = vec2(0.0);
void fragment() { vec2 p = UV - look; float r = length(p), f = step(0.0, UV2.x); vec3 c = mix(vec3(0.90, 0.86, 0.74), vec3(0.55, 0.30, 0.06) * (0.75 + 0.5 * smoothstep(0.30, 0.60, r)), smoothstep(0.66, 0.62, r) * f); c = mix(c, vec3(0.30, 0.15, 0.03), smoothstep(0.58, 0.62, r) * smoothstep(0.68, 0.64, r) * f); c = mix(c, vec3(0.008), smoothstep(0.36, 0.33, r) * f); ALBEDO = c; ROUGHNESS = 0.08; SPECULAR = 0.7; }
