shader_type spatial;
render_mode unshaded, blend_mul, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Only the shadow of a snake on the other side of the cloth: pressed flat, dark where it touches and soft at the edges.
uniform float dark = 0.75;
#include "snake.gdshaderinc"
void vertex() { int me = int(INSTANCE_CUSTOM.x + 0.5); skin_of = state(me, 0).w; stretched = state(me, 9).x; vec3 v = VERTEX, n = NORMAL, t = TANGENT; bend(me, v, n, t, COLOR, 0.06); VERTEX = v; NORMAL = n; }
void fragment() { float e = smoothstep(0.02, 0.45, abs(dot(NORMAL, VIEW))); ALBEDO = vec3(1.0 - dark * e); }
