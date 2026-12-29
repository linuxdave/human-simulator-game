// What everything in The Unplace has in common: one picture book of photographed skin, velvet, moss and wood. Its pages are laid on from three sides, so that nothing that was modelled by hand needs a seam.
#include "res://shaders/near.gdshaderinc"
uniform sampler2DArray book_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;		// all pages about half bright; in the alpha how high it is there
uniform sampler2DArray book_surface : filter_linear_mipmap_anisotropic, repeat_enable;		// how dull, its slope up, how open, its slope sideways
// how much light the hairs of each page catch at the edge of things: velvet, wool and moss do, leather and brass do not
const float NAP[30] = float[](0.0, 1.0, 0.35, 0.30, 0.55, 0.8, 0.25, 0.30, 0.55, 0.25, 0.25, 0.6, 0.3, 0.7, 0.55, 0.55, 0.0, 0.0, 0.5, 0.6, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
float un_hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 un_hash2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float un_noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(un_hash(i), un_hash(i + vec2(1, 0)), f.x), mix(un_hash(i + vec2(0, 1)), un_hash(i + vec2(1, 1)), f.x), f.y); }

// A page round a thing, p and n in its own space. c: colour and height, s: how dull and how open, and the normal with the threads in it.
void laid(vec3 p, vec3 n, float page, float deep, out vec4 c, out vec2 s, out vec3 bent) {
	vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z + 0.00001; vec3 x = vec3(p.z, -p.y, page), y = vec3(p.x + 0.37, p.z, page), z = vec3(p.x, -p.y + 0.19, page);
	vec4 cx = texture(book_color, x), cy = texture(book_color, y), cz = texture(book_color, z); w *= vec3(cx.a, cy.a, cz.a) * 0.7 + 0.3; w = max(w - max(w.x, max(w.y, w.z)) * 0.30, 0.0); w /= w.x + w.y + w.z + 0.00001;		// where two meet, the higher threads win
	vec4 sx = texture(book_surface, x), sy = texture(book_surface, y), sz = texture(book_surface, z), q = sx * w.x + sy * w.y + sz * w.z; c = cx * w.x + cy * w.y + cz * w.z; s = q.rb;
	vec2 a = sx.ag * 2.0 - 1.0, b = sy.ag * 2.0 - 1.0, d = sz.ag * 2.0 - 1.0; bent = normalize(n + deep * (vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, -b.y) * w.y + vec3(d.x, d.y, 0.0) * w.z));
}
mat3 turned(mat4 m) { return mat3(normalize(m[0].xyz), normalize(m[1].xyz), normalize(m[2].xyz)); }
