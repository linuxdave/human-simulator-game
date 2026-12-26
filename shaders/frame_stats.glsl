#[compute]
#version 450
// For the check for flicker: how bright the finished picture is, and which spots of 16 by 16 pixels stood out from the frame before and the frame after.
// It looks at what goes to the screen, on the graphics chip, so that the game keeps its real speed while it is measured.
layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;
layout(set = 0, binding = 0) uniform sampler2D now;
layout(rgba8, set = 0, binding = 1) uniform restrict writeonly image2D keep;
layout(rgba8, set = 0, binding = 2) uniform restrict readonly image2D one;		// the frame before
layout(rgba8, set = 0, binding = 3) uniform restrict readonly image2D two;		// and the one before that
layout(set = 0, binding = 4, std430) restrict buffer Sums { uint r; uint g; uint b; uint light; uint dark; uint most_light; uint most_dark; uint spare; } s;
layout(push_constant, std430) uniform P { ivec2 size; int have; float least; } p;
shared uint r_, g_, b_, n_, one_, two_;

uint sum(vec4 c) { uvec3 v = uvec3(c.rgb * 255.0 + 0.5); return v.r + v.g + v.b; }

void main() {
	if (gl_LocalInvocationIndex == 0u) { r_ = 0u; g_ = 0u; b_ = 0u; n_ = 0u; one_ = 0u; two_ = 0u; }
	memoryBarrierShared(); barrier();
	ivec2 q = ivec2(gl_GlobalInvocationID.xy);
	if (all(lessThan(q, p.size))) {
		vec4 c = texelFetch(now, q, 0); uvec3 v = uvec3(c.rgb * 255.0 + 0.5); imageStore(keep, q, vec4(c.rgb, 1.0));
		atomicAdd(r_, v.r); atomicAdd(g_, v.g); atomicAdd(b_, v.b); atomicAdd(n_, 1u);
		if (p.have >= 2) { atomicAdd(one_, sum(imageLoad(one, q))); atomicAdd(two_, sum(imageLoad(two, q))); }
	}
	memoryBarrierShared(); barrier();
	if (gl_LocalInvocationIndex != 0u || n_ == 0u) return;
	atomicAdd(s.r, r_); atomicAdd(s.g, g_); atomicAdd(s.b, b_); if (p.have < 2) return;
	float k = 1.0 / (3.0 * float(n_)), before = float(two_) * k, then = float(one_) * k, after = float(r_ + g_ + b_) * k;		// 0 to 255
	float up = min(then - before, then - after), down = min(before - then, after - then);		// brighter, or darker, for one frame only
	if (up >= p.least) { atomicAdd(s.light, n_); atomicMax(s.most_light, uint(up * 16.0)); }
	if (down >= p.least) { atomicAdd(s.dark, n_); atomicMax(s.most_dark, uint(down * 16.0)); }
}
