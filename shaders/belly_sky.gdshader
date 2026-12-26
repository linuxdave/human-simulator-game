shader_type sky;
// Never seen: only what wet walls mirror, and the light that comes from everywhere. Green from the lake, rose from the walls.
void sky() { float y = EYEDIR.y; vec3 c = mix(vec3(0.115, 0.050, 0.095), vec3(0.060, 0.190, 0.075), smoothstep(0.1, -0.7, y)); c = mix(c, vec3(0.050, 0.022, 0.058), smoothstep(0.1, 0.9, y)); c += vec3(0.35, 0.10, 0.18) * exp(-(y * 5.0 - 0.6) * (y * 5.0 - 0.6)) * (0.5 + 0.5 * sin(atan(EYEDIR.z, EYEDIR.x + 0.0001) * 7.0)); COLOR = c; }
