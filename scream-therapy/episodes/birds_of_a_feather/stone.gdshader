shader_type spatial;
// Limewashed on the inside. In the depth of the doorway and the window, where the weather gets at it, it is wet and nearly black.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float inside = -0.66;
uniform float beyond = 1.89;
varying float wet;
void vertex() { wet = max(smoothstep(0.02, -0.03, VERTEX.z - inside), smoothstep(-0.02, 0.03, VERTEX.x - beyond)); }
void fragment() {
	vec3 r = texture(tex_r, UV).rgb; vec3 c = texture(tex_a, UV).rgb * tint.rgb;
	ALBEDO = c * mix(vec3(1.0), vec3(0.40, 0.385, 0.355), wet); ROUGHNESS = r.g; AO = r.r; AO_LIGHT_AFFECT = 0.4;
	NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 1.2;
}
