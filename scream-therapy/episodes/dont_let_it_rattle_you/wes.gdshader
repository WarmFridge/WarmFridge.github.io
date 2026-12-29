shader_type spatial;
render_mode cull_disabled;               // behind a pocket or a sleeve there is the other side of the cloth, and not the night
// Wes. The lamps in the tent light him like everything else, and the night outside does what it does to the grass.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_r : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float face = 0.0;                 // his head: the neck stays where it is while the rest turns, and the jaw drops
uniform mat3 nape = mat3(1.0);
uniform float jaw = 0.0;
varying vec3 where; varying vec3 way;
#include "night.gdshaderinc"
void vertex() {
	if (face > 0.0) {
		vec3 q = VERTEX / vec3(1.36, 1.03, 1.16); float side = abs(q.x), lip = -0.0680 + 3.2 * min(q.x * q.x, 0.0021);
		float open = smoothstep(0.0, -mix(0.0030, 0.045, smoothstep(0.018, 0.040, side)), q.y - lip) * smoothstep(-0.02, 0.05, q.z) * smoothstep(-0.150, -0.118, q.y) * (1.0 - smoothstep(0.045, 0.072, side));
		VERTEX.y -= 0.0095 * jaw * open; VERTEX.z -= 0.0030 * jaw * open;
		vec3 c = vec3(0.0, -0.075, -0.022), d = VERTEX - c; float chin = 1.0 - smoothstep(0.012, 0.044, q.z) * smoothstep(-0.155, -0.122, q.y), into = smoothstep(0.022, -0.045, d.y) * chin;          // his collar is narrower than his neck was made, and further forward
		VERTEX.x *= mix(1.0, 0.77, into); VERTEX.z = mix(VERTEX.z, c.z + 0.0075 + (d.z + 0.022 - 0.0075) * 0.77, into);
		float w = smoothstep(-0.066, -0.120, q.y) * chin;
		VERTEX = mix(VERTEX, c + nape * (VERTEX - c), w); NORMAL = normalize(mix(NORMAL, nape * NORMAL, w)); TANGENT = normalize(mix(TANGENT, nape * TANGENT, w)); BINORMAL = normalize(mix(BINORMAL, nape * BINORMAL, w));
	}
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; way = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 r = texture(tex_r, UV).rgb, c = texture(tex_a, UV).rgb; ALBEDO = c; NORMAL_MAP = texture(tex_n, UV).xyz; AO = r.r; AO_LIGHT_AFFECT = 0.4; ROUGHNESS = r.g; METALLIC = r.b; vec3 out_ = lit_here(where, way); if (!FRONT_FACING) { ALBEDO *= 0.10; NORMAL = -NORMAL; } EMISSION = (FRONT_FACING ? 1.0 : 0.06) * c * r.r * (out_ + torch * (0.35 + 0.65 * max(way.z, 0.0)) * 4.2 * exp(-max(-1.7 - where.z, 0.0) * 0.8));          // the tent is one big lampshade
}
