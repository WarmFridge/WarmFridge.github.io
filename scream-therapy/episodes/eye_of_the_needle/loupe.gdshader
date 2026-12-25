shader_type spatial;
render_mode unshaded;
// One of the doctor's eyes, three times as large, at the front of the magnifier.
uniform vec3 iris : source_color = vec3(0.24, 0.32, 0.36);
uniform vec2 look = vec2(0.0);
uniform float cloud = 0.9;
uniform float lit = 1.0;
uniform float lid = 0.0;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 q = (UV * 2.0 - 1.0) * vec2(1.0, -1.0); float e = length(q); vec2 v = q * (1.0 + 0.25 * e * e) - look; float r = length(v), a = atan(v.y, v.x);
	float vein = smoothstep(0.09, 0.0, abs(n(vec2(a * 5.0, r * 7.0)) - 0.5)) * smoothstep(0.55, 1.1, r);
	vec3 c = mix(vec3(0.78, 0.72, 0.63), vec3(0.55, 0.16, 0.12), vein * 0.75 + 0.30 * smoothstep(0.8, 1.3, r));
	vec3 ir = iris * (0.5 + 0.95 * n(vec2(a * 16.0, r * 4.0))) * (1.0 - 0.6 * smoothstep(0.44, 0.60, r)); c = mix(ir, c, smoothstep(0.575, 0.62, r));
	c = mix(vec3(0.020), c, smoothstep(0.185, 0.225, r));
	vec3 milk = mix(vec3(0.46, 0.52, 0.53), vec3(0.70, 0.72, 0.67), n(v * 9.0)) * (0.80 + 0.35 * n(v * 26.0)); c = mix(c, milk, cloud * (0.86 * smoothstep(0.27, 0.12, r) + 0.42 * smoothstep(0.62, 0.42, r)) * (0.75 + 0.35 * n(v * 5.0 + 3.0)));
	float up = 0.62 - 1.5 * lid - 0.35 * q.x * q.x, lo = -0.60 + 0.22 * q.x * q.x + 0.35 * lid; vec3 skin = vec3(0.50, 0.33, 0.27) * (0.65 + 0.5 * n(q * vec2(9.0, 22.0)));
	c = mix(c, skin * smoothstep(-0.02, 0.10, q.y - up), smoothstep(-0.015, 0.015, q.y - up)); c = mix(c, skin * 0.9, smoothstep(0.015, -0.015, q.y - lo)); c *= 1.0 - 0.55 * smoothstep(0.30, 0.0, up - q.y) * step(q.y, up);
	c += vec3(1.0, 0.95, 0.86) * 0.75 * smoothstep(0.060, 0.030, length((q - vec2(-0.26, 0.34)) * vec2(1.0, 1.35)));
	c *= (1.0 - 0.75 * smoothstep(0.72, 1.0, e)) * lit; c += vec3(0.05, 0.10, 0.11) * smoothstep(0.80, 0.97, e) * lit;
	if (e > 1.0) discard;
	ALBEDO = c;
}
