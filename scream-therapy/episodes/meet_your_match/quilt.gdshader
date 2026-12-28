shader_type spatial;
// The quilt. It lies over you, and then it does not: somebody pulls it towards the foot of the bed and over the end of it. You can hold on to it with both hands.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_r : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under : filter_linear, repeat_disable;     // how high whatever lies under it is, every 4 cm
uniform float pull = 0.0;                                    // how far it has gone, in metres
uniform vec4 bump = vec4(0.0, 0.0, 0.10, 0.0);               // something that pushes from below: x, z, how wide, how high
uniform vec4 at0 = vec4(0.0); uniform vec3 off0 = vec3(0.0); // a hand that has hold of it: where on the quilt (x, y, z, how firmly), and how far it has taken it
uniform vec4 at1 = vec4(0.0); uniform vec3 off1 = vec3(0.0);
varying vec3 where; varying vec3 way; varying float slack;
#include "night.gdshaderinc"
const float END = -1.785;
vec2 high(vec2 q) { return textureLod(under, ((q - vec2(-0.80, -1.84)) / 0.04 + 0.5) / vec2(36.0, 50.0), 0.0).rg; }      // as it is, and with a cloth pulled tight across it
void vertex() {
	slack = smoothstep(0.10, 0.60, pull); vec3 v = VERTEX, n = NORMAL; vec4 t = TANGENT.xyzz; vec3 b = BINORMAL;
	if (pull > 0.0) {
		float side = smoothstep(0.55, 0.62, abs(v.x + 0.10)), loose = slack, s = (v.z < END - 0.012 && v.y < 0.53) ? END - (0.56 - v.y) : v.z, flat_ = 0.03, bulge = 0.03;
		if (s >= END) { vec2 h0 = high(v.xz); flat_ = 0.020 + 0.034 * (1.0 - exp(-max(v.y - h0.x, 0.0) / 0.05)); bulge = v.y - h0.y; }
		float go = s - pull, over = max(END - go, 0.0), z = max(go, END), bend = clamp(over / 0.05, 0.0, 1.0);
		vec2 hh = high(vec2(v.x, z)); float y = mix(max(hh.y + mix(bulge, flat_, loose), hh.x + 0.8 * flat_) + 0.006 * loose * (sin(s * 31.0 + v.x * 5.0) + 1.0) * smoothstep(-0.9, -0.1, s), v.y, side * step(END, s));
		vec2 g = vec2(high(vec2(v.x + 0.03, z)).y - high(vec2(v.x - 0.03, z)).y, high(vec2(v.x, z + 0.03)).y - high(vec2(v.x, z - 0.03)).y) / 0.06; g.y += 0.18 * loose * cos(s * 31.0 + v.x * 5.0) * smoothstep(-0.9, -0.1, s);
		if (s >= END && n.y > 0.0) n = normalize(mix(n, normalize(vec3(-g.x, 1.0, -g.y)), loose * (1.0 - side)));
		if (s >= END && over > 0.0) { n = normalize(mix(n, vec3(n.x, n.z, -n.y), bend)); t.xyz = mix(t.xyz, vec3(t.x, t.z, -t.y), bend); b = mix(b, vec3(b.x, b.z, -b.y), bend); }
		y -= max(over - 0.03, 0.0); z -= 0.045 * bend; if (y < 0.05) { z -= (0.05 - y) * 0.35; y = 0.05 + 0.03 * sin(s * 40.0) * sin(v.x * 17.0); }
		v = vec3(mix(v.x, -0.10 + (v.x + 0.10) * 0.62, smoothstep(0.0, 0.7, over)), y, z);
	}
	v.y += bump.w * exp(-dot(v.xz - bump.xy, v.xz - bump.xy) / (bump.z * bump.z)) * step(0.5, v.y);
	vec3 d0 = v - at0.xyz, d1 = v - at1.xyz; v += off0 * at0.w * exp(-dot(d0, d0) / 0.022) + off1 * at1.w * exp(-dot(d1, d1) / 0.022);
	VERTEX = v; NORMAL = n; TANGENT = normalize(t.xyz); BINORMAL = normalize(b); where = (MODEL_MATRIX * vec4(v, 1.0)).xyz; way = normalize(mat3(MODEL_MATRIX) * n);
}
void fragment() {
	vec3 r = texture(tex_r, UV).rgb, c = texture(tex_a, UV).rgb;
	c *= mix(1.0, 1.0 / (0.30 + 0.70 * r.r), slack); r.r = mix(r.r, 1.0, slack * 0.8);                    // the hollow between your legs does not travel with the cloth
	ALBEDO = c; NORMAL_MAP = texture(tex_n, UV).xyz; AO = r.r; AO_LIGHT_AFFECT = 0.45; ROUGHNESS = r.g; METALLIC = r.b; EMISSION = c * lamplight(where, way);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
