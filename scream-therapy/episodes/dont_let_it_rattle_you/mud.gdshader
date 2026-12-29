shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "night.gdshaderinc"
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 w; varying vec3 n;
void vertex() { w = VERTEX; n = NORMAL; }
void fragment() { vec3 c = texture(soil, w.xz / 0.9).rgb * 0.8; float wet = smoothstep(-0.10, -0.24, w.y); c *= mix(1.0, 0.45, wet); vec3 g = mix(vec3(0.10, 0.12, 0.05), vec3(0.20, 0.17, 0.09), texture(soil, w.xz / 0.31).g * 2.0); c = mix(c, c * 0.5 + g * 0.5, 0.6 * (1.0 - wet)); ALBEDO = in_mist(c * lit_here(w, normalize(n)) * 2.0, w); }
