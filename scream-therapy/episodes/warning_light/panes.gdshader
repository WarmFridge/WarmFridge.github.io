shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// Window glass outdoors: a little grey, and the evening sky in it. "warm" is what burns behind it.
#include "air.gdshaderinc"
uniform sampler2D tex_a : source_color, hint_default_white, filter_linear_mipmap;
uniform float thick = 0.34;
varying vec3 wp; varying vec3 n;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 d = wp - CAMERA_POSITION_WORLD; float r = length(d); d /= r; vec3 k = normalize(n); vec3 m = reflect(d, k); vec3 sun = normalize(vec3(SUN_XZ.x, 0.30, SUN_XZ.y)); float f = 0.09 + 0.80 * pow(1.0 - abs(dot(d, k)), 4.0);
	vec3 world = mix(vec3(0.07, 0.08, 0.04) * (skylight() + sunlight() * 0.4), mix(horizon(m), skylight() * 0.8, clamp(m.y * 1.6, 0.0, 1.0)), smoothstep(-0.06, 0.06, m.y));
	vec3 dirt = texture(tex_a, UV).rgb * (skylight() * 0.7 + sunlight() * max(dot(k, sun), 0.0)); float a = thick + (1.0 - thick) * f;
	ALBEDO = through_air((dirt * thick * (1.0 - f) + world * f) / a + sunlight() * pow(max(dot(m, sun), 0.0), 700.0) * 3.0, r, d); ALPHA = a;
}
