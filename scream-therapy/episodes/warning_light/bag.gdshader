shader_type spatial;
render_mode cull_disabled;
// Canvas. The bottom of the bag comes after the rim, and where a hand has hold of it the cloth goes with the hand.
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D tex_r : repeat_enable, filter_linear_mipmap;
uniform vec3 lag = vec3(0.0); uniform vec4 pull_a = vec4(0.0); uniform vec4 pull_b = vec4(0.0);      // xyz where, w how firmly
void vertex() {
	float low = smoothstep(0.0, -0.30, VERTEX.y); float body = smoothstep(0.02, -0.03, VERTEX.y); VERTEX += lag * low * low; vec3 mid = vec3(0.0, VERTEX.y, 0.0);
	float a = pull_a.w * body * exp(-dot(VERTEX - pull_a.xyz, VERTEX - pull_a.xyz) * 330.0), b = pull_b.w * body * exp(-dot(VERTEX - pull_b.xyz, VERTEX - pull_b.xyz) * 330.0);
	VERTEX += normalize(vec3(pull_a.x, 0.0, pull_a.z) + 1e-5) * 0.030 * a + normalize(vec3(pull_b.x, 0.0, pull_b.z) + 1e-5) * 0.030 * b; VERTEX = mix(VERTEX, mid + (VERTEX - mid) * 0.90, clamp(pull_a.w + pull_b.w, 0.0, 1.0) * body * 0.7); UV *= 3.0;
}
void fragment() { ALBEDO = texture(tex_a, UV).rgb; NORMAL_MAP = texture(tex_n, UV).rgb; ROUGHNESS = texture(tex_r, UV).g; SPECULAR = 0.25; if (!FRONT_FACING) ALBEDO *= 0.55; }
