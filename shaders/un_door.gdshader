shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
// What one sees in an open door: not what is behind it, but where it goes. The picture was taken from the other door, at the height of somebody's eyes: 140 degrees across, 100 from top to bottom.
// The floor in it lies where the floor is, so that one can walk about in front of it and look round the corner.
uniform sampler2D view : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float gain = 2.0;
uniform vec3 tone = vec3(1.0);
uniform float far = 26.0;		// metres to everything that is not the floor
uniform float eye = 1.6;
instance uniform float open = 0.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 from = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz, d = normalize(at - from), c = at - vec3(0.0, eye, 0.0); float b = dot(c, d), t = -b + sqrt(max(b * b - dot(c, c) + far * far, 0.0)); if (d.y < -0.001) t = min(t, -at.y / d.y);
	vec3 w = c + d * t; w = normalize(w); vec2 uv = vec2(degrees(atan(w.x, -w.z)) / 140.0 + 0.5, 0.5 - degrees(asin(clamp(w.y, -1.0, 1.0))) / 100.0); vec2 q = abs(at.xy - vec2(0.0, 1.17)) - vec2(0.56, 1.13); float edge = smoothstep(-0.16, 0.0, max(q.x, q.y));
	uv += 0.0011 * vec2(sin(at.y * 5.0 + TIME * 0.5), cos(at.x * 6.0 + TIME * 0.4)); vec2 dx = dFdx(uv), dy = dFdy(uv); if (abs(dx.x) > 0.4) dx.x = 0.0; if (abs(dy.x) > 0.4) dy.x = 0.0; vec3 k = textureGrad(view, uv, dx * 1.6, dy * 1.6).rgb * 0.75 + textureLod(view, uv, 4.0).rgb * 0.25;
	ALBEDO = k * gain * tone * mix(1.0, 0.55, edge) * smoothstep(0.0, 0.35, open);
}
