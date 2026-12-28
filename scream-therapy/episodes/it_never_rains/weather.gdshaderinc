// What the sky looks like. The same one in the living room window, in the little window of the basement, and in the hole where the house was.
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform float gloom = 0.0;                               // 0 a fine afternoon, 1 the wrong green, 2 nearly night
uniform float flash = 0.0;                               // lightning
uniform vec3 sunward = vec3(-0.38, 0.62, -0.69);
uniform float blow = 0.0;                                // how far the clouds have run
vec3 three(vec3 fine, vec3 green, vec3 black) { return gloom < 1.0 ? mix(fine, green, gloom) : mix(green, black, gloom - 1.0); }
vec3 sky(vec3 d) {
	float y = max(d.y, 0.0); vec2 p = d.xz / (y + 0.16); float n = textureLod(cloud, p * 0.050 + vec2(0.35, 0.2) * blow, 0.0).r, m = textureLod(cloud, p * 0.16 + vec2(0.61, 0.1) * blow, 0.0).r, h = n * 0.68 + m * 0.32;
	vec3 fine = mix(vec3(0.60, 0.75, 0.88), vec3(0.17, 0.37, 0.74), smoothstep(0.0, 0.7, y)); fine = mix(fine, vec3(0.96, 0.96, 0.94), smoothstep(0.52, 0.70, h) * 0.9);
	vec3 green = mix(vec3(0.40, 0.48, 0.25), vec3(0.12, 0.18, 0.12), smoothstep(0.0, 0.55, y)) * (0.45 + 1.1 * h);
	vec3 black = mix(vec3(0.070, 0.090, 0.076), vec3(0.014, 0.019, 0.022), smoothstep(0.0, 0.5, y)) * (0.35 + 1.3 * h);
	vec3 c = three(fine, green, black); c = mix(c, vec3(0.94, 1.0, 1.02) * dot(c, vec3(0.30, 0.45, 0.25)), 0.80 * smoothstep(1.15, 1.6, gloom));                  // past the green there is no colour left in anything
	return c + flash * vec3(0.70, 0.80, 1.0) * (0.20 + 1.1 * h * h);
}
// Daylight on something out in the open.
vec3 daylight(vec3 n, float ao) {
	vec3 over = three(vec3(0.44, 0.52, 0.64), vec3(0.26, 0.33, 0.18), vec3(0.030, 0.040, 0.038)) + flash * vec3(0.35, 0.42, 0.55); float s = max(dot(n, sunward), 0.0);
	return over * ao * (0.62 + 0.38 * n.y) + three(vec3(1.10, 1.00, 0.80), vec3(0.05, 0.06, 0.03), vec3(0.0)) * s * mix(0.4, 1.0, ao) + flash * vec3(0.55, 0.65, 0.85) * max(dot(n, normalize(vec3(0.5, 0.6, -0.6))), 0.0);
}
