// The big one, painted on the sky: a cloud that turns as a whole, what hangs down from it, and the lightning in it. It is all slow, that is what makes it so far away.
uniform vec4 beast = vec4(0.0, 4.0, 0.7, 0.0);           // which way, how far off and how wide (both in heights of the cloud), and how much of it there is
uniform vec3 bolt = vec3(0.0);                           // which way, how bright, which one
uniform float spin = 0.0;
uniform float pack = 0.0;                // the others, the fires, and more than one bolt at a time
uniform float alt = 0.0;                 // how high up you are yourself, in heights of the cloud
float hash1(float n) { return fract(sin(n * 78.233) * 43758.5453); }
float toward(float a, float b) { float q = a - b; return q - 6.2831853 * round(q / 6.2831853); }
// The underside of it, going round over your head
vec3 under(vec3 d, float light) {
	vec2 p = d.xz / (max(d.y, 0.0) + 0.05), v = p - vec2(cos(beast.x), sin(beast.x)) * beast.y; float rr = log(length(v) + 0.06), aa = atan(v.y, v.x) * 0.1591549;
	float a = textureLod(cloud, vec2(aa + rr * 0.35 + spin * 0.010, rr * 0.42 - spin * 0.006), 0.0).r, b = textureLod(cloud, vec2(aa * 3.0 + rr * 1.1 + spin * 0.022, rr * 1.35), 0.0).r, c = textureLod(cloud, vec2(aa * 7.0 + rr * 2.3 + spin * 0.035, rr * 3.3), 0.0).r;
	float h = a * 0.52 + b * 0.32 + c * 0.16, near_ = max(dot(normalize(d.xz + 1e-4), vec2(cos(bolt.x), sin(bolt.x))), 0.0); vec3 col = mix(vec3(0.010, 0.013, 0.013), vec3(0.150, 0.160, 0.128), smoothstep(0.34, 0.70, h)) * light;
	return col + bolt.y * vec3(0.55, 0.62, 0.80) * (0.05 + 1.5 * h * h * h) * (0.18 + 1.2 * near_ * near_ * near_ * near_);
}
vec3 dust_of(float k) { return mix(vec3(0.026, 0.020, 0.014), vec3(0.165, 0.128, 0.086), smoothstep(0.30, 0.72, k)); }
// What hangs down from it. Alpha is where it is
vec4 one(vec4 it, float way_round, vec3 d, float light) {
	float el = (alt > 0.0 ? d.y : max(d.y, 0.0)) / max(length(d.xz), 1e-3), y = el * it.y + alt, a = toward(atan(d.z, d.x), it.x); if (y > 1.25 || y < -0.03) return vec4(0.0);
	float rough = textureLod(cloud, vec2(sign(a) * 0.23 + way_round * 0.016, y * 1.7 - way_round * 0.05), 0.0).r + 0.4 * textureLod(cloud, vec2(sign(a) * 0.41 + way_round * 0.05, y * 6.0), 0.0).r - 0.7, foot = max(1.0 - y / 0.20, 0.0);
	float wide = it.z * (0.56 + 0.26 * y + 1.9 * pow(max(y - 0.52, 0.0), 2.0)) * (1.0 + 1.1 * foot * foot), hw = asin(min(wide / it.y, 0.99)), x = a / hw + sign(a) * rough * mix(0.16, 0.42, foot), low = smoothstep(0.26, 0.02, y); if (abs(x) > 1.0 && (low <= 0.0 || abs(a) > hw * 3.0)) return vec4(0.0);
	float s = asin(clamp(x, -1.0, 1.0)) * 0.3183099, big = textureLod(cloud, vec2(s + way_round * 0.085 + y * 0.35, y * 0.75 - s * 0.45), 0.0).r, fine = textureLod(cloud, vec2(s * 3.0 + way_round * 0.27, y * 3.4 - s * 1.7), 0.0).r, h = big * 0.62 + fine * 0.38, rim = 1.0 - abs(x);
	vec3 col = mix(vec3(0.004, 0.005, 0.006), vec3(0.078, 0.080, 0.064), smoothstep(0.30, 0.74, h)) * light * (0.45 + 0.55 * smoothstep(0.5, -0.5, s)); col = mix(col, mix(vec3(0.030, 0.021, 0.013), vec3(0.150, 0.112, 0.072), fine) * light, smoothstep(0.0, 0.7, foot) * 0.85);
	col += bolt.y * vec3(0.40, 0.46, 0.62) * smoothstep(0.45, 0.8, h) * 0.22 * exp(-4.0 * pow(abs(toward(it.x + a, bolt.x)), 2.0));
	float id = floor(way_round * 0.7), t = fract(way_round * 0.7), on = step(0.45, hash1(id)) * exp(-t * 7.0) * (0.6 + 0.4 * sin(t * 90.0)); vec2 q = vec2(a / hw - (hash1(id + 3.0) - 0.5) * 1.6, (y - 0.02) * 2.2); col += on * vec3(0.30, 0.95, 0.85) * (exp(-dot(q, q) * 26.0) * 0.9 + exp(-dot(q, q) * 5.0) * 0.16) * it.w;
	// it does not end like a boot: the last of it is lost in what it throws up, a wide low ring of earth that turns with it
	float body = step(abs(x), 1.0) * smoothstep(0.0, 0.10, rim) * smoothstep(1.22, 0.90, y) * smoothstep(-0.01, 0.10, y + rough * 0.12);
	if (low > 0.0) {
		float ax = abs(a) / hw, d0 = textureLod(cloud, vec2(a / hw * 0.11 - way_round * 0.13, y * 1.9 + way_round * 0.02), 0.0).r, d1 = textureLod(cloud, vec2(a / hw * 0.37 - way_round * 0.31, y * 5.3 - way_round * 0.05), 0.0).r, k = d0 * 0.62 + d1 * 0.38;
		float cloud_ = smoothstep(2.7, 0.9, ax + (d0 - 0.5) * 1.6 + y * 5.0) * smoothstep(0.24, 0.05, y + (k - 0.5) * 0.22); col = mix(col, dust_of(k) * light, cloud_ * mix(0.92, 0.75, body)); body = max(body, cloud_ * 0.93);
	}
	return vec4(col, body);
}
vec4 funnel(vec3 d, float light) { return one(beast, spin, d, light); }
// It has not come alone. The others are further off, and thinner, and one of them is a rope that has almost let go
const vec3 PACK[4] = { vec3(1.02, 2.9, 0.30), vec3(-0.98, 4.4, 0.55), vec3(2.35, 3.4, 0.17), vec3(-2.05, 2.5, 0.24) };
vec4 which(int i) { return vec4(beast.x + PACK[i].x + 0.05 * sin(spin * 0.07 + float(i) * 2.0), PACK[i].yz, 1.0); }
vec3 others(vec3 c, vec3 d, float light, vec3 air) {
	for (int i = 0; i < 4; i++) { vec4 f = one(which(i), spin * (0.8 + 0.3 * float(i)) + 40.0 * float(i), d, light); c = mix(c, mix(f.rgb, air, 0.10 + 0.05 * PACK[i].y), f.a * pack); }
	return c;
}
// Along the edge of the world it burns, and the lines are coming down
vec3 burning(vec3 d) {
	float el = max(d.y, 0.0) / max(length(d.xz), 1e-3), a = atan(d.z, d.x); vec3 c = vec3(0.0);
	for (int i = 0; i < 6; i++) { float k = float(i), da = toward(a, beast.x + 0.55 + k * 1.047 + 0.4 * sin(k * 3.7)), w = 0.10 + 0.08 * hash1(k + 2.0), s = textureLod(cloud, vec2(da * 0.9 + el * 1.2, el * 1.6 - spin * 0.03 + k * 0.3), 1.0).r; c += vec3(1.0, 0.30, 0.055) * exp(-da * da / (w * w)) * exp(-el * mix(9.0, 4.0, s)) * (0.35 + 0.9 * s) * (0.75 + 0.25 * sin(spin * (6.0 + k) + k * 2.0)) * 0.55; }
	float id = floor(spin * 1.1), t = fract(spin * 1.1), da = toward(a, hash1(id + 5.0) * 6.2831853), on = step(0.35, hash1(id + 9.0)) * exp(-t * 6.0) * (0.55 + 0.45 * sin(t * 80.0)); c += on * vec3(0.25, 0.95, 0.90) * (exp(-da * da * 260.0) * exp(-el * 26.0) * 1.8 + exp(-da * da * 9.0) * exp(-el * 7.0) * 0.30);
	return c * pack;
}
// A bolt, and the cloud round it
vec3 strike_of(vec3 hot, vec3 d) {
	hot.y = max(hot.y - 0.10, 0.0) * 1.15; if (hot.y < 0.01) return vec3(0.0);          // it goes out, it does not fade like a lamp
	float el = d.y / length(d.xz); if (el < 0.0 || el > 1.6) return vec3(0.0);
	float way = (textureLod(cloud, vec2(hot.z * 0.37, el * 0.55), 0.0).r - 0.5) * 0.60 + (textureLod(cloud, vec2(hot.z * 0.71, el * 2.7), 0.0).r - 0.5) * 0.16 + (textureLod(cloud, vec2(hot.z * 0.13, el * 9.0), 0.0).r - 0.5) * 0.045, a = abs(toward(atan(d.z, d.x), hot.x) - way);
	return hot.y * vec3(0.80, 0.88, 1.0) * (smoothstep(0.0075, 0.0015, a) * 3.0 + exp(-a * 26.0) * 0.30 + exp(-a * 5.0) * 0.07) * smoothstep(1.6, 0.9, el);
}
vec3 strike(vec3 d) { vec3 c = strike_of(bolt, d); if (pack > 0.0) { c += pack * (strike_of(vec3(bolt.x + 0.9 + hash1(bolt.z), bolt.y * 0.8, bolt.z + 31.0), d) + strike_of(vec3(bolt.x - 1.3 - hash1(bolt.z + 4.0), bolt.y * 0.6, bolt.z + 57.0), d)); } return c; }
