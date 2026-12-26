shader_type spatial;
// Goats have sideways pupils. This is not made up.
void fragment() { vec2 p = UV; float r = length(p), pupil = smoothstep(0.05, -0.05, max(abs(p.y) - 0.20, abs(p.x) - 0.56)); vec3 iris = mix(vec3(0.86, 0.60, 0.16), vec3(0.50, 0.28, 0.05), smoothstep(0.2, 0.9, r)); ALBEDO = mix(iris, vec3(0.004), pupil); ALBEDO = mix(ALBEDO, vec3(0.02), smoothstep(0.82, 0.95, r)); ROUGHNESS = 0.06; SPECULAR = 0.6; CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.03; }
