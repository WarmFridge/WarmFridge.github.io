shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "night.gdshaderinc"
varying vec3 w; varying vec2 k; varying float up;
void vertex() { up = UV.y; k = INSTANCE_CUSTOM.xy; vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; p.x += up * up * 0.018 * sin(now * 1.3 + p.x * 2.0 + k.x * 6.0); w = p; VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz; }
void fragment() { vec3 c = mix(vec3(0.10, 0.13, 0.05), mix(vec3(0.30, 0.33, 0.14), vec3(0.46, 0.38, 0.20), k.y), up); ALBEDO = in_mist(c * lit_here(w, vec3(0.0, 0.5, 0.5)) * (0.5 + 1.3 * up) * 2.0, w); }
