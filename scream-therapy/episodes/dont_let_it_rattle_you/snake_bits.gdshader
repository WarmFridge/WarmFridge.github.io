shader_type spatial;
// Teeth, tongue and rattle.
uniform sampler2D strip : source_color, filter_linear;
#include "snake.gdshaderinc"
void vertex() { int me = int(INSTANCE_CUSTOM.x + 0.5); skin_of = state(me, 0).w; stretched = state(me, 9).x; vec3 v = VERTEX, n = NORMAL, t = TANGENT; bend(me, v, n, t, COLOR, 1.0); VERTEX = v; NORMAL = n; }
void fragment() { ALBEDO = texture(strip, UV).rgb; ROUGHNESS = 0.25; SPECULAR = 0.5; }
