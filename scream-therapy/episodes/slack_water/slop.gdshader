shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// What the whale has eaten, up to your waist.
#include "water.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;
uniform float slosh = 0.0;
uniform vec3 torch_pos;
uniform vec3 torch_dir = vec3(0, 0, -1);
uniform float torch = 0.0;
uniform vec4 lamp = vec4(0.0);
varying vec3 wp;
void vertex() { VERTEX.y += (0.012 + 0.10 * slosh) * sin(VERTEX.x * 2.1 + now * 2.3) * cos(VERTEX.z * 1.7 - now * 1.9); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 d = normalize(wp - eye); vec2 g = wp.xz; vec2 s = (texture(sea, g * 0.55 + now * 0.05).rg - 0.5) * (0.55 + slosh) + (texture(sea, g.yx * 1.7 - now * 0.07).rg - 0.5) * 0.35; vec3 n = normalize(vec3(s.x, 1.0, s.y));
	float scum = smoothstep(0.50, 0.66, texture(sea, g * 0.35 + s * 0.05).a); vec3 a = mix(vec3(0.115, 0.055, 0.028), vec3(0.42, 0.33, 0.20), scum * 0.6);
	vec3 c = a * torch_on(wp, n, eye, torch_pos, torch_dir, torch, 0.0) + a * vec3(1.0, 0.5, 0.4) * torch * 0.035 / (1.0 + 0.5 * dot(wp - torch_pos, wp - torch_pos)); vec3 l = normalize(torch_pos - wp); c += vec3(1.0, 0.92, 0.82) * pow(max(dot(n, normalize(l - d)), 0.0), 140.0) * torch * 0.5 * (smoothstep(0.80, 0.97, dot(-l, torch_dir)) + 0.10);
	if (lamp.w > 0.0) { vec3 k = lamp.xyz - wp; float r = length(k); k /= r; c += (a * (0.2 + 0.8 * max(dot(n, k), 0.0)) + 1.1 * pow(max(dot(n, normalize(k - d)), 0.0), 90.0)) * vec3(1.0, 0.50, 0.14) * lamp.w / (0.06 + r * r); }
	ALBEDO = c; ALPHA = 0.90;
}
