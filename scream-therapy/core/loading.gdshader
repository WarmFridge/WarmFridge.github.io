shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Drawn after your eyelids, so it is the one thing that shows while they are black.
uniform sampler2D word : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float up = 0.0;
void fragment() { vec4 c = texture(word, UV); ALBEDO = c.rgb; ALPHA = c.a * up; }
