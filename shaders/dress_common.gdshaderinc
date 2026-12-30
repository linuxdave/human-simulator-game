// What stands in the streets of New Nibbling: each triangle names its page in a picture book (UV2.x) and what it is made of (UV2.y): 0-1 how dull; 2-3 cloth in the colour of its copy, the rest says how freely it hangs; 3-4 cloth in its own colour;
// 4-5 shines at night; 5-6 shines by day too. Its own colour is in COLOR.rgb, the shadow in its corners in COLOR.a.
#include "res://shaders/city_lamps.gdshaderinc"
#include "res://shaders/snow_common.gdshaderinc"
global uniform float lights_on;
uniform float dirt : hint_range(0.0, 1.0) = 0.30;
varying vec3 at;
varying vec3 up;
varying vec3 dye;
// What has been knocked over (Rumble) flies about in the light of wherever it is, but its dirt, and the colour of its cloth, are still those it had where it stood: three rows of a matrix say where that was.
#ifdef LOOSE
instance uniform vec4 home_x : instance_index(0) = vec4(1.0, 0.0, 0.0, 0.0);
instance uniform vec4 home_y : instance_index(1) = vec4(0.0, 1.0, 0.0, 0.0);
instance uniform vec4 home_z : instance_index(2) = vec4(0.0, 0.0, 1.0, 0.0);
instance uniform vec4 stood : instance_index(3) = vec4(0.0);
varying vec3 was;
#define WAS was
#define STOOD stood.xyz
// What was hidden as long as it stood together lies open now, so the shadow in its corners (COLOR.a) is let off: the inside of a lid would be black as pitch. stood.w says how much of it, once it has been hit.
#define CORNER max(COLOR.a, stood.w)
#define HOME(v) was = vec3(dot(home_x, vec4(v, 1.0)), dot(home_y, vec4(v, 1.0)), dot(home_z, vec4(v, 1.0)));
#else
#define WAS at
#define STOOD MODEL_MATRIX[3].xyz
#define HOME(v)
#define CORNER COLOR.a
#endif
const vec3 DYES[10] = { vec3(0.62, 0.07, 0.05), vec3(0.80, 0.42, 0.03), vec3(0.03, 0.30, 0.36), vec3(0.07, 0.30, 0.10), vec3(0.72, 0.66, 0.52), vec3(0.08, 0.16, 0.42), vec3(0.78, 0.56, 0.06), vec3(0.50, 0.12, 0.26), vec3(0.24, 0.42, 0.56), vec3(0.30, 0.16, 0.40) };
vec3 dyed(vec3 o, float code) { return code >= 2.0 && code < 3.0 ? DYES[int(fract(sin(dot(floor(o.xz * 4.0), vec2(12.9898, 78.233))) * 43758.5453) * 9.99)] : vec3(1.0); }
vec3 swung(vec3 p, vec3 o, float code, float t) {
	float f = fract(code); f *= f; return p + f * (vec3(0.87, 0.0, 0.49) * (0.5 + 0.5 * sin(t * 1.1 + dot(o.xz, vec2(0.21, 0.13)))) * 0.16 + vec3(sin(t * 2.7 + p.x * 1.9 + p.y), 0.4 * sin(t * 3.3 + p.z * 2.1), cos(t * 2.3 + p.x * 1.3)) * 0.05);
}
