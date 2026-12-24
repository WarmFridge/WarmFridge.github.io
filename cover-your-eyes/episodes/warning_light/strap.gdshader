shader_type spatial;
render_mode cull_disabled;
// Webbing through sixteen points. It lies flat, and turns to follow its own bends.
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 pts[16]; uniform vec3 across = vec3(1.0, 0.0, 0.0); uniform float wide = 0.045; uniform float metres = 1.1;
vec3 at(float t) { float f = clamp(t, 0.0, 0.9999) * 15.0; int i = int(f); f -= float(i); vec3 a = pts[max(i - 1, 0)], b = pts[i], c = pts[min(i + 1, 15)], d = pts[min(i + 2, 15)]; return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f); }
void vertex() {
	vec3 p = at(UV.y), f = normalize(at(min(UV.y + 0.01, 1.0)) - at(max(UV.y - 0.01, 0.0)) + vec3(1e-6)); vec3 x = across - f * dot(across, f); x = normalize(x + vec3(1e-5)); vec3 n = cross(x, f); float e = smoothstep(0.0, 0.05, min(UV.y, 1.0 - UV.y));
	VERTEX = p + x * (UV.x - 0.5) * wide * mix(0.80, 1.0, e) + n * 0.0012 * (UV2.x * 2.0 - 1.0); NORMAL = n * (UV2.x * 2.0 - 1.0); TANGENT = x; BINORMAL = f; UV = vec2(UV.x, UV.y * metres / 0.18);
}
void fragment() { ALBEDO = texture(tex_a, UV).rgb; NORMAL_MAP = texture(tex_n, UV).rgb; ROUGHNESS = 0.9; SPECULAR = 0.2; }
