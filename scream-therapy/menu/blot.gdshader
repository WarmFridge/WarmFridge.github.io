shader_type spatial;
render_mode depth_draw_never, specular_schlick_ggx;
// A drop that has run down and spreads on the boards.
uniform float grown = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float a = atan(p.y, p.x); float r = length(p * vec2(1.0, 0.80)) / max(grown * (0.62 + 0.09 * sin(a * 3.0 + 1.0) + 0.06 * sin(a * 5.0)), 0.001);
	ALBEDO = mix(vec3(0.115, 0.004, 0.004), vec3(0.045, 0.002, 0.002), smoothstep(0.55, 1.0, r)); ROUGHNESS = 0.10; SPECULAR = 0.6; ALPHA = smoothstep(1.02, 0.96, r) * 0.96;
}
