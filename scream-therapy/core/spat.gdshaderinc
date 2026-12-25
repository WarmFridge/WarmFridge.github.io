// Drops that have landed on something, and the way they ran afterwards. uv in metres, y down. how 0..1: how many of them have landed yet.
float spat_h(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
float spat(vec2 uv, float how, float flow) {
	float o = 0.0; vec2 away = normalize(uv + vec2(0.013, 0.21)); uv += 0.0011 * vec2(sin(uv.y * 410.0 + 3.0 * sin(uv.x * 230.0)), sin(uv.x * 370.0 + 3.0 * sin(uv.y * 260.0)));      // they come from below, and are longer that way; no two edges are alike
	for (int k = 0; k < 3; k++) {
		float size = k == 0 ? 0.047 : (k == 1 ? 0.017 : 0.0062); vec2 g = uv / size + float(k) * 7.3, i = floor(g);
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y)); float a = spat_h(c + 3.1), b = spat_h(c + 17.7), e = spat_h(c + 41.9); if (a > how * (k == 0 ? 0.50 : 0.72)) continue;
			vec2 d = g - c - vec2(0.5) - (vec2(b, e) - 0.5) * 0.7; float r = 0.06 + 0.25 * b * b * b; vec2 l2 = vec2(dot(d, away), dot(d, vec2(-away.y, away.x)) * (1.25 + 1.3 * e)); float lob = r * (1.0 + 0.10 * sin(atan(d.y, d.x) * 2.0 + b * 30.0) + 0.06 * sin(atan(d.y, d.x) * 3.0 + e * 20.0));
			o = max(o, smoothstep(lob + 0.05, lob - 0.03, length(l2)));
			if (flow > 0.0 && e > 0.55 && k < 2) { float l = flow * (0.5 + 2.2 * a / max(how, 0.01)) * (k == 0 ? 0.8 : 1.0); float w = r * (0.42 + 0.12 * sin(d.y * 9.0)); o = max(o, smoothstep(w, w * 0.4, abs(d.x + 0.05 * sin(d.y * 6.0))) * step(0.0, d.y) * smoothstep(l, l - 0.12, d.y)); }
		}
	}
	return o;
}
