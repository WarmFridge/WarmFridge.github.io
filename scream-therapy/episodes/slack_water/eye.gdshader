shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// An eye the size of a dinner plate. Looks along the model's +z.
#include "water.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform float pupil = 0.62;
uniform bool along = false;             // which way the slit runs
uniform float lid = 0.0;                 // 1 shut
uniform vec3 skin = vec3(0.10, 0.10, 0.105);
uniform vec3 iris = vec3(0.26, 0.095, 0.030);
uniform float pale = 1.0;
uniform vec3 torch_pos;
uniform vec3 torch_dir = vec3(0, 0, -1);
uniform float torch = 0.0;
varying vec3 q;
varying vec3 wp;
varying vec3 nw;
void vertex() { q = normalize(VERTEX); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nw = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 d = normalize(wp - eye); vec3 n = normalize(nw); vec3 o = normalize(q);
	float r = acos(clamp(o.z, -1.0, 1.0)); float a = atan(o.y, o.x); float st = texture(sea, vec2(a * 0.95, r * 0.35)).b * 0.6 + texture(sea, vec2(a * 2.55, r * 0.9)).b * 0.4;
	float ir = 0.86; vec3 c = mix(vec3(0.17, 0.12, 0.10), vec3(0.09, 0.025, 0.02), smoothstep(0.50, 0.70, texture(sea, o.xy * 0.9).a)) * pale; vec3 k = iris * (0.35 + 1.5 * st) * (0.45 + 0.75 * smoothstep(pupil, ir, r)); k = mix(k, vec3(0.55, 0.36, 0.12) * pale, smoothstep(0.07, 0.0, abs(r - pupil - 0.05)) * 0.35);
	c = mix(k, c, smoothstep(ir - 0.03, ir + 0.03, r)); c *= 1.0 - 0.75 * smoothstep(0.10, 0.0, abs(r - ir)); c = mix(vec3(0.0012), c, smoothstep(pupil - 0.02, pupil + 0.02, r));
	vec2 e = along ? o.yx : o.xy; float edge = abs(e.y) * 1.2 + 0.10 * abs(e.x) - (1.0 - lid) * 1.15; float shut = smoothstep(0.03, -0.03, edge);
	// the lid: a dark wet slit, a thick rim along it, and folds that lie one behind the other
	float rag = edge + 0.05 * (texture(sea, e * vec2(0.7, 0.35)).a - 0.5); vec3 g = (vec3(rag) - vec3(0.25, 0.42, 0.66)) / vec3(0.020, 0.028, 0.040); vec3 fold = exp(-g * g); vec3 g2 = (vec3(rag) - vec3(0.29, 0.47, 0.73)) / vec3(0.030, 0.040, 0.050); vec3 roll = exp(-g2 * g2); float rim = (rag - 0.085) / 0.045;
	vec3 hide = skin * (0.55 + 0.9 * texture(sea, e * vec2(0.4, 1.8)).b) * mix(0.10, 1.0, smoothstep(0.0, 0.045, edge)) * (1.0 + 0.55 * exp(-rim * rim)) * (1.0 - dot(fold, vec3(0.70, 0.58, 0.42))) * (1.0 + dot(roll, vec3(0.45, 0.35, 0.25)));
	c = mix(hide, c, shut * step(lid, 0.985));
	vec3 lit = c * daylight(-wp.y) * 0.4 + c * torch_on(wp, n, eye, torch_pos, torch_dir, torch, 0.0);
	vec3 l = normalize(torch_pos - wp); float sp = pow(max(dot(n, normalize(l - d)), 0.0), 500.0) * 2.4 + pow(max(dot(n, normalize(l - d)), 0.0), 40.0) * 0.05; lit += vec3(1.0, 0.96, 0.88) * sp * torch * shut * step(lid, 0.985) * smoothstep(0.80, 0.97, dot(-l, torch_dir)) * 0.7;
	ALBEDO = mix(water(d, -eye.y), lit, clear_to(distance(wp, eye)));
}
