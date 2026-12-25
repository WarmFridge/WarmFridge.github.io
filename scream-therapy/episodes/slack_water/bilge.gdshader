shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// What has come over the side and stays in the boat. It finds its own level, and runs from end to end when the boat tips. UV.x: stern to bow, UV.y: -1 to 1 across.
#include "water.gdshaderinc"
#include "hull.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float now = 0.0;
uniform float level = -0.3;
uniform vec2 tip = vec2(0.0);            // how it lies, across and along
uniform float chop = 0.0;
uniform vec2 ran = vec2(0.0);            // how far it has run
uniform float day = 1.0;
varying vec3 at;
varying float deep;
varying vec3 wp;
float rise(vec2 p) { return level + tip.x * p.x + tip.y * (p.y - 0.1) + chop * (0.018 * sin(p.y * 6.1 - now * 7.3 + p.x * 3.0) + 0.013 * sin(p.x * 9.0 + now * 8.9 + p.y * 2.0) + 0.008 * sin(p.y * 13.0 + now * 12.0 - p.x * 7.0)); }
void vertex() {
	float u = UV.x, z = 1.75 - 3.7 * u, x = UV.y * 0.3; for (int i = 0; i < 3; i++) x = UV.y * hull_in(u, rise(vec2(x, z))) * 0.985;
	at = vec3(x, rise(vec2(x, z)), z); deep = at.y - hull_floor(u, x); VERTEX = at; wp = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
}
void fragment() {
	if (deep < -0.004) discard;
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 d = normalize(wp - eye); vec2 g = at.xz - ran;
	vec4 a = texture(sea, g * 0.85 + now * vec2(0.05, 0.03)), b = texture(sea, g.yx * 2.6 - now * vec2(0.09, 0.06)), e = texture(sea, g * 6.5 + now * vec2(0.05, -0.08)); vec2 s = (a.rg - 0.5) * (0.35 + 0.6 * chop) + (b.rg - 0.5) * 0.45 + (e.rg - 0.5) * 0.25 + vec2(tip.x, tip.y) * 0.5;
	vec3 n = normalize(mat3(MODEL_MATRIX) * vec3(-s.x, 1.0, -s.y)); if (dot(n, d) > 0.0) n = -n; vec3 r = reflect(d, n); r.y = abs(r.y); float f = 0.03 + 0.97 * pow(1.0 - max(dot(-d, n), 0.0), 5.0);
	float web = smoothstep(0.050, 0.0, abs(a.a - 0.5 + (b.b - 0.5) * 0.40)) + 0.7 * smoothstep(0.045, 0.0, abs(b.a - 0.5 + (e.b - 0.5) * 0.35)); float patchy = smoothstep(0.42, 0.72, a.b + 0.30 * chop - 0.10); float froth = clamp(web * (0.22 + 0.55 * patchy) * (0.5 + 0.7 * e.b) + 0.75 * smoothstep(0.022, 0.002, deep) * (0.3 + 0.6 * e.b), 0.0, 1.0);
	vec3 c = mix(vec3(0.060, 0.175, 0.160), vec3(0.022, 0.100, 0.108), smoothstep(0.0, 0.22, deep)); c = mix(c, sky_color(r, 0.0) * 0.8, f); c = mix(c, vec3(0.62, 0.74, 0.75) * (0.75 + 0.5 * (e.g - 0.4)), froth * 0.85);
	ALBEDO = c * day; ALPHA = clamp(max(1.0 - exp(-max(deep, 0.0) * 11.0), max(f, froth * 0.9)), 0.0, 0.96) * smoothstep(-0.004, 0.006, deep);
}
