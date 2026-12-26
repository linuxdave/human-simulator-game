shader_type spatial;
render_mode depth_draw_never;
// Dried mud over an animal. It comes off in patches.
uniform float dirt = 1.0;
varying vec3 rest;
float h1(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h1(i), h1(i + vec3(1, 0, 0)), f.x), mix(h1(i + vec3(0, 1, 0)), h1(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h1(i + vec3(0, 0, 1)), h1(i + vec3(1, 0, 1)), f.x), mix(h1(i + vec3(0, 1, 1)), h1(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { rest = vec3(UV2, UV.x * 3.0 + UV.y * 2.0); VERTEX += NORMAL * 0.006; }
void fragment() { float a = n3(rest * 3.1) * 0.62 + n3(rest * 9.0 + 4.0) * 0.38, on = smoothstep(1.0 - dirt * 0.92, 1.0 - dirt * 0.92 + 0.07, a + 0.18 * step(0.98, dirt)); if (on < 0.02) discard; float d = n3(rest * 30.0); ALBEDO = mix(vec3(0.085, 0.045, 0.020), vec3(0.20, 0.125, 0.065), d) ; ROUGHNESS = mix(0.95, 0.55, smoothstep(0.7, 0.4, d)); SPECULAR = 0.25; ALPHA = on * 0.96; }
