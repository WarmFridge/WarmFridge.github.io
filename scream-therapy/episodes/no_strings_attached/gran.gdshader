shader_type spatial;
// Your grandmother. With face at 1 it is her head: the neck stays in its collar while the rest turns, and her jaw drops when she talks.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap_anisotropic;
uniform float tone = 0.9;
uniform float face = 0.0;
uniform mat3 nape = mat3(1.0);
uniform float jaw = 0.0;
void vertex() {
	if (face > 0.0) {
		vec3 q = VERTEX / vec3(1.36, 1.03, 1.16); float side = abs(q.x), lip = -0.0680 + 5.5 * min(q.x * q.x, 0.0005);
		float open = smoothstep(0.0, -mix(0.0030, 0.045, smoothstep(0.012, 0.030, side)), q.y - lip) * smoothstep(-0.02, 0.05, q.z) * smoothstep(-0.150, -0.118, q.y) * (1.0 - smoothstep(0.038, 0.068, side));
		VERTEX.y -= 0.0080 * jaw * open; VERTEX.z -= 0.0030 * jaw * open;
		vec3 c = vec3(0.0, -0.075, -0.022), d = VERTEX - c; float chin = 1.0 - smoothstep(0.012, 0.044, q.z) * smoothstep(-0.155, -0.122, q.y), into = smoothstep(0.022, -0.045, d.y) * chin;
		VERTEX.x *= mix(1.0, 0.77, into); VERTEX.z = mix(VERTEX.z, c.z + 0.0075 + (d.z + 0.022 - 0.0075) * 0.77, into);
		float w = smoothstep(-0.066, -0.120, q.y) * chin;
		VERTEX = mix(VERTEX, c + nape * (VERTEX - c), w); NORMAL = normalize(mix(NORMAL, nape * NORMAL, w)); TANGENT = normalize(mix(TANGENT, nape * TANGENT, w)); BINORMAL = normalize(mix(BINORMAL, nape * BINORMAL, w));
	}
}
void fragment() {
	vec3 r = texture(tex_r, UV).rgb; ALBEDO = texture(tex_a, UV).rgb * tone; NORMAL_MAP = texture(tex_n, UV).rgb; AO = r.r; AO_LIGHT_AFFECT = 0.45; ROUGHNESS = r.g; SPECULAR = mix(0.5, 0.10, smoothstep(0.55, 0.85, r.g));
}
