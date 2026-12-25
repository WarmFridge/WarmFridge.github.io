shader_type spatial;
render_mode cull_disabled;
// Locks and single hairs. UV.x tells one from the next, UV.y runs from root to tip.
uniform vec3 dark : source_color = vec3(0.16, 0.14, 0.13);
uniform vec3 pale : source_color = vec3(0.66, 0.62, 0.57);
uniform vec3 rim : source_color = vec3(0.30, 0.36, 0.46);
float h(float a) { return fract(sin(a * 91.345) * 47453.5453); }
void fragment() {
	float u = UV.x * 64.0, id = floor(u), x = fract(u); float s = h(floor(x * 9.0) + id * 13.0) * 0.6 + h(floor(x * 23.0) + id * 7.0) * 0.4; float edge = smoothstep(0.0, 0.18, x - 0.08) * smoothstep(0.0, 0.18, 0.92 - x);
	vec3 c = mix(dark, pale, clamp(s * 0.75 + 0.35 * h(id) + 0.25 * UV.y - 0.12, 0.0, 1.0)); ALBEDO = c * mix(0.35, 1.0, smoothstep(0.0, 0.35, UV.y)) * mix(0.65, 1.0, edge); ROUGHNESS = 0.42; SPECULAR = 0.35; if (!FRONT_FACING) NORMAL = -NORMAL;
	EMISSION = rim * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.22 * c;
}
