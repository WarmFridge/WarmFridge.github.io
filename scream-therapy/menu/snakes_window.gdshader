shader_type spatial;
render_mode unshaded, cull_disabled;
// The eleventh window: high grass at night, and a couple of thick boughs that lie across the glass. Look at them for a while.
uniform float room_up = 1.0;
uniform mat4 to_window;                 // world to window: x along the sill, y up from the sill, z out through the glass
uniform float awake = 0.0;
uniform float slid = 0.0;               // how far they have gone, in metres
uniform float hum = 0.0;                // something goes through the grass
uniform sampler2D skins : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tile_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tile_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloud : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h1(float a) { return fract(sin(a * 91.7) * 43758.5); }
// blades of grass, one in every strip and leaning over into the next: how much there is of one, and how far up it you are
vec3 blades(vec2 p, float w, float tall, float seed, float soft) {
	vec3 o = vec3(0.0);
	for (int k = -2; k <= 2; k++) {
		float i = floor(p.x / w) + float(k), r = h1(i + seed), r2 = h1(i * 1.7 + seed + 3.0), high = tall * (0.55 + 0.6 * r2), y = (p.y + 0.9) / (high + 0.9); if (y > 1.0) continue;
		float go = (hum * 0.10 * exp(-pow(abs((i * w - 1.6 + 3.2 * fract(TIME * 0.11 + seed * 0.1)) / 0.22), 2.0)) + 0.02 * sin(TIME * 1.1 + i * 0.7 + seed)) * tall, x = (i + r) * w + ((r - 0.5) * 0.55 * high + go) * y * y, wide = w * (0.16 + 0.12 * r2) * (1.0 - y * y * 0.9), a = smoothstep(wide + soft, wide - soft, abs(p.x - x));
		if (a > o.x) o = vec3(a, y, (p.x - x) / wide * 0.5 + r2);
	}
	return o;
}
// one of them: its middle at this height, so thick. Colour, and how much of it
vec4 bough(vec3 q, vec3 d, float z, float high, float lean, float r, float turn, float gone, float seed) {
	float t = (z - q.z) / max(d.z, 0.05); vec2 p = (q + d * t).xy; float w = p.x * 2.3 + seed, y = high + lean * p.x + 0.055 * sin(w), s = lean + 0.1265 * cos(w), k = 1.0 / sqrt(1.0 + s * s), v = (p.y - y) * k / r, edge = fwidth(v) + 1e-4;
	if (abs(v) >= 1.0) return vec4(0.0);
	float a = asin(clamp(v, -1.0, 1.0)), c = sqrt(max(1.0 - v * v, 0.0)); vec3 up = vec3(-s * k, k, 0.0), n = up * v + vec3(0.0, 0.0, -c), on = vec3(k, s * k, 0.0), round_ = up * c + vec3(0.0, 0.0, v);
	float u = 0.5 + (a + turn) / TAU, along = (p.x / k + gone + seed) / (45.0 * r) , b = 0.12; vec2 g = vec2((u - b) / (1.0 - 2.0 * b) * 58.0, along * 380.0);
	vec3 m = texture(tile_n, vec2(g.x * 0.5, g.y)).xyz * 2.0 - 1.0, f = texture(tile_r, vec2(g.x * 0.5, g.y)).rgb; m.z = sqrt(max(1.0 - dot(m.xy, m.xy), 0.0)); n = normalize(n * m.z + round_ * m.x * 0.9 - on * m.y * 0.9);
	vec3 col = textureLod(skins, vec2((8.0 * 48.0 + 2.0 + clamp((u - b) / (1.0 - 2.0 * b), 0.02, 0.98) * 40.0) / 432.0, 0.12 + 0.70 * abs(fract(along * 0.71) * 2.0 - 1.0)), 0.0).rgb * mix(0.25, 1.0, f.r); col = mix(dot(col, vec3(0.3, 0.5, 0.2)) * vec3(0.62, 0.52, 0.42) + 0.012, col, smoothstep(0.35, 1.0, awake));
	// the lamp in the room behind you, and the moon from the other side
	vec3 l = normalize(vec3(0.10, 1.35, -1.5) - vec3(p, z)), e = normalize(l - d); float lamp = max(dot(n, l), 0.0), gl = pow(max(dot(n, e), 0.0), 38.0) * f.r, rim = pow(1.0 - c, 3.0) * step(0.0, v);
	return vec4(col * (lamp * vec3(1.10, 0.80, 0.50) + vec3(0.018, 0.024, 0.036)) + gl * vec3(0.34, 0.27, 0.20) + rim * vec3(0.10, 0.15, 0.22) * f.r, smoothstep(1.0, 1.0 - 2.0 * edge, abs(v)));
}
void fragment() {
	vec3 eye = (to_window * vec4(CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, 1.0)).xyz, q = (to_window * vec4(wp, 1.0)).xyz, d = normalize(q - eye), c;
	// the sky, the moon in it, and water as far as the trees
	float n = texture(cloud, d.xy * 0.55 + vec2(TIME * 0.002, 0.0)).r; vec3 md = normalize(vec3(-0.27, 0.36, 1.0)); float mo = acos(clamp(dot(d, md), -1.0, 1.0)); vec3 moon = vec3(0.62, 0.70, 0.80) * smoothstep(0.034, 0.030, mo) * (0.7 + 0.5 * texture(cloud, d.xy * 7.0).r) + vec3(0.10, 0.13, 0.18) * exp(-mo * 6.0) * (0.4 + n);
	c = vec3(0.012, 0.020, 0.034) + vec3(0.020, 0.028, 0.040) * n + moon;
	if (d.y < 0.0) { float t = (-1.5 - q.y) / min(d.y, -1e-3); vec2 p = (q + d * t).xz; float r = texture(cloud, p * vec2(0.5, 0.14) + TIME * 0.01).r; c = vec3(0.008, 0.013, 0.021) + vec3(0.15, 0.18, 0.22) * smoothstep(0.55, 0.85, r) * exp(-pow(abs((p.x / max(p.y, 0.1) + 0.27) * 9.0), 2.0)); }
	{ float t = (15.0 - q.z) / max(d.z, 0.02); vec2 p = (q + d * t).xy; float a = 0.0; for (int i = 0; i < 9; i++) { float k = float(i), x = -9.0 + 2.2 * k + 1.3 * h1(k), w = 0.13 + 0.12 * h1(k + 5.0) + 0.45 * exp(-(p.y + 1.5) * 1.6); a = max(a, smoothstep(w + 0.03, w - 0.03, abs(p.x - x + 0.05 * sin(p.y)))); } a = max(a, smoothstep(0.50, 0.62, texture(cloud, p * vec2(0.055, 0.075) + 0.2).r + 0.18 * (p.y - 3.2))) * step(-1.5, p.y); c = mix(c, vec3(0.006, 0.009, 0.013), a); }
	for (int i = 0; i < 3; i++) {
		float k = float(i), z = 2.4 - 0.85 * k, t = (z - q.z) / max(d.z, 0.05); vec2 p = (q + d * t).xy; vec3 b = blades(p, 0.085 - 0.012 * k, 0.70 - 0.10 * k, 7.0 * k, 0.003); float near = 1.0 / (0.5 + z * z);
		c = mix(c, (vec3(0.095, 0.110, 0.040) * near * (0.35 + 0.65 * b.y) + vec3(0.016, 0.024, 0.030) * b.y) * (0.65 + 0.5 * b.z), b.x);
	}
	float off = 0.0; vec4 s2 = bough(q, d, 0.34, 0.80, -0.30, 0.066, 0.35, -slid * 0.8 + 3.0, 2.2), s1 = bough(q, d, 0.17, 0.27, 0.16, 0.112, 0.55, slid, 0.4);
	{ vec3 b = blades((q + d * ((0.40 - q.z) / max(d.z, 0.05))).xy, 0.075, 0.62, 31.0, 0.002); c = mix(c, (vec3(0.16, 0.17, 0.055) * (0.25 + 0.75 * b.y)) * (0.55 + 0.6 * b.z), b.x); }
	c = mix(c, s2.rgb, s2.a);
	{ vec3 b = blades((q + d * ((0.25 - q.z) / max(d.z, 0.05))).xy + vec2(0.31, 0.0), 0.16, 0.50, 57.0, 0.0015); c = mix(c, (vec3(0.21, 0.21, 0.07) * (0.25 + 0.75 * b.y)) * (0.5 + 0.6 * b.z), b.x); }
	c = mix(c, s1.rgb, s1.a);
	// eyes, low down, that were not there before
	{ float t = (1.0 - q.z) / max(d.z, 0.05); vec2 p = (q + d * t).xy; for (int i = 0; i < 4; i++) { float k = float(i); vec2 o = vec2(-0.62 + 0.42 * k + 0.1 * h1(k), 0.44 + 0.13 * h1(k + 2.0)); float w = 0.016, bl = step(0.06, abs(fract(TIME * 0.13 + k * 0.31) - 0.5)); c += vec3(0.75, 0.62, 0.25) * smoothstep(0.0055, 0.0015, min(length(p - o - vec2(w, 0.0)), length(p - o + vec2(w, 0.0)))) * smoothstep(0.45 + 0.1 * k, 0.75 + 0.05 * k, awake) * bl * (1.0 - s1.a) * (1.0 - s2.a); } }
	ALBEDO = c * room_up;
}
