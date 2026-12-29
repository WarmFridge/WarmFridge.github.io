shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The way down, and where it ends. One long tube, UV.x round it and VERTEX.y down it; the shape of it is worked out here so that it can move.
#include "water.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float now = 0.0;
uniform float ring = 50.0;               // where it is squeezing, down the tube
uniform float tight = 0.42;
uniform float heave = 0.0;               // the stomach closing on you
uniform vec3 torch_pos;
uniform vec3 torch_dir = vec3(0, 0, -1);
uniform float torch = 0.0;
uniform vec4 lamp = vec4(0.0);
varying vec3 wp;
varying vec3 nw;
varying vec3 tw;
varying float fold;
varying vec2 q;
// The same bend is in slack_water.gd, to keep you in the middle of it.
vec2 axis(float y) { return vec2(0.34 * sin(y * 0.42), 0.30 * sin(y * 0.31 + 1.0)) * smoothstep(-17.0, -13.5, y); }
float folds(float y, float a) { return 0.5 + 0.5 * sin(a * 7.0 + 1.2 * sin(y * 0.9) + 0.25 * sin(now * 0.7 + y)); }
float hills(float y, float a) { return abs(sin(a * 4.0 + 1.9 * sin(y * 1.5 + 0.6 * sin(a * 3.0)) + 0.12 * sin(now * 0.5))); }
float wide(float y, float a) {
	float f = folds(y, a); float t = 0.76 - 0.19 * f * f - 0.030 * sin(a * 17.0 + y * 2.0) - 0.035 * sin(y * 7.0 + 0.8 * sin(a * 3.0));
	t *= 1.0 - tight * exp(-pow(abs((y - ring) / 0.50), 2.0)) - 0.28 * exp(-pow(abs((y - ring - 3.4) / 0.6), 2.0)) - 0.30 * exp(-pow(abs((y - ring + 3.6) / 0.6), 2.0));
	float room = smoothstep(-14.9, -17.0, y); float h = (y + 19.0) / 2.9; float big = 2.45 * sqrt(max(1.0 - h * h, 0.0)); big *= 1.0 - 0.20 * pow(1.0 - hills(y, a), 1.6) - heave * (0.16 + 0.10 * sin(a * 3.0 + now * 1.7));
	return mix(t, max(big, 0.0), room);
}
vec3 wall(float y, float a) { vec2 c = axis(y); float r = wide(y, a); return vec3(c.x + cos(a) * r, y, c.y + sin(a) * r); }
void vertex() {
	float a = UV.x * 6.2831853, y = VERTEX.y; vec3 o = wall(y, a), da = wall(y, a + 0.02) - o, dy = wall(y + 0.02, a) - o; float room = smoothstep(-14.9, -17.0, y);
	vec3 n = cross(da, dy); n = length(n) > 1e-9 ? normalize(n) : vec3(0, 1, 0); if (dot(n, vec3(cos(a), 0.0, sin(a))) > 0.0 && y > -20.5) n = -n; if (y <= -20.5 && n.y < 0.0) n = -n;
	VERTEX = o; wp = (MODEL_MATRIX * vec4(o, 1.0)).xyz; nw = mat3(MODEL_MATRIX) * n; tw = mat3(MODEL_MATRIX) * normalize(da + vec3(1e-6, 0, 0)); fold = mix(1.0 - 0.0 * folds(y, a), 0.35 + 0.65 * smoothstep(0.0, 0.5, hills(y, a)), room) * mix(0.45 + 0.55 * folds(y, a), 1.0, room); q = vec2(UV.x * mix(4.0, 4.0, room), y * 0.70);
}
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 v = wp - eye; float dist = length(v); vec3 d = v / dist; vec3 n = normalize(nw), t = normalize(tw), b = cross(n, t);
	vec3 a = texture(tex_a, q).rgb; vec3 m = vec3(texture(tex_n, q).xy * 2.0 - 1.0, 0.0); m.z = sqrt(max(1.0 - dot(m.xy, m.xy), 0.0)); a *= 0.75 + 0.5 * texture(tex_a, q.yx * 0.31).r * 1.6; vec2 m2 = texture(tex_n, q * 3.1 + 0.3).xy * 2.0 - 1.0; m += 0.6 * vec3(m2, sqrt(max(1.0 - dot(m2, m2), 0.0))); n = normalize(n * max(m.z, 0.3) + t * m.x + b * m.y); a *= fold;
	vec3 c = a * torch_on(wp, n, eye, torch_pos, torch_dir, torch, 0.0); float r2 = dot(wp - torch_pos, wp - torch_pos);
	c += a * vec3(1.0, 0.42, 0.32) * torch * 0.10 / (1.0 + 0.45 * r2);                       // what comes back off all the other walls
	vec3 l = normalize(torch_pos - wp); float in_beam = smoothstep(0.80, 0.97, dot(-l, torch_dir)) + 0.06; float sp = pow(max(dot(n, normalize(l - d)), 0.0), 90.0); c += vec3(1.0, 0.90, 0.80) * sp * torch * in_beam * 0.45 / (0.7 + 0.35 * r2);
	if (lamp.w > 0.0) { vec3 k = lamp.xyz - wp; float r = length(k); k /= r; c += (a * (0.12 + 0.88 * max(dot(n, k), 0.0)) + 0.35 * pow(max(dot(n, normalize(k - d)), 0.0), 50.0)) * vec3(1.0, 0.50, 0.14) * lamp.w / (0.06 + r * r); }
	ALBEDO = mix(vec3(0.0016, 0.0007, 0.0004), c, exp(-dist * 0.075));
}
