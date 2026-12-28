// The thirty photographed pavings of New Nibbling, one book of them for its streets and for the paths of its park.
uniform sampler2DArray ground : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray relief : filter_linear_mipmap_anisotropic, repeat_enable;		// how rough, normal y, how high, normal x
const int TAR = 0, TAR_OLD = 1, TAR_STONES = 2, COBBLE_MOSS = 3, SETTS = 4, BIG = 5, OLD = 6, CRAZY = 7, SQUARE = 8, FINE = 9, FRAMED = 10, CHECK = 11, TOFFEE = 12, ROSETTE = 13, STARS = 14, HERRING = 15, HERRING_RED = 16, RECT = 17, BRICK = 18, HEX = 19, FAN = 20, FAN_FINE = 21, GRANITE = 22, CHESS = 23, SLATE = 24, SANDSTONE = 25, PLANKS = 26, GRAVEL = 27, MUD = 28, GRASS = 29;
const float SIZE[30] = { 4.6, 5.2, 1.7, 1.9, 1.9, 1.8, 3.6, 2.6, 2.1, 2.6, 2.6, 2.2, 1.9, 2.2, 2.2, 1.7, 2.1, 2.8, 1.6, 2.5, 2.3, 2.1, 1.9, 2.6, 1.5, 2.4, 1.8, 2.2, 2.0, 1.9 };
struct Look { vec3 c; float r; float h; vec2 n; float m; };

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float band(float d, float half_, float w) { return smoothstep(half_ + w, max(half_ - w, 0.0), abs(d)); }
float within(float d, float lo, float hi, float w) { return smoothstep(lo - w, lo + w, d) * smoothstep(hi + w, hi - w, d); }
// One of the pavings here. turned: its rows run across. The gradients come from outside, as there are seams between the kinds.
Look lay(int i, vec2 p, bool turned, vec2 gx, vec2 gy) {
	float s = 1.0 / SIZE[i]; vec3 k = vec3((turned ? p.yx : p) * s, float(i)); vec2 u = (turned ? gx.yx : gx) * s, v = (turned ? gy.yx : gy) * s; vec4 q = textureGrad(relief, k, u, v); vec2 n = q.ag * 2.0 - 1.0; return Look(textureGrad(ground, k, u, v).rgb, q.r, q.b, turned ? vec2(-n.y, n.x) : vec2(n.x, -n.y), 0.0);
}
void over(inout Look a, Look b, float t) { a.c = mix(a.c, b.c, t); a.r = mix(a.r, b.r, t); a.h = mix(a.h, b.h, t); a.n = mix(a.n, b.n, t); a.m = mix(a.m, b.m, t); }
void line(inout Look a, float t) { a.c *= mix(1.0, 0.36, t); a.n *= 1.0 - t * 0.7; a.h = mix(a.h, 0.05, t); }		// a joint
float cloud(vec2 p, vec2 gx, vec2 gy, float s) { return textureGrad(relief, vec3(p * s, 1.0), gx * s, gy * s).b; }
