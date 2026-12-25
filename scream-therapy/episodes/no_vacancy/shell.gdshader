shader_type spatial;
render_mode cull_back;
// Its shell: dark, wet looking, and thin enough at the edges to let some light through.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap_anisotropic;
uniform float clip = -9.0;              // nothing below this height is out yet
uniform vec3 tint = vec3(1.0);
uniform float glow = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (wp.y < clip) discard;
	vec3 a = texture(tex_a, UV).rgb * tint; vec3 r = texture(tex_r, UV).rgb; NORMAL_MAP = texture(tex_n, UV).xyz;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	a = mix(vec3(dot(a, vec3(0.30, 0.55, 0.15))), a, 0.74) * 0.66;
	ALBEDO = a * (1.0 + 2.2 * rim); AO = r.r; ROUGHNESS = clamp(r.g * 0.95, 0.10, 0.9); SPECULAR = 0.75; EMISSION = a * glow * (0.35 + 1.4 * rim) * r.r * mix(0.7, 3.4, smoothstep(0.30, 0.90, length(VERTEX)));      // across the room it still has to stand out from the dark
}
