shader_type spatial;
#define LENS
// The long one: from the hole to wherever the end of it is. The mesh is a tube along y, 0 to 1.
#ifdef LENS
#include "res://core/lens.gdshaderinc"
#endif
uniform vec3 a = vec3(0.0);                               // out of the hole, in the world
uniform vec3 b = vec3(0.0, 0.01, 0.0);                    // the other end
uniform vec3 way = vec3(0.0, 1.0, 0.0);                   // how it leaves the hole
uniform float slack = 0.0;
uniform float thick = 0.00055;
uniform float truth = 0.0;
varying vec2 at;
vec3 along(float t) { vec3 m = a + way * (0.35 * distance(a, b) + slack) + vec3(sin(TIME * 2.3), 0.0, cos(TIME * 1.9)) * slack * 0.6; vec3 p = mix(mix(a, m, t), mix(m, b, t), t); return p + vec3(sin(t * 9.0 + TIME * 3.0), 0.0, cos(t * 7.0 + TIME * 2.6)) * slack * 0.18 * t; }
void vertex() {
	float t = VERTEX.y; at = vec2(UV.x, t); vec3 p = along(t), d = normalize(along(t + 0.02) - along(t - 0.02) + vec3(1e-6)), x = normalize(cross(d, abs(d.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))), z = cross(x, d); float r = thick * (1.0 - 0.45 * t + 0.10 * sin(t * 60.0)) * (1.0 + 0.8 * truth * smoothstep(0.75, 1.0, t));
	vec3 n = x * NORMAL.x + z * NORMAL.z, w = p + n * r;
#ifdef LENS
	really = (VIEW_MATRIX * vec4(w, 1.0)).xyz; vec4 g = bigger(w); below = g.w; w = g.xyz;
#endif
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * n);
}
void fragment() {
#ifdef LENS
	float off; vec3 through = crossing(VERTEX, below, EYE_OFFSET, VIEW_MATRIX, off); if (off > 1.0) discard; DEPTH = in_glass(through, PROJECTION_MATRIX, FRAGCOORD.z); LIGHT_VERTEX = really;
#endif
	float f = 0.5 + 0.5 * sin(at.x * 37.7 + at.y * 5.0); vec3 c = mix(vec3(0.62, 0.58, 0.50), vec3(0.84, 0.82, 0.76), f); c = mix(c, vec3(0.34, 0.03, 0.025), smoothstep(0.16, 0.0, at.y) * 0.8 + truth * 0.55 * smoothstep(0.55, 0.2, abs(at.y - 0.35)));
	ALBEDO = c; ROUGHNESS = 0.22; SPECULAR = 0.6;
}
