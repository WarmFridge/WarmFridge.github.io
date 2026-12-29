shader_type spatial;
// Everything in the tent that has been baked: the gear, the mat, the poles, and the sleeping bag with you in it.
#include "lumps.gdshaderinc"
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D tex_r : filter_linear_mipmap;
uniform int kind = 0;                    // 0 stands on the floor, 1 the bag, 2 you, 3 poles and what hangs on them, 4 the glass of the lantern
uniform float lit = 0.0;
uniform float crush = 0.0;
varying float high;
vec3 moved(vec3 p) {
	if (kind == 3 || kind == 4) return shaken(p); if (kind == 5) return p;
	if (kind == 1) { float s = p.x < 0.0 ? -1.0 : 1.0; float inside = smoothstep(0.30, 0.10, p.z + 0.40); p = open_at(p, s); p.y += breath * 0.006 * smoothstep(-0.70, -0.15, p.z) * smoothstep(0.0, 0.2, p.y); float y = drape(p.xz, p.y); p.y = mix(p.y, y, smoothstep(0.02, 0.07, p.y)); }
	if (kind == 2) p.y += breath * 0.005 * smoothstep(-0.45, -0.10, p.z);
	if (crush > 0.0) p.y -= crush * 0.10 * smoothstep(0.1, 0.4, p.y) * smoothstep(-0.8, -0.3, p.z);
	p.y += lift_at(p.xz); return p;
}
void vertex() {
	high = VERTEX.y; vec3 p = VERTEX, n = NORMAL, t = TANGENT, b = cross(n, t); float e = 0.012; VERTEX = moved(p);
	if (kind == 1 || roots > 0 || kind == 2) { vec3 x = moved(p + t * e) - VERTEX, y = moved(p + b * e) - VERTEX; vec3 m = cross(x, y); if (dot(m, m) > 1e-14) { NORMAL = normalize(m); TANGENT = normalize(x - NORMAL * dot(NORMAL, x)); BINORMAL = cross(NORMAL, TANGENT) * (dot(cross(n, t), BINORMAL) < 0.0 ? -1.0 : 1.0); } }
}
void fragment() {
	vec3 r = texture(tex_r, UV).rgb, c = texture(tex_a, UV).rgb; ALBEDO = c; NORMAL_MAP = texture(tex_n, UV).xyz; NORMAL_MAP_DEPTH = 1.0; AO = r.r; AO_LIGHT_AFFECT = 0.5; ROUGHNESS = r.g; METALLIC = r.b; SPECULAR = kind == 1 ? 0.35 : 0.5;
	if (kind == 4) EMISSION = c * vec3(1.0, 0.66, 0.30) * lit * (0.75 + 2.2 * exp(-pow(abs((high - 0.877) / 0.020), 2.0)));
}
