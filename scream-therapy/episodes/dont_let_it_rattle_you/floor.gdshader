shader_type spatial;
// The floor of the tent, with the ground under it, and with what is under it.
#include "lumps.gdshaderinc"
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D weave_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D crease : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(0.16, 0.17, 0.16);
varying vec3 where;
void vertex() { float e = 0.02; float y = lift_at(VERTEX.xz), x = lift_at(VERTEX.xz + vec2(e, 0.0)), z = lift_at(VERTEX.xz + vec2(0.0, e)); VERTEX.y += y; NORMAL = normalize(vec3(y - x, e, y - z)); TANGENT = normalize(vec3(e, x - y, 0.0)); BINORMAL = cross(NORMAL, TANGENT); where = VERTEX; }
void fragment() {
	vec2 uv = where.xz / 0.05; vec3 a = texture(weave_n, uv).xyz * 2.0 - 1.0, b = texture(crease, where.xz / 0.9).xyz * 2.0 - 1.0; float dirt = texture(crease, where.xz / 0.37 + 0.3).x;
	ALBEDO = tone * texture(weave, uv).rgb * mix(1.0, 0.72, smoothstep(0.52, 0.60, dirt)); NORMAL_MAP = normalize(vec3(a.xy * 0.4 + b.xy * 1.9, 1.0)) * 0.5 + 0.5; ROUGHNESS = 0.62; SPECULAR = 0.35;
	float edge = min(min(0.80 - abs(where.x), where.z + 1.78), 0.66 - where.z); AO = mix(0.35, 1.0, smoothstep(0.0, 0.28, edge)); AO_LIGHT_AFFECT = 0.6;
}
