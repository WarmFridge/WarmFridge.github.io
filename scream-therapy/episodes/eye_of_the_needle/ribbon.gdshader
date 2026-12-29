shader_type spatial;
render_mode cull_disabled;
// Something flat that bends, along sixteen points: the leather strap, and the strip of rubber before it has been tied. VERTEX is how far out, how far along, and how far across.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 pts[16];
uniform vec3 wide = vec3(0.0, 0.0, 1.0);
varying float side;                       // mirrored for the other hand, front and back change places
vec3 at(float t) { float f = clamp(t, 0.0, 0.9999) * 15.0; int i = int(f); f -= float(i); vec3 a = pts[max(i - 1, 0)], b = pts[i], c = pts[min(i + 1, 15)], d = pts[min(i + 2, 15)]; return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f); }
void vertex() {
	side = determinant(mat3(MODEL_MATRIX)) < 0.0 ? -1.0 : 1.0;
	vec3 f = at(min(VERTEX.y + 0.02, 1.0)) - at(max(VERTEX.y - 0.02, 0.0)); f = normalize(f - wide * dot(f, wide) + vec3(1e-6)); vec3 n = cross(wide, f);
	mat3 b = mat3(n, f, wide); NORMAL = b * NORMAL; TANGENT = b * TANGENT; BINORMAL = b * BINORMAL; VERTEX = at(VERTEX.y) + n * VERTEX.x + wide * VERTEX.z;
}
void fragment() { NORMAL *= side; vec3 r = texture(orm, UV).rgb; ALBEDO = texture(skin, UV).rgb; NORMAL_MAP = texture(bumps, UV).rgb; AO = r.r; AO_LIGHT_AFFECT = 0.35; ROUGHNESS = r.g; METALLIC = r.b; SPECULAR = 0.5; }
