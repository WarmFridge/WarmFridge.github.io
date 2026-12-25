shader_type spatial;
render_mode cull_back, depth_draw_opaque;
// And then the wall round it. Each of them opens at its own moment, the nearest to the window first.
#include "res://menu/cells.gdshaderinc"
uniform float age = -1.0;
uniform sampler2D paper : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 eye = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(EYE_OFFSET, 1.0)).xyz, v = normalize(at - eye); vec2 p = at.xy + 0.004 * vec2(ruff(at.xy * 33.0) - 0.5, ruff(at.xy * 29.0 + 7.0) - 0.5);
	if (abs(at.x) < 0.41 && at.y > 0.80 && at.y < 1.97) discard;      // not in the window itself
	const float PITCH = 0.047; vec2 id; float far, next; nearest(p, PITCH, id, far, next); vec2 m = seat(id, PITCH), s = jit(id + 90.0), off = max(abs(m - vec2(0.0, 1.38)) - vec2(0.42, 0.60), 0.0); float when = 0.35 + length(off) * 4.2 + 0.9 * s.x, grown = smoothstep(when, when + 0.55, age) * step(0.20, s.y); float r = PITCH * mouth(id), edge = far + r * (1.0 - grown);
	if (grown < 0.02 || edge > 0.0035) discard;
	float torn = edge + 0.0035 * ruff(at.xy * 420.0); if (torn > 0.0032) discard;
	if (edge > 0.0) { ALBEDO = mix(vec3(0.33, 0.28, 0.21), vec3(0.10, 0.06, 0.04), smoothstep(0.0030, 0.0, edge)); ROUGHNESS = 0.95; }
	else { vec3 who; float up = s.x > 0.5 && age < when + 1.0 + s.x ? clamp((age - when) * 1.2, 0.0, 1.0) : -1.0; float deep = into(p - m, v, r * grown, 0.045, up, TIME, s, who); float down = exp(-deep / 0.010); ALBEDO = mix(vec3(0.21, 0.125, 0.070), mix(vec3(0.62, 0.52, 0.36), vec3(0.12, 0.05, 0.03), smoothstep(0.34, 0.12, who.y)), who.x) * (0.02 + 0.95 * down); ROUGHNESS = mix(0.95, 0.35, who.x); }
	SPECULAR = 0.3;
}
