shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// One wave, much too big. UV.x runs along the crest, UV.y from the foot of the face, over the lip, and down the back.
#include "water.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float now = 0.0;
uniform float wz = -800.0;
uniform float h = 26.0;
uniform float curl = 0.0;
uniform float foot = 48.0;               // how far the face reaches out in front of the crest
uniform mat4 to_boat;
uniform float hull = 0.0;                // 1 while the boat is on the face of it: no water inside the boat
varying vec3 wp;
varying vec3 nn;
varying float s;
vec2 bez(vec2 a, vec2 b, vec2 c, vec2 e, float t) { float i = 1.0 - t; return a * i * i * i + b * 3.0 * i * i * t + c * 3.0 * i * t * t + e * t * t * t; }
// x: towards you from the crest, y: up. The front part is repeated in slack_water.gd so the boat can ride it.
vec2 profile(float q, float H, float k) {
	vec2 l = vec2(mix(-1.0, 9.0, k), H * mix(1.0, 0.84, k));
	if (q < 0.62) return bez(vec2(foot, -0.5), vec2(foot * 0.30, 0.0), vec2(mix(2.0, -9.0, k), H * 0.55), l, q / 0.62);
	if (q < 0.70) return bez(l, l + vec2(1.0 * k, 0.7), vec2(mix(-1.0, 3.0, k), H * 1.05), vec2(-5.0, H * 0.985), (q - 0.62) / 0.08);
	return bez(vec2(-5.0, H * 0.985), vec2(-16.0, H * 0.92), vec2(-44.0, 0.0), vec2(-120.0, -0.6), (q - 0.70) / 0.30);
}
void vertex() {
	float x = sign(UV.x) * (abs(UV.x) * 120.0 + pow(abs(UV.x), 3.0) * 780.0); s = UV.y;
	float H = h * (1.0 - smoothstep(560.0, 900.0, abs(x))) * (1.0 - 0.30 * smoothstep(60.0, 700.0, abs(x + 40.0)) + 0.045 * sin(x * 0.045 + now * 0.25) + 0.03 * sin(x * 0.11)); float k = curl * (0.85 + 0.15 * sin(x * 0.08 + 1.0));
	vec2 a = profile(s, H, k), e = profile(min(s + 0.004, 1.0), H, k), b = profile(max(s - 0.004, 0.0), H, k); vec2 t = e - b;
	nn = normalize(vec3(0.02 * cos(x * 0.045 + now * 0.25), -t.x, t.y)); wp = vec3(x, a.y, wz + a.x + 3.0 * sin(x * 0.021 + 0.6)); VERTEX = wp;
}
void fragment() {
	if (hull > 0.5) { vec3 b = (to_boat * vec4(wp, 1.0)).xyz; float u = (1.75 - b.z) / 3.7; if (u > 0.0 && u < 1.0 && b.y > -0.6 && b.y < 1.6) { float p = clamp((0.42 - u) / 0.42, 0.0, 1.0), q = clamp((u - 0.42) / 0.58, 0.0, 1.0); if (abs(b.x) < 0.70 * (1.0 - 0.28 * p * p) * (1.0 - pow(q, 2.6)) * 0.80) discard; } }
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 v = wp - eye; float dist = length(v); vec3 d = v / dist; vec3 n = normalize(nn);
	float up = clamp(s / 0.62, 0.0, 1.0); vec2 g = vec2(wp.x, up * 34.0 - now * 5.0);
	vec4 a = texture(sea, g * vec2(0.040, 0.022)), b = texture(sea, g * vec2(0.13, 0.050) + 0.3); float close = exp(-dist * 0.012);
	n = normalize(n + (vec3(a.r - 0.5, (a.g - 0.5), 0.0) * 0.8 + vec3(b.r - 0.5, b.g - 0.5, 0.0) * 0.5) * mix(0.35, 1.0, close));
	vec3 r = reflect(d, n); float f = 0.02 + 0.98 * pow(1.0 - abs(dot(d, n)), 5.0); r.y = abs(r.y);
	float thin = smoothstep(0.42, 1.0, up) * step(s, 0.70);                          // sunlight comes through the top of it
	vec3 c = mix(vec3(0.0035, 0.026, 0.036), vec3(0.010, 0.080, 0.090), up); c += vec3(0.020, 0.300, 0.250) * pow(thin, 1.7) * (0.45 + 0.9 * a.b);
	c = mix(c, sky_color(r, 0.0) * 0.55, f * 0.55 * (1.0 - thin * 0.6));
	c = mix(FOOT, c, smoothstep(0.0, 0.28, up));
	float veins = smoothstep(0.050, 0.0, abs(a.a - 0.5 + (b.b - 0.5) * 0.10)) * smoothstep(0.15, 0.75, up) + smoothstep(0.035, 0.0, abs(b.a - 0.52)) * 0.6 * smoothstep(0.35, 0.9, up);
	float top = smoothstep(0.535, 0.62, s + (b.b - 0.5) * 0.10 + (a.b - 0.5) * 0.06) * smoothstep(0.86, 0.70, s);
	top *= smoothstep(1100.0, 260.0, dist);                                           // a long way off it is only a dark line
	float foam = clamp(veins * 0.42 * (0.4 + 0.6 * close) + top * (0.65 + 0.5 * b.b), 0.0, 1.0); c = mix(c, vec3(0.50, 0.60, 0.62), foam);
	ALBEDO = mix(c, vec3(0.42, 0.58, 0.69), 1.0 - exp(-max(dist - 40.0, 0.0) * 0.00125));
}
