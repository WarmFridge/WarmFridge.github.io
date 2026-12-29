shader_type spatial;
render_mode cull_disabled;
// A ticket of thick old paper. It hangs by its top edge; where you hold it, it comes along.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 part = vec4(0.0, 0.0, 0.5, 0.3333);
uniform vec3 pull = vec3(0.0);           // how far the place you hold has come away, in the ticket's own space
uniform float held = 0.8;                // how far down that place is, 0..1
uniform float curl = 0.004;
void vertex() {
	float k = UV.y / max(held, 0.25), w = k < 1.0 ? k * k * (1.6 - 0.6 * k) : 1.0 + (k - 1.0) * 1.1; VERTEX += pull * w; float a = UV.x * 2.0 - 1.0;
	VERTEX.z += curl * (a * a - 0.3) + curl * 0.8 * UV.y * UV.y; NORMAL = normalize(vec3(-curl * 21.0 * a, pull.z * 9.0 * k + curl * 14.0 * UV.y, 1.0));
}
void fragment() {
	vec4 c = texture(tex, part.xy + UV * part.zw); if (c.a < 0.5) discard;
	ALBEDO = FRONT_FACING ? c.rgb : textureLod(tex, part.xy + (0.2 + 0.6 * UV) * part.zw, 6.0).rgb * 0.85; ROUGHNESS = 0.86; SPECULAR = 0.25; if (!FRONT_FACING) NORMAL = -NORMAL;
}
