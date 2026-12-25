shader_type spatial;
render_mode unshaded, cull_disabled;
// The eighth window: a hallway with the light off. Somebody in there strikes a match, and every time he does he is a little nearer.
uniform float room_up = 1.0;
uniform mat4 to_window;                 // world to window: x along the sill, y up from the sill, z out through the glass
uniform float awake = 0.0;
uniform float fire = 0.0;               // his match
uniform float nigh = 2.7;               // how far off he is
uniform float there = 1.0;              // 0: nobody is holding it
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h1(float a) { return fract(sin(a * 91.7) * 43758.5); }
float n1(float a) { float i = floor(a), f = fract(a); return mix(h1(i), h1(i + 1.0), f * f * (3.0 - 2.0 * f)); }
float h2(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec3 eye = (to_window * vec4(CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, 1.0)).xyz, q = (to_window * vec4(wp, 1.0)).xyz, d = normalize(q - eye);
	vec3 F = vec3(0.13, 0.50 + 0.01 * sin(TIME * 1.3), nigh - 0.34); float lit = fire * (0.92 + 0.16 * n1(TIME * 9.0));
	// the hallway: floor, ceiling, papered walls, a door at the end
	vec3 lo = vec3(-0.78, -0.80, -5.0), hi = vec3(0.86, 1.62, 3.5), far = mix(lo, hi, step(0.0, d)), t3 = (far - q) / (d + step(abs(d), vec3(1e-5)) * 1e-5); float t = min(t3.x, min(t3.y, t3.z)); vec3 p = q + d * t, n; vec3 c;
	if (t == t3.y) { n = vec3(0.0, -sign(d.y), 0.0); c = d.y < 0.0 ? vec3(0.17, 0.085, 0.045) * (0.6 + 0.4 * h2(vec2(floor(p.x / 0.13), 1.0))) * smoothstep(0.0, 0.05, abs(fract(p.x / 0.13) - 0.5) * -1.0 + 0.5) : vec3(0.34, 0.31, 0.25); }
	else {
		bool end = t == t3.z; n = end ? vec3(0.0, 0.0, -1.0) : vec3(-sign(d.x), 0.0, 0.0); float u = end ? p.x : p.z, s = abs(fract(u / 0.16) - 0.5) * 2.0; c = mix(vec3(0.40, 0.31, 0.18), vec3(0.30, 0.20, 0.12), smoothstep(0.55, 0.62, s)); vec2 g = vec2(fract(u / 0.16) - 0.5, fract(p.y / 0.21 + 0.5 * mod(floor(u / 0.16), 2.0)) - 0.5); c = mix(c, vec3(0.30, 0.07, 0.05), smoothstep(0.11, 0.07, length(g * vec2(1.0, 1.3))) * 0.8);
		if (p.y < -0.66) c = vec3(0.32, 0.29, 0.22);
		if (end) { vec2 o = abs(p.xy - vec2(0.05, 0.19)); float door = max(o.x - 0.40, o.y - 1.0); if (door < 0.07) c = vec3(0.33, 0.30, 0.23) * (door > 0.0 ? 1.1 : 0.75) * smoothstep(0.0, 0.012, abs(door)); vec2 k = abs(vec2(o.x - 0.19, abs(p.y - 0.19) - 0.45)); if (door < 0.0) c *= 1.0 - 0.45 * smoothstep(0.012, 0.0, abs(max(k.x - 0.12, k.y - 0.33))); }
	}
	vec3 l = F - p; float r2 = dot(l, l); vec3 col = c * lit * max(dot(n, normalize(l)), 0.0) / (0.16 + r2) * 1.9;
	// whoever it is
	float th = (nigh - q.z) / max(d.z, 0.05); vec3 b = q + d * th; vec2 m = b.xy + vec2(0.06, 0.0); float he = 0.0; vec3 nn = vec3(0.0, 0.0, -1.0), hc = vec3(0.0); float px = 0.006 + 0.002 * nigh;
	if (th < t && there > 0.0) {
		float w = 0.075 + 0.155 * smoothstep(0.735, 0.60, m.y) + 0.03 * smoothstep(0.5, -0.4, m.y), coat = smoothstep(px, -px, abs(m.x) - w) * smoothstep(0.80, 0.74, m.y); if (coat > 0.0) { he = coat; nn = normalize(vec3(m.x / w, 0.1, -sqrt(max(1.0 - m.x * m.x / (w * w), 0.02)))); hc = vec3(0.060, 0.030, 0.024); }
		vec2 e = (m - vec2(0.0, 0.858)) / vec2(0.083, 0.120); float hd = smoothstep(1.0 + 0.10, 1.0 - 0.04, length(e)); if (hd > 0.0) { he = max(he, hd); nn = mix(nn, normalize(vec3(e, -sqrt(max(1.0 - dot(e, e), 0.02)))), hd); vec2 so = (vec2(abs(e.x), e.y) - vec2(0.42, 0.16)) / vec2(0.26, 0.17); hc = mix(hc, vec3(0.085, 0.056, 0.042) * (1.0 - 0.9 * smoothstep(1.0, 0.4, length(so))) * (1.0 - 0.6 * smoothstep(0.05, 0.0, abs(e.y + 0.50 - 0.16 * e.x * e.x)) * step(abs(e.x), 0.55)), hd); }
		vec2 br = (m - vec2(0.0, 0.945 + 0.03 * m.x)) / vec2(0.185, 0.026); vec2 cr = abs(m - vec2(0.0, 1.015)) - vec2(0.094 - 0.12 * max(m.y - 1.0, 0.0), 0.062); float hat = max(smoothstep(1.15, 0.9, length(br)), smoothstep(px, -px, max(cr.x, cr.y))); he = max(he, hat); hc = mix(hc, vec3(0.055, 0.050, 0.046), hat); nn = normalize(mix(nn, vec3(0.0, -0.75, -0.65), hat));
		vec3 L = F - b; float R2 = dot(L, L); vec3 own = hc * lit * max(dot(nn, normalize(L)) * 0.85 + 0.15, 0.0) / (0.10 + R2) * 0.62 * smoothstep(-0.30, 0.16, m.x + 0.10); vec2 ey = vec2(abs(e.x) - 0.40, e.y - 0.15) * vec2(0.083, 0.120); own += vec3(1.0, 0.72, 0.38) * lit * smoothstep(0.0046, 0.0016, length(ey)) * 0.75 * smoothstep(2.6, 1.7, nigh);
		col = mix(col, own, he * there);
	}
	// the match and two fingers
	float tf = (F.z - q.z) / max(d.z, 0.05); vec2 a = (q + d * tf).xy - F.xy;
	if (there > 0.0 && tf < t) {   // a thumb, a finger, and the knuckles going off into the dark
		vec2 g = a - vec2(0.0, -0.050); float th = length((g - vec2(clamp(g.x, 0.004, 0.040), 0.004 - 0.35 * clamp(g.x, 0.004, 0.040)))) - 0.0085, fg = length(g - vec2(clamp(g.x, 0.002, 0.036), -0.010 - 0.62 * clamp(g.x, 0.002, 0.036))) - 0.0095, kn = length((g - vec2(0.058, -0.038)) / vec2(1.25, 1.0)) - 0.024, k2 = length((g - vec2(0.040, -0.052)) / vec2(1.5, 1.0)) - 0.013, d2 = min(min(th, fg), min(kn, k2));
		float fi = smoothstep(0.0022, -0.0012, d2), rim = smoothstep(-0.010, 0.0, d2); col = mix(col, vec3(0.56, 0.35, 0.24) * lit * 1.25 * exp(-26.0 * length(a - vec2(0.0, -0.02)) + 0.9) * (1.0 - 0.55 * rim * step(g.y, -0.012)) * (1.0 - 0.6 * smoothstep(0.003, 0.0, abs(th - fg)) * step(g.x, 0.045)), fi); }
	float st = smoothstep(0.0022, 0.0010, abs(a.x + 0.10 * (a.y + 0.03))) * step(-0.050, a.y) * step(a.y, -0.004); col = mix(col, vec3(0.50, 0.30, 0.13) * lit, st * step(0.01, fire));
	float y = a.y / 0.062 + 0.06, sw = (n1(TIME * 5.0) - 0.5) * 0.5 * y * y, v = clamp(y / 0.95, 0.0, 1.0), wd = 1.08 * sqrt(v + 0.012) * pow(1.0 - v, 0.72) * 0.0165, dd = abs(a.x - sw * 0.016) / max(wd, 1e-4);
	col += (vec3(1.0, 0.42, 0.08) * smoothstep(1.0, 0.45, dd) * 1.1 + vec3(1.0, 0.82, 0.45) * smoothstep(0.8, 0.1, dd) * smoothstep(0.12, 0.4, v) * 1.8) * step(0.0, y) * step(y, 0.95) * smoothstep(0.0, 0.3, fire);
	col += vec3(1.0, 0.52, 0.18) * lit * (exp(-length(a) * 16.0) * 0.30 + exp(-length(a) * 4.5) * 0.045);
	ALBEDO = (col + vec3(0.010, 0.012, 0.018) * (0.4 + 0.6 * smoothstep(0.0, 1.0, q.y))) * room_up;
}
