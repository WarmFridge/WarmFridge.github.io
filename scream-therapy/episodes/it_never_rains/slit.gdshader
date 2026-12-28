shader_type spatial;
render_mode unshaded, shadows_disabled;
// The little window at the top of the basement wall. The lawn starts right behind it, and later so does the water.
#include "weather.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform float full = 0.0;                // how high the water stands against the glass
uniform float rain = 0.0;
uniform float cracked = 0.0;             // 1 a star in it, 2 a hole
varying vec3 wp;
float h1(float a) { return fract(sin(a * 12.9898) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 d = normalize(wp - eye); float y = (wp.y - 1.60) / 0.42;
	vec3 c = sky(normalize(vec3(d.x, max(d.y, 0.02) + 0.05, d.z))); vec2 g = wp.zy + d.zy / max(d.x, 0.05) * 0.12;
	float blade = floor(g.x * 90.0), tall = 0.035 + 0.085 * h1(blade) * h1(blade * 1.7 + 3.0) + 0.03 * texture(cloud, vec2(g.x * 1.3, 0.2)).r, lean = (h1(blade + 9.0) - 0.5) * 0.7 + 0.25 * sin(TIME * 9.0 + blade) * min(gloom, 1.5);
	float px = fract(g.x * 90.0 + (g.y - 1.6) * lean * 40.0) - 0.5; float grass = step(abs(px), 0.5 * (1.0 - clamp((g.y - 1.6) / tall, 0.0, 1.0))) * step(g.y, 1.6 + tall); grass = max(grass, smoothstep(1.632, 1.622, g.y));
	c = mix(c, vec3(0.045, 0.070, 0.022) * daylight(vec3(0.0, 1.0, 0.0), 1.0) * 1.6, grass);
	vec2 q = wp.zy * vec2(26.0, 9.0); float col = floor(q.x), run = texture(cloud, vec2(col * 0.137, q.y * 0.05 + TIME * (0.12 + 0.25 * h1(col)))).r; float drip = smoothstep(0.62, 0.72, run) * smoothstep(0.5, 0.1, abs(fract(q.x) - 0.5)) * rain; c = mix(c, c * 1.7 + vec3(0.01), drip * 0.7);
	float wave = full + 0.018 * sin(wp.z * 14.0 + TIME * 5.0) + 0.012 * sin(wp.z * 31.0 - TIME * 8.0), under = smoothstep(0.012, -0.012, y - wave) * step(0.001, full); vec2 s = wp.zy * 2.6 + d.zy * 0.4;
	float silt = texture(sea, s + vec2(TIME * 0.21, TIME * 0.05)).b * 0.6 + texture(cloud, s * 0.8 - vec2(TIME * 0.13, 0.0)).r * 0.5; vec3 mud = mix(vec3(0.020, 0.016, 0.009), vec3(0.120, 0.092, 0.048), silt) * (0.35 + 1.0 * smoothstep(0.5, 0.0, wave - y)) * three(vec3(1.0), vec3(0.7, 0.8, 0.5), vec3(0.32, 0.36, 0.33)) + flash * vec3(0.05, 0.055, 0.05) * silt;
	c = mix(c, mud, under); float lip = smoothstep(0.030, 0.0, abs(y - wave)) * step(0.001, full); c += lip * (0.25 + 0.75 * texture(sea, wp.zy * 6.0 + TIME * 0.2).g) * (sky(vec3(0.6, 0.5, 0.0)) + 0.02) * 1.2;
	vec2 m = wp.zy - vec2(-1.66, 1.80); float r = length(m), a = atan(m.y, m.x) * 1.4324, arm = abs(fract(a + 0.12 * texture(cloud, vec2(floor(a) * 0.31, r * 1.6)).r) - 0.5), star = smoothstep(0.012 / max(r, 0.01) * 0.10, 0.0, arm - 0.0) * smoothstep(0.34, 0.05, r) + smoothstep(0.004, 0.0, abs(r - 0.045 - 0.02 * h1(floor(a)))) * step(0.3, h1(floor(a) + 4.0));
	if (cracked > 0.5) c = mix(c, vec3(0.55, 0.62, 0.62) * (dot(sky(vec3(0.7, 0.6, 0.0)), vec3(0.6)) + 0.03) * 1.8, clamp(star, 0.0, 1.0) * 0.85);
	float hole = cracked > 1.5 ? smoothstep(0.0, 0.008, r - (0.085 + 0.055 * h1(floor(a)) + 0.03 * texture(cloud, vec2(a * 0.2, 0.7)).r)) : 1.0; float gl = 0.04 + 0.4 * pow(1.0 - abs(d.x), 4.0);
	ALBEDO = c + hole * gl * vec3(0.02, 0.024, 0.022) + (1.0 - smoothstep(0.0, 0.006, abs(hole - 0.5) * 0.016)) * step(1.5, cracked) * vec3(0.05);
}
