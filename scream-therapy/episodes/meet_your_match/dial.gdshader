shader_type spatial;
// The face of the alarm clock. The hands and the dots have soaked up the lamp all evening.
uniform float hour = 11.6;
uniform float green = 1.0;
float hand(vec2 p, float a, float l, float w) { vec2 d = vec2(sin(a), cos(a)); float t = dot(p, d); return smoothstep(w, w * 0.6, abs(p.x * d.y - p.y * d.x)) * step(-0.02, t) * smoothstep(l, l - 0.03, t); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0); float r = length(p), a = atan(p.x, p.y); vec3 c = vec3(0.60, 0.57, 0.46) * (0.9 + 0.1 * r);
	float q = a / 6.28318 * 12.0, k = abs(fract(q + 0.5) - 0.5); float five = smoothstep(0.075, 0.055, length(vec2(k / 12.0 * 6.283 * 0.80, r - 0.80))), tick = smoothstep(0.012, 0.006, abs(fract(q * 5.0 + 0.5) - 0.5) / 60.0 * 6.283 * r) * step(0.90, r) * step(r, 0.97);
	float m = max(hand(p, hour / 12.0 * 6.28318, 0.48, 0.055), hand(p, fract(hour) * 6.28318, 0.74, 0.040)), rim = max(hand(p, hour / 12.0 * 6.28318, 0.52, 0.080), hand(p, fract(hour) * 6.28318, 0.78, 0.062));
	c = mix(c, vec3(0.05), max(tick, rim)); c = mix(c, vec3(0.55, 0.62, 0.42), max(five, m)); ALBEDO = r < 1.0 ? c : vec3(0.02); ROUGHNESS = 0.35; EMISSION = vec3(0.10, 0.62, 0.22) * max(five * 0.8, m) * green;
}
