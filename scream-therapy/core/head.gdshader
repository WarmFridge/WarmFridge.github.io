shader_type spatial;
// A head on a neck. Below the chin the skin gradually stops following the head and follows the shoulders, so the neck stays in the collar whichever way they look.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float depth = 1.0;
uniform float spatter = 0.0;             // what has landed on it
uniform mat4 bend = mat4(1.0);           // from where the head has taken this point to where the shoulders would have it
varying vec3 where;
#include "res://core/spat.gdshaderinc"
void vertex() {
	where = VERTEX;
	float w = smoothstep(-0.092, -0.165, VERTEX.y) * (1.0 - smoothstep(0.045, 0.075, VERTEX.z));
	VERTEX = mix(VERTEX, (bend * vec4(VERTEX, 1.0)).xyz, w);
	NORMAL = normalize(mix(NORMAL, mat3(bend) * NORMAL, w)); TANGENT = normalize(mix(TANGENT, mat3(bend) * TANGENT, w)); BINORMAL = normalize(mix(BINORMAL, mat3(bend) * BINORMAL, w));
}
void fragment() {
	vec3 r = texture(orm, UV).rgb;
	ALBEDO = texture(skin, UV).rgb; NORMAL_MAP = texture(bumps, UV).xyz; NORMAL_MAP_DEPTH = depth; AO = r.r; AO_LIGHT_AFFECT = 0.35; ROUGHNESS = r.g; METALLIC = r.b;
	if (spatter > 0.0) { float b = spat(vec2(where.x, 0.03 - where.y) * 1.6, spatter * smoothstep(0.02, 0.06, where.z), 0.6 * spatter); ALBEDO = in_blood(ALBEDO, b); ROUGHNESS = mix(ROUGHNESS, 0.14, smoothstep(0.1, 0.4, b)); }
}
