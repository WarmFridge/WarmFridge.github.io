shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The torch beam showing in murky water.
uniform float power = 0.0;
varying float along;
void vertex() { along = UV.y; }
void fragment() { float e = abs(dot(normalize(NORMAL), VIEW)); ALBEDO = vec3(0.55, 0.80, 0.78) * power * 0.055 * pow(e, 1.6) * pow(1.0 - along, 2.2) * smoothstep(0.0, 0.02, along); ALPHA = 1.0; }
