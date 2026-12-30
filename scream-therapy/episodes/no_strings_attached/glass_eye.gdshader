shader_type spatial;
// Both eyes of a doll. The normal says where on its ball a point is. Weighted glass: when she is laid down the lids come over them by themselves.
uniform vec3 iris : source_color = vec3(0.13, 0.24, 0.38);
uniform vec3 skin : source_color = vec3(0.80, 0.56, 0.47);
uniform vec2 gaze = vec2(0.0);                    // to her left, and up
uniform float lid = 0.0;                          // 1: shut
uniform float wide = 0.56;                        // how large the coloured part is
uniform float tone = 1.0;
varying vec3 q;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { q = NORMAL; }
void fragment() {
	vec3 n = normalize(q); float cy = cos(gaze.x), sy = sin(gaze.x), cp = cos(gaze.y), sp = sin(gaze.y); vec3 g = vec3(sy * cp, sp, cy * cp), x = vec3(cy, 0.0, -sy), y = cross(g, x);
	vec3 v = normalize((vec4(VIEW, 0.0) * VIEW_MATRIX * MODEL_MATRIX).xyz); vec3 d = normalize(n - v * 0.22); vec2 e = vec2(dot(d, x), dot(d, y)); float r = length(e) + step(dot(d, g), 0.0) * 2.0; float a = atan(e.y, e.x);
	float ray = 0.55 + 0.45 * sin(a * 23.0 + 3.0 * sin(a * 7.0)) * smoothstep(0.10, 0.45, r); vec3 c = vec3(0.70, 0.665, 0.60) * (1.0 - 0.50 * smoothstep(0.50, 1.0, r));
	vec3 i = iris * (0.25 + 0.95 * ray * smoothstep(0.20, 0.55, r / wide)) * mix(1.0, 0.18, smoothstep(0.82, 0.98, r / wide)); c = mix(i, c, smoothstep(wide, wide + 0.03, r)); c *= mix(0.012, 1.0, smoothstep(wide * 0.44, wide * 0.50, r));
	float up = atan(n.y, n.z), edge = mix(0.50, -0.66, lid) - 0.10 * n.x * n.x; float on = smoothstep(edge - 0.03, edge + 0.01, up); float lash = smoothstep(edge - 0.16, edge - 0.02, up) * step(0.42, abs(fract(n.x * 9.0) - 0.5) + 0.34 * smoothstep(edge - 0.16, edge, up)) * (1.0 - on);
	c *= 1.0 - 0.75 * smoothstep(edge - 0.42, edge, up); c = mix(c, vec3(0.02, 0.013, 0.010), max(lash * 0.9, smoothstep(edge + 0.07, edge, up) * on)); c = mix(c, skin * (0.80 + 0.2 * n.y), on * smoothstep(edge + 0.03, edge + 0.08, up));
	ALBEDO = c * tone; ROUGHNESS = 0.05; SPECULAR = 0.85; vec3 N = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz); NORMAL = N;
}
