shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Small things that come in at a window. Where each one is follows from four random numbers and how long ago the window was opened.
uniform int kind = 0;                   // 0 rain on the wind, 1 dust, 2 drops of water, 3 cold air along the floor, 4 cold air coming down the wall
uniform float age = -1.0;               // seconds since it began. Negative: nothing yet
uniform float most = 6.0;               // and when it lets up
uniform float sill = 0.80;
uniform vec3 tone : source_color = vec3(0.6);
uniform float strong = 1.0;
varying float a; varying float s;
float h(float x) { return fract(sin(x * 91.345) * 47453.5453); }
void vertex() {
	vec4 r = INSTANCE_CUSTOM; vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; vec3 p = vec3(0.0), x = vec3(1.0, 0.0, 0.0), y = vec3(0.0, 1.0, 0.0); vec2 size = vec2(0.01); a = 0.0; s = r.x; float going = smoothstep(0.0, 0.25, age) * smoothstep(most, most - 0.8, age);
	if (kind == 0) {
		float T = mix(0.45, 0.75, r.y), u = age / T + r.x * 7.0, k = floor(u), t = fract(u) * T; float q = h(k * 1.7 + r.z), w = h(k * 2.3 + r.w); vec3 v = vec3((w - 0.5) * 1.6, -0.9 - 1.1 * q, mix(3.2, 5.2, h(k + r.x)));
		p = vec3((q - 0.5) * 0.72, sill + 0.06 + 0.52 * w, -0.02) + v * t - vec3(0.0, 4.9 * t * t, 0.0); v.y -= 9.8 * t; y = normalize(v); x = normalize(cross(y, cam - p)); size = vec2(0.0016, mix(0.030, 0.060, r.y)); a = going * step(h(k * 3.1 + r.y), going) * smoothstep(0.0, 0.02, t) * step(0.0, p.y) * 0.55;
	} else if (kind == 1) {
		float t = age - r.w * most * 0.6; float e = floor(r.x * 4.0); vec3 o = e < 1.0 ? vec3(-0.44, sill + 1.16 * r.y, 0.03) : e < 2.0 ? vec3(0.44, sill + 1.16 * r.y, 0.03) : e < 3.0 ? vec3((r.y - 0.5) * 0.9, sill + 1.20, 0.03) : vec3((r.y - 0.5) * 1.1, 2.74, 0.04);
		p = o + vec3((r.z - 0.5) * 0.5, 0.10, 0.35 + 0.45 * r.z) * (1.0 - exp(-t * 1.6)) - vec3(0.0, 0.13 * t + 0.03 * t * t, 0.0); vec3 f = normalize(cam - p); x = normalize(cross(vec3(0.0, 1.0, 0.0), f)); y = cross(f, x); size = vec2(0.05 + 0.20 * (1.0 - exp(-t * 1.2))) * mix(0.6, 1.3, r.z); a = step(0.0, t) * smoothstep(0.0, 0.15, t) * exp(-t * 0.9) * 0.42;
	} else if (kind == 2) {
		float T = mix(0.28, 0.50, r.y), u = age / T + r.x * 9.0, k = floor(u), t = fract(u) * T; float q = h(k * 1.3 + r.z), w = h(k * 2.9 + r.w); bool top = r.w > 0.72; vec3 o = top ? vec3((q - 0.5) * 0.70, sill + 0.03, 0.12) : vec3((q - 0.5) * 0.80, 0.01, 0.44 + 0.10 * w); vec3 v = top ? vec3((w - 0.5) * 0.5, 0.35 + 0.5 * h(k + r.x), 0.6 + 0.7 * w) : vec3((w - 0.5) * 1.5, 0.7 + 1.7 * h(k + r.x), -0.2 + 1.0 * h(k + r.y));
		p = o + v * t - vec3(0.0, 4.9 * t * t, 0.0); v.y -= 9.8 * t; y = normalize(v + vec3(0.0, 0.0001, 0.0)); x = normalize(cross(y, cam - p)); float d = mix(0.0016, 0.0042, q * q); size = vec2(d, d + length(v) * 0.0035); a = going * step(0.55, age + (top ? 0.4 : 0.0)) * step(0.0, p.y) * 0.8;
	} else if (kind == 3) {
		float t = age - 0.7 - r.w * most * 0.45; float an = (r.x - 0.5) * 2.6; float go = 1.7 * (1.0 - exp(-t * 0.55)); p = vec3((r.y - 0.5) * 0.5 + sin(an) * go, 0.03 + 0.16 * r.z, 0.15 + cos(an) * go); x = vec3(cos(r.x * 6.3 + t * 0.2), 0.0, sin(r.x * 6.3 + t * 0.2)); y = vec3(-x.z, 0.0, x.x); size = vec2(0.20 + 0.34 * (1.0 - exp(-t))); a = step(0.0, t) * smoothstep(0.0, 0.9, t) * smoothstep(most, most - 1.0, age) * 0.16;
	} else {
		float T = 1.5, u = age / T + r.x * 3.0, k = floor(u), t = fract(u); float q = h(k + r.z); p = vec3((q - 0.5) * 0.56, sill + 0.24 - 0.98 * t * t - 0.12 * t, 0.06 + 0.16 * smoothstep(0.05, 0.5, t) + 0.05 * r.w); size = vec2(0.20 + 0.10 * t, 0.17 + 0.16 * t); a = going * smoothstep(0.0, 0.25, t) * smoothstep(1.0, 0.65, t) * step(0.0, age - t * T + 0.2) * 0.15;
	}
	if (age < 0.0 || a <= 0.002) { size = vec2(0.0); }
	VERTEX = p + (x * VERTEX.x * size.x + y * VERTEX.y * size.y) * 2.0; NORMAL = normalize(cross(x, y)); a *= strong;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float d = length(q); float soft = kind == 0 ? smoothstep(1.0, 0.2, abs(q.x)) * smoothstep(1.0, 0.3, abs(q.y)) : kind == 2 ? smoothstep(1.0, 0.75, d) : smoothstep(1.0, 0.05, d);
	if (kind == 1 || kind > 2) { float n = sin(q.x * 5.0 + s * 40.0) * sin(q.y * 4.3 + s * 17.0) * 0.5 + 0.5; soft *= mix(0.45, 1.0, n); }
	ALBEDO = tone; ROUGHNESS = kind == 0 || kind == 2 ? 0.15 : 1.0; SPECULAR = kind == 0 || kind == 2 ? 0.8 : 0.0; if (kind == 2) { NORMAL = normalize(NORMAL + (VIEW - NORMAL) * 0.5 + vec3(q.x, -q.y, 0.0) * 0.8); EMISSION = tone * 0.35 * smoothstep(0.35, 0.0, length(q - vec2(-0.3, -0.35))); }
	if (kind == 0) { EMISSION = tone * 0.22; }
	ALPHA = a * soft;
}
