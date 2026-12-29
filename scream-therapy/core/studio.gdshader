shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// Two pictures of one fridge, one above the other: standing open, and shut. Only light is added to the black, so the picture has no edge.
uniform sampler2D both : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float up = 0.0;                 // how much of the shut one there is
uniform float open = 0.0;
uniform float bulb = 1.0;
void fragment() {
	vec2 e = smoothstep(vec2(0.0), vec2(0.13, 0.10), min(UV, 1.0 - UV));
	vec3 a = texture(both, vec2(UV.x, mix(0.002, 0.498, UV.y))).rgb, b = texture(both, vec2(UV.x, mix(0.502, 0.998, UV.y))).rgb;
	float dark = 0.0016;
	ALBEDO = max(mix(b * up, a * mix(0.55, 1.0, bulb), open) - dark, 0.0) * e.x * e.y;
}
