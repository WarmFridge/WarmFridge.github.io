shader_type spatial;
// Everything in the shop: a baked surface and the shade in the corners.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_r : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shade : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float depth = 1.0;
uniform float hot = 0.0;                  // the inside of a lampshade, and the bulb
uniform float glint = 0.0;                // something that wants to be found
void fragment() {
	vec3 r = texture(tex_r, UV).rgb, c = texture(tex_a, UV).rgb * tint; float s = texture(shade, UV2).r;
	ALBEDO = c; NORMAL_MAP = texture(tex_n, UV).xyz; NORMAL_MAP_DEPTH = depth; AO = r.r * s; AO_LIGHT_AFFECT = 0.45; ROUGHNESS = r.g; METALLIC = r.b;
	SPECULAR = mix(0.5, 0.12, smoothstep(0.55, 0.85, r.g));
	float light = dot(c, vec3(0.34)); EMISSION = c * hot * vec3(1.0, 0.76, 0.44) * smoothstep(0.20, 0.40, light) + (c + 0.10) * vec3(1.0, 0.82, 0.55) * glint * (0.25 + 0.75 * pow(clamp(1.0 - dot(NORMAL, VIEW), 0.0, 1.0), 2.0));
}
