shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The car, the little house, the winch, the village, the trees. Each has its own set of baked textures from tools/build_mast_props.py: colour, relief,
// and a third with the shade in the joints (red), how rough it is (green) and how much of the low sun gets there past everything in its way (blue).
#include "air.gdshaderinc"
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap;
uniform sampler2D tex_r : hint_default_white, filter_linear_mipmap;
uniform vec3 burn = vec3(0.0);           // lamplight that falls on it indoors
varying vec3 wp; varying vec3 n; varying vec3 t; varying vec3 b;
void vertex() { mat3 m = mat3(MODEL_MATRIX); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(m * NORMAL); t = normalize(m * TANGENT); b = normalize(m * BINORMAL); }
void fragment() {
	vec3 d = wp - CAMERA_POSITION_WORLD; float r = length(d); d /= r; vec4 a = texture(tex_a, UV); vec3 q = texture(tex_r, UV).rgb; vec2 e = texture(tex_n, UV).rg * 2.0 - 1.0;
	vec3 k = normalize(t * e.x + b * e.y + n * sqrt(max(1.0 - dot(e, e), 0.05))); vec3 sun = normalize(vec3(SUN_XZ.x, 0.30, SUN_XZ.y)); vec3 c = a.rgb * COLOR.rgb; float wet = storm * 0.8;
	float rough = mix(q.g, 0.30 + 0.35 * q.g, wet); vec3 s = sunlight() * q.b; c *= 1.0 - 0.28 * wet * q.g;
	vec3 o = c * (skylight() * (0.60 + 0.40 * k.y) * q.r + vec3(0.055, 0.060, 0.030) * (1.0 - k.y) * q.r * (1.0 - 0.8 * dusk) + s * max(dot(k, sun), 0.0));
	// what is mirrored in it: the sky, the fields, the sun
	vec3 m = reflect(d, k); float f0 = mix(0.035, 0.42, smoothstep(0.30, 0.10, q.g)); float f = (f0 + (1.0 - f0) * 0.75 * pow(1.0 - max(dot(-d, k), 0.0), 5.0)) * (1.0 - rough) * (1.0 - rough);
	vec3 world = mix(vec3(0.10, 0.11, 0.05) * (skylight() + sunlight() * 0.4), mix(horizon(m), skylight() * 0.75, clamp(m.y * 1.6, 0.0, 1.0)), smoothstep(-0.05, 0.05, m.y));
	o = o * (1.0 - f) + world * f * q.r + s * f * 3.0 * pow(max(dot(m, sun), 0.0), mix(14.0, 260.0, 1.0 - rough));
	ALBEDO = through_air(o + a.rgb * burn * q.r, r, d);
}
