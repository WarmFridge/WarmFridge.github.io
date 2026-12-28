shader_type spatial;
// A cord between two points, slack or tight.
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 a; uniform vec3 b; uniform float sag = 0.0; uniform float hum = 0.0; uniform float radius = 0.0032;
vec3 mid(float t) { float q = 4.0 * t * (1.0 - t); return mix(a, b, t) - vec3(0.0, sag, 0.0) * q + vec3(hum * 0.008 * sin(TIME * 97.0), 0.0, 0.0) * q; }
void vertex() {
	float t = UV.y; vec3 f = normalize(mid(t + 0.01) - mid(t - 0.01) + vec3(1e-6)), x = normalize(cross(f, abs(f.x) < 0.8 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0))), y = cross(f, x); float g = UV.x * 6.2831853;
	NORMAL = x * cos(g) + y * sin(g); VERTEX = mid(t) + NORMAL * radius; TANGENT = -x * sin(g) + y * cos(g); BINORMAL = f; UV.y = t * distance(a, b) / (radius * 14.0);
}
void fragment() { ALBEDO = texture(tex_a, UV).rgb * vec3(1.15, 1.08, 0.95); NORMAL_MAP = texture(tex_n, UV).rgb; ROUGHNESS = 0.9; SPECULAR = 0.2; }
