shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// What joins the two jaws: a sheet of wet skin on either side that folds as they close, and the hole at the back that everything goes down.
#include "water.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float now = 0.0;
uniform float open = 0.7;                // the angle of the jaw
uniform vec3 torch_pos;
uniform vec3 torch_dir = vec3(0, 0, -1);
uniform float torch = 0.0;
varying vec3 wp;
varying vec3 nw;
varying vec3 tw;
varying float dim;
// VERTEX: x is -1 or 1 for the cheeks and 0 for the throat, y and z are 0..1
vec3 skin(vec3 k) {
	if (k.x != 0.0) {
		float z = mix(-0.4, 3.0 - 1.5 * pow(sin(k.y * 3.14159), 0.6), k.z); vec3 a = vec3(k.x * 1.95, 0.1, z), b = vec3(k.x * 1.15, -0.25, z); b.yz = vec2(b.y * cos(open) - b.z * sin(open), b.y * sin(open) + b.z * cos(open));
		vec3 p = mix(a, b, k.y); float s = sin(k.y * 3.14159); p.x += k.x * s * (0.55 + 0.35 * sin(z * 1.1)); p.x += k.x * s * 0.10 * sin(k.y * 26.0 + 1.5 * sin(z * 2.0)) * (1.3 - open); return p;
	}
	float a = k.y * 6.2831853; float r = mix(1.0, 0.16, smoothstep(0.0, 0.75, k.z)); float f = 1.0 + 0.10 * sin(a * 9.0 + 2.0 * k.z) * k.z; vec2 c = vec2(cos(a) * 2.3, sin(a) * 2.0) * r * f; return vec3(c.x, c.y - 1.3 * (1.0 - 0.4 * k.z), -0.2 - 3.4 * k.z * k.z + 0.25 * sin(now * 2.0 + k.z * 5.0) * k.z);
}
void vertex() {
	vec3 k = VERTEX; vec3 o = skin(k), u = skin(k + vec3(0, 0.01, 0)) - o, v = skin(k + vec3(0, 0, 0.01)) - o; vec3 n = normalize(cross(u, v) + vec3(1e-6)); VERTEX = o; wp = (MODEL_MATRIX * vec4(o, 1.0)).xyz; nw = mat3(MODEL_MATRIX) * n; tw = mat3(MODEL_MATRIX) * normalize(u + vec3(1e-6)); dim = k.x == 0.0 ? 1.0 - 0.94 * smoothstep(0.2, 0.9, k.z) : 1.0;
	UV = k.x == 0.0 ? vec2(k.y * 6.0, k.z * 2.5) : vec2(k.z * 3.0, k.y * 2.4);
}
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 v = wp - eye; float dist = length(v); vec3 d = v / dist; vec3 n = normalize(nw), t = normalize(tw); if (dot(n, d) > 0.0) n = -n; vec3 b = cross(n, t); vec3 m = vec3(texture(tex_n, UV).xy * 2.0 - 1.0, 0.0); m.z = sqrt(max(1.0 - dot(m.xy, m.xy), 0.0)); n = normalize(n * max(m.z, 0.3) + t * m.x + b * m.y);
	vec3 a = mix(texture(tex_a, UV).rgb, vec3(0.50, 0.36, 0.31), 0.35) * dim; vec3 c = a * torch_on(wp, n, eye, torch_pos, torch_dir, torch, 0.0) + a * vec3(1.0, 0.55, 0.45) * torch * 0.05 / (1.0 + 0.10 * dot(wp - torch_pos, wp - torch_pos)); vec3 l = normalize(torch_pos - wp); c += vec3(1.0, 0.92, 0.85) * pow(max(dot(n, normalize(l - d)), 0.0), 60.0) * torch * 0.05 * dim * (0.1 + smoothstep(0.75, 0.97, dot(-l, torch_dir)));
	c += vec3(0.020, 0.170, 0.230) * dim * 0.35 * pow(abs(1.0 - abs(dot(normalize(nw), d))), 2.0);
	ALBEDO = mix(water(d, -eye.y), c, clear_to(dist));
}
