shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "night.gdshaderinc"
// The far side: a wall of trees, and a little sky between them.
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(float x) { return fract(sin(x * 127.1) * 43758.5); }
float nz(float x) { float i = floor(x); return mix(h(i), h(i + 1.0), smoothstep(0.0, 1.0, fract(x))); }
void fragment() { float top = 5.5 + 5.0 * nz(w.x * 0.23) + 2.6 * nz(w.x * 0.9) + 1.2 * nz(w.x * 3.1); float a = smoothstep(top + 0.5, top - 0.5, w.y); vec3 sky = mix(vec3(0.066, 0.092, 0.128), vec3(0.020, 0.032, 0.055), smoothstep(3.0, 26.0, w.y)) * moon; vec3 c = mix(sky, MIST * moon * 0.78, a); ALBEDO = in_mist(c, vec3(w.xy, -9.0)); }
