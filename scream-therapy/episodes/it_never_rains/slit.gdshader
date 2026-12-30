shader_type spatial;
render_mode unshaded, shadows_disabled;
// The little window at the top of the basement wall. The lawn starts right behind it, and later so does the water.
#include "weather.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform float full = 0.0;                // how high the water stands against the glass
uniform float rain = 0.0;
uniform vec4 holes[12];                  // where a stone hit it (z, y), how big the hole is (0: only a star), and a number of its own
uniform int many = 0;                    // how many of those there are
uniform float bare = 0.0;                // 1: the glass is out, and only its teeth are left in the frame. 2: not even those
varying vec3 wp;
float h1(float a) { return fract(sin(a * 12.9898) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 d = normalize(wp - eye); float y = (wp.y - 1.60) / 0.42;
	vec3 c = sky(normalize(vec3(d.x, max(d.y, 0.02) + 0.05, d.z))); vec2 g = wp.zy + d.zy / max(d.x, 0.05) * 0.12;
	float blade = floor(g.x * 90.0), tall = 0.035 + 0.085 * h1(blade) * h1(blade * 1.7 + 3.0) + 0.03 * texture(cloud, vec2(g.x * 1.3, 0.2)).r, lean = (h1(blade + 9.0) - 0.5) * 0.7 + 0.25 * sin(TIME * 9.0 + blade) * min(gloom, 1.5);
	float px = fract(g.x * 90.0 + (g.y - 1.6) * lean * 40.0) - 0.5; float grass = step(abs(px), 0.5 * (1.0 - clamp((g.y - 1.6) / tall, 0.0, 1.0))) * step(g.y, 1.6 + tall); grass = max(grass, smoothstep(1.632, 1.622, g.y));
	c = mix(c, vec3(0.045, 0.070, 0.022) * daylight(vec3(0.0, 1.0, 0.0), 1.0) * 1.6, grass);
	vec2 q = wp.zy * vec2(26.0, 9.0); float col = floor(q.x), run = texture(cloud, vec2(col * 0.137, q.y * 0.05 + TIME * (0.12 + 0.25 * h1(col)))).r; float drip = smoothstep(0.62, 0.72, run) * smoothstep(0.5, 0.1, abs(fract(q.x) - 0.5)) * rain;
	float wave = full + 0.018 * sin(wp.z * 14.0 + TIME * 5.0) + 0.012 * sin(wp.z * 31.0 - TIME * 8.0), under = smoothstep(0.012, -0.012, y - wave) * step(0.001, full); vec2 s = wp.zy * 2.6 + d.zy * 0.4;
	float silt = texture(sea, s + vec2(TIME * 0.21, TIME * 0.05)).b * 0.6 + texture(cloud, s * 0.8 - vec2(TIME * 0.13, 0.0)).r * 0.5; vec3 mud = mix(vec3(0.020, 0.016, 0.009), vec3(0.120, 0.092, 0.048), silt) * (0.35 + 1.0 * smoothstep(0.5, 0.0, wave - y)) * three(vec3(1.0), vec3(0.7, 0.8, 0.5), vec3(0.32, 0.36, 0.33)) + flash * vec3(0.05, 0.055, 0.05) * silt;
	c = mix(c, mud, under); float lip = smoothstep(0.030, 0.0, abs(y - wave)) * step(0.001, full); c += lip * (0.25 + 0.75 * texture(sea, wp.zy * 6.0 + TIME * 0.2).g) * (sky(vec3(0.6, 0.5, 0.0)) + 0.02) * 1.2;
	// the glass in front of all that: old, streaked, and more and more of it is not there any more
	vec2 g2 = wp.zy; float grime = texture(cloud, g2 * vec2(2.3, 0.9) + 0.3).r * 0.6 + texture(cloud, g2 * vec2(9.0, 3.1)).r * 0.4, lit = dot(sky(vec3(0.7, 0.6, 0.0)), vec3(0.6)) + 0.03, gl = 0.04 + 0.4 * pow(clamp(1.0 - abs(d.x), 0.0, 1.0), 4.0); vec3 pane = mix(c, vec3(0.62, 0.68, 0.64) * lit, 0.26 + 0.40 * smoothstep(0.36, 0.72, grime)) + gl * vec3(0.02, 0.024, 0.022); pane = mix(pane, pane * 1.45 + vec3(0.01), drip * 0.6);
	c *= mix(1.0, 0.62, smoothstep(1.0, 1.4, gloom));          // clean through a hole it is darker out there than the dirt on the glass makes it look
	float there = 1.0, line = 0.0, white = 0.0, px2 = max(fwidth(g2.x) + fwidth(g2.y), 0.0006);
	for (int i = 0; i < many; i++) {
		vec2 m = g2 - holes[i].xy; float r = length(m), s0 = holes[i].w, wide = holes[i].z; if (r > 0.34) continue;
		float ways = 5.0 + floor(4.0 * h1(s0 + 2.0)), turn_ = atan(m.y, m.x) / 6.2831853 + 0.5, a = (turn_ + 0.085 * sin(turn_ * 6.2831853 + s0 * 2.1) + 0.030 * sin(turn_ * 18.849556 + s0)) * ways + s0, id = mod(floor(a), ways), k = h1(id * 3.7 + s0), mid = 0.5 + 0.30 * (k - 0.5), bend = (fract(a) - mid - 0.05 * sin(r * 40.0 + k * 9.0) * smoothstep(0.02, 0.10, r)) * 6.2831853 / ways * max(r, 0.004), far = (0.07 + 0.22 * h1(id * 1.9 + s0 * 1.3)) * (0.45 + wide * 14.0);
		line = max(line, smoothstep(0.0011 + px2 * 0.8, 0.0004, abs(bend)) * smoothstep(far, far * 0.6, r) * (0.60 + 0.40 * k));
		float ring_ = wide * 1.9 + 0.014 + 0.020 * h1(id * 5.1 + s0); line = max(line, smoothstep(0.0011 + px2 * 0.8, 0.0004, abs(r * cos((fract(a) - 0.5) * 6.2831853 / ways) - ring_ - 0.022 * (fract(a) - 0.5) * (k - 0.5))) * step(0.52, h1(id + s0 * 7.0)) * 0.7);
		// the edge of the hole runs out to a point along every crack, and between two of them a tooth of glass is left
		float f = fract(a), tip = h1(id * 2.3 + s0 * 2.0), tooth = wide * (0.50 + 0.50 * h1(mod(id + step(mid, f), ways) + s0 * 3.0)), w = (f < mid ? mid : 1.0 - mid) * 6.2831853 / ways, w1 = abs(f - mid) * 6.2831853 / ways; tip = wide * (0.90 + 0.95 * tip * tip); float e = tip * tooth * sin(w) / max(tooth * sin(w - w1) + tip * sin(w1), 1e-5);          // straight from the one to the other
		there = min(there, smoothstep(e - px2, e + px2 * 0.5, r)); white = max(white, smoothstep(e + 0.007 + px2, e, r) * step(0.002, wide)); if (wide < 0.002) white = max(white, smoothstep(0.012, 0.004, r));
	}
	if (bare > 0.0) { float side = min(min(g2.x + 2.35, -1.45 - g2.x), abs(g2.x + 1.90) - 0.012), up = min(g2.y - 1.632, 1.988 - g2.y), z = side < up ? g2.y * 13.0 : g2.x * 13.0 + 4.0, n0 = floor(z), tooth = 0.010 + 0.070 * mix(h1(n0), h1(n0 + 1.0), fract(z)) * h1(n0 * 0.37 + 1.0) * (1.0 - abs(fract(z) - 0.5)); there = min(there, bare > 1.5 ? 0.0 : smoothstep(tooth + px2, tooth - px2, min(side, up))); }
	ALBEDO = mix(c, mix(pane, vec3(0.80, 0.92, 0.90) * (lit + 0.03) * 2.6, clamp(line * 0.72 + white * 0.85, 0.0, 0.95)), there);
}
