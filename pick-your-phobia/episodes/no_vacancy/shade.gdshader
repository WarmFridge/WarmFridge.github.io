shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled;
// Dirt and shade gathering in a corner. Dark at v = 1.
uniform float deep = 0.65;
uniform float curve = 1.8;
void fragment() { float k = pow(clamp(UV.y, 0.0, 1.0), curve) * deep; ALBEDO = mix(vec3(1.0), vec3(0.10, 0.075, 0.05), k); }
