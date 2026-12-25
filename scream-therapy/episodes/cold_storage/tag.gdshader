shader_type spatial;
// A manila card with a slight curl. Lamp light comes through it. blur is for when it is too close to your eyes to focus on.
uniform sampler2D card : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic;
uniform float blur : hint_range(0, 1) = 0.0;
uniform float curl = 0.006;
uniform float back = 0.0;               // 1 for the blank side, which is the same card seen in a mirror
void vertex() {
	float u = VERTEX.x / 0.085, v = VERTEX.z / 0.0425;
	float s = mix(-1.0, 1.0, back);
	VERTEX.y += s * curl * (u * u - 0.4 + 0.35 * u * v);
	NORMAL = normalize(vec3(-s * curl * (2.0 * u + 0.35 * v) / 0.085, 1.0, -s * curl * 0.35 * u / 0.0425));
	if (back > 0.5) UV.x = 1.0 - UV.x;
}
void fragment() {
	vec4 c = blur > 0.01 ? textureLod(card, UV, blur * 6.3) : texture(card, UV);
	ALBEDO = c.rgb * 0.60; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL_MAP = texture(grain, UV).rgb; NORMAL_MAP_DEPTH = 0.9 * (1.0 - blur);
	ROUGHNESS = 0.92; SPECULAR = 0.25;
	BACKLIGHT = c.rgb * vec3(0.290, 0.288, 0.285) * (1.0 - 0.25 * blur);
}
