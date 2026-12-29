// The big one, painted on the sky: a cloud that turns as a whole, what hangs down from it, and the lightning in it. It is all slow, that is what makes it so far away.
uniform vec4 beast = vec4(0.0, 4.0, 0.7, 0.0);           // which way, how far off and how wide (both in heights of the cloud), and how much of it there is
uniform vec3 bolt = vec3(0.0);                           // which way, how bright, which one
uniform float spin = 0.0;
float hash1(float n) { return fract(sin(n * 78.233) * 43758.5453); }
float toward(float a, float b) { float q = a - b; return q - 6.2831853 * round(q / 6.2831853); }
// The underside of it, going round over your head
vec3 under(vec3 d, float light) {
	vec2 p = d.xz / (max(d.y, 0.0) + 0.05), v = p - vec2(cos(beast.x), sin(beast.x)) * beast.y; float rr = log(length(v) + 0.06), aa = atan(v.y, v.x) * 0.1591549;
	float a = textureLod(cloud, vec2(aa + rr * 0.35 + spin * 0.010, rr * 0.42 - spin * 0.006), 0.0).r, b = textureLod(cloud, vec2(aa * 3.0 + rr * 1.1 + spin * 0.022, rr * 1.35), 0.0).r, c = textureLod(cloud, vec2(aa * 7.0 + rr * 2.3 + spin * 0.035, rr * 3.3), 0.0).r;
	float h = a * 0.52 + b * 0.32 + c * 0.16, near_ = max(dot(normalize(d.xz + 1e-4), vec2(cos(bolt.x), sin(bolt.x))), 0.0); vec3 col = mix(vec3(0.010, 0.013, 0.013), vec3(0.150, 0.160, 0.128), smoothstep(0.34, 0.70, h)) * light;
	return col + bolt.y * vec3(0.55, 0.62, 0.80) * (0.05 + 1.5 * h * h * h) * (0.18 + 1.2 * near_ * near_ * near_ * near_);
}
// What hangs down from it. Alpha is where it is
vec4 funnel(vec3 d, float light) {
	float el = max(d.y, 0.0) / length(d.xz), y = el * beast.y, a = toward(atan(d.z, d.x), beast.x); if (y > 1.25) return vec4(0.0);
	float rough = textureLod(cloud, vec2(sign(a) * 0.23 + spin * 0.016, y * 1.7 - spin * 0.05), 0.0).r + 0.4 * textureLod(cloud, vec2(sign(a) * 0.41 + spin * 0.05, y * 6.0), 0.0).r - 0.7, foot = max(1.0 - y / 0.20, 0.0);
	float wide = beast.z * (0.56 + 0.26 * y + 1.9 * pow(max(y - 0.52, 0.0), 2.0)) * (1.0 + 1.1 * foot * foot), hw = asin(min(wide / beast.y, 0.99)), x = a / hw + sign(a) * rough * mix(0.16, 0.42, foot); if (abs(x) > 1.0) return vec4(0.0);
	float s = asin(clamp(x, -1.0, 1.0)) * 0.3183099, big = textureLod(cloud, vec2(s + spin * 0.085 + y * 0.35, y * 0.75 - s * 0.45), 0.0).r, fine = textureLod(cloud, vec2(s * 3.0 + spin * 0.27, y * 3.4 - s * 1.7), 0.0).r, h = big * 0.62 + fine * 0.38, rim = 1.0 - abs(x);
	vec3 col = mix(vec3(0.004, 0.005, 0.006), vec3(0.078, 0.080, 0.064), smoothstep(0.30, 0.74, h)) * light * (0.45 + 0.55 * smoothstep(0.5, -0.5, s)); col = mix(col, mix(vec3(0.030, 0.021, 0.013), vec3(0.150, 0.112, 0.072), fine) * light, smoothstep(0.0, 0.7, foot) * 0.85);
	col += bolt.y * vec3(0.40, 0.46, 0.62) * smoothstep(0.45, 0.8, h) * 0.22 * exp(-4.0 * pow(abs(toward(beast.x + a, bolt.x)), 2.0));
	float id = floor(spin * 0.7), t = fract(spin * 0.7), on = step(0.45, hash1(id)) * exp(-t * 7.0) * (0.6 + 0.4 * sin(t * 90.0)); vec2 q = vec2(a / hw - (hash1(id + 3.0) - 0.5) * 1.6, (y - 0.02) * 2.2); col += on * vec3(0.30, 0.95, 0.85) * (exp(-dot(q, q) * 26.0) * 0.9 + exp(-dot(q, q) * 5.0) * 0.16) * beast.w;
	return vec4(col, smoothstep(0.0, 0.10, rim) * smoothstep(1.22, 0.90, y));
}
// A bolt, and the cloud round it
vec3 strike(vec3 d) {
	if (bolt.y < 0.01) return vec3(0.0);
	float el = d.y / length(d.xz); if (el < 0.0 || el > 1.6) return vec3(0.0);
	float way = (textureLod(cloud, vec2(bolt.z * 0.37, el * 0.55), 0.0).r - 0.5) * 0.60 + (textureLod(cloud, vec2(bolt.z * 0.71, el * 2.7), 0.0).r - 0.5) * 0.16 + (textureLod(cloud, vec2(bolt.z * 0.13, el * 9.0), 0.0).r - 0.5) * 0.045, a = abs(toward(atan(d.z, d.x), bolt.x) - way);
	return bolt.y * vec3(0.80, 0.88, 1.0) * (smoothstep(0.0075, 0.0015, a) * 3.0 + exp(-a * 26.0) * 0.30 + exp(-a * 5.0) * 0.07) * smoothstep(1.6, 0.9, el);
}
