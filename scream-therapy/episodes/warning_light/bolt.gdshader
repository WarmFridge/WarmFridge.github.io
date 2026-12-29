shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float power = 0.0;
void fragment() { float e = 1.0 - abs(UV.x * 2.0 - 1.0); ALBEDO = (vec3(0.55, 0.62, 1.0) * pow(abs(e), 2.0) * 0.55 + vec3(1.6, 1.6, 1.8) * smoothstep(0.72, 0.92, e)) * power * (1.0 - 0.6 * UV.y * UV2.x); ALPHA = 1.0; }
