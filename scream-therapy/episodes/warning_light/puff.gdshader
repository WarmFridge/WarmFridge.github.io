shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The dust it throws up, three hundred metres below.
#include "air.gdshaderinc"
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap; uniform float age = 0.0;
void vertex() { VERTEX *= 1.0 + 3.2 * (1.0 - exp(-age * 1.1)); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { vec2 q = UV * 2.0 - 1.0; float n = texture(cloud, UV * 0.35 + age * 0.012).r; ALBEDO = vec3(0.50, 0.46, 0.40) * (skylight() + 0.5 * sunlight()) * (0.6 + 0.7 * n); ALPHA = smoothstep(1.0, 0.15, length(q) + (0.5 - n) * 0.9) * smoothstep(0.0, 0.08, age) * exp(-age * 0.16) * 0.85; }
