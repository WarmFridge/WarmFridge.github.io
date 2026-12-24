shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Soft halo around a lamp, always facing you.
uniform vec4 tint : source_color = vec4(1.0, 0.92, 0.78, 1.0);
uniform float power = 1.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float g = pow(max(1.0 - d, 0.0), 2.6) + 0.55 * exp(-d * d * 26.0);
	ALBEDO = tint.rgb * g * power; ALPHA = 1.0;
}
