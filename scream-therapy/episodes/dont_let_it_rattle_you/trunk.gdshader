shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "night.gdshaderinc"
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 w; varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() { vec3 m = normalize(n); vec3 c = texture(bark, UV * vec2(1.0, 0.6)).rgb * mix(0.35, 1.0, smoothstep(-0.2, 0.25, w.y)); vec3 v = normalize(CAMERA_POSITION_WORLD - w); float rim = pow(1.0 - max(dot(m, v), 0.0), 3.0) * smoothstep(-0.2, 0.7, m.x); ALBEDO = in_mist(c * lit_here(w, m) * 1.7 + vec3(0.030, 0.042, 0.060) * rim * moon, w); }
