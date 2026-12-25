shader_type spatial;
render_mode cull_back;
// A small fish out of water. bend: -1 to 1, nose and tail towards the same side.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform float bend = 0.0;
void vertex() { float z = VERTEX.z / 0.095; float a = bend * 0.95 * z; VERTEX.x += bend * 0.040 * z * z * 0.9; vec2 k = vec2(cos(a), sin(a)); NORMAL.xz = vec2(NORMAL.x * k.x + NORMAL.z * k.y, -NORMAL.x * k.y + NORMAL.z * k.x); }
void fragment() {
	bool fin = UV.y > 0.63; ALBEDO = texture(tex_a, UV).rgb; NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 0.8; ROUGHNESS = fin ? 0.30 : 0.16; SPECULAR = 0.8; METALLIC = fin ? 0.0 : 0.30; RIM = 0.3;
}
