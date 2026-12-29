shader_type spatial;
// A mirror that has nearly gone: the room behind you, dim, through brown spots and a black edge.
uniform sampler2D tile : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 lo = vec3(-1.25, 0.0, -1.45);
uniform vec3 hi = vec3(1.15, 2.35, -0.05);
uniform vec3 lamp = vec3(-0.10, 2.02, -0.62);
uniform float lit = 1.0;
uniform vec3 you = vec3(0.0, -9.0, 0.0); uniform vec3 face = vec3(1.0, 0.0, 0.0); uniform vec3 hand0 = vec3(0.0, -9.0, 0.0); uniform vec3 hand1 = vec3(0.0, -9.0, 0.0);
// You, as far as such a mirror still shows anybody: somebody standing there, with the lamp on their hair and shoulders.
float bar(vec3 p, vec3 a, vec3 b, float r) { vec3 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)) - r; }
float egg(vec3 p, vec3 r) { return (length(p / r) - 1.0) * min(r.x, min(r.y, r.z)); }
float join(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float someone(vec3 q, vec3 at, vec3 f, vec3 x) {
	vec3 o = q - at; vec3 p = vec3(dot(o, x), o.y, dot(o, f)); float d = egg(p - vec3(0.0, 0.025, 0.0), vec3(0.079, 0.112, 0.098)); d = join(d, egg(p - vec3(0.0, -0.050, 0.030), vec3(0.058, 0.070, 0.062)), 0.05);
	d = join(d, bar(p, vec3(0.0, -0.08, -0.015), vec3(0.0, -0.22, -0.030), 0.053), 0.03); d = join(d, bar(p, vec3(-0.150, -0.290, -0.030), vec3(0.150, -0.290, -0.030), 0.058), 0.10); d = join(d, egg(p - vec3(0.0, -0.46, -0.02), vec3(0.172, 0.34, 0.115)), 0.08);
	for (int i = 0; i < 2; i++) { vec3 h = i == 0 ? hand0 : hand1; float s = i == 0 ? -1.0 : 1.0; vec3 sh = at + x * 0.172 * s - f * 0.030 - vec3(0.0, 0.30, 0.0); if (h.y < -5.0 || distance(h, sh) > 0.70) { h = sh + vec3(0.0, -0.55, 0.0) + x * 0.06 * s; } vec3 el = (sh + h) * 0.5 + x * 0.05 * s - vec3(0.0, 0.5 * sqrt(max(0.27 - dot(h - sh, h - sh), 0.0)), 0.0); d = join(d, min(bar(q, sh, el, 0.046), join(bar(q, el, h, 0.034), length(q - h) - 0.042, 0.03)), 0.05); }
	return d;
}
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec3 r = vec3(-v.x, v.y, v.z); r += vec3(1e-5);
	vec3 k = max((lo - wp) / r, (hi - wp) / r); float t = min(k.x, min(k.y, k.z)); vec3 q = wp + r * t; vec2 u = k.x <= t ? q.zy : k.y <= t ? q.xz : q.xy;
	vec3 c = k.y <= t ? vec3(0.10, 0.075, 0.045) : textureLod(tile, vec2(u.x, -u.y) / 1.2, 3.0).rgb; float far = distance(q, lamp); c *= 0.62 / (0.25 + far * far);
	float near = length(cross(r, lamp - wp)); c += vec3(1.0, 0.80, 0.50) * smoothstep(0.075, 0.03, near) * 2.4 + vec3(0.5, 0.36, 0.18) * 0.02 / (near * near + 0.03);
	vec3 f = normalize(vec3(face.x, 0.0, face.z) + vec3(1e-4)), x = vec3(-f.z, 0.0, f.x), at = you - f * 0.085; float go = max(dot(at - wp, r) - 0.75, 0.0), least = 1.0, sd = 1.0; vec3 g = wp + r * go;
	if (length(cross(r, at - vec3(0.0, 0.35, 0.0) - wp)) < 0.95) { for (int i = 0; i < 26; i++) { sd = someone(g, at, f, x); least = min(least, sd); if (sd < 0.003 || go > t) { break; } go += sd; g = wp + r * go; } }
	if (go < t) {
		vec3 l = lamp - g; float ll = dot(l, l); vec2 k1 = vec2(1.0, -1.0) * 0.006; vec3 n = normalize(k1.xyy * someone(g + k1.xyy, at, f, x) + k1.yyx * someone(g + k1.yyx, at, f, x) + k1.yxy * someone(g + k1.yxy, at, f, x) + k1.xxx * someone(g + k1.xxx, at, f, x)); vec3 o = g - at; float up = max(dot(n, l) / sqrt(ll), 0.0);
		vec3 cloth = vec3(0.115, 0.150, 0.140), skin = vec3(0.30, 0.185, 0.125), hair = vec3(0.030, 0.022, 0.016); vec3 c2 = mix(skin, cloth, max(smoothstep(-0.185, -0.205, o.y), smoothstep(0.112, 0.120, length(o.xz)))); c2 = mix(c2, hair, smoothstep(0.045, 0.020, dot(o, f) - max(o.y - 0.02, 0.0) * 0.55) * smoothstep(-0.115, -0.09, o.y)); if (min(distance(g, hand0), distance(g, hand1)) < 0.08) { c2 = skin; }
		float eyes = min(length(o - f * 0.085 - x * 0.032 - vec3(0.0, 0.005, 0.0)), length(o - f * 0.085 + x * 0.032 - vec3(0.0, 0.005, 0.0))); c2 *= mix(0.12, 1.0, smoothstep(0.012, 0.034, eyes));          // no eyes to be made out, only where they are
		c2 *= 0.16 + 0.62 * up / (0.25 + ll) + 0.05 * max(n.y, 0.0); c = mix(c, c2, smoothstep(0.022, 0.004, least));
	}
	vec2 e = abs(UV - 0.5) * 2.0; vec3 d = texture(dirt, UV * 0.7 + 0.1).rgb; float m = clamp(dot(d, vec3(0.333)) * 5.9, 0.0, 1.0); float gone = smoothstep(0.72, 1.10, max(e.x, e.y) + (0.5 - m) * 0.9); gone = max(gone, smoothstep(0.30, 0.18, m) * 0.8);
	ALBEDO = vec3(0.02, 0.016, 0.011) + 0.05 * d; ROUGHNESS = 0.25; SPECULAR = 0.5; EMISSION = c * vec3(1.05, 0.86, 0.58) * lit * (1.0 - 0.93 * gone) * 2.3;
}
