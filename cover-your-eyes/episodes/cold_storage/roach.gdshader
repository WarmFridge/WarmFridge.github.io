shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap_anisotropic;
uniform float walk = 0.0;                // distance walked, drives the legs
uniform float feel = 0.0;
uniform bool antenna = false;
void vertex() {
	if (antenna) {
		float k = UV.y; float s = sign(VERTEX.x);
		VERTEX.x += s * k * k * (0.5 * sin(TIME * 5.1 + s) + 0.35 * sin(TIME * 8.3 + s * 2.0)) * feel;
		VERTEX.y += k * k * (0.5 * sin(TIME * 6.7 + s * 1.7) - 0.25) * feel;
	} else {
		float leg = smoothstep(0.75, 1.9, abs(VERTEX.x));
		float row = VERTEX.z > 0.9 ? 0.0 : (VERTEX.z > -0.12 ? 1.0 : 2.0);
		float ph = walk * 1.9 + 3.1416 * (row + (VERTEX.x > 0.0 ? 1.0 : 0.0));
		VERTEX.z += leg * sin(ph) * 0.55; VERTEX.y += leg * max(cos(ph), 0.0) * 0.38;
	}
}
void fragment() {
	if (antenna) { ALBEDO = vec3(0.10, 0.045, 0.02); ROUGHNESS = 0.4; }
	else { ALBEDO = texture(tex_a, UV).rgb * vec3(1.15, 1.45, 1.45); NORMAL_MAP = texture(tex_n, UV).rgb; ROUGHNESS = texture(tex_r, UV).g; SPECULAR = 0.6; }
}
