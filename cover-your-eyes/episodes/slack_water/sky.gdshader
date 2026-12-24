shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
#include "water.gdshaderinc"
uniform float gloom = 0.0;
varying vec3 dir;
void vertex() { dir = VERTEX; }
void fragment() { ALBEDO = sky_color(normalize(dir), 1.0 - gloom) * mix(1.0, 0.72, gloom); }
