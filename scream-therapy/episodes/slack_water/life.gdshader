shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Whatever grows down here: small, many, all in one piece. COLOR: how far the water moves it, when, how dark it is where it sits, how pale it is. The light is worked out per corner, as in deep.gdshader.
#include "water.gdshaderinc"
uniform sampler2D tex_a : source_color, filter_linear_mipmap;
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform float now = 0.0;
uniform float limp = 0.35;               // how much light comes through it
varying vec3 wp;
varying vec3 nw;
varying vec4 k;
varying vec4 far;
void vertex() {
	k = COLOR; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = now + k.g * 9.0; float w = k.r * 0.8;
	wp += vec3(sin(t * 0.62 + wp.x * 0.13) + 0.35 * sin(t * 1.9 + wp.y * 1.7), -0.45 * k.r * (1.0 + sin(t * 0.62 + wp.x * 0.13)), 0.8 * cos(t * 0.47 + wp.z * 0.16) + 0.35 * cos(t * 1.7 + wp.y * 1.3)) * w * 0.6;
	VERTEX = wp; nw = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = wp - (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float dist = length(v); far = vec4(water(v / dist, -(wp.y - v.y)), clear_to(dist)); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
}
void fragment() {
	vec3 n = normalize(nw); if (!FRONT_FACING) n = -n; float depth = -wp.y; float l = dot(n, SUN_IN), ca = 1.0;
	if (depth < 45.0) { vec2 p = wp.xz - SUN_IN.xz / SUN_IN.y * wp.y; ca = 1.0 + 2.2 * (pow(1.0 - clamp(abs(texture(sea, p * 0.09 + now * 0.018).b - texture(sea, p.yx * 0.07 - now * 0.014).b) * 3.2, 0.0, 1.0), 6.0) - 0.2) * exp(-depth * 0.06); }
	vec3 a = texture(tex_a, UV).rgb * tint * (0.45 + 1.1 * k.a) * k.b; vec3 c = a * daylight(depth) * ((max(l, 0.0) * 1.15 + max(-l, 0.0) * limp) * ca + 0.46 * (n.y * 0.5 + 0.5) + 0.16);
	ALBEDO = mix(far.rgb, c, far.a);
}
