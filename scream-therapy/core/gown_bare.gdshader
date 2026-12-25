shader_type spatial;
// The gown on somebody who has no gloves on: what is the colour of rubber in the picture is skin here.
uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 skin : source_color = vec3(0.6, 0.45, 0.36);
void fragment() {
	vec3 c = texture(cloth, UV).rgb, r = texture(orm, UV).rgb; float bare = smoothstep(0.0, 0.03, c.r - c.b), lum = c.r / 0.42;
	vec3 s = skin * (0.35 + 0.65 * lum) * mix(vec3(1.0, 0.72, 0.66), vec3(1.0), smoothstep(0.45, 0.95, lum));      // redder in the creases and at the knuckles
	ALBEDO = mix(c * tint, s, bare); NORMAL_MAP = texture(bumps, UV).xyz; NORMAL_MAP_DEPTH = mix(0.4, 0.8, bare); AO = r.r; ROUGHNESS = mix(r.g, 0.58, bare); SPECULAR = mix(0.5, 0.35, bare);
}
