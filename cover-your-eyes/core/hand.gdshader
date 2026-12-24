shader_type spatial;
// Your hands. raw goes from 0 to 1 as you ruin them.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap;
uniform sampler2D tex_w : source_color, filter_linear_mipmap_anisotropic;      // the wound, and in alpha how early each spot goes
uniform float raw : hint_range(0, 1) = 0.0;
void fragment() {
	vec3 c = texture(tex_a, UV).rgb; vec3 r = texture(tex_r, UV).rgb;
	float wet = 0.0;
	if (raw > 0.0) {
		vec4 w = texture(tex_w, UV);
		float sore = smoothstep(0.98 - raw * 1.7, 1.30 - raw * 1.5, w.a + 0.12);
		sore *= mix(0.16, 1.0, smoothstep(0.02, 0.30, w.a));                  // the back of the hand only flushes
		c = mix(c, c * vec3(1.10, 0.58, 0.54), sore * 0.85);
		wet = smoothstep(1.02 - raw * 0.98, 1.14 - raw * 0.94, w.a);
		c = mix(c, w.rgb, wet * 0.93);
	}
	ALBEDO = c; NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 0.38;
	AO = r.r; AO_LIGHT_AFFECT = 0.35; ROUGHNESS = mix(r.g, 0.20, wet); SPECULAR = 0.5;
}
