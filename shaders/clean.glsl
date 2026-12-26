#[compute]
#version 450
// Looks at every pixel of the 3D picture before anything is made out of it. Nearly all of them are left alone.
// One that is no number (infinite, or the result of a sum that cannot be done) takes the average of its neighbours; one that is brighter than anything here can be keeps its colour and is as bright as the limit.
// Without this, a single such pixel in a single frame makes the glow, the indirect light and the automatic exposure flash.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D picture;
layout(set = 0, binding = 1, std430) restrict buffer Count { uint broken; uint bright; uint x; uint y; } count;
layout(push_constant, std430) uniform P { ivec2 size; float limit; float off; } p;

// Told from the bits themselves, because a compiler may assume that such numbers never happen.
bool no_number(float v) { return (floatBitsToUint(v) & 0x7F800000u) == 0x7F800000u; }
bool no_colour(vec3 c) { return no_number(c.r) || no_number(c.g) || no_number(c.b); }

void main() {
	ivec2 q = ivec2(gl_GlobalInvocationID.xy); if (any(greaterThanEqual(q, p.size))) return;
	vec4 c = imageLoad(picture, q); bool bad = no_colour(c.rgb), blind = no_number(c.a); float most = max(c.r, max(c.g, c.b));
	if (!bad && !blind && most <= p.limit) return;
	if (bad || blind) { if (atomicAdd(count.broken, 1u) == 0u) { count.x = uint(q.x); count.y = uint(q.y); } } else atomicAdd(count.bright, 1u);
	if (p.off > 0.5) return;		// only counts, for the check that compares before and after
	if (bad) {
		vec3 sum = vec3(0.0); float n = 0.0;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { ivec2 at = clamp(q + ivec2(x, y), ivec2(0), p.size - 1); vec3 v = imageLoad(picture, at).rgb; if (!no_colour(v)) { sum += min(v, vec3(p.limit)); n += 1.0; } }
		c.rgb = n > 0.0 ? sum / n : vec3(0.0);
	} else if (most > p.limit) c.rgb *= p.limit / most;
	if (blind) c.a = 0.0;
	imageStore(picture, q, c);
}
