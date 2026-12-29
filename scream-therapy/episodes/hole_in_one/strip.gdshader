shader_type spatial;
render_mode cull_disabled;
// The plaster on the back of your hand, and the gauze under it. It comes off from one end and rolls up as it goes.
#ifdef LENS
#include "res://core/lens.gdshaderinc"
#endif
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform float peel = 0.0;                                 // 0 it sticks, 1 it is off
const vec3 MID = vec3(0.0036, 0.0125, -0.0572);
const float LONG = 0.036;
void vertex() {
	vec3 d = vec3(cos(0.16), 0.0, -sin(0.16)); float u = dot(VERTEX - MID, d), from = mix(LONG + 0.001, -LONG - 0.002, peel), over = u - from;
	if (over > 0.0) { float r = 0.0100 + 0.006 * peel, a = min(over / r, 2.5), rest = over - a * r; float h = VERTEX.y - MID.y; VERTEX += d * (sin(a) * (r - h) - over + cos(a) * rest) + vec3(0.0, (1.0 - cos(a)) * (r - h) + sin(a) * rest, 0.0); NORMAL = normalize(NORMAL * cos(a) - d * sin(a) * sign(NORMAL.y + 0.001)); }
#ifdef LENS
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; really = (VIEW_MATRIX * vec4(w, 1.0)).xyz; vec4 g = bigger(w); below = g.w; VERTEX = (inverse(MODEL_MATRIX) * vec4(g.xyz, 1.0)).xyz;
#else
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; VERTEX += normalize(eye - VERTEX) * 0.005;       // the skin under it bulges when you make a fist, and does not come through
#endif
}
void fragment() {
#ifdef LENS
	float off; vec3 through = crossing(VERTEX, below, EYE_OFFSET, VIEW_MATRIX, off); if (off > 1.0) discard; DEPTH = in_glass(through, PROJECTION_MATRIX, FRAGCOORD.z); LIGHT_VERTEX = really;
#endif
	if (determinant(mat3(MODEL_MATRIX)) < 0.0) NORMAL = -NORMAL;                       // the left hand is a mirrored right one
	ALBEDO = texture(tex_a, UV).rgb; NORMAL_MAP = texture(tex_n, UV).rgb; ROUGHNESS = 0.7; SPECULAR = 0.3;
}
