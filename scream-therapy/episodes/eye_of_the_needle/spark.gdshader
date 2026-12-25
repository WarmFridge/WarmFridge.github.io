shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// One small light in the dark.
uniform float on = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.93, 0.78);
void vertex() { mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); MODELVIEW_MATRIX = VIEW_MATRIX * m; }
void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = tint * on * (smoothstep(0.24, 0.12, r) + 0.22 * pow(max(1.0 - r, 0.0), 3.0)); }
