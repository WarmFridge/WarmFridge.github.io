shader_type spatial;
render_mode unshaded, cull_disabled;
// What you see through the second window: a flat sea on a fine day, with the water halfway up the glass.
uniform float room_up = 1.0;                 // 0 before the room comes to life
uniform mat4 to_window;                 // world to window: x along the sill, y up from the sill, z out through the glass
uniform float awake = 0.0;              // 1 while you look at it
uniform float level = 0.44;             // where the water stands on the glass, metres above the sill
uniform float bright = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * noise(p); p = p * 2.03 + 17.1; a *= 0.5; } return s; }
vec3 sky(vec3 d) {
	vec3 c = mix(vec3(0.62, 0.78, 0.86), vec3(0.13, 0.36, 0.66), smoothstep(0.0, 0.55, d.y));
	float cl = fbm(vec2(d.x / max(d.y + 0.12, 0.05), 1.0 / max(d.y + 0.12, 0.05)) * 1.3 + TIME * 0.006);
	c = mix(c, vec3(0.86, 0.90, 0.92), smoothstep(0.56, 0.86, cl) * smoothstep(0.0, 0.12, d.y) * 0.6);
	float s = max(dot(d, normalize(vec3(0.42, 0.50, 0.90))), 0.0);
	return c + vec3(1.0, 0.92, 0.74) * (pow(s, 24.0) * 0.18 + pow(s, 900.0) * 3.0);
}
void fragment() {
	vec3 eye = (to_window * vec4(CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, 1.0)).xyz;
	vec3 q = (to_window * vec4(wp, 1.0)).xyz; vec3 d = normalize(q - eye);
	float t = TIME;
	float wl = level + 0.010 * sin(q.x * 5.0 + t * 1.1) + 0.006 * sin(q.x * 13.0 - t * 1.9) + 0.012 * sin(t * 0.55);
	vec3 c;
	if (q.y > wl) {
		c = sky(vec3(d.x, max(d.y, 0.0), d.z));
		if (d.y < -0.0005) {
			float far = (eye.y - wl) / -d.y; vec2 w = eye.xz + d.xz * far;
			vec2 p = w * vec2(1.6, 3.4); float e = 0.05;
			float h = fbm(p + t * 0.35), hx = fbm(p + vec2(e, 0) + t * 0.35), hz = fbm(p + vec2(0, e) + t * 0.35);
			vec3 n = normalize(vec3((h - hx) * 2.4, 1.0, (h - hz) * 2.4)); float soft = exp(-far * 0.03); n = normalize(mix(vec3(0, 1, 0), n, soft));
			vec3 r = reflect(d, n); r.y = abs(r.y); float fr = 0.03 + 0.97 * pow(1.0 - max(dot(-d, n), 0.0), 5.0);
			c = mix(vec3(0.03, 0.20, 0.27), sky(r), clamp(fr, 0.0, 1.0));
			c = mix(c, vec3(0.62, 0.78, 0.86), 1.0 - exp(-far * 0.006));
		}
		// far out, a small boat with nobody in it
		vec2 b = vec2(d.x / d.z - 0.060, d.y / d.z + (eye.y - wl) / 42.0) * 42.0; b.y -= 0.04 * sin(t * 0.8); b.x += b.y * 0.05 * sin(t * 0.6);
		float rim = 0.34 + 0.16 * b.x * b.x * 0.55; float hull = smoothstep(0.03, -0.03, abs(b.x) - 1.10 - b.y * 0.65) * smoothstep(-0.06, 0.0, b.y) * smoothstep(0.03, -0.03, b.y - rim);
		if (d.z > 0.0) { c = mix(c, c * 0.55, smoothstep(0.03, -0.03, abs(b.x) - 1.0) * smoothstep(-0.32, -0.02, b.y) * step(b.y, 0.0)); c = mix(c, b.y > rim - 0.07 ? vec3(0.20, 0.15, 0.11) : mix(vec3(0.20, 0.25, 0.26), vec3(0.50, 0.54, 0.52), smoothstep(0.02, 0.30, b.y)), hull); }
	} else {
		float under = wl - q.y;
		float up = smoothstep(-0.75, 0.35, d.y - under * 0.25);
		c = mix(vec3(0.0015, 0.007, 0.012), vec3(0.035, 0.24, 0.30), up * up);
		float shaft = fbm(vec2((d.x / max(d.z, 0.2)) * 5.0 + d.y * 1.6 + t * 0.05, t * 0.10)); c += vec3(0.05, 0.20, 0.22) * smoothstep(0.45, 0.85, shaft) * up * 0.8 * exp(-under * 2.0);
		for (int i = 0; i < 3; i++) {                                          // specks drifting at three distances
			float z = 0.35 + float(i) * 0.55; vec2 g = (eye.xy + d.xy / max(d.z, 0.2) * (z - eye.z)) * (9.0 - 2.0 * float(i)) + vec2(t * 0.06, -t * 0.045) + float(i) * 7.7;
			vec2 id = floor(g); vec2 o = fract(g) - 0.5 - (vec2(hash(id), hash(id + 9.1)) - 0.5) * 0.8; c += vec3(0.35, 0.50, 0.50) * smoothstep(0.045, 0.0, length(o)) * step(0.55, hash(id + 3.3)) * (0.10 + 0.25 * up);
		}
		// something long, a good way down
		vec2 s = vec2(d.x / max(d.z, 0.2) + 1.6 - fract(t * 0.035) * 3.4, d.y / max(d.z, 0.2) + 0.62 + 0.05 * sin(t * 0.3)); float body = length(s * vec2(1.0, 5.5 + 3.0 * s.x)) - 0.42;
		c *= 1.0 - 0.55 * awake * smoothstep(0.16, -0.12, body);
		c = mix(c, vec3(0.50, 0.70, 0.72), smoothstep(0.014, 0.0, under) * 0.55);
	}
	ALBEDO = (c * bright) * room_up;
}
