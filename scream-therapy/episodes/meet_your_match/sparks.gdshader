shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// What a damp match gives you.
uniform float age = 1.0;
uniform float seed = 0.0;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); MODELVIEW_MATRIX = VIEW_MATRIX * m; }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0); float c = exp(-dot(p, p) * 60.0) * 2.2 * (1.0 - smoothstep(0.0, 0.45, age));
	for (int i = 0; i < 12; i++) {
		vec2 r = vec2(h(vec2(float(i), seed)), h(vec2(seed, float(i) + 7.0))); float a = r.x * 6.283, f = 0.35 + 0.6 * r.y; vec2 at = vec2(cos(a), sin(a) * 0.8 + 0.25) * f * sqrt(age) - vec2(0.0, 0.55 * age * age);
		vec2 d = p - at, w = normalize(vec2(cos(a), sin(a) - age * 2.0)); float l = abs(dot(d, vec2(-w.y, w.x))), k = dot(d, w); c += smoothstep(0.020, 0.0, l) * smoothstep(0.09, 0.0, abs(k)) * (1.0 - smoothstep(0.35 + 0.5 * r.y, 1.0, age)) * 1.6;
	}
	ALBEDO = mix(vec3(1.0, 0.45, 0.12), vec3(1.0, 0.86, 0.62), clamp(c - 0.8, 0.0, 1.0)) * c; ALPHA = 1.0;
}
