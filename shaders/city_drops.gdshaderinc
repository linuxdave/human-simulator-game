// What lies about on the ground of New Nibbling: leaves, rubbish, gum and crumbs, photographed from above in three layers of five by five metres (tools/city_dress/drops.py), and a map of how much of it there is where (strew.py).
// Every thing has a number of its own and is there wherever more is strewn than that: so nothing is cut in half. Wants city_lamps (its sheet) and city_paving (Look, cloud, h2) before it.
uniform sampler2DArray drops : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray drops_feel : filter_linear_mipmap_anisotropic, repeat_enable;		// how it leans, its number
uniform sampler2D strewn : filter_linear, repeat_disable, hint_default_black;
// blown: what the wind has pushed against kerbs and walls, on top of the map. swept: how little of it stays (1: all of it). patchy: clouds between 0 and 1.
void strew(inout Look o, vec2 p, vec2 gx, vec2 gy, vec3 blown, float swept, float patchy) {
	vec3 d = texture(strewn, (p - LAMP_BOX.xy) / LAMP_BOX.zw).rgb; float heap = smoothstep(0.34, 0.70, cloud(p + 51.0, gx, gy, 0.19));		// rubbish keeps company
	d = (d * d * vec3(0.25 + 1.5 * patchy, 0.18 + 2.0 * heap, 0.6 + 0.8 * heap) + blown) * swept; float far = smoothstep(0.012, 0.045, length(vec4(gx, gy)));
	for (int i = 2; i >= 0; i--) {
		float t = min(d[i], 0.98); if (t < 0.008) continue;
		vec2 u = (p + vec2(1.7, 2.9) * float(i)) * 0.2; vec3 k = vec3(u, float(i)); vec4 c = textureGrad(drops, k, gx * 0.2, gy * 0.2), f = textureGrad(drops_feel, k, gx * 0.2, gy * 0.2);
		float number = i == 0 ? f.b : fract(f.b + h2(floor(u) + 7.0)), s = c.a * mix(smoothstep(-0.004, 0.012, t - number), t, far); if (s < 0.004) continue;
		o.c = mix(o.c, c.rgb, s); o.n = mix(o.n, (f.rg * 2.0 - 1.0) * 1.3, s); o.h = mix(o.h, 0.9, s); o.r = mix(o.r, i == 1 ? 0.58 : 0.80, s); o.m *= 1.0 - s;
	}
}
